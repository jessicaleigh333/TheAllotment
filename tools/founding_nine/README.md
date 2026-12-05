# Founding Nine local contract prototype

F1 software-only spike for #47/#46. Read the preceding [ADR](../../docs/founding-nine/ADR-001.md), [threat model](../../docs/founding-nine/THREAT_MODEL.md) and [implementation plan](../../docs/founding-nine/IMPLEMENTATION_PLAN.md) on the architecture branch/PR. This code depends on that proposed architecture. It does not change the Godot game or its saves, profile IDs, updater, local shop, plant growth, Diary or catalog.

Python 3.11+ standard library only. All records, people and Runes are fictional. SQLite tests local transactional constraints, not production authentication, a distributed ledger or deployment readiness. The database contains hashed random 256-bit software bearer credentials; they are copyable and have no hardware backing. Anyone controlling the database/host can change the service. Never use real credentials, personal data or payments here.

## Run and inspect

From the repository root, choose a fresh private directory outside the repository:

```sh
mkdir -m 700 /tmp/founding-nine-demo
python -m tools.founding_nine seed /tmp/founding-nine-demo/authority.sqlite3 /tmp/founding-nine-demo/credentials.json
python -m tools.founding_nine serve /tmp/founding-nine-demo/authority.sqlite3 --port 8765
```

The server binds only `127.0.0.1`. There is no host option or production launch configuration. The credential file is mode 0600 and is never printed. Keep it outside GitHub, screenshots and shared logs. Run this in another terminal to fetch the private read-only projection without putting a credential in the URL or process arguments:

```python
import json
import urllib.request
from pathlib import Path
fixture = json.loads(Path('/tmp/founding-nine-demo/credentials.json').read_text())
request = urllib.request.Request('http://127.0.0.1:8765/v1/steward/report',
    headers={'Authorization': 'Bearer ' + fixture['owner_report_credential']})
with urllib.request.urlopen(request) as response:
    print(response.read().decode())
```

`GET /` serves an accessible HTML status page using the same owner Authorization header; `GET /v1/steward/report` serves JSON. There is no browser login/token-entry UI yet. HTTP mutations, generic SQL, balance replacement, imports, mint/payment and registration routes are absent. No cookies or CORS are enabled; browsers must explicitly supply authorization. Loopback HTTP is only a lab transport. It is not an approved remote networking design. Do not reverse-proxy or expose this server.

The report shows cumulative fictional occupancy, Rune issuance/circulation, transfer count, definitions, timestamp and reconciliation status. USD data is explicitly unavailable. It omits player names, Garden IDs, credentials and individual wallet balances. Real reporting needs scoped OAuth, bounded date ranges, privacy/cohort rules, freshness and receipt reconciliation as specified in the ADR. This is the site/API contract pattern only, not a published ChatGPT connector or copied Scholarship Hunter backend.

## Commands and invariants

Trusted local fixture provisioning creates independent random principal/Garden IDs in slots 1–9. Capacity and slot uniqueness are checked within a serialized write transaction. Each newly provisioned fictional principal receives exactly 1,000 Runes once, recorded as a two-sided starter issuance with a unique grant record. Provisioning is deliberately unavailable over HTTP; identity admission and disposable-account abuse policy are not solved by nine slots.

`Authority.transfer(credential, destination_garden_id, integer_amount, operation_key)` derives its source wallet from the authenticated principal. The report owner has no garden-editing, transfer or mint role. A `BEGIN IMMEDIATE` transaction checks funds, changes both accounts, writes two postings and persists one receipt; errors and process crashes before commit roll back all of them. Positive bounded integer Runes only; booleans/floats, self transfers, missing recipients, insufficient funds and overflowing balances are rejected. A retry with the same principal/key/payload returns the original receipt; changed payload is rejected. Credentials are never written to receipts.

`Authority.rotate(existing_credential)` revokes that gardener's prior credentials and returns a fresh one while retaining the principal, Garden ID, balance and starter receipt. Revoked tokens stop working at the service. This is replacement while the old credential is available, not lost-key recovery. An owner-report credential cannot rotate another gardener. Reopening the same SQLite database preserves those invariants. There is no local-save balance upload or conversion of private harvests into verified Runes.

Receipts/postings have append-only SQL triggers. Reconciliation checks zero-sum balances, two zero-sum postings per receipt and every account's balance against its postings. A database administrator can bypass these local controls; independent audit and secure authority recovery remain production requirements. The original F1 baseline has no asset/inventory transfer, gardener mutation API, invitations, epoch migration, economy reversals, real auth/recovery, token expiry/rate limiting, durable audit export or PostgreSQL support. The scoped enrollment follow-up below adds invitations and central route epochs only. Those are separate F3/F4 acceptance work, not implied by passing SQLite tests.

## Actual verification

```sh
python -m unittest tools.founding_nine.test_service -v
```

Nine tests pass on Linux/Python 3.12, including two simultaneous final-slot requests; credential rotation/reopen and single grant continuity; actor-scoped retries and payload mismatch; parallel overspend and concurrent duplicate request; invalid numeric inputs/role denial; actual subprocess death after debit and subsequent rollback/reopen; append-only posting guards and balanced-account tamper detection; full posting/account reconciliation; and real loopback HTTP owner-only, read-only, no-private-fields checks. The sandbox initially denied socket creation (`PermissionError: Operation not permitted`); the identical suite passed with approved loopback execution outside that sandbox. No native Windows, public TLS, hardware, production concurrency or live deployment was tested.

The [fictional dashboard capture](../../docs/ai-handoff/evidence/founding-nine/dashboard.png) was rendered from the actual authorized loopback service in Chromium at 800×480 after one committed transfer between nine fixture gardens. Browser assertions confirmed nine slot indicators, 9,000 circulating Runes, reconciliation and a 426px body without vertical overflow. The first layout assertion found overflow; reduced spacing fixed it. The capture was reviewed for private data and contains only fictional aggregates. This demonstrates a compact software layout, not final display hardware or a fully monitored appliance.

## Scoped enrollment follow-up

The library-only enrollment extension and its precise central-coordinator limits
are documented in [the scoped enrollment report](../../docs/founding-nine/SCOPED_ENROLLMENT_REVIEW.md).
It adds fictional owner-plus-eight admission, recipient-bound expiring invitations,
self credential revocation and centrally fenced route migration. It does not add
HTTP mutations, distributed consensus, private-save access or production auth.
Run `python -m unittest tools.founding_nine.test_enrollment -v` for its eleven cases.
