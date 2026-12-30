/// <p>Iteration 003 — web-ui. The <b>organizer admin landing page</b>: a single
/// styled page served by IRIS itself, giving the connectathon organizers a home
/// base with two links into the Management Portal — Users/Security and the interop
/// Production config. That is the whole round; participant-account forms/lists are
/// iteration 004 and are deliberately not here.</p>
///
/// <p>A <class>%CSP.Page</class> (not <class>%CSP.REST</class>): a cold browser
/// visit to this app gets a real login form and an HTTP 200 page, with a session
/// shared across the same-origin portal links — the login flow that
/// <class>%CSP.REST</class> could not give a browser. It renders HTML straight from
/// ObjectScript rather than reusing the portal's Zen DOM, and links the shared
/// <class>Hackathon.Style</class> stylesheet.</p>
///
/// <p>The class compiles into FHIRSERVER and so is reachable, with no provisioning,
/// under the existing FHIRSERVER interop CSP app at
/// <b>/csp/healthshare/fhirserver/Hackathon.AdminConsole.cls</b>. Per the charter
/// (<em>demo clarity wins over deep-module hygiene</em>) the page is kept
/// self-contained: the whole page is written in <method>OnPage</method>, and HTML is
/// escaped at the one dynamic sink, the logged-in username.</p>
Class Hackathon.AdminConsole Extends %CSP.Page
{

/// Interop Message Viewer for this project's production, served by the FHIRSERVER
/// interop CSP app (same app as <var>PRODUCTIONURL</var>). Relative so it resolves
/// against whatever host/port the console was reached on.
Parameter MESSAGEVIEWERURL = "/csp/healthshare/fhirserver/EnsPortal.MessageViewer.zen";

/// FHIR Server Management UI (resource/endpoint administration), served by the
/// <b>/csp/fhir-management</b> app. Relative so it resolves against the console's own
/// host/port.
Parameter FHIRMGMTURL = "/csp/fhir-management/home";

/// Users/Security portal page (the Zen page class is <b>Users</b> on this instance —
/// confirmed against the running container, not guessed). The leading <b>%</b> of
/// the class name is URL-encoded as <b>%25</b>.
Parameter USERSURL = "/csp/sys/sec/%25CSP.UI.Portal.Users.zen";

/// Interop Production config page for this project's production, served by the
/// FHIRSERVER interop CSP app (<b>/csp/healthshare/fhirserver</b>, namespace-bound to
/// FHIRSERVER — confirmed against the running container).
Parameter PRODUCTIONURL = "/csp/healthshare/fhirserver/EnsPortal.ProductionConfig.zen?PRODUCTION=FHIRSERVERPKG.FoundationProduction";

/// Set the content type before any output is buffered.
ClassMethod OnPreHTTP() As %Boolean [ ServerOnly = 1 ]
{
	Set %response.ContentType = "text/html"
	Set %response.CharSet = "utf-8"
	Return 1
}

/// Render the full landing page: banner, context strip, a left-nav "Portal" group
/// with the two Management-Portal links, and a Welcome content panel. The stylesheet
/// is linked relatively (same app directory) so it resolves whether reached through
/// the Web Gateway or IRIS directly. Each portal link opens in a new tab
/// (<b>target="_blank"</b>, with a visible &#8599; cue) so the console stays open.
ClassMethod OnPage() As %Status
{
	Set tUser = ..Esc($Username)

	Write "<!DOCTYPE html>",!
	Write "<html lang=""en""><head>",!
	Write "<meta charset=""utf-8"">",!
	Write "<meta name=""viewport"" content=""width=device-width, initial-scale=1"">",!
	Write "<title>Connectathon FHIR Admin Console</title>",!
	Write "<link rel=""stylesheet"" href=""Hackathon.Style.cls"">",!
	Write "</head><body>",!

	// Top banner: white, teal left accent, outlined-indigo Logout on the right.
	Write "<header class=""banner"">",!
	Write "<div class=""banner-accent""></div>",!
	Write "<div class=""banner-title"">Connectathon FHIR Admin Console</div>",!
	Write "<nav class=""banner-nav""><a href=""Hackathon.AdminConsole.cls"">Home</a></nav>",!
	Write "<a class=""btn-logout"" href=""Hackathon.AdminConsole.cls?IRISLogout=end"">Logout</a>",!
	Write "</header>",!

	// Context strip, echoing the portal's Namespace / User line.
	Write "<div class=""context"">Namespace <a href=""",..#USERSURL,""">FHIRSERVER</a> &middot; User <strong>",tUser,"</strong></div>",!

	// Two-zone layout: left nav column + content panel.
	Write "<div class=""layout"">",!
	Write "<nav class=""leftnav"">",!
	Write "<div class=""nav-group-title"">Hackathon</div>",!
	Write "<a class=""nav-item"" href=""Hackathon.Participants.cls"">Participants</a>",!
	Write "<a class=""nav-item"" href=""Hackathon.Welcome.cls"" target=""_blank"" rel=""noopener"">Participant landing page<span class=""newtab"" aria-hidden=""true"">&#8599;</span></a>",!
	Write "<div class=""nav-group-title"">Portal</div>",!
	Write "<a class=""nav-item"" href=""",..#MESSAGEVIEWERURL,""" target=""_blank"" rel=""noopener"">Message Viewer<span class=""newtab"" aria-hidden=""true"">&#8599;</span></a>",!
	Write "<a class=""nav-item"" href=""",..#FHIRMGMTURL,""" target=""_blank"" rel=""noopener"">FHIR Server Management<span class=""newtab"" aria-hidden=""true"">&#8599;</span></a>",!
	Write "<a class=""nav-item"" href=""",..#USERSURL,""" target=""_blank"" rel=""noopener"">Users / Security<span class=""newtab"" aria-hidden=""true"">&#8599;</span></a>",!
	Write "<a class=""nav-item"" href=""",..#PRODUCTIONURL,""" target=""_blank"" rel=""noopener"">Production config<span class=""newtab"" aria-hidden=""true"">&#8599;</span></a>",!
	Write "</nav>",!

	Write "<main class=""content"">",!
	Write "<section class=""panel"">",!
	Write "<div class=""panel-header"">Welcome</div>",!
	Write "<div class=""panel-body"">",!
	Write "<p>Organizer console for the <strong>Self Reported Data Hackathon 2027</strong> FHIR R4 server.</p>",!
	Write "<p>Use the <strong>Portal</strong> links to manage organizer/participant accounts and the interop production that backs <code>/fhir/r4</code>. Each link opens the Management Portal in a <strong>new tab</strong> (marked <span class=""newtab"" aria-hidden=""true"">&#8599;</span>), keeping this console open.</p>",!
	Write "</div></section>",!
	Write "</main>",!

	Write "</div>",!
	Write "</body></html>",!
	Return $$$OK
}

/// HTML-escape one dynamic string before it reaches the page (<b>&</b> first, then
/// <b>&lt;</b>/<b>&gt;</b>/quotes — all handled by the <b>O</b>/HTML mode).
ClassMethod Esc(pText As %String) As %String [ Private ]
{
	Return $ZConvert(pText, "O", "HTML")
}

}
