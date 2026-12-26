// Geocoding: OpenStreetMap Nominatim (max 1 request/s, cached) with Open-Meteo as fallback.
Class constructor()

Function encode($t : Text) : Text
	var $blob : 4D.Blob
	var $b : Blob
	var $out; $ch : Text
	var $i; $code : Integer
	For ($i; 1; Length($t))
		$ch:=Substring($t; $i; 1)
		If (Match regex("[A-Za-z0-9._~-]"; $ch))
			$out+=$ch
		Else
			$code:=Character code($ch)
			Case of
				: ($code<128)
					$out+="%"+Substring(String($code; "&x"); 5)
				: ($code<2048)
					$out+="%"+Substring(String(192+($code\64); "&x"); 5)+"%"+Substring(String(128+Mod($code; 64); "&x"); 5)
				Else
					$out+="%"+Substring(String(224+($code\4096); "&x"); 5)+"%"+Substring(String(128+Mod($code\64; 64); "&x"); 5)+"%"+Substring(String(128+Mod($code; 64); "&x"); 5)
			End case
		End if
	End for
	return $out

Function parseNominatim($json : Collection) : Collection
	var $out : Collection:=[]
	var $o : Object
	cs.Db.me.require($json#Null; "Unexpected geocoding response.")
	For each ($o; $json)
		If (($o.lat#Null) && ($o.lon#Null))
			$out.push({label: String($o.display_name); latitude: Num(String($o.lat); "."); longitude: Num(String($o.lon); "."); source: "OpenStreetMap Nominatim"})
		End if
	End for each
	return $out

Function parseOpenMeteo($json : Object) : Collection
	var $out : Collection:=[]
	var $o : Object
	cs.Db.me.require($json#Null; "Unexpected geocoding response.")
	If ($json.results#Null)
		For each ($o; $json.results)
			$out.push({label: String($o.name)+", "+String($o.admin1)+", "+String($o.country); latitude: $o.latitude; longitude: $o.longitude; source: "Open-Meteo geocoding"})
		End for each
	End if
	return $out

Function search($query : Text) : Object
	var $url : Text
	var $res : Object
	var $cached : 4D.Entity
	var $hits : Collection:=[]
	If (Length($query)<3)
		return {success: False; message: "Type at least three characters."; results: []}
	End if
	$url:="https://nominatim.openstreetmap.org/search?format=jsonv2&limit=5&q="+This.encode($query)
	$cached:=ds.ApiLog.query("url = :1 and success = true"; $url).first()
	Try
		If ($cached#Null)
			return {success: True; cached: True; results: This.parseNominatim(JSON Parse($cached.payload)); message: "From cache ("+$cached.fetchedAt+")"}
		End if
		$res:=cs.Http.new().getJSON("nominatim"; $url)
		If ($res.success)
			$hits:=This.parseNominatim($res.body)
		End if
		If ($hits.length=0)
			$res:=cs.Http.new().getJSON("open-meteo-geocoding"; "https://geocoding-api.open-meteo.com/v1/search?count=5&name="+This.encode($query))
			If ($res.success)
				$hits:=This.parseOpenMeteo($res.body)
			End if
		End if
	Catch
		return {success: False; message: Last errors[0].message; results: []}
	End try
	If (Not($res.success))
		return {success: False; message: $res.message; results: []}
	End if
	return {success: True; results: $hits; message: String($hits.length)+" match(es)"}
