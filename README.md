# NativeUI 3.0.0

Three optional extensions for World of Warcraft Forever (Interface 16001). Blizzard supplies the data, controls and Edit Mode layouts. Enable the core and only the modules you use.

**Upgrading from 2.x?** Exit WoW and move `NativeUI_UnitFrames` out of AddOns before installing. Extracting a ZIP over an older installation leaves obsolete folders behind. Keep your WTF folder. [Installation and upgrade instructions](INSTALL.txt) · [Changelog](CHANGELOG.md)

## Setup

Extract **NativeUI-3.0.0.zip** directly into `_forever_/Interface/AddOns`. The four folders should sit side by side. Keep **NativeUI** enabled. Choose modules in Blizzard's AddOns list or **Settings → AddOns → NativeUI**. The checkboxes on the overview apply to this character after **Reload UI**. Appearance changes apply immediately.

### Minimap

The square map uses Blizzard's battlefield map border. Quest shading and markers stay visible while the circular perimeter is suppressed. Tracking, clock, rotation and zoom remain native. Move or scale the map in Edit Mode. The Minimap page can hide the addon compartment.

Disable other minimap shape changes, including OpenMap Minimap. OpenMap itself can stay enabled. NativeUI aligns LibDBIcon launchers and recognized legacy buttons to the square. Unknown buttons and navigation pins stay under their owner's control.

### Damage Meter

Enable Blizzard's damage meter. The Damage Meter page defaults to a transparent header, flat dark background, compact resize grip and the native header during Edit Mode. For just the bars, choose **Headerless**, set **Background** to **Transparent** and turn off **Show resize handle**. The drag area stays active.

Right-click a row or empty space in a headerless meter for meter types, sessions, window actions and header selection. Left-click opens a breakdown. Shift-left-click pins it. Minimized and noninteractive meters temporarily regain their controls. Use the expand button or the settings cog to return to the list.

Appearance applies across meter windows. Blizzard controls opacity, bar style, spacing, text, data and scrolling. Resize the primary meter in Edit Mode. Secondary windows can be unlocked and resized directly.

### Swing Timer

Enable Blizzard's swing timer. Select **Separate bars**, **Combined stack** or **Single track** on the Swing Timer page. Choose a native weapon timer in Edit Mode for size, scale, visibility, labels and additional presentation options. Appearance choices follow the active layout.

Separate bars follow their own native frames. Both combined modes use the bottom left of Main Hand and inherit its width, height and scale. The stack grows upward. If a hidden Main Hand has no resolved position, NativeUI shows separate bars until the anchor is available. Position Main Hand in Edit Mode to establish it. Blizzard still reserves its managed layout slots, so gaps can remain.

## Diagnostics

Run `/nativeui status` for the version, settings registration, module states, legacy conflicts and startup errors. When reporting an issue, include the first Lua error, client build, active layout, enabled modules and steps to reproduce it.

## Final in-game checklist

- [ ] Try a fresh install and a 2.x upgrade. Check login, reload, saved choices and Blizzard's original frames. Toggle each module alone, all together and the core alone.
- [ ] Check map shading, markers, absence of the round glow, rotation, tracking, clock, pings, launcher dragging and Edit Mode scaling.
- [ ] Switch meter headers and backgrounds. Right-click blank space, scrolled rows and the pinned player in combat. Check both left-click breakdowns, window reuse, opacity, resizing, Edit Mode and recovery after minimizing or disabling interaction.
- [ ] Change weapons, visibility, target range and combat state. Test all three timer presentations at small heights, with a hidden Main Hand and after layout changes. Check progress bounds, countdowns and placement.
- [ ] Check for Lua errors, taint or blocked actions. Confirm the diagnostics show the expected modules after reload.

## Development

Run `bash tests/check.sh` with Lua 5.1, Python 3 and Git. It checks Lua syntax, saved-variable import and the contents of the install ZIP in `dist/`. Only a running Forever client can establish release acceptance. See [development guidance and source references](AGENTS.md).

Swing Timer embeds one unmodified copy of [LibEditMode v20](NativeUI_SwingTimer/Libs/LibEditMode/LICENSE.txt) by Adrian L Lange for native system settings and layout callbacks. It loads only with that module. Blizzard artwork is referenced through the client.
