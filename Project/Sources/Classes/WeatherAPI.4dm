// Open-Meteo (https://open-meteo.com, CC BY 4.0). No key. Cached in ForecastDay.
property base : Text

Class constructor()
	This.base:="https://api.open-meteo.com/v1/forecast"

Function url($site : cs.SiteEntity) : Text
	var $f : cs.Fmt:=cs.Fmt.me
	return This.base+"?latitude="+$f.n($site.latitude)+"&longitude="+$f.n($site.longitude)+"&daily=weather_code,temperature_2m_max&hourly=global_tilted_irradiance&tilt="+$f.n($site.tilt)+"&azimuth="+$f.n($site.azimuth)+"&forecast_days=7&timezone=auto"

// JSON parsing may hand back ISO dates as Date values rather than text.
Function dayKey($v : Variant) : Text
	If (Value type($v)=Is date)
		return cs.Fmt.me.iso($v)
	End if
	return Substring(String($v); 1; 10)

// Pure parser, tested against a fixture. Throws on anything unexpected.
Function parse($json : Object) : Collection
	var $days : Collection:=[]
	var $sum : Object:={}
	var $i : Integer
	var $key : Text
	cs.Db.me.require(($json#Null) && ($json.daily#Null) && ($json.hourly#Null); "Unexpected weather response: daily/hourly missing.")
	cs.Db.me.require($json.hourly.time.length=$json.hourly.global_tilted_irradiance.length; "Unexpected weather response: series lengths differ.")
	For ($i; 0; $json.hourly.time.length-1)
		$key:=This.dayKey($json.hourly.time[$i])
		If ($json.hourly.global_tilted_irradiance[$i]#Null)
			cs.Db.me.require(($json.hourly.global_tilted_irradiance[$i]>=0) && ($json.hourly.global_tilted_irradiance[$i]<1600); "Irradiance out of physical range.")
			$sum[$key]:=Num($sum[$key])+$json.hourly.global_tilted_irradiance[$i]
		End if
	End for
	For ($i; 0; $json.daily.time.length-1)
		$key:=This.dayKey($json.daily.time[$i])
		$days.push({day: $key; irradiation: Round(Num($sum[$key])/1000; 3); tempMax: Num($json.daily.temperature_2m_max[$i]); weatherCode: Num($json.daily.weather_code[$i])})
	End for
	cs.Db.me.require($days.length>0; "The weather response contains no days.")
	return $days

Function describe($code : Integer) : Text
	Case of
		: ($code=0)
			return "Clear"
		: ($code<=3)
			return "Cloudy"
		: ($code<=48)
			return "Fog"
		: ($code<=67)
			return "Rain"
		: ($code<=77)
			return "Snow"
		: ($code<=82)
			return "Showers"
		Else
			return "Storm"
	End case

// $force skips the 6 hour cache. On failure the cached rows stay untouched.
Function refresh($site : cs.SiteEntity; $force : Boolean) : Object
	var $cached : 4D.Entity
	var $res : Object
	var $days : Collection
	$cached:=ds.ForecastDay.query("siteID = :1"; $site.ID).first()
	If (($cached#Null) && (Not($force)) && (Substring($cached.fetchedAt; 1; 13)=Substring(Timestamp; 1; 13)))
		return {success: True; cached: True; message: "Forecast from cache ("+$cached.fetchedAt+")"}
	End if
	$res:=cs.Http.new().getJSON("open-meteo"; This.url($site))
	If (Not($res.success))
		return {success: False; message: $res.message+(($cached#Null) ? (" Showing cached forecast of "+$cached.fetchedAt+".") : "")}
	End if
	Try
		$days:=This.parse($res.body)
	Catch
		return {success: False; message: Last errors[0].message}
	End try
	return cs.Db.me.atomic(This; This._store; [$site.ID; $days])

Function _store($siteID : Integer; $days : Collection) : Object
	var $d : Object
	var $e : 4D.Entity
	ds.ForecastDay.query("siteID = :1"; $siteID).drop()
	For each ($d; $days)
		$e:=ds.ForecastDay.new()
		$e.siteID:=$siteID
		$e.onDay:=Date($d.day+"T00:00:00")
		$e.irradiation:=$d.irradiation
		$e.tempMax:=$d.tempMax
		$e.weatherCode:=$d.weatherCode
		$e.fetchedAt:=Timestamp
		$e.source:="open-meteo"
		cs.Db.me.save($e)
	End for each
	return {message: "Forecast updated from Open-Meteo"; days: $days.length}
