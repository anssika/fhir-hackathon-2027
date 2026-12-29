# Iteration 002 — connectathon-admins

> Level 1 document. One round of work. See `process/PROCESS.md`.
>
> Status: `verify` — all tests green (see Verify); awaiting review + container-rebuild sign-off

## Goal

Provide a **general-purpose, reusable** account-provisioning utility,
`Setup.Accounts`, that creates a single IRIS user from arguments (username,
password, roles, and the other account knobs). `startup.script` calls it **four
times** to provision the connectathon organizers — **anssi**, **janne**, **kalle**,
**mikael** — each with role **%All**, initial password **muuta**, forced to change it
on first login. The same method is reused later to provision the participant
accounts.

## Acceptance criteria

- [ ] A class `Setup.Accounts` exists with an idempotent, `%Status`-returning
      `ClassMethod` that creates **one** user from arguments. Proposed signature:
      `CreateUser(pUsername, pPassword, pRoles, pChangePassword=1, pFullName="")`.
- [ ] `pRoles` is accepted as a **comma-delimited string** (e.g. `"%All"` or
      `"%All,%Developer"`) — the native `Security.Users` role-list form.
- [ ] A created user exists as an IRIS user, is **enabled**, holds exactly the roles
      in `pRoles`, authenticates with `pPassword`, and — when `pChangePassword=1` —
      is flagged **change-password-on-next-login** (first portal login forces a
      change).
- [ ] **Skip-if-exists:** if `pUsername` already exists, the method leaves that
      account untouched (preserving any password a user already changed) and returns
      success — it does not error or overwrite.
- [ ] `startup.script` calls `CreateUser` **once per organizer** (anssi, janne,
      kalle, mikael) with roles `"%All"`, password `"muuta"`, `pChangePassword=1`,
      placed **after** the existing `UnExpireUserPasswords("*")` line so the
      forced-change flag is not cleared by that wildcard call. Each call's failure is
      reported and fails the start, consistent with the script's existing error
      handling.
- [ ] After a start, all four organizers exist, enabled, with `%All`, password `muuta`,
      forced-change set.
- [ ] Idempotent across restarts: running startup twice produces the same end state
      with no error.

## Decisions & assumptions to review

- **General-purpose `CreateUser(username, password, roles, …)`** — one method,
  called per user; reused later for participant accounts. — *your call*
- **Name/location `Setup.Accounts`** — instance-level security setup (runs in
  `%SYS`, wraps `Security.Users`), not FHIR-server setup, so outside `FHIR.*`. —
  *your call*
- **Called after `UnExpireUserPasswords("*")`** — the wildcard un-expire is a demo
  convenience for the shipped accounts; creating ours afterward keeps their
  forced-change intact. — *your call*
- **Skip-if-exists** — never touch an existing account, so a password a participant
  changed survives a container restart. — *your call*
- **Proposed argument set & defaults** — `pChangePassword=1`, `pFullName=""`. Users
  are always created **enabled** (no `pEnabled` knob). The organizers are created
  with `%All` / `muuta` / force-change. (Assumption: this argument set covers "other
  needed information"; flag if you want more knobs, e.g. namespace/startup-NS,
  expiration, or a comment field.)
- **"Change on first login" = IRIS's change-password-at-next-login flag** on the
  account (standard portal behavior), not a custom mechanism. — *assumption*
- **Password `muuta`** — Finnish for "change", apt for an initial password the
  organizer is forced to change on first login; demo credentials for a hackathon,
  not real secrets. (Earlier draft used `sys` to match the CSPSystem convention in
  `build.script`; changed to `muuta` — the forced-change flag makes matching that
  convention unnecessary.)

## Design

> The *how*. Classes/interfaces + test plan. Code is the source of truth; this
> records only the decisions the reviewer signs off on before code exists.

**Class `Setup.Accounts` (`src/Setup/Accounts.cls`)** — one idempotent,
`%Status`-returning ClassMethod:

```
CreateUser(pUsername, pPassword, pRoles, pChangePassword=1, pFullName="") As %Status
```

- **Self-scopes to `%SYS`** via `New $Namespace` / `Set $Namespace="%SYS"`
  (auto-restored on return) — same pattern as `FHIR.ServerSetup.Installer`, so
  `startup.script` callers need not `Zn` first.
- **Skip-if-exists** first: `If ##class(Security.Users).Exists(pUsername) Return $$$OK`
  — an existing account (and any password a user already changed) is left untouched.
