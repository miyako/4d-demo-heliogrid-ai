// All behaviour lives in cs.ScheduleDialog; this form method only forwards events.
If (FORM Event.code=On Load)
	Form.ctl:=cs.ScheduleDialog.new()
End if
Form.ctl.handle(FORM Event)
