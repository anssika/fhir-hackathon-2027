# Iteration 004 — participant-accounts-ui

> Level 1 document. One round of work. See `process/PROCESS.md`.
>
> Status: `done` (verified 2026-12-29). Goal elicited from the user 2026-12-29;
> reviewed and approved (page rejects duplicates, unit test added, no CSRF); built,
> rebuilt from source via an authoritative `--build`, and verified against the
> running stack. See **Verify**.

## Goal

Add a **Participants** page to the FHIR Admin Console that lets an organizer
provision a hackathon-participant account from **just a username**:

1. **List** all current participants — a user counts as a participant when its
   role set is **exactly `%DB_FHIRSERVER`** (that one role and no other).
2. A **button** reveals a form to create a new participant.
3. Creating a participant needs **only a username** + a *Create Participant* button.
4. The form **generates a random 4-letter, all-caps initial password**, and
   **shows it once** so the organizer can write it down.
5. The new user gets role **`%DB_FHIRSERVER`** and is **forced to change the
   password on first login**.

This fills the placeholder flagged by iterations 002/003: it is the UI over the
`Setup.Accounts.CreateUser` utility that iteration 002 built for exactly this reuse.

## Verified facts (basis for the design)

Checked against the running container's FHIRSERVER namespace on 2026-12-29:

- **Participant filter is a column read, not a per-user lookup.** The
  `Security.Users:List` result set exposes **Roles in column 3** (cols:
  1=Name, 2=Enabled, 3=Roles, 4=LastLoginTime, 5=Flags), as a comma-delimited
  string. A participant is a row whose Roles string, trimmed, **equals
  `%DB_FHIRSERVER`** exactly — no `##class(Security.Users).Get` per row needed.
- **Role `%DB_FHIRSERVER` exists** (`Security.Roles.Exists("%DB_FHIRSERVER")`=1),
  so `Create` won't fail on an unknown role. (It's the FHIRSERVER database
  resource role — the minimal grant a participant needs to read/write the repo.)
- **A 4-letter all-caps password passes complexity.** Instance
  `PasswordPattern = 3.255ANP` (3–255 chars, Alphanumeric+Punctuation); four
  A–Z letters clears the length-3 floor and the character class.
- **`Setup.Accounts.CreateUser` already has the exact signature** —
  `CreateUser(pUsername, pPassword, pRoles, pChangePassword=1, pFullName="")` —
  so `CreateUser(name, pw, "%DB_FHIRSERVER", 1)` does steps 5. **Caveat:** it is
  **skip-if-exists** — on an existing username it returns `$$$OK` *without*
  creating and *without* setting the password. The page must therefore
  **pre-check existence** and reject a duplicate, or it would show a freshly
  generated password that was never actually set.
- No participants exist yet (only organizer `%All` accounts + system accounts),
  so the list starts empty.

## Decisions & assumptions to review

- **New page class `Hackathon.Participants` (`Extends %CSP.Page`)**, reachable at
  `/csp/healthshare/fhirserver/Hackathon.Participants.cls` — same pattern, app, and
  auth as `Hackathon.AdminConsole` (no new web app, no provisioning). It renders the
  list + form on **GET** and handles the create on **POST to itself**. Keeping it a
  separate class (not folded into `AdminConsole`) matches the one-page-per-concern
  shape 003 established and keeps the landing page a pure GET. — *proposed.*
