// All behaviour lives in cs.FaultDialog; this form method only forwards events.
If (FORM Event.code=On Load)
	Form.ctl:=cs.FaultDialog.new()
End if
Form.ctl.handle(FORM Event)
