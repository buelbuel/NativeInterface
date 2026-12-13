NativeSwingTimer (Forever interface 16001)

Thin countdown bars for main hand (gold), off hand (blue), and ranged (green). They use the durations reported by PLAYER_SWING and are hidden when idle. The 30 Hz display update runs only while a countdown is active.

Weapon-slot changes restart running bars using readable equipped speeds, following Blizzard's timer. If the off-hand or ranged weapon becomes unavailable, its bar clears. A speed change alone does not provide updated time remaining, so it does not rescale a running bar; the next PLAYER_SWING supplies its new duration. Restricted attack speeds are not used, and unreadable swing payloads are ignored.

Stopping melee auto-attack or ranged auto-repeat clears the corresponding bars when the client emits PLAYER_LEAVE_COMBAT or STOP_AUTOREPEAT_SPELL. No separate swing pause, reset, or cancel event was found in the Forever swing API. The addon does not infer resets from spells, target changes, range, or the combat log; actual attacks can be delayed beyond the displayed countdown.

/nst unlock shows a static, draggable preview; /nst lock exits it; /nst reset restores the default position. Only the position is saved. For native Edit Mode support, use Blizzard's own bars instead; no public registration API for these custom bars was found. If using the addon, disable Blizzard's timer in Options > Advanced Options > Swing Timer to avoid duplicate bars.

Install in _forever_/Interface/AddOns/. The source checkout includes mocked tests: run `lua tests/run.lua` from its NativeSwingTimer directory. Tests are not included in the install ZIP. Not tested in a live client.

Source checked: Gethe/wow-ui-source, forever commit 733304ddcbc8d5253be566457fd2e95f59985d76 (1.60.1 build 71346).
https://github.com/Gethe/wow-ui-source/tree/733304ddcbc8d5253be566457fd2e95f59985d76/Interface/AddOns
