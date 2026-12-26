Class extends Entity

// DC peak capacity, always derived from the string configuration.
Function get dcKWp() : Real
	var $inv : 4D.Entity
	var $total : Real
	For each ($inv; This.inverters)
		$total+=$inv.dcKWp
	End for each
	return $total

Function get acKW() : Real
	var $inv : 4D.Entity
	var $total : Real
	For each ($inv; This.inverters)
		$total+=$inv.inverterModel.ratedKW
	End for each
	return $total

Function get panelCount() : Integer
	var $inv : 4D.Entity
	var $total : Integer
	For each ($inv; This.inverters)
		$total+=$inv.panelStrings.sum("panelCount")
	End for each
	return $total

Function get openFaults() : Integer
	return This.faults.query("status in :1"; ["open"; "acknowledged"; "assigned"]).length

Function get activeContract() : cs.ContractEntity
	return This.contracts.query("status = :1"; "active").first()
