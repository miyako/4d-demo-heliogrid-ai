// Presentation logic of the main window. Business rules live in the services.
property prefs : cs.Prefs
property theme : cs.Theme
property f : cs.Fmt
property page : Integer
property siteID : Integer
property weekStart : Date
property woID : Integer
property tourStep : Integer
property drillCode : Text
property drillMonth : Text
property drillDay : Date

Class constructor()
	var $i : Integer
	This.f:=cs.Fmt.me
	This.prefs:=cs.Prefs.new()
	This.tourStep:=-1
	This.weekStart:=This.monday(This.f.asOf())
	Form.asOfLabel:="Data as of "+This.f.day(This.f.asOf())
	Form.q:={text: ""; from: !00-00-00!; to: !00-00-00!; minKWp: 0}
	Form.siteFilter:=""
	Form.faultMsg:=""
	Form.docMsg:=""
	Form.partMsg:=""
	Form.showForecast:=This.prefs.current.showForecast
	This.initLists()
	This.siteID:=ds.Site.query("code = :1"; "CDB-1").first()=Null ? 0 : ds.Site.query("code = :1"; "CDB-1").first().ID
	This.applyTheme()
	This.showTour(False)
	This.go(This.prefs.current.landing)

Function monday($d : Date) : Date
	var $n : Integer:=Day number($d)  // 1 = Sunday
	return $d-(($n+5)%7)

Function initLists()
	var $periods : Collection:=[]
	var $i : Integer
	var $d : Date
	Form.dd_fStatus:={values: ["All statuses"; "Open items"; "open"; "acknowledged"; "assigned"; "resolved"; "closed"]; index: 1}
	Form.dd_fSeverity:={values: ["All severities"; "critical"; "major"; "minor"]; index: 0}
	Form.periods:=[]
	For ($i; 0; 11)
		$d:=Add to date(This.f.asOf(); 0; -$i; 0)
		Form.periods.push(This.f.period($d))
		$periods.push(This.f.periodLabel(This.f.period($d)))
	End for
	Form.dd_period:={values: $periods; index: 1}
	Form.dd_scope:={values: cs.SearchService.me.scopes(); index: 0}
	Form.dd_sStatus:={values: ["Any status"; "open"; "acknowledged"; "assigned"; "resolved"; "closed"; "draft"; "scheduled"; "inProgress"; "completed"; "cancelled"; "operational"; "online"; "faulted"]; index: 0}
	Form.dd_sSeverity:={values: ["Any severity"; "critical"; "major"; "minor"]; index: 0}
	Form.dd_family:={values: ["Solar (Daylight / Midnight)"; "Meadow (Meadow / Forest)"; "Ember (Sandstone / Ember)"]; index: ["solar"; "meadow"; "ember"].indexOf(This.prefs.current.family)}
	Form.dd_appearance:={values: ["Follow system"; "Light"; "Dark"]; index: ["system"; "light"; "dark"].indexOf(This.prefs.current.appearance)}
	Form.dd_accent:={values: ["Amber"; "Teal"; "Coral"; "Violet"]; index: ["amber"; "teal"; "coral"; "violet"].indexOf(This.prefs.current.accent)}
	Form.dd_density:={values: ["Comfortable"; "Compact"]; index: This.prefs.current.density="compact" ? 1 : 0}
	Form.dd_landing:={values: This.pageNames(); index: This.prefs.current.landing-1}

Function pageNames() : Collection
	return ["Overview"; "Assets"; "Planner"; "Faults"; "Reports"; "Inventory"; "Search"; "Settings"]

// ------------------------------------------------------------- appearance
Function applyTheme()
	var $p : Object:=This.prefs.current
	var $name : Text
	var $h : Integer
	SET APPLICATION COLOR SCHEME($p.appearance="system" ? "inherited" : $p.appearance)
	This.theme:=cs.Theme.new($p.family; $p.appearance; $p.accent)
	Use (Storage)
		Storage.ui:=New shared object("family"; $p.family; "appearance"; $p.appearance; "accent"; $p.accent)
	End use
	This.theme.apply()
	$h:=$p.density="compact" ? 20 : 25
	For each ($name; ["lb_forecast"; "lb_exc"; "lb_sites"; "lb_inv"; "lb_str"; "lb_wo"; "lb_faults"; "lb_contracts"; "lb_docs"; "lb_parts"; "lb_moves"; "lb_tech"; "lb_results"; "lb_api"])
		LISTBOX SET ROWS HEIGHT(*; $name; $h; lk pixels)
	End for each
	Form.themeLabel:="Theme: "+This.theme.name
	This.drawNav()

Function drawNav()
	var $c : cs.Charts:=cs.Charts.new(This.theme.c)
	var $s : Text
	var $i : Integer
	var $y : Real
	$s:=$c.open(196; 400)
	For ($i; 0; 7)
		$y:=$i*46
		If (($i+1)=This.page)
			$s+=$c.rect(10; $y+2; 176; 40; "#FFFFFF"; "fill-opacity=\"0.13\" rx=\"9\"")
			$s+=$c.rect(10; $y+10; 4; 24; This.theme.c.accent; "rx=\"2\"")
		End if
		$s+=This.navIcon($i; 28; $y+13; (($i+1)=This.page) ? This.theme.c.accent : "#AEB8CC")
		$s+=$c.label(58; $y+27; This.pageNames()[$i]; 14; (($i+1)=This.page) ? "#FFFFFF" : "#C5CDDD"; (($i+1)=This.page) ? "font-weight=\"bold\"" : "")
		$s+=$c.label(178; $y+27; "⌘"+String($i+1); 9; "#7D89A3"; "text-anchor=\"end\"")
		$s+=$c.rect(0; $y; 196; 44; "#000000"; "fill-opacity=\"0\" id=\"nav-"+String($i+1)+"\"")
	End for
	Form.navPic:=$c.picture($s+"</svg>")

