# Garden Key WebAuthn verification lab

Issue #47, dependent on the scoped enrollment in draft #52. This opt-in Python library adds WebAuthn authentication to the existing fictional Authority database. It has no HTTP endpoint, public origin, live account adapter, USB serial-number check or physical-device provisioning.

## Standards and boundary

The pinned `fido2==2.2.1` package (`python-fido2`, Yubico) performs WebAuthn registration/assertion verification. The adapter supplies a fixed localhost RP ID and exact `http://localhost` origin, requires user verification and user presence, rejects cross-origin client data, and stores public COSE credential data separately from the permanent principal/Garden ID. References: [WebAuthn Level 3](https://www.w3.org/TR/webauthn-3/), [python-fido2](https://github.com/Yubico/python-fido2), [FIDO specifications](https://fidoalliance.org/specifications/).

There is **no hardware-backed authentication claim from these tests**. Registration uses attestation `none`; neither a virtual ES256 key nor an accepted UV flag proves tamper-resistant hardware. The adapter accepts standards-compatible passkeys, including implementations whose counters are always zero. Physical USB/NFC authenticators, browser/OS client integration, attestation trust roots/device policy, PIN/touch behavior and multi-PC/native Windows acceptance are NOT_RUN. No hardware was purchased. A future hardware policy must separately decide whether trusted attestation, non-exportable keys or synced passkeys are appropriate, then test actual devices. Do not label a normal USB file or serial number a hardware authenticator.

## Existing architecture integration

```python
from tools.founding_nine.service import Authority
from tools.founding_nine.webauthn_keys import GardenKeys
keys = GardenKeys(Authority(explicit_disposable_database_path))
```

The caller transports the returned `options` object through a future WebAuthn client and returns its response dictionary. `begin_registration(existing_gardener_bearer)` requires an enrolled garden and is a trusted software bootstrap for the first key. The existing admission/identity assurance is inherited, not solved here. After any key has ever been registered, registration requires both a valid current gardener bearer and a short-lived management grant obtained through a fresh `manage` assertion by a live registered key. There is no owner-report bypass.

`begin_authentication(principal_id)` / `finish_authentication(challenge_id, response)` verifies a live credential and rotates the principal's software bearer in the same Authority write transaction. Garden ID, wallet, asset identity and starter-grant receipt remain unchanged. That bearer is copyable; WebAuthn protects authentication and key-management entry points, not every later economic request. Use the existing transaction/fencing layer for authoritative operations. The adapter does not touch private saves or store their encryption/recovery keys.

Challenges are durable, random, action-bound, principal-bound, revision-bound and valid for 120 seconds. Consumption commits before verification so malformed or rejected responses cannot be retried. Credential changes invalidate pending challenges and management grants. Registration also rechecks its authorizing bearer at commit, so a revoked bootstrap bearer cannot finish a pending enrollment. Authentication counters update atomically with bearer rotation; concurrent duplicate completion has one winner. Non-zero counters must increase; zero-only authenticators remain valid as required by the standard. Counters cannot establish protection from synced credentials or a fully cloned coordinator database.

## Replacement and recovery

Keep a separately stored second authenticator. A fresh assertion yields a single-use 120-second management grant. Use that grant to register a replacement or revoke another active key. Revoking the last key is denied; replacement must be registered first. Old credentials stop authenticating; successful key login can recover a lost software bearer without changing the Garden ID or creating a new starter grant.

Loss of all registered authenticators fails closed. There is no owner, report-token, USB serial, private-save passphrase or garden-backup reset path. A real identity-verified recovery process, audited dual approval/cooldown and revocation across replicas must be specified before real users. Local save recovery keys belong to the independent persistence layer and must never be accepted as shared financial identity proof.

## Reproduce tests

Use a temporary environment and fictional data only:

```sh
python -m venv --system-site-packages /tmp/allotment-fido2
/tmp/allotment-fido2/bin/python -m pip install -r tools/founding_nine/requirements-webauthn.txt
/tmp/allotment-fido2/bin/python -m unittest tools.founding_nine.test_webauthn_keys tools.founding_nine.test_enrollment -v
```

The virtual ES256 fixture signs actual client-data/authenticator-data structures; tests run them through the maintained verifier. Coverage includes wrong RP/origin, cross-origin, missing UV/UP, wrong key/signature/challenge, expiry, response replay/concurrent completion, non-increasing and zero counters, scoped/expired management grants, replacement/revocation, stale credential generations, revoked bootstrap authorizers, unchanged Garden IDs/balances/grants and no private signing-key persistence. This is protocol/server verification evidence, not a physical-authenticator test.

## Open production gates

No browser-facing authentication endpoint, rate limiting, challenge retention/cleanup policy, robust transaction-bound economic step-up, real identity bootstrap/recovery, external witness binding, deployment RP/origin policy or native packaging is provided. The database/host administrator remains trusted. Cloning or rolling back both identity and coordinator records can revive historical keys; production needs the separately reviewed coordinator witness/recovery design. This library deliberately does not activate any online service or change existing fixture login by default.
