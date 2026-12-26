// Work orders, technician scheduling, preventive plans and spare parts.
// Work order lifecycle: draft -> scheduled -> inProgress -> completed (or cancelled).
shared singleton Class constructor()

Function dayStart() : Integer
	return 8

Function dayEnd() : Integer
	return 18

// Returns "" when the technician can take the slot, otherwise the reason.
Function conflict($technicianID : Integer; $onDate : Date; $startHour : Integer; $hours : Integer; $ignoreID : Integer) : Text
	var $tech; $w : 4D.Entity
	var $booked : 4D.EntitySelection
	var $total : Integer
	$tech:=ds.Technician.get($technicianID)
	If ($tech=Null)
		return "Choose a technician."
	End if
	If (Not($tech.active))
		return $tech.name+" is not active."
	End if
	If (($hours<1) || ($startHour<This.dayStart()) || (($startHour+$hours)>This.dayEnd()))
		return "Work must fit between "+cs.Fmt.me.hour(This.dayStart())+" and "+cs.Fmt.me.hour(This.dayEnd())+"."
	End if
	If (Day number($onDate)=Saturday) || (Day number($onDate)=Sunday)
		return "Visits are only scheduled Monday to Friday."
	End if
	$booked:=ds.WorkOrder.query("technicianID = :1 and scheduledOn = :2 and status in :3 and ID # :4"; $technicianID; $onDate; ["scheduled"; "inProgress"; "completed"]; $ignoreID)
	For each ($w; $booked)
		If (($startHour<($w.startHour+$w.durationHours)) && ($w.startHour<($startHour+$hours)))
			return $tech.name+" is already booked on "+$w.number+" ("+cs.Fmt.me.hour($w.startHour)+"–"+cs.Fmt.me.hour($w.startHour+$w.durationHours)+")."
		End if
		$total+=$w.durationHours
	End for each
	If (($total+$hours)>$tech.dayHours)
		return "That would exceed "+$tech.name+"'s "+String($tech.dayHours)+" h day."
	End if
	return ""

// First free weekday slot for any technician from a date; Null when none within 3 weeks.
Function suggestSlot($from : Date; $hours : Integer) : Object
	var $d : Date
	var $t : 4D.Entity
	var $i; $h : Integer
	var $techs : 4D.EntitySelection:=ds.Technician.query("active = true").orderBy("name")
	For ($i; 0; 20)
		$d:=$from+$i
		For ($h; This.dayStart(); This.dayEnd()-$hours)
			For each ($t; $techs)
				If (This.conflict($t.ID; $d; $h; $hours; 0)="")
					return {technicianID: $t.ID; technician: $t.name; date: $d; startHour: $h}
				End if
			End for each
		End for
	End for
	return Null

// $spec: {faultID | siteID, title, kind, durationHours, planID, dedupeKey}
Function createWorkOrder($spec : Object) : Object
	return cs.Db.me.atomic(This; This._create; [$spec])

