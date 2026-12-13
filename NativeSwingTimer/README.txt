NativeSwingTimer 0.4.0 | WoW Forever 16001

Presentation only. Enable Blizzard's swing timer in game settings, and configure visibility, width, height, scale, opacity, title and countdown for each weapon in native Edit Mode.

Settings > AddOns > Native Swing Timer:
- Bar appearance: Native bevel, Slim textured bar (default), Progress marker only.
- Layout: Separate (default), Compact stack, Single track (colored markers).

Combined layouts use the first visible native frame as the group anchor (main hand, then off hand, then ranged) and its width. The compact stack keeps each native timer's height/scale and text. Single track shows simultaneous independent colored progress markers, not one synthesized timer. If any visible timer has its native title or countdown enabled, single track automatically falls back to compact lanes so text cannot overlap. Entering Edit Mode temporarily restores separate positioning. Native frames and their managed layout footprint remain in place; only visual regions are repositioned. Native managed positions may therefore leave reserved space around the group; for a compact arrangement, position the native frames manually in Edit Mode.

Blizzard still owns all values, events, weapon detection, swing resets, range dimming, visibility, text and native Edit Mode settings. No independent timer, no polling, no custom artwork. One saved table contains only the appearance and layout selections, globally across layouts.

Install under _forever_/Interface/AddOns. Remove the old NativeSwingTimer folder first to clean up its obsolete Border.tga. Live validation required for grouped region rendering, native Edit Mode transitions, small heights, mixed native scales and managed-layout spacing, and combat changes.
