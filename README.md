# NativeUI 2.1.1 for WoW Forever

**Upgrading from the four separate add-ons?** Exit WoW and follow
[the migration steps](NativeUI/INSTALL.txt) **before your first login**.
Saved variables are stored under the original addon filenames. Renaming
folders or declaring the old globals in a new TOC cannot transfer them.
Use the bundled Python 3 importer on your own account files. It stages
the original tables for a one-time migration by the core, without running
the saved Lua or changing the originals.

Extract the suite ZIP directly into `_forever_/Interface/AddOns`.
Enable **NativeUI** and choose any combination of modules. Under
**Settings > AddOns > NativeUI**, labels report which modules loaded.
Checkboxes control the next load for this character. Reload to apply.

| Module | Controls |
| --- | --- |
| [Minimap](NativeUI_Minimap/README.txt) | Hide the compartment in NativeUI > Minimap. Move and scale in Edit Mode. |
| [Unit Frames](NativeUI_UnitFrames/README.txt) | Drag Blizzard’s Edit Mode handles. Customize appearance in the attached NativeUI sections. |
| [Damage Meter](NativeUI_DamageMeter/README.txt) | Choose header, background and resize artwork in NativeUI > Damage Meter. Right-click a headerless meter for controls. |
| [Swing Timer](NativeUI_SwingTimer/README.txt) | Choose a presentation in NativeUI > Swing Timer. Move and size the shared group in Edit Mode. |

## Compact damage meter

Enable Blizzard’s damage meter. Under **Settings > AddOns > NativeUI >
Damage Meter**, the defaults are a transparent header, flat dark background,
visible compact grip and the native header during Edit Mode. For just the
bars, select **Headerless** and **Transparent** background and turn off
**Show resize handle**. The drag area remains available.

Right-click a row or empty meter space for meter types, sessions, window
actions and header selection. Left-click opens a breakdown. Shift-left-click
pins it. Minimized and noninteractive meters temporarily regain native
controls for expansion and the settings cog. Appearance choices apply to
all windows immediately. Blizzard still owns layouts and combat data.

## Unit frame placement in 2.1.0

Blizzard Edit Mode owns positions. Move Player, Target, Focus and Pet with
their native handles. Use the Edit Mode checkboxes to reveal missing units.
Target of Target and Focus Target follow Blizzard’s dependent frames. Their
appearance controls are grouped under Target and Focus. NativeUI centers its
independently sized frames on the native selection bounds or dependent frame.

Back up WTF before upgrading if you want to keep a copy of the old coordinates.
After successful Unit Frames startup, NativeUI removes only its old unit
frame `point`, `x` and `y` fields across layouts. It never writes these values
to Blizzard. Width, scale and other appearance choices stay per layout.

Minimap and Damage Meter use native placement. All three Swing Timer
presentations use one NativeUI group position per Edit Mode layout. On
upgrade, Separate bars adopts the existing group position and width. The
individual Blizzard positions stay saved for use with the module disabled.

## Diagnostics and recovery

Run `/nativeui status` after login and again with a target selected. It prints
the version, Settings registration, library availability, active layout,
module states, legacy conflicts and startup errors. Each replacement frame
reports its current unit, native frame, dimensions, anchor count, watch and visibility.
Enabled applies to the next load. Initialized indicates startup completed.
Modules waiting for Blizzard UI or the end of combat can still be pending.

When reporting an error, enable `/console scriptErrors 1`, reload and capture
the **first** Lua error with its stack and the status output before recovery.
Outside combat, `/nativeui recover` disables Unit Frames for this character
and immediately reloads. It keeps saved layouts. If commands are unavailable,
disable Unit Frames from the AddOns list and reload. Remove any legacy
NativeUnitFrames copy as well.

## Architecture

The core has no module dependencies. Each feature has its own TOC with
`Dependencies: NativeUI`. Forever's AddonList.lua uses the exact parent
folder name in `Group` for native nesting. We omit `Category` because that
would introduce another level. OptionalDeps orders legacy copies first so
a replacement can detect the conflict and skip its hooks. Remove legacy
folders even when disabled. Swing Timer also recognizes Blizzard_SwingTimer.

The core owns settings registration, migration, common artwork, deferred
startup and Edit Mode layout callbacks. NativeUIDB.schema tracks the storage
version. NativeUIDB.global reserves suite preferences. NativeUIDB.modules
stores each module's settings, including layouts keyed by Edit Mode name.
Blizzard manages per-character addon choices via C_AddOns and the player
GUID, so the suite needs no separate character database. Disabled modules
retain data without loading their feature files. Native meter data stays
with Blizzard.

