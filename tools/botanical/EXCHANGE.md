# Botanical Exchange: local implementation and publication boundary

This increment implements Phase 1 and a local Phase 2 vertical slice. It extends
the existing botanical foundation, rather than replacing its registry, immutable
sources or reviewed overlays. See [architecture audit](../../docs/BOTANICAL_EXCHANGE_AUDIT.md)
for the inspected main, PR #64/#62/#59 and issue #60/#61 revisions.

## What runs

`exchange.py` bootstraps a separate SQLite database from an existing foundation
build opened read-only. All 18,553 existing field leaves receive explicit
`unknown` / `legacy_unverified` provenance at version 0, retaining their original
value, permanent plant ID, record key, source path, pointer and revision. Missing
units, contributors, reviewers and dates remain null; record-level URL leads are
not retroactively promoted to verified field evidence. A changed foundation
requires an explicitly reviewed rebase adapter. It cannot silently alter existing
provenance. PR #59's 1,000-ID source set builds successfully with the existing
foundation; that branch remains independent and unmerged.

Submissions retain the exact original JSON, normalized representation, authenticated
contributor/participation identity, idempotency key, fingerprint, timestamps and
review state. Assertions and review events are append-only. A publication transaction
assigns a monotonically increasing knowledge version; prior contextual assertions
remain available, with previous assertion IDs linked. Different environmental
contexts coexist. An exact-context disagreement queues for review. Publication
failure rolls back the transaction. Review requires an expected publication version.

Accepted contribution types cover new species/cultivars, corrections, missing data,
references, practitioner guidance, observations, photographs, experiments, procedural
parameters and simulation proposals. New identity proposals remain queued until a
reviewed identity adapter exists. Photographs are reference/metadata proposals;
binary uploads, image licensing checks and object storage are not implemented.
Structured experiment/model proposals are preserved as proposals, not executed.
V1 has a small explicit field vocabulary; arbitrary original leaf corrections can
be proposed through `missing_field`, but do not bypass the foundation overlay review.

## Validation and scientific meaning

The deterministic validator rejects duplicate JSON keys, nonfinite values, invalid
types/ranges/units, unknown fields and unrelated account/financial capabilities.
Metres/centimetres/millimetres and days/hours normalize to metres and days.
Names are checked against exact source scientific labels; this is not an accepted-name
or synonym authority. Family labels are not synonyms. Mismatches stay queued.
Transactionally serialized cross-contributor fingerprints detect duplicate normalized
claims; per-principal intake is limited to 30 submissions/hour. Issuer-side identity
proofing and distributed anti-spam controls remain production gates.

Only attributed numeric height observations with real-world date/site/environment,
claim-specific references and no detected conflicts or warning flags, plus reference
leads, can automatically publish. References retain `unverified` credibility and
`not_independently_checked` support. Automatic publication means sharing an attributed
observation/lead, never corroborating a scientific fact. AI observations are labelled
`ai_estimated`. Free text, absent evidence, ambiguous identity, instruction-like
content, safety claims and biological/model changes go to human review.

No URL is fetched and no model executes submission text. Instruction detection is
only a triage heuristic: the actual boundaries are inert data, an explicit field
allowlist, scoped authentication, no code execution, and escaped UI text. Fabricated
citations cannot be established as credible by their syntax, domain or excerpt.
Independent source resolution, credential verification and claim-support evaluation
are outstanding. These limitations are why automatic outputs remain unverified.

All eight confidence classes are represented: scientifically verified, expert
reviewed, practitioner guidance, community observed, AI estimated, simulation
derived, disputed and unknown. V1 refuses `scientifically_verified` publication
until an independently verified evidence adapter exists. Expert classification
requires a trusted human botanist identity; reviews cannot be self-reviews. AI
cannot receive human-review capability. Simulation-domain submissions require
simulation/database versions and remain `simulation_derived` after approval.

## Local portal and central mounting

See [local walkthrough](EXCHANGE_LOCAL.md). The book-style HTML portal and
`exchange_http.make_handler(exchange, authenticate, ...)` use the same service.
Contributors need no garden or game installation. The HTTP adapter accepts bearer
credentials via a trusted server callback returning a `Principal`; JSON submissions
cannot choose their contributor identity, scopes or reviewer authority.

