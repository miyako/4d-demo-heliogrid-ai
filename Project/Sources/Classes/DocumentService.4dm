// Builds immutable snapshots of business documents. A snapshot is what gets printed,
// so a reprint years later shows exactly what was issued, whatever changed since.
shared singleton Class constructor()

Function issue($kind : Text; $refID : Integer; $period : Text) : Object
	return cs.Db.me.atomic(This; This._issue; [$kind; $refID; $period])

Function _issue($kind : Text; $refID : Integer; $period : Text) : Object
	var $db : cs.Db:=cs.Db.me
	var $snap : Object
	var $last; $doc : 4D.Entity
	var $dedupe; $number : Text
	var $siteID; $version : Integer
	Case of
		: ($kind="performance")
			$snap:=This.performance($refID; $period)
		: ($kind="workorder")
			$snap:=This.jobSheet($refID)
		: ($kind="dossier")
			$snap:=This.dossier($refID)
		Else
			$db.fail("Unknown document kind "+$kind)
	End case
	$siteID:=$snap.siteID
	$dedupe:=$kind+"/"+String($refID)+"/"+$period
	$last:=ds.IssuedDocument.query("dedupeKey = :1"; $dedupe).orderBy("version desc").first()
	If ($last#Null)
		// unchanged figures: hand back the document already issued
		If (JSON Stringify($last.snapshot.blocks)=JSON Stringify($snap.blocks))
			return {documentID: $last.ID; number: $last.number; version: $last.version; existing: True}
		End if
		$number:=$last.number
		$version:=$last.version+1
	Else
		$number:=$db.nextNumber("doc-"+$kind; $kind="performance" ? "PR" : ($kind="workorder" ? "JS" : "SD"))
		$version:=1
	End if
	$doc:=ds.IssuedDocument.new()
	$doc.number:=$number
	$doc.kind:=$kind
	$doc.title:=$snap.title
	$doc.siteID:=$siteID
	$doc.refID:=$refID
	$doc.period:=$period
	$doc.version:=$version
	$doc.issuedOn:=cs.Fmt.me.asOf()
	$doc.snapshot:=$snap
	$doc.dedupeKey:=$dedupe
	$db.save($doc)
	$db.audit("IssuedDocument"; $doc.ID; "issue"; ""; "v"+String($version); $number)
	return {documentID: $doc.ID; number: $number; version: $version; existing: False}

Function performance($contractID : Integer; $period : Text) : Object
	var $contract : cs.ContractEntity
	var $s; $p : Object
	var $f : cs.Fmt:=cs.Fmt.me
	var $blocks : Collection:=[]
	var $d; $x : Object
	var $charts : cs.Charts
	$contract:=ds.Contract.get($contractID)
	cs.Db.me.require($contract#Null; "Choose a contract.")
	cs.Db.me.require($f.periodStart($period)<=$f.asOf(); "That month has not started yet.")
	cs.Db.me.require(($f.periodEnd($period)>=$contract.startOn) && ($f.periodStart($period)<=$contract.endOn); "The contract does not cover "+$f.periodLabel($period)+".")
	$s:=cs.PerformanceService.me.settlement($contract; $period)
	$p:=$s.penalty
	$blocks.push({t: "h"; text: "Summary"+($s.complete ? "" : " (month to date, provisional)")})
	$blocks.push({t: "kpi"; items: [{label: "Energy delivered"; value: $f.energy($s.actual)}; {label: "Expected from sunlight"; value: $f.energy($s.expected)}; {label: "Performance ratio"; value: $f.pct($s.pr)}; {label: "Availability"; value: $f.pct($s.availability)}]})
	$blocks.push({t: "chart"; svg: cs.Charts.new(This.ink()).production($s.series; 530; 180)})
	$blocks.push({t: "h"; text: "Contractual performance — "+$contract.number+" rev. "+String($contract.revision)})
	$blocks.push({t: "head"; cols: ["Measure"; "Guaranteed"; "Achieved"; "Shortfall"; ""; ""]})
	$blocks.push({t: "row"; cols: ["Performance ratio"; $f.pct($contract.guaranteedPR); $f.pct($s.pr); $f.dec($p.prShortfall)+" pt"; ""; ""]})
	$blocks.push({t: "row"; cols: ["Availability"; $f.pct($contract.guaranteedAvailability); $f.pct($s.availability); $f.dec($p.availabilityShortfall)+" pt"; ""; ""]})
	$blocks.push({t: "kv"; label: "Penalty rate"; value: $f.money($contract.penaltyPerPoint)+" per point of shortfall, capped at "+$f.money($p.cap)})
	$blocks.push({t: "kv"; label: "Credit due to customer"; value: $f.money($p.amount)+($p.capped ? " (cap applied)" : "")})
	$blocks.push({t: "h"; text: "Faults detected in the month"})
	If ($s.faults.length=0)
		$blocks.push({t: "text"; text: "No faults were recorded."})
	Else
		$blocks.push({t: "head"; cols: ["Fault"; "Detected"; "Severity"; "Status"; "Excused"; "Number"]})
		For each ($x; $s.faults)
			$blocks.push({t: "row"; cols: [$x.title; $f.shortDay($x.detectedOn); $x.severity; $x.status; $x.excused ? "yes" : "no"; $x.number]})
		End for each
	End if
	$blocks.push({t: "h"; text: "Daily yield"})
	$blocks.push({t: "head"; cols: ["Day"; "Irradiation"; "Expected"; "Actual"; "Index"; ""]})
	For each ($d; $s.series)
		$blocks.push({t: "row"; cols: [$f.day($d.date); $f.dec($d.irradiation)+" kWh/m²"; $f.num($d.expected)+" kWh"; $f.num($d.actual)+" kWh"; $d.expected=0 ? "—" : $f.pct(100*$d.actual/$d.expected); ""]})
	End for each
	$blocks.push({t: "text"; text: "Method: performance ratio = energy / (DC capacity × plane-of-array irradiation). Availability is capacity-weighted over 10 daylight hours a day; grid outages are excused. Irradiation source: seeded site records."})
	return {siteID: $contract.siteID; title: "Monthly performance report"; subtitle: $contract.site.name+" · "+$f.periodLabel($period); party: $contract.site.customer.name; blocks: $blocks; figures: {pr: Round($s.pr; 2); availability: Round($s.availability; 2); actual: Round($s.actual; 0); expected: Round($s.expected; 0); penalty: $p.amount}}

Function jobSheet($workOrderID : Integer) : Object
	var $w; $u : 4D.Entity
	var $f : cs.Fmt:=cs.Fmt.me
	var $blocks : Collection:=[]
	$w:=ds.WorkOrder.get($workOrderID)
	cs.Db.me.require($w#Null; "Choose a work order.")
	cs.Db.me.require($w.status#"cancelled"; "A cancelled work order has no job sheet.")
	$blocks.push({t: "h"; text: "Job"})
	$blocks.push({t: "kv"; label: "Work order"; value: $w.number+" · "+$w.kind+" · "+$w.status})
	$blocks.push({t: "kv"; label: "Task"; value: $w.title})
	$blocks.push({t: "kv"; label: "Site"; value: $w.site.name+", "+$w.site.address+", "+$w.site.city})
	$blocks.push({t: "kv"; label: "Coordinates"; value: $f.n($w.site.latitude)+", "+$f.n($w.site.longitude)})
	$blocks.push({t: "kv"; label: "Equipment"; value: $w.inverter=Null ? "Site level" : ($w.inverter.label+" · "+$w.inverter.inverterModel.maker+" "+$w.inverter.inverterModel.model+" · SN "+$w.inverter.serial)})
	$blocks.push({t: "kv"; label: "Technician"; value: $w.technician=Null ? "Not yet assigned" : $w.technician.name})
	$blocks.push({t: "kv"; label: "Scheduled"; value: $w.scheduledOn=!00-00-00! ? "Not yet scheduled" : ($f.day($w.scheduledOn)+" "+$f.hour($w.startHour)+" for "+String($w.durationHours)+" h")})
	If ($w.fault#Null)
		$blocks.push({t: "kv"; label: "Fault"; value: $w.fault.number+" · "+$w.fault.severity+" · detected "+$f.day($w.fault.detectedOn)})
	End if
	$blocks.push({t: "h"; text: "Safety and procedure"})
	$blocks.push({t: "text"; text: "Isolate DC and AC before opening enclosures. Verify absence of voltage. Wear arc-rated gloves and face shield. Record thermal images of connectors before and after work."})
	$blocks.push({t: "h"; text: "Parts used"})
	$blocks.push({t: "head"; cols: ["Part"; "SKU"; "Qty"; "Unit"; "Total"; ""]})
	If ($w.usages.length=0)
		$blocks.push({t: "row"; cols: ["—"; ""; ""; ""; ""; ""]})
	End if
	For each ($u; $w.usages)
		$blocks.push({t: "row"; cols: [$u.part.name; $u.part.sku; String($u.qty); $f.money($u.unitCost); $f.money($u.qty*$u.unitCost); ""]})
	End for each
	If ($w.status="completed")
		$blocks.push({t: "kv"; label: "Completed"; value: $f.day($w.completedOn)})
		$blocks.push({t: "kv"; label: "Labour / parts"; value: $f.money($w.labourCost)+" / "+$f.money($w.partsCost)})
		$blocks.push({t: "text"; text: "Technician notes: "+$w.notes})
	End if
	$blocks.push({t: "sign"; left: "Technician signature"; right: "Site representative"})
	return {siteID: $w.siteID; title: "Work order job sheet"; subtitle: $w.number+" · "+$w.site.name; party: $w.site.customer.name; blocks: $blocks}

Function dossier($siteID : Integer) : Object
	var $site : cs.SiteEntity
	var $inv; $s; $plan; $fault; $insp : 4D.Entity
	var $f : cs.Fmt:=cs.Fmt.me
	var $blocks : Collection:=[]
	var $fig : Object
	var $c : cs.ContractEntity
	$site:=ds.Site.get($siteID)
	cs.Db.me.require($site#Null; "Choose a site.")
	$fig:=cs.PerformanceService.me.siteFigures($site; $f.asOf()-29; $f.asOf())
	$blocks.push({t: "h"; text: "Installation"})
	$blocks.push({t: "kv"; label: "Address"; value: $site.address+", "+$site.city+", "+$site.country})
	$blocks.push({t: "kv"; label: "Coordinates"; value: $f.n($site.latitude)+", "+$f.n($site.longitude)+" ("+$site.geoSource+")"})
	$blocks.push({t: "kv"; label: "Commissioned"; value: $f.day($site.commissionedOn)})
	$blocks.push({t: "kv"; label: "Capacity"; value: $f.dec($site.dcKWp)+" kWp DC · "+$f.dec($site.acKW)+" kW AC · "+$f.num($site.panelCount)+" modules"})
	$blocks.push({t: "kpi"; items: [{label: "Last 30 days"; value: $f.energy($fig.actual)}; {label: "Performance ratio"; value: $f.pct($fig.pr)}; {label: "Availability"; value: $f.pct($fig.availability)}; {label: "Open faults"; value: String($site.openFaults)}]})
	$blocks.push({t: "chart"; svg: cs.Charts.new(This.ink()).production($fig.series; 530; 180)})
	$blocks.push({t: "h"; text: "Asset hierarchy"})
	$blocks.push({t: "head"; cols: ["Inverter / string"; "Model"; "Modules"; "kWp"; "Status"; "Serial"]})
	For each ($inv; $site.inverters.orderBy("label"))
		$blocks.push({t: "row"; cols: [$inv.label; $inv.inverterModel.maker+" "+$inv.inverterModel.model; String($inv.panelStrings.sum("panelCount")); $f.dec($inv.dcKWp); $inv.status; $inv.serial]})
		For each ($s; $inv.panelStrings.orderBy("label"))
			$blocks.push({t: "row"; cols: ["    "+$s.label; $s.panelModel.maker+" "+$s.panelModel.model; String($s.panelCount); $f.dec($s.panelCount*$s.panelModel.wp/1000); ""; ""]})
		End for each
	End for each
	$c:=$site.activeContract
	$blocks.push({t: "h"; text: "Maintenance contract"})
	If ($c=Null)
		$blocks.push({t: "text"; text: "No active contract."})
	Else
		$blocks.push({t: "kv"; label: "Contract"; value: $c.number+" rev. "+String($c.revision)+" · "+$c.tier+" · "+$f.day($c.startOn)+" – "+$f.day($c.endOn)})
		$blocks.push({t: "kv"; label: "Guarantees"; value: "PR "+$f.pct($c.guaranteedPR)+" · availability "+$f.pct($c.guaranteedAvailability)+" · "+$f.money($c.annualFee)+" a year"})
	End if
	$blocks.push({t: "h"; text: "Maintenance plan"})
	$blocks.push({t: "head"; cols: ["Task"; "Every"; "Next due"; "Hours"; ""; ""]})
	For each ($plan; $site.plans.orderBy("nextDueOn"))
		$blocks.push({t: "row"; cols: [$plan.task; String($plan.intervalMonths)+" months"; $f.day($plan.nextDueOn); String($plan.durationHours); ""; ""]})
	End for each
	$blocks.push({t: "h"; text: "Fault history"})
	$blocks.push({t: "head"; cols: ["Fault"; "Detected"; "Severity"; "Status"; "Lost kWh"; "Number"]})
	For each ($fault; $site.faults.orderBy("detectedOn desc").slice(0; 40))
		$blocks.push({t: "row"; cols: [$fault.title; $f.day($fault.detectedOn); $fault.severity; $fault.status; $f.num($fault.lostKWh); $fault.number]})
	End for each
	return {siteID: $site.ID; title: "Site dossier"; subtitle: $site.name+" · "+$site.code; party: $site.customer.name; blocks: $blocks}

// Printed colours are fixed: screen themes never leak into documents.
Function ink() : Object
	return {text: "#1B2436"; muted: "#687086"; line: "#D9DEE7"; accent: "#E08E00"; card: "#FFFFFF"; alt: "#F4F6FA"; good: "#178A63"; warn: "#B77905"; bad: "#C23B3B"}
