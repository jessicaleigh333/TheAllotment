# Run the local Botanical Exchange

From the repository root, Python 3.10+ is sufficient for the portal. Build the
existing immutable botanical foundation once, then initialize private local
credentials outside Git:

```sh
python -m tools.botanical.foundation build --out .botanical-build/exchange-source
python -m tools.botanical.exchange_http --init-credentials /tmp/allotment-exchange-credentials.json
python -m tools.botanical.exchange_http --foundation .botanical-build/exchange-source/botanical.sqlite --database .botanical-build/exchange.sqlite --credentials /tmp/allotment-exchange-credentials.json --port 8765
```

Open `http://127.0.0.1:8765/botanical-exchange`. The credential initialization
command displays two new secrets once: contributor and reviewer. Store them
privately. Paste the contributor credential into the page to submit, or the
reviewer credential to inspect the queue. These are fictional local capability
fixtures; the reviewer label does not establish professional credentials.
Initialization refuses to overwrite a file and creates it with mode 0600.

For a working observation, use plant ID `apple`, contribution type Real-world
observation, field Observed height, a numeric value such as `120`, units
Centimetres, geographic/environment context, observation date, and a claim-specific
source URL/title/excerpt. Valid low-risk observations may publish as community
observed. A growth height correction waits for human review. General free-text
observations, identity proposals, practitioner advice, photographs, experiments
and model changes require further review. Attachments are reference URLs in this
edition; binary uploads are not implemented. Reopening the page clears the
credential. No game installation or garden ownership is required.

The local credential provider reloads the file for every request. Set an entry's
`revoked` to `true` to revoke it immediately. A host application replaces
`FileCredentials` with its existing trusted authentication callback; it must issue
the Principal's identity, type and scopes itself. Submitted JSON never grants roles.

## API component

`make_handler(exchange, authenticate, allowed_hosts=..., allowed_origins=...)`
provides the routes below. The host must supply exact Host values and HTTPS
origins when mounting centrally. Defaults accept this server's loopback port only.
The local CLI always binds to `127.0.0.1`. No public deployment is configured.

| Method and path | Requirement |
| --- | --- |
| `GET /botanical-exchange` | Local portal |
| `GET /api/v1/botanical-exchange/published?since=0` | Public new-contribution feed |
| `GET /api/v1/botanical-exchange/published?include_legacy=1` | Public complete snapshot, including unknown legacy provenance |
| `GET /api/v1/botanical-exchange/queue` | `botanical:review` bearer scope |
| `GET /api/v1/botanical-exchange/submissions/ID` | Contributor or reviewer; preserves original JSON |
| `POST /api/v1/botanical-exchange/submissions` | `botanical:submit`, `Idempotency-Key`, JSON body |
| `POST /api/v1/botanical-exchange/submissions/ID/review` | Human reviewer, review/publish scopes, JSON body |

Submissions use `schema_version: 1`, `submission_type`, `plant_id`, optional
`scientific_name`/`record_key`, and `claims`. Each claim contains `field`, `value`,
optional `units`, contextual `geography`/`environment`/`observed_at`, and
`references: [{url, title, excerpt}]`. Review bodies use
`{decision: "approved"|"rejected", reason, expected_version, classification}`.
Get the current edition from the published feed before review. A stale edition
fails without publication. See `exchange.py` for the strict field/type allowlist.

Responses and original submissions are rendered as inert text. Bearers are held
only in page memory; no cookies or local storage are used. Requests are bounded to
64 KiB, parse JSON strictly, reject cross-site origins/hosts and have a timeout.
The API never fetches submitted URLs, executes prose or touches game saves,
ledgers, ownership, accounts or rewards. Scientific verification is unavailable
until an independent evidence verification registry is integrated.

```sh
python -m unittest tools.botanical.test_exchange_http -v
```
