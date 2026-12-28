# NativeInterface

NativeInterface adds configurable controls to Blizzard’s interface in World of Warcraft: Forever.

- Manage buttons on a square minimap.
- Optionally add a backdrop behind action bars. Blizzard retains all button art and feedback.
- Customize damage meter headers and backgrounds.
- Display separate, stacked or combined swing timers.
- Pan and zoom across outdoor zones on the original World Map canvas.

## Installation and use

Copy `NativeInterface` and the five `NativeInterface_*` folders into `Interface/AddOns`. Enable the parent and the modules you use. The damage meter and swing timer modules require their corresponding Blizzard features.

Open Settings → AddOns → NativeSuite → NativeInterface with `/ni options`. Use Edit Mode for placement and `/ni` to check module status.

- Choose **Native**, **Minimal** or **Modern** once for all enabled modules. Minimal reduces map decoration, reduces swing timers to thin fills and makes the meter transparent. Modern uses thin edges and charcoal surfaces. When NativeSkin is enabled, use `/nskin` to change appearance. Disable it and reload to restore your local choice.
- Map navigation, timer layout and header visibility remain independent. With the header hidden, right-click empty meter space for menus. Blizzard handles row clicks.
- **World Map → Continuous Zoom** is experimental and defaults off on new installs. It pauses wheel zoom in combat. High-Resolution Terrain adds detail at close range. Native, Minimal and Modern change the map frame separately from navigation. The recovered artwork uses [OpenMap data](NativeInterface_WorldMap/OpenMap-LICENSE.txt).
- **Action Bars → Bar background** defaults off. Uncheck it and reload for untouched bars. After an older version, replace the addon folders and reload before testing. Button and map taint still require [live verification](https://github.com/buelbuel/NativeSuite/blob/milestone/nativesuite-2/docs/stabilization-audit.md).
- Under **Minimap → Keep on minimap**, choose which launchers stay visible when consolidation is on. Uncheck a launcher to allow consolidation again. Buttons hidden by their own addon stay hidden.
- **Reset settings** restores the current module's defaults. On the main page it resets all loaded modules, including launcher exclusions. Module enablement and Edit Mode positions stay unchanged.

[Releases](https://github.com/buelbuel/NativeInterface/releases) · [NativeSuite](https://github.com/buelbuel/NativeSuite)
