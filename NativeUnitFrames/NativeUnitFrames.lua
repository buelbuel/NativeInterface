-- Compact, portrait-free unit frames for WoW Forever (Interface 16001)
-- Built on oUF (secure unit templates + secret-safe elements) and LibEditMode.
local _, ns = ...
local oUF = ns.oUF
local LEM = ns.LibEditMode
local unpack = unpack or table.unpack

local WHITE = "Interface\\Buttons\\WHITE8X8"
local BG_COLOR = { 0.055, 0.048, 0.038, 0.92 }
local TRACK_COLOR = { 0.11, 0.095, 0.078, 0.85 }
local DIVIDER_COLOR = { 0.08, 0.06, 0.04, 1 }

local BORDER_COLORS = {
    default   = { 0.48, 0.35, 0.19, 1 },
    elite     = { 0.85, 0.66, 0.30, 1 },
    worldboss = { 1.00, 0.78, 0.38, 1 },
    rare      = { 0.72, 0.74, 0.78, 1 },
    rareelite = { 0.78, 0.80, 0.84, 1 },
    threat    = { 0.85, 0.22, 0.18, 1 },
}

local UNIT_CONFIG = {
    player = {
        label = "Player Frame",
        width = 208,
        height = 40,
        powerHeight = 9,
        defaultPos = { point = "CENTER", x = -250, y = -160 },
        showPowerText = true,
        isPrimary = true,
    },
    target = {
        label = "Target Frame",
        width = 208,
        height = 40,
        powerHeight = 9,
        defaultPos = { point = "CENTER", x = 250, y = -160 },
        showPowerText = true,
        showAuras = true,
        showCastbar = true,
        isPrimary = true,
    },
    focus = {
        label = "Focus Frame",
        width = 184,
        height = 36,
        powerHeight = 8,
        defaultPos = { point = "CENTER", x = -250, y = -80 },
        showPowerText = true,
        showAuras = true,
        showCastbar = true,
        isPrimary = true,
    },
    pet = {
        label = "Pet Frame",
        width = 130,
        height = 26,
        powerHeight = 4,
        defaultPos = { point = "CENTER", x = -289, y = -202 },
    },
    targettarget = {
        label = "Target of Target",
        width = 130,
        height = 26,
        powerHeight = 4,
        defaultPos = { point = "CENTER", x = 289, y = -202 },
    },
    focustarget = {
        label = "Focus Target",
        width = 130,
        height = 26,
        powerHeight = 4,
        defaultPos = { point = "CENTER", x = -289, y = -118 },
    },
}

local SPAWN_ORDER = { "player", "target", "focus", "pet", "targettarget", "focustarget" }

local spawnedFrames = {}
local currentLayout = "Modern"
local pendingLayoutApply = false
local editingPreview = false

local function PixelSnap(tex)
    if tex.SetSnapToPixelGrid then tex:SetSnapToPixelGrid(false) end
    if tex.SetTexelSnappingBias then tex:SetTexelSnappingBias(0) end
    return tex
end

local function CreateBorder(frame)
    local b = {}
    for _, side in ipairs({ "top", "bottom", "left", "right" }) do
        b[side] = PixelSnap(frame:CreateTexture(nil, "OVERLAY", nil, 3))
        b[side]:SetColorTexture(unpack(BORDER_COLORS.default))
    end
    b.top:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
    b.top:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 0)
    b.top:SetHeight(1)

    b.bottom:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, 0)
    b.bottom:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)
    b.bottom:SetHeight(1)

    b.left:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
    b.left:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, 0)
    b.left:SetWidth(1)

    b.right:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 0)
    b.right:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)
    b.right:SetWidth(1)

    function b:SetColor(color)
        local r, g, bl, a = color[1], color[2], color[3], color[4] or 1
        self.top:SetColorTexture(r, g, bl, a)
        self.bottom:SetColorTexture(r, g, bl, a)
        self.left:SetColorTexture(r, g, bl, a)
        self.right:SetColorTexture(r, g, bl, a)
    end
    return b
end

