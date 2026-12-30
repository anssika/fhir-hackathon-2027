# fhir-hackathon-2027

A shared **FHIR R4 server** for the participants of the **Self Reported Data
Hackathon 2027**. It is infrastructure the teams build *against*, not an app:
during the event, participants point their own apps at this server to

1. **demonstrate FHIR integration** — exchange data with other systems over a
   standard FHIR API, and
2. **persist data** — use the server's FHIR repository as their backing store.

It runs as a two-container Docker stack built on **InterSystems IRIS for Health**:

- **`iris`** — the IRIS for Health instance hosting the FHIR R4 endpoint
  (`/fhir/r4`) and its repository, in the `FHIRSERVER` namespace.
- **`web-gateway`** — an Apache Web Gateway in front of IRIS that terminates HTTPS
  and proxies HTTP. Optional, gated by the compose `gateway` profile
  (`COMPOSE_PROFILES` in `.env`); on by default.

> Architecture, conventions, and the development process live in `CLAUDE.md`,
> `process/PROCESS.md`, and the class docs under `src/`.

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
DOCKER_BUILDKIT=1 docker compose build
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
DOCKER_BUILDKIT=1 docker compose up -d --build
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
