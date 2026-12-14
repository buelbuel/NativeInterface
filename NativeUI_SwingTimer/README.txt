NativeUI SwingTimer 2.1.1 | WoW Forever 16001
Requires NativeUI. See NativeUI/INSTALL.txt for upgrades.

Enable Blizzard's swing timer. Under Settings > AddOns > NativeUI > Swing Timer
choose the presentation, appearance and direction for the current layout.

In Edit Mode, select Swing timers to move and size all three presentations.
They share the saved group position and width. Separate bars now uses that
position too. Blizzard's original weapon positions and sizes are untouched.

Separate bars gives each weapon a track. Combined stack packs the rows
inside one surround. Single track divides one bar into equal sections for
the visible weapons. MH, OH and R identify main hand, off hand and ranged.
The old marker style now uses its saved thickness for a thin horizontal fill.
Text sets a minimum height of 22 including the frame.

Choose Separate bars and check Swing Timer in Edit Mode to access Blizzard's
individual handles for visibility, title, countdown and opacity. Use these
handles to re-enable a hidden timer. Only eligible weapons appear in the
group. Idle Edit Mode samples are illustrative. Blizzard supplies progress,
range and countdowns. For restricted progress, Remaining fills right to left
without doing arithmetic on the value.

In the source checkout, run bash tests/check.sh from the repository root.
