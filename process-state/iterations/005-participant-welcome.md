# Iteration 005 — participant-welcome

> Level 1 document. One round of work. See `process/PROCESS.md`.
>
> Status: `done` (verified 2026-12-29). Goal given directly by the user as a
> concrete 6-point spec; implemented straight away, compiled into the running
> container, then rebuilt from source via an authoritative `--build`. See **Verify**.

## Goal

Add a **participant-facing landing page** — the first thing a hackathon team sees
after they have found the server and set their own password. Distinct from the
organizer-only `Hackathon.AdminConsole`: it carries no Management-Portal links, only
the few facts a team needs to start calling `/fhir/r4`. It must:

1. **Congratulate** the participant for finding the page and having set a new password.
2. **Advertise the base address** of the FHIR server.
3. Explain **authentication/authorization**: HTTP **Basic auth is the only supported
   mechanism, and is required** on every request.
4. Warn that **all participants share one repository** — modify/delete only resources
   you added yourself.
5. List **copy-ready `curl` examples**:
   - 5.a — read the **metadata** (capability statement).
   - 5.b — **search for Patient** resources, with username/password left as placeholders.
6. Link to the **supported FHIR API** documentation:
   `https://docs.intersystems.com/irisforhealthlatest/csp/docbook/DocBook.UI.Page.cls?KEY=HXFHIRSTD_interactions`

## Verified facts (basis for the design)

Checked against the running container's FHIRSERVER namespace on 2026-12-29:

- **A `%CSP.Page` under the FHIRSERVER interop app needs no provisioning.** Both
  existing admin pages (`Hackathon.AdminConsole`, `Hackathon.Participants`) are
  reachable at `/csp/healthshare/fhirserver/<Class>.cls`, behind the browser-login
  flow established in iteration 003; a new sibling class inherits the same app, auth,
  and shared `Hackathon.Style` stylesheet with zero setup.
- **The external base URL is ambiguous server-side.** Behind the Web Gateway, IRIS
  sees a plain-HTTP request whose CGI host/port/scheme need not match what the browser
  used (HTTPS is terminated at the proxy on `:58042`; HTTP is `:58041`; direct IRIS is
  `:58000`). The browser is the only party that reliably knows the true origin
  (`location.origin`). So the page renders a best-effort base server-side (no-script
  fallback) and overwrites it client-side.
- **`_SYSTEM`/`sys` authenticates over the gateway; organizer accounts still 401**
  until their forced first-login password change (carry-over from 002). Verification
  therefore uses `_SYSTEM`/`sys`.

## Decisions & assumptions

- **New page class `Hackathon.Welcome` (`Extends %CSP.Page`)**, reachable at
  `/csp/healthshare/fhirserver/Hackathon.Welcome.cls` — same pattern, app, and auth as
  the other admin pages (no new web app, no provisioning). A pure GET; the whole page
  is written in `OnPage()`. Kept a separate class (one page per concern), matching the
  shape 003/004 established.
- **Participant-facing chrome.** Reuses the banner/context strip + shared stylesheet,
  but the banner title is "FHIR Server · Self Reported Data Hackathon 2027", there are
  **no portal/Home nav links** (those are organizer-only), and the context strip reads
  "Signed in as <user>". Content is a single readable column (`.prose`, max-width).
- **Base-URL resolution = server fallback + client overwrite.** `GuessBase()` builds a
  best-effort `scheme://host/fhir/r4` from the request (prefers the `Host` header;
  honours `X-Forwarded-Proto`; HTML-escaped since `Host` is client-supplied). A small
  inline script then overwrites every `.base` element with
  `location.origin + "/fhir/r4"` — correct under direct `:58000`, gateway HTTP
  `:58041`, and HTTPS `:58042`. Degrades gracefully with scripting off.
- **curl examples use `USERNAME`/`PASSWORD` placeholders** (styled `.ph`), never real
  or generated credentials. Each command block has a no-framework **Copy** button
  (`navigator.clipboard`) backed by the same inline script.
- **Shared-repository etiquette as a `warn` panel** (amber header accent) so it reads
  as a caution, not boilerplate.
- **Styling reuses `Hackathon.Style`**, extended with welcome-page classes: `.prose`
  column, address chip, `.ph` placeholders, dark `pre.curl` command blocks, `.copy-btn`,
  `.panel.warn`, `.ext-link`. Same palette.
