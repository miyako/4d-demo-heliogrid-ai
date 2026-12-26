// Self-driving acceptance inside the real application window. It calls the same
// controller handlers as the buttons (no synthetic mouse events), checks the
// resulting data and captures what is on screen.
property index : Integer
property lines : Collection
property pending : Text
property dialog : Text
property phase : Integer
property mainWindow : Integer
property faultID : Integer
property orderID : Integer

singleton Class constructor()
	This.index:=0
	This.lines:=[]
	This.pending:=""
	This.dialog:=""

Function out() : 4D.Folder
	return Folder("/PACKAGE/validation-out/gui")

Function check($name : Text; $ok : Boolean; $detail : Text)
	This.lines.push(($ok ? "PASS " : "FAIL ")+$name+(($detail#"") ? (" ["+$detail+"]") : ""))

Function shot($name : Text)
	var $pic : Picture
	FORM SCREENSHOT($pic)
	This.out().folder("screens").create()
	WRITE PICTURE FILE(This.out().folder("screens").file($name+".png").platformPath; $pic; ".png")

Function step($ctl : cs.MainController)
	var $mode : Text:=Storage.paths.mode
	var $script : Collection
	var $item : Object
	// capture on the tick after the action, once the window has repainted
	If (This.pending#"")
		This.shot(This.pending)
		This.pending:=""
		SET TIMER(20)
		return 
	End if
	$script:=$mode="verify" ? This.verifyScript() : This.evidenceScript()
	If (This.index>=$script.length)
		This.finish($mode)
		return 
	End if
	$item:=$script[This.index]
	This.index+=1
	Try
		This[$item.do]($ctl; $item)
		If (This.dialog#"")
			return  // the dialog restarts the timer when it closes
		End if
	Catch
		This.check("step "+String(This.index)+" "+$item.do; False; Last errors[0].message)
	End try
	SET TIMER(45)

Function finish($mode : Text)
	var $failed : Integer:=This.lines.filter(Formula(Position("FAIL"; $1.value)=1)).length
	This.lines.push("TOTAL "+String(This.lines.length)+" failed "+String($failed))
	This.out().file($mode="verify" ? "gui-reopen.txt" : "gui-results.txt").setText(This.lines.join("\n")+"\n")
	QUIT 4D

Function evidenceScript() : Collection
	return [\
		{do: "live"}; {do: "tour"; n: 0; shot: ""}; {do: "close"}; {do: "goto"; page: 1; shot: "01-overview"}; \
		{do: "mapHit"}; {do: "goto"; page: 2; shot: "02-assets"}; \
		{do: "perform"; n: 0; shot: "03-faults-triage"}; {do: "perform"; n: 2; shot: "04-work-order"}; \
		{do: "perform"; n: 3; shot: "05-planner-scheduled"}; {do: "perform"; n: 4; shot: "06-planner-completed"}; {do: "workflow"}; \
		{do: "perform"; n: 5; shot: "07-reports"}; {do: "tour"; n: 6; shot: ""}; {do: "perform"; n: 6; shot: "08-search-tour"}; \
		{do: "goto"; page: 6; shot: "09-inventory"}; {do: "goto"; page: 8; shot: "10-settings"}; \
		{do: "appearance"; family: 0; mode: 2}; {do: "goto"; page: 1; shot: "11-overview-midnight"}; {do: "goto"; page: 2; shot: "12-assets-midnight"}; \
		{do: "goto"; page: 4; shot: "13-faults-midnight"}; {do: "appearance"; family: 1; mode: 1}; {do: "goto"; page: 3; shot: "14-planner-meadow"}; \
		{do: "probe"; name: "FaultDialog"}; {do: "probe"; name: "ScheduleDialog"}; {do: "probe"; name: "CompleteDialog"}; {do: "probe"; name: "SiteDialog"}; \
		{do: "newSite"; shot: "20-new-site"}]

Function verifyScript() : Collection
	return [{do: "persisted"}; {do: "goto"; page: 5; shot: "15-reopened-reports"}]

// Opens a real dialog in its own window; dialogStep() drives it from inside.
Function probe($ctl : cs.MainController; $item : Object)
	var $data : Object:={probe: True}
	var $win : Integer
	This.mainWindow:=Current form window
	This.dialog:=$item.name
	This.phase:=0
	Case of
		: ($item.name="FaultDialog")
			$data.siteID:=ds.Site.query("code = :1"; "LLE-1").first().ID
		: ($item.name="ScheduleDialog")
			This.orderID:=cs.MaintenanceService.me.createWorkOrder({faultID: This.faultID; durationHours: 2}).workOrderID
			$data.workOrderID:=This.orderID
		: ($item.name="CompleteDialog")
			cs.MaintenanceService.me.start(This.orderID)
			$data.workOrderID:=This.orderID
	End case
	var $formName : Text:=$item.name
	$win:=Open form window($formName; Movable form dialog box; Horizontally centered; Vertically centered)
	DIALOG($formName; $data; *)

Function dialogDone()
	This.dialog:=""
	CALL FORM(This.mainWindow; Formula(SET TIMER(30)))

// Runs inside the dialog: act on one tick, capture the repainted window on the next.
Function dialogStep($dlg : Object)
	var $name : Text:=This.dialog
	var $w : 4D.Entity
	This.phase+=1
	Try
		Case of
			: ($name="FaultDialog") && (This.phase=1)
				This.shot("16-dialog-fault")
				$dlg.submit()
				This.faultID:=Form.result=Null ? 0 : Form.result.faultID
				This.check("fault dialog records a fault"; This.faultID>0; Form.message)
				This.dialogDone()
				return 
			: ($name="ScheduleDialog") && (This.phase=1)
				$w:=ds.WorkOrder.query("status = :1 and ID # :2 and scheduledOn > :3"; "scheduled"; This.orderID; cs.Fmt.me.asOf()).first()
				Form.date:=$w.scheduledOn
				Form.dd_tech.index:=Form.techIDs.indexOf($w.technicianID)
				Form.dd_hour.index:=$w.startHour-8
				$dlg.handle({code: On Clicked; objectName: "btnOK"})
				This.check("schedule dialog refuses a taken slot"; Position("already booked"; Form.message)>0; Form.message)
			: ($name="ScheduleDialog") && (This.phase=2)
				This.shot("17-dialog-schedule-conflict")
				$dlg.suggest()
				$dlg.handle({code: On Clicked; objectName: "btnOK"})
				This.check("schedule dialog books the suggested slot"; ds.WorkOrder.get(This.orderID).status="scheduled"; "")
				This.dialogDone()
				return 
			: ($name="CompleteDialog") && (This.phase=1)
				Form.useRows.query("name = :1"; "IGBT power module 125 kW")[0].qty:=5
				Form.useRows:=Form.useRows
				$dlg.handle({code: On Clicked; objectName: "btnOK"})
				This.check("completion dialog refuses over-allocation"; Position("Not enough stock"; Form.message)=1; Form.message)
			: ($name="CompleteDialog") && (This.phase=2)
				This.shot("18-dialog-complete-rollback")
				Form.useRows.query("qty # 0")[0].qty:=0
				Form.useRows.query("name = :1"; "String fuse 15 A")[0].qty:=1
				Form.notes:="Fuse replaced."
				$dlg.handle({code: On Clicked; objectName: "btnOK"})
				This.check("completion dialog completes the order"; ds.WorkOrder.get(This.orderID).status="completed"; "")
				This.dialogDone()
				return 
			: ($name="SiteDialog") && (This.phase=1)
				Form.name:="Cortijo Nuevo"
				Form.query:="Carmona, Sevilla, Spain"
				$dlg.find()
				This.check("add-site dialog geocodes the address"; Form.hitRows.length>0; Form.message)
			: ($name="SiteDialog") && (This.phase=2)
				This.shot("19-dialog-site")
				$dlg.submit()
				This.check("add-site dialog creates the site"; ds.Site.query("name = :1"; "Cortijo Nuevo").length=1; Form.message)
				This.dialogDone()
				return 
		End case
		SET TIMER(45)
	Catch
		This.check("dialog "+$name; False; Last errors[0].message)
		CANCEL
		This.dialogDone()
	End try

Function newSite($ctl : cs.MainController; $item : Object)
	$ctl.selectSite(ds.Site.query("name = :1"; "Cortijo Nuevo").first().ID)
	This.check("a site without equipment displays"; Form.site.name="Cortijo Nuevo"; Form.site.stats)
	This.later($item.shot)

// Real network calls: forecast and geocoding.
Function live($ctl : cs.MainController)
	var $r : Object
	var $site : 4D.Entity
	var $ok : Integer
	For each ($site; ds.Site.all())
		$r:=cs.WeatherAPI.new().refresh($site; True)
		If ($r.success)
			$ok+=1
		End if
	End for each
	This.check("live Open-Meteo forecast for every site"; $ok=12; String($ok)+"/12, rows "+String(ds.ForecastDay.all().length))
	$r:=cs.GeoAPI.new().search("Plaza de las Tendillas, Córdoba, Spain")
	This.check("live geocoding request"; $r.success && ($r.results.length>0); $r.results.length>0 ? $r.results[0].label : $r.message)

Function goto($ctl : cs.MainController; $item : Object)
	$ctl.go($item.page)
	This.later($item.shot)

Function later($shot : Text)
	If ($shot#"")
		This.pending:=$shot
	End if

Function tour($ctl : cs.MainController; $item : Object)
	$ctl.tour($item.n)
	This.check("tour step "+String($item.n+1)+" displayed"; $ctl.tourStep=$item.n; Form.tourTitle)

Function close($ctl : cs.MainController)
	$ctl.showTour(False)

Function perform($ctl : cs.MainController; $item : Object)
	$ctl.tour($item.n)
	cs.Tour.me.perform($ctl; $item.n)
	This.later($item.shot)

Function mapHit($ctl : cs.MainController)
	var $site : 4D.Entity:=ds.Site.query("code = :1"; "ZAZ-1").first()
	var $p : Object
	$ctl.go(2)
	$p:=cs.Charts.new($ctl.theme.c).project($site.longitude; $site.latitude; 600; 476)
	var $id : Text:=SVG Find element ID by coordinates(*; "mapPic"; Round($p.x; 0); Round($p.y; 0))
	This.check("map hit-testing resolves a pin to its site"; $id=("site-"+String($site.ID)); $id)
	$ctl.selectSite(ds.Site.query("code = :1"; "CDB-1").first().ID)

Function workflow($ctl : cs.MainController)
	var $f : 4D.Entity:=ds.Fault.query("code = :1 and site.code = :2"; "INV-TRIP"; "CDB-1").orderBy("detectedOn desc").first()
	var $w : 4D.Entity:=$f.workOrders.first()
	This.check("tour scenario: fault resolved"; $f.status="resolved"; $f.number+" "+$f.status)
	This.check("tour scenario: work order completed"; $w.status="completed"; $w.number+" "+$w.status)
	This.check("tour scenario: one fan consumed"; $w.usages.length=1; String($w.partsCost))

Function appearance($ctl : cs.MainController; $item : Object)
	$ctl.go(8)
	Form.dd_family.index:=$item.family
	Form.dd_appearance.index:=$item.mode
	$ctl.savePreferences()
	This.check("theme applied: "+$ctl.theme.name; $ctl.theme.dark=($item.mode=2); "")

Function persisted($ctl : cs.MainController)
	var $f : 4D.Entity:=ds.Fault.query("code = :1 and site.code = :2"; "INV-TRIP"; "CDB-1").orderBy("detectedOn desc").first()
	This.check("after reopen: fault still resolved"; $f.status="resolved"; $f.number)
	This.check("after reopen: work order still completed"; $f.workOrders.first().status="completed"; $f.workOrders.first().number)
	This.check("after reopen: November report still issued"; ds.IssuedDocument.query("kind = :1 and period = :2 and site.code = :3"; "performance"; "2026-11"; "CRE-1").length>=1; "")
	This.check("after reopen: forecast cache kept"; ds.ForecastDay.all().length>0; String(ds.ForecastDay.all().length))
	This.check("after reopen: appearance preference kept"; ($ctl.prefs.current.family="meadow") && ($ctl.prefs.current.appearance="light"); $ctl.theme.name)
	This.check("after reopen: seed not repeated, added site kept"; ds.Site.all().length=13; String(ds.Site.all().length))
