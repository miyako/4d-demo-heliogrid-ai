// Fault lifecycle: open -> acknowledged -> assigned -> resolved -> closed.
shared singleton Class constructor()

Function catalogue() : Collection
	return [\
		{code: "INV-OVT"; title: "Inverter over-temperature derating"; severity: "major"}; \
		{code: "INV-TRIP"; title: "Inverter AC trip"; severity: "critical"}; \
		{code: "STR-OPEN"; title: "String open circuit"; severity: "major"}; \
		{code: "PNL-SOIL"; title: "Soiling losses above threshold"; severity: "minor"}; \
		{code: "COM-LOSS"; title: "Monitoring communication lost"; severity: "minor"}; \
		{code: "ISO-LOW"; title: "Low insulation resistance"; severity: "critical"}; \
		{code: "GRID-OUT"; title: "Grid outage (excused)"; severity: "major"}]

Function info($code : Text) : Object
	return This.catalogue().query("code = :1"; $code).first()

Function openStates() : Collection
	return ["open"; "acknowledged"; "assigned"]

Function report($siteID : Integer; $inverterID : Integer; $code : Text; $onDate : Date; $hour : Integer; $source : Text) : Object
	return cs.Db.me.atomic(This; This._report; [$siteID; $inverterID; $code; $onDate; $hour; $source])

