# Scoped private Steward reporting

Issues #47/#46, dependent on #52. This extends the existing fictional Authority,
SQLite ledger projection and loopback dashboard. It does not publish a connector
or a website, add a payment approval tool, or read private garden saves.

The trusted owner-report principal issues a random, hashed read-only grant with
`neighborhood.read`, `ledger.read`, or both. A gardener cannot issue one. Grants
expire after at most one hour and can be revoked by their issuing owner; revoking
all issuer credentials disables its grants. Authentication, expiry checks and
projection run in one read transaction. A report grant cannot transfer Runes,
read a wallet or approve payments. Credentials stay in Authorization headers,
never URLs, screenshots, repository files or browser storage.

`Steward(authority).issue(owner_credential, scopes, ttl=900)` returns the private
grant; `report(grant, start=..., end=...)` returns bounded aggregates. Window
boundaries are integer UTC seconds, start inclusive/end exclusive, at most31days,
and cannot request future records. Occupancy and balances are current cumulative
totals; transfer volume/count are committed ledger flows inside the requested
window. USD, subscriptions, backups and hardware health are unavailable. The
report omits Garden IDs, names, credentials, individual wallets and save data.
Small-cohort totals are owner-private; they are not approved public statistics.

`make_steward_server(steward, port=0)` reuses the existing loopback-only HTTP
transport. Authorized `GET /` renders the compact dashboard; `GET
/v1/steward/report?start=...&end=...` returns JSON. Unknown/duplicate queries,
unsupported scopes and expired credentials fail closed. There are no mutation
routes, cookies, CORS or request logs. Responses use no-store, restrictive CSP
and fixed schema/size; query paths are bounded. The library owns grant issuance
and revocation; the HTTP listener cannot grant itself authority.

Use the supplied Authority instance, including its transaction guard. The shared
`Authority._report(db)` helper preserves the existing reconciliation queries and
lets authorization and projection use the same snapshot. An ordinary Authority
report does **not** prove freshness against restored coordinator databases; use
the independently reviewed witness adapter for that boundary. The dashboard
explicitly marks distributed coordinator freshness unavailable.

## Actual evidence and remaining gates

Seven tests cover scopes/roles, exact expiry, per-owner revocation, issuer
revocation, half-open flows, tamper detection, bounded inputs, private-field
absence, actual loopback read-only methods and no-store responses. The default
sandbox denied socket creation on the HTTP case; the identical case passed with
approved loopback execution. Independent review reproduced an expiry-after-admission-wait bug; sourcebeadce9 fixes it by sampling time after the first authenticated snapshot read. A regression now rejects grants expiring during witness admission or database lock waits. Empty unknown queries are rejected. Independent actual witness composition checked guarded grant/report/revoke and stale-clone projection denial. Existing enrollment tests passed11/11. The actual
authorized800×480 Chromium capture has eight cards and no vertical overflow:
[dashboard](../ai-handoff/evidence/steward-round3/dashboard.png).

This is a library/API contract, not secure remote OAuth or an installed ChatGPT
connector. Production still needs owner WebAuthn/OAuth integration, rate limiting,
trusted TLS/RP origin, credential lifecycle operations, audited read grants,
retention and independent security review. No payment approvals are exposed to
Steward. Physical appliance health, real USD records and external connector
publication remain gated. Native and production acceptance are not implied by
the virtual browser screenshot or local tests.
