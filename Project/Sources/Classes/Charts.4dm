// SVG charts, map and planner board. Element ids drive drill-down.
property c : Object
property f : cs.Fmt

Class constructor($colors : Object)
	This.c:=$colors
	This.f:=cs.Fmt.me

Function picture($svg : Text) : Picture
	var $pic : Picture
	var $blob : Blob
	TEXT TO BLOB($svg; $blob; UTF8 text without length)
	BLOB TO PICTURE($blob; $pic; ".svg")
	return $pic

Function open($w : Integer; $h : Integer) : Text
	return "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\""+String($w)+"\" height=\""+String($h)+"\" viewBox=\"0 0 "+String($w)+" "+String($h)+"\" font-family=\"Helvetica Neue, Helvetica, Arial\">"

Function rect($x : Real; $y : Real; $w : Real; $h : Real; $fill : Text; $extra : Text) : Text
	return "<rect x=\""+This.f.n($x)+"\" y=\""+This.f.n($y)+"\" width=\""+This.f.n($w)+"\" height=\""+This.f.n($h)+"\" fill=\""+$fill+"\" "+$extra+"/>"

Function label($x : Real; $y : Real; $text : Text; $size : Integer; $fill : Text; $extra : Text) : Text
	return "<text x=\""+This.f.n($x)+"\" y=\""+This.f.n($y)+"\" font-size=\""+String($size)+"\" fill=\""+$fill+"\" "+$extra+">"+This.f.xml($text)+"</text>"

// Smallest "round" axis top that splits cleanly into three steps.
Function niceMax($v : Real) : Real
	var $unit; $m : Real
	$unit:=1
	While (($unit*10)<=($v/3))
		$unit:=$unit*10
	End while
	For each ($m; [1; 2; 2.5; 3; 4; 5; 6; 8; 10])
		If (($m*$unit*3)>=$v)
			return $m*$unit*3
		End if
	End for each
	return $unit*60

// Actual production bars against the expected line. $series: {day; date; actual; expected}
Function production($series : Collection; $w : Integer; $h : Integer) : Text
	var $s; $path : Text
	var $max; $bw; $x; $y; $plot : Real
	var $i : Integer
	var $d : Object
	$s:=This.open($w; $h)
	If ($series.length=0)
		return $s+This.label(12; 30; "No production recorded for this period."; 12; This.c.muted; "")+"</svg>"
	End if
	$max:=$series.max("expected")
	$max:=$series.max("actual")>$max ? $series.max("actual") : $max
	$max:=This.niceMax($max<=0 ? 3 : $max)
	$plot:=$h-40
	$bw:=($w-60)/$series.length
	For ($i; 0; 3)
		$y:=8+($plot*$i/3)
		$s+="<line x1=\"52\" x2=\""+String($w)+"\" y1=\""+This.f.n($y)+"\" y2=\""+This.f.n($y)+"\" stroke=\""+This.c.line+"\"/>"
		$s+=This.label(48; $y+4; (($max>=10000) ? (String(Round(($max*(3-$i)/3)/1000; 1))+" MWh") : (This.f.num($max*(3-$i)/3)+" kWh")); 9; This.c.muted; "text-anchor=\"end\"")
	End for
	For ($i; 0; $series.length-1)
		$d:=$series[$i]
		$x:=56+($i*$bw)
		$y:=8+$plot-($plot*$d.actual/$max)
		$s+=This.rect($x; $y; $bw*0.7; 8+$plot-$y; This.c.accent; "rx=\"2\" id=\"day-"+$d.day+"\"")
		$path+=(($i=0) ? "M" : " L")+This.f.n($x+($bw*0.35))+" "+This.f.n(8+$plot-($plot*$d.expected/$max))
		If (Mod($i; ($series.length\8)+1)=0)
			$s+=This.label($x; $h-14; This.f.shortDay($d.date); 9; This.c.muted; "")
		End if
	End for
	$s+="<path d=\""+$path+"\" fill=\"none\" stroke=\""+This.c.text+"\" stroke-width=\"1.6\" stroke-dasharray=\"5 3\"/>"
	$s+=This.label($w-8; $h-2; "bars: actual · dashed: expected"; 9; This.c.muted; "text-anchor=\"end\"")
	return $s+"</svg>"

