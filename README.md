# NativeUI

A lightweight addon suite for WoW Forever by **masHugac**. Enable **NativeUI** and any combination of the four optional modules.

| Module | What it changes |
| --- | --- |
| Minimap | A square map with Blizzard border artwork, quest shading and native controls. |
| Damage Meter | Compact headers, backgrounds and resize grips for Blizzard’s damage meter. Right-click a headerless meter for controls. |
| Swing Timer | Separate bars, a combined stack or a single track, driven by Blizzard’s swing timers. |
| Action Bars (preview) | Compact, square or borderless native buttons, text and optional visual cues. |

**Upgrading from a development version?** Replace the existing addon folders rather than extracting over them. Remove `NativeUI_UnitFrames` and any obsolete standalone addon folders. Leave your saved variables in place.

## In-game settings

Use **Settings → AddOns → NativeUI** to choose modules and adjust appearance. Reload after enabling or disabling modules. Enable Blizzard’s own damage meter and swing timer to use those modules.

Swing Timer appearance is shared across layouts and configured on its NativeUI settings page. Use **Edit Mode** to move and resize the native elements. Combined swing presentations follow Main Hand. If it has no position yet, place Main Hand in Edit Mode.

Action Bars styles the eight standard action bars only. Pet, stance, vehicle and special action buttons are unchanged. Configure appearance under NativeUI → Action Bars; changes made in combat apply after combat. Position, size, paging and keybindings remain Blizzard's. Spacing uses Blizzard's native Edit Mode Icon Padding slider (2–10), per bar and per layout. Zero padding is not supported because modifying the secure layout state caused protected-action errors. Square and Borderless remove the rounded native icon mask and fill the existing button; Square adds a thin outline. This experimental module still needs live-client validation.

Run `/nativeui status` to check which modules loaded and see any startup errors.

No external libraries or build tools are required.