## Presentation and ownership

Use Blizzard fonts, gold headings and native power and class colors. Use
PersonalResourceStatusBar's bevels and non-snapping fill/track textures
where the bar is tall enough. Reserve space for numbers independently of
titles and keep overlays out of click targets. Use compact native weapon
art for slim lanes. Keep the existing square map border.

[Forever source reviewed at 733304d](https://github.com/Gethe/wow-ui-source/tree/733304ddcbc8d5253be566457fd2e95f59985d76/Interface/AddOns)

* Blizzard_AddOnList/AddonList.lua, AddOnsDocumentation and the
  Blizzard_Settings_Shared implementation guide cover grouping, per-character
  enable state, SaveAddOns and vertical Settings subcategories.
  Blizzard_SettingControls.lua requires an explicit fifth argument for
  CreateSettingsButtonInitializer. Omitting it stopped the entire category
  before RegisterAddOnCategory. Blizzard_Settings.lua, Blizzard_Setting.lua
  and Blizzard_SettingsInbound.lua define control and proxy contracts.
* Blizzard_SwingTimer/Blizzard_SwingTimer.xml and .lua supply the track
  art, fill insets, HasSwingTimer, progress, formatted time and range.
  SimpleFrameAPI and SimpleStatusBarAPI document clipping and restricted
  values. EditModeSwingTimerSystemMixin, ManagedFrameSystem and LayoutFrame
  govern the original timers. Keep them running with their artwork hidden.
  Separate bars exposes their settings handles while editing.
* Blizzard_UnitFrame/Mainline/PlayerFrame.xml and PlayerFrame.lua distinguish
  the pulsing portrait and name StatusTexture from the full FrameFlash.
  Camelot/PlayerFrame.lua defines the status and health offsets. NativeUI
  uses the status artwork for its existing threat threshold. See generated
  TextureUtils, SimpleTextureBaseAPI, SimpleAnimGroupAPI, SimpleAnimAlphaAPI
  and UnitDocumentation for atlas dimensions, fades and restricted threat.
* Blizzard_PersonalResourceDisplay XML and Lua, UnitDocumentation, UnitFrame,
  UnitHealPredictionCalculator and CustomAuraContainer. oUF owns secure
  clicks, unit watching, vehicle switching and prediction. Its Spawn calls
  DisableBlizzard before styling. Unit Frames stages that request and hides
  native artwork only after six successful setups. Keep the system buttons,
  selection handles, events and player-managed children active.
* Blizzard_EditMode/Shared/EditModeManager.lua and EditModeSystemTemplates.lua
  define GetRegisteredSystemFrame, selection bounds, snapping and reset.
  LibEditMode v20 AddSystemSettings extends each native dialog.
  Blizzard_UnitFrame/Mainline/TargetFrame.xml and TargetFrame.lua supply
  both dependent anchors and small focus adjustments. PetFrame.lua and
  Blizzard_ManagedFrameSystem/Shared/ManagedFrameSystem.lua manage the pet
  slot. Check SimpleFrameScriptObjectAPIDocumentation and
  SimpleScriptRegionResizingAPIDocumentation before changing anchors.
* Blizzard_AuraContainer/Blizzard_CustomAuraContainer.lua applies
  `UntrustedLayoutScriptExecution` when adding an aura group. As documented
  in Blizzard_APIDocumentationGenerated/ForbiddenAspectConstantsDocumentation.lua,
  the restriction propagates to children and anchored objects. Keep the
  container anchored to the unit frame. Blizzard_CustomAuraContainer.xml
  enables native samples from Blizzard_FrameXMLUtil/EditModeAuraDataProvider.lua.
* Damage Meter reviewed against [Forever 28a0b34](https://github.com/Gethe/wow-ui-source/tree/28a0b3411eda620d36866662e04400b8d27cdd2f/Interface/AddOns).
  See Blizzard_DamageMeter/DamageMeter.lua, DamageMeterSessionWindow,
  DamageMeterEntry and DamageMeterSourceWindow Lua/XML. Both scroll layouts
  follow Header’s bottom edge. SetupEntry registers click buttons while
  InitEntry replaces OnClick. Headerless mode leaves that callback intact.
  Blizzard_Menu/DropdownButton.lua, Menu.lua and MenuUtil.lua supply the
  dropdown generators and context menu. See also Blizzard_EditMode/Shared,
  Blizzard_Settings_Shared and the generated DamageMeter and SimpleButton
  API documentation.

The unchanged library snapshots are pinned by Git tree in this repository.
oUF is `f605aa90c22d82d1aeee5b0617dadc3bdb321b12`. LibEditMode v20 is
`4ee39931e02cf0cf90c6050a7eea718b0d102f58` in the core only.
Each copy includes its original license.

## Validation and packaging

Run `bash tests/check.sh` with Bash, Lua 5.1, Python 3 and Git. It checks Lua
syntax, fresh and imported saved data, overwrite protection and packaging.
The former suite fixture accepted missing button arguments and passed an
empty namespace to Unit Frames, which returned before spawning. The separate
frame fixture replaced oUF and the secure unit watch. Only a running Forever
client can establish that the UI works.

`python3 scripts/package.py` builds one installable ZIP in dist from
tracked files, verifying the folder set, metadata, TOC/XML load paths,
library uniqueness and licenses. GitHub Actions uploads it as the NativeUI
artifact. Unpack GitHub's artifact wrapper to get the installable ZIP.

## In-game acceptance checklist

- [ ] Use a clean test profile, then a backed-up upgrade with saved layouts.
      With only the core enabled, open Settings > AddOns > NativeUI. Check
      General and all four module pages. Enable each module individually,
      click Reload UI, confirm the character's selection, then disable again.
- [ ] Enable Unit Frames alone, then with Swing Timer, then all four modules.
      Confirm the player is visible immediately. Select and clear a target.
      Check focus, pet, target of target and focus target. Verify all six
      status lines, positions, sizes, intentionally hidden units and watches.
      Verify width, scale and appearance on upgraded layouts.
- [ ] Start with the module disabled and record two native layouts. Enable
      and compare frame centers. Drag and snap each native handle, save,
      switch layouts, revert a move, reset and reload. Disable and reload
      again to check the same positions. Check both focus sizes, managed
      and detached pet placement, pet summoning and the attached player
      cast bar. Check for duplicate artwork, blocked clicks or taint.
- [ ] Enter Edit Mode with no target or focus. Toggle buffs, debuffs and
      cast bars independently. Check native samples, exit Edit Mode and
      select live units. Confirm real auras return without anchor errors.
- [ ] In a disposable development copy, throw a Lua error inside the target
      style. Check the original frames still work, partial replacements are
      hidden and status identifies the failure. Inject an error in a module
      settings provider and check all five pages remain accessible. Test
      recovery outside combat, then restore unmodified files and re-enable.

- [ ] Verify native grouping, core dependency enforcement and per-character
      toggles after reload. Check the migrated database with multiple layouts
      and a second login. Verify that disabled modules leave Blizzard UI intact.
- [ ] At low, default and high UI scales compare PRD bevels, line edges,
      shadows, portraits and text fit at narrow and wide settings.
- [ ] Enable titles and numbers for main hand and ranged. Select Single
      track and confirm one rail during play and Edit Mode. Add an off hand,
      overlap swings, swap weapons, change speed, move out of range, toggle
      combat-only visibility, enter a vehicle and disable the global timer.
- [ ] Move Swing timers, then cycle all presentations at minimum and maximum
      width. Verify a stable anchor, readable MH/OH/R pairs and bounded fills
      in both directions. Check the first and last pixels, idle and overlapping
      swings. Test Separate's native visibility and label handles. Copy,
      rename, reset and reload layouts. Check for gaps above the action bars.
- [ ] Gain and lose aggro with round, square and hidden portraits. Compare
      the pulse and header falloff against the vanilla player frame. Check
      that resizing keeps the ring centered and bars clear. Hide the name and
      level, switch targets and enter Edit Mode to check for stale glows.
- [ ] Check target/menu clicks, tooltips, casts, independent aura filters,
      simultaneous indicators, incoming heals and shields. Change targets,
      pets and vehicles in combat. Check restricted values, blocked actions
      and taint logs. Disable the add-on and reload to verify restoration.
- [ ] Cycle meter headers and backgrounds on primary and reused secondary
      windows. Check top spacing, unchanged dimensions, native tracks, bar
      styles, text scale and opacity. Check saved choices after reload.
- [ ] In Headerless, right-click blank space, recycled rows and the pinned
      player during combat. Check type, session and window actions. Verify
      left and Shift-left breakdowns, scrolling, tooltips and native right
      clicks after switching back. Check for blocked actions and Lua errors.
- [ ] Recover minimized and noninteractive meters, including after reload.
      Enter and exit Edit Mode with restoration on and off. Resize with
      the grip shown and hidden, including breakdowns on either side.
- [ ] Verify map controls, shading without a ring, corner pings, launcher
      placement and compartment visibility with OpenMap, Follow The Arrow and
      LibDBIcon. Test each add-on alone and the suite together.

Keep the PR in draft pending client validation.
