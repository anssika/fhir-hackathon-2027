# CLAUDE.md — fhir-hackathon-2027

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

> Claude's instructions for this project. Generated from
> `process/templates/CLAUDE.md`. Keep it short — the process narrative lives in
> `process/PROCESS.md`; this file points there and adds project specifics.

## Process

This project follows the spec- and test-driven process in
**`process/PROCESS.md`**. Read it before starting work.

- Work proceeds in **iterations** (`process-state/iterations/NNN-*.md`), toward the
  **charter** (`process-state/CHARTER.md`).
- At every gate: **elicit → draft → review → proceed on explicit go-ahead**.
  Never advance on silence. State assumptions in the doc.
- **Verify gate is non-negotiable:** compile + run tests, report REAL results.

## On "where are we?"

When I ask **"where are we?"** (or any equivalent — *"what's next?"*, *"status?"*,
*"what should we do next?"*), treat it as a **read-only orientation request**:
report the situation and **stop** — do not draft, edit, or start a step.

Read the charter's **"Now"** block and report, briefly:

1. **Where we are** — current iteration + step (one line).
2. **What just happened** — last completed step/iteration (one line).
3. **What's next** — the proposed immediate next action, plus upcoming backlog items.
4. **Waiting on me** — any open questions/assumptions blocking progress.

End with the proposed next action. If I approve it, then — and only then — act on it.
(If no charter exists yet, the next action is "start iteration 001 — write the charter.")

## Architecture

An InterSystems IRIS for Health **FHIR R4 server**, run as a two-container Docker
stack and built edition-agnostically. The big picture across files:

- **Image build is the install (`Dockerfile` → `build/`).** The Dockerfile starts
  IRIS, merges `build/build.cpf` (which creates the `FHIRSERVER` database +
  interop-enabled namespace), then runs `build/build.sh` → `build/build.script`,
  which imports `src/**.cls` and aligns the `CSPSystem` password with the Web
  Gateway. A broken build *fails the image* rather than shipping.
- **Container start is the wiring (`startup/` via compose `command`).**
  `startup/startup.script` runs on every start and is **idempotent**: it installs
  the FHIR endpoint (`FHIR.ServerSetup.Installer`), starts the interop production
  `FHIRSERVERPKG.FoundationProduction`, and binds the `/fhir/r4` endpoint to the
  `FHIR_API` business service. Build-once work → `build.script`; per-start work →
  `startup.script`.
- **`FHIR.ServerSetup.Installer`** is a thin `%Status`-returning, idempotent wrapper
  over HS's shipped install primitives (`HS.Util.Installer.Foundation` →
  `HS.FHIRServer.Installer`). It does **not** reimplement anything — see its own
  class doc for the install chain and the config-bag defaults.
- **`FHIR.Interop.*` is a journaled-message variant of the HS FHIR interop path.**
  Stock HS carries the FHIR payload in a non-journaled `HS.SDA3.QuickStream`
  (invisible in the Message Viewer, lost at session end). This package subclasses
  the HS Service / Operation / HTTPOperation / RestClient and swaps in `Request` /
  `Response` messages that store the payload **inline** as a journaled, resendable
  `%Stream.GlobalCharacter`, converting to/from the stock QuickStream message at the
  boundary (`FromHSRequest`/`ToHSRequest`, etc.). `OperationHelper` holds the
  shared unwrap→dispatch→rewrap→QuickStream-cleanup logic because the two Operation
  subclasses have no common HS ancestor.
- **Web Gateway (`web-gateway/`, optional).** Apache Web Gateway container in front
  of IRIS, gated by the compose `gateway` profile (`COMPOSE_PROFILES` in `.env`).
  Terminates HTTPS on `58042` with a build-time self-signed cert and proxies plain
  HTTP on `58041`; talks to the `iris` service over superserver port `1972`
  (internal) as `CSPSystem`. With the profile off, IRIS serves directly on `58000`
  (community editions only — licensed images have no private web server).

## Conventions

ObjectScript. Before writing or reviewing any `.cls` code, apply the guardrail
skills from the `iris-agentic-dev` MCP server, in this order:

- **objectscript-guardrails** — correctness hard gate (run first).
- **objectscript-conventions** — personal style idioms.
- **net-http-patterns** — any `%Net.HttpRequest` use.
- **objectscript-sql-patterns** — any embedded SQL / `%SQL.Statement`.

Observed in existing code: `%Status` boundaries (`Try/Catch … ex.AsStatus()`,
`$$$ThrowOnError`) rather than letting exceptions escape; idempotent install/start
methods; `New $Namespace` + `Set $Namespace = …` to scope work and auto-restore;
rich HTML class documentation (`<p>`, `<class>`, `<method>`) explaining *why*, not
just what.

## How to compile

Compilation happens two ways:

- **Full rebuild (authoritative):** `DOCKER_BUILDKIT=1 docker compose up -d --build`
  re-imports and compiles all of `src/` via `build.script`.
- **Iterative, against the running container:** use the `iris-agentic-dev` MCP
  tools (`iris_compile`, `iris_execute`, etc.). ⚠️ **Open question:** the MCP
  connection currently auto-discovers a *different* instance (namespace
  `OAUTH2SERVER`, port `58020`), not this project's `FHIRSERVER`. Before relying on
  MCP compile/test, point the connection at this container's `FHIRSERVER` namespace
  (write a `.iris-agentic-dev.toml` at the repo root — see `check_config`).

## How to run tests

No test suite exists yet (no `%UnitTest` classes, no `process-state/`). The intended
mechanism is `%UnitTest` run via the `iris-agentic-dev` MCP `iris_test` tool against
the `FHIRSERVER` namespace. ⚠️ **Open question (confirm when the first tests land):**
test class naming/location convention, and the same MCP-connection caveat as above.

## Notes

- **Container safety (global rule):** never stop/down/kill/remove a container
  without asking first. Both project containers are currently running.
- `.env`'s `COMPOSE_PROFILES=gateway` toggles the Web Gateway on/off; the stack is
  designed to run in both gateway and IRIS-only modes, and across community/licensed
  editions (`IRIS_IMAGE` build-arg). `web-gateway/test-endpoints.sh` is a host-side
  smoke test that mirrors these toggles.
- `iris.key` (licensed-edition key) and `*.log` are git-ignored and never baked into
  the image.