local function UpdateFrameBorder(self)
    if not self.NativeBorder or not self.unit then return end
    local unit = self.unit
    local threat = UnitThreatSituation and UnitThreatSituation(unit)
    if threat and (not issecretvalue or not issecretvalue(threat)) and threat >= 2 then
        self.NativeBorder:SetColor(BORDER_COLORS.threat)
        return
    end
    local classif = UnitClassification and UnitClassification(unit)
    if classif and BORDER_COLORS[classif] then
        self.NativeBorder:SetColor(BORDER_COLORS[classif])
        return
    end
    self.NativeBorder:SetColor(BORDER_COLORS.default)
end

-- Secret-safe tags built on Forever's C-side formatters (AbbreviateNumbers,
-- UnitHealthPercent with CurveConstants.ScaleTo100, and non-secret status checks).
local function RegisterTags()
    if not (oUF and oUF.Tags and oUF.Tags.Methods) then return end

    oUF.Tags.Methods["nativeui:hp"] = function(unit)
        if not UnitIsConnected(unit) then
            return "Offline"
        elseif UnitIsDead(unit) then
            return "Dead"
        elseif UnitIsGhost(unit) then
            return "Ghost"
        end
        local hp = UnitHealth(unit)
        if AbbreviateNumbers then
            return AbbreviateNumbers(hp)
        end
        return hp
    end
    oUF.Tags.Events["nativeui:hp"] = "UNIT_HEALTH UNIT_MAXHEALTH UNIT_CONNECTION"

    oUF.Tags.Methods["nativeui:pp"] = function(unit)
        if not UnitIsConnected(unit) or UnitIsDeadOrGhost(unit) then
            return ""
        end
        local pp = UnitPower(unit)
        if AbbreviateNumbers then
            return AbbreviateNumbers(pp)
        end
        return pp
    end
    oUF.Tags.Events["nativeui:pp"] = "UNIT_POWER_UPDATE UNIT_POWER_FREQUENT UNIT_MAXPOWER UNIT_DISPLAYPOWER UNIT_CONNECTION"
end

local function EnsureDB()
    NativeUnitFramesDB = type(NativeUnitFramesDB) == "table" and NativeUnitFramesDB or {}
    NativeUnitFramesDB.layouts = type(NativeUnitFramesDB.layouts) == "table" and NativeUnitFramesDB.layouts or {}
    return NativeUnitFramesDB
end

local function GetUnitSettings(layoutName, unit)
    local db = EnsureDB()
    local layout = db.layouts[layoutName]
    if not layout then
        layout = {}
        db.layouts[layoutName] = layout
    end
    local saved = layout[unit]
    if not saved then
        local cfg = UNIT_CONFIG[unit]
        saved = {
            point = cfg.defaultPos.point,
            x = cfg.defaultPos.x,
            y = cfg.defaultPos.y,
            scale = 100,
            width = cfg.width,
        }
        layout[unit] = saved
    end
    return saved
end

local function ApplyUnitLayout(unit)
    local frame = spawnedFrames[unit]
    local cfg = UNIT_CONFIG[unit]
    if not frame or not cfg then return end
    if InCombatLockdown() then
        pendingLayoutApply = true
        return
    end
    local saved = GetUnitSettings(currentLayout, unit)
    local w = saved.width or cfg.width
    frame:SetScale((saved.scale or 100) / 100)
    frame:SetWidth(w)
    if frame.Health then
        if frame.Health.HealingAll then frame.Health.HealingAll:SetWidth(w) end
        if frame.Health.DamageAbsorb then frame.Health.DamageAbsorb:SetWidth(w) end
    end
    if frame.Castbar then
        local castHeight = (unit == "target") and 14 or 12
        frame.Castbar:SetWidth(math.max(40, w - castHeight - 2))
    end
    if frame.Auras then
        frame.Auras:SetWidth(w)
        if frame.Auras.SetFlowLayoutMaximumLineSize then
            frame.Auras:SetFlowLayoutMaximumLineSize(w)
        end
    end
    frame:ClearAllPoints()
    frame:SetPoint(saved.point or cfg.defaultPos.point, UIParent, saved.point or cfg.defaultPos.point, saved.x or cfg.defaultPos.x, saved.y or cfg.defaultPos.y)
