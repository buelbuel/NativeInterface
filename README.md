# NativeUI

A lightweight addon suite for WoW Forever by **masHugac**. Enable **NativeUI** and any combination of the four optional modules.

| Module | What it changes |
| --- | --- |
| Minimap | A square map with Blizzard border artwork, quest shading and native controls. |
| Damage Meter | Compact headers, backgrounds and resize grips for Blizzard’s damage meter. Right-click a headerless meter for controls. |
| Swing Timer | Separate bars, a combined stack or a single track, driven by Blizzard’s swing timers. |
| Action Bars | Three button styles, compact key labels and optional range, usability and proc cues. |

**Upgrading from a development version?** Replace the existing addon folders rather than extracting over them. Remove `NativeUI_UnitFrames` and any obsolete standalone addon folders. Leave your saved variables in place.

**Former NativeUI Economy users:** Economy is now a separate addon, [NativeEconomy](https://github.com/buelbuel/NativeEconomy). Before logging in, back up `WTF`, follow NativeEconomy's migration instructions and move the old `NativeUI_PriceHistory` folder out of AddOns. Do not delete its SavedVariables.

## In-game settings

Use **Settings → AddOns → NativeUI** to choose modules and adjust appearance. Reload after enabling or disabling modules. Enable Blizzard’s own damage meter and swing timer to use those modules.

Swing Timer appearance is shared across layouts and configured on its NativeUI settings page. Use **Edit Mode** to move and resize the native elements. Combined swing presentations follow Main Hand. If it has no position yet, place Main Hand in Edit Mode.

Run `/nativeui status` to check which modules loaded and see any startup errors.

No external libraries or build tools are required.

## Action Bars

Open **Settings → AddOns → NativeUI → Action Bars**. Blizzard controls positioning, visibility, paging and bindings. Settings changed in combat apply after combat.

NativeUI styles only the eight standard bars. Dedicated pet, stance, vehicle and encounter bars are untouched. When Blizzard pages the main bar to show temporary actions, those buttons keep their main-bar styling.

| Button appearance | Occupied slots |
| --- | --- |
| Native | Blizzard’s original mask and artwork. |
| Compact | The native mask with a lighter decorative frame. |
| Borderless | Full-size icons with an even crop, edge-to-edge highlights and cooldown swipes. |

Existing Square selections now use Borderless. Its standard proc glow scales with the larger visible icon. If Blizzard first creates a glow during combat, it keeps its original size until combat ends.

Empty slots keep Blizzard’s artwork. Keybind text and opacity are independent of button appearance. Compact labels shorten bindings such as **Mouse Button 4** to **M4**. Quick Keybind Mode shows Blizzard’s own labels and page controls. Unbound buttons keep their native range indicator.

You can hide macro names, reveal page controls on hover, tint out-of-range actions, desaturate unusable actions and soften standard proc glows. Compact cooldown text follows Blizzard’s cooldown numbers setting. For the original look, select **Native** for both appearance and keybind text, set opacity to full and turn off the optional effects.

**Spacing** stays in **Edit Mode → Icon Padding** for each bar and layout. Forever’s [slider](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_EditMode/Shared/EditModeSettingDisplayInfo.lua#L81-L89) allows 2–10 units. Its [grid](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_ActionBar/Shared/ActionBar.lua#L93-L116) also enforces a minimum of 2 in both directions. Drawing across the gap would leave visible icon edges that cannot be clicked. NativeUI keeps the native hit areas and grid intact. Use **Borderless** with padding **2** for the closest spacing.

Range and usability updates follow Blizzard’s [visible slot registrations](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_ActionBar/Shared/ActionButton.lua). NativeUI batches changes until the native handlers finish and reads the [active alert list](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_ActionBar/Shared/ActionButtonSpellAlerts.lua) for new glows. It leaves secure button methods, attributes and grid settings alone.

Check login, paging, forms, Quick Keybind, Edit Mode and combat after updating. If a protected action is blocked, record the first error and which action triggered it.

## Releases

Download the addon from [GitHub Releases](https://github.com/buelbuel/NativeUI/releases). See [CHANGELOG.md](CHANGELOG.md) for user-facing changes. The addon ZIP contains only installable addon folders. Release notes use the latest changelog entry and can be copied directly to CurseForge.
