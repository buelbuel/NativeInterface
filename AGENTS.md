# NativeUI development rules

Target WoW Forever (16001). Fix broken login, visibility or configuration before
adding features. Keep changes small and use established addon patterns. Preserve
native controls, visual design, existing saved variables and Edit Mode layouts.

## Source first

* Read the relevant Forever FrameXML, XML templates and generated API
  documentation before using or changing an API. Record the source revision
  and paths in the review. Check assertions, required arguments, return values,
  secure delegates, combat restrictions and secret values. Retail behavior
  alone is insufficient.
* Trace TOC order, namespaces and event timing through the actual vendored
  libraries. Recheck oUF's Spawn and DisableBlizzard before any library update.
  Keep Blizzard frames operational until the replacements are ready.
* Keep errors actionable. Preserve the Lua error and stack, isolate optional
  module failures and provide on-demand diagnostics. Avoid polling, speculative
  compatibility code, and silent exception handlers.

## Evidence and acceptance

* Run `bash tests/check.sh` for Lua 5.1 syntax, independent saved-variable
  migration and ZIP checks. Keep GitHub Actions focused on these checks and
  artifact distribution. Do not build or maintain a simulated WoW runtime,
  permissive widget stubs or mock-heavy regression suites.
* Validate changes in the running Forever client using the relevant README
  checklist. Check a fresh installation and an upgrade, each affected module
  alone with the core and the complete suite. Include login, reload, combat,
  Edit Mode and interactions with disabled modules.
* Report source inspection, offline checks and live observations separately.
  Only live-client validation can establish acceptance. Record build, module
  selection, layout, reproduction steps, first Lua error and `/nativeui status`
  for regressions. If the client is unavailable, state which checks remain
  open. Keep this release in draft until the owner validates it in-game.
