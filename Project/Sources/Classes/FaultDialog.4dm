// Controller of the "Report a fault" dialog. Stays open until the service accepts.
Function handle($e : Object)
	Case of
		: ($e.code=On Timer)
			SET TIMER(0)
			cs.Evidence.me.dialogStep(This)
		: ($e.code=On Load)
			If (Bool(Form.probe))
				SET TIMER(45)
			End if
			var $sites : 4D.EntitySelection:=ds.Site.all().orderBy("name")
			var $codes : Collection:=cs.FaultService.me.catalogue()
			Form.siteIDs:=$sites.toCollection("ID").extract("ID")
			Form.dd_site:={values: $sites.toCollection("name").extract("name"); index: 0}
			var $i : Integer:=Form.siteIDs.indexOf(Num(Form.siteID))
			Form.dd_site.index:=$i<0 ? 0 : $i
			Form.dd_code:={values: $codes.extract("title"); index: 0}
			Form.date:=cs.Fmt.me.asOf()
			Form.hour:=9
			Form.message:=""
			This.loadInverters()
			cs.Theme.new(Storage.ui.family; Storage.ui.appearance; Storage.ui.accent).apply()
		: (($e.objectName="dd_site") && ($e.code=On Data Change))
			This.loadInverters()
		: (($e.objectName="btnOK") && ($e.code=On Clicked))
			This.submit()
	End case

Function loadInverters()
	var $invs : 4D.EntitySelection:=ds.Inverter.query("siteID = :1"; Form.siteIDs[Form.dd_site.index]).orderBy("label")
	Form.invIDs:=[0].concat($invs.toCollection("ID").extract("ID"))
	Form.dd_inv:={values: ["Whole site"].concat($invs.toCollection("label").extract("label")); index: $invs.length>0 ? 1 : 0}

Function submit()
	var $code : Text:=cs.FaultService.me.catalogue()[Form.dd_code.index].code
	var $r : Object
	$r:=cs.FaultService.me.report(Form.siteIDs[Form.dd_site.index]; Form.invIDs[Form.dd_inv.index]; $code; Form.date; Form.hour; "operator")
	If ($r.success)
		Form.result:=$r
		ACCEPT
	Else
		Form.message:=$r.message
	End if
