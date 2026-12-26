//%attributes = {"invisible":true}
// Headless entry point (tools/test.sh). Writes validation-out/test-results.json.
var $results; $failed : Collection
var $out : 4D.Folder
var $lines : Collection
var $r : Object
ON ERR CALL("Test_Error"; ek errors from components)
$out:=Folder("/PACKAGE/validation-out")
$out.create()
If (cs.SeedData.new().ensure())
	$results:=cs.TestSuite.new().all()
	$failed:=$results.query("ok = false")
	$lines:=[]
	For each ($r; $results)
		$lines.push(($r.ok ? "PASS " : "FAIL ")+$r.section+" · "+$r.name+(($r.detail#"") ? (" ["+$r.detail+"]") : ""))
	End for each
	$lines.push("TOTAL "+String($results.length)+" passed "+String($results.length-$failed.length)+" failed "+String($failed.length))
	$out.file("test-results.txt").setText($lines.join("\n")+"\n")
	LOG EVENT(Into system standard outputs; $lines.join("\n")+"\n")
End if
QUIT 4D
