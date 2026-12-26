// Persistence helpers: atomic work units, checked saves, numbering and audit.
shared singleton Class constructor()

// Runs $work (a class function of $owner) inside a transaction.
// Any thrown error or failed save rolls everything back.
Function atomic($owner : Object; $work : 4D.Function; $args : Collection) : Object
	var $r : Object
	ds.startTransaction()
	Try
		$r:=$work.apply($owner; $args)
		$r.success:=True
		ds.validateTransaction()
	Catch
		ds.cancelTransaction()
		$r:={success: False; message: Last errors[0].message}
	End try
	return $r

Function fail($message : Text)
	throw({errCode: 1001; message: $message})

Function require($condition : Boolean; $message : Text)
	If (Not($condition))
		This.fail($message)
	End if

Function save($e : 4D.Entity)
	var $status : Object
	$status:=$e.save()
	If (Not($status.success))
		This.fail("Save refused on "+$e.getDataClass().getInfo().name+": "+String($status.statusText))
	End if

Function nextNumber($name : Text; $prefix : Text) : Text
	var $c : 4D.Entity
	$c:=ds.Counter.query("name = :1"; $name).first()
	If ($c=Null)
		$c:=ds.Counter.new()
		$c.name:=$name
		$c.current:=0
	End if
	$c.current:=$c.current+1
	This.save($c)
	return $prefix+"-"+String($c.current; "0000")

Function audit($entity : Text; $id : Integer; $action : Text; $from : Text; $to : Text; $detail : Text)
	var $a : 4D.Entity
	$a:=ds.AuditEntry.new()
	$a.atTime:=cs.Fmt.me.iso(cs.Fmt.me.asOf())+" "+String(Current time; HH MM SS)
	$a.entity:=$entity
	$a.entityID:=$id
	$a.action:=$action
	$a.fromState:=$from
	$a.toState:=$to
	$a.detail:=$detail
	This.save($a)
