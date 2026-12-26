// Central formatting and date helpers. All money is EUR, all energy kWh.
shared singleton Class constructor()

// The demo "today". Stored with the data so the seeded scenarios stay meaningful.
Function asOf() : Date
	var $m : 4D.Entity
	$m:=ds.AppMeta.query("metaKey = :1"; "asOf").first()
	return $m#Null ? Date($m.metaValue+"T00:00:00") : Current date

Function iso($d : Date) : Text
	return Substring(String($d; ISO date); 1; 10)

Function day($d : Date) : Text
	If ($d=!00-00-00!)
		return "—"
	End if
	return String(Day of($d))+" "+Substring(This.monthName(Month of($d)); 1; 3)+" "+String(Year of($d))

Function shortDay($d : Date) : Text
	If ($d=!00-00-00!)
		return "—"
	End if
	return String(Day of($d))+" "+Substring(This.monthName(Month of($d)); 1; 3)

Function monthName($m : Integer) : Text
	var $names : Collection
	$names:=["January"; "February"; "March"; "April"; "May"; "June"; "July"; "August"; "September"; "October"; "November"; "December"]
	return $names[($m-1)]

// period is "YYYY-MM"
Function periodLabel($period : Text) : Text
	return This.monthName(Num(Substring($period; 6; 2)))+" "+Substring($period; 1; 4)

Function period($d : Date) : Text
	return Substring(This.iso($d); 1; 7)

Function periodStart($period : Text) : Date
	return Add to date(!00-00-00!; Num(Substring($period; 1; 4)); Num(Substring($period; 6; 2)); 1)

Function periodEnd($period : Text) : Date
	return Add to date(This.periodStart($period); 0; 1; 0)-1

Function num($n : Real) : Text
	return String(Round($n; 0); "###,###,###,##0")

Function dec($n : Real) : Text
	return String(Round($n; 1); "###,###,##0.0")

Function money($n : Real) : Text
	return "€"+String(Round($n; 2); "###,###,##0.00")

Function pct($n : Real) : Text
	return String(Round($n; 1); "##0.0")+" %"

Function energy($kwh : Real) : Text
	If ($kwh>=1000000)
		return String(Round($kwh/1000000; 2); "##0.00")+" GWh"
	End if
	If ($kwh>=10000)
		return String(Round($kwh/1000; 1); "###,##0.0")+" MWh"
	End if
	return This.num($kwh)+" kWh"

Function hour($h : Integer) : Text
	return String($h; "00")+":00"

Function xml($t : Text) : Text
	$t:=Replace string($t; "&"; "&amp;")
	$t:=Replace string($t; "<"; "&lt;")
	$t:=Replace string($t; ">"; "&gt;")
	return Replace string($t; "\""; "&quot;")

// SVG/JSON numbers must use a dot whatever the OS locale.
Function n($r : Real) : Text
	return Replace string(String(Round($r; 2); "&xml"); ","; ".")