// Original 18 x 18 line icons.
Function navIcon($i : Integer; $x : Real; $y : Real; $color : Text) : Text
	var $paths : Collection
	$paths:=["M1 1h6v6H1zM11 1h6v6h-6zM1 11h6v6H1zM11 11h6v6h-6z"; "M9 17C5 12 3 9.5 3 7a6 6 0 0 1 12 0c0 2.500-2 5-6 10zM9 9a2 2 0 1 0 0-4a2 2 0 0 0 0 4z"; "M2 3h14v14H2zM2 7h14M6 1v4M12 1v4M5 11h4v3H5z"; "M9 2L17 16H1zM9 7v4M9 13.500v0.5"; "M4 1h7l4 4v12H4zM11 1v4h4M7 9h5M7 12h5"; "M2 5l7-3 7 3v8l-7 3-7-3zM2 5l7 3 7-3M9 8v8"; "M8 14A6 6 0 1 0 8 2a6 6 0 0 0 0 12zM12.500 12.500L17 17"; "M9 12a3 3 0 1 0 0-6a3 3 0 0 0 0 6zM9 1v3M9 14v3M1 9h3M14 9h3M3 3l2 2M13 13l2 2M15 3l-2 2M5 13l-2 2"]
	return "<path transform=\"translate("+This.f.n($x)+" "+This.f.n($y)+")\" d=\""+$paths[$i]+"\" fill=\"none\" stroke=\""+$color+"\" stroke-width=\"1.6\" stroke-linejoin=\"round\" stroke-linecap=\"round\"/>"

// ------------------------------------------------------------- navigation
Function go($page : Integer)
	var $titles : Collection
	$page:=(($page<1) || ($page>8)) ? 1 : $page
	This.page:=$page
	FORM GOTO PAGE($page)
	$titles:=[["Overview"; "Portfolio health, exceptions and the week ahead"]; ["Assets"; "Geographical explorer · site › inverter › string"]; ["Maintenance planner"; "Technician week board and work orders"]; ["Faults"; "Triage, service levels and root-cause analysis"]; ["Performance reports"; "Contractual settlement and issued documents"]; ["Inventory & team"; "Spare parts, stock movements and technicians"]; ["Search"; "Every record, with filters, saved searches and export"]; ["Settings"; "Appearance, preferences, data and services"]]
	Form.title:=$titles[($page-1)][0]
	Form.subtitle:="HelioGrid  ›  "+$titles[($page-1)][0]+"  —  "+$titles[($page-1)][1]
	This.drawNav()
	This.refresh()

Function refresh()
	Case of
		: (This.page=1)
			This.showOverview()
		: (This.page=2)
			This.showAssets()
		: (This.page=3)
			This.showPlanner()
		: (This.page=4)
			This.showFaults()
		: (This.page=5)
			This.showReports()
		: (This.page=6)
			This.showInventory()
		: (This.page=7)
			This.runSearch()
		: (This.page=8)
			This.showSettings()
	End case

// ------------------------------------------------------------- overview
Function showOverview()
	var $asOf : Date:=This.f.asOf()
	var $p; $prev : Object
	var $c : cs.Charts:=cs.Charts.new(This.theme.c)
	var $open : 4D.EntitySelection
	var $rank : Collection:=[]
	var $s : Object
	var $critical : Integer
	$p:=cs.PerformanceService.me.portfolio($asOf-29; $asOf)
	$open:=ds.Fault.query("status in :1"; cs.FaultService.me.openStates())
	$critical:=$open.query("severity = :1"; "critical").length
	Form.kpi:={v0: This.f.energy($p.actual); n0: "expected "+This.f.energy($p.expected); v1: This.f.pct($p.expected=0 ? 0 : 100*$p.actual/$p.expected); n1: "of weather-adjusted yield"; v2: This.f.pct($p.availability); n2: "capacity weighted"; v3: String($open.length); n3: String($critical)+" critical"; v4: This.f.dec($p.kWp/1000)+" MWp"; n4: String($p.sites.length)+" sites · "+String(ds.Inverter.all().length)+" inverters"}
	Form.prodPic:=$c.picture($c.production($p.series; 680; 228))
	For each ($s; $p.sites.query("kWp > 0").orderBy("pr asc"))
		$rank.push({id: $s.ID; label: $s.name; value: $s.pr; text: This.f.pct($s.pr); tone: $s.pr<76 ? "bad" : ($s.pr<79 ? "warn" : "good")})
	End for each
	Form.rankPic:=$c.picture($c.bars($rank; 500; 23; 90; "site"))
	This.showForecast()
	This.showExceptions()

Function showForecast()
	var $days : Object:={}
	var $rows : Collection:=[]
	var $d : 4D.Entity
	var $site : cs.SiteEntity
	var $factor : Object:={}
	var $key; $fetched : Text
	var $asOf : Date:=This.f.asOf()
	OBJECT SET VISIBLE(*; "lb_forecast"; This.prefs.current.showForecast)
	For each ($site; ds.Site.all())
		var $fig : Object:=cs.PerformanceService.me.siteFigures($site; $asOf-29; $asOf)
		$factor[String($site.ID)]:=$fig.kWp*$fig.pr/100
	End for each
	For each ($d; ds.ForecastDay.all().orderBy("onDay"))
		$key:=This.f.iso($d.onDay)
		If ($days[$key]=Null)
			$days[$key]:={day: This.f.shortDay($d.onDay); sky: cs.WeatherAPI.new().describe($d.weatherCode); kwh: 0; sum: 0; n: 0}
			$rows.push($days[$key])
		End if
		$days[$key].kwh+=$d.irradiation*Num($factor[String($d.siteID)])
		$days[$key].sum+=$d.irradiation
		$days[$key].n+=1
		$fetched:=$d.fetchedAt
	End for each
	var $r : Object
	For each ($r; $rows)
		$r.irr:=This.f.dec($r.sum/$r.n)
		$r.expected:=This.f.energy($r.kwh)
	End for each
	Form.forecastRows:=$rows
	Form.forecastNote:=$fetched="" ? "No forecast cached yet. Press Update to fetch it (needs a network connection)." : ("Open-Meteo, fetched "+Replace string(Substring($fetched; 1; 16); "T"; " ")+" UTC · at trailing PR")