- **Linked from the console as a new left-nav group.** `Hackathon.AdminConsole`
  gains a **"Hackathon"** nav group with a **Participants** item, opened in the
  **same tab** (it's our own page, unlike the portal links). Small edit to
  `AdminConsole.cls`. — *proposed.*
- **Self-posting form, native controls.** The "create" form posts back to
  `Hackathon.Participants.cls`; `%request.Get("username")` reads the field, and a
  hidden `action=create` (or the button name) distinguishes POST from a plain GET.
  On success the page re-renders the list with a **success banner** showing the new
  username and its generated password to write down; on a duplicate/invalid name it
  re-renders with an **error banner** and no account change. — *proposed.*
- **Password generation: 4× `$Random(26)` mapped to `A`–`Z`.** Server-side only,
  shown once in the success banner, never stored or logged by us (it lives only in
  the created account's password hash + the one-time screen). — *proposed.*
- **Duplicate/validation handling in the page, not in `CreateUser`.** The page
  checks `##class(Security.Users).Exists(name)` first (rejecting duplicates with a
  message) and trims/validates the username (non-empty; reject obviously invalid
  input) **before** generating a password or calling `CreateUser`. The shared
  `CreateUser` keeps its intentional skip-if-exists idempotency (startup relies on
  it) — we do **not** change it. — *proposed.*
- **Styling reuses `Hackathon.Style`**, extended with a few classes: a participants
  **table**, the **create form**, and the one-time **password-reveal banner**
  (success = teal/green accent, error = red accent). Same palette. — *proposed.*
- **HTML-escape the username at every render sink** (list rows and the success
  banner), reusing the `Esc()` (`$ZCVT(...,"O","HTML")`) pattern from
  `AdminConsole`. — *proposed.*
- **Security posture = hackathon-demo.** Authenticated-only (inherited from the
  app); no custom CSRF token on the form. Acceptable for an organizer-only console
  on an event server; noted here rather than hardened. — *proposed; flag if you
  want a CSRF token.*

### Out of scope (open backlog)

Editing, disabling, deleting, or resetting a participant's password from the UI;
bulk import; listing participants' last-login/activity. Added later if the event
needs them.

## Acceptance criteria

- [x] `Hackathon.Participants` (`%CSP.Page`) compiles into FHIRSERVER and is
      reachable, authenticated, at
      `/csp/healthshare/fhirserver/Hackathon.Participants.cls`; `AdminConsole`'s
      new **Participants** nav link opens it in the same session/tab.
- [x] **List** shows exactly the users whose roles are `%DB_FHIRSERVER` and only
      that role — organizers (`%All`) and system accounts are absent. (Empty state
      renders cleanly when there are none.)
- [x] A **"Create participant"** button reveals a form; submitting a **username
      alone** with *Create Participant* creates an enabled user with role
      `%DB_FHIRSERVER`, change-password-on-next-login set, and a **4-letter
      all-caps** password.
- [x] The generated password is **shown once** in a success banner with the
      username, worded for the organizer to write down; after creation the new
      participant appears in the list.
- [x] **Duplicate username is rejected** with a visible message and **no** account
      change or misleading password shown; an empty/invalid username is rejected.
- [x] The created account is **forced to change the password** on first login —
      the `ChangePassword=1` flag is verified; the interactive browser login +
      forced-change prompt was **confirmed in a browser by the user** (2026-12-29).
      Once changed, the `%DB_FHIRSERVER` grant reaches `/fhir/r4`.
- [x] An authoritative `--build` rebuild compiles clean; styling matches the portal
      look via the shared `Hackathon.Style`.

## Design

> Code is the source of truth; this records only what the reviewer signs off before
> code exists.

- **`src/Hackathon/Participants.cls`** — `Extends %CSP.Page`.
  - `OnPreHTTP()` — `Content-Type: text/html; utf-8` (as `AdminConsole`).
  - `OnPage()` — if the request is a create POST, run **CreateParticipant** and
    capture a result (ok+password / error message); then render: banner (same
    banner/context chrome as `AdminConsole`, for consistency), optional
    success/error panel, the **participants table** (from `ListParticipants`), and
    the **create form** (revealed by a button; a username input + *Create
    Participant* submit).
  - `ListParticipants()` [Private] — run `Security.Users:List` in `%SYS`
    (`New $Namespace`), return rows where `$ZStrip(Roles,"<>W") = "%DB_FHIRSERVER"`.
  - `CreateParticipant(name)` [Private] — trim/validate; reject if
    `Security.Users.Exists(name)`; else generate the 4-letter password, call
    `Setup.Accounts.CreateUser(name, pw, "%DB_FHIRSERVER", 1)`, and on `$$$OK`
    return the password for the one-time reveal.
  - `GenPassword()` [Private] — `For i=1:1:4 { Set pw=pw_$Char(65+$Random(26)) }`.
  - `Esc()` [Private] — HTML-escape, copied from `AdminConsole` (self-contained per
    the charter's *demo clarity wins over deep-module hygiene*).
- **`src/Hackathon/AdminConsole.cls`** — add the **Hackathon → Participants**
  left-nav group/item (same-tab link to `Hackathon.Participants.cls`).
- **`src/Hackathon/Style.cls`** — add table, form, and password-banner CSS classes.
- **`src/Setup/Accounts.cls`** — **unchanged** (reused as-is).

### Test plan

Primarily a **manual browser** check at Verify (login, list, create, one-time
password reveal, duplicate rejection, forced change on first login) — the same
rationale as 003. A thin `%UnitTest` guard is feasible here, though, because the
logic is now server-side and testable: assert `GenPassword()` returns 4 chars all
in `A`–`Z`, and that `CreateParticipant` on a throwaway name yields a
`%DB_FHIRSERVER`-only user with the change-password flag, then clean it up.
**Open question for review:** add that unit test this round, or defer? (Lean: add
it — it's cheap and the project has no tests yet.)

## Verify

Verified 2026-12-29 after an authoritative
`DOCKER_BUILDKIT=1 docker compose up -d --build` (built from source — no MCP
hand-mutations) against the running stack via the gateway on 58041:

- **Build compiles clean** — the `--build` imported and compiled all of `src/`,
  including the four new/changed classes (`Hackathon.Participants`,
  `Hackathon.AdminConsole`, `Hackathon.Style`, `Hackathon.Tests.Participants`);
  the IRIS container recreated and started.
- **Cold visit → login, no leak** — an unauthenticated GET of
  `/csp/healthshare/fhirserver/Hackathon.Participants.cls` serves the IRIS login
  form (`<title>Login IRIS</title>`), not page content.
- **List renders** — authed GET returns `200 text/html; charset=utf-8`,
  `<title>Participants · FHIR Admin Console</title>`, the active **Participants**
  nav item, the empty-state row, and the reveal-on-click create form. With no
  participants the count reads `Participants (0)`.
- **Create from username only** — POST `action=create&username=demo_bob` →
  success banner "Participant created", the username echoed, a **4-letter
  all-caps** password revealed once (`OZCD`), and the forced-change note. The
  created account reads back `Roles=%DB_FHIRSERVER` (exactly), `Enabled=1`,
  `ChangePassword=1`. A re-GET shows `Participants (1)` with `demo_bob` listed.
- **Duplicate rejected** — re-POSTing `demo_bob` → error banner "Could not create
  participant … already exists", no password shown, no account change.
- **Invalid name rejected** — a username with spaces → "Could not create … only
  letters…", no account created.
- **Styling applied** — `Hackathon.Style.cls` serves `200 text/css; charset=utf-8`;
  the page links it and renders in the portal look (table grid, teal Create
  button, teal/red result banners, credential reveal).
- **Unit test green (non-vacuous) on the built image** — `%UnitTest` suite
  `Hackathon.Tests.Participants` runs via `^UnitTestRoot=/opt/fhir-hackathon-2027/src/`
  → `RunTest("Hackathon/Tests")`: **TestCreateContract** (CreateUser OK; account
  exists; role exactly `%DB_FHIRSERVER`; enabled; change-password set) and
  **TestGenPassword** (50 iterations, every password 4 chars all A–Z) both PASSED,
  with per-assert detail (not a vacuous zero-method pass). The throwaway test
  account is torn down in `OnAfterOneTest`.
- **No residue** — all demo/test accounts (`demo_alice`, `demo_bob`,
  `zz_hackathon_test_participant`) removed; participant count back to 0.

**Bug found & fixed during Verify (pre-build):** the first draft of
`CreateParticipant` switched `$Namespace` to `%SYS` (for `Security.Users.Exists`)
and *then* called `##class(Setup.Accounts).CreateUser` — but `Setup.Accounts` and
`Hackathon.*` are **FHIRSERVER-only** classes, invisible from `%SYS`
(`<CLASS DOES NOT EXIST>`), while `Security.Users` is **%SYS-only**. The POST
blew up with "An error occurred with the web application." Fixed by confining the
%SYS switch to a small self-restoring `UserExists` helper so the
`Setup.Accounts` call runs from FHIRSERVER; the same namespace discipline was
applied in the test (FHIRSERVER-only calls outside the `New $Namespace` block).

**Verify-mechanics note (for 004-onward test running):** the `%UnitTest` runner
discovers test classes from `.cls` files **on disk under `^UnitTestRoot`**, not
from compiled classes alone — so a class-name pattern (`iris_test` with
`Hackathon.Tests`) found nothing. The working invocation is to set
`^UnitTestRoot` to the repo's `src/` and run the subdir path
(`RunTest("Hackathon/Tests", "/noload/nodelete")` when already compiled). This
answers the CLAUDE.md open question on test naming/location: tests live at
`src/Hackathon/Tests/*.cls` as `Hackathon.Tests.*` extending `%UnitTest.TestCase`.

**Result: iteration 004 accepted — all acceptance criteria met.** The user tried
the page in a browser on 2026-12-29 and confirmed it, including the interactive
participant login with the forced first-login password change — the one step not
machine-checked above. Carry-over (not a bug): organizer `%All` accounts still 401
on HTTP Basic until their forced change is done via a browser login; `_SYSTEM`/`sys`
works.
