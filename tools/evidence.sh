#!/bin/sh
# GUI acceptance in the real 4D application: fresh data file, scripted walk-through with
# screenshots, quit, reopen and verify persistence. Needs a logged-in macOS session.
set -e
cd "$(dirname "$0")/.."
FOURD="${FOURD:-/Applications/4D 21.3 LTS (100719)/4D.app/Contents/MacOS/4D}"
rm -rf validation-out/gui; mkdir -p validation-out/gui/Data
for mode in evidence verify; do
	timeout 280 "$FOURD" --project="$PWD/Project/HelioGrid.4DProject" --data="$PWD/validation-out/gui/Data/gui.4DD" --create-data --user-param="$mode" 2>&1 | grep -v IndexManager || true
done
cat validation-out/gui/gui-results.txt validation-out/gui/gui-reopen.txt
