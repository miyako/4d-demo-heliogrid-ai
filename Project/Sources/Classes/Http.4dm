// The single door to the network; every call leaves a provenance row in ApiLog.
Class constructor()

Function getJSON($service : Text; $url : Text) : Object
	var $request : 4D.HTTPRequest
	var $status : Integer
	var $body : Variant
	var $why : Text
	var $log : 4D.Entity
	If (($service="nominatim") && (Storage.net#Null))
		If ((Milliseconds-Storage.net.last)<1100)
			DELAY PROCESS(Current process; 66)
		End if
	End if
	Try
		$request:=4D.HTTPRequest.new($url; {timeout: 12; headers: New object("User-Agent"; "HelioGrid-Demo/1.0 (4D desktop sample application)"; "Accept"; "application/json")})
		$request.wait(15)
		If ($request.response#Null)
			$status:=$request.response.status
			$body:=$request.response.body
			If (Value type($body)=Is text)
				$body:=JSON Parse($body)
			End if
		End if
		Case of
			: ($request.response=Null)
				$why:="No response from "+$service+" (offline?)."
			: ($status#200)
				$why:=$service+" answered HTTP "+String($status)+"."
		End case
	Catch
		$why:="Network error contacting "+$service+": "+Last errors[0].message
	End try
	Use (Storage)
		Storage.net:=New shared object("last"; Milliseconds)
	End use
	$log:=ds.ApiLog.new()
	$log.service:=$service
	$log.url:=$url
	$log.fetchedAt:=Timestamp
	$log.httpStatus:=$status
	$log.success:=($why="")
	$log.detail:=$why
	If ($why="")
		$log.payload:=JSON Stringify($body)
	End if
	$log.save()
	return {success: $why=""; message: $why; status: $status; body: $body}
