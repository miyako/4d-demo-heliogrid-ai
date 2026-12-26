// Automated acceptance tests. Run against a scratch data file only: see tools/test.sh.
property results : Collection
property section : Text

Class constructor()
	This.results:=[]

Function check($name : Text; $ok : Boolean; $detail : Text)
	This.results.push({section: This.section; name: $name; ok: $ok; detail: $detail})

Function near($a : Real; $b : Real) : Boolean
	return Abs($a-$b)<0.001

Function run($method : Text)
	This.section:=$method
	Try
		This[$method]()
	Catch
		This.check("unexpected error"; False; Last errors[0].message)
	End try

Function all() : Collection
	var $m : Text
	For each ($m; ["sampleData"; "relationships"; "calculations"; "searching"; "parsing"; "faultWorkflow"; "workOrderWorkflow"; "rollback"; "scheduling"; "preventive"; "documents"; "preferences"; "charts"; "resetting"])
		This.run($m)
	End for each
	return This.results

Function sampleData()
	This.check("12 sites, 34 inverters"; (ds.Site.all().length=12) && (ds.Inverter.all().length=34); String(ds.Inverter.all().length))
	This.check("production history present"; ds.Production.all().length>13000; String(ds.Production.all().length))
	This.check("seeding again is a no-op"; cs.SeedData.new().ensure() && (ds.Site.all().length=12); "")
	This.check("no negative stock"; ds.Part.query("stockQty < 0").length=0; "")
	var $p : 4D.Entity
	var $bad : Integer
	For each ($p; ds.Part.all())
		If ($p.movements.sum("qty")#$p.stockQty)
			$bad+=1
		End if
	End for each
	This.check("stock equals sum of movements"; $bad=0; String($bad)+" mismatched")
	var $w; $o : 4D.Entity
	$bad:=0
	For each ($w; ds.WorkOrder.query("status in :1"; ["scheduled"; "inProgress"; "completed"]))
		$o:=ds.WorkOrder.query("technicianID = :1 and scheduledOn = :2 and ID > :3 and status # :4 and startHour < :5 and startHour >= :6"; $w.technicianID; $w.scheduledOn; $w.ID; "cancelled"; $w.startHour+$w.durationHours; $w.startHour).first()
		If ($o#Null)
			$bad+=1
		End if
	End for each
	This.check("no technician double booking in data"; $bad=0; String($bad)+" overlaps")

Function relationships()
	var $s : cs.SiteEntity:=ds.Site.query("code = :1"; "CDB-1").first()
	This.check("site -> inverters -> strings"; ($s.inverters.length=4) && ($s.inverters.first().panelStrings.length=8); "")
	This.check("site -> customer"; $s.customer.name="Cooperativa Olivar del Sur"; $s.customer.name)
	This.check("one active contract per site"; ds.Contract.query("status = :1"; "active").length=12; "")
	This.check("superseded revisions are retained"; ds.Contract.query("status = :1"; "superseded").length=3; "")
	var $panels : Real
	var $inv : 4D.Entity
	For each ($inv; $s.inverters)
		$panels+=$inv.panelStrings.sum("panelCount")
	End for each
	This.check("derived capacity matches strings"; This.near($s.dcKWp; $panels*$s.inverters.first().panelStrings.first().panelModel.wp/1000) && ($s.panelCount=$panels); String($s.dcKWp))

Function calculations()
	var $p : cs.PerformanceService:=cs.PerformanceService.me
	This.check("expected yield 100 kWp x 5 kWh/m2 x 80% = 400 kWh"; This.near($p.expectedKWh(100; 5; 80; 1); 400); "")
	This.check("performance ratio 400/(100x5) = 80%"; This.near($p.performanceRatio(400; 100; 5); 80); "")
	This.check("performance ratio with no sun is 0"; $p.performanceRatio(10; 100; 0)=0; "")
	This.check("availability 1 - 20/1000 = 98%"; This.near($p.availability(20; 1000); 98); "")
	var $c : Object:={guaranteedPR: 80; guaranteedAvailability: 98; penaltyPerPoint: 100; annualFee: 12000; penaltyCapPct: 50}
	var $r : Object:=$p.penalty(77; 97; $c)
	This.check("penalty (3 + 1 points) x 100 = 400"; ($r.amount=400) && (Not($r.capped)); String($r.amount))
	$r:=$p.penalty(60; 98; $c)
	This.check("penalty capped at 50% of monthly fee"; ($r.amount=500) && $r.capped; String($r.amount))
	$r:=$p.penalty(85; 99; $c)
	This.check("no penalty when guarantees are met"; $r.amount=0; "")
	var $s : cs.SiteEntity:=ds.Site.query("code = :1"; "CDB-1").first()
	var $f : Object:=$p.siteFigures($s; !2026-11-01!; !2026-11-30!)
	var $sum : Real:=ds.Production.query("inverter.siteID = :1 and onDay >= :2 and onDay <= :3"; $s.ID; !2026-11-01!; !2026-11-30!).sum("kWh")
	This.check("monthly energy equals persisted rows"; This.near($f.actual; $sum) && ($f.series.length=30); String($f.actual))
	This.check("monthly PR is physically plausible"; ($f.pr>60) && ($f.pr<95); String($f.pr))
	var $soiled : cs.ContractEntity:=ds.Contract.query("status = :1 and site.code = :2"; "active"; "MJV-1").first()
	This.check("underperforming site accrues a penalty"; $p.settlement($soiled; "2026-11").penalty.amount>0; "")

Function searching()
	var $q : cs.SearchService:=cs.SearchService.me
	This.check("text search finds a site"; $q.run({scope: "Sites"; text: "ebro"}).length=1; "")
	var $rows : Collection:=$q.run({scope: "Faults"; text: ""; status: "open"; severity: "critical"})
	This.check("combined status + severity filter"; ($rows.length>0) && ($rows.length=ds.Fault.query("status = :1 and severity = :2"; "open"; "critical").length); String($rows.length))
	$rows:=$q.run({scope: "Work orders"; text: ""; from: !2026-12-14!; to: !2026-12-18!})
	This.check("date range filter"; ($rows.length>0) && ($rows.query("date < :1 or date > :2"; "2026-12-14"; "2026-12-18").length=0); String($rows.length))
	This.check("related-entity search (customer name)"; $q.run({scope: "Sites"; text: "Meridiana"}).length=2; "")
	This.check("capacity range"; $q.run({scope: "Sites"; text: ""; minKWp: 300}).length<12; "")
	This.check("CSV export has header and one line per row"; Split string($q.csv($rows); "\n"; sk ignore empty strings).length=($rows.length+1); "")

Function parsing()
	var $w : cs.WeatherAPI:=cs.WeatherAPI.new()
	var $fx : Object:=JSON Parse(File("/RESOURCES/fixtures/open-meteo.json").getText(); Is object)
	var $days : Collection:=$w.parse($fx)
	This.check("forecast fixture: two days"; $days.length=2; "")
	This.check("hourly W/m2 summed to kWh/m2"; This.near($days[0].irradiation; 1.5) && This.near($days[1].irradiation; 0.7); String($days[0].irradiation))
	var $threw : Boolean
	Try
		$w.parse({daily: Null})
	Catch
		$threw:=True
	End try
	This.check("malformed forecast is rejected"; $threw; "")
	var $g : cs.GeoAPI:=cs.GeoAPI.new()
	var $hits : Collection:=$g.parseNominatim(JSON Parse(File("/RESOURCES/fixtures/nominatim.json").getText(); Is collection))
	This.check("geocoding fixture parsed"; ($hits.length=1) && This.near($hits[0].latitude; 37.8882) && This.near($hits[0].longitude; -4.7794); "")
	This.check("URL encoding (UTF-8)"; $g.encode("Évora, PT")="%C3%89vora%2C%20PT"; $g.encode("Évora, PT"))

Function faultWorkflow()
	var $fs : cs.FaultService:=cs.FaultService.me
	var $s : 4D.Entity:=ds.Site.query("code = :1"; "LLE-1").first()
	var $inv : 4D.Entity:=$s.inverters.orderBy("label").first()
	var $before : Integer:=ds.Fault.all().length
	var $r : Object:=$fs.report($s.ID; $inv.ID; "INV-OVT"; !2026-12-15!; 9; "test")
	This.check("fault can be reported"; $r.success; String($r.message))
	var $again : Object:=$fs.report($s.ID; $inv.ID; "INV-OVT"; !2026-12-15!; 9; "test")
	This.check("duplicate open fault refused"; (Not($again.success)) && (ds.Fault.all().length=($before+1)); String($again.message))
	This.check("inverter marked faulted"; ds.Inverter.get($inv.ID).status="faulted"; "")
	This.check("future detection date refused"; Not($fs.report($s.ID; 0; "PNL-SOIL"; !2027-01-01!; 9; "test").success); "")
	This.check("foreign inverter refused"; Not($fs.report($s.ID; ds.Inverter.query("siteID # :1"; $s.ID).first().ID; "PNL-SOIL"; !2026-12-15!; 9; "test").success); "")
	This.check("acknowledge open fault"; $fs.acknowledge($r.faultID).success; "")
	This.check("cannot acknowledge twice"; Not($fs.acknowledge($r.faultID).success); "")
	var $scan : Object:=$fs.detectAnomalies()
	This.check("anomaly scan finds the silent string failure"; $scan.raised.length>=1; $scan.raised.join(","))
	This.check("anomaly scan is idempotent"; $fs.detectAnomalies().raised.length=0; "")
	var $breach : 4D.Entity:=ds.Fault.query("code = :1 and status = :2"; "INV-TRIP"; "open").first()
	This.check("unacknowledged critical fault breaches SLA"; $fs.sla($breach).breached; String($fs.sla($breach).hours))

Function workOrderWorkflow()
	var $m : cs.MaintenanceService:=cs.MaintenanceService.me
	var $fault : 4D.Entity:=ds.Fault.query("code = :1 and status = :2"; "INV-OVT"; "acknowledged").orderBy("detectedOn desc").first()
	var $r : Object:=$m.createWorkOrder({faultID: $fault.ID; durationHours: 3})
	This.check("work order created from fault"; $r.success; String($r.message))
	This.check("second work order for same fault refused"; Not($m.createWorkOrder({faultID: $fault.ID}).success); "")
	This.check("completion before start refused"; Not($m.complete($r.workOrderID; []; "").success); "")
	var $slot : Object:=$m.suggestSlot(cs.Fmt.me.asOf(); 3)
	var $sch : Object:=$m.schedule($r.workOrderID; $slot.technicianID; $slot.date; $slot.startHour)
	This.check("scheduled into the suggested slot"; $sch.success; String($sch.message))
	This.check("fault moves to assigned"; ds.Fault.get($fault.ID).status="assigned"; "")
	This.check("start"; $m.start($r.workOrderID).success; "")
	This.check("cannot cancel once started"; Not($m.cancel($r.workOrderID).success); "")
	var $fan : 4D.Entity:=ds.Part.query("sku = :1"; "FAN-VT").first()
	var $stock : Integer:=$fan.stockQty
	var $done : Object:=$m.complete($r.workOrderID; [{partID: $fan.ID; qty: 1}]; "Fan replaced.")
	This.check("complete with one part"; $done.success && This.near($done.partsCost; 89); String($done.message))
	This.check("stock decreased by one"; ds.Part.get($fan.ID).stockQty=($stock-1); "")
	This.check("fault resolved"; ds.Fault.get($fault.ID).status="resolved"; "")
	This.check("completion is not repeatable"; Not($m.complete($r.workOrderID; [{partID: $fan.ID; qty: 1}]; "").success) && (ds.Part.get($fan.ID).stockQty=($stock-1)); "")
	This.check("audit trail recorded"; ds.AuditEntry.query("entity = :1 and entityID = :2"; "WorkOrder"; $r.workOrderID).length>=4; "")

Function rollback()
	var $m : cs.MaintenanceService:=cs.MaintenanceService.me
	var $site : 4D.Entity:=ds.Site.query("code = :1"; "VLL-1").first()
	var $r : Object:=$m.createWorkOrder({siteID: $site.ID; kind: "corrective"; title: "Rollback probe"; durationHours: 2; dedupeKey: "test/rollback"})
	var $slot : Object:=$m.suggestSlot(cs.Fmt.me.asOf(); 2)
	$m.schedule($r.workOrderID; $slot.technicianID; $slot.date; $slot.startHour)
	$m.start($r.workOrderID)
	var $fuse : 4D.Entity:=ds.Part.query("sku = :1"; "FUSE-15A").first()
	var $igbt : 4D.Entity:=ds.Part.query("sku = :1"; "IGBT-125").first()
	var $before : Integer:=$fuse.stockQty
	var $moves : Integer:=ds.StockMovement.all().length
	var $done : Object:=$m.complete($r.workOrderID; [{partID: $fuse.ID; qty: 2}; {partID: $igbt.ID; qty: 5}]; "")
	This.check("over-allocation refused"; (Not($done.success)) && (Position("Not enough stock"; $done.message)=1); String($done.message))
	This.check("first part line rolled back"; ds.Part.get($fuse.ID).stockQty=$before; String(ds.Part.get($fuse.ID).stockQty))
	This.check("no usage or movement left behind"; (ds.PartUsage.query("workOrderID = :1"; $r.workOrderID).length=0) && (ds.StockMovement.all().length=$moves); "")
	This.check("work order still in progress"; ds.WorkOrder.get($r.workOrderID).status="inProgress"; "")
	This.check("negative stock adjustment refused"; Not($m.adjustStock($igbt.ID; -9; "test").success); "")

Function scheduling()
	var $m : cs.MaintenanceService:=cs.MaintenanceService.me
	var $w : 4D.Entity:=ds.WorkOrder.query("status = :1 and scheduledOn > :2"; "scheduled"; !2026-12-15!).first()
	This.check("double booking detected"; Position("already booked"; $m.conflict($w.technicianID; $w.scheduledOn; $w.startHour; 1; 0))>0; $m.conflict($w.technicianID; $w.scheduledOn; $w.startHour; 1; 0))
	This.check("weekend refused"; $m.conflict($w.technicianID; !2026-12-19!; 9; 2; 0)#""; "")
	This.check("outside working hours refused"; $m.conflict($w.technicianID; !2027-02-01!; 16; 4; 0)#""; "")
	var $new : Object:=$m.createWorkOrder({siteID: $w.siteID; kind: "preventive"; title: "Clash probe"; durationHours: $w.durationHours})
	This.check("schedule into a taken slot refused"; Not($m.schedule($new.workOrderID; $w.technicianID; $w.scheduledOn; $w.startHour).success); "")
	This.check("refused schedule leaves draft"; ds.WorkOrder.get($new.workOrderID).status="draft"; "")
	This.check("past date refused"; Not($m.schedule($new.workOrderID; $w.technicianID; !2026-12-01!; 8).success); "")
	This.check("cancel a draft"; $m.cancel($new.workOrderID).success; "")

Function preventive()
	var $m : cs.MaintenanceService:=cs.MaintenanceService.me
	var $first : Object:=$m.generatePreventive(14)
	This.check("due plans generate drafts"; $first.created.length>0; String($first.created.length))
	This.check("generating again creates nothing"; $m.generatePreventive(14).created.length=0; "")

Function documents()
	var $d : cs.DocumentService:=cs.DocumentService.me
	var $c : 4D.Entity:=ds.Contract.query("status = :1 and site.code = :2"; "active"; "CRE-1").first()
	var $r : Object:=$d.issue("performance"; $c.ID; "2026-11")
	This.check("performance report issued"; $r.success; String($r.message))
	var $again : Object:=$d.issue("performance"; $c.ID; "2026-11")
	This.check("reissue with same figures returns same document"; $again.existing && ($again.documentID=$r.documentID); "")
	var $doc : 4D.Entity:=ds.IssuedDocument.get($r.documentID)
	var $sum : Real:=ds.Production.query("inverter.siteID = :1 and onDay >= :2 and onDay <= :3"; $c.siteID; !2026-11-01!; !2026-11-30!).sum("kWh")
	This.check("document total equals production records"; Abs($doc.snapshot.figures.actual-$sum)<=0.5; String($sum))
	// change the underlying data: the issued snapshot must not move, the next issue is version 2
	var $p : 4D.Entity:=ds.Production.query("inverter.siteID = :1 and onDay = :2"; $c.siteID; !2026-11-10!).first()
	$p.kWh:=$p.kWh+100
	$p.save()
	var $v2 : Object:=$d.issue("performance"; $c.ID; "2026-11")
	This.check("corrected data produces version 2"; ($v2.version=($r.version+1)) && ($v2.number=$r.number); String($v2.version))
	This.check("version 1 snapshot unchanged"; Abs(ds.IssuedDocument.get($r.documentID).snapshot.figures.actual-$sum)<=0.5; "")
	This.check("month outside contract refused"; Not($d.issue("performance"; $c.ID; "2025-06").success); "")
	var $w : 4D.Entity:=ds.WorkOrder.query("status = :1"; "completed").first()
	var $job : Object:=$d.issue("workorder"; $w.ID; "")
	This.check("job sheet issued"; $job.success; String($job.message))
	var $dos : Object:=$d.issue("dossier"; $c.siteID; "")
	This.check("site dossier issued"; $dos.success; String($dos.message))
	var $out : 4D.Folder:=Folder("/PACKAGE/validation-out")
	var $pdf : cs.PdfRenderer:=cs.PdfRenderer.new()
	var $id : Integer
	var $x : Object
	For each ($x; [{id: $r.documentID; name: "performance-report.pdf"}; {id: $job.documentID; name: "job-sheet.pdf"}; {id: $dos.documentID; name: "site-dossier.pdf"}])
		var $res : Object:=$pdf.render(ds.IssuedDocument.get($x.id); $out.file($x.name))
		This.check("PDF written: "+$x.name; $res.success && ($out.file($x.name).size>5000); String($res.pages)+" page(s)")
	End for each

Function preferences()
	var $file : 4D.File:=Folder("/PACKAGE/validation-out").file("prefs-test.json")
	If ($file.exists)
		$file.delete()
	End if
	var $p : cs.Prefs:=cs.Prefs.new($file)
	$p.set("family"; "ember")
	$p.remember("history"; {label: "a"}; 3)
	$p.remember("history"; {label: "b"}; 3)
	$p.remember("history"; {label: "a"}; 3)
	var $q : cs.Prefs:=cs.Prefs.new($file)
	This.check("preferences persist across instances"; $q.current.family="ember"; "")
	This.check("history is de-duplicated, newest first"; ($q.current.history.length=2) && ($q.current.history[0].label="a"); "")
	$file.setText("{not json")
	This.check("damaged preference file falls back to defaults"; cs.Prefs.new($file).current.family="solar"; "")
	$file.delete()

Function charts()
	var $t : cs.Theme:=cs.Theme.new("solar"; "dark"; "teal")
	var $c : cs.Charts:=cs.Charts.new($t.c)
	var $pic : Picture:=$c.picture($c.map([{ID: 1; name: "A & B"; latitude: 40; longitude: -3; kWp: 100; tone: "good"}]; 1; 600; 400))
	var $w; $h : Integer
	PICTURE PROPERTIES($pic; $w; $h)
	This.check("map SVG renders (with escaping)"; ($w=600) && ($h=400); String($w)+"x"+String($h))
	var $f : Object:=cs.PerformanceService.me.portfolio(!2026-12-09!; !2026-12-15!)
	$pic:=$c.picture($c.production($f.series; 600; 200))
	PICTURE PROPERTIES($pic; $w; $h)
	This.check("production chart renders from records"; ($w=600) && ($h=200) && ($f.series.length=7); String($w)+"x"+String($h))
	var $name : Text
	For each ($name; ["solar"; "meadow"; "ember"])
		This.check("theme "+$name+" has light and dark"; (cs.Theme.new($name; "light"; "amber").c.bg#cs.Theme.new($name; "dark"; "amber").c.bg); "")
	End for each

Function resetting()
	var $r : Object:=cs.SeedData.new().reset()
	This.check("demo reset restores the seed"; $r.success && (ds.Site.all().length=12) && (ds.Fault.all().length=102); String($r.message)+" "+String(ds.Fault.all().length))
