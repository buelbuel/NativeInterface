# NativeInterface

NativeInterface adds configurable controls to Blizzard’s interface in World of Warcraft: Forever.

- Manage buttons on a square minimap.
- Adjust action button borders, keybind labels and status indicators.
- Customize damage meter headers and backgrounds.
- Display separate, stacked or combined swing timers.

## Installation and use

Copy `NativeInterface` and the four `NativeInterface_*` folders into `Interface/AddOns`. Enable the parent and the modules you use. The damage meter and swing timer modules require their corresponding Blizzard features.

Open Settings → AddOns → NativeInterface with `/ni options`. Use Edit Mode for placement and `/ni` to check module status.

- Choose **Native** for Blizzard artwork or **Modern** for a thin neutral minimap border, compact charcoal damage meter with native combat rows, flat weapon-colored swing timers and square action icons with a thin neutral edge and compact keys. Presets affect loaded modules. You can customize each module afterward.
- The **Action Bars** and **Damage Meter** pages also offer their own Native / Modern presets. Keep Compact and Borderless action buttons or transparent and headerless meter options as individual overrides. Headerless meter menus are available by right-clicking empty meter space; row clicks remain native.
- Under **Minimap → Keep on minimap**, choose which launchers stay visible when consolidation is on. Uncheck a launcher to allow consolidation again. Buttons hidden by their own addon stay hidden.
- **Reset settings** restores the current module's defaults. On the main page it resets all loaded modules, including launcher exclusions. Module enablement and Edit Mode positions stay unchanged.

[Releases](https://github.com/buelbuel/NativeInterface/releases) · [NativeSuite](https://github.com/buelbuel/NativeSuite)
