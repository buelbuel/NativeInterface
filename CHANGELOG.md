# Changelog

## 4.0.0-alpha.3 (development)

- Use a static appearance label and default during Settings registration while investigating blocked action bar clicks. Show NativeSkin status in the dropdown and skip managed appearance on reset.

## 4.0.0-alpha.2 (development)

- Restore World Map from the supplied 3.5.8 module with its terrain data and masks. Continuous Zoom is opt-in. Exclude unused pin overrides and duplicate marker experiments.
- Remove button styling and combat callbacks while investigating the blocked UseAction call. Keep only optional bar backgrounds. Reload before comparing.
- Report failed renders, retry synchronously and retain Blizzard resize art and combat rows.

## 4.0.0-alpha.1 (development)

- Register under NativeSuite and support Native, Minimal and Modern with or without NativeSkin.
- Replace preset buttons and per-module style selectors with one theme. Keep text overrides, timer behavior, header visibility and Edit Mode placement independent. Meter rows stay native.

## 3.4.2

- Remove damage-meter row styling hooks, ScrollBox initialization callbacks and row click overrides to avoid the restricted `specIconID` taint path reported in 3.4.1.
- Retain Modern window chrome and action buttons. Leave all combat rows and spell breakdown entries under Blizzard control.
- Defer window cosmetic refreshes outside native update callbacks. Headerless context menus remain available on empty window space.

## 3.4.1

- Add a dedicated Modern action-button style with square icons, one-unit neutral edges and native action feedback.
- Add a compact Modern damage-meter header, flat colored fills and charcoal tracks in the meter and spell breakdown. Keep native controls and data.
- Provide independent Native / Modern presets for Action Bars and Damage Meter; defer meter appearance-setting changes until out of combat.

## 3.4.0

- Give Modern a thinner minimap edge, charcoal meter and flat weapon tracks. Improve compact key labels and soften the optional range tint.
- Keep module overrides, native cooldowns and Edit Mode placement. Open settings with `/ni options`.

## 3.3.2

- Package the current appearance settings, individual minimap exclusions and Swing Timer updates. Use `/ni` to open settings.

## 3.3.1

- **Minimap:** Addon button consolidation is enabled by default; AddOn Compartment stays native.
- **Damage Meter:** Native header and background are the defaults.
- **Swing Timer:** Combined stack with Native bevel and elapsed progress is the default.
- **Action Bars:** Native buttons and keybinds, with range tint, desaturation and subtle proc glow enabled by default. Removed Hide page controls; use Blizzard's own setting instead.

## 3.3.0

- Renamed the addon and all modules to NativeInterface.
- Simplified documentation and release packaging.

## 3.2.3 — 2026-12-19

- **Minimap:** Native is now the default AddOn Compartment position for new profiles and resets. Existing settings keep their placement.
- **Minimap:** The first word names the edge. Left Top, Left Bottom, Right Top and Right Bottom sit beside the map. Top Left and Top Right sit above it. Bottom Left and Bottom Right sit below it.

## 3.2.2 — 2026-12-19

- **Minimap:** Added **Native** to the AddOn Compartment dropdown. It follows Blizzard’s calendar button when the header moves above or below the map.
- **Minimap:** All four custom positions now sit outside the square border. At the screen edge, the layout reserves space for the button without changing the saved Edit Mode anchor. Top Right remains the default.

## 3.2.1 — 2026-12-19

- **Minimap:** Fixed the AddOn Compartment appearing behind the square minimap. All four positions keep the native button above the map and clear of nearby controls.
- **Minimap:** Consolidation now recognizes native menu entries for compatible standalone and LibDBIcon buttons, including Polestar and NeedRoll. NeedRoll’s right-click Settings shortcut remains available.
- **Minimap:** Restores consolidated buttons when the compartment is hidden or disabled, or when consolidation is turned off.

## 3.2.0 — 2026-12-19

- **Minimap:** Choose any corner for the AddOn Compartment or hide it. Top Right is the default. Existing hidden settings carry over. Spacing follows native controls, Edit Mode and scale changes.
- **Minimap:** Enable **Consolidate addon buttons** to move compatible LibDBIcon launchers into the native menu with their clicks and tooltips. This is off by default. Disabling it or hiding the compartment restores the buttons.

## 3.1.0 — 2026-12-18

- **Action Bars:** Added configurable native, compact and borderless button styles, compact keybind labels and optional range, usability and proc indicators.
- **Action Bars:** Preserved Blizzard's layout, paging, keybindings and Quick Keybind Mode. Cosmetic changes made in combat are applied after combat.
- **Damage Meter and Swing Timer:** Reduced redundant appearance and layout updates.
- **Modules:** Added distinct native addon icons and reduced unnecessary UI updates.

All four modules remain independently configurable through the native addon settings.
