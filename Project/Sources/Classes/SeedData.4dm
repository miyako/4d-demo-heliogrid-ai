// Deterministic synthetic demonstration data (fixed generator seed, fixed "as of" date).
// All companies, people, addresses and serial numbers are fictitious.
property state : Integer
property turn : Integer
property ahead : Integer

Class constructor()
	This.state:=20261215
	This.turn:=0
	This.ahead:=0

// Park–Miller generator: same numbers on every machine.
Function random() : Real
	var $hi; $lo : Integer
	$hi:=This.state\127773
	$lo:=Mod(This.state; 127773)
	This.state:=(16807*$lo)-(2836*$hi)
	If (This.state<=0)
		This.state:=This.state+2147483647
	End if
	return This.state/2147483647

Function between($a : Integer; $b : Integer) : Integer
	return $a+Int(This.random()*(($b-$a)+1))

Function isEmpty() : Boolean
	return ds.Site.all().length=0

// Safe on every start: never touches a data file that already holds records.
Function ensure() : Boolean
	If (This.isEmpty())
		var $r : Object:=cs.Db.me.atomic(This; This._seed; [])
		If (Not($r.success))
			If (Application info.headless)
				LOG EVENT(Into system standard outputs; "seed failed: "+$r.message+" "+JSON Stringify(Last errors)+"\n")
			Else
				ALERT("Demonstration data could not be created: "+$r.message)
			End if
		End if
		return $r.success
	End if
	return True

// Explicit, confirmed-by-caller reset. All or nothing.
Function reset() : Object
	This.state:=20261215
	This.turn:=0
	This.ahead:=0
	return cs.Db.me.atomic(This; This._reset; [])

Function _reset() : Object
	var $name : Text
	For each ($name; ["ApiLog"; "AuditEntry"; "IssuedDocument"; "ForecastDay"; "WeatherDay"; "Production"; "Inspection"; "StockMovement"; "PartUsage"; "Part"; "WorkOrder"; "Fault"; "MaintenancePlan"; "Technician"; "Contract"; "PanelString"; "Inverter"; "InverterModel"; "PanelModel"; "Site"; "Customer"; "Counter"; "AppMeta"])
		ds[$name].all().drop()
	End for each
	return This._seed()

Function _new($class : Text; $values : Object) : 4D.Entity
	var $e : 4D.Entity
	var $k : Text
	$e:=ds[$class].new()
	For each ($k; $values)
		$e[$k]:=$values[$k]
	End for each
	cs.Db.me.save($e)
	return $e

