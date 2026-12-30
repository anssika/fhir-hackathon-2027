/// <p>Iteration 005 — participant-welcome. The <b>participant landing page</b>: the
/// first thing a hackathon team sees after they have found the server and set their
/// own password. Unlike <class>Hackathon.AdminConsole</class> (organizers only) this
/// page is <em>participant-facing</em> — it carries no Management-Portal links, just
/// the few facts a team needs to start calling <code>/fhir/r4</code>: the base
/// address, how to authenticate, the shared-repository etiquette, two copy-ready
/// <b>curl</b> examples, and a link to the FHIR interactions documentation.</p>
///
/// <p>A <class>%CSP.Page</class> sharing the chrome, auth, and shared
/// <class>Hackathon.Style</class> stylesheet of the admin pages, reachable with no
/// provisioning under the FHIRSERVER interop CSP app at
/// <b>/csp/healthshare/fhirserver/Hackathon.Welcome.cls</b>.</p>
///
/// <p><b>Base-address resolution.</b> The externally visible base URL is ambiguous
/// server-side: behind the Web Gateway IRIS sees a plain-HTTP request whose CGI
/// host/port need not match what the browser used, and the scheme is terminated at
/// the proxy. Resolution therefore has two modes. When an external URL is
/// <em>configured</em> (<class>Hackathon.Config</class>.<method>ExternalOrigin</method>,
/// from the <code>EXTERNAL_BASE_URL</code> env var) that canonical origin wins and is
/// rendered verbatim &mdash; so every participant sees the same deployed address no
/// matter how they reached this page, and no client-side rewrite runs. When it is blank
/// (the local/hackathon default) the page falls back to a best-effort base from the
/// request (works with scripting off) and a small inline script overwrites every
/// <b>.base</b> element with <code>location.origin + "/fhir/r4"</code> &mdash; correct
/// whether reached directly on <code>:58000</code>, over the gateway's HTTP
/// <code>:58041</code>, or its HTTPS <code>:58042</code>. The per-command
/// <em>Copy</em> buttons are always wired.</p>
Class Hackathon.Welcome Extends %CSP.Page
{

/// The FHIR R4 endpoint path, appended to the resolved origin to form the base URL.
Parameter FHIRBASE = "/fhir/r4";

/// InterSystems documentation for the supported FHIR API interactions.
Parameter DOCSURL = "https://docs.intersystems.com/irisforhealthlatest/csp/docbook/DocBook.UI.Page.cls?KEY=HXFHIRSTD_interactions";

/// Set the content type before any output is buffered.
ClassMethod OnPreHTTP() As %Boolean [ ServerOnly = 1 ]
{
	Set %response.ContentType = "text/html"
	Set %response.CharSet = "utf-8"
	Return 1
}

/// Render the participant landing page: banner, a "signed in as" context strip, and a
/// single column of panels — welcome, base address, authentication, shared-repository
/// etiquette, two curl examples, and the documentation link.
ClassMethod OnPage() As %Status
{
	Set tUser = ..Esc($Username)
	// Base URL. A configured external origin (EXTERNAL_BASE_URL) is canonical and wins
	// for everyone; when blank we fall back to a best-effort base from the request that
	// the inline script then overwrites with the browser's own origin. tConfigured drives
	// whether that rewrite script is emitted at all.
	Set tOrigin = ##class(Hackathon.Config).ExternalOrigin()
	Set tConfigured = (tOrigin '= "")
	Set tRaw = $Select(tConfigured:tOrigin_..#FHIRBASE, 1:..GuessBase())
	// HTML-escaped: the configured value and the client-supplied Host header both reach HTML.
	Set tBase = ..Esc(tRaw)

	Write "<!DOCTYPE html>",!
	Write "<html lang=""en""><head>",!
	Write "<meta charset=""utf-8"">",!
	Write "<meta name=""viewport"" content=""width=device-width, initial-scale=1"">",!
	Write "<title>Welcome &middot; FHIR Hackathon 2027</title>",!
	Write "<link rel=""stylesheet"" href=""Hackathon.Style.cls"">",!
	Write "</head><body>",!

	// Banner — participant-facing title, Logout on the right. No Home/portal nav.
	Write "<header class=""banner"">",!
	Write "<div class=""banner-accent""></div>",!
	Write "<div class=""banner-title"">FHIR Server &middot; Self Reported Data Hackathon 2027</div>",!
	Write "<nav class=""banner-nav""></nav>",!
	Write "<a class=""btn-logout"" href=""Hackathon.Welcome.cls?IRISLogout=end"">Logout</a>",!
	Write "</header>",!
	Write "<div class=""context"">Signed in as <strong>",tUser,"</strong></div>",!

	Write "<div class=""layout"">",!
	Write "<main class=""content prose"">",!

	// 1 — Congratulations.
	Write "<section class=""panel"">",!
	Write "<div class=""panel-header"">You're in &#127881;</div>",!
	Write "<div class=""panel-body"">",!
	Write "<p>Congratulations &mdash; you found this page and you've set your own password. Your account is ready, and you can start calling the hackathon's shared FHIR&nbsp;R4 server right away.</p>",!
	Write "<p>Everything you need to make your first request is below.</p>",!
	Write "</div></section>",!

	// 2 — Base address.
	Write "<section class=""panel"">",!
	Write "<div class=""panel-header"">FHIR server base address</div>",!
	Write "<div class=""panel-body"">",!
	Write "<p>Point your FHIR client at this base URL &mdash; every interaction (read, search, create&hellip;) hangs off it:</p>",!
	Write "<p><span class=""addr base"">",tBase,"</span></p>",!
	Write "<p class=""muted"">For example, the server's capability statement is at <code><span class=""base"">",tBase,"</span>/metadata</code>.</p>",!
	Write "</div></section>",!

	// 3 — Authentication / authorization.
	Write "<section class=""panel"">",!
	Write "<div class=""panel-header"">Authentication</div>",!
	Write "<div class=""panel-body"">",!
	Write "<p><strong>HTTP Basic authentication is the only supported mechanism, and it is required on every request.</strong> There is no OAuth, no token endpoint, no anonymous access &mdash; send your username and password with each call.</p>",!
	Write "<p class=""muted"">Use the username and the new password you just set.</p>",!
	Write "</div></section>",!

	// 4 — Shared repository etiquette.
	Write "<section class=""panel warn"">",!
	Write "<div class=""panel-header"">One shared repository &mdash; please be a good neighbour</div>",!
	Write "<div class=""panel-body"">",!
	Write "<p>Every team authenticates against the <strong>same FHIR repository</strong>. You will see resources created by other participants, and they will see yours.</p>",!
	Write "<p><strong>Only modify or delete resources that you created yourself.</strong> Leave everyone else's data untouched &mdash; a careless <code>PUT</code> or <code>DELETE</code> on a shared resource can break another team's demo.</p>",!
	Write "</div></section>",!

	// 5 — curl examples (username/password left as placeholders).
	Write "<section class=""panel"">",!
	Write "<div class=""panel-header"">Try it &mdash; example interactions</div>",!
	Write "<div class=""panel-body"">",!
	Write "<p>Copy a command, then replace <span class=""ph"">USERNAME</span> and <span class=""ph"">PASSWORD</span> with your own credentials.</p>",!

	// 5.a — read the capability statement (metadata).
	Write "<p><strong>Read the server metadata</strong> (its FHIR capability statement):</p>",!
	Write "<div class=""cmd""><button class=""copy-btn"" type=""button"" onclick=""fhCopy(this)"">Copy</button>",!
	Write "<pre class=""curl"">curl -u <span class=""ph"">USERNAME</span>:<span class=""ph"">PASSWORD</span> \",!
	Write "  -H ""Accept: application/fhir+json"" \",!
	Write "  <span class=""base"">",tBase,"</span>/metadata</pre></div>",!

	// 5.b — search for Patient resources.
	Write "<p><strong>Search for Patient resources</strong> (here, by family name):</p>",!
	Write "<div class=""cmd""><button class=""copy-btn"" type=""button"" onclick=""fhCopy(this)"">Copy</button>",!
	Write "<pre class=""curl"">curl -u <span class=""ph"">USERNAME</span>:<span class=""ph"">PASSWORD</span> \",!
	Write "  -H ""Accept: application/fhir+json"" \",!
	Write "  ""<span class=""base"">",tBase,"</span>/Patient?family=Smith&_count=10""</pre></div>",!

	Write "</div></section>",!

	// 6 — Documentation link.
	Write "<section class=""panel"">",!
	Write "<div class=""panel-header"">Documentation</div>",!
	Write "<div class=""panel-body"">",!
	Write "<p>The full list of supported FHIR API interactions &mdash; reads, searches, creates, updates, and the search parameters each resource accepts &mdash; is documented here:</p>",!
	Write "<p><a class=""ext-link"" href=""",..#DOCSURL,""" target=""_blank"" rel=""noopener"">Supported FHIR API interactions<span class=""newtab"" aria-hidden=""true"">&#8599;</span></a></p>",!
	Write "</div></section>",!

	Write "</main>",!
	Write "</div>",!

	// Inline script: back the Copy buttons always; overwrite every .base with the
	// browser's true origin ONLY when no external URL is configured (otherwise the
	// configured canonical base, already rendered, must stand). Single-quoted
	// throughout so no double-quote escaping is needed.
	Write "<script>",!
	If 'tConfigured {
		Write "(function(){var b=location.origin+'",..#FHIRBASE,"';var e=document.getElementsByClassName('base');for(var i=0;i<e.length;i++){e[i].textContent=b;}})();",!
	}
	Write "function fhCopy(btn){var pre=btn.parentNode.getElementsByTagName('pre')[0];navigator.clipboard.writeText(pre.innerText).then(function(){var t=btn.textContent;btn.textContent='Copied!';setTimeout(function(){btn.textContent=t;},1200);});}",!
	Write "</script>",!

	Write "</body></html>",!
	Return $$$OK
}

/// Best-effort base URL from the current request, used only when no external URL is
/// configured (<class>Hackathon.Config</class>) and then only as the no-script
/// fallback (the inline script replaces it with the browser's real origin). Prefers the
/// <b>Host</b> header (it carries the port the client actually used) over
/// <b>SERVER_NAME</b>/<b>SERVER_PORT</b>; honours <b>X-Forwarded-Proto</b> if a proxy
/// set it, else falls back to the request's own scheme. Returns origin + FHIRBASE;
/// the caller HTML-escapes it (the Host header is client-supplied).
ClassMethod GuessBase() As %String [ Private ]
{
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

	Return tScheme_"://"_tHost_..#FHIRBASE
}

/// HTML-escape one dynamic string before it reaches the page (<b>&</b> first, then
/// <b>&lt;</b>/<b>&gt;</b>/quotes &mdash; all handled by the <b>O</b>/HTML mode).
ClassMethod Esc(pText As %String) As %String [ Private ]
{
	Return $ZConvert(pText, "O", "HTML")
}

}
