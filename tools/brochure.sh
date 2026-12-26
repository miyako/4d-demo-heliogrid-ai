#!/bin/sh
# Build the site and print /brochure to PDF with headless Chrome, then rebuild so the PDF is served.
set -e
cd "$(dirname "$0")/../site"
CHROME="${CHROME:-/Applications/Google Chrome.app/Contents/MacOS/Google Chrome}"
npm run build
npx astro preview --background --port 4329 >/dev/null
trap 'npx astro preview stop >/dev/null 2>&1 || true' EXIT
sleep 4
"$CHROME" --headless --disable-gpu --no-pdf-header-footer --virtual-time-budget=10000 \
	--print-to-pdf="$PWD/public/HelioGrid-brochure.pdf" http://localhost:4329/4d-demo-heliogrid-ai/brochure/
npm run build
