import http.client
import importlib.util
import json
import sqlite3
import tempfile
import threading
import unittest
from http.server import ThreadingHTTPServer
from pathlib import Path


SERVER_PATH = Path(__file__).with_name("server.py")
SPEC = importlib.util.spec_from_file_location("bep_nho_revision_candidate", SERVER_PATH)
API = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(API)


def state(revision, coins=0):
    return {
        "board": [0] * 49,
        "board_kinds": [-1] * 49,
        "energy": 12,
        "coins": coins,
        "served": 0,
        "kitchen_level": 1,
        "orders_on_level": 0,
        "order_tier": 2,
        "energy_progress": 0,
        "save_revision": revision,
    }


class RevisionAPITest(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        API.DB_PATH = Path(self.temp.name) / "test.sqlite3"
        self.httpd = ThreadingHTTPServer(("127.0.0.1", 0), API.Handler)
        self.thread = threading.Thread(target=self.httpd.serve_forever, daemon=True)
        self.thread.start()
        self.client_id = "a" * 32

    def tearDown(self):
        self.httpd.shutdown()
        self.httpd.server_close()
        self.thread.join(timeout=2)
        self.temp.cleanup()

    def post(self, payload):
        conn = http.client.HTTPConnection("127.0.0.1", self.httpd.server_port, timeout=3)
        body = json.dumps(payload).encode()
        conn.request("POST", "/api/v1/state", body, {"Content-Type": "application/json"})
        response = conn.getresponse()
        status, data = response.status, json.loads(response.read())
        conn.close()
        return status, data

    def test_newer_revision_replaces_older(self):
        self.assertEqual(self.post({"client_id": self.client_id, "state": state(4)})[0], 200)
        self.assertEqual(self.post({"client_id": self.client_id, "state": state(5, 10)})[0], 200)
        with API.db_connect() as conn:
            row = conn.execute("SELECT save_revision, state_json FROM saves WHERE client_id=?", (self.client_id,)).fetchone()
        conn.close()
        self.assertEqual(row[0], 5)
        self.assertEqual(json.loads(row[1])["coins"], 10)

    def test_stale_revision_returns_409_and_current_state(self):
        self.assertEqual(self.post({"client_id": self.client_id, "state": state(8, 99)})[0], 200)
        status, body = self.post({"client_id": self.client_id, "state": state(7, 1)})
        self.assertEqual(status, 409)
        self.assertEqual(body["current_revision"], 8)
        self.assertEqual(body["state"]["coins"], 99)

    def test_equal_revision_is_accepted(self):
        self.assertEqual(self.post({"client_id": self.client_id, "state": state(3)})[0], 200)
        self.assertEqual(self.post({"client_id": self.client_id, "state": state(3, 44)})[0], 200)

    def test_invalid_revision_is_rejected(self):
        self.assertEqual(self.post({"client_id": self.client_id, "state": state(-1)})[0], 400)
        bad = state(1)
        bad["save_revision"] = True
        self.assertEqual(self.post({"client_id": self.client_id, "state": bad})[0], 400)

    def test_legacy_client_defaults_to_zero_and_cannot_replace_newer_state(self):
        old_state = state(0, 1)
        old_state.pop("save_revision")
        self.assertEqual(self.post({"client_id": self.client_id, "state": old_state})[0], 200)
        self.assertEqual(self.post({"client_id": self.client_id, "state": state(2, 20)})[0], 200)
        status, body = self.post({"client_id": self.client_id, "state": old_state})
        self.assertEqual(status, 409)
        self.assertEqual(body["current_revision"], 2)
        self.assertEqual(body["state"]["coins"], 20)

    def test_existing_database_migration_reads_revision_from_json(self):
        db_path = API.DB_PATH
        with sqlite3.connect(db_path) as conn:
            conn.execute("CREATE TABLE saves (client_id TEXT PRIMARY KEY, state_json TEXT NOT NULL, updated_at TEXT NOT NULL)")
            conn.execute("INSERT INTO saves VALUES(?,?,?)", (self.client_id, json.dumps(state(12)), "old"))
        conn.close()
        with API.db_connect() as conn:
            row = conn.execute("SELECT save_revision FROM saves WHERE client_id=?", (self.client_id,)).fetchone()
        conn.close()
        self.assertEqual(row[0], 12)


if __name__ == "__main__":
    unittest.main()
