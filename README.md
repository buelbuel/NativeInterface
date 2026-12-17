# NativeUI 3.0.0

A lightweight addon suite for WoW Forever by **masHugac**. Enable **NativeUI** and any combination of the three optional modules.

[Installation](INSTALL.txt) · [Changelog](CHANGELOG.md)

| Module | What it changes |
| --- | --- |
| Minimap | A square map with Blizzard border artwork, quest shading and native controls. |
| Damage Meter | Compact headers, backgrounds and resize grips for Blizzard’s damage meter. Right-click a headerless meter for controls. |
| Swing Timer | Separate bars, a combined stack or a single track, driven by Blizzard’s swing timers. |

**Upgrading from a development version?** Remove `NativeUI_UnitFrames` and any obsolete standalone addon folders before installing. Leave your saved variables in place.

## In-game settings

Use **Settings → AddOns → NativeUI** to choose modules and adjust appearance. Reload after enabling or disabling modules. Enable Blizzard’s own damage meter and swing timer to use those modules.

Use **Edit Mode** to move and resize the native elements. Combined swing presentations follow Main Hand. If it has no position yet, place Main Hand in Edit Mode.

Run `/nativeui status` to check which modules loaded and see any startup errors.

Swing Timer includes [LibEditMode](NativeUI_SwingTimer/Libs/LibEditMode/LICENSE.txt) by Adrian L Lange. No separate library installation is required.