Scopes are `botanical:submit`, `botanical:review` and `botanical:publish`.
The included local fixture issuer reads hashed opaque tokens from an external file
on every request, so revocation takes effect immediately. Tokens stay in browser
memory and are never logged or persisted by the page. The server bounds bodies,
validates Host/Origin, supplies a restrictive CSP, and exposes no financial routes.

Mount `/botanical-exchange` and `/api/v1/botanical-exchange` in the future central
website by injecting its existing identity issuer and exact host/origin policy.
Production TLS, account enrollment, verified expert credentials, service operation,
central authorization integration and a scalable paginated data API remain gates.
The existing central authority/Steward prototype is not imported or duplicated.
This component is currently loopback only; it is not a publicly deployed website.

## Signed knowledge packages and offline consumers

`updates.py` reuses the existing distribution RSA-2048/SHA-256 signer and maintained
`cryptography` dependency. Use a separate owner-controlled botanical signing key,
kept outside source. Pin the public key out-of-band in each consumer; never trust a
key supplied by an update. There is no production botanical key or live channel.
Key rotation/revocation distribution requires a separately reviewed trust policy.

Export a coherent complete projection or incremental projection from the service:

```python
from pathlib import Path
from tools.botanical.exchange import Exchange
from tools.botanical.foundation import canonical
exchange = Exchange("/tmp/exchange.sqlite", ".botanical-build/v1/botanical.sqlite")
Path("/tmp/snapshot.json").write_text(canonical(exchange.published()))
# For a delta, use the consumer's exact installed version:
# exchange.published(since=12)
```

```sh
python -m tools.botanical.updates package --projection /tmp/snapshot.json --key /private/botanical.pem --out /tmp/botanical-v1.signed.json
python -m tools.botanical.updates install --cache /tmp/knowledge-cache.sqlite --public-key /trusted/botanical-public.pem --package /tmp/botanical-v1.signed.json
python -m tools.botanical.updates read --cache /tmp/knowledge-cache.sqlite --public-key /trusted/botanical-public.pem
python -m tools.botanical.updates rollback --cache /tmp/knowledge-cache.sqlite --public-key /trusted/botanical-public.pem --expected-version 1
```

For an incremental package add `--base-version 12` to packaging a projection
exported with `since=12`; a full snapshot must use the complete projection.
Packages have an exact purpose, supported schema, version/base, assertion hash and
signature over exact bytes. Consumers reject wrong keys, changed versions,
downgrades, invalid bases and mutation/removal of immutable assertion history.
SQLite transactions atomically retain active/previous generations. Failed install
does not activate a partial dataset. Rollback changes only the local knowledge
pointer, records an audit event and retains the highest received version to resist
replay. It does not reverse central publication or erase history. A new higher signed
version can recover a rollback; old packages cannot automatically reactivate it.
Offline reads reconstruct and reverify the cached signed chain, detecting corruption.
Install a complete snapshot before exceeding 100 generations in a verification chain.
Unsupported older consumers retain their previous dataset; no connection is required
for reading accepted knowledge or continuing the game.

## Existing plants and future work

No Godot files, saves, procedural parameters, botanical inputs, financial ledgers,
account ownership or scheduled research processes are changed by this increment.
Knowledge publication does not activate a biological profile. Future #60/#61
adapters must pin simulation/profile/database versions per experiment and plant,
preserve chronological age and stable IDs, define explicit migrations and rollback,
and validate deterministic offline catch-up before applying parameter changes.

Phase 3 still needs the existing Field Guide's correction link, source/confidence
panels and public contributor credits. Contributor IDs/history exist here, but expert
profile pages, reputation, achievements and Rune rewards do not. Rewards remain
disabled; nothing can debit or mint currency.

Phase 4 has only the trusted three-participation-type identity foundation here:
human, collaborative and autonomous AI. Future scoped gameplay must call existing
authoritative commands, with ordinary growth/economic rules, rate/spending limits,
revocable credentials and owner oversight. No graphical client should be required.
The research registry, full control/experimental groups, replication and field-trial
review remain work items; the current experiment submission is a preserved proposal.

Phase 5 RootSpeak is reserved as a separately mounted versioned message service,
with sender/recipient authorization, standard audited encryption, unique message IDs,
expiry/replay checks, credential revocation and owner-authorized audit. It must not
bypass moderation, commerce or permissions. No communication transport or proprietary
cryptography is activated in this Phase 1/2 increment.
