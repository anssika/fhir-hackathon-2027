/// <p>Unit tests for <class>Setup.Accounts</class> — iteration 002
/// (connectathon-admins). Verifies the reusable <method>CreateUser</method>
/// account-provisioning utility: create-with-flags, skip-if-exists, and
/// idempotency.</p>
///
/// <p>Kept under <b>tests/</b> (not <b>src/</b>) so it is <em>not</em> baked into
/// the built image — imported on demand before a test run and executed via the
/// <b>iris_test</b> MCP tool against the <b>FHIRSERVER</b> namespace.</p>
///
/// <p>Each test provisions and tears down a throwaway user (not an organizer
/// name) so reruns start clean. Assertions read account state back through
/// <class>Security.Users</class>.<method>Get</method> and cover <em>flags only</em>
/// — exists, enabled, roles, change-password; real password authentication is
/// covered by the manual portal login at the Verify gate, not here.</p>
Class Setup.Tests.Accounts Extends %UnitTest.TestCase
{

/// Throwaway username used across tests; never an organizer account.
Parameter TESTUSER = "zzUnitTestAcct";

/// Delete the throwaway user before and after each test, so a prior failed run
/// can't leave state that masks a real failure.
Method OnBeforeOneTest(testname As %String) As %Status
{
	Return ..DeleteTestUser()
}

Method OnAfterOneTest(testname As %String) As %Status
{
	Return ..DeleteTestUser()
}

/// Remove the throwaway user if present. Runs in %SYS; Delete of a non-existent
/// user is harmless.
Method DeleteTestUser() As %Status
{
	New $Namespace
	Set $Namespace = "%SYS"
	Do ##class(Security.Users).Delete(..#TESTUSER)
	Return $$$OK
}

/// Read the throwaway user's properties back through <class>Security.Users</class>
/// in %SYS. Scoping the %SYS switch inside a helper (auto-restored on return)
/// keeps the test bodies in FHIRSERVER, where <class>Setup.Accounts</class> is
/// compiled and resolvable — the test must not call <method>CreateUser</method>
/// while itself switched to %SYS.
Method GetTestUser(ByRef pProps As %String) As %Status
{
	New $Namespace
	Set $Namespace = "%SYS"
	Return ##class(Security.Users).Get(..#TESTUSER, .pProps)
}

/// Does the throwaway user exist? Reads through %SYS (helper-scoped). Named
/// without a Test prefix so %UnitTest does not treat it as a test method.
Method UserExists() As %Boolean
{
	New $Namespace
	Set $Namespace = "%SYS"
	Return ##class(Security.Users).Exists(..#TESTUSER)
}

/// Mutate the throwaway user out-of-band in %SYS, to simulate a user having
/// changed their password (and cleared the forced-change flag) after first login.
Method ModifyTestUser(pPassword As %String, pChangePassword As %Boolean) As %Status
{
	New $Namespace
	Set $Namespace = "%SYS"
	Set props("Password") = pPassword
	Set props("ChangePassword") = pChangePassword
	Return ##class(Security.Users).Modify(..#TESTUSER, .props)
}

/// Create a fresh user and assert it exists, is enabled, holds exactly the
/// requested roles, and carries the change-password-on-next-login flag.
Method TestCreateSetsFlags()
{
	Set sc = ##class(Setup.Accounts).CreateUser(..#TESTUSER, "sys", "%All", 1, "Unit Test Acct")
	Do $$$AssertStatusOK(sc, "CreateUser returns success")

	Do $$$AssertTrue(..UserExists(), "user exists after create")
	Set sc = ..GetTestUser(.props)
	Do $$$AssertStatusOK(sc, "Security.Users.Get succeeds")
	Do $$$AssertEquals(props("Enabled"), 1, "user is enabled")
	Do $$$AssertEquals(props("Roles"), "%All", "user holds exactly the %All role")
	Do $$$AssertEquals(props("ChangePassword"), 1, "change-password-on-next-login is set")
}

/// Skip-if-exists: an existing account must be left untouched. Create the user,
/// mutate its password out-of-band, then re-call CreateUser with a *different*
/// password and assert the account still exists, still enabled, and the call
/// returns success without overwriting.
Method TestSkipIfExists()
{
	Set sc = ##class(Setup.Accounts).CreateUser(..#TESTUSER, "sys", "%All", 1)
	Do $$$AssertStatusOK(sc, "initial CreateUser succeeds")

	// Simulate a user having changed their password (and cleared the forced-change
	// flag) after first login. The %SYS switch is scoped inside the helper so this
	// test body stays in FHIRSERVER, where the CreateUser call below resolves.
	Set sc = ..ModifyTestUser("changedByUser", 0)
	Do $$$AssertStatusOK(sc, "out-of-band password change applied")

	// Re-provision with different values — must be a no-op that reports success.
	Set sc = ##class(Setup.Accounts).CreateUser(..#TESTUSER, "differentpw", "%Developer", 1)
	Do $$$AssertStatusOK(sc, "re-CreateUser on an existing account returns success")

	// Account untouched: the user's changed state survives.
	Set sc = ..GetTestUser(.after)
	Do $$$AssertStatusOK(sc, "Get after re-create succeeds")
	Do $$$AssertEquals(after("Enabled"), 1, "still enabled")
	Do $$$AssertEquals(after("Roles"), "%All", "roles unchanged (not overwritten to %Developer)")
	Do $$$AssertEquals(after("ChangePassword"), 0, "user's cleared change-password flag survives")
}

/// Idempotent: calling CreateUser twice yields the same end state and no error.
Method TestIdempotent()
{
	Set sc1 = ##class(Setup.Accounts).CreateUser(..#TESTUSER, "sys", "%All", 1)
	Do $$$AssertStatusOK(sc1, "first CreateUser succeeds")
	Set sc2 = ##class(Setup.Accounts).CreateUser(..#TESTUSER, "sys", "%All", 1)
	Do $$$AssertStatusOK(sc2, "second CreateUser succeeds (idempotent)")

	Do $$$AssertTrue(..UserExists(), "user still exists after two calls")
	Set sc = ..GetTestUser(.props)
	Do $$$AssertStatusOK(sc, "Get succeeds")
	Do $$$AssertEquals(props("Roles"), "%All", "roles stable across repeated calls")
	Do $$$AssertEquals(props("ChangePassword"), 1, "change-password flag stable")
}

}
