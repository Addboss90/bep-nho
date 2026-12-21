import json
import re
import sqlite3
import ssl
from contextlib import contextmanager
from datetime import datetime, timezone
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import parse_qs, urlparse


ROOT = Path(__file__).resolve().parent
DB_PATH = ROOT / "bep_nho_saves.sqlite3"
HOST = "0.0.0.0"
PORT = 8301
CERT_PATH = ROOT / "server_cert.pem"
KEY_PATH = ROOT / "server_key.pem"
CLIENT_ID_RE = re.compile(r"^[0-9a-f]{32}$")
GRANT_ID_RE = re.compile(r"^[0-9a-f]{32}$")
SHOP_PACKS = {
    "energy_100": (100, 0),
    "energy_200": (200, 0),
    "coins_500": (0, 500),
}


def utc_now() -> str:
    return datetime.now(timezone.utc).isoformat(timespec="seconds")


def db_connect():
    conn = sqlite3.connect(DB_PATH, timeout=10)
    conn.execute(
        "CREATE TABLE IF NOT EXISTS saves ("
        "client_id TEXT PRIMARY KEY, state_json TEXT NOT NULL, updated_at TEXT NOT NULL, "
        "save_revision INTEGER NOT NULL DEFAULT 0)"
    )
    columns = {row[1] for row in conn.execute("PRAGMA table_info(saves)")}
    if "save_revision" not in columns:
        conn.execute("ALTER TABLE saves ADD COLUMN save_revision INTEGER NOT NULL DEFAULT 0")
        for client_id, state_json in conn.execute("SELECT client_id, state_json FROM saves").fetchall():
            try:
                old_state = json.loads(state_json)
                old_revision = old_state.get("save_revision", 0) if isinstance(old_state, dict) else 0
                if isinstance(old_revision, bool) or not isinstance(old_revision, int) or old_revision < 0:
                    old_revision = 0
            except (json.JSONDecodeError, TypeError):
                old_revision = 0
            conn.execute("UPDATE saves SET save_revision = ? WHERE client_id = ?", (old_revision, client_id))
    conn.execute(
        "CREATE TABLE IF NOT EXISTS shop_claims ("
        "client_id TEXT NOT NULL, grant_id TEXT NOT NULL, pack_id TEXT NOT NULL, "
        "energy_add INTEGER NOT NULL, coins_add INTEGER NOT NULL, created_at TEXT NOT NULL, "
        "PRIMARY KEY(client_id, grant_id))"
    )
    return conn


@contextmanager
def db_session():
    conn = db_connect()
    try:
        yield conn
        conn.commit()
    except Exception:
        conn.rollback()
        raise
    finally:
        conn.close()


