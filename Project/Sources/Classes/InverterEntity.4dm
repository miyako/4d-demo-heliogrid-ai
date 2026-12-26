Class extends Entity

Function get dcKWp() : Real
	var $s : 4D.Entity
	var $w : Real
	For each ($s; This.panelStrings)
		$w+=$s.panelCount*$s.panelModel.wp
	End for each
	return $w/1000
