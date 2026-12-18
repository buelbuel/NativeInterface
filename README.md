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

Install and enable NativeUI and NativeUI_PriceHistory. **Alt + right-click an item in the Blizzard auction house browse results, standard inventory bags or native profession reagent/output slots** to open its chart. Bag clicks are observed only for native modified-click interactions without loot, socketing, stack splitting, cursor items or an open merchant; use `/nph <item ID or link>` otherwise. The addon observes the modified mouse click without replacing Blizzard click scripts. Blizzard's normal context menu may still appear. No keybinding setup is required.  The chart opens even before the first data download and displays a missing-data message. On login/reload, the chat reports the preview version and whether the chart initialized. `/nph status` shows chart/data initialization and the most recent Alt-right-click result. No AH replacement or trading automation. Manual AH scans are initiated exclusively from the Economy dashboard. Optional tooltip prices, local wealth tracking and crafting estimates can be enabled independently in NativeUI settings. The chart handles mouse hover at most 30 times per second only while the pointer is over the open plot.

Data by [Umbral Market](https://umbralmarket.com/forever) from Blizzard's Battle.net API. The chart uses copper per unit: daily minimum listed buyout for 7/30/90 days and hourly minimum listed buyout for 24 hours, not completed sales. Missing listings are gaps. History and current prices are for plain item IDs, not specific suffix variants. The chart displays the latest downloaded unit price, snapshot age and timestamp independently of the selected history period. Hover the plot for a crosshair and exact gold/silver/copper price. The 24-hour chart shows the timestamp in your local time; daily buckets show the UTC calendar date and daily minimum, not a fictional intraday timestamp. Missing intervals are identified rather than interpolated.

The companion downloads a whole auction house in two bulk data requests, plus market discovery. Daily history is available on the first successful sync. The 24-hour chart builds from hourly snapshots while the companion runs; the first sync has only one hourly point. This avoids thousands of item-specific requests. The provider may have fewer than 90 days of history. Data is decoded and prepared outside WoW; the addon loads compact strings and only decodes the chosen series when you open or change a chart.

### Economy (preview)

- Item tooltip: latest downloaded AH unit price, total for the actual hovered stack when its quantity is known, median of the observed daily low prices over the last seven UTC days, and a stale-price warning. Missing data and unlisted items are explicitly identified; `/nph status` reports whether the tooltip hook is installed. This is not a sales-weighted market median.
- Wealth: choose **Economy** in Blizzard’s minimap AddOn compartment (or `/nph`) to open the financial dashboard. Net worth and liquid gold share a chart with one time range selector. One high-contrast stacked allocation bar and aligned color-matched legend show the known asset distribution. Estimated net worth excludes unpriced assets and other untracked holdings; hover the valuation indicator for item names, quantities and locations, bank/AH cache times and excluded expired listings. Both windows use the native Combined Backpack portrait and metal border template, with a mostly opaque body and flat charts on the native panel background. Lines connect all real observations; hover reports recorded values only. History begins at installation and is stored locally per character and selected market. Open your bank and the auction house's own-auctions tab to populate those caches. Only unbound bag/bank items and active owned auctions are valued; sold auctions, mailbox proceeds, equipped gear, guild/account bank and unpriced items are not included. Cached bank and AH timestamps are shown; partial history samples are orange. Values are gross estimates using the downloaded plain-item lowest unit price, not guaranteed sale proceeds.
- Crafting: estimated net profit per craft is displayed on the right of each visible native recipe row, green for profit and red for loss. Material prices remain in item tooltips; Alt-right-click reagent or output icons opens the item inspector. Estimates use the default recipe schematic and required materials at AH replacement prices, less the AH commission (5% faction, 15% neutral). Variable output uses minimum yield, marked ≥. Missing or ambiguous prices are shown as a dash; optional allocations, deposits and sale probability are excluded. Rows are updated when recycled, with estimates cached per recipe for the current profession view.

All three features are optional. Inventory updates are debounced and event-driven; history records at most two samples per 15-minute bucket. No automatic AH scans, no auction posting, no remote character-data uploads. Preview 16 uses the Preview 9 companion binary. The Economy dashboard and contextual item inspector replace the tabbed window; crafting profit appears directly in the native recipe list. No custom keybindings, additional AH buttons or automatic popup windows. The dashboard has Scan AH and Import online history actions. Scan AH queries the native AH while it is open in a recognized faction capital, with a conservative 15-minute request cooldown; it processes up to 350 auctions or approximately 3 ms per batch. A successful scan updates all current valuations and charts without reload. Import online history reloads WoW to read the companion's download. The newest complete snapshot for the current market supplies the current unit prices; an item absent from it is not silently assigned an older price. Local scan observations are retained for 24 hours and daily lows for 90 days in per-character SavedVariables. Local and online history are combined by timestamp/day; the companion is optional when the game market can be identified. Local scans aggregate by base item ID, not suffix variants. Neutral and unrecognized AH locations are disabled in this preview. All money amounts use native coin textures. Dashboard chart ticks are rounded to readable currency amounts without redundant zero denominations. The dashboard uses one net worth headline and one liquid gold allocation value; their colors identify the curves. Hover a recorded point for values and the saved valuation reason. Older incomplete observations do not contain reasons and are explicitly identified as such. Window positions are saved separately. The inspector's Copy market link action reveals and selects the URL for manual copying; no external browser launch is attempted.

### Companion (Windows)

Players do not need Go, Git, a terminal or a build environment.

1. Install the two addon folders from the Price History branch in your WoW Forever AddOns folder.
2. Start the prebuilt **NativeUI-PriceHistory.exe** (distributed separately) by double-clicking it. It searches standard WoW installation paths; if necessary, paste the installed addon folder path.
3. Leave the window open or minimized. After the first successful download, reload WoW. The default market is EU / Normal / Horde. Press **Enter** in the companion to request an update; it downloads new bulk data at most once per hour, including across restarts. During the cooldown it restores the latest cached download and shows when the next online update is allowed.
4. Alt + right-click an auction browse result or supported inventory item. The dashboard's **Import online history** button imports the companion download by reloading WoW and reopens the dashboard. If no data is available, the window displays a missing-data message.

No Blizzard credentials or other third-party software are needed. The executable is portable. Run only one companion instance at a time. WoW loads the newly downloaded Data.lua on login or /reload, not while Lua files are already loaded. The persistent hourly cache, request state and last successful download are stored in the OS user cache directory (Windows: %LOCALAPPDATA%\\NativeUI\\PriceHistory). The companion copies existing legacy caches on first start; start it before replacing the old addon directory so existing files can be migrated. Data.lua in the addon directory is only an export. While the companion is running, it checks the export every five seconds and restores missing/replaced data from the external cache without making additional API requests. Reload WoW after the restore. If all old cache files were already deleted, the next successful sync recreates them. Do not start a second copy of the companion. Provider data is an hourly snapshot, not a direct real-time in-game AH query. The preview executable is not digitally signed and has not been tested on a live Windows/WoW installation.

Developer-only source and build instructions: [tools/pricehistory](tools/pricehistory/README.md).

Preview: the maintainer confirmed the previous version's chart and inventory interaction in the live Forever client. The contextual dashboard, inspector and recipe-list integration in preview 16 still need live validation.
