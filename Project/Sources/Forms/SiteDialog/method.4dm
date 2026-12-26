// All behaviour lives in cs.SiteDialog; this form method only forwards events.
If (FORM Event.code=On Load)
	Form.ctl:=cs.SiteDialog.new()
End if
Form.ctl.handle(FORM Event)
