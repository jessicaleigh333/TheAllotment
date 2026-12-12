"""Mountable Botanical Exchange transport and fixed-loopback development server.

Authentication is injected by the host. This module creates no accounts, gardens,
financial authority or public registration. Local credential files are fixtures.
"""
from __future__ import annotations

import argparse
import base64
import hashlib
import json
import os
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
import re
import secrets
from urllib.parse import parse_qs, urlsplit

from .exchange import Exchange, Principal, Rejected
from .foundation import canonical, strict_json

API = "/api/v1/botanical-exchange"
PORTAL = "/botanical-exchange"
MAX_BODY = 65536


def create_local_credentials(path):
    """Create a new private fixture file; return bearer secrets to the operator.

    These role labels are local test capabilities, never verified professional
    credentials. The central identity issuer must replace this fixture provider.
    """
    tokens = {"contributor": secrets.token_hex(32), "reviewer": secrets.token_hex(32)}
    entries = {}
    for name, token in tokens.items():
        entries[hashlib.sha256(token.encode("ascii")).hexdigest()] = {
            "id": "local-fixture-" + name,
            "contributor_type": "botanist" if name == "reviewer" else "human_gardener",
            "participation_type": "human", "human_review": name == "reviewer",
            "scopes": ["botanical:review", "botanical:publish"] if name == "reviewer" else ["botanical:submit"],
            "revoked": False,
        }
    descriptor = os.open(path, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600)
    with os.fdopen(descriptor, "w", encoding="utf-8") as stream:
        stream.write(canonical({"schema_version": 1, "credentials": entries}) + "\n")
    return tokens


class FileCredentials:
    """Reload revocation on every request; never accept roles from request JSON.

    Local fixture format: {"schema_version":1,"credentials":{
    "<SHA256 of 64-hex bearer token>": {"id":"...","contributor_type":"...",
    "participation_type":"human","scopes":["botanical:submit"],
    "human_review":false,"revoked":false}}}. Keep outside the repository.
    A central website should inject its existing issuer instead.
    """

    def __init__(self, path):
        self.path = Path(path)

    def __call__(self, token):
        if not isinstance(token, str) or not re.fullmatch(r"[0-9a-f]{64}", token):
            raise Rejected("Credential denied")
        try:
            with self.path.open("rb") as stream:
                content = stream.read(1024 * 1024 + 1)
            if len(content) > 1024 * 1024:
                raise ValueError("Credential fixture too large")
            data = strict_json(content.decode("utf-8"))
            if data.get("schema_version") != 1:
                raise ValueError("Unsupported credential fixture")
            entry = data["credentials"].get(hashlib.sha256(token.encode("ascii")).hexdigest())
            if not isinstance(entry, dict) or entry.get("revoked", False) is not False:
                raise ValueError("Revoked or missing")
            if type(entry.get("human_review", False)) is not bool:
                raise ValueError("Invalid review capability")
            scopes = entry["scopes"]
            if not isinstance(scopes, list) or any(not isinstance(s, str) for s in scopes):
                raise ValueError("Invalid scopes")
            return Principal(entry["id"], entry["contributor_type"], entry["participation_type"],
                             frozenset(scopes), entry.get("human_review", False))
        except (OSError, ValueError, KeyError, TypeError, AttributeError):
            raise Rejected("Credential denied") from None


