// Production, performance ratio, availability and contractual settlement.
shared singleton Class constructor()

Function daylightHours() : Integer
	return 10

Function degradationFactor($site : cs.SiteEntity; $on : Date) : Real
	var $years; $rate : Real
	var $inv : 4D.Entity
	$years:=($on-$site.commissionedOn)/365.25
	$inv:=$site.inverters.first()
	If (($inv#Null) && ($inv.panelStrings.length>0))
		$rate:=$inv.panelStrings.first().panelModel.degradationPct
	End if
	return 1-(($rate*$years)/100)

// kWh a healthy array should yield for the given plane-of-array irradiation (kWh/m²).
Function expectedKWh($kWp : Real; $irradiation : Real; $designPR : Real; $degradation : Real) : Real
	return $kWp*$irradiation*($designPR/100)*$degradation

Function performanceRatio($actual : Real; $kWp : Real; $irradiation : Real) : Real
	If (($kWp*$irradiation)=0)
		return 0
	End if
	return 100*$actual/($kWp*$irradiation)

// Capacity-weighted time availability. Excused hours (grid outages) do not count against the operator.
Function availability($lostKWhHours : Real; $capacityHours : Real) : Real
	If ($capacityHours=0)
		return 100
	End if
	return 100*(1-($lostKWhHours/$capacityHours))

// Penalty in EUR: shortfall points x rate, capped at a share of the monthly fee.
Function penalty($pr : Real; $availability : Real; $contract : Object) : Object
	var $prShort; $avShort; $raw; $cap : Real
	$prShort:=$contract.guaranteedPR-Round($pr; 1)
	$prShort:=$prShort>0 ? $prShort : 0
	$avShort:=$contract.guaranteedAvailability-Round($availability; 1)
	$avShort:=$avShort>0 ? $avShort : 0
	$raw:=($prShort+$avShort)*$contract.penaltyPerPoint
	$cap:=($contract.annualFee/12)*($contract.penaltyCapPct/100)
	return {prShortfall: Round($prShort; 1); availabilityShortfall: Round($avShort; 1); amount: Round($raw>$cap ? $cap : $raw; 2); capped: $raw>$cap; cap: Round($cap; 2)}

// Figures for one site between two dates, with a day-by-day series.
Function siteFigures($site : cs.SiteEntity; $from : Date; $to : Date) : Object
	var $invs; $weather; $rows : 4D.EntitySelection
	var $inv; $w; $p : 4D.Entity
	var $kwpByInv : Object:={}
	var $days : Object:={}
	var $kWp; $deg; $actual; $expected; $irr; $lostCap; $capHours : Real
	var $key : Text
	var $d : Object
	$invs:=$site.inverters
	For each ($inv; $invs)
		$kwpByInv[String($inv.ID)]:=$inv.dcKWp
		$kWp+=$kwpByInv[String($inv.ID)]
	End for each
	$deg:=This.degradationFactor($site; $to)
	$weather:=$site.weather.query("onDay >= :1 and onDay <= :2"; $from; $to).orderBy("onDay")
	For each ($w; $weather)
		$key:=cs.Fmt.me.iso($w.onDay)
		$d:={day: $key; date: $w.onDay; irradiation: $w.irradiation; actual: 0; expected: This.expectedKWh($kWp; $w.irradiation; $site.designPR; $deg)}
		$days[$key]:=$d
		$irr+=$w.irradiation
		$expected+=$d.expected
	End for each
	$rows:=ds.Production.query("inverter.siteID = :1 and onDay >= :2 and onDay <= :3"; $site.ID; $from; $to)
	For each ($p; $rows)
		$key:=cs.Fmt.me.iso($p.onDay)
		If ($days[$key]#Null)
			$days[$key].actual+=$p.kWh
		End if
		$actual+=$p.kWh
		$lostCap+=($p.downHours-$p.excusedHours)*$kwpByInv[String($p.inverterID)]
		$capHours+=This.daylightHours()*$kwpByInv[String($p.inverterID)]
	End for each
	var $series : Collection:=[]
	For each ($w; $weather)
		$series.push($days[cs.Fmt.me.iso($w.onDay)])
	End for each
	return {siteID: $site.ID; kWp: $kWp; actual: $actual; expected: $expected; irradiation: $irr; pr: This.performanceRatio($actual; $kWp; $irr); availability: This.availability($lostCap; $capHours); index: $expected=0 ? 0 : 100*$actual/$expected; series: $series; degradation: $deg}

// Monthly settlement of one contract. period = "YYYY-MM".
Function settlement($contract : cs.ContractEntity; $period : Text) : Object
	var $f : Object
	var $site : cs.SiteEntity
	var $faults : 4D.EntitySelection
	var $from; $to : Date
	$site:=$contract.site
	$from:=cs.Fmt.me.periodStart($period)
	$to:=cs.Fmt.me.periodEnd($period)
	$to:=$to>cs.Fmt.me.asOf() ? cs.Fmt.me.asOf() : $to
	$f:=This.siteFigures($site; $from; $to)
	$f.period:=$period
	$f.from:=$from
	$f.to:=$to
	$f.complete:=(cs.Fmt.me.periodEnd($period)<=cs.Fmt.me.asOf())
	$f.penalty:=This.penalty($f.pr; $f.availability; $contract)
	$faults:=$site.faults.query("detectedOn >= :1 and detectedOn <= :2"; $from; $to).orderBy("detectedOn")
	$f.faults:=$faults.toCollection("number,title,severity,status,detectedOn,lostKWh,excused")
	return $f

// Portfolio totals plus one line per site.
Function portfolio($from : Date; $to : Date) : Object
	var $site : cs.SiteEntity
	var $f; $d : Object
	var $sites : Collection:=[]
	var $byDay : Object:={}
	var $series : Collection:=[]
	var $actual; $expected; $kWp; $avWeighted : Real
	var $key : Text
	For each ($site; ds.Site.all().orderBy("name"))
		$f:=This.siteFigures($site; $from; $to)
		$sites.push({ID: $site.ID; name: $site.name; code: $site.code; pr: $f.pr; availability: $f.availability; actual: $f.actual; expected: $f.expected; index: $f.index; kWp: $f.kWp; openFaults: $site.openFaults})
		$actual+=$f.actual
		$expected+=$f.expected
		$kWp+=$f.kWp
		$avWeighted+=$f.availability*$f.kWp
		For each ($d; $f.series)
			$key:=$d.day
			If ($byDay[$key]=Null)
				$byDay[$key]:={day: $key; date: $d.date; actual: 0; expected: 0}
				$series.push($byDay[$key])
			End if
			$byDay[$key].actual+=$d.actual
			$byDay[$key].expected+=$d.expected
		End for each
	End for each
	return {sites: $sites; series: $series.orderBy("day asc"); actual: $actual; expected: $expected; kWp: $kWp; availability: $kWp=0 ? 100 : $avWeighted/$kWp}