Function _report($siteID : Integer; $inverterID : Integer; $code : Text; $onDate : Date; $hour : Integer; $source : Text) : Object
	var $db : cs.Db:=cs.Db.me
	var $info : Object
	var $f; $inv : 4D.Entity
	var $dedupe : Text
	$info:=This.info($code)
	$db.require($info#Null; "Unknown fault code "+$code)
	$db.require(ds.Site.get($siteID)#Null; "Choose a site.")
	$db.require($onDate<=cs.Fmt.me.asOf(); "A fault cannot be detected in the future.")
	$inv:=ds.Inverter.get($inverterID)
	$db.require(($inverterID=0) || (($inv#Null) && ($inv.siteID=$siteID)); "That inverter does not belong to the site.")
	$dedupe:=String($siteID)+"/"+String($inverterID)+"/"+$code
	$db.require(ds.Fault.query("dedupeKey = :1 and status in :2"; $dedupe; This.openStates()).length=0; "An identical fault is already open on this equipment.")
	$f:=ds.Fault.new()
	$f.number:=$db.nextNumber("fault"; "FLT")
	$f.siteID:=$siteID
	$f.inverterID:=$inverterID
	$f.code:=$code
	$f.title:=$info.title
	$f.severity:=$info.severity
	$f.status:="open"
	$f.detectedOn:=$onDate
	$f.detectedHour:=$hour
	$f.excused:=($code="GRID-OUT")
	$f.source:=$source
	$f.dedupeKey:=$dedupe
	$db.save($f)
	If (($inv#Null) && ($info.severity#"minor"))
		$inv.status:="faulted"
		$db.save($inv)
	End if
	$db.audit("Fault"; $f.ID; "report"; ""; "open"; $f.number+" "+$code+" ("+$source+")")
	return {faultID: $f.ID; number: $f.number}

Function acknowledge($faultID : Integer) : Object
	return cs.Db.me.atomic(This; This._acknowledge; [$faultID])

Function _acknowledge($faultID : Integer) : Object
	var $f : 4D.Entity
	$f:=ds.Fault.get($faultID)
	cs.Db.me.require($f#Null; "The fault no longer exists.")
	cs.Db.me.require($f.status="open"; "Only an open fault can be acknowledged (this one is "+$f.status+").")
	$f.status:="acknowledged"
	$f.acknowledgedOn:=cs.Fmt.me.asOf()
	$f.ackHour:=12
	cs.Db.me.save($f)
	cs.Db.me.audit("Fault"; $f.ID; "acknowledge"; "open"; "acknowledged"; $f.number)
	return {faultID: $f.ID}

// Hours between detection and acknowledgement (or "now") against the contract response time.
Function sla($f : 4D.Entity) : Object
	var $c : cs.ContractEntity
	var $limit; $hours : Integer
	var $end : Date
	var $endHour : Integer
	$c:=$f.site.activeContract
	If ($c=Null)
		return {limit: 0; hours: 0; breached: False}
	End if
	$limit:=$f.severity="critical" ? $c.responseCritical : ($f.severity="major" ? $c.responseMajor : $c.responseMinor)
	If ($f.acknowledgedOn=!00-00-00!)
		$end:=cs.Fmt.me.asOf()
		$endHour:=18
	Else
		$end:=$f.acknowledgedOn
		$endHour:=$f.ackHour
	End if
	$hours:=(($end-$f.detectedOn)*24)+($endHour-$f.detectedHour)
	return {limit: $limit; hours: $hours; breached: $hours>$limit}

// Scans recent production for inverters yielding far below their siblings. Safe to repeat.
Function detectAnomalies() : Object
	var $site : cs.SiteEntity
	var $inv : 4D.Entity
	var $asOf : Date
	var $rows : Collection
	var $row; $r : Object
	var $mean : Real
	var $raised : Collection:=[]
	$asOf:=cs.Fmt.me.asOf()
	For each ($site; ds.Site.all())
		$rows:=[]
		For each ($inv; $site.inverters)
			If ($inv.dcKWp>0)
				$rows.push({ID: $inv.ID; specific: $inv.production.query("onDay > :1 and onDay <= :2"; $asOf-7; $asOf).sum("kWh")/$inv.dcKWp})
			End if
		End for each
		If ($rows.length>1)
			// compare with the best sibling, which is robust when only two inverters exist
			$mean:=$rows.max("specific")
			For each ($row; $rows)
				If (($mean>0) && ($row.specific<($mean*0.8)) && (ds.Fault.query("inverterID = :1 and status in :2"; $row.ID; This.openStates()).length=0))
					$r:=This.report($site.ID; $row.ID; "STR-OPEN"; $asOf; 8; "anomaly-scan")
					If ($r.success)
						$raised.push($r.number)
					End if
				End if
			End for each
		End if
	End for each
	return {success: True; raised: $raised}

// Aggregates for the fault analysis page.
Function analysis($from : Date; $to : Date) : Object
	var $faults : 4D.EntitySelection
	var $f : 4D.Entity
	var $byCode : Object:={}
	var $byModel : Object:={}
	var $byMonth : Object:={}
	var $codes : Collection:=[]
	var $models : Collection:=[]
	var $months : Collection:=[]
	var $key; $m : Text
	var $repair : Real
	$faults:=ds.Fault.query("detectedOn >= :1 and detectedOn <= :2"; $from; $to)
	For each ($f; $faults.orderBy("detectedOn"))
		$key:=$f.code
		If ($byCode[$key]=Null)
			$byCode[$key]:={key: $key; label: $f.code; count: 0; lost: 0}
			$codes.push($byCode[$key])
		End if
		$byCode[$key].count+=1
		$byCode[$key].lost+=$f.lostKWh
		$m:=cs.Fmt.me.period($f.detectedOn)
		If ($byMonth[$m]=Null)
			$byMonth[$m]:={key: $m; label: Substring(cs.Fmt.me.monthName(Month of($f.detectedOn)); 1; 3); count: 0; lost: 0}
			$months.push($byMonth[$m])
		End if
		$byMonth[$m].count+=1
		$byMonth[$m].lost+=$f.lostKWh
		If (($f.inverter#Null) && ($f.resolvedOn#!00-00-00!))
			$key:=$f.inverter.inverterModel.maker+" "+$f.inverter.inverterModel.model
			If ($byModel[$key]=Null)
				$byModel[$key]:={key: $key; label: $key; count: 0; hours: 0}
				$models.push($byModel[$key])
			End if
			$repair:=(($f.resolvedOn-$f.detectedOn)*24)+($f.resolvedHour-$f.detectedHour)
			$byModel[$key].count+=1
			$byModel[$key].hours+=$repair
		End if
	End for each
	var $row : Object
	For each ($row; $models)
		$row.mttr:=Round($row.hours/$row.count; 1)
	End for each
	return {total: $faults.length; byCode: $codes.orderBy("lost desc"); byModel: $models.orderBy("mttr desc"); byMonth: $months; lost: $faults.sum("lostKWh")}
