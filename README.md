# NativeInterface

NativeInterface adds configurable controls to Blizzard’s interface in World of Warcraft: Forever.

- Manage buttons on a square minimap.
- Adjust action button borders, keybind labels and status indicators.
- Customize damage meter headers and backgrounds.
- Display separate, stacked or combined swing timers.

## Installation and use

Copy `NativeInterface` and the four `NativeInterface_*` folders into `Interface/AddOns`. Enable the parent and the modules you use. The damage meter and swing timer modules require their corresponding Blizzard features.

Open Settings → AddOns → NativeSuite → NativeInterface with `/ni options`. Use Edit Mode for placement and `/ni` to check module status.

- Choose **Native**, **Minimal** or **Modern** once for all enabled modules. Minimal removes icon and map borders, reduces swing timers to thin fills and makes the meter transparent. Modern uses thin edges and charcoal surfaces. When NativeSkin is enabled, use `/nskin` to change appearance. Disable it and reload to restore your local choice.
- Text choices, range indicators, timer layout and header visibility remain independent. With the header hidden, right-click empty meter space for menus. Blizzard handles row clicks.
- Under **Minimap → Keep on minimap**, choose which launchers stay visible when consolidation is on. Uncheck a launcher to allow consolidation again. Buttons hidden by their own addon stay hidden.
- **Reset settings** restores the current module's defaults. On the main page it resets all loaded modules, including launcher exclusions. Module enablement and Edit Mode positions stay unchanged.

[Releases](https://github.com/buelbuel/NativeInterface/releases) · [NativeSuite](https://github.com/buelbuel/NativeSuite)
