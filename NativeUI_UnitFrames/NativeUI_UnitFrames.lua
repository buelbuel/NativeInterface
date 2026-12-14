local UI = NativeUI
local store = UI.Register("UnitFrames")
if not store then return end
-- Native-style configurable unit frames for WoW Forever (Interface 16001)
-- Built on oUF (secure unit templates + secret-safe elements) and LibEditMode.
local _, ns = ...
local oUF = ns.oUF
local LEM = UI.EditMode
local unpack = unpack or table.unpack

local WHITE = UI.white
local BAR_ATLAS = UI.fill

local BORDER_COLORS = {
    default   = { 1, 1, 1, 1 },
    elite     = { 0.85, 0.66, 0.30, 1 },
    worldboss = { 1.00, 0.78, 0.38, 1 },
    rare      = { 0.72, 0.74, 0.78, 1 },
    rareelite = { 0.78, 0.80, 0.84, 1 },
}

local indices = Enum.EditModeUnitFrameSystemIndices
local UNIT_CONFIG = {
    player = {
        label = "Player Frame",
        width = 208,
        height = 40,
        powerHeight = 9,
        systemIndex = indices.Player,
        showPowerText = true,
        isPrimary = true,
    },
    target = {
        label = "Target Frame",
        width = 208,
        height = 40,
        powerHeight = 9,
        systemIndex = indices.Target,
        showPowerText = true,
        showAuras = true,
        castHeight = 14,
        isPrimary = true,
    },
    focus = {
        label = "Focus Frame",
        width = 184,
        height = 36,
        powerHeight = 8,
        systemIndex = indices.Focus,
        showPowerText = true,
        showAuras = true,
        castHeight = 12,
        isPrimary = true,
    },
    pet = {
        label = "Pet Frame",
        width = 130,
        height = 26,
        powerHeight = 4,
        systemIndex = indices.Pet,
    },
    targettarget = {
        label = "Target of Target",
        width = 130,
        height = 26,
        powerHeight = 4,
        systemIndex = indices.Target,
        dependent = true,
    },
    focustarget = {
        label = "Focus Target",
        width = 130,
        height = 26,
        powerHeight = 4,
        systemIndex = indices.Focus,
        dependent = true,
    },
}

local SPAWN_ORDER = { "player", "target", "focus", "pet", "targettarget", "focustarget" }

local spawnedFrames = {}
local nativeFrames = {}
local buildingUnit
local currentLayout = "Modern"
local pendingLayoutApply = false
local editingPreview = false

local PixelSnap = UI.Smooth

-- Match the PersonalResourceStatusBar XML; leave the status bar's color
-- and values under oUF ownership. Each track is independent of the fill.
local function NativeTrack(bar)
    bar:SetStatusBarTexture(BAR_ATLAS)
    PixelSnap(bar:GetStatusBarTexture())
    local track = PixelSnap(bar:CreateTexture(nil, "BACKGROUND"))
    return UI.Track(track, bar)
end