end

local function ApplyAllLayouts()
    if InCombatLockdown() then
        pendingLayoutApply = true
        return
    end
    pendingLayoutApply = false
    for _, unit in ipairs(SPAWN_ORDER) do
        ApplyUnitLayout(unit)
    end
end

local function SetEditModePreview(active)
    if InCombatLockdown() then
        pendingLayoutApply = true
        return
    end
    editingPreview = active
    for _, unit in ipairs(SPAWN_ORDER) do
        local frame = spawnedFrames[unit]
        if frame and unit ~= "player" then
            if active then
                if UnregisterUnitWatch then UnregisterUnitWatch(frame) end
                frame:Show()
            else
                if RegisterUnitWatch then RegisterUnitWatch(frame) end
                if UnitExists and not UnitExists(unit) then
                    frame:Hide()
                end
            end
        end
    end
end

local function SetupPlayerReadyCheck(self)
    local rc = self.Health:CreateTexture(nil, "OVERLAY", nil, 4)
    rc:SetSize(16, 16)
    rc:SetPoint("CENTER", self.Health, "CENTER", 0, 0)
    rc:Hide()

    local function RefreshReadyCheck(_, event)
        if not GetReadyCheckStatus then return end
        local status = GetReadyCheckStatus("player")
        if status == "ready" then
            rc:SetAtlas("UI-LFG-ReadyMark-Raid")
            rc:Show()
        elseif status == "notready" then
            rc:SetAtlas("UI-LFG-DeclineMark-Raid")
            rc:Show()
        elseif status == "waiting" then
            rc:SetAtlas("UI-LFG-PendingMark-Raid")
            rc:Show()
        else
            rc:Hide()
        end
        if event == "READY_CHECK_FINISHED" and C_Timer and C_Timer.After then
            C_Timer.After(6, function() rc:Hide() end)
        end
    end

    self:RegisterEvent("READY_CHECK", RefreshReadyCheck, true)
    self:RegisterEvent("READY_CHECK_CONFIRM", RefreshReadyCheck, true)
    self:RegisterEvent("READY_CHECK_FINISHED", RefreshReadyCheck, true)
    self.PlayerReadyCheck = rc
end

