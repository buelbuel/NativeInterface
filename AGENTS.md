# NativeUI

- Target WoW Forever (Interface 16001). Read the relevant [Forever FrameXML](https://github.com/Gethe/wow-ui-source/tree/forever/Interface/AddOns) and generated API documentation before changing native interactions.
- Let Blizzard own data, timing, positioning, visibility and Edit Mode layouts.
- Keep the core small and optional modules independent. Preserve current user settings.
- Prefer event-driven code. Avoid unnecessary polling, abstractions and dependencies.
- Check Lua syntax and verify behavior in the game. Exercise the affected module on its own with the core and with the full suite, including reload, combat and Edit Mode.