-- The native frame texture is centered on a 232 x 100 button. Sample it
-- in that coordinate space so transparent atlas padding stays out of layout.
local function CreateFrameArt(frame, rightPortrait)
    local atlas = rightPortrait and "UI-HUD-UnitFrame-Target-PortraitOn" or "UI-HUD-UnitFrame-Player-PortraitOn"
    local info = C_Texture.GetAtlasInfo(atlas)
    local trim = {}
    local function Coord(offset, size)
        return math.max(0, math.min(1, 0.5 + offset/size))
    end
    local function Slice(layer, x1, x2, y1, y2)
        local texture = PixelSnap(frame:CreateTexture(nil, layer, nil, 1))
        texture:SetAtlas(atlas)
        texture:SetTexCoord(Coord(x1-116, info.width), Coord(x2-116, info.width),
            Coord(y1-50, info.height), Coord(y2-50, info.height))
        trim[#trim+1] = texture
        return texture
    end

    -- Mirror the outer end of each well so it also closes cleanly when
    -- portraits are off. Keep the round bezel independent of bar width.
    local function Row(top, bottom)
        local edge = rightPortrait and 17 or 215
        local mid = rightPortrait and 83 or 149
        return {Slice("BACKGROUND", edge, mid, top, bottom),
                Slice("BACKGROUND", mid, edge, top, bottom)}
    end
    frame.HeaderArt = Row(24, 46)
    frame.HealthArt = Row(44, 62)
    frame.PowerArt = Row(59, 75)
    frame.RoundArt = rightPortrait and Slice("ARTWORK", 143, 211, 14, 82)
        or Slice("ARTWORK", 20, 88, 15, 83)
    frame.SquareArt = PixelSnap(frame:CreateTexture(nil, "ARTWORK", nil, 1))
    frame.SquareArt:SetAtlas("UI-HUD-ActionBar-IconFrame")
    trim[#trim+1] = frame.SquareArt
    frame.NativeTrim = trim
    frame.LevelBadge = PixelSnap(frame:CreateTexture(nil, "OVERLAY", nil, 1))
    frame.LevelBadge:SetAtlas("UI-HUD-UnitFrame-SmallCircle")
end

local function PlaceRow(frame, row, x, y, width, height)
    for i, half in ipairs(row) do
        half:SetShown(height > 0)
        if height > 0 then
            half:SetSize(width/2, height)
            half:SetPoint("TOPLEFT", frame, "TOPLEFT", x + (i-1)*width/2, -y)
        end
    end
end

-- PlayerFrame.xml puts the 60px portrait at (24,19) and StatusTexture
-- at (17,14). Preserve the ring around (37,35) and stretch only the name
-- highlight, which ends at the Camelot health bar (y=46).
local function CreateThreatGlow(frame, rightPortrait)
    local atlas = "UI-HUD-UnitFrame-Player-PortraitOn-Status"
    local info = C_Texture.GetAtlasInfo(atlas)
    local split = 74 / info.width
    local function Slice(left, right, top, bottom)
        local texture = PixelSnap(frame:CreateTexture(nil, "ARTWORK", nil, 2))
        texture:SetAtlas(atlas)
        if rightPortrait then left, right = right, left end
        texture:SetTexCoord(left, right, top, bottom)
        texture:SetVertexColor(1, 0, 0)
        texture:Hide()
        -- Match PlayerFrame_OnUpdate's half-second fades without a Lua clock.
        local pulse = texture:CreateAnimationGroup()
        pulse:SetLooping("REPEAT")
        for order = 1, 2 do
            local fade = pulse:CreateAnimation("Alpha")
            fade:SetOrder(order)
            fade:SetDuration(0.5)
            fade:SetFromAlpha(order == 1 and 1 or 55/255)
            fade:SetToAlpha(order == 1 and 55/255 or 1)
        end
        texture.pulse = pulse
        return texture
    end
    frame.ThreatRing = Slice(0, split, 0, 1)
    frame.ThreatHeader = Slice(split, 1, 8 / info.height, 32 / info.height)
    frame.threatAtlasHeight = info.height
end

local function ShowGlow(texture, shown)
    texture:SetShown(shown)
    if texture.pulse:IsPlaying() ~= shown then texture.pulse:SetPlaying(shown) end
end

local function UpdateFrameBorder(self)
    if not self.NativeTrim or not self.__unit then return end
    local unit = self.__unit
    local threat = UnitExists(unit) and UnitThreatSituation(unit)
    local active = not issecretvalue(threat) and (threat or 0) >= 2
    ShowGlow(self.ThreatRing, active and self.Portrait:IsShown())
    ShowGlow(self.ThreatHeader, active)
    local classif = UnitClassification(unit)
    local color = not issecretvalue(classif) and BORDER_COLORS[classif] or BORDER_COLORS.default
    if self.trimColor ~= color then
        self.trimColor = color
        for _, texture in ipairs(self.NativeTrim) do texture:SetVertexColor(unpack(color)) end
    end
end

-- Secret-safe tags built on Forever's C-side formatters (AbbreviateNumbers,
-- UnitHealthPercent with CurveConstants.ScaleTo100, and non-secret status checks).
local function RegisterTags()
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
    oUF.Tags.Methods["nativeui:maxhp"] = function(unit)
        return AbbreviateNumbers(UnitHealthMax(unit))
    end
    oUF.Tags.Events["nativeui:maxhp"] = "UNIT_MAXHEALTH"
    oUF.Tags.Methods["nativeui:maxpp"] = function(unit)
        return AbbreviateNumbers(UnitPowerMax(unit))
    end
    oUF.Tags.Events["nativeui:maxpp"] = "UNIT_MAXPOWER UNIT_DISPLAYPOWER"
end

store.layouts = store.layouts or {}

local function DefaultSettings(cfg)
    local defaults = {
        healthHeight = cfg.isPrimary and 20 or 13,
        powerHeight = cfg.showPowerText and 12 or 7,
        spacing = 7, portrait = "none", portraitSize = 36,
        healthColor = "native", name = "show", level = cfg.isPrimary and "show" or "hide",
        healthText = cfg.isPrimary and "both" or "percent",
        powerText = cfg.showPowerText and "value" or "none", numbers = "short",
        textSize = cfg.isPrimary and 11 or 10,
        power = "show", indicators = "show", buffs = "show", debuffs = "show", castbar = "show",
        visibility = "show",
    }
    return defaults
end

local function GetUnitSettings(layoutName, unit)
    layoutName = layoutName or currentLayout
    local db = store
    local layout = db.layouts[layoutName]
    if not layout then
        layout = {}
        db.layouts[layoutName] = layout
    end
    local saved = layout[unit]
    if not saved then
        local cfg = UNIT_CONFIG[unit]
        saved = {
            scale = 100,
            width = cfg.width,
        }
        layout[unit] = saved
    end
    -- Add appearance defaults lazily for imported layouts.
    local cfg = UNIT_CONFIG[unit]
    if saved.auras then
        saved.buffs = saved.buffs or saved.auras
        saved.debuffs = saved.debuffs or saved.auras
        saved.auras = nil
    end
    local defaults = DefaultSettings(cfg)
    for key, value in pairs(defaults) do
        if saved[key] == nil then saved[key] = value end
    end
    return saved
end

local function SetElement(frame, name, enabled)
    local element = frame[name]
    if not element or not frame.IsElementEnabled then return end
    if enabled and not frame:IsElementEnabled(name) then
        frame:EnableElement(name)
        if element.ForceUpdate and UnitExists(frame.__unit) then element:ForceUpdate() end
    elseif not enabled and frame:IsElementEnabled(name) then
        frame:DisableElement(name)
    end
end

local function SetTag(frame, fs, tag)
    if fs.nativeTag ~= tag then
        if fs.nativeTag then frame:Untag(fs) end
        fs.nativeTag = tag
        if tag then frame:Tag(fs, tag) end
    end
    fs:SetShown(tag ~= nil)
end

local function SizeText(fs, size)
    if fs.nativeFont ~= nil then fs:SetFont(fs.nativeFont, size, "OUTLINE") end
end

local function TagText(frame, left, right, mode, kind, numbers)
    local current = numbers == "full" and ("[cur" .. kind .. "]") or ("[nativeui:" .. kind .. "]")
    local maximum = numbers == "full" and ("[max" .. kind .. "]") or ("[nativeui:max" .. kind .. "]")
    local percent = "[per" .. kind .. "]%"
    SetTag(frame, left, mode == "both" and percent or nil)
    SetTag(frame, right, mode == "max" and maximum or mode == "both" and current or mode == "value" and current
        or mode == "percent" and percent or mode == "fraction" and (current .. "/" .. maximum) or nil)
end

local INDICATORS = {"RaidTargetIndicator", "LeaderIndicator", "GroupRoleIndicator", "PvPIndicator",
    "CombatIndicator", "RestingIndicator", "QuestIndicator"}

local function PreviewMissingUnit(frame, saved)
    if not editingPreview or UnitExists(frame.__unit) then return end
    UpdateFrameBorder(frame)
    frame.Health:SetMinMaxValues(0, 100)
    frame.Health:SetValue(75)
    frame.Health:SetStatusBarColor(frame.colors.health:GetRGB())
    frame.Power:SetStatusBarColor(0.1, 0.25, 1)
    frame.Health.HealingAll:SetValue(0)
    frame.Health.DamageAbsorb:SetValue(0)
    frame.Power:SetMinMaxValues(0, 100)
    frame.Power:SetValue(60)
    if saved.portrait ~= "none" then
        frame.Portrait:SetTexture("Interface\\Icons\\INV_Misc_QuestionMark")
    end
    if frame.preview then
        local preview = frame.preview
        preview.cast:SetShown(saved.castbar == "show")
        preview:Show()
    end
    local text = frame.NativeText
    text.name:SetText(UNIT_CONFIG[frame.nativeUnit].label)
    text.level:SetText("28")
    local function example(left, right, mode, value, pct, max)
        left:SetText(mode == "both" and pct or "")
        right:SetText(mode == "max" and max or mode == "percent" and pct or mode == "fraction" and (value .. "/" .. max)
            or (mode == "value" or mode == "both") and value or "")
    end
    local function number(value)
        if saved.numbers == "short" then return AbbreviateNumbers(value) end
        return tostring(value)
    end
    example(text.hpLeft, text.hpRight, saved.healthText, number(13050), "75%", number(17400))
    example(text.ppLeft, text.ppRight, saved.powerText, number(7800), "60%", number(13000))
end

local function ApplyVisibility(frame, unit, saved)
    if unit == "player" then return end
    if frame.preview then frame.preview:Hide() end
    local mode = editingPreview and "preview" or (saved.visibility == "hide" and "hidden" or "watch")
    if mode == frame.nativeVisibility then
        if mode == "preview" then PreviewMissingUnit(frame, saved) end
        return
    end
    frame.nativeVisibility = mode
    if mode == "watch" then
        -- oUF already installed the secure watch at spawn. Re-enable it only
        -- when returning from Edit Mode or an explicitly hidden layout.
        if not UnitWatchRegistered(frame) then RegisterUnitWatch(frame) end
        if UnitExists(frame.__unit) then frame:UpdateAllElements("ForceUpdate") end
    else
        UnregisterUnitWatch(frame)
        frame:SetShown(mode == "preview")
        if mode == "preview" then PreviewMissingUnit(frame, saved) end
    end
end

-- Blizzard already resolves snapping, scale, managed pet placement and resets.
-- Center on its artwork selection bounds, independent of our own width/height.
-- The two dependent frames have real native geometry but no Edit Mode system.
local function AnchorToNative(frame, unit, cfg)
    local system = assert(EditModeManagerFrame:GetRegisteredSystemFrame(
        Enum.EditModeSystem.UnitFrame, cfg.systemIndex), unit.." missing Blizzard system")
    local native = system
    local anchor = system.Selection
    if cfg.dependent then
        native = system.totFrame
        anchor = native
    end
    assert(anchor, unit.." missing native anchor")
    local forbidden = anchor:IsForbidden()
    assert(not issecretvalue(forbidden) and not forbidden, unit.." forbidden native anchor")
    local restricted = anchor:IsAnchoringRestricted()
    local aspects = anchor:GetInheritableForbiddenAspects(Enum.ScriptObjectPropagationPath.Layout)
    assert(not issecretvalue(restricted) and not restricted and not issecretvalue(aspects) and aspects == 0,
        unit.." restricted native anchor")
    frame:SetPoint("CENTER", anchor, "CENTER", 0, 0)
    nativeFrames[unit] = native
end

-- Only the restricted container depends on our geometry. Its size, children
-- and sample icons belong to Blizzard and must never anchor the cast bar.
local function AnchorAuras(frame)
    local auras = frame.Auras
    local native = nativeFrames[frame.nativeUnit]
    local above = native.buffsOnTop
    local point = above and "BOTTOMLEFT" or "TOPLEFT"
    if frame.auraPoint ~= point then
        auras:SetFlowLayoutAnchorPoint(point)
        auras:SetFlowLayoutGrowthDirection(1, above and 1 or -1)
        frame.auraPoint = point
    end
    auras:ClearAllPoints()
    if above then
        auras:SetPoint(point, frame, "TOPLEFT", 3, 3-frame.bodyInset)
    else
        local casting = frame.Castbar:IsShown() or (frame.preview:IsShown() and frame.preview.cast:IsShown())
        local gap = casting and UNIT_CONFIG[frame.nativeUnit].castHeight+13 or 3
        auras:SetPoint(point, frame, "BOTTOMLEFT", 3, frame.bodyInset-gap)
    end
end

-- Match the space beside the native target-of-target, including small focus.
local function SizeCastAndAuraRows(frame)
    local unit = frame.nativeUnit
    local width = math.min(frame.barWidth, nativeFrames[unit].TOT_AURA_ROW_WIDTH)
    frame.Castbar:SetWidth(width-UNIT_CONFIG[unit].castHeight-6)
    if frame.Auras then frame.Auras:SetFlowLayoutMaximumLineSize(width) end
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
    local hpH, ppH = saved.healthHeight, saved.powerHeight
    local showPower = saved.power == "show"
    -- Keep outlined digits inside their own bar, including narrow secondaries.
    if saved.healthText ~= "none" then hpH = math.max(11, hpH) end
    if saved.powerText ~= "none" then ppH = math.max(11, ppH) end
    local round = saved.portrait == "round"
    local hasPortrait = saved.portrait ~= "none"
    local rightPortrait = frame.rightPortrait
    local badge = hasPortrait and saved.level == "show"
    local header = saved.name == "show" or (saved.level == "show" and not badge)
    local headerH = header and saved.textSize+7 or 0
    -- The old spacing included both PRD bevels. Adjacent native wells share a lip.
    local gap = math.max(1, saved.spacing-5)
    local bodyH = headerH + hpH + 3 + (showPower and gap+ppH or 0)
    -- At the existing size setting of 36, match the 68:50 native ring/body
    -- ratio. The square bezel meets the top and bottom of the body instead.
    local preferred = bodyH * (round and 1.36 or 1) * saved.portraitSize/36
    local minimum = badge and 30 or 16
    local diameter = hasPortrait and math.floor(math.min(w*0.40, math.max(minimum, preferred)) + 0.5) or 0
    local totalH = math.max(bodyH, diameter)
    local top = (totalH-bodyH)/2
    local inset = math.max(0, diameter-3)
    local x = rightPortrait and 0 or inset
    local bodyW = w-inset
    local barW = bodyW-6
    frame:SetScale((saved.scale or 100) / 100)
    frame:SetSize(w, totalH)

    local health, power = frame.Health, frame.Power
    local healthY = top+headerH+1
    PlaceRow(frame, frame.HeaderArt, x, top, bodyW, headerH > 0 and headerH+1 or 0)
    PlaceRow(frame, frame.HealthArt, x, healthY-2, bodyW, hpH+4)
    PlaceRow(frame, frame.PowerArt, x, healthY+hpH+gap-2, bodyW, showPower and ppH+4 or 0)
    health:ClearAllPoints()
    health:SetPoint("TOPLEFT", frame, "TOPLEFT", x+3, -healthY)
    health:SetSize(barW, hpH)
    power:ClearAllPoints()
    power:SetPoint("TOPLEFT", health, "BOTTOMLEFT", 0, -gap)
    power:SetSize(barW, ppH)
    SetElement(frame, "Power", showPower)
    power:SetShown(showPower)
    if health.HealingAll then health.HealingAll:SetWidth(barW) end
    if health.DamageAbsorb then health.DamageAbsorb:SetWidth(barW) end
    health.colorClass = saved.healthColor == "class"
    local reaction = saved.healthColor == "reaction"
    if health.SetColorReaction then health:SetColorReaction(reaction) else health.colorReaction = reaction end
    if health.ForceUpdate and UnitExists(frame.__unit) then health:ForceUpdate() end
    if showPower and power.ForceUpdate and UnitExists(frame.__unit) then power:ForceUpdate() end

    local text = frame.NativeText
    local reserve = not badge and saved.name == "show" and saved.level == "show" and 34 or 0
    text.name:ClearAllPoints()
    text.name:SetPoint("CENTER", frame, "TOPLEFT", x+(bodyW-reserve)/2, -top-headerH/2-0.5)
    text.name:SetWidth(bodyW-10-reserve)
    text.level:ClearAllPoints()
    frame.LevelBadge:SetShown(badge)
    if badge then
        local size = math.max(20, math.min(32, diameter*0.46))
        local side = rightPortrait and "BOTTOMRIGHT" or "BOTTOMLEFT"
        frame.LevelBadge:SetSize(size, size)
        frame.LevelBadge:SetPoint(side, frame, side, rightPortrait and 2 or -2, (totalH-diameter)/2-4)
        text.level:SetPoint("CENTER", frame.LevelBadge, "CENTER", 0, -0.5)
        text.level:SetWidth(size)
        SizeText(text.level, math.min(saved.textSize+3, math.floor(size*0.46)))
    elseif reserve == 0 then
        text.level:SetPoint("CENTER", frame, "TOP", 0, -top-headerH/2)
        text.level:SetWidth(bodyW-6)
        SizeText(text.level, saved.textSize)
    else
        text.level:SetPoint("RIGHT", frame, "TOPRIGHT", -5, -top-headerH/2)
        text.level:SetWidth(32)
        SizeText(text.level, saved.textSize)
    end
    SetTag(frame, text.name, saved.name == "show" and "[name]" or nil)
    local levelTag = unit == "player" and "[level]" or "[difficulty][smartlevel]|r"
    SetTag(frame, text.level, saved.level == "show" and levelTag or nil)
    TagText(frame, text.hpLeft, text.hpRight, saved.healthText, "hp", saved.numbers)
    TagText(frame, text.ppLeft, text.ppRight, showPower and saved.powerText or "none", "pp", saved.numbers)
    SizeText(text.name, saved.textSize)
    local hpSize = math.min(saved.textSize, hpH - 2)
    local ppSize = math.min(saved.textSize, ppH - 2)
    SizeText(text.hpLeft, hpSize)
    SizeText(text.hpRight, hpSize)
    SizeText(text.ppLeft, ppSize)
    SizeText(text.ppRight, ppSize)
    for _, pair in ipairs({{text.hpLeft, text.hpRight, saved.healthText},
        {text.ppLeft, text.ppRight, saved.powerText}}) do
        pair[1]:SetWidth(math.max(10, barW * 0.40 - 5))
        pair[2]:SetWidth(math.max(10, barW * (pair[3] == "both" and 0.60 or 1) - 10))
    end
    if frame.UpdateTags and UnitExists(frame.__unit) then frame:UpdateTags() end

    local portrait = frame.Portrait
    local center = rightPortrait and w-diameter/2 or diameter/2
    local size = math.max(1, diameter)
    portrait:SetPoint("CENTER", frame, "LEFT", center, 0)
    local face = round and size*(rightPortrait and 58 or 60)/68 or size
    portrait:SetSize(face, face)
    frame.NativePortraitMask:SetAtlas(round and (rightPortrait and "CircleMask" or
        "UI-HUD-UnitFrame-Player-Portrait-Mask") or "UI-HUD-ActionBar-IconFrame-Mask")
    frame.RoundArt:SetPoint("CENTER", portrait)
    frame.RoundArt:SetSize(size, size)
    frame.RoundArt:SetShown(round)
    frame.SquareArt:SetPoint("CENTER", portrait)
    frame.SquareArt:SetSize(size*46/45, size)
    frame.SquareArt:SetShown(saved.portrait == "square")
    SetElement(frame, "Portrait", hasPortrait)
    portrait:SetShown(hasPortrait)

    local ring = frame.ThreatRing
    -- Keep the circular pulse behind square corners and over the round rim.
    ring:SetDrawLayer(round and "ARTWORK" or "BORDER", 2)
    local scale = size/(round and 68 or 60)
    ring:SetSize(74*scale, frame.threatAtlasHeight*scale)
    ring:SetPoint("CENTER", portrait, "CENTER", 0, (35-frame.threatAtlasHeight/2)*scale)
    local glow = frame.ThreatHeader
    glow:SetHeight(headerH > 0 and headerH+1 or 6)
    glow:SetWidth(bodyW)
    glow:SetPoint("BOTTOMLEFT", frame, "TOPLEFT", x, -top-headerH-1)
    if frame.CombatIndicator then
        local combat = frame.CombatIndicator
        combat:ClearAllPoints()
        if hasPortrait then
            combat:SetPoint("CENTER", portrait, "BOTTOMRIGHT", -4, 5)
        else
            combat:SetPoint("BOTTOMRIGHT", frame, "BOTTOMLEFT", -2, 0)
        end
    end
    UpdateFrameBorder(frame)

    for _, name in ipairs(INDICATORS) do SetElement(frame, name, saved.indicators == "show") end
    if frame.PlayerReadyCheck then frame.PlayerReadyCheck:SetAlpha(saved.indicators == "show" and 1 or 0) end

    if frame.Castbar then
        frame.bodyInset, frame.barWidth = top, barW
        local cast = frame.Castbar
        cast:SetPoint("TOPLEFT", frame, "BOTTOMLEFT", cfg.castHeight+5, top-5)
        SizeCastAndAuraRows(frame)
        SetElement(frame, "Castbar", saved.castbar == "show")
    end
    if frame.Auras then
        local auras = frame.Auras
        AnchorAuras(frame)
        local buffs, debuffs = saved.buffs == "show", saved.debuffs == "show"
        auras:SetAuraGroupEnabled(auras.buffKey, buffs)
        auras:SetAuraGroupEnabled(auras.debuffKey, debuffs)
        SetElement(frame, "Auras", buffs or debuffs)
        auras:SetShown(buffs or debuffs)
    end
    ApplyVisibility(frame, unit, saved)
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
    editingPreview = active
    if InCombatLockdown() then
        pendingLayoutApply = true
        return
    end
    for _, unit in ipairs(SPAWN_ORDER) do
        local frame = spawnedFrames[unit]
        if frame then ApplyVisibility(frame, unit, GetUnitSettings(currentLayout, unit)) end
    end
end

local function SetupPlayerReadyCheck(self)
    local rc = self.Health:CreateTexture(nil, "OVERLAY", nil, 4)
    rc:SetSize(16, 16)
    rc:SetPoint("BOTTOMRIGHT", self, "TOPRIGHT", -2, 1)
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

    -- oUF owns *type1, *type2 and toggleForVehicle. Its active token
    -- changes with vehicles. Blizzard's tooltip reads the public unit field.
    self.nativeUnit = unit
    self.unit = self.__unit
    self.PostUpdate = function(frame)
        frame.unit = frame.__unit
        if frame.preview then frame.preview:Hide() end
        UpdateFrameBorder(frame)
    end
    self:RegisterForClicks("AnyUp")
    self:SetScript("OnEnter", UnitFrame_OnEnter)
    self:SetScript("OnLeave", UnitFrame_OnLeave)
    self:SetSize(cfg.width, cfg.height)
    self.bodyInset, self.barWidth = 0, cfg.width
    AnchorToNative(self, unit, cfg)
    self:SetClampedToScreen(true)

    self.rightPortrait = unit == "target" or unit == "focus"
    CreateFrameArt(self, self.rightPortrait)
    if PERSONAL_RESOURCE_DISPLAY_DEFAULT_HEALTH_COLOR and self.colors then
        self.colors = setmetatable({health = PERSONAL_RESOURCE_DISPLAY_DEFAULT_HEALTH_COLOR}, {__index = self.colors})
    end
    local power = CreateFrame("StatusBar", nil, self)
    power.frequentUpdates = true
    power.colorPower = true
    power.colorDisconnected = true
    power.colorTapping = true
    power.displayAltPower = (unit == "player")
    -- The neutral fill keeps oUF class, reaction and resource tints intact.
    power:SetStatusBarTexture(BAR_ATLAS)
    PixelSnap(power:GetStatusBarTexture())
    self.Power = power

    local health = CreateFrame("StatusBar", nil, self)
    health.colorDisconnected = true
    health.colorTapping = true
    health.colorClass = false
    health.colorReaction = false
    health.colorHealth = true
    health.incomingHealClampMode = Enum.UnitIncomingHealClampMode.MissingHealth
    health.incomingHealOverflow = 1
    health.damageAbsorbClampMode = Enum.UnitDamageAbsorbClampMode.MissingHealth
    health:SetStatusBarTexture(BAR_ATLAS)
    PixelSnap(health:GetStatusBarTexture())

    -- Establish valid geometry before oUF enables elements; layout settings
    -- will update these anchors after the secure unit has been spawned.
    health:SetPoint("TOPLEFT", self, "TOPLEFT", 3, -17)
    health:SetPoint("TOPRIGHT", self, "TOPRIGHT", -7, -17)
    health:SetHeight(20)
    power:SetPoint("TOPLEFT", health, "BOTTOMLEFT", 0, -7)
    power:SetPoint("TOPRIGHT", health, "BOTTOMRIGHT", 0, -7)
    power:SetHeight(cfg.powerHeight)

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

    local function Font(parent, template, justify)
        local fs = parent:CreateFontString(nil, "OVERLAY", template)
        fs:SetJustifyH(justify)
        fs:SetWordWrap(false)
        if fs.GetFont then fs.nativeFont = fs:GetFont() end
        return fs
    end
    local function BarText(parent, side)
        local fs = Font(parent, "NumberFontNormalSmall", side)
        fs:SetPoint(side, parent, side, side == "LEFT" and 5 or -5, 0)
        return fs
    end
    self.NativeText = {
        name = Font(self, "GameFontNormalSmall", "CENTER"),
        level = Font(overlay, "WhiteLargeNumberFont", "CENTER"),
        hpLeft = BarText(overlay, "LEFT"), hpRight = BarText(overlay, "RIGHT"),
        ppLeft = BarText(power, "LEFT"), ppRight = BarText(power, "RIGHT"),
    }

    local portrait = PixelSnap(self:CreateTexture(nil, "ARTWORK"))
    portrait:SetSize(60, 60)
    portrait.PostUpdate = function(texture, token, changed)
        if changed then SetPortraitTexture(texture, token, true) end
    end
    self.Portrait = portrait
    local mask = self:CreateMaskTexture(nil, "ARTWORK")
    mask:SetAtlas("CircleMask")
    mask:SetAllPoints(portrait)
    self.NativePortraitMask = mask
    portrait:AddMaskTexture(mask)

    -- Indicators anchored cleanly to frame edges (no floating portrait gaps).
    local raidTarget = overlay:CreateTexture(nil, "OVERLAY", nil, 4)
    raidTarget:SetSize(14, 14)
    raidTarget:SetPoint("BOTTOM", self, "TOP", 0, 1)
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
        pvp:SetPoint("LEFT", self, "RIGHT", 2, 0)
        self.PvPIndicator = pvp
    end

    if unit == "player" then
        local combat = overlay:CreateTexture(nil, "OVERLAY", nil, 4)
        combat:SetSize(14, 14)
        combat:SetPoint("BOTTOMRIGHT", self, "BOTTOMLEFT", -2, 0)
        self.CombatIndicator = combat

        local resting = overlay:CreateTexture(nil, "OVERLAY", nil, 4)
        resting:SetSize(14, 14)
        resting:SetPoint("TOPRIGHT", self, "TOPLEFT", -2, 0)
        self.RestingIndicator = resting

        SetupPlayerReadyCheck(self)
    elseif unit == "target" then
        local quest = overlay:CreateTexture(nil, "OVERLAY", nil, 4)
        quest:SetSize(14, 14)
        quest:SetPoint("BOTTOMRIGHT", self, "TOPRIGHT", -2, 1)
        self.QuestIndicator = quest
    end

    CreateThreatGlow(self, self.rightPortrait)
    self:RegisterEvent("UNIT_CLASSIFICATION_CHANGED", UpdateFrameBorder)
    self:RegisterEvent("UNIT_THREAT_SITUATION_UPDATE", UpdateFrameBorder)
    UpdateFrameBorder(self)

    -- Compact native Castbar on target and focus (leave PlayerCastingBarFrame to Blizzard Edit Mode).
    if cfg.castHeight then
        local castHeight = cfg.castHeight
        local castbar = CreateFrame("StatusBar", nil, self)
        self.NativeCastTrack = NativeTrack(castbar)
        castbar:SetStatusBarColor(unpack(UI.gold))
        castbar:SetSize(cfg.width - castHeight - 2, castHeight)
        castbar:SetPoint("TOPLEFT", self, "BOTTOMLEFT", castHeight + 2, -4)
        castbar.timeToHold = 0.2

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
        -- TargetFrameAuraShared.lua and TargetFrameAuraButton.xml. Match the
        -- native swipe and stack count without oversized countdown labels.
        auras.size = 17
        auras.elementSpacing = 3
        auras.lineSpacing = 3
        auras.groupLineSpacing = 3
        auras.showCount = true
        auras.showDebuffBorder = true
        auras.showStealableBorder = true
        auras.PostCreateButton = function(_, button)
            button.Cooldown:SetHideCountdownNumbers(true)
            button.Cooldown:SetReverse(true)
            button.Cooldown:SetDrawEdge(true)
            button.Count:SetFontObject(NumberFontNormalSmall)
        end
        auras.debuffKey = auras:AddGroup("HARMFUL", { maxFrameCount = 16 })
        auras.buffKey = auras:AddGroup("HELPFUL", { maxFrameCount = 16, layout = {forceNewLine = true} })
        self.Auras = auras

        -- CustomAuraContainerTemplate supplies Edit Mode samples. AddGroup
        -- restricts layout dependents, so keep our cast preview on the unit frame.
        local preview = CreateFrame("Frame", nil, self)
        preview:SetAllPoints(self)
        preview:Hide()
        preview.cast = CreateFrame("StatusBar", nil, preview)
        preview.cast:SetAllPoints(self.Castbar)
        NativeTrack(preview.cast)
        preview.cast:SetMinMaxValues(0, 100)
        preview.cast:SetValue(65)
        preview.cast:SetStatusBarColor(unpack(UI.gold))
        local label = preview.cast:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        label:SetPoint("CENTER")
        label:SetText("Cast bar")
        self.preview = preview

        -- Closing a cast removes its space immediately, including in Edit Mode.
        local function Reflow() AnchorAuras(self) end
        self.Castbar:HookScript("OnShow", Reflow)
        self.Castbar:HookScript("OnHide", Reflow)
        preview.cast:HookScript("OnShow", Reflow)
        preview.cast:HookScript("OnHide", Reflow)
        hooksecurefunc(nativeFrames[unit], "UpdateSystemSettingBuffsOnTop", Reflow)
        if unit == "focus" then
            hooksecurefunc(nativeFrames[unit], "SetSmallSize", function() SizeCastAndAuraRows(self) end)
        end
    end
end

local function RegisterEditMode(frame, unit)
    local cfg = UNIT_CONFIG[unit]

    -- LibEditMode appends the dependent's controls to its owner's dialog.
    local settings = {
        {name = "NativeUI - "..cfg.label, kind = LEM.SettingType.Divider},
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
    }
    local function add(name, key, kind, options, hidden)
        local setting = {
            name = name, kind = kind, hidden = hidden,
            default = DefaultSettings(cfg)[key],
            get = function(layoutName)
                return GetUnitSettings(layoutName or currentLayout, unit)[key]
            end,
            set = function(layoutName, value)
                currentLayout = layoutName or currentLayout
                GetUnitSettings(currentLayout, unit)[key] = value
                ApplyUnitLayout(unit)
            end,
        }
        for k, v in pairs(options) do setting[k] = v end
        settings[#settings+1] = setting
    end
    local function slider(name, key, min, max, step, hidden)
        add(name, key, LEM.SettingType.Slider, {minValue=min, maxValue=max, valueStep=step}, hidden)
    end
    local function dropdown(name, key, values, hidden)
        add(name, key, LEM.SettingType.Dropdown, {values=values}, hidden)
    end
    local function choices(...)
        local list = {}
        for i=1,select("#", ...),2 do
            list[#list+1] = {text=select(i, ...), value=select(i+1, ...)}
        end
        return list
    end
    local shown = choices("Show", "show", "Hide", "hide")
    local formats = choices("Hidden", "none", "Current value", "value", "Maximum value", "max", "Percentage", "percent",
        "Current / maximum", "fraction", "Value and percentage", "both")
    local function powerHidden(layout) return GetUnitSettings(layout, unit).power == "hide" end
    slider("Health height", "healthHeight", 10, 40, 1)
    dropdown("Power bar", "power", shown)
    slider("Power height", "powerHeight", 7, 24, 1, powerHidden)
    slider("Bar spacing", "spacing", 5, 14, 1, powerHidden)
    dropdown("Portrait", "portrait", choices("None", "none", "Square", "square", "Round", "round"))
    add("Portrait size", "portraitSize", LEM.SettingType.Slider, {
        minValue=16, maxValue=56, valueStep=2,
        formatter=function(value) return math.floor(value*100/36+0.5).."%" end,
    }, function(layout) return GetUnitSettings(layout, unit).portrait == "none" end)
    dropdown("Health color", "healthColor", choices("Native green", "native", "Class", "class", "Reaction", "reaction"))
    dropdown("Name", "name", shown)
    dropdown("Level", "level", shown)
    dropdown("Health text", "healthText", formats)
    dropdown("Power text", "powerText", formats, powerHidden)
    dropdown("Numbers", "numbers", choices("Abbreviated", "short", "Full", "full"))
    slider("Text size", "textSize", 9, 18, 1)
    dropdown("Indicators", "indicators", shown)
    if frame.Auras then
        dropdown("Buffs", "buffs", shown)
        dropdown("Debuffs", "debuffs", shown)
    end
    if frame.Castbar then dropdown("Cast bar", "castbar", shown) end
    if unit ~= "player" then dropdown("Unit frame", "visibility", shown) end
    LEM:AddSystemSettings(Enum.EditModeSystem.UnitFrame, settings, cfg.systemIndex)
end

-- oUF's DisableBlizzard unregisters the system's events and filters the whole
-- frame, including its draggable Selection and the player's managed children.
-- Leave those systems running. Only retire the replaced artwork and hit areas.
local function SuppressNativePresentation(unit)
    local native = nativeFrames[unit]
    if UNIT_CONFIG[unit].dependent then
        -- No system or selection here. Rolesets gate rendering, not geometry.
        native:SetRolesets("alwaysBlocked")
        return
    end
    native:EnableMouse(false)
    if unit == "player" then
        native.PlayerFrameContainer:SetRolesets("alwaysBlocked")
        native.PlayerFrameContent:SetRolesets("alwaysBlocked")
    elseif unit == "pet" then
        -- Pet artwork lives directly on the managed button. Its selection
        -- ignores parent alpha. Hiding the button would remove its layout slot.
        native:SetAlpha(0)
        native.AuraFrameContainer:SetRolesets("alwaysBlocked")
        PetFrameHappiness:SetRolesets("alwaysBlocked")
    else
        native.TargetFrameContainer:SetRolesets("alwaysBlocked")
        native.TargetFrameContent:SetRolesets("alwaysBlocked")
        native.spellbar:SetRolesets("alwaysBlocked")
        native.powerBarAlt:SetRolesets("alwaysBlocked")
    end
end

-- Queue Spawn's early suppression request until all six replacements are ready.
local function Initialize()
    local pending = {}
    local staging = setmetatable({
        DisableBlizzard = function(_, unit) pending[#pending + 1] = unit end,
    }, {__index = oUF})

    assert(oUF and oUF.Tags, "oUF did not load")
    assert(LEM and LEM.AddSystemSettings, "LibEditMode did not load")
    RegisterTags()
    oUF:RegisterStyle("NativeUnitFrames", BuildUnitFrame)
    oUF:SetActiveStyle("NativeUnitFrames")

    for _, unit in ipairs(SPAWN_ORDER) do
        local name = "NativeUnitFrames_" .. unit
        assert(not _G[name], name.." already exists")
        buildingUnit = unit
        spawnedFrames[unit] = staging:Spawn(unit, name)
    end

    for _, unit in ipairs(SPAWN_ORDER) do
        buildingUnit = unit
        RegisterEditMode(spawnedFrames[unit], unit)
    end

    -- AddSystemSettings can fetch layouts. Apply explicitly here because
    -- LibEditMode dispatches layout callbacks through securecallfunction.
    currentLayout = LEM:GetActiveLayoutName() or currentLayout
    for _, unit in ipairs(SPAWN_ORDER) do
        buildingUnit = unit
        local frame = spawnedFrames[unit]
        ApplyUnitLayout(unit)
        assert(frame:GetAttribute("unit") == unit and frame:IsElementEnabled("Health"),
            unit.." missing unit binding or health")
        assert(frame:GetNumPoints() > 0 and frame:GetWidth() > 0 and frame:GetHeight() > 0,
            unit.." missing position or size")
        if frame.nativeVisibility ~= "hidden" then
            assert(UnitWatchRegistered(frame), unit.." missing unit watch")
        end
    end
    buildingUnit = "player"
    local player = spawnedFrames.player
    player:UpdateAllElements("ForceUpdate")
    assert(player:IsShown(), "player frame hidden after setup")

    buildingUnit = nil
    UI.Layouts(store, function(layoutName)
        if currentLayout == layoutName then return end
        currentLayout = layoutName
        ApplyAllLayouts()
    end)
    LEM:RegisterCallback("enter", function() SetEditModePreview(true) end)
    LEM:RegisterCallback("exit", function() SetEditModePreview(false) end)
    return pending
end

local function Start()
    local ok, pending = UI.Try("UnitFrames", "setup", Initialize)
    if not ok then
        -- Spawn may have failed inside the style before it returned.
        for _, unit in ipairs(SPAWN_ORDER) do
            local frame = spawnedFrames[unit]
            if unit == buildingUnit then frame = frame or _G["NativeUnitFrames_"..unit] end
            if frame then
                UnregisterUnitWatch(frame)
                frame:Hide()
            end
        end
    else
        -- If this last step fails, keep the working replacements visible.
        ok = UI.Try("UnitFrames", "Blizzard frame suppression", function()
            for _, unit in ipairs(pending) do SuppressNativePresentation(unit) end
        end)
    end
    UI.initialized.UnitFrames = ok
    if ok then
        -- Retire legacy coordinates only after a successful handover. Never
        -- import them into Blizzard's layouts or touch presentation values.
        for _, layout in pairs(store.layouts) do
            for _, unit in ipairs(SPAWN_ORDER) do
                local saved = layout[unit]
                if type(saved) == "table" then saved.point, saved.x, saved.y = nil, nil, nil end
            end
        end
    else
        print("NativeUI | /nativeui recover disables Unit Frames and reloads outside combat.")
    end
end

UI.unitStatus = function()
    print("oUF", oUF and oUF.Spawn and "available" or "missing")
    if buildingUnit then print("Setup stopped at", buildingUnit) end
    for _, unit in ipairs(SPAWN_ORDER) do
        local frame = spawnedFrames[unit]
        if frame then
            print(unit, frame.__unit, frame:GetWidth(), "x", frame:GetHeight(),
                "native", nativeFrames[unit]:GetName(), "anchors", frame:GetNumPoints(),
                "watched", UnitWatchRegistered(frame),
                "shown", frame:IsShown(), "visible", frame:IsVisible())
        else
            print(unit, "incomplete or not created")
        end
    end
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("PLAYER_LOGIN")
loader:RegisterEvent("PLAYER_REGEN_ENABLED")
loader:SetScript("OnEvent", function(self, event)
    if event == "PLAYER_LOGIN" then
        self:UnregisterEvent("PLAYER_LOGIN")
        UI.AfterCombat(Start)
    elseif event == "PLAYER_REGEN_ENABLED" and pendingLayoutApply then
        ApplyAllLayouts()
        SetEditModePreview(editingPreview)
    end
end)

ns.UnitConfig = UNIT_CONFIG
ns.SpawnedFrames = spawnedFrames
ns.ApplyAllLayouts = ApplyAllLayouts