local function BuildUnitFrame(self, unit)
    local cfg = UNIT_CONFIG[unit]
    if not cfg then return end

    self:RegisterForClicks("AnyUp")
    self:SetScript("OnEnter", UnitFrame_OnEnter)
    self:SetScript("OnLeave", UnitFrame_OnLeave)
    self:SetSize(cfg.width, cfg.height)
    self:SetClampedToScreen(true)

    local bg = PixelSnap(self:CreateTexture(nil, "BACKGROUND", nil, -1))
    bg:SetAllPoints(self)
    bg:SetColorTexture(unpack(BG_COLOR))
    self.NativeBG = bg

    self.NativeBorder = CreateBorder(self)

    -- Power bar at bottom, 1px divider, Health fills remaining height.
    local power = CreateFrame("StatusBar", nil, self)
    power:SetStatusBarTexture(WHITE)
    power:SetPoint("BOTTOMLEFT", self, "BOTTOMLEFT", 1, 1)
    power:SetPoint("BOTTOMRIGHT", self, "BOTTOMRIGHT", -1, 1)
    power:SetHeight(cfg.powerHeight)
    power.frequentUpdates = true
    power.colorPower = true
    power.colorDisconnected = true
    power.colorTapping = true
    power.displayAltPower = (unit == "player")

    local powerBG = PixelSnap(power:CreateTexture(nil, "BACKGROUND"))
    powerBG:SetAllPoints(power)
    powerBG:SetColorTexture(unpack(TRACK_COLOR))
    power.bg = powerBG
    self.Power = power

    local divider = PixelSnap(self:CreateTexture(nil, "ARTWORK", nil, 1))
    divider:SetPoint("BOTTOMLEFT", power, "TOPLEFT", 0, 0)
    divider:SetPoint("BOTTOMRIGHT", power, "TOPRIGHT", 0, 0)
    divider:SetHeight(1)
    divider:SetColorTexture(unpack(DIVIDER_COLOR))

    local health = CreateFrame("StatusBar", nil, self)
    health:SetStatusBarTexture(WHITE)
    health:SetPoint("TOPLEFT", self, "TOPLEFT", 1, -1)
    health:SetPoint("TOPRIGHT", self, "TOPRIGHT", -1, -1)
    health:SetPoint("BOTTOMLEFT", divider, "TOPLEFT", 0, 0)
    health:SetPoint("BOTTOMRIGHT", divider, "TOPRIGHT", 0, 0)
    health.colorDisconnected = true
    health.colorTapping = true
    health.colorClass = true
    health.colorReaction = true
    health.colorHealth = true
    if unit == "pet" then
        health.colorHappiness = true
    end

    local healthBG = PixelSnap(health:CreateTexture(nil, "BACKGROUND"))
    healthBG:SetAllPoints(health)
    healthBG:SetColorTexture(unpack(TRACK_COLOR))
    health.bg = healthBG

    -- Native heal prediction & absorb overlays (secret-safe via oUF).
    local healAll = CreateFrame("StatusBar", nil, health)
    healAll:SetPoint("TOP")
    healAll:SetPoint("BOTTOM")
    healAll:SetPoint("LEFT", health:GetStatusBarTexture(), "RIGHT")
    healAll:SetWidth(cfg.width)
    healAll:SetStatusBarTexture(WHITE)
    healAll:SetStatusBarColor(0.25, 0.78, 0.45, 0.35)
    health.HealingAll = healAll

    local absorb = CreateFrame("StatusBar", nil, health)
    absorb:SetPoint("TOP")
    absorb:SetPoint("BOTTOM")
    absorb:SetPoint("LEFT", healAll:GetStatusBarTexture(), "RIGHT")
    absorb:SetWidth(cfg.width)
    absorb:SetStatusBarTexture(WHITE)
    absorb:SetStatusBarColor(0.75, 0.85, 1.0, 0.35)
    health.DamageAbsorb = absorb

    self.Health = health

    -- Text overlay frame above bars.
    local overlay = CreateFrame("Frame", nil, health)
    overlay:SetAllPoints(health)
    overlay:SetFrameLevel(health:GetFrameLevel() + 2)

    local nameText = overlay:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    nameText:SetJustifyH("LEFT")
    nameText:SetWordWrap(false)
    nameText:SetPoint("LEFT", overlay, "LEFT", 5, 0)

    local hpText = overlay:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
    hpText:SetJustifyH("RIGHT")
    hpText:SetPoint("RIGHT", overlay, "RIGHT", -5, 0)
    nameText:SetPoint("RIGHT", hpText, "LEFT", -6, 0)

    if cfg.isPrimary then
        self:Tag(nameText, "[difficulty][smartlevel]|r [name]")
        self:Tag(hpText, "[nativeui:hp] [perhp]%")
    else
        self:Tag(nameText, "[name]")
        self:Tag(hpText, "[perhp]%")
    end

    if cfg.showPowerText then
        local ppText = power:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
        ppText:SetJustifyH("RIGHT")
        ppText:SetPoint("RIGHT", power, "RIGHT", -5, 0)
        self:Tag(ppText, "[nativeui:pp]")
    end

    -- Indicators anchored cleanly to frame edges (no floating portrait gaps).
    local raidTarget = overlay:CreateTexture(nil, "OVERLAY", nil, 4)
    raidTarget:SetSize(14, 14)
    raidTarget:SetPoint("CENTER", self, "TOP", 0, 1)
    self.RaidTargetIndicator = raidTarget

    if cfg.isPrimary then
        local leader = overlay:CreateTexture(nil, "OVERLAY", nil, 3)
        leader:SetSize(12, 12)
        leader:SetPoint("BOTTOMLEFT", self, "TOPLEFT", 2, 1)
        self.LeaderIndicator = leader

        local role = overlay:CreateTexture(nil, "OVERLAY", nil, 3)
        role:SetSize(12, 12)
        role:SetPoint("LEFT", leader, "RIGHT", 2, 0)
        self.GroupRoleIndicator = role

        local pvp = overlay:CreateTexture(nil, "OVERLAY", nil, 3)
        pvp:SetSize(16, 16)
        if unit == "player" then
            pvp:SetPoint("RIGHT", self, "LEFT", -2, 0)
        else
            pvp:SetPoint("LEFT", self, "RIGHT", 2, 0)
        end
        self.PvPIndicator = pvp
    end

    if unit == "player" then
        local combat = overlay:CreateTexture(nil, "OVERLAY", nil, 4)
        combat:SetSize(14, 14)
        combat:SetPoint("BOTTOMLEFT", self, "BOTTOMLEFT", -6, -4)
        self.CombatIndicator = combat

        local resting = overlay:CreateTexture(nil, "OVERLAY", nil, 4)
        resting:SetSize(14, 14)
        resting:SetPoint("TOPLEFT", self, "TOPLEFT", -6, 6)
        self.RestingIndicator = resting

        SetupPlayerReadyCheck(self)
    elseif unit == "target" then
        local quest = overlay:CreateTexture(nil, "OVERLAY", nil, 4)
        quest:SetSize(14, 14)
        quest:SetPoint("BOTTOMRIGHT", self, "TOPRIGHT", -2, 1)
        self.QuestIndicator = quest
    end

    -- Classification & threat border color updates.
    self:RegisterEvent("UNIT_CLASSIFICATION_CHANGED", UpdateFrameBorder)
    self:RegisterEvent("UNIT_THREAT_SITUATION_UPDATE", UpdateFrameBorder)
    if unit == "target" then
        self:RegisterEvent("PLAYER_TARGET_CHANGED", UpdateFrameBorder, true)
    elseif unit == "focus" then
        self:RegisterEvent("PLAYER_FOCUS_CHANGED", UpdateFrameBorder, true)
    end
    UpdateFrameBorder(self)

    -- Compact native Castbar on target and focus (leave PlayerCastingBarFrame to Blizzard Edit Mode).
    if cfg.showCastbar then
        local castHeight = (unit == "target") and 14 or 12
        local castbar = CreateFrame("StatusBar", nil, self)
        castbar:SetStatusBarTexture(WHITE)
        castbar:SetStatusBarColor(0.76, 0.56, 0.24, 1)
        castbar:SetSize(cfg.width - castHeight - 2, castHeight)
        castbar:SetPoint("TOPLEFT", self, "BOTTOMLEFT", castHeight + 2, -4)
        castbar.timeToHold = 0.2

        local cbBG = PixelSnap(castbar:CreateTexture(nil, "BACKGROUND"))
        cbBG:SetAllPoints(castbar)
        cbBG:SetColorTexture(unpack(BG_COLOR))
        castbar.bg = cbBG
        castbar.NativeBorder = CreateBorder(castbar)

        local icon = castbar:CreateTexture(nil, "ARTWORK")
        icon:SetSize(castHeight, castHeight)
        icon:SetPoint("RIGHT", castbar, "LEFT", -2, 0)
        icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        castbar.Icon = icon

        local text = castbar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        text:SetPoint("LEFT", castbar, "LEFT", 4, 0)
        text:SetJustifyH("LEFT")
        text:SetWordWrap(false)
        castbar.Text = text

        local timeText = castbar:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
        timeText:SetPoint("RIGHT", castbar, "RIGHT", -4, 0)
        timeText:SetJustifyH("RIGHT")
        text:SetPoint("RIGHT", timeText, "LEFT", -4, 0)
        castbar.Time = timeText

        self.Castbar = castbar
    end

    -- Native CustomAuraContainerTemplate auras on target and focus via oUF.
    if cfg.showAuras and type(self.CreateAurasElement) == "function" then
        local auras = self:CreateAurasElement({
            initialAnchor = "TOPLEFT",
            growthX = "RIGHT",
            growthY = "DOWN",
            layoutLimit = cfg.width,
        })
        local yOffset = cfg.showCastbar and -22 or -4
        auras:SetPoint("TOPLEFT", self, "BOTTOMLEFT", 0, yOffset)
        auras:SetSize(cfg.width, 44)
        auras.size = (unit == "target") and 20 or 18
        auras.elementSpacing = 3
        auras.lineSpacing = 3
        auras.groupSpacing = 6
        auras.showCount = true
        auras.showDebuffBorder = true
        auras.showStealableBorder = true
        auras:AddGroup("HARMFUL", { maxFrameCount = 16 })
        auras:AddGroup("HELPFUL", { maxFrameCount = 16 })
        self.Auras = auras
    end
