/// <p>Iteration 004 — unit guard for <class>Hackathon.Participants</class>. The page
/// itself (list rendering, the reveal form, the one-time password banner, forced
/// password change at first login) is verified manually in a browser; this covers
/// the two deterministic, server-side units the iteration spec named:</p>
///
/// <ul>
/// <li><method>TestGenPassword</method> — the generated initial password is exactly
///     4 characters, every one an uppercase A&ndash;Z letter (so it also clears the
///     instance <b>3.255ANP</b> password pattern).</li>
/// <li><method>TestCreateContract</method> — provisioning a throwaway account the
///     way the page does (<class>Setup.Accounts</class>.<method>CreateUser</method>
///     with role <class>%DB_FHIRSERVER</class>, change-password set) yields an
///     enabled user whose role set is <em>exactly</em> that one role and whose
///     change-password flag is on &mdash; the definition of "a participant". The
///     account is removed again in <method>OnAfterOneTest</method> so the suite
///     leaves no residue.</li>
/// </ul>
///
/// <p>Run via the iris-agentic-dev <b>iris_test</b> tool against FHIRSERVER, e.g.
/// pattern <b>Hackathon.Tests.Participants</b>.</p>
Class Hackathon.Tests.Participants Extends %UnitTest.TestCase
{

/// A username unlikely to collide with any real account; created and torn down
/// within this suite.
Parameter TESTUSER = "zz_hackathon_test_participant";

/// Always remove the throwaway account after each test, whether it passed or not,
/// so a failed run does not leave a stray user behind.
Method OnAfterOneTest(testname As %String) As %Status
{
	Do ..DropUser(..#TESTUSER)
	Return $$$OK
}

/// The generated password is 4 characters, each an uppercase letter A–Z.
Method TestGenPassword()
{
	// Sample several times — $Random output varies, so one call could pass by luck.
	For iter = 1:1:50 {
		Set pw = ##class(Hackathon.Participants).GenPassword()
		Do $$$AssertEquals($Length(pw), 4, "password is 4 characters: '"_pw_"'")
		For i = 1:1:$Length(pw) {
			Set code = $Ascii($Extract(pw, i))
			Do $$$AssertTrue((code >= 65) && (code <= 90), "char "_i_" is A–Z: '"_$Extract(pw, i)_"'")
		}
	}
}

/// Creating an account the way the page does yields a participant: enabled, role set
/// exactly %DB_FHIRSERVER, change-password-on-next-login on.
///
/// <p>Runs from FHIRSERVER (this test's namespace) because <class>Setup.Accounts</class>
/// and <class>Hackathon.Participants</class> are FHIRSERVER-only classes — a
/// <b>##class()</b> reference to them from %SYS fails with &lt;CLASS DOES NOT EXIST&gt;.
/// The %SYS-only <class>Security.Users</class> inspection is confined to its own
/// <b>New $Namespace</b> block so the surrounding FHIRSERVER-only calls still resolve.</p>
Method TestCreateContract()
{
	// Start clean in case a prior aborted run left the user behind.
	Do ..DropUser(..#TESTUSER)

	// These two calls MUST run from FHIRSERVER (do not switch namespace around them).
	Set pw = ##class(Hackathon.Participants).GenPassword()
	Set sc = ##class(Setup.Accounts).CreateUser(..#TESTUSER, pw, "%DB_FHIRSERVER", 1)
	Do $$$AssertStatusOK(sc, "CreateUser succeeded")

	// Inspect the created account in %SYS, scoped so FHIRSERVER is restored after.
	New $Namespace
	Set $Namespace = "%SYS"
	Set exists = ##class(Security.Users).Exists(..#TESTUSER)
	Do $$$AssertTrue(exists, "account exists after create")
	If 'exists Return

	Set sc = ##class(Security.Users).Get(..#TESTUSER, .props)
	Do $$$AssertStatusOK(sc, "Security.Users.Get succeeded")
	Do $$$AssertEquals($ZStrip($Get(props("Roles")), "<>W"), "%DB_FHIRSERVER", "role set is exactly %DB_FHIRSERVER")
	Do $$$AssertEquals(+$Get(props("Enabled")), 1, "account is enabled")
	Do $$$AssertEquals(+$Get(props("ChangePassword")), 1, "change-password-on-next-login is set")
}

/// Delete an IRIS user if present. Self-contained %SYS scope so callers stay in
/// their own namespace.
ClassMethod DropUser(pUsername As %String) [ Private ]
{
	New $Namespace
	Set $Namespace = "%SYS"
	If ##class(Security.Users).Exists(pUsername) {
		Do ##class(Security.Users).Delete(pUsername)
	}
}

}