// Horizontal bars. $rows: {id; label; value; text; tone}
Function bars($rows : Collection; $w : Integer; $rowH : Integer; $max : Real; $prefix : Text) : Text
	var $s; $fill : Text
	var $i : Integer
	var $y; $len : Real
	var $r : Object
	$s:=This.open($w; ($rows.length*$rowH)+6)
	$max:=$max<=0 ? 1 : $max
	For ($i; 0; $rows.length-1)
		$r:=$rows[$i]
		$y:=$i*$rowH
		$fill:=$r.tone="bad" ? This.c.bad : ($r.tone="warn" ? This.c.warn : ($r.tone="good" ? This.c.good : This.c.accent))
		$len:=($w-230)*$r.value/$max
		$len:=$len<2 ? 2 : $len
		$s+=This.label(4; $y+($rowH/2)+4; $r.label; 11; This.c.text; "")
		$s+=This.rect(150; $y+4; $w-230; $rowH-9; This.c.line; "rx=\"3\" opacity=\"0.5\"")
		$s+=This.rect(150; $y+4; $len; $rowH-9; $fill; "rx=\"3\"")
		$s+=This.label($w-4; $y+($rowH/2)+4; $r.text; 11; This.c.muted; "text-anchor=\"end\"")
		$s+=This.rect(0; $y; $w; $rowH; "#000000"; "fill-opacity=\"0\" id=\""+$prefix+"-"+String($r.id)+"\"")
	End for
	return $s+"</svg>"

// Schematic Iberian coastline (longitude/latitude pairs), deliberately simplified.
Function coastline() : Collection
	return [[-9.3; 43.0]; [-8.0; 43.7]; [-7.0; 43.55]; [-5.7; 43.57]; [-4.0; 43.45]; [-2.9; 43.4]; [-1.8; 43.38]; [-0.7; 42.85]; [0.7; 42.8]; [1.7; 42.5]; [3.2; 42.45]; [3.2; 41.9]; [2.2; 41.4]; [1.1; 41.05]; [0.7; 40.7]; [0.1; 40.0]; [-0.3; 39.45]; [0.2; 38.75]; [-0.5; 38.3]; [-0.75; 37.65]; [-1.6; 37.35]; [-2.2; 36.75]; [-3.5; 36.73]; [-4.4; 36.7]; [-5.35; 36.15]; [-5.6; 36.02]; [-6.3; 36.55]; [-6.4; 36.85]; [-7.0; 37.2]; [-7.9; 37.0]; [-9.0; 37.02]; [-8.8; 37.9]; [-8.8; 38.45]; [-9.5; 38.75]; [-9.35; 39.35]; [-8.9; 40.15]; [-8.65; 41.15]; [-8.9; 41.9]; [-8.85; 42.45]; [-9.25; 42.9]]

Function project($lon : Real; $lat : Real; $w : Integer; $h : Integer) : Object
	var $k; $mx; $my : Real
	$mx:=$w/10.6  // 9.8 W .. 3.8 E fitted below
	$mx:=($w-30)/13.2
	$my:=($h-30)/8.2
	$k:=$mx/0.766<$my ? $mx/0.766 : $my  // cos 40°
	return {x: 15+(($lon+9.6)*$k*0.766); y: 15+((43.9-$lat)*$k)}

