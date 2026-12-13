Native Unit Frames 1.0.0 — WoW Forever (Interface 16001)

ARCHITECTURE
Replaces the old portrait-clipping NativeSquareUnitFrames addon with proper
secure unit frames built on:
- oUF 14.3.2 (embedded in Libs/oUF, MIT license): native SecureUnitButtonTemplate
  click targeting/menus, RegisterUnitWatch, Forever 16001 secret-value handling,
  CustomAuraContainerTemplate auras, Forever PvP indicator support, and clean
  Blizzard frame suppression via SetRolesets("alwaysBlocked").
- LibEditMode (embedded in Libs/LibEditMode, namespaced, no LibStub required):
  integrates Player, Target, Focus, Pet, Target of Target, and Focus Target into
  Blizzard's native Edit Mode with snapping and per-layout Scale/Width settings
  without calling Blizzard's internal EditModeManagerFrame:RegisterSystemFrame.

INSTALL
Close the game. Remove any old NativeSquareUnitFrames folder from
World of Warcraft/_forever_/Interface/AddOns/, then copy NativeUnitFrames into
Interface/AddOns/. Open Edit Mode in-game to move or resize each frame.

OFFLINE VALIDATION
From the repository root, run `lua NativeUnitFrames/tests/run.lua` for the
standalone mock suite (style registration, spawning, Edit Mode layout callbacks,
secret-safe tags, classification/threat border updates, and combat deferral).
Live Forever client verification is still required for visual polish, auras,
castbars, combat targeting, and Edit Mode dragging/snapping.
