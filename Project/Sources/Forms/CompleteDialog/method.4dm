// All behaviour lives in cs.CompleteDialog; this form method only forwards events.
If (FORM Event.code=On Load)
	Form.ctl:=cs.CompleteDialog.new()
End if
Form.ctl.handle(FORM Event)
