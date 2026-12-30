# fhir-hackathon-2027

A shared **FHIR R4 server** for the participants of the **Self Reported Data
Hackathon 2027**. It is infrastructure the teams build against
during the event, participants point their own apps at this server to

1. **persist data** — use the server's FHIR repository as their backing store, and
2. **demonstrate FHIR integration** — exchange data with other systems over a
   standard FHIR API.

It runs as a two-container Docker stack built on **InterSystems IRIS for Health**:

- **`iris`** — the IRIS for Health instance hosting the FHIR R4 endpoint
  (`/fhir/r4`) and its repository, in the `FHIRSERVER` namespace.
- **`web-gateway`** — an Apache Web Gateway in front of IRIS that terminates HTTPS
  and proxies HTTP. Optional, gated by the compose `gateway` profile
  (`COMPOSE_PROFILES` in `.env`); on by default.

> Architecture, conventions, and the development process live in `CLAUDE.md`,
> `process/PROCESS.md`, and the class docs under `src/`.

## Contents

- [Endpoints](#endpoints)
- [Containers](#containers)
- [Working inside the container](#working-inside-the-container)
- [Deploying to production](#deploying-to-production)
- [Notes](#notes)

## Endpoints

With the gateway profile on (the default):

| URL | Purpose |
|-----|---------|
| `http://localhost:58041/fhir/r4/metadata` | FHIR R4 endpoint (HTTP, via gateway) |
| `https://localhost:58042/fhir/r4/metadata` | FHIR R4 endpoint (HTTPS, self-signed cert) |
| `http://localhost:58041/csp/sys/UtilHome.csp` | Management Portal (via gateway) |
| `http://localhost:58041/csp/healthshare/fhirserver/Hackathon.AdminConsole.cls` | Organizer admin console (portal links) |

Default credentials: **`_SYSTEM`** / **`sys`** (demo instance password).

## Containers

All commands run from the repository root.

### Build

```bash
docker compose build
```

The image build *is* the install: it creates the `FHIRSERVER` database + namespace,
imports and compiles everything under `src/`, and aligns the `CSPSystem` password
with the Web Gateway. A broken build fails the image rather than shipping.

### Start

```bash
docker compose up -d
```

Builds if needed, then starts the stack detached. Container start *is* the wiring:
it installs the `/fhir/r4` endpoint, starts the interop production, and binds the
endpoint to the FHIR business service — idempotently, on every start.

To rebuild and start in one step:

```bash
docker compose up -d --build
```

### Stop

```bash
docker compose stop
```

Stops the containers but keeps them (and their state). Start again with
`docker compose start` or `docker compose up -d`.

### Reset (rebuild from scratch)

```bash
docker compose down        # remove containers
DOCKER_BUILDKIT=1 docker compose up -d --build   # rebuild image + recreate
```

`down` removes the containers; the following `--build` reimports `src/` and recreates
a clean stack. Use this when you want to discard in-container state and start fresh.

## Working inside the container

The IRIS container is named **`fhir-hackathon-2027`** (service `iris`).

### Management Portal

Open <http://localhost:58041/csp/sys/UtilHome.csp> and log in as `_SYSTEM` / `sys`.
(Over HTTPS: <https://localhost:58042/csp/sys/UtilHome.csp> — the cert is
self-signed, so accept the browser warning.)

### Shell (bash) session

```bash
docker exec -it fhir-hackathon-2027 bash
```

### IRIS terminal session

From the host directly:

```bash
docker exec -it fhir-hackathon-2027 iris session IRIS
```

Or, once inside a bash session in the container:

```bash
iris session IRIS
```

To start in this project's namespace, pass it:

```bash
docker exec -it fhir-hackathon-2027 iris session IRIS -U FHIRSERVER
```

## Deploying to production

The defaults are tuned for a zero-config local/hackathon run: a well-known instance
password, forced-change demo organizer accounts, and a self-signed TLS cert. Before
putting this on a real machine with a DNS name, work through the checklist below.

### 1. Change the instance password (`sys` → something safe)

The demo instance password is **`sys`**, and it appears in **three files** that must
stay in agreement — the IRIS instance, the `CSPSystem` account it aligns, and the Web
Gateway that authenticates with it. Change all three together:

| File | What to change |
|------|----------------|
| `build/build.cpf` | `PasswordHash=…` — the hashed **instance** password. Do **not** paste a plaintext password here; generate a hash (see below) and replace the whole line's value. |
| `build/build.script` | `Set pwProps("Password")="sys"` — the plaintext password the build assigns to the **`CSPSystem`** account, which must match the instance password so the gateway can authenticate. |
| `web-gateway/CSP.ini` | `Password=sys` under `[SYSTEM_INDEX]` — the password the **Web Gateway** presents to the IRIS superserver as `CSPSystem`. |

Generate the hash for `build/build.cpf` with InterSystems' `passwordhash` image (it
prompts for the new password twice):

```bash
docker run --rm -it containers.intersystems.com/intersystems/passwordhash:1.1 \
  -algorithm SHA512 -workfactor 10000
```

Because `build.cpf` and `build.script` are baked in at **image build time**, changing
the password requires a **full rebuild** (`docker compose up -d --build`), not just a
restart. `CSP.ini` is read by the gateway container at start.

> If you run **IRIS-only** (gateway profile off), `web-gateway/CSP.ini` is irrelevant
> and you only touch the first two files — but then no external client authenticates as
> `CSPSystem`, so the two must still agree for the Management Portal/CSP to work.

### 2. Configure `.env`

- **`EXTERNAL_BASE_URL`** — set to the externally advertised origin participants will
  use (e.g. `https://fhir.example.org`). This drives the admin console's participant
  links and the landing page's FHIR base address. A default port (`:443`/`:80`) is
  dropped automatically; leave it blank only for local use. See the inline comments in
  `.env` for the exact rules.
- **`TLS_HOST`** — set to your real FQDN. It drives the self-signed cert's CN/SAN (if
  you don't bring your own cert) and the gateway's compose network alias.
- **`COMPOSE_PROFILES`** — keep `gateway` on for a licensed edition (no private web
  server); only turn it off for a community edition serving IRIS directly.

`.env` is read at container (re)creation time, so an edit takes effect on
`docker compose up -d` — **no rebuild needed**.

### 3. Provide TLS certificates

By default the gateway generates a **self-signed** cert at start (CN/SAN from
`TLS_HOST`). For production, serve a **CA-issued** cert instead:

1. put the leaf cert + key in `./web-gateway/certs/` named exactly **`server.crt`** and
   **`server.key`** (git-ignored — they are secrets; leaf cert only, no chain file);
2. recreate the gateway with `docker compose up -d` — **no rebuild needed**.

The entrypoint copies the mounted cert into place on every start, so a renewed cert is
picked up on restart. The private key never leaves the host and the running container.
See the TLS note under [Notes](#notes) for how the opt-in-by-content mount works.

### 4. Provide the licensed key (`iris.key`)

A **licensed** IRIS for Health edition (the default `IRIS_IMAGE` in the `Dockerfile`)
needs a valid license key. A **community** edition does not — skip this step if you
run a community image.

The key is **git-ignored** (`.gitignore`), so it is deliberately **not** in a clone —
place it on the deployment host yourself:

1. copy your license file to the repo root as exactly **`iris.key`**;
2. start the stack with `docker compose up -d`.

`compose.yaml` bind-mounts `./iris.key` read-only into the IRIS container at
`/usr/irissys/mgr/iris.key`. Because it is a **bind mount, the file must exist before
you start** — if `iris.key` is missing, Docker creates a directory in its place and
IRIS fails to activate the license. The `Dockerfile` also offers it as a build-time
secret (`--mount=type=secret,id=iris_key`), so the key is never baked into the image;
it lives only on the host and in the running container.

### 5. What else

- **Replace / remove the demo organizer accounts.** `startup/startup.script`
  provisions fixed `%All` admin accounts (`anssi`, `janne`, `kalle`, `mikael`) with the
  initial password **`muuta`**, forced to change at first login. Edit this list to your
  real organizers — or remove it and provision accounts out-of-band. Every account here
  is a full `%All` administrator.
- **Remove the password-change convenience.** `startup/startup.script` runs
  `UnExpireUserPasswords("*")`, which clears the forced-password-change flag on **all**
  accounts on every start — a demo convenience that is a security downgrade in
  production. Remove that line so new accounts keep their change-on-first-login flag.
- **Lock down exposure.** Review the published ports in `compose.yaml` — expose only
  the gateway's HTTPS port publicly, and avoid exposing the IRIS superserver (`1972`)
  or the Management Portal to the open internet. The Management Portal and `/fhir/r4`
  share the instance; protect both.
- **Rebuild from a clean state** after the password change: `docker compose up -d
  --build`. Then verify HTTPS serves your CA cert and the admin console links show your
  `EXTERNAL_BASE_URL`.

## Notes

- **Gateway vs IRIS-only.** `COMPOSE_PROFILES=gateway` in `.env` toggles the Web
  Gateway. With it off, only the `iris` service runs — community editions can serve
  IRIS's private web server directly (publish its port in `compose.yaml`); licensed
  editions have no private web server and need the gateway.
- **TLS cert — self-signed by default, bring-your-own in production.** By default the
  gateway generates a self-signed cert at container start (CN/SAN from `TLS_HOST` in
  `.env`), so HTTPS on `:58042` works with zero config (clients accept the browser
  warning). For production, serve a **CA-issued** cert instead:
  1. put the leaf cert + key in `./web-gateway/certs/` named exactly `server.crt` and
     `server.key` (git-ignored — they are secrets);
  2. recreate the gateway (`docker compose up -d` — **no rebuild needed**).

  The `./web-gateway/certs:/certs:ro` mount is always on, but opt-in by content: with
  the dir empty (fresh clone has only `.gitkeep`) the gateway stays self-signed, so the
  default is still zero-config.

  The entrypoint copies the mounted cert into place every start, so a renewed cert is
  picked up on restart. Leaf cert only (no intermediate chain file). The private key
  is never baked into the image — it lives only on the host and in the running
  container.
- **Container safety.** Both containers may hold demo state that isn't
  build-reproducible. Prefer `stop`/`start` over `down` unless you intend a reset.
- **Licensed editions** need `iris.key` at the repo root (git-ignored, never baked
  into the image).
