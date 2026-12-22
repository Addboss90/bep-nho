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
SHOP_PACKS = {"energy_100": (100, 0), "energy_200": (200, 0), "coins_500": (0, 500)}
# 22/12 chủ: mỗi 2 giờ chồng chỉ cho tối đa 4000 xu + 1000 năng lượng; hết thì "kiệt sức", 2 giờ sau hồi đủ.
QUOTA_WINDOW = 2 * 60 * 60
QUOTA_COINS = 4000
QUOTA_ENERGY = 1000


def utc_now():
    return datetime.now(timezone.utc).isoformat(timespec="seconds")


def initialize_database():
    """Create/migrate schema once at process startup, before serving requests."""
    conn = sqlite3.connect(DB_PATH, timeout=10)
    try:
        conn.execute("CREATE TABLE IF NOT EXISTS saves (client_id TEXT PRIMARY KEY, state_json TEXT NOT NULL, updated_at TEXT NOT NULL, save_revision INTEGER NOT NULL DEFAULT 0)")
        columns = {row[1] for row in conn.execute("PRAGMA table_info(saves)")}
        if "save_revision" not in columns:
            conn.execute("ALTER TABLE saves ADD COLUMN save_revision INTEGER NOT NULL DEFAULT 0")
            for client_id, state_json in conn.execute("SELECT client_id, state_json FROM saves").fetchall():
                try:
                    old_state = json.loads(state_json)
                    revision = old_state.get("save_revision", 0) if isinstance(old_state, dict) else 0
                    if isinstance(revision, bool) or not isinstance(revision, int) or revision < 0:
                        revision = 0
                except (json.JSONDecodeError, TypeError):
                    revision = 0
                conn.execute("UPDATE saves SET save_revision=? WHERE client_id=?", (revision, client_id))
        conn.execute("CREATE TABLE IF NOT EXISTS shop_window (client_id TEXT PRIMARY KEY, start_ts INTEGER NOT NULL, energy INTEGER NOT NULL, coins INTEGER NOT NULL)")
        conn.execute("CREATE TABLE IF NOT EXISTS shop_claims (client_id TEXT NOT NULL, grant_id TEXT NOT NULL, pack_id TEXT NOT NULL, energy_add INTEGER NOT NULL, coins_add INTEGER NOT NULL, created_at TEXT NOT NULL, PRIMARY KEY(client_id, grant_id))")
        conn.commit()
    finally:
        conn.close()


def quota_state(conn, client_id, now):
    """(start_ts, energy_used, coins_used) của cửa sổ 2 giờ hiện tại; hết hạn thì coi như mới (0, 0)."""
    row = conn.execute("SELECT start_ts, energy, coins FROM shop_window WHERE client_id=?", (client_id,)).fetchone()
    if row is None or now >= row[0] + QUOTA_WINDOW:
        return None, 0, 0
    return row[0], row[1], row[2]


MAX_KIND = 10  # so chuoi mon - 1 (merge_chains.gd CHAINS). Nang o may chu TRUOC khi phat ban game co chuoi moi.


def quota_info(start, e_used, c_used):
    return {"energy_left": max(0, QUOTA_ENERGY - e_used), "coins_left": max(0, QUOTA_COINS - c_used),
            "reset_at": (start + QUOTA_WINDOW) if start is not None else 0,
            "limit_energy": QUOTA_ENERGY, "limit_coins": QUOTA_COINS, "window": QUOTA_WINDOW}