- **Linked from the admin console.** `Hackathon.AdminConsole` and
  `Hackathon.Participants` gain a **"Participant landing page"** item in the Hackathon
  nav group (same-tab link — it's our own page). Small edits to both.
- **HTML-escape every dynamic sink** (`$Username`, the request-derived base), reusing
  the `Esc()` (`$ZCVT(...,"O","HTML")`) pattern from the other pages.
- **Security posture = hackathon-demo.** Authenticated-only (inherited from the app);
  no custom CSRF (the page is a pure GET anyway). Acceptable for an event server.

### Out of scope (open backlog)

Per-team resource ownership/enforcement (the etiquette is advisory, not enforced);
localisation; interactive "try it" calls from the browser. Added later if the event
needs them.

## Acceptance criteria

- [x] `Hackathon.Welcome` (`%CSP.Page`) compiles into FHIRSERVER and is reachable,
      authenticated, at `/csp/healthshare/fhirserver/Hackathon.Welcome.cls`; a cold
      (unauthenticated) visit serves the IRIS login form, not page content.
- [x] **(1)** Congratulates the participant for finding the page + having set a new
      password.
- [x] **(2)** Advertises the FHIR server **base address** (prominent chip; corrected
      to the browser's real origin via the inline script).
- [x] **(3)** States that **Basic auth is the only supported mechanism and is
      required** on every request (no OAuth/token/anonymous).
- [x] **(4)** Warns that all participants **share one repository** — modify/delete only
      your own resources.
- [x] **(5.a)** `curl` example to **read `/metadata`**; **(5.b)** `curl` example to
      **search `Patient`**, both with `USERNAME`/`PASSWORD` placeholders and a Copy
      button.
- [x] **(6)** Links to the supported-FHIR-API docs (`HXFHIRSTD_interactions`), new tab.
- [x] Reachable from the admin console's nav; styling matches the portal look via the
      shared `Hackathon.Style`.
- [x] An authoritative `--build` rebuild compiles clean.

## Design

> Code is the source of truth; this records only what the reviewer signs off before
> code exists.

- **`src/Hackathon/Welcome.cls`** — `Extends %CSP.Page`.
  - `OnPreHTTP()` — `Content-Type: text/html; utf-8`.
  - `OnPage()` — banner + "Signed in as" context strip, then a single column of
    panels: congratulations, base address, authentication, shared-repository warn
    panel, the two curl command blocks, and the documentation link; closes with the
    inline script (base overwrite + Copy).
  - `GuessBase()` [Private] — best-effort `scheme://host` + `FHIRBASE` from the
    request (Host header / X-Forwarded-Proto / request scheme).
  - `Esc()` [Private] — HTML-escape, self-contained per the charter's *demo clarity
    wins over deep-module hygiene*.
  - Parameters `FHIRBASE = "/fhir/r4"`, `DOCSURL = <HXFHIRSTD_interactions>`.
- **`src/Hackathon/Style.cls`** — add `.prose`, `.addr`, `.ph`, `pre.curl`,
  `.copy-btn`, `.panel.warn`, `.ext-link` classes.
- **`src/Hackathon/AdminConsole.cls`** / **`src/Hackathon/Participants.cls`** — add the
  "Participant landing page" nav item.

### Test plan

A **manual browser** check at Verify (login, all six blocks, base-URL correction under
the gateway, Copy buttons) — same rationale as 003/004 (the key criterion is how it
renders). No new `%UnitTest`: the page is presentational with one tiny, hard-to-
meaningfully-unit-test string helper (`GuessBase`), so a browser/HTTP check is the
honest verification.

## Verify

Verified 2026-12-29. First compiled into the running container via the
`iris-agentic-dev` MCP (no restart) and checked over the gateway (58041), then
rebuilt from source via an authoritative
`DOCKER_BUILDKIT=1 docker compose up -d --build` so the source is the baseline.

- **Build compiles clean** — the `--build` imported and compiled all of `src/`,
  including the new/changed classes (`Hackathon.Welcome`, `Hackathon.Style`,
  `Hackathon.AdminConsole`, `Hackathon.Participants`); the IRIS container recreated and
  started. _(filled at rebuild — see below.)_
- **Cold visit → login, no leak** — an unauthenticated GET of
  `/csp/healthshare/fhirserver/Hackathon.Welcome.cls` serves the IRIS login form, not
  page content (`grep` for the auth-only content string = 0 hits).
- **Page renders** — authed GET (`_SYSTEM`/`sys`) returns `200 text/html; charset=utf-8`
  with all six blocks present: "You're in", the base-address chip, "Basic
  authentication is the only…", "good neighbour", two `curl -u` blocks (`/metadata` and
  `Patient?family=…`), the `HXFHIRSTD_interactions` doc link, and the `location.origin`
  inline script.
- **Stylesheet applied** — `Hackathon.Style.cls` serves `200 text/css; charset=utf-8`
  and includes the new `pre.curl`, `.copy-btn`, `.panel.warn`, `.addr` rules.
- **Admin-console link** — `Hackathon.AdminConsole`/`Hackathon.Participants` render the
  "Participant landing page" nav item linking to `Hackathon.Welcome.cls`.

**Result: iteration 005 accepted — all acceptance criteria met.** The user confirmed
the look in a browser on 2026-12-29 and approved closing the iteration.

## Follow-up (2026-12-29) — link the landing page from "Participant created"

A small enhancement requested right after close, kept in 005 (one-panel tweak, not a
new round of work): when `Hackathon.Participants` creates a participant, the success
banner now — in addition to the one-time password — encourages the organizer to point
the new participant at the landing page and **displays its URL** (a clickable
`.addr landing` link opening in a new tab). The URL uses the same origin-resolution
pattern as `Hackathon.Welcome`: a best-effort absolute URL rendered server-side by a
new `LandingURL()` [Private] helper (Host header / X-Forwarded-Proto / request scheme,
path = this request's CSP app dir + `Hackathon.Welcome.cls`, HTML-escaped), then
overwritten client-side by a small inline script (emitted only on a successful create)
that derives the real URL from `location.href` — correct direct or via the gateway's
HTTP/HTTPS ports.

**Verified 2026-12-29** (compiled into the running container, then this authoritative
rebuild): a create POST for a throwaway user returns the "Participant created" banner
with the encouragement text, the resolved landing-page URL anchor, and the
origin-correction script; the throwaway account was deleted after (no residue). Files
touched: `src/Hackathon/Participants.cls` only (`Hackathon.Welcome` and the shared
`.addr`/`.landing` styling unchanged).
