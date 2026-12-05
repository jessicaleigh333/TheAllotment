# Scoped enrollment and migration review plan

Issue #47 execution round, 2026-11-30. This plan is prepared while implementation
waits for independent review of the new encrypted-save generation boundary.
All scenarios use disposable fictional identities, local SQLite and software
credentials. There is no hardware authentication, remote enrollment or production
recovery claim.

## Proposed boundary

Extend the existing `Authority`; do not create another identity or Rune database.
The neighborhood owner's garden retains the same gardener rights as every other
garden. A separate administrative capability allows invitations; it does not
authorize another garden's wallet, private save or key. The existing aggregate
report principal remains read-only and separate from garden credentials.

Each independent participant first creates a fictional software recipient identity.
An invitation is bound to that recipient, the enroll action, one neighborhood and
an expiry. Redeeming requires both the invitation secret and the recipient's
independent credential. Acceptance consumes the invitation, claims one of nine
slots, creates the permanent Garden ID and posts its one starter grant in one
serialized transaction. A failed/full/expired acceptance consumes nothing.
Replacement credentials preserve the principal, Garden ID and grant receipt.

The authority must not accept private save roots, plaintext, recovery keys or
encrypted-save passwords. Save ownership remains at the client boundary. The
operator can administer the appliance but cannot obtain a participant's save key
through these APIs. Host-root access and a compromised unlocked client remain
outside this software ACL guarantee.

Enrolled garden commands carry an independently authenticated software host
credential and monotonically increasing authority epoch. IDs alone cannot spoof
the active host. A central authority route row is the single writer gate. Migration freezes
the old route, then commits a new target and epoch, then acknowledges activation.
No host may write while frozen or pending acknowledgment. An old host/epoch stays
denied after the target is active. Reopening an old neighborhood host cannot mint
or transfer independently. A stale copy of the central authority database is a
different unresolved production recovery threat, requiring an independent durable
high-water mark; SQLite tests do not establish distributed consensus.

This is route-only migration within the same nine-slot central neighborhood.
Moving membership between distinct neighborhoods needs destination reservations,
capacity and cross-neighborhood receipt transfer review. Before commit, only the
gardener may cancel a freeze and resume the old host at the newer epoch. After
commit recovery is forward-only; there is no source-revival operation.

## Required deterministic evidence (not yet run)

| Area | Acceptance scenario |
| --- | --- |
| Owner + eight | Owner gets one garden, eight invitees get independent credentials/Garden IDs; tenth acceptance denied without extra grant or consumed invite. |
| Invite binding | Wrong recipient, wrong secret, expired invite and replay rejected; exact expiry boundary deterministic. |
| Concurrency | Two redemptions of one invite have one winner; simultaneous final-slot acceptances have one winner and coherent ledger. |
| Credential replacement | Rotate/revoke inside transaction; old token denied, replacement preserves Garden ID/balance/grant; owner cannot rotate another gardener. |
| Private state | No save/key columns or save read endpoint; owner/report credentials cannot use gardener wallet/transfer/rotation. Integration verifies another secret cannot open authenticated ciphertext. |
| Migration | Active source works; freeze denies source and target; commit still denies both; target ack activates new epoch; old source/epoch and wrong target denied. |
| Recovery/races | Reopen after each phase preserves fence; concurrent freeze/write linearizes through authority transaction; failed transitions roll back. |
| Host spoofing | Host ID alone or a different host's credential cannot satisfy the fence; revoked host credentials cannot write. |
| Central clone limit | Two copied central SQLite authorities can each accept their copy of the same epoch; this expected limitation keeps connected/distributed deployment blocked. |
| Scope | Loopback HTTP remains aggregate GET only; no network mutations, balance import, hardware claims or public service. |

Implementation and final evidence will be appended after the save review gate.

## Implemented software boundary (2026-12-05)

The save boundary was independently reviewed at `e243aaa` with 27 passing tests
before enrollment implementation. `tools/founding_nine/enrollment.py` now extends
the same `Authority` and SQLite ledger; no second wallet or game save system was
introduced. The eleven deterministic enrollment tests cover the matrix above,
including an expected clone-fork demonstration. Existing nine authority tests
remain applicable, including actual subprocess rollback and loopback HTTP.

Run from the repository root:

```sh
python -m unittest tools.founding_nine.test_enrollment tools.founding_nine.test_service -v
```

Use a disposable temporary directory only. Library setup order is
`EnrollmentAuthority(path)`, `register_host()`, `bootstrap_owner(host_credential)`,
then independent `create_recipient()`, owner `invite(...)`, recipient `accept(...)`.
Keep the returned software credentials outside logs and Git. Accept retains the
recipient credential; `rotate()` revokes all that principal's prior credentials.
Owner invitation capability does not grant another participant's credential.
Enrolled `transfer()` requires both gardener and active host credentials plus
current epoch. Freeze increments the epoch before denying both writers; commit
leaves target pending; target acknowledgment alone activates it. Cancellation is
possible only before commit, and retains the increased epoch. Replays on stale
hosts are denied before looking up an earlier receipt.

The source has no private save/key inputs or file-reading API. Authenticated
ciphertext tests deny the owner's unrelated credential. This is an API/key
separation claim, not filesystem confidentiality from an appliance root operator
or unlocked-client compromise. Report access remains aggregate GET-only on
loopback, with authorization inside its coherent read transaction. No mutation
HTTP endpoint, live identity provider, remote transport or hardware credential
was added. Trusted fixture provisioning remains a test/admin library primitive;
it is not an admission endpoint.

All route safety relies on one current central SQLite coordinator. The test
copies that database and demonstrates both copies can accept the same epoch.
Therefore distributed activation, restoring central authority from stale backups,
and cross-neighborhood membership moves remain BLOCKED pending an independent
nonrollbackable epoch/quorum design, capacity/receipt handoff and security review.
Private offline saves cannot credit this authoritative ledger. F2 encrypted active
working saves and native Windows/removable-media acceptance remain incomplete.