def validate_state(state):
    if not isinstance(state, dict):
        return "state must be an object"
    revision = state.get("save_revision", 0)
    if isinstance(revision, bool) or not isinstance(revision, int) or not 0 <= revision <= 9_223_372_036_854_775_807:
        return "invalid save_revision"
    board = state.get("board")
    kinds = state.get("board_kinds")
    if not isinstance(board, list) or len(board) != 49:
        return "board must contain 49 cells"
    if not isinstance(kinds, list) or len(kinds) != 49:
        return "board_kinds must contain 49 cells"
    for tier, kind in zip(board, kinds):
        if not isinstance(tier, int) or tier < 0 or tier > 7:
            return "invalid item tier"
        if not isinstance(kind, int) or (kind != -1 and not 0 <= kind <= 6):
            return "invalid item kind"
        if (tier == 0) != (kind == -1):
            return "empty-cell item kind mismatch"
    for key, low, high in (
        ("energy", 0, 9999),
        ("coins", 0, 2_000_000_000),
        ("served", 0, 2_000_000_000),
        ("kitchen_level", 1, 2_000_000_000),
        ("orders_on_level", 0, 3),
        ("order_tier", 2, 6),
    ):
        value = state.get(key)
        if not isinstance(value, int) or not low <= value <= high:
            return "invalid " + key
    progress = state.get("energy_progress", 0)
    if not isinstance(progress, (int, float)) or not 0 <= progress < 30:
        return "invalid energy_progress"

    generators = state.get("generators", [])
    if not isinstance(generators, list) or len(generators) > 49:
        return "invalid generators"
    generator_cells = set()
    for generator in generators:
        if not isinstance(generator, dict):
            return "invalid generator"
        cell = generator.get("cell")
        kinds = generator.get("kinds")
        maximum = generator.get("max")
        charges = generator.get("charges")
        recharge = generator.get("recharge")
        refill_at = generator.get("refill_at")
        if not isinstance(cell, int) or not 0 <= cell < 49 or cell in generator_cells:
            return "invalid generator cell"
        if not isinstance(kinds, list) or not kinds or len(kinds) > 7:
            return "invalid generator kinds"
        if any(not isinstance(kind, int) or not 0 <= kind <= 6 for kind in kinds):
            return "invalid generator kind"
        if not isinstance(maximum, int) or not 1 <= maximum <= 99:
            return "invalid generator max"
        if not isinstance(charges, int) or not 0 <= charges <= maximum:
            return "invalid generator charges"
        if not isinstance(recharge, (int, float)) or not 5 <= recharge <= 3600:
            return "invalid generator recharge"
        if not isinstance(refill_at, int) or refill_at < 0:
            return "invalid generator refill_at"
        generator_cells.add(cell)

    chests = state.get("chests", [])
    if not isinstance(chests, list) or len(chests) > 64:
        return "invalid chests"
    if any(not isinstance(level, int) or not 2 <= level <= 999 for level in chests):
        return "invalid chest level"

    orders = state.get("orders", [])
    if not isinstance(orders, list) or len(orders) not in (0, 3):
        return "invalid orders"
    for order in orders:
        if not isinstance(order, dict):
            return "invalid order"
        kind = order.get("kind")
        tier = order.get("tier")
        who = order.get("who")
        if not isinstance(kind, int) or not 0 <= kind <= 6:
            return "invalid order kind"
        if not isinstance(tier, int) or not 1 <= tier <= 7:
            return "invalid order tier"
        if not isinstance(who, int) or not 0 <= who <= 5:
            return "invalid order customer"
    return None


