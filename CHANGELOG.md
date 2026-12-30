# Changelog

## 3.7.0-alpha.6 (development)

- Leave Undercity, other capital maps and local submaps under Blizzard’s control. Clear outdoor artwork and terrain when the selected map changes to a local view, including changes at the same zoom.
- Use Blizzard’s map parents for city transitions. Resume continuous navigation on supported outdoor maps when enabled.

## 3.7.0-alpha.5 (development)

- Close WoW and remove `Interface/AddOns/NativeInterface_ActionBars` when upgrading. Extracting a ZIP over an older installation can leave this folder behind.
- The active catalog rejects the retired module before it can install hooks, callbacks or settings. If the folder remains, NativeInterface shows one removal reminder and disables that addon for all characters outside combat. Existing settings are preserved.

## 3.7.0-alpha.4 (development)

- Bring the headerless Damage Meter fix from the 3.4.3 archive into the four-module build. Right-click empty space to toggle the native controls. Blizzard generates its own menus.
- Restore deferred wheel and zoom state after combat before resuming the current World Map. Continuous Zoom remains opt-in. Terrain, masks and native pin handling are retained.
- When upgrading from 3.4.3, remove the obsolete NativeInterface_ActionBars folder. It is not part of this package.

## 3.7.0-alpha.3 (development)

- Parchment persisted around Ambermill in alpha.2. Move only the terrain frame above Forever's exploration artwork and remove all changes to the native exploration frame. Keep the underlying map available while tiles load.
- Add an on-demand `/ni terrain` readout for the tile under the cursor. Check both reported areas and verify pins in the client. Addons placing markers below the exploration artwork may have their markers obscured at close zoom.

## 3.7.0-alpha.2 (development)

- Prevent duplicate explored-area artwork from covering high-resolution terrain in outdoor zones. Temporarily suppress the extra geography layer only once a visible terrain tile begins drawing. Restore it when zooming out, disabling terrain, closing the map or suspending navigation.
- Keep terrain below map markers. No changes to pin input, tooltips or action bars. Live verification is pending in Wetlands.

## 3.7.0-alpha.1 (development)

- Restore the recovered 3.5.8 World Map with all 88 masks. Continuous Zoom defaults off and remains experimental.
- Return to module-specific controls and remove write-through presets. Border changes no longer request a full minimap layout outside combat.
- Keep native meter resize geometry and pooled rows. Preserve header, background, visibility and Edit Mode options.
- Defer Action Bars. No action-button modifications or cosmetic replacement ship in this build. The blocked slot 145 click remains open.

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
