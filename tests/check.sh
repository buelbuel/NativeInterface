#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
LUA=${LUA:-lua}
export LUA
git ls-files -z '*.lua' | xargs -0 -n1 "${LUAC:-luac}" -p
"$LUA" tests/suite.lua
tmp=$(mktemp -d)
echo 'NativeUnitFramesDB = {layouts={Raid={player={width=222,x=-61}}}}' > "$tmp/NativeUnitFrames.lua"
echo 'NativeSquareMinimapDB = {hideCompartment=true}' > "$tmp/NativeSquareMinimap.lua"
echo 'NativeSwingTimerDB = {layouts={Raid={layout="rail"}}}' > "$tmp/NativeSwingTimer.lua"
python3 NativeUI/migrate.py "$tmp"
if python3 NativeUI/migrate.py "$tmp" 2>/dev/null; then exit 1; fi
"$LUA" tests/suite.lua "$tmp/NativeUI.lua"
"$LUA" NativeUI_UnitFrames/tests/run.lua
"$LUA" NativeUI_DamageMeter/tests/test_skin.lua
(cd NativeUI_Minimap && "$LUA" tests/run.lua)
(cd NativeUI_SwingTimer && "$LUA" tests/run.lua && sh tests/forever.sh)
python3 scripts/package.py
