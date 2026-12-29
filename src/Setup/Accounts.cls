/// <p>Iteration 002 — connectathon-admins. A general-purpose, reusable
/// account-provisioning utility: create <b>one</b> IRIS user from arguments,
/// idempotently. <method>startup.script</method> calls it once per organizer
/// (anssi, janne, kalle, mikael); the same method is reused later to provision
/// participant accounts.</p>
///
/// <p>This is a thin, opinionated wrapper over the shipped
/// <class>Security.Users</class>.<method>Create</method> primitive — not a
/// reimplementation. It adds: a <class>%Status</class> boundary (callers compose
/// or <b>$$$ThrowOnError</b> instead of catching exceptions), <b>skip-if-exists</b>
/// idempotency (safe to re-run on every start), and self-scoping to <b>%SYS</b> so
/// callers need not <b>Zn</b> first.</p>
///
/// <example>
/// Set sc = ##class(Setup.Accounts).CreateUser("anssi", "sys", "%All", 1, "Anssi")
/// </example>
Class Setup.Accounts
{

/// <p>Create one IRIS user named <var>pUsername</var> with password
/// <var>pPassword</var> and the comma-delimited role list <var>pRoles</var> (the
/// native <class>Security.Users</class> form, e.g. <b>"%All"</b> or
/// <b>"%All,%Developer"</b>). The user is always created <b>enabled</b>; when
/// <var>pChangePassword</var>=1 it is flagged change-password-on-next-login.</p>
///
/// <p><b>Skip-if-exists:</b> if <var>pUsername</var> already exists the account is
/// left <em>untouched</em> — preserving any password a user already changed — and
/// <b>$$$OK</b> is returned. The method never overwrites an existing account.</p>
///
/// <p>Self-scopes to <b>%SYS</b> via <b>New $Namespace</b> (auto-restored on
/// return), so <method>startup.script</method> callers need not switch namespace
/// first. Returns a <class>%Status</class>; the shipped primitive's error is caught
/// at the boundary and converted — this method never throws past itself and never
/// returns <b>$$$OK</b> after a caught error.</p>
ClassMethod CreateUser(pUsername As %String, pPassword As %String, pRoles As %String, pChangePassword As %Boolean = 1, pFullName As %String = "") As %Status
{
	Try {
		// Security.Users lives in %SYS; New stacks $Namespace so the caller's
		// namespace is restored on return.
		New $Namespace
		Set $Namespace = "%SYS"

		// Skip-if-exists: leave an existing account (and any password a user
		// already changed) untouched, and report success.
		If ##class(Security.Users).Exists(pUsername) {
			Return $$$OK
		}

		// Create(Username, UserRoles, Password, FullName, NameSpace, Routine,
		//        ExpirationDate, ChangePassword, Enabled, ...). The three args
		// between FullName and ChangePassword are left unset; Enabled is always 1.
		$$$ThrowOnError(##class(Security.Users).Create(pUsername, pRoles, pPassword, pFullName, , , , pChangePassword, 1))

		Return $$$OK
	} Catch ex {
		Return ex.AsStatus()
	}
}

}
