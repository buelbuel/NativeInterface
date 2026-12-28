# NativeInterface

Enhance Blizzard's interface without replacing it.

A feature should solve a concrete gameplay, usability or information problem.

Visual consistency is desirable within our own interfaces, but it does not justify expanding into unrelated Blizzard systems.

Do not turn every visible inconsistency into another development task.

## Development

- Keep this addon independently installable, versioned and releasable. Register its own Blizzard Settings category. Use local preferences, with Native by default. Follow the [visual reference](https://github.com/buelbuel/NativeSuite/blob/stabilization/independent-addons/docs/ui-style.md) for Modern where useful.
- No shared runtime, provider discovery, cross-addon settings, forced themes, global skins, compatibility layers or migration frameworks.
- Check Forever's FrameXML and API documentation. Prefer events and bounded updates. Preserve secure handlers and respect combat restrictions. A post-hook or delayed call cannot establish taint safety.
- Keep modules individually enabled and configurable under NativeInterface. Package the parent, Damage Meter, Minimap, Swing Timer and World Map as siblings.
- Action Bars is deferred. Leave secure buttons, their geometry, feedback, flyouts and click paths alone. No backdrop-only module.
- Keep Damage Meter changes at window level. Never hook or style pooled rows, register ScrollBox initialization callbacks or alter row interaction. Preserve the specIconID fix.
- Preserve the recovered map sources, terrain, masks and license. Continuous navigation is opt-in. Let Blizzard and each provider own pins, input, tooltips and passthrough. Require owner verification of map transitions and protected actions.

## Verification and delivery

- Use source review, Lua syntax checks and package inspection. No CI/CD, GitHub Actions, automated test suites, harnesses or benchmarks. Only the owner can verify live behavior in Forever. Keep critical reports open until then.
- Preserve historical releases and development branches. Never rewrite history or merge unverified changes. Package installable folders from the commit with git archive, matching the TOC version. Keep generated ZIPs, binaries and distribution artwork out of addon source packages.
