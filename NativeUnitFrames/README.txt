NativeUnitFrames 1.2.0 | WoW Forever 16001

Install this folder with its Libs directory. The pinned oUF and namespaced
LibEditMode v20 are unchanged. Disable the addon and reload to restore
Blizzard unit frames. Hiding a replacement hides that unit, without enabling
the original underneath it. Player casting remains Blizzard's responsibility.

Select a unit in Edit Mode for position, width, scale, bar heights, spacing,
portrait shape and size, name, level, indicators and health color. Health and
power text offer current, maximum, percentage, current / maximum, current
with percentage or hidden. Abbreviation applies to numeric values. Text
bars use at least 11 units of height and cap digit size for fit. Wide full
values can truncate on narrow frames. Portrait size is limited by geometry.

Target and focus have independent cast, buff and debuff controls. An old
Auras preference initializes both filters. Missing units have illustrative
preview values and sample icons. Hidden frames stay selectable in Edit Mode.
Settings follow layout copy, rename and deletion. Existing positions are
preserved, so use reset position to adopt new defaults on older layouts.
Protected layout changes wait for combat to end.

From the repository root run lua NativeUnitFrames/tests/run.lua. See the
repository README for source references and checks that need the game.
