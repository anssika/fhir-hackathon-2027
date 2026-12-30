# Iteration 006 — tls-cert-byo

> Level 1 document. One round of work. See `process/PROCESS.md`.
>
> Status: `done` (verified 2026-12-30)

## Goal

Let a **production deployment supply its own CA-issued TLS cert + key** to the Web
Gateway, while keeping today's **zero-config self-signed default** for the hackathon /
local use. Today the self-signed cert is generated at **image build time** and baked
in (`web-gateway/Dockerfile`), so the only way to use a real cert is to edit the
Dockerfile and rebuild — and the private key would end up inside the image. This round
moves cert resolution to **container start**: if a cert+key are mounted, use them;
otherwise generate the self-signed one as before. It also makes the advertised TLS
**hostname** a single configurable knob (`TLS_HOST`).

## Acceptance criteria

- [ ] **Zero-config default unchanged.** With no cert mounted, `docker compose up`
      (gateway profile) serves HTTPS on `:58042` with a self-signed cert — the same
      user-visible behaviour as today. Default `TLS_HOST` = `fhir-hackathon-2027.local`.
- [ ] **BYO cert, no rebuild.** Placing a leaf `server.crt` + `server.key` where the
      gateway reads them (bind mount → `/certs`) makes the gateway serve **those**
      instead, after only a container **recreate** (no image rebuild).
- [ ] **Private key never baked into the image.** When the cert is supplied by mount,
      `server.key` exists only on the host + in the running container's writable layer —
      not in any committed image layer. (The self-signed key is still runtime-generated,
      not committed.)
- [ ] **`TLS_HOST` drives the self-signed identity.** Setting `TLS_HOST=example.org`
      (and recreating) produces a self-signed cert whose **CN and SAN** are
      `example.org`. The compose network alias for the gateway follows the same value.
- [ ] **Leaf-only.** Exactly `SSLCertificateFile` + `SSLCertificateKeyFile` are wired
      (no `SSLCertificateChainFile`) — matches the chosen scope; a supplied cert is
      used as-is.
- [ ] **Clean build + start + smoke.** An authoritative
      `DOCKER_BUILDKIT=1 docker compose up -d --build` builds and starts both
      containers; `web-gateway/test-endpoints.sh` passes; the HTTPS endpoint serves and
      the served cert's subject matches the active mode (self-signed `TLS_HOST`, or the
      supplied cert's own subject).

## Decisions & assumptions to review

- **Runtime generate-if-absent via a wrapper entrypoint — not build-time.** The base
  image's entrypoint `/startWebGateway` is a **compiled binary**, so we add a thin
  `web-gateway/entrypoint.sh` set as `ENTRYPOINT`; it resolves the effective cert, then
  `exec /startWebGateway "$@"`. *Why:* a runtime decision is the only way to honour a
  mounted cert and a runtime `TLS_HOST` without a rebuild, and it keeps the private key
  out of image layers. Confirmed the runtime image has `openssl` + `bash` and runs as
  `root` (can write `/opt/webgateway/bin` and chmod the key).
- **Resolution order, written to one canonical path pair the Apache config references**
  (`/opt/webgateway/bin/server.crt` + `server.key`, renamed from `localhost.cer/.key`):
  1. If `/certs/server.crt` **and** `/certs/server.key` both exist → install those
     (copy to the canonical path, `chmod 600` the key). Done every start, so a renewed
     cert is picked up on restart.
  2. Else if no canonical self-signed cert exists yet → generate one (`openssl req
     -x509 … -nodes`, CN + SAN = `$TLS_HOST`, `rsa:3072`, 365 days, `CA:FALSE`) — the
     same parameters as today's Dockerfile line.
  3. Else → keep the existing self-signed cert (stable across plain `restart`;
     regenerated on `--build`/recreate because the writable layer resets). *Assumption:*
     this stability model is acceptable for a demo self-signed cert — a changed
     `TLS_HOST` takes effect on recreate, not on a bare restart. Flag if you'd rather
     regenerate every start.
- **`/certs` supplied by an optional bind mount, off by default.** `compose.yaml` gains
  a **commented** `./web-gateway/certs:/certs:ro` volume with a CUSTOMIZE note, so the
  default stack is byte-for-byte zero-config. `web-gateway/certs/` is **git-ignored**
  (real certs + keys are secrets). *Assumption:* host supplies the two files named
  exactly `server.crt` / `server.key`; mismatched names fall through to self-signed
  (documented).
- **`TLS_HOST` is a single knob in `.env`**, consumed in two places: (a) the entrypoint
  self-signed CN/SAN; (b) the compose network alias (`${TLS_HOST:-fhir-hackathon-2027.local}`,
  replacing the hardcoded alias). *Why one knob:* the alias, the cert identity, and the
  advertised host must agree or a hostname-validating client rejects the cert.
- **The Welcome page's advertised base is already origin-derived** (client-side
  `location.origin`, iteration 005) — so it needs **no** change here; it will track
  whatever host the browser actually used. Advertised-base config is therefore limited
  to the alias + cert identity above. Flag if you want the server-side fallback base
  pinned to `TLS_HOST` too.
