-- Run from NativeSquareMinimap directory: lua tests/run.lua
local unpack = table.unpack or unpack
local count = 0
local createdFrames, createdTextures, registeredEvents, listeners
local combatLocked = false

local function makeRegion(kind)
    local r = {
        kind = kind,
        points = {},
        alpha = 1,
        shown = true,
        scale = 1,
        width = 198,
        height = 198,
        cx = 1000,
        cy = 700,
        scripts = {},
        children = {},
    }
    function r:IsObjectType(t) return t == self.kind end
    function r:GetName() return self.name end
    function r:IsShown() return self.shown end
    function r:Show() self.shown = true end
    function r:Hide() self.shown = false end
    function r:SetShown(v) self.shown = not not v end
    function r:SetAlpha(a) self.alpha = a end
    function r:GetAlpha() return self.alpha end
    function r:GetEffectiveScale() return self.scale end
    function r:GetWidth() return self.width end
    function r:GetHeight() return self.height end
    function r:GetSize() return self.width, self.height end
    function r:GetCenter() return self.cx, self.cy end
    function r:SetPoint(...) self.points[#self.points + 1] = { ... } end
    function r:ClearAllPoints() self.points = {} end
    function r:GetNumPoints() return #self.points end
    function r:GetPoint(i) return unpack(self.points[i or 1] or {}) end
    function r:SetAtlas(atlas, useAtlasSize) self.atlas = atlas; self.useAtlasSize = useAtlasSize end
    function r:SetMaskTexture(m) self.mask = m end
    function r:SetQuestBlobRingAlpha(a) self.questRingAlpha = a end
    function r:SetSnapToPixelGrid(v) self.snap = v end
    function r:SetTexelSnappingBias(v) self.bias = v end
    function r:GetChildren() return unpack(self.children) end
    function r:HasScript(s) return self.scripts[s] ~= nil end
    function r:GetScript(s) return self.scripts[s] end
    function r:SetScript(s, fn) self.scripts[s] = fn end
    function r:HookScript(s, fn)
        local prev = self.scripts[s]
        self.scripts[s] = function(...)
            if prev then prev(...) end
            fn(...)
        end
    end
    function r:RegisterEvent(e) registeredEvents[e] = true end
    function r:CreateTexture()
        local tex = makeRegion("Texture")
        createdTextures[#createdTextures + 1] = tex
        return tex
    end
    return r
end

local function reset()
    combatLocked = false
    createdFrames, createdTextures, registeredEvents, listeners = {}, {}, {}, {}
    NativeSquareMinimapDB = nil

    function InCombatLockdown() return combatLocked end
    function IsModifierKeyDown() return false end
    function GetCursorPosition() return 1090, 790 end
    function hooksecurefunc(obj, name, fn)
        local prev = obj[name]
        obj[name] = function(...)
            local res = prev(...)
            fn(...)
            return res
        end
    end
    function CreateFrame(kind)
        local f = makeRegion(kind)
        createdFrames[#createdFrames + 1] = f
        if kind == "Frame" then listeners[#listeners + 1] = f end
        return f
    end

    C_Timer = { After = function(_, fn) fn() end }
    C_EventUtils = { IsEventValid = function() return true end }
    C_AddOns = { IsAddOnLoaded = function(name) return name == "FakeAddon" end }
    Settings = nil
    LibStub = nil

    Minimap = makeRegion("Minimap")
    Minimap.scripts.OnMouseUp = function() end
    function Minimap:PingLocation(x, y) self.lastPing = { x, y } end

    MinimapBackdrop = makeRegion("Frame")
    MinimapCompassTexture = makeRegion("Texture")
    MinimapCompassTextureUnderlay = makeRegion("Texture")
    MinimapCluster = makeRegion("Frame")
    MinimapCluster.DielFrame = makeRegion("Frame")
    MinimapCluster.DielFrame.width = 26
    MinimapCluster.UpdateMinimapConfig = function() end
    MinimapCluster.SetEditModeScale = function() end
    MinimapCluster.SetHeaderUnderneath = function() end
    MinimapCluster.ApplyExternalEventURLButtonAnchor = function() end
    MinimapBackdrop.ExternalEventURLButton = makeRegion("Button")
    WorldMapFrame = makeRegion("Frame")
    WorldMapFrame.scripts.OnHide = function() end
    AddonCompartmentFrame = makeRegion("Button")
    AddonCompartmentFrame.UpdateDisplay = function(self) self.shown = true end

    local path = io.open("NativeUI_Minimap.lua", "r") and "NativeUI_Minimap.lua" or "NativeUI_Minimap/NativeUI_Minimap.lua"
    local chunk = assert(loadfile(path))
    dofile("../tests/core.lua")()
    chunk("NativeUI_Minimap")
    NativeSquareMinimapDB=NativeUIDB.modules.Minimap
end

local function test(name, fn)
    reset()
    fn()
    count = count + 1
    print("PASS " .. name)
end

test("sets square minimap shape, mask, and suppresses circular quest ring", function()
    assert(GetMinimapShape() == "SQUARE")
    assert(Minimap.mask == "Interface\\ChatFrame\\ChatFrameBackground")
    assert(Minimap.questRingAlpha == 0)
    assert(MinimapCompassTexture.alpha == 0)
    assert(MinimapCompassTextureUnderlay.alpha == 0)
end)

test("uses Blizzard native 8-piece square map border without custom TGA", function()
    assert(#createdTextures == 8, "expected 8 native border pieces")
    local expected = {
        ["battlefieldminimap-border-topleft"] = true,
        ["battlefieldminimap-border-topright"] = true,
        ["battlefieldminimap-border-bottomleft"] = true,
        ["battlefieldminimap-border-bottomright"] = true,
        ["battlefieldminimap-border-top"] = true,
        ["battlefieldminimap-border-bottom"] = true,
        ["battlefieldminimap-border-left"] = true,
        ["battlefieldminimap-border-right"] = true,
    }
    for _, tex in ipairs(createdTextures) do
        assert(expected[tex.atlas], "unexpected atlas: " .. tostring(tex.atlas))
        expected[tex.atlas] = nil
        assert(not tex.texture, "must not use a custom texture path")
    end
    assert(next(expected) == nil)
end)

test("snaps LibDBIcon and legacy launchers onto square perimeter and fires corner pings", function()
    local btn = makeRegion("Button")
    btn.name = "FakeAddonMinimapButton"
    btn.width, btn.height = 32, 32
    btn:SetPoint("CENTER", Minimap, "CENTER", 70, 70)
    btn.cx, btn.cy = 1070, 770
    Minimap.children = { btn }

    local ev = listeners[#listeners]
    ev.scripts.OnEvent(ev, "ADDON_LOADED", "NativeUI_Minimap")
    ev.scripts.OnEvent(ev, "PLAYER_LOGIN")

    local p, rel, rp, x, y = btn:GetPoint(1)
    assert(p == "CENTER" and rel == Minimap and rp == "CENTER")
    -- Square perimeter rim is width/2 + RIM = 99 + 6 = 105
    assert(math.abs(x - 105) < 0.01 and math.abs(y - 105) < 0.01)

    -- Corner click at (1090, 790) => offset (90, 90), outside r=99 circle but inside 99x99 half-box
    Minimap.scripts.OnMouseUp(Minimap, "LeftButton", false)
    assert(Minimap.lastPing and Minimap.lastPing[1] == 90 and Minimap.lastPing[2] == 90)
end)

test("defers compartment hide during combat and applies on regen", function()
    local ev = listeners[#listeners]
    ev.scripts.OnEvent(ev, "ADDON_LOADED", "NativeUI_Minimap")
    NativeSquareMinimapDB.hideCompartment = true
    combatLocked = true
    ev.scripts.OnEvent(ev, "PLAYER_ENTERING_WORLD")
    assert(AddonCompartmentFrame.shown == true)
    combatLocked = false
    ev.scripts.OnEvent(ev, "PLAYER_REGEN_ENABLED")
    assert(AddonCompartmentFrame.shown == false)
end)

print(("%d tests passed"):format(count))
