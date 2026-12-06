# Coordinator restore and financial consistency witness contract

Issue #47 / economy #46, execution round 3. This is an opt-in fictional library
prototype extending #52's existing Authority, not a running distributed service.
Existing base fixtures remain available for isolated tests. No production
activation, network service, automatic migration or release is performed.

## Existing failure and chosen safety boundary

#52 demonstrated that copying the central SQLite database permits independent
copies of the same garden route epoch to spend. A garden route epoch stored in
the copied database cannot establish which coordinator copy is current.
`tools/founding_nine/coordinator.py` adds a separate **coordinator incarnation**
and acknowledged logical-state head. It never substitutes that incarnation for
an enrolled garden's independently checked host credential and route epoch.

`FencedAuthority` inherits all existing Authority commands and overrides the
connection boundary. `Witness` owns the current epoch, hash of a random 256-bit
runtime token, acknowledged state digest and an optional pending digest. The
runtime token is returned to the trusted operator, retained in process memory and
never stored in the coordinator database or returned in reports. SQLite witness
storage is created explicitly, separately from coordinator backups. Missing
witness files are opened with `mode=rw` and fail closed; they are not recreated.

A real deployment would require an authenticated, independently operated,
durable witness/control plane (or consensus-backed transaction store) outside the
coordinator's rollback domain. The local witness file exercises the contract;
it provides **no** protection if the witness itself is copied, rolled back or
controlled by the same hostile root operator. The tests deliberately reproduce
that remaining fork. Connected/distributed deployment stays blocked.

## Mutation ordering and recovery

Each fenced mutation follows this order:

1. Acquire an exclusive witness transaction, validate current runtime epoch/token,
   and reject any unresolved pending mutation.
2. Acquire the coordinator transaction, verify its complete logical-state digest
   equals the acknowledged witness head, and reconcile the existing Rune ledger.
3. Run the existing command, including its actor/host/route admission, account
   changes, postings, immutable receipt and idempotency checks in that transaction.
4. Reconcile the post-state; durably reserve its digest as witness `pending`.
   No other fenced reader/writer or activation can proceed while pending exists.
5. Commit the coordinator, then acknowledge only that exact pending post-state
   in a new witness transaction. Return the command result after acknowledgment.

Both stores use SQLite `synchronous=FULL` in these local tests. There is no claim
of an atomic commit spanning two independent databases. Ordering intentionally
sacrifices availability rather than accepting a potentially stale authority:

| Failure point | Result and permitted recovery |
| --- | --- |
| Command rejection or death before reservation | Coordinator rolls back; no witness reservation; retry is safe. |
| Death after pending reservation but before coordinator commit | Old state is rejected; activation and unsafe clearing are forbidden. The expected post-state may be unavailable. This prototype remains blocked for manual investigation. |
| Death after coordinator commit but before acknowledgment | Reads and writes stop. Trusted offline operator `Witness.recover_committed(path)` can finish only if the reconciled database exactly matches the reserved post-state. It rotates the runtime token/epoch; an earlier backup is rejected. |
| Acknowledged command whose response was lost | Same actor/key/payload returns the original immutable receipt; no second debit or issuance. |

The operator ceremony is a privileged Python API, not an HTTP endpoint or
permission held by an ordinary garden/report credential. There is no automatic
election, timeout-based self-promotion, clear-pending command, arbitrary balance
repair or adoption of an unmatched backup. Losing all exact post-state copies
can therefore strand the lab. No recommendation to repair production data follows
from these fixtures.

## Reads, extension integration and limits

Fenced reads retain the witness lock during the caller's read boundary, reject a
stale or pending coordinator, and set `PRAGMA query_only=ON`. Existing wallet and
aggregate report methods retain their own coherent read transactions. Raw file
access or using an unfenced Authority against the database is outside the gate;
all production command paths would need enforced exclusive mediated access.

The digest includes SQL schema, all tables (including inventory extensions),
typed values and blobs. It is a local full-state SHA-256 fingerprint, not a
signed audit receipt, Merkle log, privacy export or scalable replication scheme.
The ledger reconciliation requires zero-sum balances, two balanced postings per
receipt and account totals matching postings. New trusted schema must be
initialized before bootstrap, or changed through the witnessed transaction seam.
Never use `executescript` or commit inside a command's yielded transaction.

An inventory extension may compose `InventoryMixin, FencedAuthority` and use
`self.connection(write=True)` for the entire inventory and Rune mutation. It must
not open a bare Authority internally. Proposed combined inventory/fence tests
remain a separate integration result, not implied by the standalone tests below.

## Reproduce using disposable fixtures only

```python
from pathlib import Path
from tools.founding_nine.service import Authority
from tools.founding_nine.coordinator import Witness, FencedAuthority

# Choose a fresh private temporary root; never point this at existing saves.
root = Path('/tmp/allotment-witness-example')
root.mkdir(mode=0o700)  # Existing root is refused by this example.
fixture = Authority(root / 'coordinator.sqlite3')
a = fixture.provision_garden()
b = fixture.provision_garden()
witness = Witness.bootstrap(root / 'independent-witness.sqlite3', fixture.path)
lease = witness.activate(fixture.path)
current = FencedAuthority(fixture.path, witness=witness, lease=lease)
current.transfer(a['credential'], b['garden_id'], 10, 'fictional-example')
# Do not print/store credentials, lease tokens or fixture databases in reports.
```

The separate directory/file in this example represents an independent witness
trust boundary only for contract tests. Putting both files on one appliance does
not make either independently trusted or nonrollbackable.

```sh
python -m unittest tools.founding_nine.test_coordinator -v
python -m unittest tools.founding_nine.test_service tools.founding_nine.test_enrollment tools.founding_nine.test_coordinator -v
```

Fifteen new Linux tests cover successful transfer/retry/reopen; takeover and stale
incarnations; restored coordinator and balanced-state/schema tamper; unavailable
witness; rejected-command rollback; actual subprocess death after debit,
reservation, commit and acknowledgment; same-database overspend races; two cloned
coordinators sharing a witness; query-only reads; exact post-state recovery; and
an expected fork when the witness is cloned too. Combined baseline/enrollment
coverage includes the existing loopback-only HTTP test. Native Windows,
removable media, network partitions against a real consensus service, hardware
root of trust, untrusted plugin code and production-scale hashing are NOT_RUN.

## Next acceptance gates

- Independently review the witness/control-plane trust, retention and recovery
  protocol and select a genuine separate durable deployment design.
- Integrate inventory and WebAuthn command paths under the same fence; test real
  network partitions, operator revocation, schema upgrades and backup drills.
- Define bounded audit/checkpoint formats and scale budgets rather than hashing
  all tables for each command; retain idempotent receipt history through upgrades.
- Keep restored coordinator/witness pairs and raw database access outside any
  production authority claim until enforced and independently verified.
