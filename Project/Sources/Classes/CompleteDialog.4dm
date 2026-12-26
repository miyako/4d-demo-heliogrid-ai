// Records parts and findings; the whole completion is one transaction.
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
			var $p : 4D.Entity
			Form.what:=$w.number+" · "+$w.title+" — "+$w.site.name
			Form.useRows:=[]
			For each ($p; ds.Part.all().orderBy("name"))
				Form.useRows.push({partID: $p.ID; name: $p.name; stock: $p.stockQty; qty: 0})
			End for each
			Form.notes:=""
			Form.message:=""
			cs.Theme.new(Storage.ui.family; Storage.ui.appearance; Storage.ui.accent).apply()
		: (($e.objectName="btnOK") && ($e.code=On Clicked))
			var $used : Collection:=Form.useRows.query("qty # 0")
			var $r : Object
			$r:=cs.MaintenanceService.me.complete(Form.workOrderID; $used; Form.notes)
			If ($r.success)
				ACCEPT
			Else
				Form.message:=$r.message
			End if
	End case
