# NativeUI for WoW Forever

Four independent add-ons for Interface 16001. Extract each desired ZIP into
`_forever_/Interface/AddOns/`. Replace the previous add-on folder to avoid stale
files. Keep your saved variables. The folder directly inside AddOns must
contain its matching .toc.

| Add-on | How to configure it |
| --- | --- |
| [Swing timer](NativeSwingTimer/README.txt) | Enable Blizzard's timer, select a layout in Settings > AddOns > Native Swing Timer, then drag the group in Edit Mode. Choose Separate to edit individual weapons. |
| [Unit frames](NativeUnitFrames/README.txt) | Select player, target, focus, pet or either secondary target in Edit Mode. |
| [Damage meter](NativeCleanDamageMeter/README.txt) | Use the native settings. Bordered shares the resource display artwork. |
| [Square minimap](NativeSquareMinimap/README.txt) | Keep native Edit Mode controls. Hide the compartment optionally in AddOns settings. |

## Presentation and ownership

Use Blizzard fonts, gold headings and native power and class colors. Use
PersonalResourceStatusBar's bevels and non-snapping fill/track textures
where the bar is tall enough. Reserve space for numbers independently of
titles and keep overlays out of click targets. Use compact native weapon
art for slim lanes. Keep the existing square map border. There is no shared
runtime or required installation order.

[Forever source reviewed at 733304d](https://github.com/Gethe/wow-ui-source/tree/733304ddcbc8d5253be566457fd2e95f59985d76/Interface/AddOns)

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
`4ee39931e02cf0cf90c6050a7eea718b0d102f58` in both add-ons that use it.
Each copy includes its original license.

## Validation and packaging

Run from the root with Lua 5.1, Python 3 and Git. The source-backed check
also requires curl, sha256sum and access to raw.githubusercontent.com.

```sh
find . -name '*.lua' -print0 | xargs -0 -n1 luac -p
lua NativeUnitFrames/tests/run.lua
lua NativeCleanDamageMeter/tests/test_skin.lua
(cd NativeSquareMinimap && lua tests/run.lua)
(cd NativeSwingTimer && lua tests/run.lua)
(cd NativeSwingTimer && sh tests/forever.sh)
diff -r NativeUnitFrames/Libs/LibEditMode NativeSwingTimer/Libs/LibEditMode
python3 scripts/package.py
```

The last command checks archive integrity, manifests, XML includes and
licenses. It writes one ZIP per add-on in `dist/`. GitHub Actions runs the
checks and uploads the ZIPs together as NativeUI-addons. Extract that
artifact first. The timer integration tests run hash-pinned Forever Lua with
simulated frame and game APIs. They cannot validate rendering or taint.

## In-game acceptance checklist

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
