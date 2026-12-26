// Lays a snapshot out on A4 with the Doc_* print forms and writes a PDF.
Class constructor()

Function height($b : Object) : Integer
	Case of
		: ($b.t="h")
			return 30
		: ($b.t="kpi")
			return 62
		: ($b.t="chart")
			return 190
		: ($b.t="text")
			return 38
		: ($b.t="sign")
			return 70
		: ($b.t="head")
			return 22
		Else
			return 17
	End case

Function formData($b : Object) : Object
	var $d : Object:={}
	var $i : Integer
	Case of
		: (($b.t="row") || ($b.t="head"))
			For ($i; 0; 5)
				$d["c"+String($i)]:=$b.cols[$i]
			End for
		: ($b.t="kpi")
			For ($i; 0; 3)
				$d["l"+String($i)]:=$b.items[$i].label
				$d["v"+String($i)]:=$b.items[$i].value
			End for
		: ($b.t="chart")
			$d.pic:=cs.Charts.new(cs.DocumentService.me.ink()).picture($b.svg)
		Else
			$d:=OB Copy($b)
	End case
	return $d

Function formName($b : Object) : Text
	var $map : Object:={h: "Doc_H"; kpi: "Doc_KPI"; chart: "Doc_Chart"; text: "Doc_Text"; sign: "Doc_Sign"; head: "Doc_Head"; row: "Doc_Row"; kv: "Doc_KV"}
	return $map[$b.t]

// Splits blocks into pages, repeating table headings.
Function paginate($blocks : Collection; $room : Integer) : Collection
	var $pages : Collection:=[]
	var $page : Collection:=[]
	var $used; $h; $need; $i : Integer
	var $b; $head : Object
	For ($i; 0; $blocks.length-1)
		$b:=$blocks[$i]
		$h:=This.height($b)
		$need:=$h
		// keep a section title with what follows it
		If (($b.t="h") && ($i<($blocks.length-1)))
			$need:=$h+This.height($blocks[($i+1)])+17
		End if
		If (($used+$need)>$room) && ($page.length>0)
			$pages.push($page)
			$page:=[]
			$used:=0
			If (($b.t="row") && ($head#Null))
				$page.push($head)
				$used:=This.height($head)
			End if
		End if
		If ($b.t="head")
			$head:=$b
		End if
		$page.push($b)
		$used+=$h
	End for
	$pages.push($page)
	return $pages

Function render($doc : 4D.Entity; $file : 4D.File) : Object
	var $pages; $page : Collection
	var $b; $snap; $head; $foot : Object
	var $n; $used; $printed : Integer
	var $headerH:=96
	var $footerH:=28
	var $bodyH:=640
	var $f : cs.Fmt:=cs.Fmt.me
	$snap:=$doc.snapshot
	$file.parent.create()
	If ($file.exists)
		$file.delete()
	End if
	SET PRINT OPTION(Paper option; "A4")
	SET PRINT OPTION(Destination option; 3; $file.platformPath)
	OPEN PRINTING JOB
	If (OK=0)
		return {success: False; message: "Printing could not be started."}
	End if
	$pages:=This.paginate($snap.blocks; $bodyH)
	$head:={title: $snap.title; subtitle: $snap.subtitle; party: "Prepared for "+$snap.party; number: $doc.number+"  ·  version "+String($doc.version); issued: "Issued "+$f.day($doc.issuedOn)}
	For ($n; 0; $pages.length-1)
		$page:=$pages[$n]
		$printed:=Print form("Doc_Header"; $head; Form detail)
		$used:=0
		For each ($b; $page)
			$printed:=Print form(This.formName($b); This.formData($b); Form detail)
			$used+=This.height($b)
		End for each
		If ($used<$bodyH)
			$printed:=Print form("Doc_Spacer"; {}; 0; $bodyH-$used)
		End if
		$foot:={left: "HelioGrid · renewable energy asset management · synthetic demonstration data"; right: "Page "+String($n+1)+" of "+String($pages.length)}
		$printed:=Print form("Doc_Footer"; $foot; Form detail)
		If ($n<($pages.length-1))
			PAGE BREAK(>)
		End if
	End for
	CLOSE PRINTING JOB
	return {success: $file.exists; pages: $pages.length; path: $file.platformPath; message: $file.exists ? ("Saved "+$file.fullName) : "The PDF was not written."}
