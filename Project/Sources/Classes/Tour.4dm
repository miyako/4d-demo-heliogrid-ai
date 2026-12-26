// End-to-end scenario. "Do it for me" performs each step through the same
// controller functions and services that the buttons use.
property faultID : Integer
property workOrderID : Integer

shared singleton Class constructor()

Function steps() : Collection
	return [\
		{page: 1; title: "Read the exceptions"; text: "The Overview shows a critical inverter trip at La Campiña that breaches its contractual response time. Double-click it (or “Do it for me”) to open the fault."}; \
		{page: 2; title: "Find the asset"; text: "Assets shows where La Campiña is and its hierarchy: site, inverters, strings. The red dot marks a critical fault. Press Weather to fetch a real Open-Meteo forecast."}; \
		{page: 4; title: "Acknowledge and raise work"; text: "Acknowledge the trip, then Create work order. A second order for the same fault is refused."}; \
		{page: 3; title: "Book a technician"; text: "Schedule…, then Suggest free slot. Try an already-booked slot: the service refuses it and nothing changes."}; \
		{page: 3; title: "Do the job"; text: "Start, then Complete… with one inverter fan. Stock, fault, inverter status and costs change together. Asking for more IGBT modules than are in stock rolls everything back."}; \
		{page: 5; title: "Settle the contract"; text: "Viñedo Alto, November: the performance ratio is below guarantee. Issue the report: a numbered, versioned snapshot is saved and exported as PDF."}; \
		{page: 7; title: "Trace it"; text: "Search finds the work order, fault and document you just created. Theme, accent and landing page live in Settings."}]

// Runs one step. Safe to repeat: finished work is detected and not redone.
Function perform($ctl : cs.MainController; $step : Integer)
	var $f; $w : 4D.Entity
	var $m : cs.MaintenanceService:=cs.MaintenanceService.me
	var $slot; $r : Object
	var $fan : 4D.Entity
	var $site : 4D.Entity:=ds.Site.query("code = :1"; "CDB-1").first()
	$f:=ds.Fault.query("siteID = :1 and code = :2"; $site.ID; "INV-TRIP").orderBy("detectedOn desc").first()
	$w:=$f=Null ? Null : $f.workOrders.query("status # :1"; "cancelled").first()
	Case of
		: ($step=0)
			$ctl.selectFault($f.ID)
		: ($step=1)
			$ctl.selectSite($site.ID)
		: ($step=2)
			If ($f.status="open")
				cs.FaultService.me.acknowledge($f.ID)
			End if
			If ($w=Null)
				$ctl.makeWorkOrder($f.ID)
			Else
				$ctl.selectWorkOrder($w.ID)
			End if
		: ($step=3) && ($w#Null)
			If ($w.status="draft")
				$slot:=$m.suggestSlot(cs.Fmt.me.asOf(); $w.durationHours)
				$m.schedule($w.ID; $slot.technicianID; $slot.date; $slot.startHour)
			End if
			$ctl.selectWorkOrder($w.ID)
		: ($step=4) && ($w#Null)
			If ($w.status="scheduled")
				$m.start($w.ID)
			End if
			If (ds.WorkOrder.get($w.ID).status="inProgress")
				$fan:=ds.Part.query("sku = :1"; "FAN-VT").first()
				$r:=$m.complete($w.ID; [{partID: $fan.ID; qty: 1}]; "Replaced cooling fan, inverter restarted.")
			End if
			$ctl.selectWorkOrder($w.ID)
		: ($step=5)
			Form.contractID:=ds.Contract.query("status = :1 and site.code = :2"; "active"; "CRE-1").first().ID
			Form.dd_period.index:=1
			$ctl.produce("performance"; Form.contractID; Form.periods[1]; False)
			var $msg : Text:=Form.docMsg
			$ctl.showReports()
			Form.docMsg:=$msg
		: ($step=6)
			Form.q.text:="Campi"
			Form.dd_scope.index:=0
			$ctl.runSearch()
		Else
			ALERT("Schedule or start the work order first (go back a step).")
	End case
