// Global and field-specific search over persisted records.
// Criteria: {scope; text; status; siteID; from; to; minKWp; severity}
shared singleton Class constructor()

Function scopes() : Collection
	return ["Everything"; "Sites"; "Inverters"; "Faults"; "Work orders"; "Customers"; "Technicians"; "Parts"; "Documents"]

Function run($c : Object) : Collection
	var $out : Collection:=[]
	var $e : 4D.Entity
	var $sel : 4D.EntitySelection
	var $like; $scope : Text
	var $f : cs.Fmt:=cs.Fmt.me
	$scope:=$c.scope="" ? "Everything" : $c.scope
	$like:="@"+String($c.text)+"@"
	If (($scope="Everything") || ($scope="Sites"))
		$sel:=ds.Site.query("name = :1 or code = :1 or city = :1 or customer.name = :1"; $like)
		If (String($c.status)#"")
			$sel:=$sel.query("status = :1"; $c.status)
		End if
		For each ($e; $sel.orderBy("name"))
			If ($e.dcKWp>=Num($c.minKWp))
				$out.push({kind: "Site"; ID: $e.ID; siteID: $e.ID; ref: $e.code; title: $e.name; detail: $e.city+" · "+$f.num($e.dcKWp)+" kWp · "+$e.customer.name; status: $e.status; date: $f.iso($e.commissionedOn)})
			End if
		End for each
	End if
	If (($scope="Everything") || ($scope="Inverters"))
		$sel:=ds.Inverter.query("serial = :1 or label = :1 or inverterModel.model = :1 or site.name = :1"; $like)
		This._filter($sel; $c; "installedOn"; $out; "Inverter")
	End if
	If (($scope="Everything") || ($scope="Faults"))
		$sel:=ds.Fault.query("number = :1 or title = :1 or code = :1 or site.name = :1 or rootCause = :1"; $like)
		If (String($c.severity)#"")
			$sel:=$sel.query("severity = :1"; $c.severity)
		End if
		This._filter($sel; $c; "detectedOn"; $out; "Fault")
	End if
	If (($scope="Everything") || ($scope="Work orders"))
		$sel:=ds.WorkOrder.query("number = :1 or title = :1 or notes = :1 or site.name = :1 or technician.name = :1"; $like)
		This._filter($sel; $c; "scheduledOn"; $out; "Work order")
	End if
	If (($scope="Everything") || ($scope="Customers"))
		For each ($e; ds.Customer.query("name = :1 or code = :1 or city = :1 or contactName = :1"; $like).orderBy("name"))
			$out.push({kind: "Customer"; ID: $e.ID; siteID: $e.sites.length>0 ? $e.sites.first().ID : 0; ref: $e.code; title: $e.name; detail: $e.segment+" · "+String($e.sites.length)+" site(s) · "+$e.city; status: ""; date: ""})
		End for each
	End if
	If (($scope="Everything") || ($scope="Technicians"))
		For each ($e; ds.Technician.query("name = :1 or skills = :1 or city = :1"; $like).orderBy("name"))
			$out.push({kind: "Technician"; ID: $e.ID; siteID: 0; ref: $e.code; title: $e.name; detail: $e.skills+" · "+$e.city; status: $e.active ? "active" : "inactive"; date: ""})
		End for each
	End if
	If (($scope="Everything") || ($scope="Parts"))
		For each ($e; ds.Part.query("name = :1 or sku = :1"; $like).orderBy("name"))
			$out.push({kind: "Part"; ID: $e.ID; siteID: 0; ref: $e.sku; title: $e.name; detail: String($e.stockQty)+" in stock · reorder at "+String($e.reorderLevel)+" · "+$f.money($e.unitCost); status: $e.stockQty<=$e.reorderLevel ? "low stock" : "ok"; date: ""})
		End for each
	End if
	If (($scope="Everything") || ($scope="Documents"))
		For each ($e; ds.IssuedDocument.query("number = :1 or title = :1"; $like).orderBy("issuedOn desc"))
			$out.push({kind: "Document"; ID: $e.ID; siteID: $e.siteID; ref: $e.number; title: $e.title; detail: $e.kind+" · v"+String($e.version); status: "issued"; date: $f.iso($e.issuedOn)})
		End for each
	End if
	return $out

Function _filter($sel : 4D.EntitySelection; $c : Object; $dateField : Text; $out : Collection; $kind : Text)
	var $e : 4D.Entity
	var $f : cs.Fmt:=cs.Fmt.me
	If (String($c.status)#"")
		$sel:=$sel.query("status = :1"; $c.status)
	End if
	If (Num($c.siteID)#0)
		$sel:=$sel.query("siteID = :1"; $c.siteID)
	End if
	If ((Value type($c.from)=Is date) && ($c.from#!00-00-00!))
		$sel:=$sel.query($dateField+" >= :1"; $c.from)
	End if
	If ((Value type($c.to)=Is date) && ($c.to#!00-00-00!))
		$sel:=$sel.query($dateField+" <= :1"; $c.to)
	End if
	For each ($e; $sel.orderBy($dateField+" desc"))
		Case of
			: ($kind="Inverter")
				$out.push({kind: $kind; ID: $e.ID; siteID: $e.siteID; ref: $e.serial; title: $e.site.name+" "+$e.label; detail: $e.inverterModel.maker+" "+$e.inverterModel.model; status: $e.status; date: $f.iso($e.installedOn)})
			: ($kind="Fault")
				$out.push({kind: $kind; ID: $e.ID; siteID: $e.siteID; ref: $e.number; title: $e.title; detail: $e.site.name+" · "+$e.severity; status: $e.status; date: $f.iso($e.detectedOn)})
			: ($kind="Work order")
				$out.push({kind: $kind; ID: $e.ID; siteID: $e.siteID; ref: $e.number; title: $e.title; detail: $e.site.name+(($e.technician#Null) ? (" · "+$e.technician.name) : ""); status: $e.status; date: $e.scheduledOn=!00-00-00! ? "" : $f.iso($e.scheduledOn)})
		End case
	End for each

Function csv($rows : Collection) : Text
	var $lines : Collection
	var $r : Object
	$lines:=["kind,reference,title,detail,status,date"]
	For each ($r; $rows)
		$lines.push([$r.kind; $r.ref; $r.title; $r.detail; $r.status; $r.date].map(Formula("\""+Replace string(String($1.value); "\""; "\"\"")+"\"")).join(","))
	End for each
	return $lines.join("\n")+"\n"
