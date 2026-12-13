-- Run from repository root: lua NativeUnitFrames/tests/run.lua
local unpack = table.unpack or unpack
local count = 0
local combatLocked = false
local eventFrames = {}
local registeredStyle, activeStyle
local spawnedUnits = {}
local lemFrames = {}
local lemCallbacks = {}
local unitWatchState = {}

local function makeRegion(kind)
    local r = {
        kind = kind,
        points = {},
        events = {},
        scripts = {},
        shown = true,
        scale = 1,
        width = 100,
        height = 30,
        frameLevel = 1,
        textures = {},
    }
    function r:SetAllPoints(rel) self.allPoints = rel or true end
    function r:SetPoint(...) self.points[#self.points + 1] = { ... } end
    function r:ClearAllPoints() self.points = {} end
    function r:SetSize(w, h) self.width, self.height = w, h end
    function r:SetWidth(w) self.width = w end
    function r:SetHeight(h) self.height = h end
    function r:GetWidth() return self.width end
    function r:GetHeight() return self.height end
    function r:SetScale(s) self.scale = s end
    function r:SetClampedToScreen(v) self.clamped = v end
    function r:SetFrameLevel(l) self.frameLevel = l end
    function r:GetFrameLevel() return self.frameLevel end
    function r:SetColorTexture(...) self.color = { ... } end
    function r:SetStatusBarTexture(t) self.barTex = t; self._tex = self._tex or makeRegion("Texture") end
    function r:GetStatusBarTexture() self._tex = self._tex or makeRegion("Texture"); return self._tex end
    function r:SetStatusBarColor(...) self.barColor = { ... } end
    function r:SetTexCoord(...) self.texCoord = { ... } end
    function r:SetAtlas(a) self.atlas = a end
    function r:SetJustifyH(j) self.justifyH = j end
    function r:SetWordWrap(w) self.wordWrap = w end
    function r:SetSnapToPixelGrid(v) self.snap = v end
    function r:SetTexelSnappingBias(v) self.bias = v end
    function r:Show() self.shown = true end
    function r:Hide() self.shown = false end
    function r:IsShown() return self.shown end
    function r:RegisterForClicks(...) self.clicks = { ... } end
    function r:RegisterEvent(e, fn) self.events[e] = fn or true end
    function r:UnregisterEvent(e) self.events[e] = nil end
    function r:SetScript(s, fn) self.scripts[s] = fn end
    function r:CreateTexture()
        local t = makeRegion("Texture")
        self.textures[#self.textures + 1] = t
        return t
    end
    function r:CreateFontString()
        return makeRegion("FontString")
    end
    function r:Tag(fs, str)
        self.tags = self.tags or {}
        self.tags[fs] = str
    end
    function r:CreateAurasElement(opts)
        local a = makeRegion("AuraContainer")
        a.opts = opts
        a.groups = {}
        function a:AddGroup(filter, gopts) self.groups[#self.groups + 1] = { filter = filter, opts = gopts } end
        return a
    end
    return r
end

local function reset()
    combatLocked = false
    eventFrames = {}
    registeredStyle, activeStyle = nil, nil
    spawnedUnits = {}
    lemFrames = {}
    lemCallbacks = {}
    unitWatchState = {}
    NativeUnitFramesDB = nil
    _G.unpack = unpack

    UIParent = makeRegion("Frame")
    CurveConstants = { ScaleTo100 = "SCALE_TO_100" }
    UnitFrame_OnEnter = function() end
    UnitFrame_OnLeave = function() end
    function InCombatLockdown() return combatLocked end
    function issecretvalue(v) return type(v) == "table" and v.__secret == true end
    function UnitIsConnected() return true end
    function UnitIsDead() return false end
    function UnitIsGhost() return false end
    function UnitIsDeadOrGhost() return false end
    function UnitHealth() return 4250 end
    function UnitPower() return 1800 end
    function AbbreviateNumbers(n) return tostring(n) end
    function UnitThreatSituation() return 0 end
    function UnitClassification(u) return u == "target" and "elite" or "normal" end
    function UnitExists(u) return u == "player" end
    function RegisterUnitWatch(f) unitWatchState[f.unit] = true end
    function UnregisterUnitWatch(f) unitWatchState[f.unit] = false end
    function CreateFrame(kind)
        local f = makeRegion(kind)
        if kind == "Frame" then eventFrames[#eventFrames + 1] = f end
        return f
    end

    local ns = {}
    ns.oUF = {
        Tags = { Methods = {}, Events = {} },
        RegisterStyle = function(_, name, fn) registeredStyle = { name = name, fn = fn } end,
        SetActiveStyle = function(_, name) activeStyle = name end,
        Spawn = function(_, unit, name)
            local f = makeRegion("Button")
            f.unit = unit
            f.name = name
            unitWatchState[unit] = true
            registeredStyle.fn(f, unit)
            spawnedUnits[unit] = f
            return f
        end,
    }
    ns.LibEditMode = {
        SettingType = { Slider = 1, Checkbox = 2, Dropdown = 3 },
        AddFrame = function(_, frame, cb, def, label)
            lemFrames[frame.unit] = { frame = frame, cb = cb, def = def, label = label }
        end,
        AddFrameSettings = function(_, frame, settings)
            lemFrames[frame.unit].settings = settings
        end,
        RegisterCallback = function(_, event, cb)
            lemCallbacks[event] = cb
        end,
    }

    local path = io.open("NativeUnitFrames/NativeUnitFrames.lua", "r") and "NativeUnitFrames/NativeUnitFrames.lua" or "NativeUnitFrames.lua"
    local chunk = assert(loadfile(path))
    chunk("NativeUnitFrames", ns)
    -- Fire PLAYER_LOGIN
    local loader = eventFrames[#eventFrames]
    loader.scripts.OnEvent(loader, "PLAYER_LOGIN")
    return ns, loader
end

local function test(name, fn)
    local ns, loader = reset()
    fn(ns, loader)
    count = count + 1
    print("PASS " .. name)
end

test("spawns all 6 portrait-free unit frames with oUF and registers Edit Mode", function(ns)
    assert(registeredStyle and registeredStyle.name == "NativeUnitFrames")
    assert(activeStyle == "NativeUnitFrames")
    for _, u in ipairs({ "player", "target", "focus", "pet", "targettarget", "focustarget" }) do
        local f = spawnedUnits[u]
        assert(f and f.Health and f.Power and f.NativeBorder, "missing core widgets on " .. u)
        assert(not f.Portrait, "must not create portrait widgets")
        assert(lemFrames[u] and lemFrames[u].settings and #lemFrames[u].settings == 2)
    end
    assert(spawnedUnits.target.Auras and #spawnedUnits.target.Auras.groups == 2)
    assert(spawnedUnits.target.Castbar and spawnedUnits.focus.Castbar)
    assert(not spawnedUnits.player.Castbar, "leave PlayerCastingBarFrame to Blizzard Edit Mode")
    assert(spawnedUnits.player.CombatIndicator and spawnedUnits.player.RestingIndicator)
    assert(spawnedUnits.pet.Health.colorHappiness == true)
end)

test("secret-safe tags format health/power and border reflects elite classification", function(ns)
    assert(ns.oUF.Tags.Methods["nativeui:hp"]("player") == "4250")
    assert(ns.oUF.Tags.Methods["nativeui:pp"]("player") == "1800")
    -- Target is mocked as elite -> gold border color (r > 0.8)
    assert(spawnedUnits.target.NativeBorder.top.color[1] > 0.8)
    -- Player is normal -> bronze border color (r < 0.6)
    assert(spawnedUnits.player.NativeBorder.top.color[1] < 0.6)
end)

test("Edit Mode enter/exit toggles hidden unit frame previews and persists per-layout positions", function(_, loader)
    lemCallbacks.enter()
    assert(unitWatchState.target == false and spawnedUnits.target.shown == true)
    lemFrames.target.cb(spawnedUnits.target, "RaidLayout", "CENTER", 310, -140)
    assert(NativeUnitFramesDB.layouts.RaidLayout.target.x == 310)
    lemCallbacks.exit()
    assert(unitWatchState.target == true and spawnedUnits.target.shown == false)

    -- Combat deferral on layout switch
    combatLocked = true
    lemCallbacks.layout("RaidLayout")
    assert(spawnedUnits.target.points[#spawnedUnits.target.points][4] ~= 310)
    combatLocked = false
    loader.scripts.OnEvent(loader, "PLAYER_REGEN_ENABLED")
    assert(spawnedUnits.target.points[#spawnedUnits.target.points][4] == 310)
end)

print(("%d tests passed"):format(count))
