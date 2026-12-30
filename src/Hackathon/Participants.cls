/// <p>Iteration 004 — participant-accounts-ui. The <b>Participants</b> admin page:
/// list the hackathon participant accounts and provision a new one from just a
/// username. A <class>%CSP.Page</class> sharing the chrome, auth, and shared
/// stylesheet of <class>Hackathon.AdminConsole</class>, reachable with no
/// provisioning under the FHIRSERVER interop CSP app at
/// <b>/csp/healthshare/fhirserver/Hackathon.Participants.cls</b>.</p>
///
/// <p>A <b>participant</b> is defined as a user whose role set is <em>exactly</em>
/// <class>%DB_FHIRSERVER</class> (that one role and no other) — this is both the
/// list filter and the grant a new participant receives. The list reads the role
/// straight from the <b>Security.Users:List</b> result set (column 3), so no
/// per-user <method>Get</method> is needed.</p>
///
/// <p>The page renders the list and a reveal-on-click create form on <b>GET</b>, and
/// handles creation on a <b>POST to itself</b> (<var>action=create</var>). Creation
/// needs only a username: the server generates a random <b>4-letter, all-caps</b>
/// initial password, shows it <em>once</em> for the organizer to write down, and
/// delegates the account creation to <class>Setup.Accounts</class>.<method>CreateUser</method>
/// with role <class>%DB_FHIRSERVER</class> and change-password-on-next-login set.
/// Because that shared utility is intentionally skip-if-exists (startup relies on
/// it), this page rejects a duplicate username up front rather than show a password
/// that was never set.</p>
Class Hackathon.Participants Extends %CSP.Page
{

/// Interop Message Viewer (same target as the landing page's nav).
Parameter MESSAGEVIEWERURL = "/csp/healthshare/fhirserver/EnsPortal.MessageViewer.zen";

/// FHIR Server Management UI (same target as the landing page's nav).
Parameter FHIRMGMTURL = "/csp/fhir-management/home";

/// Users/Security portal page (same target as the landing page's nav).
Parameter USERSURL = "/csp/sys/sec/%25CSP.UI.Portal.Users.zen";

/// Interop Production config page for this project's production.
Parameter PRODUCTIONURL = "/csp/healthshare/fhirserver/EnsPortal.ProductionConfig.zen?PRODUCTION=FHIRSERVERPKG.FoundationProduction";

/// The single role a participant account carries — and the exact-match test that
/// defines "is a participant" for the list.
Parameter PARTICIPANTROLE = "%DB_FHIRSERVER";

/// Set the content type before any output is buffered.
ClassMethod OnPreHTTP() As %Boolean [ ServerOnly = 1 ]
{
	Set %response.ContentType = "text/html"
	Set %response.CharSet = "utf-8"
	Return 1
}

/// Render the Participants page. A create POST (<var>action=create</var>) is handled
/// first so the freshly created user appears in the list and the one-time password
/// can be shown; a plain GET skips straight to rendering.
ClassMethod OnPage() As %Status
{
	Set tUser = ..Esc($Username)
	// Is an external URL configured? When it is, the landing-page link is rendered as the
	// canonical absolute URL and the client-side rewrite is skipped; when blank, we fall
	// back to the request-derived guess plus the location-based rewrite script.
	Set tConfigured = (##class(Hackathon.Config).ExternalOrigin() '= "")

	// Handle a create POST before rendering. tOK drives the success banner,
	// tErr the error banner; a plain GET leaves both falsy and shows neither.
	Set tOK = 0, tErr = "", tNewUser = "", tNewPass = ""
	If %request.Get("action") = "create" {
		Set tNewUser = $ZStrip(%request.Get("username"), "<>W")
		Set tOK = ..CreateParticipant(tNewUser, .tNewPass, .tErr)
	}

	Write "<!DOCTYPE html>",!
	Write "<html lang=""en""><head>",!
	Write "<meta charset=""utf-8"">",!
	Write "<meta name=""viewport"" content=""width=device-width, initial-scale=1"">",!
	Write "<title>Participants &middot; Connectathon FHIR Admin Console</title>",!
	Write "<link rel=""stylesheet"" href=""Hackathon.Style.cls"">",!
	Write "</head><body>",!

	// Banner + context strip — identical chrome to the landing page.
	Write "<header class=""banner"">",!
	Write "<div class=""banner-accent""></div>",!
	Write "<div class=""banner-title"">Connectathon FHIR Admin Console</div>",!
	Write "<nav class=""banner-nav""><a href=""Hackathon.AdminConsole.cls"">Home</a></nav>",!
	Write "<a class=""btn-logout"" href=""Hackathon.AdminConsole.cls?IRISLogout=end"">Logout</a>",!
	Write "</header>",!
	Write "<div class=""context"">Namespace <a href=""",..#USERSURL,""">FHIRSERVER</a> &middot; User <strong>",tUser,"</strong></div>",!

	// Two-zone layout: left nav (Participants current) + content.
	Write "<div class=""layout"">",!
	Write "<nav class=""leftnav"">",!
	Write "<div class=""nav-group-title"">Hackathon</div>",!
	Write "<a class=""nav-item active"" href=""Hackathon.Participants.cls"">Participants</a>",!
	Write "<a class=""nav-item"" href=""Hackathon.Welcome.cls"" target=""_blank"" rel=""noopener"">Participant landing page<span class=""newtab"" aria-hidden=""true"">&#8599;</span></a>",!
	Write "<div class=""nav-group-title"">Portal</div>",!
	Write "<a class=""nav-item"" href=""",..#MESSAGEVIEWERURL,""" target=""_blank"" rel=""noopener"">Message Viewer<span class=""newtab"" aria-hidden=""true"">&#8599;</span></a>",!
	Write "<a class=""nav-item"" href=""",..#FHIRMGMTURL,""" target=""_blank"" rel=""noopener"">FHIR Server Management<span class=""newtab"" aria-hidden=""true"">&#8599;</span></a>",!
	Write "<a class=""nav-item"" href=""",..#USERSURL,""" target=""_blank"" rel=""noopener"">Users / Security<span class=""newtab"" aria-hidden=""true"">&#8599;</span></a>",!
	Write "<a class=""nav-item"" href=""",..#PRODUCTIONURL,""" target=""_blank"" rel=""noopener"">Production config<span class=""newtab"" aria-hidden=""true"">&#8599;</span></a>",!
	Write "</nav>",!

	Write "<main class=""content"">",!

	// One-time password reveal on success; error message on a rejected create.
	If tOK {
		Write "<section class=""panel panel-ok"">",!
		Write "<div class=""panel-header"">Participant created</div>",!
		Write "<div class=""panel-body"">",!
		Write "<p>Account <strong>",..Esc(tNewUser),"</strong> was created with role <code>",..#PARTICIPANTROLE,"</code>. Write down the initial password &mdash; it is shown <strong>only once</strong>:</p>",!
		// Escaped defensively: GenPassword today emits only A-Z, but this is a dynamic
		// HTML sink and must not depend on that invariant holding forever.
		Write "<p class=""cred"">",..Esc(tNewPass),"</p>",!
		Write "<p class=""muted"">The participant will be required to change this password at first login.</p>",!
		Write "<p>Then point them at the <strong>participant landing page</strong> &mdash; it has the FHIR base address, how to authenticate, and copy-ready examples to get started:</p>",!
		// href + text both the landing URL. When configured this is the canonical absolute
		// URL and is final; when blank it is a request-derived guess the inline script below
		// overwrites. Escaped once and reused (the Host header is client-supplied).
		Set tLanding = ..Esc(..LandingURL())
		Write "<p><a class=""addr landing"" href=""",tLanding,""" target=""_blank"" rel=""noopener"">",tLanding,"</a></p>",!
		Write "</div></section>",!
	} ElseIf tErr '= "" {
		Write "<section class=""panel panel-err"">",!
		Write "<div class=""panel-header"">Could not create participant</div>",!
		Write "<div class=""panel-body""><p>",..Esc(tErr),"</p></div>",!
		Write "</section>",!
	}

	// Participants list + reveal-on-click create form.
	Set tN = ..ListParticipants(.tRows)
	Write "<section class=""panel"">",!
	Write "<div class=""panel-header"">Participants (",tN,")</div>",!
	Write "<div class=""panel-body"">",!

	// A <details> element is the no-JS "button opens a form"; it stays open after
	// a rejected submit so the organizer sees the error with the form still up.
	Write "<details class=""create""",$Select(tErr'="":" open",1:""),">",!
	Write "<summary>+ Create participant</summary>",!
	Write "<form method=""post"" action=""Hackathon.Participants.cls"" class=""create-form"">",!
	Write "<input type=""hidden"" name=""action"" value=""create"">",!
	Write "<label for=""username"">Username</label>",!
	Write "<input type=""text"" id=""username"" name=""username"" autocomplete=""off"" autofocus>",!
	Write "<button type=""submit"">Create Participant</button>",!
	Write "</form>",!
	Write "</details>",!

	Write "<table class=""grid"">",!
	Write "<thead><tr><th>Username</th><th>Last login</th></tr></thead>",!
	Write "<tbody>",!
	If tN = 0 {
		Write "<tr><td colspan=""2"" class=""muted"">No participants yet. Use <strong>Create participant</strong> above to add one.</td></tr>",!
	} Else {
		For i = 1:1:tN {
			Set tRow = tRows(i)
			Set tLast = $ListGet(tRow, 2)
			// Escape the real value (data); for an empty last-login write the &mdash;
			// entity as raw HTML -- it is markup, not data, so it must NOT go through Esc
			// (that would turn the "&" into "&amp;" and show the literal text "&mdash;").
			Set tLastCell = $Select(tLast="":"&mdash;", 1:..Esc(tLast))
			Write "<tr><td>",..Esc($ListGet(tRow, 1)),"</td><td class=""muted"">",tLastCell,"</td></tr>",!
		}
	}
	Write "</tbody></table>",!

	Write "</div></section>",!
	Write "</main>",!
	Write "</div>",!

	// When a participant was just created, the success banner shows the landing-page URL.
	// If an external URL is configured, the server already rendered the canonical absolute
	// URL and nothing more is needed. Otherwise the server value is a best-effort fallback
	// (the external scheme/host is ambiguous behind the Web Gateway) and this script
	// overwrites every .landing element with the real URL derived from the browser's own
	// location, correct whether reached directly or via the gateway's HTTP/HTTPS ports.
	If tOK, 'tConfigured {
		Write "<script>",!
		Write "(function(){var u=location.href.replace(/[^/]*(\?.*)?$/,'')+'Hackathon.Welcome.cls';var e=document.getElementsByClassName('landing');for(var i=0;i<e.length;i++){e[i].textContent=u;e[i].href=u;}})();",!
		Write "</script>",!
	}

	Write "</body></html>",!
	Return $$$OK
}

/// Absolute URL of the participant landing page (<class>Hackathon.Welcome</class>) for
/// the create-success banner. When an external URL is configured
/// (<class>Hackathon.Config</class>.<method>ExternalOrigin</method>) it is the canonical
/// origin plus this request's CSP app directory plus <b>Hackathon.Welcome.cls</b> &mdash;
/// final, no client-side rewrite. When blank it is a best-effort guess (the inline
/// script then replaces it from the browser's real location), built from the request the
/// same way <class>Hackathon.Welcome</class>.<method>GuessBase</method> is: prefer the
/// <b>Host</b> header, honour <b>X-Forwarded-Proto</b>, else the request scheme. Caller
/// HTML-escapes it (the Host header is client-supplied).
ClassMethod LandingURL() As %String [ Private ]
{
	// This page and Hackathon.Welcome share a CSP app directory: everything up to the last
	// slash of the request URL, plus the landing-page class.
	Set tReqUrl = %request.URL
	Set tDir = $Extract(tReqUrl, 1, $Length(tReqUrl) - $Length($Piece(tReqUrl, "/", $Length(tReqUrl, "/"))))

	// Configured origin wins: canonical scheme/host/port + this app's dir + landing class.
	Set tOrigin = ##class(Hackathon.Config).ExternalOrigin()
	If tOrigin '= "" {
		Return tOrigin_tDir_"Hackathon.Welcome.cls"
	}

	Set tScheme = $Select(%request.Secure:"https", 1:"http")
	Set tFwd = %request.GetCgiEnv("HTTP_X_FORWARDED_PROTO")
	Set:tFwd'="" tScheme = tFwd

	Set tHost = %request.GetCgiEnv("HTTP_HOST")
	If tHost = "" {
		Set tHost = %request.GetCgiEnv("SERVER_NAME")
		Set tPort = %request.GetCgiEnv("SERVER_PORT")
		If (tPort'=""), (tPort'=80), (tPort'=443) {
			Set tHost = tHost_":"_tPort
		}
	}
	Set:tHost="" tHost = "your-fhir-server"

	Return tScheme_"://"_tHost_tDir_"Hackathon.Welcome.cls"
}

/// Enumerate the participant accounts into <var>pRows</var> (1-based;
/// <var>pRows(i)</var> = <b>$ListBuild(username, lastLoginTime)</b>) and return the
/// count. A participant is a user whose role set, trimmed, equals
/// <var>PARTICIPANTROLE</var> exactly. Runs the shipped <b>Security.Users:List</b>
/// query in <b>%SYS</b> (<b>New $Namespace</b> auto-restores on return) and reads
/// Name/Roles/LastLoginTime from columns 1/3/4.
ClassMethod ListParticipants(Output pRows) As %Integer [ Private ]
{
	Kill pRows
	Set tCount = 0
	New $Namespace
	Set $Namespace = "%SYS"
	Set tRS = ##class(%ResultSet).%New("Security.Users:List")
	Do tRS.Execute()
	While tRS.Next() {
		If $ZStrip(tRS.GetData(3), "<>W") = ..#PARTICIPANTROLE {
			Set tCount = tCount + 1
			Set pRows(tCount) = $ListBuild(tRS.GetData(1), tRS.GetData(4))
		}
	}
	Return tCount
}

/// Create one participant from <var>pUsername</var>. Validates the name, rejects a
/// duplicate (so no useless password is shown for a user that already exists), then
/// generates a 4-letter all-caps password and delegates to
/// <class>Setup.Accounts</class>.<method>CreateUser</method> with role
/// <var>PARTICIPANTROLE</var> and change-password-on-next-login set. On success
/// returns 1 and sets <var>pPassword</var> to the generated password for the
/// one-time reveal; on failure returns 0 with a human-readable <var>pError</var>
/// (caller must HTML-escape it — it may echo the submitted username).
ClassMethod CreateParticipant(pUsername As %String, Output pPassword As %String, Output pError As %String) As %Boolean [ Private ]
{
	Set pPassword = "", pError = ""
	If pUsername = "" {
		Set pError = "Username is required."
		Return 0
	}
	If '$Match(pUsername, "^[A-Za-z0-9._@-]+$") {
		Set pError = "Username may contain only letters, digits, and the characters . _ - @"
		Return 0
	}

	// Duplicate check runs in %SYS inside its own helper (namespace auto-restored on
	// return). We must NOT switch namespace here: Setup.Accounts is a FHIRSERVER-only
	// class and is invisible — <CLASS DOES NOT EXIST> — if referenced from %SYS. It
	// does its own internal %SYS switch, so it must be called from FHIRSERVER.
	If ..UserExists(pUsername) {
		Set pError = "A user named '"_pUsername_"' already exists."
		Return 0
	}

	Set tPass = ..GenPassword()
	// Setup.Accounts.CreateUser self-scopes to %SYS, is enabled + change-password;
	// it is skip-if-exists, but we have already ruled out an existing name above.
	Set tSC = ##class(Setup.Accounts).CreateUser(pUsername, tPass, ..#PARTICIPANTROLE, 1)
	If $$$ISERR(tSC) {
		Set pError = $System.Status.GetErrorText(tSC)
		Return 0
	}

	Set pPassword = tPass
	Return 1
}