def make_handler(exchange, authenticate, *, allowed_hosts=None, allowed_origins=None):
    """Return a route component with a trusted bearer-to-Principal callback.

    Host/origin defaults permit only this server's loopback port. A central host
    must explicitly supply its exact Host values and HTTPS origins. No CORS,
    cookies, ambient session auth, or bearer query parameters are supported.
    """
    page = Path(__file__).with_name("exchange.html").read_bytes()
    script = re.search(rb"<script>(.*?)</script>", page, re.S).group(1)
    script_hash = base64.b64encode(hashlib.sha256(script).digest()).decode("ascii")

    class Handler(BaseHTTPRequestHandler):
        protocol_version = "HTTP/1.0"

        def setup(self):
            super().setup()
            self.connection.settimeout(5)

        def log_message(self, *_args):
            pass  # No payloads, identifiers, bearer tokens or query strings.

        def reply(self, status, payload, *, html=False):
            body = payload if html else canonical(payload).encode("utf-8")
            self.send_response(status)
            self.send_header("Content-Type", "text/html; charset=utf-8" if html else "application/json; charset=utf-8")
            self.send_header("Content-Length", str(len(body)))
            self.send_header("Cache-Control", "no-store")
            self.send_header("X-Content-Type-Options", "nosniff")
            self.send_header("Referrer-Policy", "no-referrer")
            self.send_header("Content-Security-Policy", "default-src 'none'; "
                             f"script-src 'sha256-{script_hash}'; style-src 'unsafe-inline'; "
                             "connect-src 'self'; base-uri 'none'; frame-ancestors 'none'; form-action 'self'")
            self.end_headers()
            self.wfile.write(body)

        def boundary(self):
            port = self.server.server_address[1]
            hosts = allowed_hosts if allowed_hosts is not None else (
                f"localhost:{port}", f"127.0.0.1:{port}", f"[::1]:{port}")
            origins = allowed_origins if allowed_origins is not None else tuple("http://" + h for h in hosts)
            host_headers = self.headers.get_all("Host", [])
            origin_headers = self.headers.get_all("Origin", [])
            if len(host_headers) != 1 or host_headers[0] not in hosts:
                raise Rejected("Host denied")
            if len(origin_headers) > 1 or (origin_headers and origin_headers[0] not in origins):
                raise Rejected("Origin denied")
            if self.headers.get("Sec-Fetch-Site") == "cross-site":
                raise Rejected("Cross-site request denied")

        def principal(self):
            auth = self.headers.get_all("Authorization", [])
            if len(auth) != 1 or not auth[0].startswith("Bearer "):
                raise Rejected("Credential required")
            principal = authenticate(auth[0][7:])
            if not isinstance(principal, Principal):
                raise Rejected("Credential denied")
            return principal

        def body(self):
            if self.headers.get("Transfer-Encoding") is not None:
                raise ValueError("Transfer encoding unsupported")
            lengths = self.headers.get_all("Content-Length", [])
            if len(lengths) != 1 or not re.fullmatch(r"[0-9]{1,8}", lengths[0]):
                raise ValueError("One bounded Content-Length required")
            length = int(lengths[0])
            if not 1 <= length <= MAX_BODY:
                raise ValueError("Body must be between 1 and 65536 bytes")
            if self.headers.get("Content-Type", "").lower() not in ("application/json", "application/json; charset=utf-8"):
                raise ValueError("Content-Type must be application/json")
            content = self.rfile.read(length)
            if len(content) != length:
                raise ValueError("Incomplete body")
            raw = content.decode("utf-8")
            payload = strict_json(raw)
            if not isinstance(payload, dict):
                raise ValueError("JSON object required")
            return raw, payload

        def do_GET(self):
            try:
                self.boundary()
                route = urlsplit(self.path)
                if route.path in (PORTAL, PORTAL + "/") and not route.query:
                    self.reply(200, page, html=True)
                elif route.path == API + "/published":
                    query = parse_qs(route.query, strict_parsing=True)
                    if set(query) - {"since", "include_legacy"} or any(len(v) != 1 for v in query.values()):
                        raise ValueError("Unsupported query")
                    since = query.get("since", ["0"])[0]
                    if not re.fullmatch(r"[0-9]{1,15}", since):
                        raise ValueError("Invalid version")
                    legacy = query.get("include_legacy", ["0"])[0]
                    if legacy not in ("0", "1"):
                        raise ValueError("Invalid legacy option")
                    self.reply(200, exchange.published(since=int(since), include_legacy=legacy == "1"))
                elif route.path == API + "/queue" and not route.query:
                    self.reply(200, {"submissions": exchange.queue(self.principal())})
                elif re.fullmatch(re.escape(API) + r"/submissions/[a-zA-Z0-9_-]+", route.path) and not route.query:
                    self.reply(200, exchange.get_submission(self.principal(), route.path.rsplit("/", 1)[1]))
                else:
                    self.reply(404, {"error": "Route not found"})
            except Rejected:
                self.reply(403, {"error": "Request denied"})
            except (ValueError, TypeError, KeyError, UnicodeError, RecursionError):
                self.reply(400, {"error": "Invalid request"})
            except Exception:
                self.reply(500, {"error": "Operation failed"})

        def do_POST(self):
            try:
                self.boundary()
                principal = self.principal()
                route = urlsplit(self.path)
                raw, payload = self.body()
                if route.query:
                    raise ValueError("Query parameters unsupported")
                if route.path == API + "/submissions":
                    keys = self.headers.get_all("Idempotency-Key", [])
                    if len(keys) != 1 or not re.fullmatch(r"[a-zA-Z0-9_-]{1,100}", keys[0]):
                        raise ValueError("Idempotency-Key required")
                    self.reply(201, exchange.submit(principal, raw, keys[0]))
                elif re.fullmatch(re.escape(API) + r"/submissions/[a-zA-Z0-9_-]+/review", route.path):
                    if set(payload) - {"decision", "reason", "expected_version", "classification"}:
                        raise ValueError("Unsupported review fields")
                    if not {"decision", "reason", "expected_version"} <= set(payload):
                        raise ValueError("Missing review fields")
                    self.reply(200, exchange.review(principal, route.path.split("/")[-2],
                        payload["decision"], payload["reason"], payload["expected_version"],
                        classification=payload.get("classification", "expert_reviewed")))
                else:
                    self.reply(404, {"error": "Route not found"})
            except Rejected:
                self.reply(403, {"error": "Request denied; check permissions, submission and version"})
            except (ValueError, TypeError, KeyError, UnicodeError, RecursionError):
                self.reply(400, {"error": "Invalid request"})
            except Exception:
                # Transaction failures must never disclose SQL or submitted data.
                self.reply(500, {"error": "Operation failed; no publication confirmed"})

    return Handler


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--init-credentials", type=Path, help="Create a private local fixture and print its new bearer credentials")
    parser.add_argument("--database", type=Path)
    parser.add_argument("--foundation", type=Path)
    parser.add_argument("--credentials", type=Path)
    parser.add_argument("--port", type=int, default=8765)
    args = parser.parse_args()
    if args.init_credentials:
        tokens = create_local_credentials(args.init_credentials)
        print("Local fictional review roles only; no professional credentials verified.")
        print("Store these secrets privately; they are displayed only on creation.")
        for role, token in tokens.items():
            print(f"{role}: {token}")
        return
    if not all((args.database, args.foundation, args.credentials)):
        parser.error("--database, --foundation and --credentials are required to serve")
    exchange = Exchange(args.database, args.foundation)
    server = ThreadingHTTPServer(("127.0.0.1", args.port), make_handler(exchange, FileCredentials(args.credentials)))
    print(f"Local Botanical Exchange: http://127.0.0.1:{server.server_port}{PORTAL}")
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass
    finally:
        server.server_close()


if __name__ == "__main__":
    main()
