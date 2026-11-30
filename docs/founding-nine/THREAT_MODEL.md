# The Founding Nine threat model

2026-11-30 · Design review baseline for #47/#46. Local spikes use fictional data only. No claim of production security certification.

## Assets, adversaries and boundaries

Protect independent Garden ownership, encrypted private state/recovery keys, verified inventory, Rune conservation, service/admin credentials, audit evidence and the owner's personal network. Adversaries include a thief copying a USB; a malicious player modifying the Windows client/time/save; a compromised or dishonest neighborhood operator with root; a hostile guest or invited caregiver; a network attacker; a compromised backup provider; and a mistaken/compromised central operator. Physical possession and owner-admin roles do not imply authority over gardeners' private state.

Boundaries: locked USB → unlocked Windows process; client → neighborhood; neighborhood → central authority; garden visitor → owner; display → admin; application → database; encrypted backup → restore; service reports → ChatGPT. Central authority and player's unlocked host are residual trusted computing bases. Protecting against hostile client/root while granting them offline access has limits.

| Threat | Required control / failure behavior | Acceptance evidence before exposure |
| --- | --- | --- |
| Stolen/cloned storage; guessed unlock | AEAD + slow bounded KDF, separate recovery secret; server credential revocation; offline files cannot be remotely erased | Wrong key, bit flip, truncation, format/identity substitution fail; token replacement preserves same Garden and grant |
| Host malware reads unlocked keys | User presence for valuable operations; minimal token lifetime; no privileged secrets on USB; disclose host trust | Native authentication/lock/logout/credential-removal tests; encryption does not claim protection while unlocked |
| Spoofed garden/ID or invitation replay | Server ownership map, recipient/action bound expiring single-use invite, atomic slot claim | Concurrent final-slot claim has one winner; copied/expired invite rejected; ID alone grants nothing |
| Appliance owner takes gardener rights | Separate service/appliance/garden roles; all garden mutation APIs authorize principal and action | Cross-garden writes and admin garden edits denied; recovery is not appliance-root permission |
| Compromised host mints global wealth | No neighborhood mint/import balance API; authority validates commands and inventory provenance | Local balances, fake harvest, restored ZIP, forged receipt and duplicate source event cannot credit shared wallet |
| Replay, parallel spend, duplicate approval | Serializable transaction/locking, idempotency key + request hash, unique external reference, transactional postings/inventory | Same retry yields one receipt; changed payload fails; parallel overspend admits at most affordable operations; crash rollback leaves no partial entries |
| Duplicate inventory or split-brain migration | Unique assets/reservations; authority epoch; freeze/commit/ack migration; no autonomous shared offline writes | Two sellers or two hosts cannot spend the same asset; failure at each migration phase preserves one active writer |
| Home network pivot or SSRF | Dedicated VLAN/router ACLs, no personal LAN routes/UPnP; constrained gateway; outbound allowlist | Probe both directions including IPv6/private/link-local/management and DNS rebinding; failed isolation blocks deployment |
| Internet MITM, stolen session, brute force | Verified TLS, audience-bound short sessions, rotation/revocation, MFA for admin, rate limits | Certificate failure closed; revoked/replayed token denied; CSRF/origin checks for browser admin; no token in URL/logs |
| Kiosk reveals secrets or executes edits | Dedicated aggregate read-only projection; kiosk lock; separate admin session | Physical input cannot approve payment, claim garden, export names or browse arbitrary origin |
| Backup rollback, key loss or ransomware | Authenticated versioned ciphertext, separate offline recovery copy, generation validation, restore into new location | Full and interrupted restore drill; old online balance never reimported; destroyed key case documented honestly |
| Unsafe updater or schema rollback | Existing pinned release signatures/hash/path checks; data outside immutable versions; separate migration gate | Existing launcher hostile archive/HTTP interruption tests plus native two-build save continuity and downgrade compatibility |
| Report data exfiltration/prompt injection | Owner scope, allowlisted aggregates, no general query/write tool, redaction/cohort suppression | Anonymous/wrong-role/wrong-audience denied; adversarial text cannot change scope; report totals reconcile |
| Authority compromise or lost database | Least privilege, distinct mint/admin/read roles, append-only audit, independent encrypted backups and reconciliation | Restore drill with receipt high-water marks; audit gap alarm; approved recovery epoch prevents stale authority restart |
| Resource exhaustion/untrusted files | Bounded payload/KDF/archive/query sizes, parser validation, quotas, timeouts | Oversized malformed input rejected before allocation/extraction; no traversal/symlink overwrite |

## Security gates and open risks

1. Software prototype: loopback only, fictional principals and Runes, no secrets from real accounts, no game save writes. SQLite proves local atomicity constraints only; it does not demonstrate production authentication or distributed consistency.
2. Portable encryption: an export spike is not an encrypted working-save implementation. Require native Windows/removable filesystem interruption, safe-eject, multi-PC/drive-letter and full key-loss/restore checks before physical distribution claims.
3. Connected lab: implement and independently review real authentication/recovery, API ACLs, verified inventory, epoch migration and network segmentation. Test PostgreSQL contention/crash behavior, host compromise, audit/restore and update trust. No external listening service until authorized.
4. Real economy and reports: fictional payment prototype first. Live Venmo model remains contingent on terms/legal/platform verification in #46, independent security review and explicit owner approval. ChatGPT remains read-only and cannot approve payments. Connector publication and paid cloud backup each have separate consent/approval gates.
5. Release: native Windows installer/update/rollback and production artifact verification in #30 remain open until evidence exists; no automatic deployment, main merge or release publication. Do not use production signing keys for fixtures.

Unresolved decisions: final hardware/authenticator packaging, recovery governance when a gardener loses every secret, trusted central service operator/hosting cost, router isolation availability, protocol for verified offline value, and production backup retention. These block dependent production features, not local gardening or lab prototypes.