Function updateForecast($sites : 4D.EntitySelection)
	var $s : cs.SiteEntity
	var $r : Object
	var $done : Integer
	var $problem : Text
	For each ($s; $sites) While ($problem="")
		Form.forecastNote:="Contacting Open-Meteo… "+$s.name
		$r:=cs.WeatherAPI.new().refresh($s; False)
		If ($r.success)
			$done+=1
		Else
			$problem:=$r.message
		End if
	End for each
	This.refresh()
	If ($problem#"")
		Form.forecastNote:=$problem
		Form.faultMsg:=$problem
		ALERT($problem)
	End if

Function showExceptions()
	var $rows : Collection:=[]
	var $f; $p; $part; $c : 4D.Entity
	var $sla : Object
	var $asOf : Date:=This.f.asOf()
	For each ($f; ds.Fault.query("status in :1"; cs.FaultService.me.openStates()).orderBy("detectedOn"))
		$sla:=cs.FaultService.me.sla($f)
		If (($f.severity="critical") || $sla.breached)
			$rows.push({kind: $sla.breached ? "SLA breach" : "Critical"; what: $f.number+" "+$f.title+" ("+$f.status+")"; site: $f.site.name; page: 4; refID: $f.ID})
		End if
	End for each
	For each ($p; ds.MaintenancePlan.query("active = true and nextDueOn < :1"; $asOf).orderBy("nextDueOn"))
		If (ds.WorkOrder.query("planID = :1 and status in :2"; $p.ID; ["draft"; "scheduled"; "inProgress"]).length=0)
			$rows.push({kind: "Visit overdue"; what: $p.task+" due "+This.f.day($p.nextDueOn); site: $p.site.name; page: 3; refID: 0})
		End if
	End for each
	For each ($part; ds.Part.all())
		If ($part.stockQty<=$part.reorderLevel)
			$rows.push({kind: "Low stock"; what: $part.name+": "+String($part.stockQty)+" left"; site: "Warehouse"; page: 6; refID: $part.ID})
		End if
	End for each
	For each ($c; ds.Contract.query("status = :1 and endOn <= :2"; "active"; $asOf+60))
		$rows.push({kind: "Contract ends"; what: $c.number+" ends "+This.f.day($c.endOn); site: $c.site.name; page: 5; refID: $c.ID})
	End for each
	Form.excRows:=$rows

// ------------------------------------------------------------- assets
Function showAssets()
	var $pins; $rows : Collection
	var $s : cs.SiteEntity
	var $like : Text:="@"+Form.siteFilter+"@"
	var $c : cs.Charts:=cs.Charts.new(This.theme.c)
	var $tone : Text
	var $open : 4D.EntitySelection
	$pins:=[]
	$rows:=[]
	For each ($s; ds.Site.query("name = :1 or city = :1 or customer.name = :1"; $like).orderBy("name"))
		$open:=$s.faults.query("status in :1"; cs.FaultService.me.openStates())
		$tone:=$open.query("severity = :1"; "critical").length>0 ? "bad" : ($open.length>0 ? "warn" : "good")
		$pins.push({ID: $s.ID; name: $s.name; latitude: $s.latitude; longitude: $s.longitude; kWp: $s.dcKWp; tone: $tone})
		$rows.push({ID: $s.ID; name: $s.name; city: $s.city; customer: $s.customer.name; kWp: This.f.num($s.dcKWp); faults: $open.length=0 ? "—" : String($open.length)})
	End for each
	Form.siteRows:=$rows
	Form.mapPic:=$c.picture($c.map($pins; This.siteID; 600; 476))
	This.showSite()

Function showSite()
	var $s : cs.SiteEntity:=ds.Site.get(This.siteID)
	var $inv : 4D.Entity
	var $rows : Collection:=[]
	var $fig : Object
	var $k : cs.ContractEntity
	var $fc : 4D.EntitySelection
	var $d : 4D.Entity
	var $lines : Collection:=[]
	var $asOf : Date:=This.f.asOf()
	var $c : cs.Charts:=cs.Charts.new(This.theme.c)
	If ($s=Null)
		Form.site:={name: "Select a site"; address: "Click a dot on the map or a row in the list."; stats: ""; contract: ""; forecast: ""}
		Form.invRows:=[]
		Form.strRows:=[]
		Form.sitePic:=Null
		return 
	End if
	$fig:=cs.PerformanceService.me.siteFigures($s; $asOf-29; $asOf)
	$k:=$s.activeContract
	For each ($inv; $s.inverters.orderBy("label"))
		$rows.push({ID: $inv.ID; label: $inv.label; model: $inv.inverterModel.maker+" "+$inv.inverterModel.model; kWp: This.f.dec($inv.dcKWp); status: $inv.status})
	End for each
	Form.invRows:=$rows
	For each ($d; $s.forecast.orderBy("onDay").slice(0; 4))
		$lines.push(This.f.shortDay($d.onDay)+": "+cs.WeatherAPI.new().describe($d.weatherCode)+", "+This.f.dec($d.irradiation)+" kWh/m²")
	End for each
	Form.site:={name: $s.name; address: $s.address+" · "+$s.city+", "+$s.country+" · "+$s.customer.name; stats: This.f.dec($s.dcKWp)+" kWp DC · "+This.f.dec($s.acKW)+" kW AC · "+This.f.num($s.panelCount)+" modules\n30 days: "+This.f.energy($fig.actual)+" · PR "+This.f.pct($fig.pr)+" · availability "+This.f.pct($fig.availability); contract: $k=Null ? "No active maintenance contract." : ($k.number+" rev. "+String($k.revision)+" · "+$k.tier+" · ends "+This.f.day($k.endOn)+"\nGuarantees PR "+This.f.pct($k.guaranteedPR)+", availability "+This.f.pct($k.guaranteedAvailability)+" · "+This.f.money($k.annualFee)+"/yr"); forecast: $lines.length=0 ? "No forecast cached — press Weather." : ("Forecast ("+String($s.forecast.length)+" days, Open-Meteo)\n"+$lines.join("\n"))}
	Form.sitePic:=$fig.series.length=0 ? Null : $c.picture($c.production($fig.series; 418; 140))
	This.showStrings($s.inverters.length>0 ? $s.inverters.orderBy("label").first().ID : 0)

Function showStrings($inverterID : Integer)
	var $str : 4D.Entity
	var $rows : Collection:=[]
	For each ($str; ds.PanelString.query("inverterID = :1"; $inverterID).orderBy("label"))
		$rows.push({label: $str.label; module: $str.panelModel.maker+" "+$str.panelModel.model; count: $str.panelCount; kWp: This.f.dec($str.panelCount*$str.panelModel.wp/1000)})
	End for each
	Form.strRows:=$rows

Function selectSite($id : Integer)
	This.siteID:=$id
	If (This.page#2)
		This.go(2)
	Else
		This.showAssets()
	End if

// ------------------------------------------------------------- planner
Function showPlanner()
	var $techs : Collection:=ds.Technician.query("active = true").orderBy("name").toCollection("ID,name,city")
	var $orders : Collection:=[]
	var $rows : Collection:=[]
	var $w : 4D.Entity
	var $c : cs.Charts:=cs.Charts.new(This.theme.c)
	var $order : Object:={draft: 0; inProgress: 1; scheduled: 2}
	For each ($w; ds.WorkOrder.query("scheduledOn >= :1 and scheduledOn <= :2 and status # :3"; This.weekStart; This.weekStart+4; "cancelled"))
		$orders.push({ID: $w.ID; technicianID: $w.technicianID; scheduledOn: $w.scheduledOn; startHour: $w.startHour; durationHours: $w.durationHours; kind: $w.kind; status: $w.status; number: $w.number; siteCode: $w.site.code})
	End for each
	Form.boardPic:=$c.picture($c.board($techs; $orders; This.weekStart; This.woID; 1046; 61))
	Form.weekLabel:="Week of "+This.f.day(This.weekStart)+"  ·  red corrective · green inspection"
	For each ($w; ds.WorkOrder.query("status in :1"; ["draft"; "scheduled"; "inProgress"]))
		$rows.push({ID: $w.ID; sort: $order[$w.status]; number: $w.number; site: $w.site.name; title: $w.title; status: $w.status; when: $w.status="draft" ? "unscheduled" : (This.f.shortDay($w.scheduledOn)+" "+This.f.hour($w.startHour)+" · "+$w.technician.name); date: This.f.iso($w.scheduledOn)})
	End for each
	Form.woRows:=$rows.orderBy("sort asc, date asc, number asc")
	This.showWorkOrder()

Function showWorkOrder()
	var $w : 4D.Entity:=ds.WorkOrder.get(This.woID)
	var $lines : Collection:=[]
	var $u : 4D.Entity
	var $st : Text:=$w=Null ? "" : $w.status
	OBJECT SET ENABLED(*; "btnSchedule"; ($st="draft") || ($st="scheduled"))
	OBJECT SET ENABLED(*; "btnStart"; $st="scheduled")
	OBJECT SET ENABLED(*; "btnComplete"; $st="inProgress")
	OBJECT SET ENABLED(*; "btnCancelWO"; ($st="draft") || ($st="scheduled"))
	OBJECT SET ENABLED(*; "btnJobSheet"; ($st#"") && ($st#"cancelled"))
	If ($w=Null)
		Form.wo:={heading: "No work order selected"; text: "Click a block on the board or a row in the list."}
		return 
	End if
	$lines.push($w.title+" ("+$w.kind+")")
	$lines.push($w.site.name+", "+$w.site.city+($w.inverter=Null ? "" : (" · "+$w.inverter.label)))
	$lines.push("Status: "+$w.status+($w.technician=Null ? "" : (" · "+$w.technician.name)))
	$lines.push($w.scheduledOn=!00-00-00! ? ("Not scheduled · "+String($w.durationHours)+" h") : (This.f.day($w.scheduledOn)+", "+This.f.hour($w.startHour)+"–"+This.f.hour($w.startHour+$w.durationHours)))
	If ($w.fault#Null)
		$lines.push("Fault "+$w.fault.number+": "+$w.fault.severity+", "+$w.fault.status)
	End if
	For each ($u; $w.usages)
		$lines.push("Used "+String($u.qty)+" × "+$u.part.name)
	End for each
	If ($w.status="completed")
		$lines.push("Cost: labour "+This.f.money($w.labourCost)+", parts "+This.f.money($w.partsCost))
		$lines.push($w.notes)
	End if
	Form.wo:={heading: $w.number; text: $lines.join("\n")}

Function selectWorkOrder($id : Integer)
	var $w : 4D.Entity:=ds.WorkOrder.get($id)
	This.woID:=$id
	If (($w#Null) && ($w.scheduledOn#!00-00-00!))
		This.weekStart:=This.monday($w.scheduledOn)
	End if
	If (This.page#3)
		This.go(3)
	Else
		This.showPlanner()
	End if

// ------------------------------------------------------------- faults
Function faultSelection() : 4D.EntitySelection
	var $sel : 4D.EntitySelection:=ds.Fault.all()
	var $status : Text:=Form.dd_fStatus.values[Form.dd_fStatus.index]
	If ($status="Open items")
		$sel:=$sel.query("status in :1"; cs.FaultService.me.openStates())
	Else
		If (Form.dd_fStatus.index>1)
			$sel:=$sel.query("status = :1"; $status)
		End if
	End if
	If (Form.dd_fSeverity.index>0)
		$sel:=$sel.query("severity = :1"; Form.dd_fSeverity.values[Form.dd_fSeverity.index])
	End if
	If (This.drillCode#"")
		$sel:=$sel.query("code = :1"; This.drillCode)
	End if
	If (This.drillMonth#"")
		$sel:=$sel.query("detectedOn >= :1 and detectedOn <= :2"; This.f.periodStart(This.drillMonth); This.f.periodEnd(This.drillMonth))
	End if
	If (This.drillDay#!00-00-00!)
		$sel:=$sel.query("detectedOn = :1"; This.drillDay)
	End if
	return $sel.orderBy("detectedOn desc, number desc")

Function showFaults()
	var $x; $w : 4D.Entity
	var $rows : Collection:=[]
	var $sla; $a; $r : Object
	var $c : cs.Charts:=cs.Charts.new(This.theme.c)
	var $bars : Collection
	var $drill : Collection:=[]
	For each ($x; This.faultSelection())
		$sla:=cs.FaultService.me.sla($x)
		$w:=$x.workOrders.query("status # :1"; "cancelled").orderBy("ID desc").first()
		$rows.push({ID: $x.ID; number: $x.number; site: $x.site.name; title: $x.title; severity: $x.severity; status: $x.status; detected: This.f.shortDay($x.detectedOn); sla: $sla.limit=0 ? "—" : ($sla.breached ? ("LATE "+String($sla.hours)+"/"+String($sla.limit)+" h") : (String($sla.hours)+"/"+String($sla.limit)+" h")); lost: This.f.num($x.lostKWh); wo: $w=Null ? "" : $w.number})
	End for each
	Form.faultRows:=$rows
	Form.faultItem:=Null
	This.enableFaultActions()
	If (This.drillCode#"")
		$drill.push(This.drillCode)
	End if
	If (This.drillMonth#"")
		$drill.push(This.f.periodLabel(This.drillMonth))
	End if
	If (This.drillDay#!00-00-00!)
		$drill.push(This.f.day(This.drillDay))
	End if
	Form.drillLabel:=$drill.length=0 ? (String($rows.length)+" fault(s)") : (String($rows.length)+" fault(s) · "+$drill.join(" · "))
	$a:=cs.FaultService.me.analysis(This.f.asOf()-364; This.f.asOf())
	$bars:=[]
	For each ($r; $a.byCode)
		$bars.push({id: $r.key; label: cs.FaultService.me.info($r.key).code; value: $r.lost; text: This.f.num($r.lost)+" kWh"; tone: ($r.key=This.drillCode) ? "bad" : ""})
	End for each
	Form.paretoPic:=$c.picture($c.bars($bars; 336; 30; $bars.length=0 ? 1 : $bars.max("value"); "code"))
	$bars:=[]
	For each ($r; $a.byModel)
		$bars.push({id: $r.key; label: $r.key; value: $r.mttr; text: This.f.dec($r.mttr)+" h"; tone: "warn"})
	End for each
	Form.mttrPic:=$c.picture($c.bars($bars; 336; 30; $bars.length=0 ? 1 : $bars.max("value"); "model"))
	$bars:=[]
	For each ($r; $a.byMonth.slice($a.byMonth.length>9 ? $a.byMonth.length-9 : 0))
		$bars.push({id: $r.key; label: This.f.periodLabel($r.key); value: $r.count; text: String($r.count); tone: ($r.key=This.drillMonth) ? "bad" : ""})
	End for each
	Form.monthPic:=$c.picture($c.bars($bars; 336; 27; $bars.length=0 ? 1 : $bars.max("value"); "month"))

Function enableFaultActions()
	var $st : Text:=Form.faultItem=Null ? "" : Form.faultItem.status
	OBJECT SET ENABLED(*; "btnAck"; $st="open")
	OBJECT SET ENABLED(*; "btnMakeWO"; ($st="open") || ($st="acknowledged"))

Function selectFault($id : Integer)
	var $i : Integer
	This.drillCode:=""
	This.drillMonth:=""
	This.drillDay:=!00-00-00!
	Form.dd_fStatus.index:=0
	Form.dd_fSeverity.index:=0
	If (This.page#4)
		This.go(4)
	Else
		This.showFaults()
	End if
	For ($i; 0; Form.faultRows.length-1)
		If (Form.faultRows[$i].ID=$id)
			Form.faultItem:=Form.faultRows[$i]
			LISTBOX SELECT ROW(*; "lb_faults"; $i+1; lk replace selection)
			OBJECT SET SCROLL POSITION(*; "lb_faults"; $i+1)
		End if
	End for
	This.enableFaultActions()

Function report($r : Object; $ok : Text)
	Form.faultMsg:=$r.success ? $ok : $r.message
	If (Not($r.success))
		ALERT($r.message)
	End if

Function makeWorkOrder($faultID : Integer) : Object
	var $r : Object:=cs.MaintenanceService.me.createWorkOrder({faultID: $faultID; durationHours: 3})
	If ($r.success)
		This.woID:=$r.workOrderID
		This.go(3)
	Else
		This.report($r; "")
	End if
	return $r

// ------------------------------------------------------------- reports
Function showReports()
	var $k : 4D.Entity
	var $rows : Collection:=[]
	var $d : 4D.Entity
	var $docs : Collection:=[]
	For each ($k; ds.Contract.all().orderBy("number, revision desc"))
		$rows.push({ID: $k.ID; site: $k.site.name; number: $k.number+" r"+String($k.revision); tier: $k.tier; ends: This.f.day($k.endOn); status: $k.status})
	End for each
	Form.conRows:=$rows
	If (Form.contractID=Null)
		Form.contractID:=ds.Contract.query("status = :1 and site.code = :2"; "active"; "CRE-1").first().ID
	End if
	For each ($d; ds.IssuedDocument.all().orderBy("issuedOn desc, ID desc"))
		$docs.push({ID: $d.ID; number: $d.number; kind: $d.kind; title: $d.title; site: ds.Site.get($d.siteID).name; period: $d.period="" ? "" : This.f.periodLabel($d.period); version: "v"+String($d.version); issued: This.f.day($d.issuedOn)})
	End for each
	Form.docRows:=$docs
	Form.docItem:=Null
	This.showSettlement()

Function showSettlement()
	var $k : cs.ContractEntity:=ds.Contract.get(Form.contractID)
	var $period : Text:=Form.periods[Form.dd_period.index]
	var $s : Object
	var $lines : Collection
	If (($k=Null) || (This.f.periodEnd($period)<$k.startOn) || (This.f.periodStart($period)>$k.endOn))
		Form.settle:={heading: $k=Null ? "Select a contract" : $k.site.name; text: "This contract does not cover "+This.f.periodLabel($period)+"."}
		OBJECT SET ENABLED(*; "btnIssue"; False)
		return 
	End if
	$s:=cs.PerformanceService.me.settlement($k; $period)
	$lines:=[$k.number+" rev. "+String($k.revision)+" · "+$k.site.customer.name+($s.complete ? "" : " · month to date"); ""; "Energy delivered      "+This.f.energy($s.actual); "Expected from sun     "+This.f.energy($s.expected)+"  ("+This.f.pct($s.index)+")"; "Performance ratio     "+This.f.pct($s.pr)+"   guaranteed "+This.f.pct($k.guaranteedPR); "Availability          "+This.f.pct($s.availability)+"   guaranteed "+This.f.pct($k.guaranteedAvailability); ""; "Shortfall             PR "+This.f.dec($s.penalty.prShortfall)+" pt, availability "+This.f.dec($s.penalty.availabilityShortfall)+" pt"; "Penalty rate          "+This.f.money($k.penaltyPerPoint)+" per point, cap "+This.f.money($s.penalty.cap); "CREDIT TO CUSTOMER    "+This.f.money($s.penalty.amount)+($s.penalty.capped ? "  (cap applied)" : ""); ""; "Faults detected in the month: "+String($s.faults.length)]
	Form.settle:={heading: $k.site.name+" — "+This.f.periodLabel($period); text: $lines.join("\n")}
	OBJECT SET ENABLED(*; "btnIssue"; True)

Function exportFolder() : 4D.Folder
	If ((Storage.paths#Null) && (Storage.paths.exports#Null))
		return Folder(Storage.paths.exports)
	End if
	return Folder(fk documents folder).folder("HelioGrid")

// Issue (or find) the snapshot, then render it. $open shows the PDF in the system viewer.
Function produce($kind : Text; $refID : Integer; $period : Text; $open : Boolean) : Object
	var $r : Object:=cs.DocumentService.me.issue($kind; $refID; $period)
	If (Not($r.success))
		Form.docMsg:=$r.message
		ALERT($r.message)
		return $r
	End if
	return This.exportDocument($r.documentID; $open)

Function exportDocument($documentID : Integer; $open : Boolean) : Object
	var $doc : 4D.Entity:=ds.IssuedDocument.get($documentID)
	var $file : 4D.File:=This.exportFolder().file($doc.number+"-v"+String($doc.version)+".pdf")
	var $r : Object:=cs.PdfRenderer.new().render($doc; $file)
	Form.docMsg:=$r.message
	If ($r.success && $open)
		OPEN URL("file://"+Replace string($file.path; " "; "%20"))
	End if
	return $r

// ------------------------------------------------------------- inventory
Function showInventory()
	var $p; $t : 4D.Entity
	var $rows : Collection:=[]
	var $techs : Collection:=[]
	var $week : 4D.EntitySelection
	For each ($p; ds.Part.all().orderBy("name"))
		$rows.push({ID: $p.ID; sku: $p.sku; name: $p.name; stock: $p.stockQty; reorder: $p.reorderLevel; cost: This.f.money($p.unitCost); state: $p.stockQty<=$p.reorderLevel ? "LOW" : "ok"})
	End for each
	Form.partRows:=$rows
	Form.partItem:=Null
	OBJECT SET ENABLED(*; "btnReceive"; False)
	Form.moveRows:=[]
	For each ($t; ds.Technician.all().orderBy("name"))
		$week:=ds.WorkOrder.query("technicianID = :1 and scheduledOn >= :2 and scheduledOn <= :3 and status # :4"; $t.ID; This.monday(This.f.asOf()); This.monday(This.f.asOf())+4; "cancelled")
		$techs.push({name: $t.name; city: $t.city; skills: $t.skills; rate: This.f.money($t.hourlyRate)+"/h"; booked: String($week.sum("durationHours"))+" of "+String($t.dayHours*5)+" h"})
	End for each
	Form.techRows:=$techs

Function showMovements($partID : Integer)
	var $m : 4D.Entity
	var $rows : Collection:=[]
	For each ($m; ds.StockMovement.query("partID = :1"; $partID).orderBy("onDay desc, ID desc").slice(0; 60))
		$rows.push({day: This.f.day($m.onDay); qty: $m.qty>0 ? ("+"+String($m.qty)) : String($m.qty); reason: $m.reason})
	End for each
	Form.moveRows:=$rows

// ------------------------------------------------------------- search
Function criteria() : Object
	return {scope: Form.dd_scope.values[Form.dd_scope.index]; text: Form.q.text; status: Form.dd_sStatus.index=0 ? "" : Form.dd_sStatus.values[Form.dd_sStatus.index]; severity: Form.dd_sSeverity.index=0 ? "" : Form.dd_sSeverity.values[Form.dd_sSeverity.index]; from: Form.q.from; to: Form.q.to; minKWp: Form.q.minKWp}

Function runSearch()
	var $saved : Collection:=This.prefs.current.savedSearches
	var $hist : Collection:=This.prefs.current.history
	Form.resultRows:=cs.SearchService.me.run(This.criteria())
	Form.countLabel:=String(Form.resultRows.length)+" result(s)  ·  double-click to open"
	Form.dd_saved:={values: ["Saved searches"].concat($saved.extract("label")); index: 0}
	Form.dd_history:={values: ["Recent searches"].concat($hist.extract("label")); index: 0}

Function searchLabel($c : Object) : Text
	var $parts : Collection:=[$c.scope]
	If ($c.text#"")
		$parts.push("“"+$c.text+"”")
	End if
	If ($c.status#"")
		$parts.push($c.status)
	End if
	If ($c.severity#"")
		$parts.push($c.severity)
	End if
	return $parts.join(" · ")

Function applyCriteria($c : Object)
	Form.q:={text: String($c.text); from: !00-00-00!; to: !00-00-00!; minKWp: Num($c.minKWp)}
	Form.dd_scope.index:=Form.dd_scope.values.indexOf($c.scope)
	Form.dd_sStatus.index:=String($c.status)="" ? 0 : Form.dd_sStatus.values.indexOf($c.status)
	Form.dd_sSeverity.index:=String($c.severity)="" ? 0 : Form.dd_sSeverity.values.indexOf($c.severity)
	This.runSearch()

Function openResult($row : Object)
	If ($row=Null)
		return 
	End if
	This.prefs.remember("recent"; {label: $row.ref+" "+$row.title; kind: $row.kind; ID: $row.ID}; 10)
	Case of
		: ($row.kind="Fault")
			This.selectFault($row.ID)
		: ($row.kind="Work order")
			This.selectWorkOrder($row.ID)
		: ($row.kind="Document")
			This.exportDocument($row.ID; True)
		: ($row.kind="Part") || ($row.kind="Technician")
			This.go(6)
		Else
			If ($row.siteID#0)
				This.selectSite($row.siteID)
			End if
	End case

Function exportResults($file : 4D.File)
	$file.parent.create()
	$file.setText(cs.SearchService.me.csv(Form.resultRows); "UTF-8")

// ------------------------------------------------------------- settings
Function showSettings()
	var $log : 4D.Entity
	var $rows : Collection:=[]
	Form.prefPath:="Preferences are stored outside the data file:\n"+This.prefs.file.platformPath
	Form.dataText:="All companies, people, sites and figures are synthetic and generated deterministically (as of "+This.f.day(This.f.asOf())+").\n\n"+String(ds.Site.all().length)+" sites · "+String(ds.Inverter.all().length)+" inverters · "+String(ds.PanelString.all().length)+" strings\n"+String(ds.Production.all().length)+" daily production rows · "+String(ds.WeatherDay.all().length)+" weather days\n"+String(ds.Fault.all().length)+" faults · "+String(ds.WorkOrder.all().length)+" work orders · "+String(ds.IssuedDocument.all().length)+" issued documents\n"+String(ds.AuditEntry.all().length)+" audit entries\n\nReset erases every record, including yours, and recreates the demonstration set in one transaction."
	For each ($log; ds.ApiLog.all().orderBy("ID desc").slice(0; 60))
		$rows.push({when: $log.fetchedAt; service: $log.service; status: $log.httpStatus=0 ? "—" : String($log.httpStatus); result: $log.success ? "ok" : $log.detail; url: $log.url})
	End for each
	Form.apiRows:=$rows

Function savePreferences()
	This.prefs.current.family:=["solar"; "meadow"; "ember"][Form.dd_family.index]
	This.prefs.current.appearance:=["system"; "light"; "dark"][Form.dd_appearance.index]
	This.prefs.current.accent:=["amber"; "teal"; "coral"; "violet"][Form.dd_accent.index]
	This.prefs.current.density:=Form.dd_density.index=1 ? "compact" : "comfortable"
	This.prefs.current.landing:=Form.dd_landing.index+1
	This.prefs.current.showForecast:=Form.showForecast
	This.prefs.save()
	This.applyTheme()

// ------------------------------------------------------------- dialogs
Function openDialog($name : Text; $data : Object) : Boolean
	var $win : Integer:=Open form window($name; Movable form dialog box; Horizontally centered; Vertically centered)
	DIALOG($name; $data)
	CLOSE WINDOW($win)
	return OK=1

Function newFault($siteID : Integer)
	var $data : Object:={siteID: $siteID}
	If (This.openDialog("FaultDialog"; $data))
		This.selectFault($data.result.faultID)
		Form.faultMsg:=$data.result.number+" recorded."
	End if

// ------------------------------------------------------------- guided tour
Function steps() : Collection
	return cs.Tour.me.steps()

Function showTour($visible : Boolean)
	var $name : Text
	For each ($name; ["btnTourDo"; "btnTourBack"; "btnTourNext"; "btnTourClose"])
		OBJECT SET VISIBLE(*; $name; $visible)
	End for each
	If (Not($visible))
		This.tourStep:=-1
		Form.tourTitle:="Tip"
		Form.tourText:="Press “Guided tour” for an end-to-end scenario: a critical inverter trip from triage to a contractual report. ⌘1–⌘8 switch sections."
	End if

Function tour($step : Integer)
	var $steps : Collection:=This.steps()
	$step:=$step<0 ? 0 : ($step>=$steps.length ? $steps.length-1 : $step)
	This.showTour(True)
	This.tourStep:=$step
	Form.tourTitle:="Step "+String($step+1)+" of "+String($steps.length)+" — "+$steps[$step].title
	Form.tourText:=$steps[$step].text
	OBJECT SET ENABLED(*; "btnTourBack"; $step>0)
	OBJECT SET ENABLED(*; "btnTourNext"; $step<($steps.length-1))
	If ($steps[$step].page#This.page)
		This.go($steps[$step].page)
	End if

// ------------------------------------------------------------- events
Function handle($e : Object)
	var $name : Text:=String($e.objectName)
	Case of
		: ($e.code=On Load)
			// constructor has done the work
		: ($e.code=On Unload)
			This.prefs.save()
		: ($e.code=On Timer)
			SET TIMER(0)
			cs.Evidence.me.step(This)
		: ($e.code=On Clicked) && (Position("sc_"; $name)=1)
			This.go(Num(Substring($name; 4)))
		: ($e.code=On Clicked)
			This.clicked($name)
		: ($e.code=On Selection Change)
			This.selected($name)
		: ($e.code=On Double Clicked)
			This.opened($name)
		: ($e.code=On Data Change)
			This.changed($name)
	End case

Function hit($object : Text) : Text
	return SVG Find element ID by coordinates(*; $object; MouseX; MouseY)

Function clicked($name : Text)
	var $id : Text
	var $r : Object
	var $data : Object
	Case of
		: ($name="navPic")
			$id:=This.hit($name)
			If ($id#"")
				This.go(Num(Substring($id; 5)))
			End if
		: ($name="prodPic")
			$id:=This.hit($name)
			If (Position("day-"; $id)=1)
				This.drillCode:=""
				This.drillMonth:=""
				This.drillDay:=Date(Substring($id; 5)+"T00:00:00")
				Form.dd_fStatus.index:=0
				This.go(4)
			End if
		: ($name="rankPic")
			$id:=This.hit($name)
			If ($id#"")
				This.selectSite(Num(Substring($id; 6)))
			End if
		: ($name="mapPic")
			$id:=This.hit($name)
			If (Position("site-"; $id)=1)
				This.selectSite(Num(Substring($id; 6)))
			End if
		: ($name="boardPic")
			$id:=This.hit($name)
			If (Position("wo-"; $id)=1)
				This.woID:=Num(Substring($id; 4))
				This.showPlanner()
			End if
		: ($name="paretoPic")
			$id:=This.hit($name)
			If ($id#"")
				This.drillCode:=Substring($id; 6)
				Form.dd_fStatus.index:=0
				This.showFaults()
			End if
		: ($name="monthPic")
			$id:=This.hit($name)
			If ($id#"")
				This.drillMonth:=Substring($id; 7)
				Form.dd_fStatus.index:=0
				This.showFaults()
			End if
		: ($name="btnClearDrill")
			This.drillCode:=""
			This.drillMonth:=""
			This.drillDay:=!00-00-00!
			Form.dd_fStatus.index:=1
			This.showFaults()
		: ($name="btnForecast")
			This.updateForecast(ds.Site.all())
		: ($name="btnWeather")
			This.updateForecast(ds.Site.query("ID = :1"; This.siteID))
		: ($name="btnAddSite")
			$data:={}
			If (This.openDialog("SiteDialog"; $data))
				This.siteID:=$data.siteID
				This.showAssets()
			End if
		: ($name="btnSiteFault")
			This.newFault(This.siteID)
		: ($name="btnReport")
			This.newFault(0)
		: ($name="btnDossier")
			This.produce("dossier"; This.siteID; ""; True)
		: ($name="btnSiteWO")
			This.go(4)
		: ($name="btnPrevWeek")
			This.weekStart:=This.weekStart-7
			This.showPlanner()
		: ($name="btnNextWeek")
			This.weekStart:=This.weekStart+7
			This.showPlanner()
		: ($name="btnToday")
			This.weekStart:=This.monday(This.f.asOf())
			This.showPlanner()
		: ($name="btnPreventive")
			$r:=cs.MaintenanceService.me.generatePreventive(14)
			This.showPlanner()
			ALERT($r.created.length=0 ? "Nothing new: every visit due in the next 14 days already has a work order." : (String($r.created.length)+" draft work order(s) created: "+$r.created.join(", ")))
		: ($name="btnSchedule")
			If (This.openDialog("ScheduleDialog"; {workOrderID: This.woID}))
				This.selectWorkOrder(This.woID)
			End if
		: ($name="btnStart")
			This.report(cs.MaintenanceService.me.start(This.woID); "Started.")
			This.showPlanner()
		: ($name="btnComplete")
			If (This.openDialog("CompleteDialog"; {workOrderID: This.woID}))
				This.showPlanner()
			End if
		: ($name="btnCancelWO")
			CONFIRM("Cancel this work order? The technician slot is released and the fault returns to the queue."; "Cancel order"; "Keep")
			If (OK=1)
				This.report(cs.MaintenanceService.me.cancel(This.woID); "Cancelled.")
				This.showPlanner()
			End if
		: ($name="btnJobSheet")
			This.produce("workorder"; This.woID; ""; True)
		: ($name="btnAck") && (Form.faultItem#Null)
			$id:=Form.faultItem.number
			This.report(cs.FaultService.me.acknowledge(Form.faultItem.ID); $id+" acknowledged.")
			This.showFaults()
		: ($name="btnMakeWO") && (Form.faultItem#Null)
			This.makeWorkOrder(Form.faultItem.ID)
		: ($name="btnDetect")
			$r:=cs.FaultService.me.detectAnomalies()
			This.showFaults()
			Form.faultMsg:=$r.raised.length=0 ? "Scan complete: no new anomalies." : ("Scan raised "+$r.raised.join(", ")+" (yield well below sibling inverters).")
		: ($name="btnIssue")
			This.produce("performance"; Form.contractID; Form.periods[Form.dd_period.index]; True)
			var $msg : Text:=Form.docMsg
			This.showReports()
			Form.docMsg:=$msg
		: ($name="btnReprint") && (Form.docItem#Null)
			This.exportDocument(Form.docItem.ID; True)
		: ($name="btnReceive") && (Form.partItem#Null)
			$id:=Form.partItem.name
			$r:=cs.MaintenanceService.me.adjustStock(Form.partItem.ID; 5; "goods received")
			This.showInventory()
			Form.partMsg:=$r.success ? ("Received 5 × "+$id) : $r.message
		: ($name="btnSearch")
			This.runSearch()
			This.prefs.remember("history"; {label: This.searchLabel(This.criteria()); c: This.criteria()}; 8)
			This.runSearch()
		: ($name="btnSaveSearch")
			This.prefs.remember("savedSearches"; {label: This.searchLabel(This.criteria()); c: This.criteria()}; 12)
			This.runSearch()
		: ($name="btnExport")
			var $file : 4D.File:=This.exportFolder().file("search-results.csv")
			This.exportResults($file)
			ALERT("Exported "+String(Form.resultRows.length)+" row(s) to "+$file.platformPath)
		: ($name="btnReset")
			CONFIRM("Erase every record and recreate the demonstration data? This cannot be undone."; "Erase and recreate"; "Cancel")
			If (OK=1)
				$r:=cs.SeedData.new().reset()
				This.woID:=0
				Form.contractID:=Null
				This.siteID:=ds.Site.query("code = :1"; "CDB-1").first().ID
				This.showSettings()
				ALERT($r.success ? "Demonstration data recreated." : $r.message)
			End if
		: ($name="chkForecast")
			This.savePreferences()
		: ($name="btnTour")
			This.tour(0)
		: ($name="btnTourNext")
			This.tour(This.tourStep+1)
		: ($name="btnTourBack")
			This.tour(This.tourStep-1)
		: ($name="btnTourClose")
			This.showTour(False)
			This.prefs.set("tourSeen"; True)
		: ($name="btnTourDo")
			cs.Tour.me.perform(This; This.tourStep)
	End case

Function selected($name : Text)
	Case of
		: ($name="lb_sites") && (Form.siteItem#Null)
			If (Form.siteItem.ID#This.siteID)
				This.siteID:=Form.siteItem.ID
				This.showAssets()
			End if
		: ($name="lb_inv") && (Form.invItem#Null)
			This.showStrings(Form.invItem.ID)
		: ($name="lb_wo") && (Form.woItem#Null)
			This.woID:=Form.woItem.ID
			This.selectWorkOrder(This.woID)
		: ($name="lb_faults")
			This.enableFaultActions()
		: ($name="lb_contracts") && (Form.conItem#Null)
			Form.contractID:=Form.conItem.ID
			This.showSettlement()
		: ($name="lb_parts") && (Form.partItem#Null)
			OBJECT SET ENABLED(*; "btnReceive"; True)
			This.showMovements(Form.partItem.ID)
	End case

Function opened($name : Text)
	Case of
		: ($name="lb_exc") && (Form.excItem#Null)
			This.openException(Form.excItem)
		: ($name="lb_results")
			This.openResult(Form.resultItem)
		: ($name="lb_faults") && (Form.faultItem#Null)
			var $w : 4D.Entity:=ds.WorkOrder.query("faultID = :1 and status # :2"; Form.faultItem.ID; "cancelled").first()
			If ($w#Null)
				This.selectWorkOrder($w.ID)
			End if
		: ($name="lb_docs") && (Form.docItem#Null)
			This.exportDocument(Form.docItem.ID; True)
	End case

Function openException($row : Object)
	Case of
		: ($row.page=4)
			This.selectFault($row.refID)
		: ($row.page=5)
			Form.contractID:=$row.refID
			This.go(5)
		Else
			This.go($row.page)
	End case

Function changed($name : Text)
	Case of
		: ($name="in_siteFilter")
			This.showAssets()
		: ($name="dd_fStatus") || ($name="dd_fSeverity")
			This.showFaults()
		: ($name="dd_period")
			This.showSettlement()
		: ($name="dd_saved") && (Form.dd_saved.index>0)
			This.applyCriteria(This.prefs.current.savedSearches[(Form.dd_saved.index-1)].c)
		: ($name="dd_history") && (Form.dd_history.index>0)
			This.applyCriteria(This.prefs.current.history[(Form.dd_history.index-1)].c)
		: ($name="dd_family") || ($name="dd_appearance") || ($name="dd_accent") || ($name="dd_density") || ($name="dd_landing")
			This.savePreferences()
		: ($name="in_q") || ($name="dd_scope") || ($name="dd_sStatus") || ($name="dd_sSeverity") || ($name="in_from") || ($name="in_to") || ($name="in_kwp")
			This.runSearch()
	End case
