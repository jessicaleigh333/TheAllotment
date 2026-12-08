# Authoritative shared inventory contract prototype

Issues #47 / #46, dependent on scoped enrollment #52 and the coordinator-witness contract in #55. This is a
library-only extension of the existing authority database and Rune journal. It
does not modify the Godot game, its saves, catalog, botanical profiles, plant
identities, prices or local harvest/sale behavior. The 40,000-Rune production
greenhouse decision and explicit editor-only test price are unchanged.

## Authority and identity

`InventoryMixin` adds custody and sale records to the existing database. The
host authority's `connection(write=True)` owns every mutation and schema
statement; the mixin never opens another connection or calls `executescript`.
This allows the independently reviewed `FencedAuthority` transaction guard to
wrap the entire financial and inventory mutation. `FixtureInventoryAuthority`
is an explicitly unfenced disposable fixture; do not activate it as a connected
neighborhood server.

Each asset has a permanent random ID, a stable existing catalog ID, one original
issuance event and one current garden owner. Credential replacement does not
change asset, principal or Garden IDs. Custody sequence numbers and append-only
history link each move to its prior owner. Source events are unique across the
database; exact replays return the same asset, and changed payloads are rejected.

Issuance is deliberately limited to the **trusted local fixture** method
`issue_fixture_asset`, with `basil@seed` and `cosmos@seed` as its allowlist. No
player-token issuance route, game-save upload, locally claimed harvest, growth
timestamp, image, client price or caller-selected Rune credit is accepted.
Calling a library fixture method is an operator capability, not a gardener API.
There is no HTTP mutation interface. Production sources, growth/care validation,
attestations and shared harvest issuance still require a separately reviewed
model. Passing these tests does not convert private offline assets into shared
value, certify plant provenance or prove a host administrator honest.

## Commands and consent

- `transfer_asset`: owner-authenticated gift of one unreserved asset to an
  existing distinct garden. No Rune movement or account transfer occurs.
- `reserve_sale`: seller proposes a fixed positive integer price, a particular
  buyer and a bounded expiry. This reserves **the asset**, not buyer funds.
  A partial unique index permits only one outstanding reservation per asset.
- `accept_sale`: the named buyer authenticates and consents. In one existing
  authority transaction it checks funds/limits, debits buyer, credits seller,
  appends the existing two-sided Rune receipt, moves asset custody, marks the
  offer sold and records the actor-scoped operation result.
- `cancel_sale`: seller cancels an unconsumed reservation. Expired offers cannot
  be accepted; they remain locked until seller cancellation. Cancellation and
  purchase racing produce one winner.

Every user command checks current credentials and source host/epoch before
returning an idempotent result. An operation key is scoped to its authenticated
principal and binds command kind and payload. Exact retries return the original
result; another payload fails. Distinct simultaneous purchase keys cannot buy
the same offer twice. A retry of a settled purchase returns its historical
receipt even if its owner has subsequently gifted the asset onward; it does not
assert that the historical buyer still owns it.

Seller approval binds the active authority host/epoch and active credential set
when reserving. Host revocation, migration, self-revocation or credential
rotation invalidates that offer. The seller must cancel and reserve again with
current authorization. This intentionally requires reconfirmation after key
replacement instead of reviving old offers during later recovery. Revoked
tokens cannot replay old operation receipts. Source and target routes remain
managed by the existing enrollment/migration service; this extension creates no
second membership system.

## Reporting and recovery

`inventory` returns only the authenticated gardener's current asset IDs,
catalog IDs and custody sequences. `inventory_report` requires the existing
read-only report-owner credential and returns bounded aggregate counts and a
reconciliation flag, with no individual IDs, tokens, item listings or balances.
`reserved_count` includes expired/invalidated rows awaiting explicit seller
cancellation; it is not a count of executable offers or reserved funds.

Reconciliation checks issuance/current-custody coverage, contiguous sequences,
previous-owner links, sold offer/custody/receipt correspondence, exact buyer and
seller postings against the consented price, all existing account/posting
balances, zero-sum receipts and foreign keys. A balanced forged ledger amount
can therefore fail inventory reconciliation even when the old ledger-only
projection balances. These checks detect inconsistent stored projections; an
administrator replacing all history and code can defeat local checks. They are
not an independent audit signature.

SQLite rollback covers asset state, buyer debit, seller credit, receipt,
postings and idempotency record together. An exception or real process death
before commit leaves no partial custody or paid sale. Reopening preserves IDs
and receipts. Restoring/copying this database without an independent coordinator
witness is still unsafe: the unfenced fixture is intentionally not proof of
distributed split-brain prevention. The tested inventory/fencing composition must still receive independent
review before connected activation. The server's clock is trusted for offer
expiry; client clock values are not accepted. Secure time and witness recovery
remain operational acceptance gates.

## Run the disposable tests

From the repository root:

```sh
python -m unittest tools.founding_nine.test_inventory tools.founding_nine.test_inventory_fencing -v
```

All **24** cases pass on Linux/Python 3.12 (19 inventory cases and five actual witness-composition cases). They cover unique issuance, stable
asset custody, private-offline claim and owner-report role rejection, consented
peer sales, exact retries/payload mismatch, reservation exclusion, exact expiry,
invalid prices/limits, insufficient funds, concurrent overspend, simultaneous
duplicate accepts, reserve/cancel races, host/credential revocation, migration,
append-only guards, custody corruption and balanced financial tampering. Fault
tests roll back every settlement stage; three actual subprocess deaths after
buyer debit, completed settlement and operation recording prove recovery before
commit. The initial test run exposed a fixture error (enrollment deliberately
preserves its original credential); the corrected fixture uses that credential.
No runtime change was needed for that setup error. The five composition cases
run the actual `InventoryMixin, FencedAuthority` class: one atomic asset/Rune
settlement, old-database copy rejection, stale-incarnation receipt replay denial,
missing-witness failure without recreation, and actual process death after
coordinator commit followed by exact-poststate operator recovery. Recovering a
pre-sale snapshot is rejected; the committed sale is recovered once and its
retry does not charge again.

The test suite uses temporary fictional databases only and exposes no sockets.
No native Windows, real removable medium, actual multiplayer game adapter,
production load, remote authentication, payments, deployment or release was
tested. Remaining assignments are a vetted shared growth/harvest event model,
production-backed fencing and recovery, independent security review, and an
explicit Godot adapter that never imports unverified private balances/assets.

When composing the reviewed fencing branch:

```python
from tools.founding_nine.inventory import InventoryMixin
from tools.founding_nine.coordinator import FencedAuthority

class WitnessedInventory(InventoryMixin, FencedAuthority):
    pass
```

Prepare the schema and fictional fixture **before** witness bootstrap. Then use
the witness/lease initialization and activation instructions on that branch.
Do not reopen the same active database through `FixtureInventoryAuthority` or a
bare `Authority`: that would bypass its witness and is outside the trust model.
