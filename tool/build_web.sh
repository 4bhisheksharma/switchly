#!/usr/bin/env bash
# Builds the landing page into build/web. Needs jq.
# usage: tool/build_web.sh [base path], such as /switchly/ (the default) or /
set -euo pipefail
cd "$(dirname "$0")/.."

flutter build web --release --no-wasm-dry-run --base-href "${1:-/switchly/}"

# A browser downloads every font in the manifest before the page appears. The page only uses the
# rounded icons, so the other two styles (19 MB) are left out, and so is the app's sound engine.
assets=build/web/assets
manifest=$assets/FontManifest.json
jq 'map(select(.family | test("MaterialSymbols(Outlined|Sharp)$") | not))' "$manifest" > "$manifest.tmp"
mv "$manifest.tmp" "$manifest"
rm -f "$assets"/packages/material_symbols_icons/lib/fonts/MaterialSymbols{Outlined,Sharp}.ttf
rm -rf "$assets/packages/flutter_soloud"