- **Scope: leaf cert only, no chain** (your choice) — commercial CAs needing an
  intermediate chain are out of scope for this round; add `SSLCertificateChainFile` in a
  later iteration if the production CA needs it.

### Out of scope

Intermediate CA chain / fullchain; automated renewal (ACME/Let's Encrypt); separate
IRIS-direct (`:58000`) TLS; per-client mTLS. Added later if needed.

## Design

> Code is the source of truth; this records only what the reviewer signs off before
> code exists.

- **`web-gateway/entrypoint.sh`** (new, LF per `.gitattributes`) — resolution order
  above, then `exec /startWebGateway "$@"`.
- **`web-gateway/Dockerfile`** — drop the build-time `openssl req` `RUN`; `COPY`
  `entrypoint.sh` in, `chmod +x`, `ENTRYPOINT ["/entrypoint.sh"]`. Keep `a2enmod ssl`
  and the two config `COPY`s.
- **`web-gateway/CSP.conf`** — point the `:58042` vhost at
  `/opt/webgateway/bin/server.crt` / `server.key`.
- **`compose.yaml`** — commented optional `./web-gateway/certs:/certs:ro` volume on
  `web-gateway`; `TLS_HOST` into the service environment; network alias →
  `${TLS_HOST:-fhir-hackathon-2027.local}`.
- **`.env`** — add `TLS_HOST=fhir-hackathon-2027.local` with a comment.
- **`.gitignore`** — add `web-gateway/certs/`.
- **Docs** — README endpoints note + a CUSTOMIZE note on supplying a real cert.

### Test plan

Manual at Verify (the behaviour is container-wiring, not ObjectScript — no `%UnitTest`):

1. **Default mode:** `--build` up; `openssl s_client -connect localhost:58042` (or
   `curl -vk`) shows a self-signed cert with CN/SAN = `TLS_HOST`; `test-endpoints.sh`
   green.
2. **BYO mode:** generate a throwaway CA + a leaf `server.crt`/`server.key` into
   `web-gateway/certs/`, enable the mount, recreate the gateway, confirm the served
   cert is the supplied one (subject differs from the self-signed), and confirm the
   image carries no committed key. Tear down the throwaway files after.
3. **`TLS_HOST` override:** set `TLS_HOST=example.org`, recreate, confirm the
   self-signed cert's CN/SAN changed.

## Verify

Verified 2026-12-30 against the running stack on this machine. Authoritative
`DOCKER_BUILDKIT=1 docker compose up -d --build` built both images clean and started
both containers. All three modes exercised live (served cert inspected with
`openssl s_client`); throwaway certs removed and the stack restored to the zero-config
default afterward. No `%UnitTest` — the behaviour is container wiring, per the test plan.

- **Default (self-signed) — PASS.** Entrypoint logged *"generating self-signed cert
  for CN=fhir-hackathon-2027.local"*; served HTTPS cert on `:58042` has
  `CN=fhir-hackathon-2027.local`, SAN `DNS:fhir-hackathon-2027.local, DNS:localhost`;
  key mode `600`. `https://localhost:58042/fhir/r4/metadata` → `200`.
- **Key not in the image — PASS.** A fresh `docker run` of the gateway image (no
  start) has **no** `/opt/webgateway/bin/server.*`; the key exists only once the
  container starts (runtime-generated) or when mounted.
- **BYO cert, no rebuild — PASS.** Dropped a throwaway CA-issued leaf
  (`CN=prod.example.org`, issuer `Test CA`) into `web-gateway/certs/`, enabled the
  `/certs:ro` mount, `docker compose up -d --no-deps web-gateway` (recreate, **no
  build**). Entrypoint logged *"using mounted cert from /certs (BYO)"*; served cert
  became `subject=CN=prod.example.org / issuer=CN=Test CA`; FHIR still `200`.
- **`TLS_HOST` override — PASS.** `TLS_HOST=example.org docker compose up -d --no-deps
  web-gateway` → self-signed cert `CN=example.org`, SAN `DNS:example.org, DNS:localhost`;
  `docker compose config` shows the gateway network alias is `example.org`.
- **Leaf-only — PASS.** `CSP.conf` wires only `SSLCertificateFile` +
  `SSLCertificateKeyFile`; the supplied leaf served as-is, no chain file.
- **Static checks — PASS.** `bash -n entrypoint.sh` clean, LF endings (`.gitattributes`
  already forces `*.sh` → LF), `docker compose config` valid.

Note: `web-gateway/test-endpoints.sh` reported 3 host-side FAILs — all because
`fhir-hackathon-2027.local` isn't in this host's `/etc/hosts` (a documented one-time
host prerequisite), not the cert change: the same handshake via `--resolve`/`-connect
localhost:58042` succeeds and returns the right cert. Unchanged by this iteration.

- Lesson: the base `webgateway:2026.3` entrypoint `/startWebGateway` is a compiled
  binary (not a shell script), so runtime pre-work must be a wrapper `ENTRYPOINT` that
  `exec`s it — folded to memory ([[webgateway-startwebgateway-binary-entrypoint]]) as
  reusable vendor-API detail, not restated here.
