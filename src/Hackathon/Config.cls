/// <p>Single source of the <b>externally advertised base URL</b> for the web console
/// pages. In a real deployment the server sits behind a DNS name on some other machine,
/// and the address a participant must type is <em>not</em> what IRIS can infer from the
/// request it receives (behind the Web Gateway the scheme is terminated and the CGI
/// host/port need not match the browser's). So the canonical origin is configured once,
/// out-of-band, and read here.</p>
///
/// <p><b>Where the value comes from.</b> The container env var <b>EXTERNAL_BASE_URL</b>
/// (wired through <code>.env</code> &rarr; compose &rarr; <code>startup.script</code>)
/// is stored at container start into <b>^Hackathon.Config("ExternalBaseURL")</b> in the
/// FHIRSERVER database. Change the deployed address by editing <code>.env</code> and
/// restarting &mdash; no image rebuild. When it is blank (the local/hackathon default),
/// <method>ExternalOrigin</method> returns <b>""</b> and the pages fall back to deriving
/// the address from the browser's own location.</p>
///
/// <p><b>Normalization.</b> <method>ExternalOrigin</method> returns a clean
/// <code>scheme://host[:port]</code> origin &mdash; trailing slashes trimmed and the
/// default port for the scheme omitted (<code>:80</code> for http, <code>:443</code> for
/// https) &mdash; so callers can append a fixed path (<code>/fhir/r4</code>, the console
/// pages) without worrying about shape.</p>
///
/// <p><b>Operator contract.</b> Configure an <em>origin only</em> &mdash; scheme + host
/// + optional port, no path. A path is passed through rather than rejected, so a
/// mis-configured value like <code>https://h/foo</code> yields a plausible-but-wrong
/// endpoint (<code>https://h/foo/fhir/r4</code>) instead of a loud error. A bracketed
/// IPv6 literal host (<code>https://[::1]:443</code>) is likewise <b>not</b> supported by
/// the port-stripping &mdash; use a hostname. Neither case is realistic for a DNS
/// deployment, but do not configure them.</p>
Class Hackathon.Config
{

/// Global holding the raw, unnormalized configured URL (set by startup.script from the
/// EXTERNAL_BASE_URL env var). Named here so there is one spelling of the subscript.
Parameter GLOBALNODE = "^Hackathon.Config(""ExternalBaseURL"")";

/// The configured external origin as a normalized <code>scheme://host[:port]</code>
/// string (no trailing slash; default port omitted), or <b>""</b> when no external URL
/// is configured &mdash; in which case callers derive the address from the request/
/// browser instead. Reads the raw value from the global and runs it through
/// <method>Normalize</method>.
ClassMethod ExternalOrigin() As %String
{
	Return ..Normalize($Get(@..#GLOBALNODE))
}

/// Normalize a configured URL into a bare <code>scheme://host[:port]</code> origin:
/// trim surrounding whitespace, strip trailing slashes, lower-case the scheme, and drop
/// the port when it is the scheme default (<b>80</b> for http, <b>443</b> for https).
/// Returns <b>""</b> for an empty/blank input. A value with no <code>://</code> is
/// returned host-only (no scheme) &mdash; configure the scheme explicitly to control
/// http vs https. Not Private so a unit test can assert its shaping directly.
ClassMethod Normalize(pUrl As %String) As %String
{
	Set pUrl = $ZStrip($Get(pUrl), "<>W")
	If pUrl = "" Return ""

	// Strip any trailing slashes.
	While $Extract(pUrl, *) = "/" {
		Set pUrl = $Extract(pUrl, 1, *-1)
	}
	If pUrl = "" Return ""

	// Split scheme from the rest. No "://" present -> treat the whole value as the
	// authority with no scheme (host-only).
	If pUrl [ "://" {
		Set tScheme = $ZConvert($Piece(pUrl, "://", 1), "L")
		Set tRest = $Piece(pUrl, "://", 2, *)
	} Else {
		Set tScheme = "", tRest = pUrl
	}

	// Authority is everything up to a first path slash (origins carry no path, but be
	// defensive); keep any trailing path so a mis-configured value is at least preserved.
	Set tAuthority = $Piece(tRest, "/", 1)
	Set tPath = $Extract(tRest, $Length(tAuthority) + 1, *)

	Set tHost = $Piece(tAuthority, ":", 1)
	Set tPort = $Piece(tAuthority, ":", 2)
	If (tScheme = "http"), (tPort = 80) {
		Set tPort = ""
	} ElseIf (tScheme = "https"), (tPort = 443) {
		Set tPort = ""
	}

	Set tOut = $Select(tScheme '= "":tScheme_"://", 1:"") _ tHost
	Set:tPort'="" tOut = tOut _ ":" _ tPort
	Return tOut _ tPath
}

}
