# INIT.md — protocol for `/init` in a project that adopted this process

> **Claude: if you are running `/init` and this file is present in the project,
> follow this protocol instead of the default `/init` behavior.** This file turns
> `/init` into the one-step bootstrap for a project that has just had the
> `process/` folder copied in. See `process/PROCESS.md` for the process itself.

## When this protocol applies

Apply it when **all** of these hold:

- A `process/` folder exists at the project root (this file lives in it).
- There is **no** root `CLAUDE.md` yet, **or** the existing one is still the
  unfilled template (contains `<PLACEHOLDER>` slots).

If a root `CLAUDE.md` already exists and is filled in (authored from the
template), do **not** overwrite it — suggest improvements instead, and skip the
rest of this protocol.

## What `/init` must do (and must not)

Goal: produce the mechanical scaffolding automatically, and hand the project back
at the exact point where the normal process takes over — writing the charter.

### 1. Generate the root `CLAUDE.md`

Copy `process/templates/CLAUDE.md` to the project root as `CLAUDE.md`. Keep its
structure (the Process pointer and the "where are we?" protocol are the backbone —
do not remove them). Fill the project-specific slots by **discovering** what you
can from the project, and **eliciting** what you can't:

- **`<PROJECT NAME>`** — infer from the directory name, README, or package/module
  metadata.
- **Conventions** — scan for the stack and name the real conventions. For
  IRIS / ObjectScript, reference the applicable guardrail skills
  (objectscript-guardrails, objectscript-conventions, net-http-patterns,
  objectscript-sql-patterns) rather than restating them.
- **How to compile** — detect the real mechanism (e.g. an IRIS MCP compile tool,
  a Makefile, `docker compose` service, a build script) and write the exact
  command(s).
- **How to run tests** — detect the test framework (e.g. `%UnitTest`, pytest) and
  write the exact command(s) and how to read results.

For any slot you **cannot determine confidently, ask** — do not guess and do not
invent commands. State discovered values plainly; list the gaps as questions.

### 2. Create the charter scaffold — but do not write it

Copy `process/templates/CHARTER.md` to `process-state/CHARTER.md`. **Leave the
project-content sections blank** (purpose, scope, technical design, key decisions,
backlog). The charter encodes the *developer's* intent and must be written through
the normal elicit→draft→review loop, not inferred from code.

Set only the **"Now"** block, to the bootstrap state:

- **Current iteration:** none — start iteration 001
- **Step:** spec
- **Next action:** write the charter (iteration 001)

### 3. Create the iterations folder

Create `process-state/iterations/` (empty — add a `.gitkeep` if the project uses git).
Do **not** create any iteration spec; iteration 001 is written through the
process, not by `/init`.

### 4. Stop and report

Do **not** start iteration 001, write the charter body, or begin any step. Report:

- What was created (root `CLAUDE.md`, `process-state/CHARTER.md`, `process-state/iterations/`).
- Which `CLAUDE.md` slots were filled from discovery vs. left as questions.
- Any open questions blocking a complete `CLAUDE.md`.
- The next action: **start iteration 001 — write the charter** (via the normal
  process, on the developer's go-ahead).

## Summary of the boundary

| `/init` does automatically | Left to the normal process |
|----------------------------|-----------------------------|
| Root `CLAUDE.md` from template (discover + elicit gaps) | Charter body (purpose, scope, design, decisions, backlog) |
| `process-state/CHARTER.md` with only the "Now" block set | Any iteration spec |
| Empty `process-state/iterations/` | Writing / running iteration 001 |
