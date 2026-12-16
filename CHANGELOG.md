# NativeUI 3.0.0

- **Breaking change** — Custom Unit Frames and oUF have been removed. Exit WoW and move `NativeUI_UnitFrames` outside AddOns when upgrading. Keep WTF intact. See [installation instructions](INSTALL.txt).
- The core now manages three optional modules. Only Swing Timer loads LibEditMode.
- Minimap installs native hooks once and no longer schedules a delayed launcher scan. Its square border, quest shading and native controls are unchanged.
- Damage Meter keeps its compact modes and right-click controls. Its hook tracking no longer holds recycled rows in memory.
- Swing Timer skips redundant layout updates and gives countdowns more room at small bar heights. Blizzard continues to drive timing and placement.
- The install ZIP includes only runtime files and the library license. Documentation and the optional standalone settings importer live in the repository.