class Handler(BaseHTTPRequestHandler):
    server_version = "BeNho/1"

    def log_message(self, fmt, *args):
        print("%s - %s" % (self.address_string(), fmt % args), flush=True)

    def send_json(self, status, value):
        body = json.dumps(value, ensure_ascii=False, separators=(",", ":")).encode("utf-8")
        self.send_response(status)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self):
        parsed = urlparse(self.path)
        if parsed.path == "/manifest.json":
            manifest = ROOT / "manifest.json"
            if not manifest.is_file():
                self.send_json(503, {"error": "manifest not published"})
                return
            body = manifest.read_bytes()
            self.send_response(200)
            self.send_header("Content-Type", "application/json; charset=utf-8")
            self.send_header("Content-Length", str(len(body)))
            self.send_header("Cache-Control", "no-store")
            self.end_headers()
            self.wfile.write(body)
            return
        if parsed.path == "/bep_nho_debug.apk":
            apk = ROOT / "bep_nho_debug.apk"
            if not apk.is_file():
                self.send_json(404, {"error": "apk not published"})
                return
            self.send_response(200)
            self.send_header("Content-Type", "application/vnd.android.package-archive")
            self.send_header("Content-Length", str(apk.stat().st_size))
            self.send_header("Content-Disposition", 'attachment; filename="BepNho-Android.apk"')
            self.end_headers()
            with apk.open("rb") as stream:
                while chunk := stream.read(1024 * 256):
                    self.wfile.write(chunk)
            return
        if parsed.path == "/api/v1/state":
            client_id = parse_qs(parsed.query).get("client_id", [""])[0]
            if not CLIENT_ID_RE.fullmatch(client_id):
                self.send_json(400, {"error": "invalid client_id"})
                return
            with db_session() as conn:
                row = conn.execute(
                    "SELECT state_json, updated_at FROM saves WHERE client_id = ?",
                    (client_id,),
                ).fetchone()
            if row is None:
                self.send_json(200, {"found": False})
            else:
                self.send_json(
                    200,
                    {"found": True, "state": json.loads(row[0]), "updated_at": row[1]},
                )
            return
        self.send_json(404, {"error": "not found"})

    def do_POST(self):
        path = urlparse(self.path).path
        if path not in ("/api/v1/state", "/api/v1/shop/claim"):
            self.send_json(404, {"error": "not found"})
            return
        length = int(self.headers.get("Content-Length", "0"))
        if length < 2 or length > 64 * 1024:
            self.send_json(413, {"error": "invalid body size"})
            return
        try:
            request = json.loads(self.rfile.read(length))
        except (json.JSONDecodeError, UnicodeDecodeError):
            self.send_json(400, {"error": "invalid JSON"})
            return
        client_id = request.get("client_id", "") if isinstance(request, dict) else ""
        if path == "/api/v1/shop/claim":
            grant_id = request.get("grant_id", "") if isinstance(request, dict) else ""
            pack_id = request.get("pack", "") if isinstance(request, dict) else ""
            if not isinstance(client_id, str) or not CLIENT_ID_RE.fullmatch(client_id):
                self.send_json(400, {"error": "invalid client_id"})
                return
            if not isinstance(grant_id, str) or not GRANT_ID_RE.fullmatch(grant_id):
                self.send_json(400, {"error": "invalid grant_id"})
                return
            if not isinstance(pack_id, str) or pack_id not in SHOP_PACKS:
                self.send_json(400, {"error": "unknown pack"})
                return
            energy_add, coins_add = SHOP_PACKS[pack_id]
            with db_session() as conn:
                row = conn.execute(
                    "SELECT pack_id, energy_add, coins_add FROM shop_claims "
                    "WHERE client_id = ? AND grant_id = ?",
                    (client_id, grant_id),
                ).fetchone()
                if row is None:
                    conn.execute(
                        "INSERT INTO shop_claims(client_id, grant_id, pack_id, energy_add, coins_add, created_at) "
                        "VALUES(?,?,?,?,?,?)",
                        (client_id, grant_id, pack_id, energy_add, coins_add, utc_now()),
                    )
                else:
                    pack_id, energy_add, coins_add = row
            self.send_json(
                200,
                {"ok": True, "grant_id": grant_id, "pack": pack_id,
                 "energy_add": energy_add, "coins_add": coins_add},
            )
            return

        state = request.get("state") if isinstance(request, dict) else None
        if not isinstance(client_id, str) or not CLIENT_ID_RE.fullmatch(client_id):
            self.send_json(400, {"error": "invalid client_id"})
            return
        error = validate_state(state)
        if error:
            self.send_json(400, {"error": error})
            return
        now = utc_now()
        revision = state.get("save_revision", 0)
        with db_session() as conn:
            cursor = conn.execute(
                "INSERT INTO saves(client_id, state_json, updated_at, save_revision) VALUES(?,?,?,?) "
                "ON CONFLICT(client_id) DO UPDATE SET state_json=excluded.state_json, "
                "updated_at=excluded.updated_at, save_revision=excluded.save_revision "
                "WHERE excluded.save_revision >= saves.save_revision",
                (client_id, json.dumps(state, separators=(",", ":")), now, revision),
            )
            if cursor.rowcount == 0:
                row = conn.execute(
                    "SELECT state_json, save_revision FROM saves WHERE client_id = ?",
                    (client_id,),
                ).fetchone()
                current_state = json.loads(row[0])
                current_revision = int(row[1])
            else:
                current_state = None
                current_revision = revision
        if current_state is not None:
            self.send_json(409, {"error": "stale revision", "current_revision": current_revision, "state": current_state})
            return
        self.send_json(200, {"ok": True, "updated_at": now, "save_revision": revision})


if __name__ == "__main__":
    print("Bếp Nhỏ API listening on %s:%d" % (HOST, PORT), flush=True)
    httpd = ThreadingHTTPServer((HOST, PORT), Handler)
    tls = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
    tls.minimum_version = ssl.TLSVersion.TLSv1_2
    tls.load_cert_chain(CERT_PATH, KEY_PATH)
    httpd.socket = tls.wrap_socket(httpd.socket, server_side=True)
    httpd.serve_forever()
