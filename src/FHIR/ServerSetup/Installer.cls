/// <p>Capability 1 — FHIR server provisioning. A thin, opinionated wrapper over
/// InterSystems' shipped <class>HS.FHIRServer.Installer</class> primitives that
/// takes an already-existing (CPF-created) namespace to a working R4 FHIR endpoint
/// in one idempotent call.</p>
///
/// <p>This is <b>not</b> a reimplementation — it drives the documented HS install
/// chain (<method>Foundation.Install</method> → <method>InstallNamespace</method> →
/// <method>InstallInstance</method> → optional <method>UpdateInstance</method>),
/// adding: a <class>%Status</class> boundary (callers compose or
/// <b>$$$ThrowOnError</b> as they like, instead of catching exceptions),
/// idempotency (safe to re-run on every build/start), and a <class>%DynamicObject</class>
/// config bag with sensible R4 defaults.</p>
///
/// <example>
/// Set sc = ##class(FHIR.ServerSetup.Installer).InstallEndpoint("FHIRSERVER", "/fhir/r4")
/// </example>
Class FHIR.ServerSetup.Installer
{

/// Default interactions strategy when <var>pConfig.strategyClass</var> is omitted.
Parameter DEFAULTSTRATEGY = "HS.FHIRServer.Storage.JsonAdvSQL.InteractionsStrategy";

/// Default metadata package(s) when <var>pConfig.packages</var> is omitted.
Parameter DEFAULTPACKAGES = "hl7.fhir.r4.core@4.0.1";

/// <p>Take the already-existing namespace <var>pNamespace</var> to a working FHIR
/// endpoint served at <var>pEndpoint</var> (e.g. <b>/fhir/r4</b>). The namespace is
/// assumed to exist (the CPF created it); this method FHIR-<em>enables</em> it and
/// installs the endpoint.</p>
///
/// <p><b>Idempotent:</b> if the endpoint already exists, returns <b>$$$OK</b>
/// immediately without redoing the (expensive) foundation/namespace install.</p>
///
/// <p><var>pDisplayName</var> is the Management-Portal label. The service-config name
/// (the identifier productions and the <b>FHIR.Interop</b> classes reference) is set
/// separately via <method>SetServiceConfigName</method> after install, not here —
/// keeping this method's job to "install the endpoint".</p>
///
/// <p><var>pConfig</var> is an optional <class>%DynamicObject</class> bag for the
/// remaining knobs; omitted keys are defaulted: <var>strategyClass</var>,
/// <var>packages</var>, <var>oauthClientName</var>, <var>description</var>.</p>
///
/// <p>Returns a <class>%Status</class> — HS primitives that throw are caught at the
/// boundary and converted, so this method never throws past itself.</p>
ClassMethod InstallEndpoint(pNamespace As %String, pEndpoint As %String, pDisplayName As %String = "", pConfig As %DynamicObject = "") As %Status
{
	Try {
		Set tConfig = ..ApplyConfigDefaults(pConfig)

		// Operate inside the target namespace; New stacks $Namespace so the
		// caller's namespace is restored on return. A non-existent namespace
		// throws <NAMESPACE> here and is reported as a failed %Status.
		New $Namespace
		Set $Namespace = pNamespace

		// Idempotency: nothing to do if the endpoint is already installed.
		If ##class(HS.FHIRServer.ServiceAdmin).EndpointExists(pEndpoint) {
			Return $$$OK
		}

		// FHIR-enable the foundation namespace (self-idempotent in HS, but only
		// reached when the endpoint does not yet exist — see short-circuit above).
		$$$ThrowOnError(##class(HS.Util.Installer.Foundation).Install(pNamespace, .tVars))

		// Add the FHIR-enabled-namespace elements, then install the endpoint
		// instance. These HS primitives throw on error (caught below). packages
		// is passed as a plain %String — InstallInstance's pPackageList is typed
		// %String, not %List. pDisplayName flows straight into the instance.
		Do ##class(HS.FHIRServer.Installer).InstallNamespace(pNamespace)
		Do ##class(HS.FHIRServer.Installer).InstallInstance(pEndpoint, tConfig.strategyClass, tConfig.packages, tConfig.oauthClientName, tConfig.description, 1, "", "", pDisplayName)

		Return $$$OK
	} Catch ex {
		Return ex.AsStatus()
	}
}

/// <p>Reconfigure an <em>already-installed</em> endpoint at <var>pEndpoint</var> in
/// <var>pNamespace</var>. The namespace is the endpoint's own — the HS endpoint
/// registry is namespace-local, so there is no reliable endpoint→namespace lookup;
/// the caller names it (symmetric with <method>InstallEndpoint</method>).</p>
///
/// <p><var>pConfig</var> is one flat <class>%DynamicObject</class> bag. The four
/// endpoint-level keys — <var>displayName</var>, <var>serviceConfigName</var>,
/// <var>oauthClientName</var>, <var>enabled</var> — map to the corresponding
/// <method>UpdateInstance</method> arguments; every other key is treated as an
/// <class>HS.FHIRServer.API.ConfigData</class> property name (e.g.
/// <var>MaxSearchResults</var>) and set on the endpoint's ConfigData.</p>
///
/// <p><b>Partial update:</b> current endpoint-level values and the current
/// ConfigData are read first, then only the supplied keys are overlaid, so keys
/// absent from <var>pConfig</var> are left untouched. <b>Idempotent.</b></p>
///
/// <p>A <b>missing</b> endpoint yields a failed <class>%Status</class> (no throw,
/// nothing installed). An unknown ConfigData key throws <PROPERTY DOES NOT EXIST>,
/// caught at the boundary and returned as a failed <class>%Status</class>.</p>
ClassMethod ConfigureEndpoint(pNamespace As %String, pEndpoint As %String, pConfig As %DynamicObject = "") As %Status
{
	Try {
		If '$IsObject(pConfig) Set pConfig = {}

		// Operate inside the endpoint's namespace; New stacks $Namespace so the
		// caller's is restored on return. A bad namespace throws <NAMESPACE> here.
		New $Namespace
		Set $Namespace = pNamespace

		// Missing endpoint → failed %Status, install nothing.
		If '##class(HS.FHIRServer.ServiceAdmin).EndpointExists(pEndpoint) {
			Return $$$ERROR($$$GeneralError, "FHIR endpoint '" _ pEndpoint _ "' does not exist in namespace '" _ pNamespace _ "'")
		}

		// Read current endpoint-level settings so unspecified keys survive the
		// UpdateInstance call (which takes the full set, not a delta).
		Set tInstanceId = ##class(HS.FHIRServer.ServiceAdmin).GetInstanceIdForEndpoint(pEndpoint)
		Set tCSP = ##class(HS.Util.RESTCSPConfig).URLIndexOpen(pEndpoint)
		Set tDisplayName = ##class(HS.FHIRServer.ServiceAdmin).GetInstanceDisplayName(tInstanceId)
		Set tEnabled = ##class(HS.FHIRServer.ServiceAdmin).IsEndpointEnabled(pEndpoint)
		Set tServiceConfigName = $Select($IsObject(tCSP): tCSP.ServiceConfigName, 1: "")
		Set tOAuthClientName = $Select($IsObject(tCSP): tCSP.OAuthClientName, 1: "")

		// Overlay supplied endpoint-level keys.
		If pConfig.%IsDefined("displayName") Set tDisplayName = pConfig.displayName
		If pConfig.%IsDefined("serviceConfigName") Set tServiceConfigName = pConfig.serviceConfigName
		If pConfig.%IsDefined("oauthClientName") Set tOAuthClientName = pConfig.oauthClientName
		If pConfig.%IsDefined("enabled") Set tEnabled = pConfig.enabled

		// Read the current ConfigData, overlay the remaining (tuning) keys onto it.
		Set tStrategy = ##class(HS.FHIRServer.API.InteractionsStrategy).GetStrategyForEndpoint(pEndpoint)
		If '$IsObject(tStrategy) Return $$$ERROR($$$GeneralError, "no interactions strategy for endpoint '" _ pEndpoint _ "'")
		Set tConfigData = tStrategy.GetServiceConfigData()
		Set tIterator = pConfig.%GetIterator()
		While tIterator.%GetNext(.tKey, .tValue) {
			// Endpoint-level keys were applied above; everything else is ConfigData.
			If (tKey = "displayName") || (tKey = "serviceConfigName") || (tKey = "oauthClientName") || (tKey = "enabled") Continue
			Set $Property(tConfigData, tKey) = tValue
		}

		// Write the full resolved set back through the HS update path. UpdateInstance
		// is a void method — it reports status through its Output pCallbackStatus
		// argument, so it must be invoked with Do (calling it in function context
		// raises <COMMAND> "Function must return a value"); the event callback's
		// status is then surfaced explicitly.
		Do ##class(HS.FHIRServer.Installer).UpdateInstance(pEndpoint, tConfigData.AsJSONString(), tEnabled, tServiceConfigName, tOAuthClientName, tDisplayName, .tCallbackStatus)
		$$$ThrowOnError($Get(tCallbackStatus, $$$OK))

		Return $$$OK
	} Catch ex {
		Return ex.AsStatus()
	}
}

