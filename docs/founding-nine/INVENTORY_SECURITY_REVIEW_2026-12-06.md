# Independent inventory and witness-boundary review

Review scope: issue #47/#46 fictional authoritative inventory, source `2646f47` (`tools/founding_nine/inventory.py`), composed in a temporary independent check with coordinator source `a675cca`. This reviewer did not author either implementation or edit those source paths. This is internal development review, not production certification.

## Result

No blocking source or runtime finding for the documented library/single-authority scope. All 19 inventory tests passed independently on Linux. A separate temporary composition check passed the five additional scenarios below. These results do not authorize connected operation or establish that a separately copied witness is nonrollbackable.

## Reviewed invariants

- Issuance is a trusted fixture capability with globally unique source-event keys and a limited existing seed catalog. No player credential, private-save upload, local growth timestamp or offline harvest claim can issue a tradable asset through a user command. Production issuance provenance remains unspecified.
- Commands authenticate current credentials and host/epoch before retrieving idempotent results. Idempotency binds actor, command kind and payload. Historical receipt replay does not assert current ownership or repeat effects.
- One current owner and contiguous append-only custody history represent each stable asset ID. A unique reservation index blocks competing standing offers and gifts while reserved. Expired offers remain reserved until explicit seller cancellation; they are not executable offers or buyer-fund reservations.
- A sale requires distinct consenting seller and named buyer. Seller consent binds the current active credential set and route; rotation, revocation, host revocation or migration invalidates the offer. Buyer acceptance checks exact expiry, funds, balance bounds and current seller ownership.
- Buyer debit, seller credit, two-sided Rune postings/receipt, asset movement, sale settlement and idempotency result share the host authority's one write transaction. Injected exceptions and actual precommit process deaths roll back all projections together. The mixin's schema statements are individual `execute` calls inside write admission, avoiding `executescript` implicit commits.
- Reconciliation checks custody/source coverage, chain links, sale consent amount and matching buyer/seller postings, receipt actor, zero-sum account/posting conservation and foreign keys. Report output is aggregate-only. It is consistency checking, not a cryptographic audit against a hostile administrator.

## Independent verification

At exact inventory source `2646f47`:

```sh
python -m unittest tools.founding_nine.test_inventory -v
```

Observed: 19/19 PASS, including concurrent reserve/accept/cancel/overspend, credential and host revocation, migration, append-only guards, balanced ledger tampering, and three real subprocess deaths before commit.

An independent temporary script imported the frozen inventory module and coordinator source `a675cca`, instantiated `class Guarded(InventoryMixin, FencedAuthority)`, and performed these checks against fresh fictional fixtures:

1. Gift an issued seed asset; repeat the original trusted issuance event. Assert the same asset ID returns without duplicating or restoring original ownership. Gift it back to prepare the sale.
2. Bootstrap a separate witness from the complete fixture, activate its lease, and reserve a 200-Rune sale to the named buyer.
3. Inject an exception immediately after buyer debit through the witnessed inventory instance. Assert buyer balance remains 1,000 and inventory reconciliation remains true; the pending sale can still be accepted normally.
4. Copy the coordinator before acceptance. Settle the sale through the live instance; assert buyer 800, seller 1,200 and successful reconciliation. Assert a witnessed instance pointed at the stale copy is rejected before it can serve commands.
5. Gift the purchased asset onward, then repeat the original buyer's acceptance operation key. Assert the original receipt returns, the buyer remains at 800, and the third garden alone owns the asset.

Observed: all checks PASS. The temporary composition did not edit either author's source. Root integration should retain equivalent regression coverage when reconciling these branches.

## Required limits and next acceptance

The unfenced fixture must not be exposed as a connected service or reopened around a live witness. The trusted operator fixture API is not a user endpoint. Client saves and private Rune balances remain nonauthoritative; this prototype does not verify shared plant growth/harvest provenance. Offer expiry trusts server time. Identity recovery, actual multiplayer client integration, request limits and native deployment remain untested.

A copied/restored coordinator plus copied/restored local witness can still fork; no local SQLite test proves an external witness cannot roll back. Production needs independently durable witness/consensus custody, trusted recovery ceremonies, partition/fault testing and operational security review. Economic commands must always use the reviewed witness transaction boundary. No production payments, deployment, release or merge occurred in this review.