Function _seed() : Object
	var $asOf:=!2026-12-15!
	var $db : cs.Db:=cs.Db.me
	var $f : cs.Fmt:=cs.Fmt.me
	var $i; $j; $k; $n : Integer
	var $row : Collection
	var $customers : Collection:=[]
	var $sites : Collection:=[]
	var $invs : Collection:=[]
	var $techs : Collection:=[]
	var $parts : Collection:=[]
	var $pm : Collection:=[]
	var $im : Collection:=[]
	var $site; $inv; $e; $w; $fault; $part : 4D.Entity
	var $busy : Object:={}
	var $down : Object:={}
	var $rec : Object

	This._new("AppMeta"; {metaKey: "asOf"; metaValue: "2026-12-15"})

	For each ($row; [["CUS-01"; "Cooperativa Olivar del Sur"; "Marta Ruiz"; "Agriculture"; "Córdoba"]; ["CUS-02"; "Bodegas Viento Claro"; "Javier Peña"; "Winery"; "Ciudad Real"]; ["CUS-03"; "Logística Meridiana"; "Elena Soto"; "Logistics"; "Zaragoza"]; ["CUS-04"; "Ayuntamiento de Valdeluz"; "Pablo Marín"; "Municipality"; "Albacete"]; ["CUS-05"; "Frigoríficos Huerta Sol"; "Lucía Ferrer"; "Cold storage"; "Murcia"]; ["CUS-06"; "Herdade Monte Claro"; "Rui Carvalho"; "Agriculture"; "Évora"]; ["CUS-07"; "Cerâmica Beira Alta"; "Inês Matos"; "Manufacturing"; "Castelo Branco"]; ["CUS-08"; "Granja Las Encinas"; "Andrés Gil"; "Livestock"; "Badajoz"]])
		$customers.push(This._new("Customer"; {code: $row[0]; name: $row[1]; contactName: $row[2]; segment: $row[3]; city: $row[4]}))
	End for each

	For each ($row; [["Helios Panel Co"; "HP-455M"; 455; 0.5]; ["Helios Panel Co"; "HP-550B"; 550; 0.45]; ["Lumen Modules"; "LM-410"; 410; 0.6]])
		$pm.push(This._new("PanelModel"; {maker: $row[0]; model: $row[1]; wp: $row[2]; degradationPct: $row[3]}))
	End for each
	For each ($row; [["Volterra"; "VT-50K"; 50]; ["Volterra"; "VT-100K"; 100]; ["Nordwatt"; "NW-60"; 60]; ["Kestrel"; "K-125HV"; 125]])
		$im.push(This._new("InverterModel"; {maker: $row[0]; model: $row[1]; ratedKW: $row[2]}))
	End for each

	// code, name, customer, city, country, lat, lon, inverters, tilt, design PR, actual PR offset
	var $siteRows : Collection
	$siteRows:=[\
		["CDB-1"; "La Campiña"; 0; "Córdoba"; "Spain"; 37.8882; -4.7794; 4; 30; 83; -0.5]; \
		["SVQ-1"; "Marisma Norte"; 0; "Sevilla"; "Spain"; 37.3891; -5.9845; 3; 28; 82; -1]; \
		["CRE-1"; "Viñedo Alto"; 1; "Ciudad Real"; "Spain"; 38.9848; -3.9274; 3; 32; 83; -8]; \
		["ZAZ-1"; "Nave Ebro"; 2; "Zaragoza"; "Spain"; 41.6488; -0.8891; 4; 15; 81; 0]; \
		["LLE-1"; "Segrià Roof"; 2; "Lleida"; "Spain"; 41.6176; 0.62; 2; 12; 81; -0.5]; \
		["ABC-1"; "Valdeluz Field"; 3; "Albacete"; "Spain"; 38.9943; -1.8585; 3; 33; 83; -1]; \
		["MJV-1"; "Huerta Fría"; 4; "Murcia"; "Spain"; 37.9922; -1.1307; 3; 25; 82; -9]; \
		["VLL-1"; "Pinar Seco"; 1; "Valladolid"; "Spain"; 41.6523; -4.7245; 2; 34; 83; -0.5]; \
		["EVR-1"; "Monte Claro"; 5; "Évora"; "Portugal"; 38.5714; -7.9135; 3; 30; 83; -0.5]; \
		["BEJ-1"; "Baixo Alentejo"; 5; "Beja"; "Portugal"; 38.0151; -7.8632; 2; 30; 82; -1]; \
		["CTB-1"; "Telhado Beira"; 6; "Castelo Branco"; "Portugal"; 39.8197; -7.4965; 2; 14; 81; -0.5]; \
		["BJZ-1"; "Las Encinas"; 7; "Badajoz"; "Spain"; 38.8794; -6.9707; 3; 30; 83; 0]]
	For ($i; 0; $siteRows.length-1)
		$row:=$siteRows[$i]
		$site:=This._new("Site"; {code: $row[0]; name: $row[1]; customerID: $customers[$row[2]].ID; address: "Polígono Solar "+String($i+1)+", parcela "+String(($i*7)+3); city: $row[3]; country: $row[4]; latitude: $row[5]; longitude: $row[6]; tilt: $row[8]; azimuth: 0; commissionedOn: Add to date(!2019-01-15!; 0; $i*5; 0); status: "operational"; designPR: $row[9]; geoSource: "seed"})
		$sites.push({e: $site; offset: $row[10]; n: $row[7]})
		For ($j; 1; $row[7])
			$k:=($i+$j)%4
			$inv:=This._new("Inverter"; {serial: Replace string($row[0]; "-"; "")+"-"+String($j)+String(This.between(1000; 9999)); label: "INV-"+String($j; "00"); siteID: $site.ID; inverterModelID: $im[$k].ID; installedOn: $site.commissionedOn; status: "online"})
			// string sizing so DC/AC ratio is about 1.2
			var $panel : 4D.Entity:=$pm[($i%3)]
			$n:=Int(($im[$k].ratedKW*1.2*1000)/$panel.wp/8)
			For ($k; 1; 8)
				This._new("PanelString"; {inverterID: $inv.ID; panelModelID: $panel.ID; label: "STR-"+String($k; "00"); panelCount: $n})
			End for
			$invs.push({e: $inv; site: $i})
		End for
		var $annual : Real:=Round(($row[7]*75*14)/100; 0)*100
		If ($i<3)
			This._new("Contract"; {number: "MC-"+String(2001+$i); revision: 1; siteID: $site.ID; tier: "Standard"; startOn: !2023-01-01!; endOn: !2025-12-31!; annualFee: $annual*0.9; guaranteedPR: 76; guaranteedAvailability: 97; penaltyPerPoint: 150; penaltyCapPct: 50; responseCritical: 24; responseMajor: 72; responseMinor: 168; visitsPerYear: 2; status: "superseded"})
		End if
		This._new("Contract"; {number: "MC-"+String(2001+$i); revision: $i<3 ? 2 : 1; siteID: $site.ID; tier: ($i%3)=0 ? "Premium" : "Standard"; startOn: !2026-01-01!; endOn: $i=10 ? !2027-01-08! : !2027-12-31!; annualFee: $annual; guaranteedPR: $row[9]-4; guaranteedAvailability: ($i%3)=0 ? 99 : 98; penaltyPerPoint: 180; penaltyCapPct: 100; responseCritical: ($i%3)=0 ? 8 : 24; responseMajor: 48; responseMinor: 120; visitsPerYear: 4; status: "active"})
		// preventive plans with staggered due dates, some already overdue
		This._new("MaintenancePlan"; {siteID: $site.ID; task: "Quarterly visual inspection"; intervalMonths: 3; durationHours: 3; nextDueOn: $asOf+(($i*9)%70)-12; active: True})
		This._new("MaintenancePlan"; {siteID: $site.ID; task: "Module cleaning"; intervalMonths: 6; durationHours: 5; nextDueOn: $asOf+(($i*17)%120)-5; active: True})
		This._new("MaintenancePlan"; {siteID: $site.ID; task: "Annual thermography inspection"; intervalMonths: 12; durationHours: 4; nextDueOn: $asOf+(($i*31)%300)+10; active: True})
	End for

	For each ($row; [["T01"; "Carmen Vidal"; "Sevilla"; "HV, inverters"; 38]; ["T02"; "Diego Alonso"; "Ciudad Real"; "inverters, strings"; 35]; ["T03"; "Nuria Campos"; "Zaragoza"; "HV, thermography"; 40]; ["T04"; "Tiago Lopes"; "Évora"; "strings, cleaning"; 32]; ["T05"; "Sergio Vega"; "Murcia"; "cleaning, civil"; 30]])
		$techs.push(This._new("Technician"; {code: $row[0]; name: $row[1]; city: $row[2]; skills: $row[3]; dayHours: 8; hourlyRate: $row[4]; active: True}))
	End for each

	For each ($row; [["FUSE-15A"; "String fuse 15 A"; 60; 20; 6.5]; ["MC4-PAIR"; "MC4 connector pair"; 140; 40; 3.2]; ["FAN-VT"; "Inverter cooling fan"; 7; 4; 89]; ["SPD-T2"; "Surge protection device"; 9; 6; 74]; ["IGBT-125"; "IGBT power module 125 kW"; 1; 2; 1240]; ["PV-550"; "Replacement module 550 Wp"; 14; 10; 118]; ["DC-CAB"; "DC cable 6 mm² (10 m)"; 48; 15; 21]; ["COM-GW"; "Monitoring gateway"; 3; 3; 265]])
		$parts.push(This._new("Part"; {sku: $row[0]; name: $row[1]; stockQty: $row[2]; reorderLevel: $row[3]; unitCost: $row[4]}))
	End for each
	For each ($part; $parts)
		This._new("StockMovement"; {partID: $part.ID; onDay: !2025-11-01!; qty: $part.stockQty; reason: "opening stock"})
	End for each

	// ---- fault history ----------------------------------------------------
	var $codes : Collection:=cs.FaultService.me.catalogue()
	var $first:=!2025-11-01!
	var $span : Integer:=$asOf-$first
	var $detected; $resolved : Date
	var $info; $x : Object
	var $partFor : Object:={}
	$partFor["INV-OVT"]:=2
	$partFor["INV-TRIP"]:=3
	$partFor["STR-OPEN"]:=1
	$partFor["ISO-LOW"]:=6
	$partFor["COM-LOSS"]:=7
	var $history : Collection:=[]
	For ($i; 1; 96)
		$history.push({day: $first+This.between(3; $span-18); inv: This.between(0; $invs.length-1); code: This.between(0; $codes.length-1)})
	End for
	$history:=$history.orderBy("day asc")
	For each ($x; $history)
		$info:=$codes[$x.code]
		$inv:=$invs[$x.inv].e
		$detected:=$x.day
		$resolved:=$detected+This.between(0; $info.severity="critical" ? 2 : 6)
		$fault:=This._new("Fault"; {number: $db.nextNumber("fault"; "FLT"); siteID: $inv.siteID; inverterID: $inv.ID; code: $info.code; title: $info.title; severity: $info.severity; status: "closed"; detectedOn: $detected; detectedHour: This.between(7; 11); acknowledgedOn: $detected; ackHour: 14; resolvedOn: $resolved; resolvedHour: 16; excused: $info.code="GRID-OUT"; rootCause: $info.code="GRID-OUT" ? "Utility-side interruption" : "Component wear confirmed on site"; source: "monitoring"; dedupeKey: String($inv.siteID)+"/"+String($inv.ID)+"/"+$info.code})
		For ($j; 0; $resolved-$detected)
			This._down($down; $inv.ID; $detected+$j; $info; $fault.ID)
		End for
		If ($info.code#"GRID-OUT")
			// completed corrective visit for the history
			$rec:=This._slot($busy; $techs; $resolved; 3; -1)
			If ($rec#Null)
				$w:=This._new("WorkOrder"; {number: $db.nextNumber("workorder"; "WO"); siteID: $inv.siteID; inverterID: $inv.ID; faultID: $fault.ID; technicianID: $rec.tech.ID; kind: "corrective"; status: "completed"; title: $info.title; scheduledOn: $rec.day; startHour: $rec.hour; durationHours: 3; completedOn: $rec.day; notes: "Fault cleared and verified."; labourCost: 3*$rec.tech.hourlyRate; dedupeKey: "fault/"+String($fault.ID)})
				If ($partFor[$info.code]#Null)
					$part:=$parts[$partFor[$info.code]]
					$n:=$info.code="COM-LOSS" ? 1 : This.between(1; 2)
					If ($part.stockQty>($part.reorderLevel+$n))
						// history consumed earlier deliveries: opening stock is what remains today
						This._new("PartUsage"; {workOrderID: $w.ID; partID: $part.ID; qty: $n; unitCost: $part.unitCost})
						This._new("StockMovement"; {partID: $part.ID; workOrderID: $w.ID; onDay: $rec.day; qty: -$n; reason: "consumed "+$w.number})
						This._new("StockMovement"; {partID: $part.ID; onDay: $rec.day; qty: $n; reason: "replenishment delivery"})
						$w.partsCost:=$n*$part.unitCost
						$db.save($w)
					End if
				End if
			End if
		End if
	End for each

	// ---- live exceptions at the as-of date --------------------------------
	// inverter index, code, days ago, hour, status
	var $live : Collection
	$live:=[[0; "INV-TRIP"; 1; 9; "open"]; [8; "ISO-LOW"; 2; 7; "open"]; [13; "INV-OVT"; 4; 11; "acknowledged"]; [19; "PNL-SOIL"; 9; 8; "assigned"]; [23; "COM-LOSS"; 3; 15; "open"]; [27; "STR-OPEN"; 6; 10; "assigned"]]
	For ($i; 0; $live.length-1)
		$row:=$live[$i]
		$inv:=$invs[$row[0]].e
		$info:=cs.FaultService.me.info($row[1])
		$detected:=$asOf-$row[2]
		$fault:=This._new("Fault"; {number: $db.nextNumber("fault"; "FLT"); siteID: $inv.siteID; inverterID: $inv.ID; code: $row[1]; title: $info.title; severity: $info.severity; status: $row[4]; detectedOn: $detected; detectedHour: $row[3]; acknowledgedOn: $row[4]="open" ? !00-00-00! : $detected; ackHour: $row[4]="open" ? 0 : $row[3]+3; source: "monitoring"; dedupeKey: String($inv.siteID)+"/"+String($inv.ID)+"/"+$row[1]})
		If ($info.severity#"minor")
			$inv.status:="faulted"
			$db.save($inv)
		End if
		For ($j; 0; $row[2])
			This._down($down; $inv.ID; $detected+$j; $info; $fault.ID)
		End for
		If ($row[4]="assigned")
			$rec:=This._slot($busy; $techs; $asOf+($i%3)+1; 4; 1)
			This._new("WorkOrder"; {number: $db.nextNumber("workorder"; "WO"); siteID: $inv.siteID; inverterID: $inv.ID; faultID: $fault.ID; technicianID: $rec.tech.ID; kind: "corrective"; status: "scheduled"; title: $info.title; scheduledOn: $rec.day; startHour: $rec.hour; durationHours: 4; dedupeKey: "fault/"+String($fault.ID)})
		End if
	End for

	// ---- preventive visits: history, this week, next week ------------------
	var $plan : 4D.Entity
	$i:=0
	For each ($plan; ds.MaintenancePlan.all().orderBy("ID"))
		$i+=1
		$detected:=Add to date($plan.nextDueOn; 0; -$plan.intervalMonths; 0)
		If (($detected<$asOf) && ($detected>$first))
			$rec:=This._slot($busy; $techs; $detected; $plan.durationHours; -1)
			If ($rec#Null)
				$w:=This._new("WorkOrder"; {number: $db.nextNumber("workorder"; "WO"); siteID: $plan.siteID; planID: $plan.ID; technicianID: $rec.tech.ID; kind: (Position("inspection"; $plan.task)>0) ? "inspection" : "preventive"; status: "completed"; title: $plan.task; scheduledOn: $rec.day; startHour: $rec.hour; durationHours: $plan.durationHours; completedOn: $rec.day; notes: "Completed as planned."; labourCost: $plan.durationHours*$rec.tech.hourlyRate; dedupeKey: "plan/"+String($plan.ID)+"/"+$f.iso($detected)})
				If ($w.kind="inspection")
					This._new("Inspection"; {siteID: $plan.siteID; workOrderID: $w.ID; technicianID: $rec.tech.ID; inspectedOn: $rec.day; result: ($i%5)=0 ? "advisory" : "pass"; findings: ($i%5)=0 ? "Minor connector discolouration on one string; re-check at next visit." : "No anomalies."})
				End if
			End if
		End if
		If (($i%4)=0)
			$rec:=This._slot($busy; $techs; $asOf-1+(($i\4)%8); $plan.durationHours; 1)
			If ($rec#Null)
				This._new("WorkOrder"; {number: $db.nextNumber("workorder"; "WO"); siteID: $plan.siteID; planID: $plan.ID; technicianID: $rec.tech.ID; kind: (Position("inspection"; $plan.task)>0) ? "inspection" : "preventive"; status: "scheduled"; title: $plan.task; scheduledOn: $rec.day; startHour: $rec.hour; durationHours: $plan.durationHours; dedupeKey: "plan/"+String($plan.ID)+"/"+$f.iso($plan.nextDueOn)})
			End if
		End if
	End for each
	// one job under way today, ready to be completed in the tour
	$w:=ds.WorkOrder.query("status = :1 and faultID # 0"; "scheduled").orderBy("scheduledOn, startHour").first()
	If ($w#Null)
		$w.scheduledOn:=$asOf
		$w.startHour:=8
		If (cs.MaintenanceService.me.conflict($w.technicianID; $asOf; 8; $w.durationHours; $w.ID)="")
			$w.status:="inProgress"
			$db.save($w)
		End if
	End if

	// ---- weather and production -------------------------------------------
	var $production : Collection:=[]
	var $weather : Collection:=[]
	var $doy; $d : Integer
	var $irr; $kwp; $pr; $hours; $excused; $kwh; $deg; $lost : Real
	var $day : Date
	var $key : Text
	var $lostByFault : Object:={}
	var $silent : Integer:=$invs[30].e.ID  // unreported string failure for the anomaly scan
	For ($i; 0; $sites.length-1)
		$site:=$sites[$i].e
		For ($d; 0; $span)
			$day:=$first+$d
			$doy:=$day-Add to date(!00-00-00!; Year of($day); 1; 1)
			$irr:=Round((5.3+(2*Cos(2*Pi*($doy-180)/365)))*(0.55+(This.random()*0.6)); 2)
			$weather.push({siteID: $site.ID; onDay: $day; irradiation: $irr; tempMax: Round(19+(11*Cos(2*Pi*($doy-200)/365))+(This.random()*5); 1); source: "seed"})
			$deg:=1-(((($day-$site.commissionedOn)/365.25)*0.5)/100)
			For each ($x; $invs.query("site = :1"; $i))
				$inv:=$x.e
				$key:=String($inv.ID)
				If ($kwpByInv=Null)
					var $kwpByInv : Object:={}
				End if
				If ($kwpByInv[$key]=Null)
					$kwpByInv[$key]:=$inv.dcKWp
				End if
				$kwp:=$kwpByInv[$key]
				$pr:=$site.designPR+$sites[$i].offset+(This.random()*3)-1
				$rec:=$down[$key+"/"+$f.iso($day)]
				$hours:=0
				$excused:=0
				If ($rec#Null)
					$hours:=$rec.hours
					$excused:=$rec.excused
				End if
				$kwh:=$kwp*$irr*($pr/100)*$deg
				$lost:=$kwh*$hours/10
				$kwh:=$kwh-$lost
				If (($inv.ID=$silent) && ($day>($asOf-10)))
					$kwh:=$kwh*0.55
				End if
				If ($rec#Null)
					$lostByFault[String($rec.fault)]:=Num($lostByFault[String($rec.fault)])+$lost
				End if
				$production.push({inverterID: $inv.ID; onDay: $day; kWh: Round($kwh; 1); downHours: $hours; excusedHours: $excused})
			End for each
		End for
	End for
	ds.WeatherDay.fromCollection($weather)
	ds.Production.fromCollection($production)
	For each ($key; $lostByFault)
		$fault:=ds.Fault.get(Num($key))
		$fault.lostKWh:=Round($lostByFault[$key]; 0)
		$db.save($fault)
	End for each

	// ---- previously issued documents ---------------------------------------
	For ($i; 0; 5)
		$e:=ds.Contract.query("siteID = :1 and status = :2"; $sites[$i].e.ID; "active").first()
		cs.DocumentService.me._issue("performance"; $e.ID; "2026-10")
		cs.DocumentService.me._issue("performance"; $e.ID; "2026-11")
	End for
	$db.audit("System"; 0; "seed"; ""; ""; "Demonstration dataset created")
	return {sites: $sites.length; inverters: $invs.length; production: $production.length}

Function _down($down : Object; $inverterID : Integer; $day : Date; $info : Object; $faultID : Integer)
	var $key : Text
	var $h : Real
	$key:=String($inverterID)+"/"+cs.Fmt.me.iso($day)
	$h:=$info.severity="critical" ? 8 : ($info.severity="major" ? 4 : 1)
	If (($down[$key]=Null) || ($down[$key].hours<$h))
		$down[$key]:={hours: $h; excused: $info.code="GRID-OUT" ? $h : 0; fault: $faultID}
	End if

// First free weekday slot walking from $from in direction $step (+1 future, -1 past).
Function _slot($busy : Object; $techs : Collection; $from : Date; $hours : Integer; $step : Integer) : Object
	var $d : Date
	var $i; $t; $start : Integer
	var $key : Text
	var $tech : 4D.Entity
	For ($i; 0; 30)
		$d:=$from+($i*$step)
		If ((Day number($d)#Saturday) && (Day number($d)#Sunday))
			For ($t; 0; $techs.length-1)
				$tech:=$techs[(($t+(($step>0) ? This.ahead : This.turn))%$techs.length)]
				$key:=$tech.code+cs.Fmt.me.iso($d)
				$start:=$busy[$key]=Null ? 8 : $busy[$key]
				If ((($start+$hours)<=16))
					$busy[$key]:=$start+$hours
					If ($step>0)
						This.ahead+=1
					Else
						This.turn+=1
					End if
					return {tech: $tech; day: $d; hour: $start}
				End if
			End for
		End if
	End for
	return Null
