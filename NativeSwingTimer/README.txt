NativeSwingTimer 0.5.0 | WoW Forever 16001

Enable Blizzard's swing timer. Under Settings > AddOns > Native Swing Timer
choose the layout, appearance and direction for the current Edit Mode layout.
The previous global layout and appearance seed new profiles.

Separate bars use each weapon's native position, size, scale and opacity.
Use this mode in Blizzard Edit Mode to change individual weapon visibility,
titles and countdowns. The addon never writes those settings.

For either grouped layout, enable Swing Timer in Edit Mode and select the
Swing timers group to drag or resize it. The two modes share a position.
Switching to Separate preserves it and restores the native selections.
Hidden and unequipped weapons are excluded even in the grouped preview.
If all weapons are hidden, use Separate to re-enable one. Idle preview
samples are illustrative. No timers run in the addon.

Combined stack packs visible weapons into lanes. Single track always shows
one track. Main hand (amber), off hand (blue) and ranged (green) occupy
different parts of the marker height so simultaneous swings stay distinct.
Native titles become MH, OH and R on a shared row with optional native times.
Native bevel, compact weapon texture and minimal line change the track.
Single track always uses markers. Direction never changes countdown text. If progress is restricted,
Remaining fills right to left to preserve marker direction without arithmetic.

Installation: replace the old folder under _forever_/Interface/AddOns.
Includes namespaced LibEditMode v20 with license. No NativeUI core required.
Run lua tests/run.lua offline or sh tests/forever.sh with curl and sha256sum
to exercise pinned Forever mixins. See the repository README for live checks.
