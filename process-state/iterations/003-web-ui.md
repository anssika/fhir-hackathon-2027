# Iteration 003 — web-ui (organizer admin landing page)

> Level 1 document. One round of work. See `process/PROCESS.md`.
>
> Status: `done` (verified 2026-12-29) — reopened earlier the same day because the
> first build was a `%CSP.REST` dispatcher, which serves a browser **no login page**
> (bare 401 / 404, never a form), so a human organizer could never log in. Redesigned
> from scratch on `%CSP.Page` with a **trimmed goal** (a single admin landing page,
> the **2 portal links**, no HTMX, no iteration-004 placeholder), plus a same-round
> user request to open the portal links in a new tab. Verified via an authoritative
> `--build` + browser walk-through — see **Verify**. The original `%CSP.REST` scope
> and its verify results are retained below under **"Superseded"** for history.

## Goal

A single **organizer admin landing page**, served by IRIS itself, giving the
connectathon organizers a styled home base with **links into the Management
Portal** — Users/Security and the interop Production config. That's the whole
round: a reachable, logged-in, portal-flavored page with two working links.
Participant-account forms/lists are **iteration 004** and are *not* in 003.

## Decisions & assumptions to review

- **Base class = `%CSP.Page` (not `%CSP.REST`).** `%CSP.REST` is for API clients and
  gives a browser no login flow (the original build's defect). `%CSP.Page` is the
  model the Management Portal and interop pages use: a cold browser visit gets a real
  login, served HTTP 200, with a session shared across same-origin portal links. —
  *decided (reopen gate). See memory `iteration-003-csppage-login-finding`.*
- **No new web application — reuse `/csp/healthshare/fhirserver`.** That CSP app
  already exists, is bound to FHIRSERVER, already requires password auth, and already
  serves `%CSP`/Zen pages (the Production config page lives there). Since the page
  class compiles into FHIRSERVER it is reachable at
  **`/csp/healthshare/fhirserver/Hackathon.AdminConsole.cls`** with no provisioning
  at all. A dedicated pretty URL (`/csp/fhiradminui`) can be added later if wanted. —
  *decided (this gate). Trade-off accepted: a less tidy URL, and the page lives in an
  HS-shipped app's URL space; fine for a hackathon demo.*
- **Class = `Hackathon.AdminConsole`** (`Extends %CSP.Page`). The name states the
  domain (the hackathon) and audience (admins/organizers); it's a landing page, not a
  router. — *decided (this gate).*
- **Login experience = whatever the existing app already does** (form-based browser
  login, authenticated-only). Native login is acceptable; no custom HTML login form
  is in scope. Organizer `%All` accounts from 002 are the users; no anonymous surface
  (inherited from the existing app's auth). — *decided (this gate).*
- **Styling = keep the existing portal-flavored look in a *separate, shared*
  stylesheet**, since future admin pages will reuse it. Served as its own CSS-serving
  `%CSP.Page` — **`Hackathon.Style`** — whose `OnPage()` writes the CSS with
  `Content-Type: text/css`, reachable at
  `/csp/healthshare/fhirserver/Hackathon.Style.cls`; each admin page links it with
  `<link rel="stylesheet" href="Hackathon.Style.cls">`. This keeps the repo **pure
  ObjectScript** (no static-file copying added to the image build) — the old
  `StyleSheet()` route promoted to a reusable class. Same palette/layout as before —
  see "Portal visual language". — *decided (this gate); alternative considered and
  rejected: a true static `.css` file deployed via the Dockerfile — cacheable but
  adds build wiring the project has avoided.*
- **Deletions.** `src/UI/Router.cls` (the `%CSP.REST` version) and `src/UI/Setup.cls`
  (the web-app provisioner — nothing to provision now) are **removed**, and the
  `UI.Setup.InstallWebApp()` line is removed from `startup/startup.script`. Net: 003
  goes from three moving parts to **one page class**. — *decided (this gate).*

### Portal visual language (unchanged from the original build)

Close approximation of the modern (white) Management Portal; final colors
fine-tuned in-browser at Verify:

- **Top banner:** white, InterSystems-teal left accent; app title
  ("FHIR Admin Console"); bold near-black nav; an outlined-indigo Logout on the right.
- **Context strip** under the banner: `Namespace FHIRSERVER · User <name>`.
- **Layout:** banner + left nav column (boxed links) + white content panels with
  grey header bars. The two portal links are the boxed nav items; a Welcome panel is
  the content.
- **Palette:** teal `~#00A9B7`; indigo `~#3B3FCC`; white panels; grey header bars
  `~#f4f4f4`; borders `~#d9d9d9`; near-black bold text.

## Acceptance criteria

- [ ] `Hackathon.AdminConsole` and `Hackathon.Style` (both `%CSP.Page`) compile into
      FHIRSERVER and are reachable at
      `/csp/healthshare/fhirserver/Hackathon.AdminConsole.cls` and `…/Hackathon.Style.cls`.
- [ ] A **cold browser visit** (no session) is challenged for login and, after
      logging in with an organizer account (`_SYSTEM`/`sys` for now), reaches the
      page — i.e. a human can actually log in (the defect that reopened 003).
- [ ] The page renders as a **single styled page**: banner, context strip, a
      **"Portal"** nav group with working links to **Users/Security** and
      **Production config** (both open the correct Management Portal pages in the
      **same session**), and a Welcome content panel. No 004 placeholder.
- [ ] Styling is applied from the shared `Hackathon.Style` stylesheet (served as
      `text/css` at its own `.cls` URL and linked by the page) — the page visibly
      **resembles the IRIS Management Portal**, not raw HTML.
- [ ] `src/UI/Router.cls`, `src/UI/Setup.cls`, and the `startup.script` provisioning
      line are gone; an authoritative `--build` rebuild compiles clean and the page
      serves with no leftover `/csp/fhiradminui` wiring.

## Design

> Code is the source of truth; this records only what the reviewer signs off before
> code exists.

- **`src/Hackathon/AdminConsole.cls`** — `Extends %CSP.Page`. `OnPage()` writes the
  whole page straight from ObjectScript (DOCTYPE → banner → context strip → left-nav
  "Portal" group with the two links → Welcome panel); `<head>` links the shared
  stylesheet (`<link rel="stylesheet" href="Hackathon.Style.cls">`). `OnPreHTTP()`
  sets `Content-Type: text/html; utf-8`. Private helpers kept minimal and
  self-contained (charter: *demo clarity wins over deep-module hygiene*): `Esc()` to
  HTML-escape the one dynamic sink (`$Username`). No `UrlMap`, no fragment route.
- **`src/Hackathon/Style.cls`** — `Extends %CSP.Page`. `OnPage()` writes the shared
  portal-flavored CSS; `OnPreHTTP()` sets `Content-Type: text/css; utf-8`. The old
  build's `StyleSheet()` body, promoted to a reusable class every admin page links.
- **Portal link URLs** (resolved against the running instance in the original build,
  reused as page constants):
  - Users/Security = `/csp/sys/sec/%25CSP.UI.Portal.Users.zen`
  - Production config = `/csp/healthshare/fhirserver/EnsPortal.ProductionConfig.zen?PRODUCTION=FHIRSERVERPKG.FoundationProduction`
- **No provisioning class, no startup wiring** — serving is inherited from the
  existing `/csp/healthshare/fhirserver` app.

### Test plan

No `%UnitTest`: there is no provisioning method left to unit-test, and the whole
deliverable (login flow, rendering, portal links, styling) is inherently a
**manual browser** check at Verify. Compile is proven by the authoritative
`--build`. If a regression guard is wanted later, a smoke test could assert the page
class compiles and `OnPage()` runs without error.

## Verify

> Non-negotiable: compile + browser walk-through, REAL results. **To be filled at the
> Verify gate** after an authoritative `DOCKER_BUILDKIT=1 docker compose up -d --build`:
> compile clean; cold-visit login works in a real browser; both portal links open the
> right pages in the same session; styling resembles the portal; no `/csp/fhiradminui`
> remnants.

Verified 2026-12-29 after a user-run authoritative `DOCKER_BUILDKIT=1 docker compose
up -d --build` (built from source, no MCP hand-mutations), against the running stack
via the gateway on 58041:

- **Compile clean** — the `--build` imported and compiled `src/` with no errors;
  `Hackathon.AdminConsole` and `Hackathon.Style` both present in FHIRSERVER.
- **Cold-visit login works** — an unauthenticated GET of
  `/csp/healthshare/fhirserver/Hackathon.AdminConsole.cls` serves the **IRIS login
  form** (`<title>Login IRIS</title>`, username/password fields), **not** a bare
  401/404 and **not** leaking console content (Welcome-panel text absent from the
  cold body). This is the defect that reopened 003 — now fixed.
- **Page renders** — authed GET returns `200 text/html; charset=utf-8`,
  `<title>FHIR Admin Console</title>`, the "Portal" nav group with both links
  (Users/Security → `%25CSP.UI.Portal.Users.zen`; Production config →
  `EnsPortal.ProductionConfig.zen?PRODUCTION=FHIRSERVERPKG.FoundationProduction`),
  and the Welcome panel. No 004 placeholder.
- **Styling applied** — `Hackathon.Style.cls` serves `200 text/css; charset=utf-8`;
  the page links it relatively and visibly resembles the Management Portal (user
  confirmed in-browser).
- **No `/csp/fhiradminui` remnants** — the old web-app 404s; `src/UI/` is gone and no
  `UI.Setup`/`UI.Router`/`fhiradminui` references remain in `src/` or `startup/`.
- **Post-design addition (user request, same round):** both portal links open in a
  **new tab** (`target="_blank" rel="noopener"`) with a visible teal ↗ cue and a
  note in the Welcome prose; the console README gained an Endpoints-table row for the
  console URL. Served HTML confirms 2× `target="_blank"` and the `.newtab` cue; user
  confirmed the links open in new tabs in the browser.

**Result: iteration 003 accepted — acceptance criteria met.** Carry-over (not a bug):
organizer accounts (`anssi`, `janne`, `kalle`, `mikael`) still carry the
force-change-password flag, so they 401 on HTTP Basic until changed via a browser
portal login; `_SYSTEM`/`sys` logs in fine.

---

## Superseded — original `%CSP.REST` build (2026-12-28)

> Kept for history. This approach was abandoned because `%CSP.REST` gives a browser
> no login page. Replaced by the `%CSP.Page` design above.

**Original goal:** an admin-console *shell* — HTMX + server-side ObjectScript menu at
`/csp/fhiradminui`, with the two portal links **plus** a labelled placeholder/landing
area (loaded over HTMX) for iteration-004's forms/lists.

**Delivered (now removed):** `src/UI/Router.cls` (`%CSP.REST` dispatcher: `GET /`
menu, `GET /style.css`, `GET /fragment/ping` HTMX fragment); `src/UI/Setup.cls`
(idempotent `Security.Applications` web-app provisioner at `/csp/fhiradminui`);
`startup/startup.script` `UI.Setup.InstallWebApp()` wiring.

**What was verified (2026-12-28, gateway 58041):** rebuild compiled clean; the
web-app registered (DispatchClass `UI.Router`, AutheEnabled 32); `curl -u _SYSTEM:sys`
→ 200 menu with both portal links, Welcome panel, placeholder; HTMX `/fragment/ping`
loaded a live timestamp; stylesheet served as `text/css`; `InstallWebApp()`
idempotent on re-run.

**Why it was abandoned (2026-12-29):** the above was all **API-client** verification.
A real browser got no login page — `%CSP.REST` returns a bare 401/404 with no form —
so no human organizer could ever use it. Portal URLs resolved here are reused by the
new design: Users = `/csp/sys/sec/%25CSP.UI.Portal.Users.zen`; Production =
`/csp/healthshare/fhirserver/EnsPortal.ProductionConfig.zen`.

**Carried-over caveat (from 002, not a console bug):** organizer accounts (`anssi`,
`janne`, `kalle`, `mikael`) carry the force-change-password flag, so they 401 on HTTP
Basic auth until the password is changed via a browser portal login. `_SYSTEM`/`sys`
logs in fine.
