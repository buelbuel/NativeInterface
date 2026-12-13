NativeUnitFrames 1.1.0 | WoW Forever interface 16001

Secure unit frames using the existing pinned oUF and LibEditMode. Health and power reuse PersonalResourceStatusBar's UI-HUD-CoolDownManager-Bar and -BG atlases. Green health and hidden portraits are defaults; Blizzard fonts, power colors, and oUF state handling are retained.

Select each frame in Edit Mode for position, width, scale, bar heights, spacing, portrait shape/size, health color, name/level visibility, health/power text, full or abbreviated numbers, text size, indicators and supported cast/auras/secondary frame visibility. Dropdowns avoid LibEditMode v20's checkbox widget. Existing per-layout coordinates/width/scale are preserved. Layout changes are deferred during combat. Portrait size is constrained by frame dimensions; very narrow frames may truncate long values. No replacement player castbar.

Source: Gethe/wow-ui-source forever, Blizzard_PersonalResourceDisplay/Blizzard_PersonalResourceDisplay.xml and .lua. No vendored code changed.

Live checks required: Edit Mode previews and settings, text contrast and fitting, portrait masks, target/pet lifecycle, combat taint and restricted values, native atlas geometry at small sizes, and simultaneous status indicators. Tests are mocks, not a live client.