- **Create** via the shipped primitive (signature confirmed against IRIS 2026.3):
  `Security.Users.Create(Username, UserRoles, Password, FullName, , , , ChangePassword, Enabled, …)`
  → `CreateUser` maps `pRoles`→`UserRoles`, `pPassword`→`Password`,
  `pFullName`→`FullName`, `pChangePassword`→`ChangePassword`, and always passes
  **`Enabled=1`** (no `pEnabled` knob). `$$$ThrowOnError` on its status.
- **`%Status` boundary:** `Try { … } Catch ex { Return ex.AsStatus() }` — never
  throws past itself; never returns `$$$OK` after a caught error.

**`startup.script`** — four `CreateUser` calls (anssi, janne, kalle, mikael),
roles `"%All"`, password `"muuta"`, `pChangePassword=1`, placed **after** the
existing `UnExpireUserPasswords("*")` line, each with the same
`Write`-on-error + `$System.Process.Terminate` handling as the surrounding lines.

### Test plan

- **Location:** `tests/Setup/Tests/Accounts.cls`, a `%UnitTest.TestCase` — kept
  **out of the built image** (not under `src/`); imported on demand before a test
  run. *(decided this gate — resolves the CLAUDE.md open convention.)*
- **Auth coverage:** the unit test asserts **flags only** — exists, enabled, roles
  (`%All`), change-password-set — read back via `Security.Users.Get`. Real
  password authentication is covered by the **manual portal login at Verify**, not
  the automated test. *(decided this gate.)*
- **Cases:**
  1. *Create & assert* — fresh user → exists / enabled / `Roles="%All"` /
     change-password flag set.
  2. *Skip-if-exists* — `Modify` the user's password externally, re-call
     `CreateUser` with a different password → assert the account is untouched
     (still exists, still enabled) and the call returns success.
  3. *Idempotent* — calling `CreateUser` twice yields the same end state, no error.
  - Each test tears down its throwaway user (`Security.Users.Delete`) so reruns
    start clean; organizer names are not used as test fixtures.
- **Runner:** `iris_test` MCP tool against `FHIRSERVER` (connection now pinned to
  FHIRSERVER via `.iris-agentic-dev.toml`, gateway `58041` — the auto-discovery
  caveat is resolved for this session).

## Verify

**Automated (`%UnitTest`, FHIRSERVER namespace, 2026-12-28):** all three cases
pass — `TestCreateSetsFlags` (6 asserts), `TestIdempotent` (6), `TestSkipIfExists`
(7). Run via `%UnitTest.Manager.RunTest(":Setup.Tests.Accounts", "/noload/...")`
against the live container (iterative compile through the `iris-agentic-dev` MCP,
connection pinned to FHIRSERVER).

**Defect the Verify gate caught (and the fix).** The first run was **2/3**:
`TestSkipIfExists` failed `<CLASS DOES NOT EXIST> Setup.Accounts`. Root cause — a
**namespace-visibility** bug: `Setup.Accounts` is compiled into FHIRSERVER, but
`##class(Setup.Accounts)` is resolved in the *caller's* namespace. The test body
had switched to `%SYS` (to read/modify the account via `Security.Users`, which
lives only in `%SYS`) and then called `CreateUser` while still in `%SYS`, where the
class isn't visible. This **also revealed a wiring bug** in `startup.script`: the
four `CreateUser` calls had been placed in the top `%SYS` block, which would have
failed container start for the same reason.
  - **Fix (both call sites, class stays in FHIRSERVER):** moved the `startup.script`
    calls into the `FHIRSERVER` block (still *after* `UnExpireUserPasswords("*")`
    in execution order, so the forced-change flag survives); refactored the test to
    reach `Security.Users` only through `%SYS`-scoped helpers (`GetTestUser`,
    `UserExists`, `ModifyTestUser`) so the test bodies stay in FHIRSERVER and
    `CreateUser` always resolves. (`UserExists` deliberately lacks a `Test` prefix
    so `%UnitTest` doesn't run it as a case.)

**Manual (container rebuild + restart, 2026-12-28):** confirmed — after a real
start the four organizers (anssi, janne, kalle, mikael) are created OK. The restart
exercised the idempotent path end-to-end (no error, no overwrite).

**Still pending (manual):**
- Confirm a **portal login** with `muuta` forces a password change (the
  real-password / forced-change coverage the unit test intentionally omits).
