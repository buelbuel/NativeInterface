Native Square Minimap 1.5.0 — WoW Forever (Interface 16001)

INSTALL
Close the game. Remove any old NativeSquareMinimap folder first (keep WTF
saved variables), then place this NativeSquareMinimap folder into
World of Warcraft/_forever_/Interface/AddOns/.
Disable other minimap-shaping addons, including OpenMap Minimap.
OpenMap itself and Follow The Arrow can remain enabled.

Settings > AddOns > Native Square Minimap:
  Hide addon compartment button (unchecked by default).
  Existing saved preference is preserved when upgrading.

1.5.0 — NATIVE BLIZZARD BORDER ART
* Remove the custom BronzeBorder.tga texture entirely.
* Reuse Blizzard's native 8-piece square map border atlases
  (battlefieldminimap-border-topleft/topright/bottomleft/bottomright/top/bottom/left/right
  from Blizzard_BattlefieldMap) anchored directly around Minimap on
  MinimapBackdrop, keeping Blizzard's own visual language and scale behavior.
* Retain square mask, SetQuestBlobRingAlpha(0), native header, DielFrame,
  corner ping, Edit Mode hooks, and LibDBIcon/legacy launcher perimeter snapping.

OFFLINE VALIDATION
From the NativeSquareMinimap directory, run `lua tests/run.lua` for the
standalone mock suite (masking, native border atlases, launcher snapping,
corner pings, combat deferral, and compartment settings).
Live client testing is still needed for border alignment against DielFrame,
Edit Mode scaling, OpenMap, and Follow The Arrow.

1.4.0 — PERFORMANCE AND ERROR RECOVERY
* Cache immutable launcher name/type checks, including negative matches.
* Scan direct children only on discovery events, without temporary tables.
* Update one affected launcher after showing, dragging or library refresh.
* Skip unchanged anchors and geometry; reuse cached launcher state.
* Restore the mask on explicit recovery events; re-anchor the border only
  when rounded padding changes. No repeated mask writes on launcher events.
* Batch startup addon discovery at login plus one delayed pass. Keep
  post-login ADDON_LOADED discovery for load-on-demand legacy launchers.
* Keep native hook registration idempotent; avoid a permanent installed-all
  flag so late-created native frames can still receive their hooks.
* Recover from layout errors without leaving the scheduler permanently busy.
* No new options, dependencies, saved variables or periodic polling.

OFFLINE VALIDATION
Lua syntax and simulated regression tests passed (including 100 startup
addon events, 100 unchanged launcher show events, 20 unchanged geometry
updates, late addon discovery, combat deferral, and injected error recovery).
The unchanged show and geometry tests performed zero child scans, mask
writes or anchor writes. These are mock operation counts, not client timings.
Legacy launchers created long after login without a creation notification
may only be discovered at the next addon load or world entry.

CLIENT PROFILING (OPTIONAL)
Enable /console scriptProfile 1 and /reload. Play a representative route.
Run /run UpdateAddOnCPUUsage() print(GetAddOnCPUUsage("NativeSquareMinimap"))
Use the corresponding C_AddOns functions if the global APIs are unavailable.
Compare cumulative CPU milliseconds across equivalent fresh sessions.
Disable profiling afterward: /console scriptProfile 0 and /reload.
No live CPU measurements were made for this release.

1.3.0 — HARDENING
* Same square mask, bronze border, native header and day/night indicator.
* Corner pings use the installed native mouse-release handler (OnMouseUp,
  or OnClick if that is the only one). Original handlers are preserved.
* Reposition registered LibDBIcon launchers and conventional legacy buttons
  whose names correspond to loaded addons. No arbitrary draggable buttons,
  protected frames or navigation pins are selected. No recursive scanning.
* Cache the direction of each adjusted launcher to prevent drift on repeated
  layout passes, size changes and UI scaling; accept new owner/drag anchors.
  Skip launchers while dragging.
* Round border padding to physical pixels via Blizzard PixelUtil if available.
* Keep the compartment hidden when Blizzard re-shows it, if requested.
* Keep native contextual icons and controls unchanged except for the existing
  square alignment of the day/night and external-event buttons.
* Retain native rotation/size/Edit Mode and world-map-close recovery hooks.
  Remove the extra LibDBIcon SetButtonRadius hook. No background polling.
* No new options, dependencies, slash commands, or saved-variable fields.

LIMITATIONS / IN-GAME CHECKLIST
Offline Lua syntax and simulated behavior checks passed. No live client test.
The exact Forever FrameXML was not accessible for this revision; related
public code confirms the round artwork and rotation-reset mechanism, but
native click behavior and corner hit testing still require an in-game check.
The north tag is not explicitly hidden if it exists separately; compass
artwork baked into the original round atlas remains hidden. There is no new
north indicator or replacement compass. No general conflict detector is
included: disable other addons that change the minimap shape manually.
Unknown legacy buttons are intentionally left alone. Navigation addons may
use their own circular marker calculations; no guide code is overridden.
Check OpenMap open/close, Follow The Arrow distant markers and route lines,
corner pings, drag/resize/reload, rotated minimap, and native mail/tracking
icons. Border pixel rounding and the north tag are not visually verified.

Disable this addon and reload to restore Blizzard's stock minimap.
