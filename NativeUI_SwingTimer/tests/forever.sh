#!/bin/sh
# Run from NativeSwingTimer. Only execute the reviewed Forever revision.
set -eu
src=https://raw.githubusercontent.com/Gethe/wow-ui-source/733304ddcbc8d5253be566457fd2e95f59985d76/Interface/AddOns
dir=$(mktemp -d)
curl --retry 2 -fsSL "$src/Blizzard_SwingTimer/Blizzard_SwingTimer.lua" -o "$dir/swing.lua"
curl --retry 2 -fsSL "$src/Blizzard_EditMode/Shared/EditModeSystemTemplates.lua" -o "$dir/edit.lua"
sha256sum -c <<EOF
11afc96a76aecc6936b5a5d2c6291d7db0454cdb7275dca492e7d20d9f49966f  $dir/swing.lua
42ed9651df45ec43c2ec6f3a461ad30c366d1959571de77e9b277d87460a6736  $dir/edit.lua
EOF
"${LUA:-lua}" tests/run.lua "$dir/swing.lua" "$dir/edit.lua"
