# NativeUI

A lightweight addon suite for WoW Forever by **masHugac**. Enable **NativeUI** and any combination of the five optional modules.

| Module | What it changes |
| --- | --- |
| Minimap | A square map with Blizzard border artwork, quest shading and native controls. |
| Damage Meter | Compact headers, backgrounds and resize grips for Blizzard’s damage meter. Right-click a headerless meter for controls. |
| Swing Timer | Separate bars, a combined stack or a single track, driven by Blizzard’s swing timers. |
| Action Bars | Three button styles, compact key labels and optional range, usability and proc cues. |
| Economy (Preview 17) | Wealth, item prices, auction house favorites and crafting estimates. |

**Upgrading from a development version?** Replace the existing addon folders rather than extracting over them. Remove `NativeUI_UnitFrames` and any obsolete standalone addon folders. Leave your saved variables in place.

## In-game settings

Use **Settings → AddOns → NativeUI** to choose modules and adjust appearance. Reload after enabling or disabling modules. Enable Blizzard’s own damage meter and swing timer to use those modules.

Swing Timer appearance is shared across layouts and configured on its NativeUI settings page. Use **Edit Mode** to move and resize the native elements. Combined swing presentations follow Main Hand. If it has no position yet, place Main Hand in Edit Mode.

Run `/nativeui status` to check which modules loaded and see any startup errors.

No external libraries or build tools are required for the in-game modules. Economy can use local auction house scans or an optional companion for online market history.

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

## Economy · Preview 17

Enable **NativeUI** and **NativeUI_PriceHistory**. The module is listed as **Economy** in AddOns and **Price History** in NativeUI settings. Existing prices, wealth history and preferences carry over. The Windows companion is unchanged from Preview 9.

| Open | How |
| --- | --- |
| Economy | Click the coin in the Combined Backpack, choose Economy in the AddOn compartment or type `/nph`. |
| Watchlist | Click the star beside the coin in the Combined Backpack. |
| Item Inspector | **Alt + right-click** a native AH browse result, bag item, profession reagent or output. You can also use `/nph <item ID or link>`. |

The backpack buttons toggle their windows independently. They share the utility row with the search field and leave Blizzard’s sorting and inventory actions intact. Bag clicks are observed only for native modified clicks outside combat, with no loot, merchant, socketing, stack split or cursor item involved. Blizzard’s context menu may still appear. No new keybindings are required.

### Watchlist and Item Inspector

Manage favorites using Blizzard’s auction house. The native AH normally searches for favorites when it opens. To refresh explicitly, click the **Favorites star in the auction house**. NativeUI never starts a favorites search or advances a results page. It observes native star changes and accepts complete favorites results only after checking the search context and each item’s membership.

The per-character cache keeps full item keys, including level, suffix and pet species. A missing listing never removes a favorite. Blizzard does not expose a list of all favorite keys, so a previously unseen, unlisted favorite may be missing until Blizzard returns it or you mark it in the AH. The last synchronized list is available away from the AH. Select a row to inspect it in place. The Watchlist remembers the last selection and period. All three windows save their positions independently.

The Inspector and Watchlist show the latest unit price, seven-day median of observed daily lows, bag quantity and estimated inventory value. Hover the chart for exact coin amounts. **24h** shows local observation times. **7d**, **30d** and **90d** show UTC daily lows. Missing listings leave gaps. **Copy Market Link** selects the Umbral Market URL for Ctrl+C or Cmd+C. Press Escape or leave the field to dismiss it.

### Prices and wealth

- **Scan AH** requests a manual scan at a recognized faction capital auction house. Requests have a 15-minute cooldown. A successful scan updates open windows without a reload. Local observations cover 24 hours and daily lows cover 90 days. Neutral and unrecognized AH locations are unsupported.
- **Import online history** reloads WoW to read the companion download and reopens Economy. [Umbral Market](https://umbralmarket.com/forever) provides minimum listed buyouts from Blizzard’s Battle.net API. Daily history is available on the first sync. Hourly history builds while the companion runs.
- All views use the latest complete snapshot for the current market. An absent price stays unknown. Prices and quantities use the base item ID, so different variants can share values. Prices are listings, not completed sales.
- **Net Worth** is blue. **Gold**, **Inventory**, **Bank** and **Auctions** use gold, turquoise, violet and green labels matching the allocation bar. Hover the valuation status to see excluded holdings and cache ages. Visit the bank and the AH’s own-auctions tab to populate those caches. Valuations include gold, unbound bag and bank items and active owned auctions. Equipped items, mail, unpriced items, sold auctions and guild or account banks are excluded.
- History is local to the character and market, with at most two observations per 15-minute bucket. Hover a recorded point to see its values and available valuation notes.

Settings let you toggle wealth tracking, item tooltip prices and crafting estimates independently. Tooltips show unit and known stack prices, the seven-day median and stale data warnings. Recipe rows show profit in green, losses in red and missing estimates in gray. Estimates use required materials, minimum output (≥ for variable yield) and AH commission. They exclude optional allocations, deposits and sale probability.

Use `/nph status` for chart, data, tooltip and last-click diagnostics. There are no automatic scans, trading actions or character-data uploads.

### Companion (Windows)

Players do not need Go, Git, a terminal or a build environment.

1. Install the two addon folders from the Price History branch in your WoW Forever AddOns folder.
2. Start the prebuilt **NativeUI-PriceHistory.exe** (distributed separately) by double-clicking it. It searches standard WoW installation paths; if necessary, paste the installed addon folder path.
3. Leave the window open or minimized. After the first successful download, reload WoW. The default market is EU / Normal / Horde. Press **Enter** in the companion to request an update; it downloads new bulk data at most once per hour, including across restarts. During the cooldown it restores the latest cached download and shows when the next online update is allowed.
4. Alt + right-click an auction browse result or supported inventory item. The dashboard's **Import online history** button imports the companion download by reloading WoW and reopens the dashboard. If no data is available, the window displays a missing-data message.

No Blizzard credentials or other third-party software are needed. The executable is portable. Run only one companion instance at a time. WoW loads the newly downloaded Data.lua on login or /reload, not while Lua files are already loaded. The persistent hourly cache, request state and last successful download are stored in the OS user cache directory (Windows: %LOCALAPPDATA%\\NativeUI\\PriceHistory). The companion copies existing legacy caches on first start; start it before replacing the old addon directory so existing files can be migrated. Data.lua in the addon directory is only an export. While the companion is running, it checks the export every five seconds and restores missing/replaced data from the external cache without making additional API requests. Reload WoW after the restore. If all old cache files were already deleted, the next successful sync recreates them. Do not start a second copy of the companion. Provider data is an hourly snapshot, not a direct real-time in-game AH query. The preview executable is not digitally signed and has not been tested on a live Windows/WoW installation.

Developer-only source and build instructions: [tools/pricehistory](tools/pricehistory/README.md).

Preview 17 still needs live Forever validation of bag controls, favorite changes and interrupted searches, cached selections after reload, chart hover, combat transitions and existing character history.