/// Enable or disable the endpoint at <var>pEndpoint</var> in <var>pNamespace</var>.
/// Focused helper over <method>ConfigureEndpoint</method>.
ClassMethod SetEndpointEnabled(pNamespace As %String, pEndpoint As %String, pEnabled As %Boolean) As %Status
{
	Set tConfig = {}
	Do tConfig.%Set("enabled", pEnabled, "boolean")
	Return ..ConfigureEndpoint(pNamespace, pEndpoint, tConfig)
}

/// Set the Management-Portal display name of the endpoint at <var>pEndpoint</var> in
/// <var>pNamespace</var>. Focused helper over <method>ConfigureEndpoint</method>.
ClassMethod SetDisplayName(pNamespace As %String, pEndpoint As %String, pDisplayName As %String) As %Status
{
	Set tConfig = {}
	Set tConfig.displayName = pDisplayName
	Return ..ConfigureEndpoint(pNamespace, pEndpoint, tConfig)
}

/// Set the CSP service-config name of the endpoint at <var>pEndpoint</var> in
/// <var>pNamespace</var>. Focused helper over <method>ConfigureEndpoint</method>.
ClassMethod SetServiceConfigName(pNamespace As %String, pEndpoint As %String, pServiceConfigName As %String) As %Status
{
	Set tConfig = {}
	Set tConfig.serviceConfigName = pServiceConfigName
	Return ..ConfigureEndpoint(pNamespace, pEndpoint, tConfig)
}

