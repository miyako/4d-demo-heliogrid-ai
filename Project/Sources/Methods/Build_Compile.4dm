//%attributes = {"invisible":true}
// Whole-project compile check (tools/test.sh). Writes validation-out/compile.json.
MESSAGES OFF
var $r : Object:=Compile project({targets: ["arm64_macOS_lib"; "x86_64_generic"]})
Folder("/PACKAGE/validation-out").create()
Folder("/PACKAGE/validation-out").file("compile.json").setText(JSON Stringify($r; *))
LOG EVENT(Into system standard outputs; "compile success="+String($r.success)+" diagnostics="+String($r.errors.length)+"\n")
QUIT 4D