Function _create($spec : Object) : Object
	var $db : cs.Db:=cs.Db.me
	var $w; $f : 4D.Entity
	var $dedupe : Text
	If (Num($spec.faultID)#0)
		$f:=ds.Fault.get($spec.faultID)
		$db.require($f#Null; "The fault no longer exists.")
		$db.require(($f.status="open") || ($f.status="acknowledged"); "Fault "+$f.number+" is "+$f.status+"; it cannot take a new work order.")
		$dedupe:="fault/"+String($f.ID)
	Else
		$dedupe:=String($spec.dedupeKey)
	End if
	If ($dedupe#"")
		$db.require(ds.WorkOrder.query("dedupeKey = :1 and status # :2"; $dedupe; "cancelled").length=0; "A work order already exists for this item.")
	End if
	$w:=ds.WorkOrder.new()
	$w.number:=$db.nextNumber("workorder"; "WO")
	If ($f#Null)
		$w.siteID:=$f.siteID
		$w.inverterID:=$f.inverterID
		$w.faultID:=$f.ID
		$w.kind:="corrective"
		$w.title:=$f.title
	Else
		$db.require(ds.Site.get(Num($spec.siteID))#Null; "Choose a site.")
		$w.siteID:=$spec.siteID
		$w.kind:=String($spec.kind)
		$w.title:=String($spec.title)
		$w.planID:=Num($spec.planID)
	End if
	$w.durationHours:=Num($spec.durationHours)=0 ? 3 : $spec.durationHours
	$w.status:="draft"
	$w.dedupeKey:=$dedupe
	$db.save($w)
	$db.audit("WorkOrder"; $w.ID; "create"; ""; "draft"; $w.number)
	return {workOrderID: $w.ID; number: $w.number}

Function schedule($workOrderID : Integer; $technicianID : Integer; $onDate : Date; $startHour : Integer) : Object
	return cs.Db.me.atomic(This; This._schedule; [$workOrderID; $technicianID; $onDate; $startHour])

Function _schedule($workOrderID : Integer; $technicianID : Integer; $onDate : Date; $startHour : Integer) : Object
	var $db : cs.Db:=cs.Db.me
	var $w; $f : 4D.Entity
	var $why; $from : Text
	$w:=ds.WorkOrder.get($workOrderID)
	$db.require($w#Null; "The work order no longer exists.")
	$db.require(($w.status="draft") || ($w.status="scheduled"); "A "+$w.status+" work order cannot be rescheduled.")
	$db.require($onDate>=cs.Fmt.me.asOf(); "Choose today or a later date.")
	$why:=This.conflict($technicianID; $onDate; $startHour; $w.durationHours; $w.ID)
	$db.require($why=""; $why)
	$from:=$w.status
	$w.technicianID:=$technicianID
	$w.scheduledOn:=$onDate
	$w.startHour:=$startHour
	$w.status:="scheduled"
	$db.save($w)
	$f:=$w.fault
	If (($f#Null) && (($f.status="open") || ($f.status="acknowledged")))
		If ($f.acknowledgedOn=!00-00-00!)
			$f.acknowledgedOn:=cs.Fmt.me.asOf()
			$f.ackHour:=12
		End if
		$f.status:="assigned"
		$db.save($f)
	End if
	$db.audit("WorkOrder"; $w.ID; "schedule"; $from; "scheduled"; cs.Fmt.me.iso($onDate)+" "+cs.Fmt.me.hour($startHour))
	return {workOrderID: $w.ID}

Function start($workOrderID : Integer) : Object
	return cs.Db.me.atomic(This; This._start; [$workOrderID])

Function _start($workOrderID : Integer) : Object
	var $w : 4D.Entity
	$w:=ds.WorkOrder.get($workOrderID)
	cs.Db.me.require($w#Null; "The work order no longer exists.")
	cs.Db.me.require($w.status="scheduled"; "Only a scheduled work order can be started.")
	$w.status:="inProgress"
	cs.Db.me.save($w)
	cs.Db.me.audit("WorkOrder"; $w.ID; "start"; "scheduled"; "inProgress"; $w.number)
	return {workOrderID: $w.ID}

// $parts: [{partID; qty}]. Stock, costs, fault, inverter and plan move together or not at all.
Function complete($workOrderID : Integer; $parts : Collection; $notes : Text) : Object
	return cs.Db.me.atomic(This; This._complete; [$workOrderID; $parts; $notes])

Function _complete($workOrderID : Integer; $parts : Collection; $notes : Text) : Object
	var $db : cs.Db:=cs.Db.me
	var $w; $part; $usage; $move; $f; $inv; $plan; $insp : 4D.Entity
	var $line : Object
	var $cost : Real
	var $asOf : Date:=cs.Fmt.me.asOf()
	$w:=ds.WorkOrder.get($workOrderID)
	$db.require($w#Null; "The work order no longer exists.")
	$db.require($w.status="inProgress"; "Only a work order in progress can be completed.")
	For each ($line; $parts)
		$part:=ds.Part.get($line.partID)
		$db.require($part#Null; "Unknown part.")
		$db.require($line.qty>0; "Quantities must be positive.")
		$db.require($part.stockQty>=$line.qty; "Not enough stock of "+$part.name+": "+String($part.stockQty)+" available, "+String($line.qty)+" requested.")
		$part.stockQty:=$part.stockQty-$line.qty
		$db.save($part)
		$usage:=ds.PartUsage.new()
		$usage.workOrderID:=$w.ID
		$usage.partID:=$part.ID
		$usage.qty:=$line.qty
		$usage.unitCost:=$part.unitCost  // snapshot: later price changes must not rewrite history
		$db.save($usage)
		$move:=ds.StockMovement.new()
		$move.partID:=$part.ID
		$move.workOrderID:=$w.ID
		$move.onDay:=$asOf
		$move.qty:=-$line.qty
		$move.reason:="consumed "+$w.number
		$db.save($move)
		$cost+=$line.qty*$part.unitCost
	End for each
	$w.status:="completed"
	$w.completedOn:=$asOf
	$w.notes:=$notes
	$w.partsCost:=$cost  // snapshot with labour for invoicing history
	$w.labourCost:=$w.technician=Null ? 0 : $w.durationHours*$w.technician.hourlyRate
	$db.save($w)
	$f:=$w.fault
	If ($f#Null)
		$f.status:="resolved"
		$f.resolvedOn:=$asOf
		$f.resolvedHour:=$w.startHour+$w.durationHours
		$f.rootCause:=$notes
		$db.save($f)
		$inv:=$f.inverter
		If (($inv#Null) && ($inv.faults.query("status in :1 and ID # :2"; cs.FaultService.me.openStates(); $f.ID).length=0))
			$inv.status:="online"
			$db.save($inv)
		End if
		$db.audit("Fault"; $f.ID; "resolve"; "assigned"; "resolved"; "by "+$w.number)
	End if
	$plan:=$w.plan
	If ($plan#Null)
		$plan.nextDueOn:=Add to date($asOf; 0; $plan.intervalMonths; 0)
		$db.save($plan)
	End if
	If ($w.kind="inspection")
		$insp:=ds.Inspection.new()
		$insp.siteID:=$w.siteID
		$insp.workOrderID:=$w.ID
		$insp.technicianID:=$w.technicianID
		$insp.inspectedOn:=$asOf
		$insp.result:=$notes="" ? "pass" : "advisory"
		$insp.findings:=$notes
		$db.save($insp)
	End if
	$db.audit("WorkOrder"; $w.ID; "complete"; "inProgress"; "completed"; cs.Fmt.me.money($cost)+" parts")
	return {workOrderID: $w.ID; partsCost: $cost; labourCost: $w.labourCost}

// Releases the booking and returns the fault to the queue.
Function cancel($workOrderID : Integer) : Object
	return cs.Db.me.atomic(This; This._cancel; [$workOrderID])

Function _cancel($workOrderID : Integer) : Object
	var $w; $f : 4D.Entity
	var $from : Text
	$w:=ds.WorkOrder.get($workOrderID)
	cs.Db.me.require($w#Null; "The work order no longer exists.")
	cs.Db.me.require(($w.status="draft") || ($w.status="scheduled"); "Only draft or scheduled work orders can be cancelled.")
	$from:=$w.status
	$w.status:="cancelled"
	cs.Db.me.save($w)
	$f:=$w.fault
	If (($f#Null) && ($f.status="assigned"))
		$f.status:="acknowledged"
		cs.Db.me.save($f)
	End if
	cs.Db.me.audit("WorkOrder"; $w.ID; "cancel"; $from; "cancelled"; $w.number)
	return {workOrderID: $w.ID}

// Creates one draft visit per due plan. Running it twice creates nothing new.
Function generatePreventive($horizonDays : Integer) : Object
	var $plan : 4D.Entity
	var $r : Object
	var $created : Collection:=[]
	var $key : Text
	For each ($plan; ds.MaintenancePlan.query("active = true and nextDueOn <= :1"; cs.Fmt.me.asOf()+$horizonDays).orderBy("nextDueOn"))
		$key:="plan/"+String($plan.ID)+"/"+cs.Fmt.me.iso($plan.nextDueOn)
		If (ds.WorkOrder.query("dedupeKey = :1 and status # :2"; $key; "cancelled").length=0)
			$r:=This.createWorkOrder({siteID: $plan.siteID; kind: (Position("inspection"; $plan.task)>0) ? "inspection" : "preventive"; title: $plan.task; durationHours: $plan.durationHours; planID: $plan.ID; dedupeKey: $key})
			If ($r.success)
				$created.push($r.number)
			End if
		End if
	End for each
	return {success: True; created: $created}

Function adjustStock($partID : Integer; $qty : Integer; $reason : Text) : Object
	return cs.Db.me.atomic(This; This._adjust; [$partID; $qty; $reason])

Function _adjust($partID : Integer; $qty : Integer; $reason : Text) : Object
	var $p; $m : 4D.Entity
	$p:=ds.Part.get($partID)
	cs.Db.me.require($p#Null; "Unknown part.")
	cs.Db.me.require(($p.stockQty+$qty)>=0; "Stock cannot go negative.")
	$p.stockQty:=$p.stockQty+$qty
	cs.Db.me.save($p)
	$m:=ds.StockMovement.new()
	$m.partID:=$partID
	$m.onDay:=cs.Fmt.me.asOf()
	$m.qty:=$qty
	$m.reason:=$reason
	cs.Db.me.save($m)
	return {stockQty: $p.stockQty}