/// Does an IRIS user named <var>pUsername</var> already exist? Self-contained %SYS
/// scope (<b>New $Namespace</b> auto-restores on return) so the caller stays in its
/// own namespace — see the note in <method>CreateParticipant</method> on why mixing
/// a %SYS switch with a <class>Setup.Accounts</class> call fails.
ClassMethod UserExists(pUsername As %String) As %Boolean [ Private ]
{
	New $Namespace
	Set $Namespace = "%SYS"
	Return ##class(Security.Users).Exists(pUsername)
}

/// Generate a random 4-character, all-uppercase-letter initial password.
/// <b>$Random(26)</b> yields 0&ndash;25; <b>+65</b> maps to the ASCII range
/// <b>A</b>&ndash;<b>Z</b>. Not <b>Private</b> so the unit test can assert its shape
/// directly; it holds no state and is safe to call standalone.
ClassMethod GenPassword() As %String
{
	Set tPass = ""
	For i = 1:1:4 {
		Set tPass = tPass_$Char(65 + $Random(26))
	}
	Return tPass
}

/// HTML-escape one dynamic string before it reaches the page (<b>&</b> first, then
/// <b>&lt;</b>/<b>&gt;</b>/quotes — all handled by the <b>O</b>/HTML mode).
ClassMethod Esc(pText As %String) As %String [ Private ]
{
	Return $ZConvert(pText, "O", "HTML")
}

}