end

local function RegisterEditMode(frame, unit)
    local cfg = UNIT_CONFIG[unit]
    if not (LEM and LEM.AddFrame and cfg) then return end

    LEM:AddFrame(frame, function(_, layoutName, point, x, y)
        currentLayout = layoutName or currentLayout
        local saved = GetUnitSettings(currentLayout, unit)
        saved.point, saved.x, saved.y = point, x, y
    end, cfg.defaultPos, cfg.label)

    if LEM.AddFrameSettings and LEM.SettingType then
        LEM:AddFrameSettings(frame, {
            {
                name = "Scale",
                kind = LEM.SettingType.Slider,
                default = 100,
                minValue = 75,
                maxValue = 150,
                valueStep = 5,
                formatter = function(v) return v .. "%" end,
                get = function(layoutName)
                    return GetUnitSettings(layoutName or currentLayout, unit).scale or 100
                end,
                set = function(layoutName, value)
                    currentLayout = layoutName or currentLayout
                    GetUnitSettings(currentLayout, unit).scale = value
                    ApplyUnitLayout(unit)
                end,
            },
            {
                name = "Width",
                kind = LEM.SettingType.Slider,
                default = cfg.width,
                minValue = math.max(90, cfg.width - 60),
                maxValue = cfg.width + 100,
                valueStep = 4,
                get = function(layoutName)
                    return GetUnitSettings(layoutName or currentLayout, unit).width or cfg.width
                end,
                set = function(layoutName, value)
                    currentLayout = layoutName or currentLayout
                    GetUnitSettings(currentLayout, unit).width = value
                    ApplyUnitLayout(unit)
                end,
            },
        })
    end
