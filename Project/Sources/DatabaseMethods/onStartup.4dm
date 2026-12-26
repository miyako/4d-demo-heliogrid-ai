// Seed once on an empty data file (never on existing data), then open the application.
// --user-param "evidence" or "verify" runs the self-driving GUI acceptance (tools/evidence.sh).
var $mode : Text
var $unused : Real
$unused:=Get database parameter(User param value; $mode)
If (($mode="evidence") || ($mode="verify"))
	Use (Storage)
		Storage.paths:=New shared object("prefs"; "/PACKAGE/validation-out/gui/preferences.json"; "exports"; "/PACKAGE/validation-out/gui/exports"; "mode"; $mode)
	End use
End if
If (cs.SeedData.new().ensure())
	App_Open
End if
