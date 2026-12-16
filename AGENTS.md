# NativeUI development rules

Target WoW Forever (Interface 16001). Keep the core small and the three
optional modules independent. Preserve saved choices and native layouts.
Prioritize login, visibility and configuration failures over new features.

## Implementation

- Read the relevant Forever Lua, XML and generated API documentation before
  using or changing APIs. Check load order, arguments, callbacks, combat
  restrictions and secret values. Record the revision and paths reviewed.
- Blizzard owns data, timing, visibility, positioning and native interactions.
  Keep additions limited to presentation. Avoid extra clocks, combat-log
  parsing, permanent update handlers and repeated initialization.
- Isolate module failures and report the original error with its stack.
  Keep `/nativeui status` actionable. Avoid speculative compatibility layers.
- Keep the sole LibEditMode copy private to Swing Timer. Preserve its license
  and check its namespace, load order and callbacks before updating it.

## Source record for 3.0.0

[Forever 28a0b34](https://github.com/Gethe/wow-ui-source/tree/28a0b3411eda620d36866662e04400b8d27cdd2f/Interface/AddOns)

- Blizzard_AddOnList/AddonList.lua, Blizzard_Settings_Shared/Blizzard_Settings.lua,
  Blizzard_SettingsInbound.lua and Blizzard_SettingControls.lua.
- Blizzard_Minimap/Mainline and Camelot Minimap and AddonCompartment Lua/XML,
  Blizzard_BattlefieldMap/Mainline/Blizzard_BattlefieldMap.xml.
- Blizzard_DamageMeter/DamageMeter.lua, DamageMeterSessionWindow,
  DamageMeterEntry and DamageMeterSourceWindow Lua/XML. SetupEntry registers
  clicks. InitEntry resets the native click script. Both scroll layouts use
  the header's bottom edge. See Blizzard_Menu/Menu.lua, MenuUtil.lua and
  DropdownButton.lua for menu ownership and generators.
- Blizzard_SwingTimer/Blizzard_SwingTimer.lua and XML, Blizzard_EditMode/Shared
  EditModeManager.lua, EditModeSystemTemplates.lua and EditModeSettingDisplayInfo.lua,
  Blizzard_ManagedFrameSystem/Shared/ManagedFrameSystem.lua.
- Blizzard_APIDocumentationGenerated documentation for AddOns, MinimapFrame,
  DamageMeter, SimpleButton, SimpleScriptRegion and SimpleStatusBar.

## Acceptance

Run `bash tests/check.sh` for Lua 5.1 syntax, independent saved-variable
migration and packaging. Keep CI focused on these checks and the installation
artifact. Avoid simulated WoW runtimes or permissive API mocks.

Report source review, offline checks and live observations separately.
Only the running Forever client establishes acceptance. Follow the README
checklist for fresh and upgraded installs. Record the client build, layout,
module selection, first error, reproduction steps and `/nativeui status`.
Keep the GitHub release in draft until the owner confirms live validation.

For a draft upload, create a GitHub draft named with the version tag
(e.g. `v3.0.0`) targeting the full main commit SHA. Run **Lua checks**
manually on main. The upload job accepts only a matching draft and leaves
existing assets intact. Publication is a separate owner decision.
