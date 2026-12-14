NativeUI SwingTimer 2.1.1 (native-positioning branch) | WoW Forever 16001
Requires NativeUI. See NativeUI/INSTALL.txt for upgrades.

Enable Blizzard's swing timer. Under Settings > AddOns > NativeUI > Swing Timer
choose the presentation, appearance and direction for the current layout.
In Blizzard Edit Mode, select a native weapon timer for native controls plus
NativeUI presentation options (including spacing and thin fill height).
No independent drag handle, width, height, scale or position settings.

Separate uses each native weapon timer's actual position, dimensions and
effective scale. Combined stack and Single track use Main Hand's native
position, width, height and scale. The bottom-left anchor remains the same
between combined modes; stacked lanes grow upward. Native Main Hand placement
is used even if only ranged/off-hand is active. If the managed Main Hand has
never been positioned and has no geometry, the addon reports this and shows
native separate positions until Main Hand has valid geometry (e.g. Edit Mode).
No native frame is reparented, moved, hidden or removed from managed layout.
Native layout slots are retained; manually position the other timers in
Blizzard Edit Mode if managed spacing leaves unwanted gaps.

Single track divides the width into equal sections for visible weapons.
Thin fill replaces the old spark/marker. The renderer follows Blizzard's
progress, opacity, range and text settings without running a clock.
Existing layout-specific presentation preferences are retained; obsolete
coordinates and dimensions are ignored (left in the DB for downgrade).
At very small native heights text may be tight, as with native settings.
If startup or subsequent layout anchoring fails, the original artwork is restored for the session and the error is recorded in /nativeui status.

Source checked: Gethe/wow-ui-source forever:
Blizzard_SwingTimer/Blizzard_SwingTimer.lua and .xml;
Blizzard_EditMode/Shared/EditModeSystemTemplates.lua (SwingTimer system);
Blizzard_ManagedFrameSystem/Shared/ManagedFrameSystem.lua;
Blizzard_APIDocumentationGenerated/EditModeManagerConstantsDocumentation.lua.
Uses the same LibEditMode AddSystemSettings API and restricted-anchor checks
as the unit frames.

Live acceptance: compare positions with addon disabled/enabled, move and
resize all native handles, switch layouts and restore defaults, switch all
three presentations without moving Main Hand, test mixed scales, hidden
Main Hand, weapon changes, combat/range dimming, native text settings,
action bar overrides and minimal heights. No mock runtime or CI changes.