@contextmanager
def db_session():
    conn = sqlite3.connect(DB_PATH, timeout=10)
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
    board, kinds = state.get("board"), state.get("board_kinds")
    if not isinstance(board, list) or len(board) != 49 or not isinstance(kinds, list) or len(kinds) != 49:
        return "board and board_kinds must contain 49 cells"
    for tier, kind in zip(board, kinds):
        if not isinstance(tier, int) or tier < 0 or tier > 7:
            return "invalid item tier"
        if not isinstance(kind, int) or (kind != -1 and not 0 <= kind <= MAX_KIND) or ((tier == 0) != (kind == -1)):
            return "invalid item kind"
    for key, low, high in (("energy", 0, 9999), ("coins", 0, 2_000_000_000), ("served", 0, 2_000_000_000), ("kitchen_level", 1, 999), ("orders_on_level", 0, 3), ("order_tier", 2, 6)):
        value = state.get(key)
        if not isinstance(value, int) or isinstance(value, bool) or not low <= value <= high:
            return "invalid " + key
    progress = state.get("energy_progress", 0)
    if not isinstance(progress, (int, float)) or not 0 <= progress < 30:
        return "invalid energy_progress"
    generators = state.get("generators", [])
    if not isinstance(generators, list) or len(generators) > 49:
        return "invalid generators"
    cells = set()
    for g in generators:
        if not isinstance(g, dict): return "invalid generator"
        c, ks, maximum, charges = g.get("cell"), g.get("kinds"), g.get("max"), g.get("charges")
        if not isinstance(c, int) or not 0 <= c < 49 or c in cells: return "invalid generator cell"
        if not isinstance(ks, list) or not ks or len(ks) > 7 or any(not isinstance(k, int) or not 0 <= k <= MAX_KIND for k in ks): return "invalid generator kinds"
        if not isinstance(maximum, int) or not 1 <= maximum <= 99: return "invalid generator max"
        if not isinstance(charges, int) or not 0 <= charges <= maximum: return "invalid generator charges"
        if not isinstance(g.get("recharge"), (int, float)) or not 5 <= g["recharge"] <= 3600: return "invalid generator recharge"
        if not isinstance(g.get("refill_at"), int) or g["refill_at"] < 0: return "invalid generator refill_at"
        cells.add(c)
    chests = state.get("chests", [])
    if not isinstance(chests, list) or len(chests) > 64 or any(not isinstance(level, int) or not 2 <= level <= 999 for level in chests):
        return "invalid chests"
    orders = state.get("orders", [])
    if not isinstance(orders, list) or len(orders) not in (0, 3): return "invalid orders"
    for order in orders:
        if not isinstance(order, dict) or not isinstance(order.get("kind"), int) or not 0 <= order["kind"] <= MAX_KIND or not isinstance(order.get("tier"), int) or not 1 <= order["tier"] <= 7 or not isinstance(order.get("who"), int) or not 0 <= order["who"] <= 63:
            return "invalid order"
    build = state.get("build", {"area": 0, "done": 0})
    if not isinstance(build, dict) or not isinstance(build.get("area"), int) or not 0 <= build["area"] <= 99 or not isinstance(build.get("done"), int) or not 0 <= build["done"] <= 5:
        return "invalid build"
    for key in ("gems", "spin_next"):
        value = state.get(key, 0)
        if not isinstance(value, int) or isinstance(value, bool) or not 0 <= value <= 9_999_999_999:
            return "invalid " + key
    fog = state.get("fog", [0] * 49)
    if not isinstance(fog, list) or len(fog) != 49 or any(not isinstance(f, int) or isinstance(f, bool) or not 0 <= f <= 999 for f in fog):
        return "invalid fog"
    for key, limit in (("stack", 64), ("storage", 12)):
        items = state.get(key, [])
        if not isinstance(items, list) or len(items) > limit:
            return "invalid " + key
        for it in items:
            if not isinstance(it, list) or len(it) != 2 or any(not isinstance(v, int) or isinstance(v, bool) for v in it) or not 0 <= it[0] <= MAX_KIND or not 1 <= it[1] <= 7:
                return "invalid " + key
    return None


