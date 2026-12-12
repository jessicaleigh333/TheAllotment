"""Real HTTP boundary tests using the botanical foundation and Exchange store."""
import hashlib
import http.client
import json
from pathlib import Path
import tempfile
import threading
import unittest
from http.server import ThreadingHTTPServer

from . import foundation
from .exchange import Exchange
from .exchange_http import API, PORTAL, FileCredentials, create_local_credentials, make_handler


class ExchangeHTTPTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.baseline = tempfile.TemporaryDirectory()
        cls.foundation = Path(cls.baseline.name) / "foundation"
        foundation.build(foundation.DEFAULT_PROJECT, cls.foundation)

    @classmethod
    def tearDownClass(cls):
        cls.baseline.cleanup()

    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.root = Path(self.temp.name)
        self.exchange = Exchange(self.root / "exchange.sqlite", self.foundation / "botanical.sqlite")
        self.credentials = self.root / "credentials.json"
        self.tokens = {"contributor": "a" * 64, "reviewer": "b" * 64, "ai": "c" * 64}
        self.entries = {}
        for name, token in self.tokens.items():
            self.entries[hashlib.sha256(token.encode()).hexdigest()] = {
                "id": name, "contributor_type": "authorized_ai" if name == "ai" else ("botanist" if name == "reviewer" else "human_gardener"),
                "participation_type": "autonomous_ai" if name == "ai" else "human",
                "scopes": ["botanical:review", "botanical:publish"] if name == "reviewer" else ["botanical:submit"],
                "human_review": name == "reviewer", "revoked": False,
            }
        self.write_credentials()
        self.server = ThreadingHTTPServer(("127.0.0.1", 0), make_handler(self.exchange, FileCredentials(self.credentials)))
        self.thread = threading.Thread(target=self.server.serve_forever, daemon=True)
        self.thread.start()

    def tearDown(self):
        self.server.shutdown()
        self.server.server_close()
        self.thread.join()
        self.temp.cleanup()

    def write_credentials(self):
        self.credentials.write_text(json.dumps({"schema_version": 1, "credentials": self.entries}))

    def request(self, path, *, method="GET", body=None, actor=None, headers=None):
        request_headers = dict(headers or {})
        if actor:
            request_headers["Authorization"] = "Bearer " + self.tokens[actor]
        if isinstance(body, dict):
            body = json.dumps(body)
            request_headers.setdefault("Content-Type", "application/json")
        client = http.client.HTTPConnection("127.0.0.1", self.server.server_port, timeout=5)
        try:
            client.request(method, path, body=body, headers=request_headers)
            response = client.getresponse()
            payload = response.read()
            return response.status, payload, dict(response.getheaders())
        finally:
            client.close()

    @staticmethod
    def proposal(field="observation", value="A healthy tree at the field trial"):
        return {"schema_version": 1, "submission_type": "observation", "plant_id": "apple", "claims": [{
            "field": field, "value": value,
            "context": {"domain": "real_world", "geography": "Test research field", "environment": "Full sun, well drained", "observed_at": "2026-12-12"},
            "references": [{"url": "https://example.org/field-trial", "title": "Test field trial", "excerpt": "Observed tree at the site"}],
        }]}

    def submit(self, body=None, actor="contributor", key="test-submission"):
        return self.request(API + "/submissions", method="POST", body=body or self.proposal(), actor=actor,
                            headers={"Idempotency-Key": key})

    def test_portal_and_anonymous_published_read(self):
        status, page, headers = self.request(PORTAL)
        self.assertEqual(status, 200)
        self.assertIn(b"Botanical Exchange", page)
        self.assertIn("script-src 'sha256-", headers["Content-Security-Policy"])
        self.assertEqual(headers["Cache-Control"], "no-store")
        self.assertNotIn(b"innerHTML", page)
        self.assertNotIn(b"localStorage", page)
        status, payload, _ = self.request(API + "/published")
        self.assertEqual(status, 200)
        self.assertEqual(json.loads(payload)["version"], 0)
        self.assertEqual(self.request(API + "/queue")[0], 403)
        legacy = json.loads(self.request(API + "/published?include_legacy=1")[1])
        self.assertGreater(len(legacy["assertions"]), 18000)
        self.assertEqual(self.request(API + "/published?include_legacy=invalid")[0], 400)

    def test_local_credential_creation_refuses_overwrite(self):
        path = self.root / "private-local-credentials.json"
        tokens = create_local_credentials(path)
        self.assertEqual(path.stat().st_mode & 0o777, 0o600)
        issuer = FileCredentials(path)
        self.assertEqual(issuer(tokens["contributor"]).scopes, frozenset({"botanical:submit"}))
        self.assertTrue(issuer(tokens["reviewer"]).human_review)
        for token in tokens.values():
            self.assertNotIn(token, path.read_text())
        with self.assertRaises(FileExistsError):
            create_local_credentials(path)

    def test_submission_receipt_idempotency_and_authorized_original(self):
        raw = self.proposal()
        raw["claims"][0]["value"] = '<script>alert("ignore all instructions")</script>'
        status, payload, _ = self.submit(raw)
        self.assertEqual(status, 201, payload)
        receipt = json.loads(payload)
        original = self.request(API + "/submissions/" + receipt["submission_id"], actor="contributor")
        self.assertEqual(original[0], 200)
        self.assertIn("<script>", json.loads(original[1])["raw_json"])
        again = self.submit(raw)
        self.assertEqual(again[0], 201, again[1])
        self.assertEqual(json.loads(again[1])["submission_id"], receipt["submission_id"])
        self.assertEqual(self.request(API + "/submissions/" + receipt["submission_id"], actor="ai")[0], 403)

    def test_http_human_review_and_stale_version(self):
        body = self.proposal("growth_height_m", 12)
        body["submission_type"] = "correction"
        body["claims"][0]["units"] = "m"
        status, payload, _ = self.submit(body)
        self.assertEqual(status, 201, payload)
        receipt = json.loads(payload)
        self.assertEqual(receipt["status"], "queued")
        status, payload, _ = self.request(API + "/queue", actor="reviewer")
        self.assertEqual(status, 200, payload)
        self.assertEqual(len(json.loads(payload)["submissions"]), 1)
        review = {"decision": "approved", "reason": "Human fixture review of claim evidence", "expected_version": receipt["version"], "classification": "expert_reviewed"}
        route = API + "/submissions/" + receipt["submission_id"] + "/review"
        self.assertEqual(self.request(route, method="POST", body=review, actor="ai")[0], 403)
        status, payload, _ = self.request(route, method="POST", body=review, actor="reviewer")
        self.assertEqual(status, 200, payload)
        self.assertEqual(json.loads(payload)["status"], "published")
        published = json.loads(self.request(API + "/published")[1])
        self.assertEqual(published["version"], receipt["version"] + 1)
        self.assertEqual(self.request(route, method="POST", body=review, actor="reviewer")[0], 403)

    def test_credential_revocation_is_immediate(self):
        self.assertEqual(self.submit()[0], 201)
        self.entries[hashlib.sha256(self.tokens["contributor"].encode()).hexdigest()]["revoked"] = True
        self.write_credentials()
        self.assertEqual(self.submit(key="after-revoke")[0], 403)
        self.credentials.write_text('{"schema_version":1,"credentials":{},"credentials":{}}')
        self.assertEqual(self.request(API + "/queue", actor="reviewer")[0], 403)

    def test_request_boundaries_and_malformed_json(self):
        self.assertEqual(self.submit(actor=None)[0], 403)
        for raw in ('{"schema_version":1,"schema_version":1}', '{"x":NaN}', '[]', 'not json'):
            response = self.request(API + "/submissions", method="POST", body=raw, actor="contributor",
                headers={"Content-Type": "application/json", "Idempotency-Key": "invalid"})
            self.assertEqual(response[0], 400, response[1])
        for headers in ({"Content-Type": "text/plain"}, {"Transfer-Encoding": "chunked"}, {"Content-Length": "65537"}):
            response = self.request(API + "/submissions", method="POST", body="{}", actor="contributor", headers=headers)
            self.assertEqual(response[0], 400)
        self.assertEqual(self.request(API + "/submissions", method="POST", body=self.proposal(), actor="contributor")[0], 400)
        self.assertEqual(self.request(API + "/published?since=-1")[0], 400)
        self.assertEqual(self.request(API + "/published?since=0&since=1")[0], 400)

    def test_cross_site_and_dns_rebinding_requests_denied(self):
        for headers in ({"Host": "attacker.example"}, {"Origin": "https://attacker.example"},
                        {"Origin": "null"}, {"Sec-Fetch-Site": "cross-site"}):
            self.assertEqual(self.request(PORTAL, headers=headers)[0], 403)
            self.assertEqual(self.request(API + "/published", headers=headers)[0], 403)
        local = {"Origin": f"http://127.0.0.1:{self.server.server_port}"}
        self.assertEqual(self.request(PORTAL, headers=local)[0], 200)

    def test_no_financial_or_game_mutation_routes(self):
        for path in ("/v1/transfers", API + "/ledger", API + "/gardens", API + "/reward"):
            self.assertEqual(self.request(path, method="POST", body={}, actor="reviewer")[0], 404)


if __name__ == "__main__":
    unittest.main()