end

local function Initialize()
    if not oUF then return end
    RegisterTags()
    oUF:RegisterStyle("NativeUnitFrames", BuildUnitFrame)
    oUF:SetActiveStyle("NativeUnitFrames")

    for _, unit in ipairs(SPAWN_ORDER) do
        local frame = oUF:Spawn(unit, "NativeUnitFrames_" .. unit)
        spawnedFrames[unit] = frame
        RegisterEditMode(frame, unit)
    end

    if LEM and LEM.RegisterCallback then
        LEM:RegisterCallback("layout", function(layoutName)
            currentLayout = layoutName or "Modern"
            ApplyAllLayouts()
        end)
        LEM:RegisterCallback("enter", function()
            SetEditModePreview(true)
        end)
        LEM:RegisterCallback("exit", function()
            SetEditModePreview(false)
        end)
    end

    ApplyAllLayouts()
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("PLAYER_LOGIN")
loader:RegisterEvent("PLAYER_REGEN_ENABLED")
loader:SetScript("OnEvent", function(self, event)
    if event == "PLAYER_LOGIN" then
        self:UnregisterEvent("PLAYER_LOGIN")
        Initialize()
    elseif event == "PLAYER_REGEN_ENABLED" and pendingLayoutApply then
        ApplyAllLayouts()
        if not editingPreview then
            SetEditModePreview(false)
        end
    end
end)

ns.UnitConfig = UNIT_CONFIG
ns.SpawnedFrames = spawnedFrames
ns.ApplyAllLayouts = ApplyAllLayouts