// $pins: {ID; name; latitude; longitude; kWp; tone}
Function map($pins : Collection; $selected : Integer; $w : Integer; $h : Integer) : Text
	var $s; $path; $fill : Text
	var $pt : Collection
	var $p; $pin : Object
	var $r : Real
	var $i : Integer
	$s:=This.open($w; $h)+This.rect(0; 0; $w; $h; This.c.sea; "rx=\"10\"")
	For each ($i; [-8; -6; -4; -2; 0; 2])
		$p:=This.project($i; 40; $w; $h)
		$s+="<line x1=\""+This.f.n($p.x)+"\" x2=\""+This.f.n($p.x)+"\" y1=\"0\" y2=\""+String($h)+"\" stroke=\""+This.c.line+"\" stroke-dasharray=\"2 6\"/>"
	End for each
	For each ($pt; This.coastline())
		$p:=This.project($pt[0]; $pt[1]; $w; $h)
		$path+=(($path="") ? "M" : " L")+This.f.n($p.x)+" "+This.f.n($p.y)
	End for each
	$s+="<path d=\""+$path+" Z\" fill=\""+This.c.land+"\" stroke=\""+This.c.muted+"\" stroke-width=\"1\"/>"
	For each ($pin; $pins)
		$p:=This.project($pin.longitude; $pin.latitude; $w; $h)
		$fill:=$pin.tone="bad" ? This.c.bad : ($pin.tone="warn" ? This.c.warn : This.c.good)
		$r:=6+(Square root($pin.kWp)/8)
		If ($pin.ID=$selected)
			$s+="<circle cx=\""+This.f.n($p.x)+"\" cy=\""+This.f.n($p.y)+"\" r=\""+This.f.n($r+7)+"\" fill=\"none\" stroke=\""+This.c.accent+"\" stroke-width=\"3\"/>"
		End if
		$s+="<circle cx=\""+This.f.n($p.x)+"\" cy=\""+This.f.n($p.y)+"\" r=\""+This.f.n($r)+"\" fill=\""+$fill+"\" stroke=\""+This.c.card+"\" stroke-width=\"2\" id=\"site-"+String($pin.ID)+"\"/>"
		// put the label on the left when another pin sits close to the right
		var $other : Object
		var $q : Object
		var $left : Boolean:=False
		For each ($other; $pins)
			$q:=This.project($other.longitude; $other.latitude; $w; $h)
			If (($other.ID#$pin.ID) && ($q.x>$p.x) && (($q.x-$p.x)<90) && (Abs($q.y-$p.y)<12))
				$left:=True
			End if
		End for each
		$s+=This.label($left ? ($p.x-$r-4) : ($p.x+$r+4); $p.y+4; $pin.name; 10; This.c.text; $left ? "text-anchor=\"end\"" : "")
	End for each
	$s+=This.label(12; $h-10; "Schematic coastline · dot size = DC capacity · red = critical fault, amber = open fault"; 9; This.c.muted; "")
	return $s+"</svg>"

// Week board: one row per technician, five working days, hours 08-18.
Function board($techs : Collection; $orders : Collection; $monday : Date; $selected : Integer; $w : Integer; $rowH : Integer) : Text
	var $s; $fill; $ring : Text
	var $i; $j; $dayIndex : Integer
	var $colW; $x; $y; $hourW; $left : Real
	var $t; $o : Object
	$left:=130
	$colW:=($w-$left)/5
	$hourW:=$colW/10
	$s:=This.open($w; 30+($techs.length*$rowH))
	For ($j; 0; 4)
		$x:=$left+($j*$colW)
		$s+=This.rect($x+1; 0; $colW-2; 24; This.c.alt; "rx=\"4\"")
		$s+=This.label($x+($colW/2); 16; Substring("MonTueWedThuFri"; ($j*3)+1; 3)+" "+This.f.shortDay($monday+$j); 11; (($monday+$j)=This.f.asOf()) ? This.c.accent : This.c.text; "text-anchor=\"middle\" font-weight=\"bold\"")
		$s+="<line x1=\""+This.f.n($x)+"\" x2=\""+This.f.n($x)+"\" y1=\"26\" y2=\""+String(30+($techs.length*$rowH))+"\" stroke=\""+This.c.line+"\"/>"
	End for
	For ($i; 0; $techs.length-1)
		$t:=$techs[$i]
		$y:=30+($i*$rowH)
		$s+="<line x1=\"0\" x2=\""+String($w)+"\" y1=\""+This.f.n($y)+"\" y2=\""+This.f.n($y)+"\" stroke=\""+This.c.line+"\"/>"
		$s+=This.label(4; $y+($rowH/2); $t.name; 11; This.c.text; "font-weight=\"bold\"")
		$s+=This.label(4; $y+($rowH/2)+14; $t.city; 9; This.c.muted; "")
		For each ($o; $orders.query("technicianID = :1"; $t.ID))
			$dayIndex:=$o.scheduledOn-$monday
			If (($dayIndex>=0) && ($dayIndex<5))
				$x:=$left+($dayIndex*$colW)+(($o.startHour-8)*$hourW)
				$fill:=$o.kind="corrective" ? This.c.bad : ($o.kind="inspection" ? This.c.good : This.c.accent)
				$ring:=$o.ID=$selected ? "stroke=\""+This.c.text+"\" stroke-width=\"3\"" : ""
				$s+=This.rect($x+1; $y+4; ($o.durationHours*$hourW)-2; $rowH-8; $fill; "rx=\"4\" opacity=\""+(($o.status="completed") ? "0.45" : "0.92")+"\" "+$ring)
				$s+=This.label($x+5; $y+18; Substring($o.number; 4); 9; "#FFFFFF"; "font-weight=\"bold\"")
				$s+=This.label($x+5; $y+30; Substring($o.siteCode; 1; 7); 8; "#FFFFFF"; "")
				$s+=This.rect($x+1; $y+4; ($o.durationHours*$hourW)-2; $rowH-8; "#000000"; "fill-opacity=\"0\" id=\"wo-"+String($o.ID)+"\"")
			End if
		End for each
	End for
	return $s+"</svg>"
