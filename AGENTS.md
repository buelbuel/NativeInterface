# NativeInterface

- Read the NativeSuite repository’s AGENTS.md, docs/architecture.md and docs/ui-style.md. Coordinate first-party source changes across the suite while keeping each product independently installable.
- Target current WoW Forever. Inspect the matching FrameXML and API documentation. Keep Blizzard interactions, protected attributes, combat rows and restricted data paths intact. Defer protected work until after combat.
- Register directly under NativeSuite. Keep local theme choices separate from the optional NativeSkin override. Use one renderer path for Native, Minimal and Modern. Keep functional settings independent.
- Keep button, flyout and pin input code under Blizzard control. Include the parent and all five modules, World Map artwork and its data license in packages.
- Use relevant events. Avoid new polling, mandatory cores, migration code, adapters and simulated UI actions.
- The owner tests in game. Use Lua syntax and package inspection only. No CI/CD, automated test suites, harnesses or benchmarks. Package only installable folders. Never commit generated archives or repair historical releases.
