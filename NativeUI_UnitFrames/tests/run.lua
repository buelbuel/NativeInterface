-- Run from repository root: lua NativeUI_UnitFrames/tests/run.lua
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
    function r:SetShown(v) self.shown = v end
    function r:SetAlpha(v) self.alpha = v end
    function r:SetTexture(v) self.texture = v end
    function r:SetText(v) self.text = v end
    function r:GetFont() return "Fonts/mock.ttf", 12, "" end
    function r:SetFont(font, size, flags) self.font, self.fontSize, self.fontFlags = font, size, flags end
    function r:SetMinMaxValues(min, max) self.min, self.max = min, max end
    function r:SetValue(v) self.value = v end
    function r:CreateMaskTexture() return makeRegion("MaskTexture") end
    function r:AddMaskTexture(mask) self.mask = mask end
    function r:RemoveMaskTexture(mask) assert(self.mask == mask); self.mask = nil end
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
    function r:Untag(fs) if self.tags then self.tags[fs] = nil end end
    function r:IsElementEnabled(name) return self[name] and not (self.disabled and self.disabled[name]) end
    function r:EnableElement(name)
        self.disabled = self.disabled or {}
        self.disabled[name] = nil
        self[name]:Show()
    end
    function r:DisableElement(name)
        self.disabled = self.disabled or {}
        self.disabled[name] = true
        self[name]:Hide()
    end
    function r:CreateAurasElement(opts)
        local a = makeRegion("AuraContainer")
        a.opts = opts
        a.groups = {}
        function a:AddGroup(filter, gopts)
            self.groups[#self.groups + 1] = { filter = filter, opts = gopts }
            return "Group" .. #self.groups
        end
        function a:SetAuraGroupEnabled(key, enabled)
            local group = assert(self.groups[tonumber(key:match("^Group(%d+)$"))])
            group.enabled = enabled
        end
        return a
    end
    return r
end

local function reset(savedDB)
    combatLocked = false
    eventFrames = {}
    registeredStyle, activeStyle = nil, nil
    spawnedUnits = {}
    lemFrames = {}
    lemCallbacks = {}
    unitWatchState = {}
    NativeUnitFramesDB = savedDB
    _G.unpack = unpack

    UIParent = makeRegion("Frame")
    Enum = {UnitIncomingHealClampMode={MissingHealth=0}, UnitDamageAbsorbClampMode={MissingHealth=0}}
    PERSONAL_RESOURCE_DISPLAY_DEFAULT_HEALTH_COLOR = {GetRGB=function() return 0.1,0.8,0.2 end}
    function SetPortraitTexture(tex, token, disableMasking)
        tex.token, tex.unmasked = token, disableMasking
    end
    function CopyTable(t)
        local out={}
        for k,v in pairs(t) do out[k]=type(v)=="table" and CopyTable(v) or v end
        return out
    end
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
    function UnitHealthMax() return 5000 end
    function UnitPowerMax() return 2000 end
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
            f.__unit = unit
            f.colors = {}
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

    local path = io.open("NativeUI_UnitFrames/NativeUI_UnitFrames.lua", "r") and "NativeUI_UnitFrames/NativeUI_UnitFrames.lua" or "NativeUI_UnitFrames.lua"
    local chunk = assert(loadfile(path))
    dofile("tests/core.lua")(ns.LibEditMode, {NativeUnitFramesDB=savedDB})
    chunk("NativeUI_UnitFrames", ns)
    NativeUnitFramesDB=NativeUIDB.modules.UnitFrames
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
        assert(f.Portrait and not f.Portrait.shown and not f:IsElementEnabled("Portrait"), "portrait must be hidden and disabled by default")
        assert(lemFrames[u] and lemFrames[u].settings and #lemFrames[u].settings >= 16)
    end
    assert(spawnedUnits.target.Auras and #spawnedUnits.target.Auras.groups == 2)
    assert(spawnedUnits.target.Castbar and spawnedUnits.focus.Castbar)
    assert(not spawnedUnits.player.Castbar, "leave PlayerCastingBarFrame to Blizzard Edit Mode")
    assert(spawnedUnits.player.CombatIndicator and spawnedUnits.player.RestingIndicator)
    assert(not spawnedUnits.pet.Health.colorHappiness, "pet green must respect the selected health color")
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

local function option(unit, name)
    for _, setting in ipairs(lemFrames[unit].settings) do
        if setting.name == name then return setting end
    end
    error("missing setting: " .. name)
end

local function set(unit, name, value, layout)
    option(unit, name).set(layout or "Modern", value)
end

test("PRD assets and native green are the default on every unit", function()
    for _, frame in pairs(spawnedUnits) do
        assert(frame.Health.barTex == "UI-HUD-CoolDownManager-Bar")
        assert(frame.Power.barTex == frame.Health.barTex)
        assert(frame.NativeHealthTrack.atlas == "UI-HUD-CoolDownManager-Bar-BG")
        assert(frame.NativePowerTrack.atlas == frame.NativeHealthTrack.atlas)
        assert(frame.Health.colorClass == false and frame.Health.colorReaction == false)
        assert(frame.NativeText.hpRight.fontFlags == "OUTLINE")
    end
    assert(spawnedUnits.player.NativeBorder.top.color[4] == 0)
end)

test("color, text format and geometry settings apply without changing other layouts", function()
    local f = spawnedUnits.player
    local h = f.height
    set("player", "Health color", "class")
    assert(f.Health.colorClass and not f.Health.colorReaction)
    set("player", "Health color", "reaction")
    assert(not f.Health.colorClass and f.Health.colorReaction)
    set("player", "Health text", "fraction")
    assert(f.tags[f.NativeText.hpRight] == "[nativeui:hp]/[nativeui:maxhp]")
    set("player", "Numbers", "full")
    assert(f.tags[f.NativeText.hpRight] == "[curhp]/[maxhp]")
    set("player", "Health text", "none")
    assert(not f.NativeText.hpLeft.shown and not f.NativeText.hpRight.shown)
    assert(f.tags[f.NativeText.hpRight] == nil)
    set("player", "Power bar", "hide")
    assert(not f.Power.shown and not f:IsElementEnabled("Power") and f.height < h)
    set("player", "Power bar", "show")
    assert(f.Power.shown and f:IsElementEnabled("Power"))
    set("player", "Health height", 25)
    assert(f.Health.height == 25)
    lemCallbacks.layout("Another")
    assert(f.Health.height == 20 and not f.Health.colorReaction)
    lemCallbacks.layout("Modern")
    assert(f.Health.height == 25 and f.Health.colorReaction)
    assert(option("player", "Health color").default == "native")
end)

test("optional portraits switch masks and reclaim layout width", function()
    local f = spawnedUnits.player
    local oldLeft = f.Health.points[1][4]
    set("player", "Portrait", "square")
    assert(f.Portrait.shown and f:IsElementEnabled("Portrait") and f.NativePortraitTrack.shown)
    assert(f.Health.points[1][4] > oldLeft and not f.Portrait.mask)
    set("player", "Portrait", "round")
    assert(f.Portrait.mask == f.NativePortraitMask and not f.NativePortraitTrack.shown)
    set("player", "Portrait", "none")
    assert(not f.Portrait.mask and not f.Portrait.shown and not f:IsElementEnabled("Portrait"))
    assert(f.Health.points[1][4] == oldLeft)
end)

test("preview, castbar, auras, indicators and secondary visibility", function()
    local f = spawnedUnits.target
    lemCallbacks.enter()
    assert(f.preview.shown and f.preview.cast.shown and f.preview.buff.shown and f.preview.debuff.shown)
    assert(f.Health.value == 75 and f.NativeText.name.text == "Target Frame")
    set("target", "Cast bar", "hide")
    assert(not f.preview.cast.shown)
    assert(not f:IsElementEnabled("Castbar") and not f.Castbar.shown)
    assert(f.Auras.points[1][5] == -5)
    set("target", "Buffs", "hide")
    assert(not f.preview.buff.shown and f.preview.debuff.shown)
    assert(f.Auras.shown and f.Auras.groups[1].enabled and not f.Auras.groups[2].enabled)
    set("target", "Debuffs", "hide")
    assert(not f:IsElementEnabled("Auras") and not f.Auras.shown)
    set("target", "Indicators", "hide")
    assert(not f:IsElementEnabled("QuestIndicator"))
    set("target", "Unit frame", "hide")
    assert(f.shown, "hidden units must remain editable in preview")
    lemCallbacks.exit()
    assert(not f.shown and unitWatchState.target == false)
    set("target", "Unit frame", "show")
    assert(unitWatchState.target == true)
end)

test("deferred preview changes survive combat", function(_, loader)
    local f = spawnedUnits.target
    combatLocked = true
    lemCallbacks.enter()
    set("target", "Health height", 33)
    assert(f.Health.height ~= 33 and unitWatchState.target == true)
    combatLocked = false
    loader.scripts.OnEvent(loader, "PLAYER_REGEN_ENABLED")
    assert(f.Health.height == 33 and unitWatchState.target == false and f.shown)
    lemCallbacks.exit()
    assert(unitWatchState.target == true)
end)

test("vehicle token, restricted threat and native portrait masking", function()
    local f=spawnedUnits.player
    assert(f.clicks[1]=="AnyUp")
    f.__unit="vehicle"
    UnitThreatSituation=function(token)
        assert(token=="vehicle")
        return setmetatable({__secret=true},{__lt=function() error("compared secret") end})
    end
    f:PostUpdate()
    assert(f.unit=="vehicle" and f.nativeUnit=="player")
    set("player","Portrait","square")
    f.Portrait:PostUpdate("vehicle",true)
    assert(f.Portrait.unmasked and not f.Portrait.mask)
    assert(f.Health.incomingHealOverflow==1 and f.Health.damageAbsorbClampMode==0)
    assert(f.Health.DamageAbsorb.width==f.width-f.Health.points[1][4]-7)
end)

test("max-only tags and absent unit preview follow constrained dimensions",function()
    local f=spawnedUnits.target
    lemCallbacks.enter()
    set("target","Text size",18)
    set("target","Power height",7)
    set("target","Health text","max")
    set("target","Power text","max")
    assert(f.tags[f.NativeText.hpRight]=="[nativeui:maxhp]" and f.NativeText.hpRight.text=="17400")
    assert(f.NativeText.ppRight.text=="13000" and f.NativeText.ppRight.fontSize < f.Power.height)
    set("target","Numbers","full")
    assert(f.tags[f.NativeText.ppRight]=="[maxpp]" and f.tags[f.NativeText.hpRight]=="[maxhp]")
    assert(f.Health.barColor[2]>f.Health.barColor[1])
    lemCallbacks.exit()
end)

test("a copied layout owns its own settings after rename and delete",function()
    set("focus","Width",228)
    lemCallbacks.create("Copy",4,"Modern")
    lemCallbacks.rename("Copy","Raid")
    lemCallbacks.layout("Raid")
    assert(spawnedUnits.focus.width==228)
    set("focus","Width",236,"Raid")
    lemCallbacks.layout("Modern")
    assert(spawnedUnits.focus.width==228)
    lemCallbacks.delete("Raid")
    assert(not NativeUnitFramesDB.layouts.Raid and not NativeUnitFramesDB.layouts.Copy)
end)

test("default secondary frames clear the primary bars and target cast lane", function()
    for secondary,primary in pairs({pet="player",targettarget="target",focustarget="focus"}) do
        local a,b=spawnedUnits[secondary],spawnedUnits[primary]
        local dx=math.abs(a.points[1][4]-b.points[1][4])
        local dy=math.abs(a.points[1][5]-b.points[1][5])
        assert(dx>=(a.width+b.width)/2 or dy>=(a.height+b.height)/2+16)
        if b.Castbar then assert(dx>=(a.width+b.width)/2) end
    end
end)

do
    local legacy = {layouts={Modern={target={auras="hide"},player={point="TOP", x=44, y=-55, width=220, scale=110}}}}
    reset(legacy)
    local f = spawnedUnits.player
    assert(f.width==220 and f.scale==1.1 and f.points[#f.points][4]==44)
    assert(not spawnedUnits.target.Auras.shown)
    set("target","Buffs","show")
    assert(not spawnedUnits.target.Auras.groups[1].enabled and spawnedUnits.target.Auras.groups[2].enabled)
    assert(legacy.layouts.Modern.player.portrait == "none")
    assert(legacy.layouts.Modern.player.healthColor == "native")
    count=count+1
    print("PASS old layout positions and scale survive migration")
end

print(("%d tests passed"):format(count))