class Handler(BaseHTTPRequestHandler):
    server_version = "BeNho/1"

    def log_message(self, fmt, *args):
        pass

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
                row = conn.execute("SELECT state_json, updated_at FROM saves WHERE client_id = ?", (client_id,)).fetchone()
            if row is None:
                self.send_json(200, {"found": False})
            else:
                self.send_json(200, {"found": True, "state": json.loads(row[0]), "updated_at": row[1]})
            return
        self.send_json(404, {"error": "not found"})

    def do_POST(self):
        path = urlparse(self.path).path
        if path not in ("/api/v1/state", "/api/v1/shop/claim", "/api/v1/shop/status"):
            self.send_json(404, {"error": "not found"}); return
        try:
            length = int(self.headers.get("Content-Length", "0"))
        except (ValueError, OverflowError):
            self.send_json(400, {"error": "invalid Content-Length"}); return
        if length < 2 or length > 64 * 1024:
            self.send_json(413, {"error": "invalid body size"}); return
        try:
            request = json.loads(self.rfile.read(length))
        except (json.JSONDecodeError, UnicodeDecodeError):
            self.send_json(400, {"error": "invalid JSON"}); return
        client_id = request.get("client_id", "") if isinstance(request, dict) else ""
        if not isinstance(client_id, str) or not CLIENT_ID_RE.fullmatch(client_id):
            self.send_json(400, {"error": "invalid client_id"}); return
        if path == "/api/v1/shop/status":
            now = int(datetime.now(timezone.utc).timestamp())
            with db_session() as conn:
                start, e_used, c_used = quota_state(conn, client_id, now)
            self.send_json(200, dict({"ok": True, "now": now}, **quota_info(start, e_used, c_used))); return
        if path == "/api/v1/shop/claim":
            grant_id, pack_id = request.get("grant_id", ""), request.get("pack", "")
            if not isinstance(grant_id, str) or not GRANT_ID_RE.fullmatch(grant_id):
                self.send_json(400, {"error": "invalid grant_id"}); return
            if not isinstance(pack_id, str) or pack_id not in SHOP_PACKS:
                self.send_json(400, {"error": "unknown pack"}); return
            energy_add, coins_add = SHOP_PACKS[pack_id]
            now = int(datetime.now(timezone.utc).timestamp())
            with db_session() as conn:
                row = conn.execute("SELECT pack_id,energy_add,coins_add FROM shop_claims WHERE client_id=? AND grant_id=?", (client_id, grant_id)).fetchone()
                start, e_used, c_used = quota_state(conn, client_id, now)
                if row is None:
                    # gói mới: kiểm hạn mức 2 giờ trước khi ghi
                    if e_used + energy_add > QUOTA_ENERGY or c_used + coins_add > QUOTA_COINS:
                        self.send_json(200, dict({"ok": False, "error": "tired", "grant_id": grant_id, "now": now}, **quota_info(start, e_used, c_used))); return
                    if start is None:
                        start, e_used, c_used = now, 0, 0
                    e_used += energy_add
                    c_used += coins_add
                    conn.execute("INSERT INTO shop_window(client_id,start_ts,energy,coins) VALUES(?,?,?,?) ON CONFLICT(client_id) DO UPDATE SET start_ts=excluded.start_ts, energy=excluded.energy, coins=excluded.coins", (client_id, start, e_used, c_used))
                    conn.execute("INSERT INTO shop_claims(client_id,grant_id,pack_id,energy_add,coins_add,created_at) VALUES(?,?,?,?,?,?)", (client_id, grant_id, pack_id, energy_add, coins_add, utc_now()))
                    row = (pack_id, energy_add, coins_add)
            self.send_json(200, dict({"ok": True, "grant_id": grant_id, "pack": row[0], "energy_add": row[1], "coins_add": row[2], "now": now}, **quota_info(start, e_used, c_used))); return
        state = request.get("state") if isinstance(request, dict) else None
        error = validate_state(state)
        if error:
            self.send_json(400, {"error": error}); return
        revision, now = state.get("save_revision", 0), utc_now()
        with db_session() as conn:
            cur = conn.execute("INSERT INTO saves(client_id,state_json,updated_at,save_revision) VALUES(?,?,?,?) ON CONFLICT(client_id) DO UPDATE SET state_json=excluded.state_json,updated_at=excluded.updated_at,save_revision=excluded.save_revision WHERE excluded.save_revision>=saves.save_revision", (client_id, json.dumps(state, separators=(",", ":")), now, revision))
            row = conn.execute("SELECT state_json,save_revision FROM saves WHERE client_id=?", (client_id,)).fetchone() if cur.rowcount == 0 else None
        if row:
            self.send_json(409, {"error": "stale revision", "current_revision": int(row[1]), "state": json.loads(row[0])}); return
        self.send_json(200, {"ok": True, "updated_at": now, "save_revision": revision})


if __name__ == "__main__":
    initialize_database()
    httpd = ThreadingHTTPServer((HOST, PORT), Handler)
    tls = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
    tls.minimum_version = ssl.TLSVersion.TLSv1_2
    tls.load_cert_chain(CERT_PATH, KEY_PATH)
    httpd.socket = tls.wrap_socket(httpd.socket, server_side=True)
    httpd.serve_forever()
