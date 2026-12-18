# NativeUI

A lightweight addon suite for WoW Forever by **masHugac**. Enable **NativeUI** and any combination of the five optional modules.

| Module | What it changes |
| --- | --- |
| Minimap | A square map with Blizzard border artwork, quest shading and native controls. |
| Damage Meter | Compact headers, backgrounds and resize grips for Blizzard’s damage meter. Right-click a headerless meter for controls. |
| Swing Timer | Separate bars, a combined stack or a single track, driven by Blizzard’s swing timers. |
| Action Bars | Three button styles, compact key labels and optional range, usability and proc cues. |

| Price History (preview) | Standalone price charts from downloaded online market data. |

**Upgrading from a development version?** Replace the existing addon folders rather than extracting over them. Remove `NativeUI_UnitFrames` and any obsolete standalone addon folders. Leave your saved variables in place.

## In-game settings

Use **Settings → AddOns → NativeUI** to choose modules and adjust appearance. Reload after enabling or disabling modules. Enable Blizzard’s own damage meter and swing timer to use those modules.

Swing Timer appearance is shared across layouts and configured on its NativeUI settings page. Use **Edit Mode** to move and resize the native elements. Combined swing presentations follow Main Hand. If it has no position yet, place Main Hand in Edit Mode.

Run `/nativeui status` to check which modules loaded and see any startup errors.

No external libraries or build tools are required for the in-game modules. Price History uses a separate Go companion to download market data.

## Action Bars

Open **Settings → AddOns → NativeUI → Action Bars**. Blizzard controls positioning, visibility, paging and bindings. Settings changed in combat apply after combat.

NativeUI styles only the eight standard bars. Dedicated pet, stance, vehicle and encounter bars are untouched. When Blizzard pages the main bar to show temporary actions, those buttons keep their main-bar styling.

| Button appearance | Occupied slots |
| --- | --- |
| Native | Blizzard’s original mask and artwork. |
| Compact | The native mask with a lighter decorative frame. |
| Borderless | Full-size icons with an even crop, edge-to-edge highlights and cooldown swipes. |

Existing Square selections now use Borderless. Its standard proc glow scales with the larger visible icon. If Blizzard first creates a glow during combat, it keeps its original size until combat ends.

Empty slots keep Blizzard’s artwork. Keybind text and opacity are independent of button appearance. Compact labels shorten bindings such as **Mouse Button 4** to **M4**. Quick Keybind Mode shows Blizzard’s own labels and page controls. Unbound buttons keep their native range indicator.

You can hide macro names, reveal page controls on hover, tint out-of-range actions, desaturate unusable actions and soften standard proc glows. Compact cooldown text follows Blizzard’s cooldown numbers setting. For the original look, select **Native** for both appearance and keybind text, set opacity to full and turn off the optional effects.

**Spacing** stays in **Edit Mode → Icon Padding** for each bar and layout. Forever’s [slider](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_EditMode/Shared/EditModeSettingDisplayInfo.lua#L81-L89) allows 2–10 units. Its [grid](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_ActionBar/Shared/ActionBar.lua#L93-L116) also enforces a minimum of 2 in both directions. Drawing across the gap would leave visible icon edges that cannot be clicked. NativeUI keeps the native hit areas and grid intact. Use **Borderless** with padding **2** for the closest spacing.

The maintainer has confirmed the action-bar module works in game. If a protected action is blocked after an update, record the first error and which action triggered it.

## Price History (preview)

Install and enable NativeUI and NativeUI_PriceHistory. In Keybindings → NativeUI Price History, bind **Show hovered item's price history** (for example Alt+P). Hover an item in the AH or bags and press your binding. Alternatively, use `/nph 11083` for Soul Dust, or paste an item link after `/nph`. No AH replacement, scans, tooltip changes, automation or per-frame updates.

Data by [Umbral Market](https://umbralmarket.com/forever) from Blizzard's Battle.net API. The chart uses copper per unit: daily minimum listed buyout for 7/30/90 days and hourly minimum listed buyout for 24 hours, not completed sales. Missing listings are gaps. History and current prices are for plain item IDs, not specific suffix variants. The chart displays the selected market and snapshot timestamp; do not compare different markets as if they were the same.

The companion downloads a whole auction house in two bulk data requests, plus market discovery. Daily history is available on the first successful sync. The 24-hour chart builds from hourly snapshots while the companion runs; the first sync has only one hourly point. This avoids thousands of item-specific requests. The provider may have fewer than 90 days of history. Data is decoded and prepared outside WoW; the addon loads compact strings and only decodes the chosen series when you open or change a chart.

### Companion

Requires Go 1.22+ to build, but the resulting executable has no third-party dependencies. From the repository:

```sh
cd tools/pricehistory
go build -o pricehistory .
go test ./...
````

Windows (PowerShell; build with `go build -o pricehistory.exe .`):

```powershell
.\pricehistory.exe -addon 'C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns\NativeUI_PriceHistory' -region eu -ruleset normal -faction horde -watch
````

macOS/Linux (adjust the installed addon path):

```sh
./pricehistory -addon "/Applications/World of Warcraft/_forever_/Interface/AddOns/NativeUI_PriceHistory" -region eu -ruleset normal -faction horde -watch
````

Omit `-watch` for a single sync. Watch mode refreshes once per hour; stop with Ctrl+C. Choose `eu` or `us`, `normal`, `pvp`, `rp`, or `rppvp`, and `horde`, `alliance`, or `neutral`. Only one selected auction house is exported at a time. Use the same options each time for a continuous hourly history. Run `/reload` after a successful sync to load the updated Data.lua. WoW cannot read live HTTP responses or reload Lua files during play. The companion replaces the installed module's Data.lua and keeps its hourly cache locally alongside it. Do not commit generated prices. A fresh addon install may replace that file with the empty stub; sync again. No login, API key, personal data or auction uploads.

Preview: the new module has not yet been validated in the live Forever client.
