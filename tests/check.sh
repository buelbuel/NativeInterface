#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
LUA=${LUA:-lua}
git ls-files -z '*.lua' | xargs -0 -n1 "${LUAC:-luac}" -p
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
echo 'NativeUnitFramesDB = {layouts={Raid={player={width=222,x=-61}}}}' > "$tmp/NativeUnitFrames.lua"
echo 'NativeSquareMinimapDB = {hideCompartment=true}' > "$tmp/NativeSquareMinimap.lua"
echo 'NativeSwingTimerDB = {layouts={Raid={layout="rail"}}}' > "$tmp/NativeSwingTimer.lua"
python3 NativeUI/migrate.py "$tmp"
if python3 NativeUI/migrate.py "$tmp" 2>/dev/null; then exit 1; fi
"$LUA" tests/migration.lua "$tmp/NativeUI.lua"
python3 scripts/package.py
