// Books a technician slot; conflicts are reported by the service, never overridden.
Function handle($e : Object)
	Case of
		: ($e.code=On Timer)
			SET TIMER(0)
			cs.Evidence.me.dialogStep(This)
		: ($e.code=On Load)
			If (Bool(Form.probe))
				SET TIMER(45)
			End if
			var $w : 4D.Entity:=ds.WorkOrder.get(Form.workOrderID)
			var $techs : 4D.EntitySelection:=ds.Technician.query("active = true").orderBy("name")
			var $h : Integer
			var $hours : Collection:=[]
			Form.what:=$w.number+" · "+$w.title+" — "+$w.site.name+" ("+String($w.durationHours)+" h)"
			Form.techIDs:=$techs.toCollection("ID").extract("ID")
			Form.dd_tech:={values: $techs.toCollection("name").extract("name"); index: 0}
			For ($h; 8; 17)
				$hours.push(cs.Fmt.me.hour($h))
			End for
			Form.dd_hour:={values: $hours; index: 0}
			Form.date:=cs.Fmt.me.asOf()+1
			Form.message:=""
			If ($w.status="scheduled")
				Form.date:=$w.scheduledOn
				Form.dd_hour.index:=$w.startHour-8
				Form.dd_tech.index:=Form.techIDs.indexOf($w.technicianID)
			Else
				This.suggest()
			End if
			cs.Theme.new(Storage.ui.family; Storage.ui.appearance; Storage.ui.accent).apply()
		: (($e.objectName="btnSuggest") && ($e.code=On Clicked))
			This.suggest()
		: (($e.objectName="btnOK") && ($e.code=On Clicked))
			var $r : Object
			$r:=cs.MaintenanceService.me.schedule(Form.workOrderID; Form.techIDs[Form.dd_tech.index]; Form.date; Form.dd_hour.index+8)
			If ($r.success)
				ACCEPT
			Else
				Form.message:=$r.message
			End if
	End case

Function suggest()
	var $w : 4D.Entity:=ds.WorkOrder.get(Form.workOrderID)
	var $slot : Object:=cs.MaintenanceService.me.suggestSlot(cs.Fmt.me.asOf(); $w.durationHours)
	If ($slot=Null)
		Form.message:="No free slot in the next three weeks."
	Else
		Form.dd_tech.index:=Form.techIDs.indexOf($slot.technicianID)
		Form.date:=$slot.date
		Form.dd_hour.index:=$slot.startHour-8
		Form.message:="First free slot: "+$slot.technician+", "+cs.Fmt.me.day($slot.date)+" "+cs.Fmt.me.hour($slot.startHour)
	End if
