# Project Charter — fhir-hackathon-2027

> Level 0 document. Defines the whole project. Living, but revised rarely.
> Filled in from `process/templates/CHARTER.md`. See `process/PROCESS.md`.

## Now

> One-glance status. Claude keeps this current whenever an iteration's status
> changes. A fresh session reads this first to know where we stand.

- **Current iteration:** 006-tls-cert-byo (**done** 2026-12-30)
- **Step:** complete — the Web Gateway now resolves its TLS cert at **container start** (new `web-gateway/entrypoint.sh` wrapper that `exec`s the base image's compiled `/startWebGateway`): a bring-your-own CA-issued leaf cert mounted at `/certs` (`server.crt`+`server.key`) is used if present, else a self-signed cert is generated (CN/SAN from `TLS_HOST`), else the existing one is kept. Private key never baked into the image; BYO swap needs only a recreate (no rebuild). `TLS_HOST` (`.env`) is one knob for the self-signed identity + the compose network alias. Optional `/certs:ro` mount is commented-out by default (zero-config preserved). All three modes verified live against the rebuilt stack. See `iterations/006-tls-cert-byo.md` → **Verify**.
- **Next action:** start **iteration 007** — elicit its goal and write the iteration doc. Backlog intentionally open (participants' needs drive it); confirm scope at the elicit gate before drafting. — Carry-over (from 002, not a bug): organizer accounts (`anssi` etc.) carry the forced-password-change flag, so they 401 on Basic auth until changed via a browser portal login; `_SYSTEM`/`sys` works.

## Purpose / goal

Provide a working **FHIR R4 server** for the participants of the **Self Reported
Data Hackathon 2027**. It is shared infrastructure the teams build *against*, not a
single app: during the event, participants point their own apps at this server to

1. **demonstrate FHIR integration** — show their app can exchange data with other
   systems over a standard FHIR API; and
2. **persist data** — use the server's FHIR repository as the backing store their
   app reads and writes as needed.

The audience is hackathon teams of varying FHIR experience, so the server should be
easy to reach, predictable, and demonstrably standards-compliant. This is a
**hackathon demo/prototype**: a compelling, working demo matters more than
production hardening.

## Scope

**In scope:**
- A reachable FHIR R4 endpoint participants can call (`/fhir/r4`).
- FHIR resource persistence via the IRIS for Health FHIR repository.
- The container stack to run it (IRIS + optional Web Gateway), edition-agnostic.
- Generic FHIR — resource-agnostic; no single clinical scenario is privileged.
- Further capabilities added **one iteration at a time** as the event's needs become
  clear (see backlog — intentionally open).

**Out of scope (unless a later iteration pulls it in):**
- Production hardening (HA, performance tuning, real credential management).
- A participant-facing application or UI — teams bring their own apps.
- A fixed feature set / deadline-driven scope cut — "2027" names the event, there is
  no hard delivery date driving the work.

## Technical design

An InterSystems IRIS for Health FHIR R4 server, delivered as a two-container Docker
stack. Image build *is* the install; container start *is* the wiring. Detail that
the code already expresses (install chain, message conversions) lives in the class
docs under `src/`; this section is the shape those build toward.

### Components

| Component | Responsibility |
|-----------|----------------|
| Container stack (`Dockerfile`, `compose.yaml`, `build/`, `startup/`) | Build the image (create DB/namespace, import + compile `src/`), then on each start install the endpoint and bring the production up — idempotently. |
| `FHIR.ServerSetup.Installer` | Thin, idempotent `%Status` wrapper over HS install primitives; takes the CPF-created namespace to a working `/fhir/r4` endpoint. |
| `FHIRSERVERPKG.FoundationProduction` | The interop production: `FHIR_API` service → `FHIR_Repository` operation. |
| `FHIR.Interop.*` | Journaled-message variant of the HS FHIR interop path — payloads stored inline (resendable, Message-Viewer-visible) instead of in transient QuickStreams. |
| Web Gateway (`web-gateway/`, optional) | Apache front end: HTTPS termination + HTTP proxy to IRIS; gated by the compose `gateway` profile. |

## Key decisions

- **Shared server, not an app** — the deliverable is infrastructure participants
  build against; design for reach, predictability, and standards-compliance over
  any one use case.
- **Generic / resource-agnostic** — don't privilege a clinical scenario; keep
  examples resource-neutral so any team's data fits.
- **Journaled interop messages** — inline journaled payloads (over stock
  QuickStreams) so FHIR traffic is visible in the Message Viewer and resendable,
  which aids both demos and debugging during the event.
- **Open backlog, one iteration at a time** — concrete capabilities are specced as
  the event's needs surface, not planned up front; no hard deadline forces scope.
- **Demo clarity wins over deep-module hygiene** — when the two conflict, keep each
  demonstrated example self-contained and readable rather than factoring it behind a
  thin deep interface. See the architecture-hygiene iteration note in
  `process/PROCESS.md`.

## Iteration backlog

> Intentionally open — participants' needs drive new iterations, added one at a time.

1. 001-charter — write this charter. *(done)*
2. 002-connectathon-admins — four named %All admin accounts (anssi, janne, kalle,
   mikael) provisioned at startup, password `muuta`, forced change on first login.
   *(done — users created OK on a real restart)*
3. 003-web-ui — organizer admin landing page: a `%CSP.Page` served from IRIS under
   the existing FHIRSERVER interop app, organizers-only (browser login), with the
   two portal links (Users/Security, Production config) and the portal-flavored
   styling. *(done — reopened and redesigned on `%CSP.Page`, trimmed from the
   original HTMX+placeholder scope after the `%CSP.REST` build gave browsers no
   login page.)*
4. 004-participant-accounts-ui — `Hackathon.Participants` page: lists participants
   (role exactly `%DB_FHIRSERVER`) and provisions a new one from a username alone
   (4-letter all-caps one-time password, `%DB_FHIRSERVER` grant, forced first-login
   change) over `Setup.Accounts.CreateUser`. *(done)*
5. 005-participant-welcome — `Hackathon.Welcome` page: a participant-facing landing
   page (congratulations, FHIR base address, Basic-auth-only notice, shared-repository
   etiquette, copy-ready metadata + Patient-search `curl` examples, FHIR-interactions
   docs link), linked from the admin console. *(done)*
6. 006-tls-cert-byo — Web Gateway TLS cert resolved at container start: bring-your-own
   CA-issued leaf cert (mounted `/certs`) if present, else self-signed (CN/SAN from
   `TLS_HOST`), else keep existing. Key never baked into the image; BYO swap needs only
   a recreate. Keeps the zero-config self-signed default. *(done)*
7. _(future)_ — added as needs become clear.

## Status log

- [x] 001 — charter
- [x] 002 — connectathon-admins
- [x] 003 — web-ui *(done 2026-12-29 — redesigned on `%CSP.Page`, trimmed to the 2-link landing page; the `%CSP.REST` build gave browsers no login)*
- [x] 004 — participant-accounts-ui *(done 2026-12-29 — `Hackathon.Participants` list + create-from-username, one-time password, `%DB_FHIRSERVER` + forced change)*
- [x] 005 — participant-welcome *(done 2026-12-29 — `Hackathon.Welcome` participant landing page: base address, Basic-auth notice, shared-repo etiquette, copy-ready curl examples, docs link)*
- [x] 006 — tls-cert-byo *(done 2026-12-30 — Web Gateway TLS cert resolved at start via `entrypoint.sh`: BYO CA-issued leaf (`/certs` mount) / self-signed (`TLS_HOST`) / keep; key never in the image; zero-config default kept; all three modes verified live)*
