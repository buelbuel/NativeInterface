NativeSwingTimer 0.2.0 — WoW Forever, Interface 16001

A visual skin for Blizzard's main-hand, off-hand and ranged swing timer bars.
It gives the existing bars a dark background, a thin bronze border, muted weapon-specific fills, and a narrow progress marker. No duplicate timer is created.

Enable the timer through Blizzard's Swing Timer option. Use native Edit Mode for positioning, per-bar visibility, width, height, scale, opacity, title and time display. Weapon detection, progress, combat visibility and native range dimming/red text still come from Blizzard. This addon never changes the timer's settings.

The old /nst commands and saved position are no longer used. Install the NativeSwingTimer directory, including Border.tga, in the client's Interface/AddOns directory.

From the NativeSwingTimer source directory, run `lua tests/run.lua` for the standalone fixture. It checks in-place styling, late initialization, and preservation of native timer and display state. It does not render the UI or test combat in the client.

Source: Gethe/wow-ui-source forever, commit 733304ddcbc8d5253be566457fd2e95f59985d76 (1.60.1 build 71346); Blizzard_SwingTimer Lua/XML and EditModeSwingTimerSystemMixin.
