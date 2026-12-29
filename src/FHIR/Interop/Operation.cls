/// <p>An alternative implementation of the operation class for using journaled alternatives of message classes
/// <class>HS.FHIRServer.Interop.Request</class> and <class>HS.FHIRServer.Interop.Response</class>.</p>
///
Class FHIR.Interop.Operation Extends HS.FHIRServer.Interop.Operation
{

XData MessageMap
{
<MapItems>
	<MapItem MessageType="FHIR.Interop.Request">
		<Method>DispatchRequestInterop</Method>
	</MapItem>
</MapItems>
}

Method DispatchRequestInterop(interopRequest As FHIR.Interop.Request, Output interopResponse As FHIR.Interop.Response) As %Status
{
	Return ##class(FHIR.Interop.OperationHelper).DispatchInterop($this, interopRequest, .interopResponse)
}

}