/// Return a normalized <class>%DynamicObject</class> with every config key present:
/// caller-supplied values where given, charter defaults otherwise.
ClassMethod ApplyConfigDefaults(pConfig As %DynamicObject = "") As %DynamicObject [ Private ]
{
	If '$IsObject(pConfig) Set pConfig = {}
	Set tConfig = {}
	// serviceConfigName and displayName are dedicated InstallEndpoint arguments, not
	// config-bag keys — the bag carries only these four.
	Set tConfig.strategyClass = ..ConfigValue(pConfig, "strategyClass", ..#DEFAULTSTRATEGY)
	Set tConfig.packages = ..ConfigValue(pConfig, "packages", ..#DEFAULTPACKAGES)
	Set tConfig.oauthClientName = ..ConfigValue(pConfig, "oauthClientName", "")
	Set tConfig.description = ..ConfigValue(pConfig, "description", "")
	Return tConfig
}

/// One config key with its default: <var>pDefault</var> when the key is absent or
/// an empty string, otherwise the supplied value.
ClassMethod ConfigValue(pConfig As %DynamicObject, pKey As %String, pDefault As %String) As %String [ Private ]
{
	If 'pConfig.%IsDefined(pKey) Return pDefault
	Set tValue = pConfig.%Get(pKey)
	If tValue = "" Return pDefault
	Return tValue
}

}
