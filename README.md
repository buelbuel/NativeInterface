# NativeInterface

**Enhance Blizzard's interface without replacing it.**

Development build `3.7.0-alpha.6` for World of Warcraft: Forever. Each module has its own controls. No other NativeSuite product is required.

## Installation

1. Close WoW. Move older NativeInterface folders out of `Interface/AddOns`. **Remove `NativeInterface_ActionBars`** even if you already extracted an update over the old installation. Keep your SavedVariables.
2. Extract `NativeInterface`, `NativeInterface_DamageMeter`, `NativeInterface_Minimap`, `NativeInterface_SwingTimer` and `NativeInterface_WorldMap` as siblings in `Interface/AddOns`.
3. Start WoW with the parent enabled. Open `/ni options` to choose modules and reload. Use `/ni` to check status and Edit Mode for placement.

If the obsolete folder remains, the parent rejects its registration immediately. At login it shows one removal reminder and disables the obsolete addon for all characters, waiting until after combat if necessary. Removing the folder clears the reminder flag on the next login. If upgrading from the older NativeUI product, move its folders out separately, including `NativeUI_ActionBars`.

## Modules

- **Damage Meter** needs Blizzard's meter. Adjust the header, background, resize handle artwork and Edit Mode header separately. Right-click empty space in headerless mode to reveal or hide Blizzard’s own header and menus. Blizzard owns rows, controls, calculations and spell breakdowns.
- **Minimap** provides a square map, launcher consolidation and compartment positioning. Use **Keep on minimap** to exclude launchers from consolidation. Choose a Native or Modern border.
- **Swing Timer** uses Blizzard's swing timers. Configure weapon tracks, fill direction, labels and Native, Modern or Thin fill presentation.
- **World Map** adds experimental continuous zoom, panning across outdoor zones and optional high-resolution terrain. Continuous Zoom defaults off on new installs. Check this setting before testing with saved preferences.

**Reset settings** restores the current page or all loaded modules from the parent page, including minimap exclusions. It keeps module enablement and Edit Mode positions.

## Limits under investigation

**Action Bars is retired.** Blizzard controls the action bars. The cause of the earlier blocked `UseAction()` on MultiBar5Button1 remains unconfirmed.

**City map check.** With Continuous Zoom enabled, open the map inside Undercity and another capital. Check the local artwork, wheel controls and pins with terrain on and off. Navigate to the parent map, pan across an outdoor border, then return to the city. Repeat after combat.

**World Map terrain check.** Enable Continuous Zoom and High-Resolution Terrain. Zoom into Ambermill in Silverpine Forest and Angerfang Encampment in Wetlands. Pan across the parchment edges and check resource markers, quest pins and tooltips. Turn terrain off and on, then zoom out and reopen the map. The original artwork should remain available wherever terrain is absent.

If a patch persists, point at it outside combat and type `/ni terrain` with the map open. Repeat over nearby detail at the same zoom. The readout shows the selected map, coordinates, terrain file, loading state and frame level. A loaded tile with alpha 1.00 is fully opaque in the addon and can still be covered by another layer.

**World Map** is based on the recovered 3.5.8 sources and the [OpenMap license](NativeInterface_WorldMap/OpenMap-LICENSE.txt). A later 3.6.1 copy has not been located. Navigation uses Blizzard's canvas. Providers retain their own pins and tooltips. Polestar compatibility and a reported `SetPassThroughButtons()` failure still need live checks. Wheel zoom can pause in combat. To return to native navigation, turn off Continuous Zoom and reload.

[Published releases](https://github.com/buelbuel/NativeInterface/releases) · [NativeSuite](https://github.com/buelbuel/NativeSuite/tree/stabilization/independent-addons)
