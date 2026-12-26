// New installation, located with a real geocoding request.
Function handle($e : Object)
	Case of
		: ($e.code=On Timer)
			SET TIMER(0)
			cs.Evidence.me.dialogStep(This)
		: ($e.code=On Load)
			If (Bool(Form.probe))
				SET TIMER(45)
			End if
			var $customers : 4D.EntitySelection:=ds.Customer.all().orderBy("name")
			Form.custIDs:=$customers.toCollection("ID").extract("ID")
			Form.dd_cust:={values: $customers.toCollection("name").extract("name"); index: 0}
			Form.name:=""
			Form.query:=""
			Form.tilt:=30
			Form.hitRows:=[]
			Form.message:="Find the address, pick a match, then OK."
			cs.Theme.new(Storage.ui.family; Storage.ui.appearance; Storage.ui.accent).apply()
		: (($e.objectName="btnFind") && ($e.code=On Clicked))
			This.find()
		: (($e.objectName="btnOK") && ($e.code=On Clicked))
			This.submit()
	End case

Function find()
	var $r : Object:=cs.GeoAPI.new().search(Form.query)
	Form.hitRows:=$r.results.map(Formula({label: $1.value.label; lat: String(Round($1.value.latitude; 4)); lon: String(Round($1.value.longitude; 4)); hit: $1.value}))
	Form.hitItem:=Null
	Form.message:=$r.message

Function submit()
	var $hit : Object:=Form.hitItem#Null ? Form.hitItem.hit : (Form.hitRows.length>0 ? Form.hitRows[0].hit : Null)
	var $r : Object
	If (($hit=Null) || (Length(Form.name)<3))
		Form.message:="A name (3+ characters) and a located address are required."
		return 
	End if
	$r:=cs.Db.me.atomic(This; This._create; [$hit])
	If ($r.success)
		Form.siteID:=$r.siteID
		ACCEPT
	Else
		Form.message:=$r.message
	End if

Function _create($hit : Object) : Object
	var $s : 4D.Entity
	cs.Db.me.require(ds.Site.query("name = :1"; Form.name).length=0; "A site with that name already exists.")
	$s:=ds.Site.new()
	$s.name:=Form.name
	$s.code:=cs.Db.me.nextNumber("site"; "NEW")
	$s.customerID:=Form.custIDs[Form.dd_cust.index]
	$s.address:=$hit.label
	$s.city:=Split string($hit.label; ",")[0]
	$s.country:=Split string($hit.label; ","; sk trim spaces).last()
	$s.latitude:=$hit.latitude
	$s.longitude:=$hit.longitude
	$s.tilt:=Form.tilt
	$s.designPR:=82
	$s.status:="planned"
	$s.commissionedOn:=cs.Fmt.me.asOf()
	$s.geoSource:=$hit.source
	$s.geocodedAt:=Timestamp
	cs.Db.me.save($s)
	cs.Db.me.audit("Site"; $s.ID; "create"; ""; "planned"; $s.name)
	return {siteID: $s.ID}
