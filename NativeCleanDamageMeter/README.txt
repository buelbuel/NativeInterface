NativeCleanDamageMeter 0.2.0 (Forever interface 16001)
Restyles Blizzard's native damage meter session windows, breakdown source
windows, and entry rows: a compact matte header, flat dark body with 1px bronze
framing that collapses cleanly when minimized, compact 14x14 resize handles,
and flat bar rows without heavy shadow-edge chrome. Blizzard remains in charge
of C_DamageMeter combat data (including combat secret values), opacity, row
spacing/styles, dropdowns, session timer, minimization, sizing, and Edit Mode.
No settings, combat parser, or dependencies. Enable Blizzard's damage meter in
Options > Advanced Options.

Run `lua NativeCleanDamageMeter/tests/test_skin.lua` from the repository root
for offline regression checks. Live client visual and Edit Mode testing is
still required.
