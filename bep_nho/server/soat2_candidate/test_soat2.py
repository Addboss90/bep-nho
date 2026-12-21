import http.client
from contextlib import closing
import importlib.util
import json
import socket
import sqlite3
import tempfile
import threading
import unittest
from concurrent.futures import ThreadPoolExecutor
from http.server import ThreadingHTTPServer
from pathlib import Path

MODULE = Path(__file__).with_name("server.py")
spec = importlib.util.spec_from_file_location("soat2_server_candidate", MODULE)
server = importlib.util.module_from_spec(spec)
spec.loader.exec_module(server)


def valid_state(level=1, revision=1):
    return {"board": [0] * 49, "board_kinds": [-1] * 49, "energy": 10, "coins": 0,
            "served": 0, "kitchen_level": level, "orders_on_level": 0, "order_tier": 3,
            "energy_progress": 0, "generators": [], "chests": [], "orders": [],
            "save_revision": revision}


class ServerCandidateTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.temp = tempfile.TemporaryDirectory()
        server.DB_PATH = Path(cls.temp.name) / "test.sqlite3"
        server.ROOT = Path(cls.temp.name)
        (server.ROOT / "manifest.json").write_text('{"version_name":"0.5.3"}', encoding="utf-8")
        (server.ROOT / "bep_nho_debug.apk").write_bytes(b"apk-fixture-053")
        server.initialize_database()
        cls.httpd = ThreadingHTTPServer(("127.0.0.1", 0), server.Handler)
        cls.thread = threading.Thread(target=cls.httpd.serve_forever, daemon=True)
        cls.thread.start()
        cls.port = cls.httpd.server_address[1]

    @classmethod
    def tearDownClass(cls):
        cls.httpd.shutdown(); cls.httpd.server_close(); cls.thread.join(); cls.temp.cleanup()

    def post(self, path, value):
        conn = http.client.HTTPConnection("127.0.0.1", self.port, timeout=5)
        conn.request("POST", path, json.dumps(value), {"Content-Type": "application/json"})
        response = conn.getresponse(); body = response.read(); status = response.status; conn.close()
        return status, json.loads(body)

    def test_level_is_clamped_to_max_accepted_value(self):
        self.assertIsNone(server.validate_state(valid_state(level=999)))
        self.assertEqual("invalid kitchen_level", server.validate_state(valid_state(level=1000)))

    def test_state_revision_write_and_stale_conflict(self):
        client = "a" * 32
        self.assertEqual(200, self.post("/api/v1/state", {"client_id": client, "state": valid_state(revision=2)})[0])
        status, body = self.post("/api/v1/state", {"client_id": client, "state": valid_state(revision=1)})
        self.assertEqual(409, status); self.assertEqual(2, body["current_revision"])

    def test_same_shop_grant_is_atomic_and_idempotent_under_parallel_claims(self):
        client, grant = "b" * 32, "c" * 32
        def claim(_): return self.post("/api/v1/shop/claim", {"client_id": client, "grant_id": grant, "pack": "energy_100"})
        with ThreadPoolExecutor(max_workers=12) as pool:
            results = list(pool.map(claim, range(24)))
        self.assertTrue(all(status == 200 for status, _ in results))
        self.assertEqual(1, len({json.dumps(body, sort_keys=True) for _, body in results}))
        with closing(sqlite3.connect(server.DB_PATH)) as db:
            self.assertEqual(1, db.execute("SELECT count(*) FROM shop_claims WHERE client_id=? AND grant_id=?", (client, grant)).fetchone()[0])

    def test_bad_content_length_returns_400(self):
        with socket.create_connection(("127.0.0.1", self.port), timeout=5) as sock:
            sock.sendall(b"POST /api/v1/state HTTP/1.1\r\nHost: localhost\r\nContent-Length: nope\r\nConnection: close\r\n\r\n")
            response = sock.recv(4096)
        self.assertIn(b" 400 ", response.split(b"\r\n", 1)[0])

    def test_oversized_content_length_returns_413(self):
        conn = http.client.HTTPConnection("127.0.0.1", self.port, timeout=5)
        conn.putrequest("POST", "/api/v1/state")
        conn.putheader("Content-Length", str(64 * 1024 + 1)); conn.endheaders()
        response = conn.getresponse(); body = response.read(); conn.close()
        self.assertEqual(413, response.status); self.assertIn(b"body size", body)

    def test_database_migration_is_repeatable_and_backfills_revision(self):
        old = Path(self.temp.name) / "old.sqlite3"
        with sqlite3.connect(old) as db:
            db.execute("CREATE TABLE saves (client_id TEXT PRIMARY KEY, state_json TEXT NOT NULL, updated_at TEXT NOT NULL)")
            db.execute("INSERT INTO saves VALUES(?,?,?)", ("d" * 32, json.dumps({"save_revision": 7}), "old"))
        previous = server.DB_PATH; server.DB_PATH = old
        try:
            server.initialize_database(); server.initialize_database()
            with closing(sqlite3.connect(old)) as db:
                self.assertEqual(7, db.execute("SELECT save_revision FROM saves").fetchone()[0])
        finally:
            server.DB_PATH = previous

    def test_get_manifest_returns_published_file_and_length(self):
        conn = http.client.HTTPConnection("127.0.0.1", self.port, timeout=5)
        conn.request("GET", "/manifest.json")
        response = conn.getresponse(); body = response.read()
        self.assertEqual(200, response.status)
        self.assertEqual(len(body), int(response.getheader("Content-Length")))
        self.assertEqual('{"version_name":"0.5.3"}', body.decode())
        conn.close()

    def test_get_apk_returns_file_and_exact_content_length(self):
        conn = http.client.HTTPConnection("127.0.0.1", self.port, timeout=5)
        conn.request("GET", "/bep_nho_debug.apk")
        response = conn.getresponse(); body = response.read()
        self.assertEqual(200, response.status)
        self.assertEqual(len(body), int(response.getheader("Content-Length")))
        self.assertEqual(b"apk-fixture-053", body)
        conn.close()

    def test_get_state_returns_missing_then_saved_snapshot(self):
        client = "e" * 32
        status, body = self.post("/api/v1/state", {"client_id": client, "state": valid_state(revision=4)})
        self.assertEqual(200, status)
        conn = http.client.HTTPConnection("127.0.0.1", self.port, timeout=5)
        conn.request("GET", "/api/v1/state?client_id=" + client)
        response = conn.getresponse(); saved = json.loads(response.read()); conn.close()
        self.assertEqual(200, response.status); self.assertTrue(saved["found"])
        self.assertEqual(4, saved["state"]["save_revision"])
        conn = http.client.HTTPConnection("127.0.0.1", self.port, timeout=5)
        conn.request("GET", "/api/v1/state?client_id=" + "f" * 32)
        response = conn.getresponse(); missing = json.loads(response.read()); conn.close()
        self.assertEqual(200, response.status); self.assertFalse(missing["found"])


if __name__ == "__main__":
    unittest.main(verbosity=2)
