NativeUI UnitFrames 2.1.1 | WoW Forever 16001
Requires NativeUI. See NativeUI/INSTALL.txt for upgrades.

This module bundles oUF. The core supplies LibEditMode v20.
Disable this module and reload to restore
Blizzard unit frames. Hiding a replacement hides that unit, without enabling
the original underneath it. Player casting remains Blizzard's responsibility.

Move Player, Target, Focus and Pet using Blizzard's Edit Mode handles.
Enable Target and Focus or Pet in Edit Mode to show those handles. Save,
revert, snap and reset positions with Blizzard's controls. Target of Target
and Focus Target follow their native parent frames. Their appearance
controls are in the Target and Focus dialogs respectively.

The NativeUI sections control width, scale, bar heights, spacing, portrait
shape and size, name, level, indicators and health color. Health and
power text offer current, maximum, percentage, current / maximum, current
with percentage or hidden. Abbreviation applies to numeric values. Text
bars use at least 11 units of height and cap digit size for fit. Wide full
values can truncate on narrow frames. Portrait size is limited by geometry.

Aggro uses Blizzard's pulsing portrait and name highlight. With portraits
off, only the header glows. Hiding both name and level leaves a narrow
highlight above health. The threat threshold and classification accents are unchanged.

Target and focus have independent cast, buff and debuff controls. An old
Auras preference initializes both filters. Blizzard supplies Edit Mode aura
samples. Appearance settings follow layout copy, rename and deletion.
Starting with 2.1.0, a successful startup removes old NativeUI point, x
and y values. Blizzard's layout and its relative anchors remain intact.
Protected layout changes wait for combat to end.

Run /nativeui status to inspect all six frames. Outside combat, use
/nativeui recover to disable Unit Frames for this character and reload.
Blizzard positions and NativeUI appearance settings are retained.
