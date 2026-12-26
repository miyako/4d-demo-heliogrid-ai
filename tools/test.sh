#!/bin/sh
# Compile the project, then run the acceptance suite on a brand-new scratch data file.
# Usage: tools/test.sh   (override the runtime with FOURD=/path/to/4D)
set -e
cd "$(dirname "$0")/.."
# Full 4D (not tool4d): tool4d does not rasterise SVG, so PDF charts would print blank.
FOURD="${FOURD:-/Applications/4D 21.3 LTS (100719)/4D.app/Contents/MacOS/4D}"
PROJECT="$PWD/Project/HelioGrid.4DProject"
rm -rf validation-out
timeout 300 "$FOURD" --headless --project="$PROJECT" --dataless --skip-onstartup --startup-method=Build_Compile 2>&1 | grep -v IndexManager || true
grep -q '"success": *true' validation-out/compile.json || { echo "FAIL: compile errors, see validation-out/compile.json"; exit 1; }
timeout 300 "$FOURD" --headless --project="$PROJECT" --data="$PWD/validation-out/scratch/Data/test.4DD" --create-data --skip-onstartup --startup-method=Test_Run 2>&1 | grep -v IndexManager || true
grep -q '^TOTAL .* failed 0$' validation-out/test-results.txt
echo "OK: compile and tests passed"
