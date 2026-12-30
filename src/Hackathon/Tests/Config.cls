/// <p>Unit guard for <class>Hackathon.Config</class> &mdash; the single source of the
/// externally advertised base URL that the console pages render participant-facing
/// links from. The page rendering is verified manually in a browser; this covers the
/// two deterministic, pure units:</p>
///
/// <ul>
/// <li><method>TestNormalize</method> &mdash; the shaping of a configured URL into a
///     bare <code>scheme://host[:port]</code> origin: default port (<b>:80</b>/<b>:443</b>)
///     dropped, non-default port kept, trailing slashes trimmed, blank stays blank.</li>
/// <li><method>TestExternalOrigin</method> &mdash; <method>ExternalOrigin</method> reads
///     the configured value from the global and normalizes it, returning <b>""</b> when
///     unset. The global is saved and restored around the test so the running
///     container's real configuration is left untouched.</li>
/// </ul>
///
/// <p>Run via the iris-agentic-dev <b>iris_test</b> tool against FHIRSERVER, e.g.
/// pattern <b>Hackathon.Tests.Config</b>.</p>
Class Hackathon.Tests.Config Extends %UnitTest.TestCase
{

/// Normalize collapses each raw value to the expected clean origin.
Method TestNormalize()
{
	// input -> expected, as $ListBuild pairs.
	Set cases = $ListBuild(
		$ListBuild("https://fhir.example.org", "https://fhir.example.org"),
		$ListBuild("https://fhir.example.org:443", "https://fhir.example.org"),
		$ListBuild("https://fhir.example.org:443/", "https://fhir.example.org"),
		$ListBuild("http://host:80", "http://host"),
		$ListBuild("http://host:52773", "http://host:52773"),
		$ListBuild("https://h:8443", "https://h:8443"),
		$ListBuild("  https://h/  ", "https://h"),
		$ListBuild("", ""))

	Set ptr = 0
	While $ListNext(cases, ptr, pair) {
		Set in = $List(pair, 1), exp = $List(pair, 2)
		Do $$$AssertEquals(##class(Hackathon.Config).Normalize(in), exp, "Normalize('"_in_"') = '"_exp_"'")
	}
}

/// ExternalOrigin reads the configured global and normalizes it; unset -> "".
/// The live value is saved and restored so the test leaves no residue.
Method TestExternalOrigin()
{
	Set node = "^Hackathon.Config(""ExternalBaseURL"")"
	Set had = $Data(@node), saved = $Get(@node)

	Set @node = "https://fhir.example.org:443/"
	Do $$$AssertEquals(##class(Hackathon.Config).ExternalOrigin(), "https://fhir.example.org", "configured value is normalized")

	Set @node = ""
	Do $$$AssertEquals(##class(Hackathon.Config).ExternalOrigin(), "", "blank configuration -> empty origin")

	Kill @node
	Do $$$AssertEquals(##class(Hackathon.Config).ExternalOrigin(), "", "unset configuration -> empty origin")

	// Restore the live value exactly as it was.
	If had {
		Set @node = saved
	}
}

}
