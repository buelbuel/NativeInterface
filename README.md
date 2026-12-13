# NativeUI 2.0.0 for WoW Forever

**Upgrading from the four separate add-ons?** Exit WoW and follow
[the migration steps](NativeUI/INSTALL.txt) **before your first login**.
Saved variables are stored under the original addon filenames. Renaming
folders or declaring the old globals in a new TOC cannot transfer them.
Use the bundled Python 3 importer on your own account files. It stages
the original tables for a one-time migration by the core, without running
the saved Lua or changing the originals.

Extract the suite ZIP directly into `_forever_/Interface/AddOns`.
Enable **NativeUI** and choose any combination of modules. Under
**Settings > AddOns > NativeUI**, labels report what is active now.
Checkboxes control the next load for this character. Reload to apply.

| Module | Controls |
| --- | --- |
| [Minimap](NativeUI_Minimap/README.txt) | Hide the compartment in NativeUI > Minimap. Move and scale in Edit Mode. |
| [Unit Frames](NativeUI_UnitFrames/README.txt) | Select individual frames in Edit Mode. |
| [Damage Meter](NativeUI_DamageMeter/README.txt) | Use Blizzard's native meter and Edit Mode settings. |
| [Swing Timer](NativeUI_SwingTimer/README.txt) | Choose a presentation in NativeUI > Swing Timer. Move and size groups in Edit Mode. |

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
* Blizzard_SwingTimer, SwingTimerDocumentation, EditModeSwingTimerSystemMixin,
  ManagedFrameSystem and LayoutFrame. The renderer follows native SetValue
  and formatted countdown writes, pip visibility, range and opacity. Only
  the artwork and child status bar are hidden. Grouping clears the individual
  highlights and excludes sources from managed spacing via ignoreInLayout.
  Recheck these integration points when upgrading Forever.
* Blizzard_PersonalResourceDisplay XML and Lua, UnitDocumentation, UnitFrame,
  UnitHealPredictionCalculator and CustomAuraContainer. oUF owns secure
  clicks, unit watching, vehicle switching, prediction and Blizzard frame
  suppression. The layout controls visibility and consumes oUF's active token.
* Blizzard_DamageMeter entry, session and source templates and mixins.
  Keep native data, row styles, sizing, opacity controls and mouse handlers.
  No combat log parser or independent session state.

The unchanged library snapshots are pinned by Git tree in this repository.
oUF is `f605aa90c22d82d1aeee5b0617dadc3bdb321b12`. LibEditMode v20 is
`4ee39931e02cf0cf90c6050a7eea718b0d102f58` in the core only.
Each copy includes its original license.

## Validation and packaging

Run `bash tests/check.sh` from the root with Bash, Lua 5.1, Python 3,
Git, curl, sha256sum and access to raw.githubusercontent.com. The checks
exercise core-only and combined loading, individual modules, settings,
migration and gameplay fixtures with mock client APIs. Swing integration
also executes hash-pinned Forever Lua. These checks cannot validate
rendering, actual saved-file loading, secure execution or taint.

`python3 scripts/package.py` builds one installable ZIP in dist from
tracked files, verifying the folder set, metadata, TOC/XML load paths,
library uniqueness and licenses. GitHub Actions uploads it as the NativeUI
artifact. Unpack GitHub's artifact wrapper to get the installable ZIP.

## In-game acceptance checklist

- [ ] Verify native grouping, core dependency enforcement and per-character
      toggles after reload. Check the migrated database with multiple layouts
      and a second login. Verify that disabled modules leave Blizzard UI intact.
- [ ] At low, default and high UI scales compare PRD bevels, line edges,
      shadows, portraits and text fit at narrow and wide settings.
- [ ] Enable titles and numbers for main hand and ranged. Select Single
      track and confirm one rail during play and Edit Mode. Add an off hand,
      overlap swings, swap weapons, change speed, move out of range, toggle
      combat-only visibility, enter a vehicle and disable the global timer.
- [ ] Move and resize the group, change spacing, switch layouts, copy,
      rename, reset and reload. Confirm native separate positions return
      and bottom-managed bars leave no gaps or duplicate drag targets.
- [ ] Check target/menu clicks, tooltips, casts, independent aura filters,
      simultaneous indicators, incoming heals and shields. Change targets,
      pets and vehicles in combat. Check restricted values, blocked actions
      and taint logs. Disable the add-on and reload to verify restoration.
- [ ] Exercise all meter styles, opacity, text scale, minimization, scrolling,
      tooltips, sessions and breakdowns. Resize from both sides.
- [ ] Verify map controls, shading without a ring, corner pings, launcher
      placement and compartment visibility with OpenMap, Follow The Arrow and
      LibDBIcon. Test each add-on alone and the suite together.

Keep the PR in draft pending client validation.
