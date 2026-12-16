local _, ns = ...
local UI = NativeUI
local db = UI.Register("SwingTimer")
if not db then return end

local LEM = ns.LibEditMode
local group, entries, queued, failed, missingAnchorWarned
if type(db.layouts) ~= "table" then db.layouts = {} end
local layouts = db.layouts
local active = "Modern"
local defaults = {layout="separate", style="slim", direction="elapsed",
    spacing=3, thickness=4}
local options = {
    layout={{"separate","Separate bars"},{"stack","Combined stack"},{"rail","Single track"}},
    style={{"resource","Native bevel"},{"slim","Compact texture"},{"marker","Thin fill"}},
    direction={{"elapsed","Elapsed (fills)"},{"remaining","Remaining (right to left)"}},
}

local function Valid(key, value)
    for _, item in ipairs(options[key]) do
        if item[1] == value then return true end
    end
end

local function Profile(name)
    name = name or active
    local p = layouts[name]
    if type(p) ~= "table" then
        p = {}
        -- Early standalone versions stored these two choices globally.
        if Valid("layout", db.layout) then p.layout = db.layout end
        if Valid("style", db.style) then p.style = db.style end
        layouts[name] = p
    end
    for key, value in pairs(defaults) do
        if type(p[key]) ~= type(value) or (options[key] and not Valid(key, p[key])) then
            p[key] = value
        end
    end
    p.spacing = math.max(0, math.min(12, p.spacing))
    p.thickness = math.max(2, math.min(8, p.thickness))
    return p
end

local Snap = UI.Smooth

local function Track(parent)
    local background = Snap(parent:CreateTexture(nil, "BACKGROUND"))
    background:SetAtlas("ui-swingtimerbar-background")
    background:SetAllPoints(parent)
    local border = Snap(parent:CreateTexture(nil, "BORDER"))
    border:SetAtlas("ui-swingtimerbar-frame")
    border:SetAllPoints(parent)
    return background, border
end

local function Label(parent)
    local text = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    text:SetWordWrap(false)
    text:SetShadowColor(0, 0, 0, 1)
    text:SetShadowOffset(1, -1)
    return text
end

-- Called after native SetFormattedText (after SetValue in Reset/OnUpdate).
-- ClearSwingTimer ends with ApplyRangePresentation, including when hidden.
local function Progress(e)
    if failed or not e.visible then return end
    local source = e.frame.StatusBar
    local sample = e.frame.isInEditMode and not e.frame:HasSwingTimer()
    local value = sample and e.sample or source:GetValue()
    -- SetValue accepts restricted values. If a client restricts this
    -- fraction, mirror the leading edge in C instead of doing Lua math.
    local reverse = e.remaining and issecretvalue(value)
    if e.reverse ~= reverse then
        e.reverse = reverse
        e.bar:SetReverseFill(reverse)
    end
    if e.remaining and not reverse and (sample or e.frame:HasSwingTimer()) then value = 1 - value end
    e.bar:SetValue(value)
    if e.showTime then
        e.time:SetText(sample and e.sampleTime or source.TimeLabel:GetText())
    end
end

local function TrackOpacity()
    local opacity = 0
    for _, lane in ipairs(entries) do
        if lane.visible then opacity = math.max(opacity, lane.view:GetAlpha()) end
    end
    group.track:SetAlpha(opacity)
    group.border:SetAlpha(opacity)
end

local function Range(e)
    if failed or not e.visible then return end
    local f = e.frame
    local alpha = f.StatusBar:GetAlpha()
    e.view:SetAlpha(alpha * f:GetAlpha())
    if group.track:IsShown() then TrackOpacity() end
    if f:IsOutOfRange() then
        e.title:SetTextColor(1,0.2,0.2)
        e.time:SetTextColor(1,0.2,0.2)
    else
        e.title:SetTextColor(e.r,e.g,e.b)
        if e.coloredTime then e.time:SetTextColor(e.r,e.g,e.b)
        else e.time:SetTextColor(1,1,1) end
    end
    Progress(e)
end

local function CreateLane(frame, short, r, g, b, sample, sampleTime)
    local view = CreateFrame("Frame", nil, group)
    view:SetClipsChildren(true)
    local bar = CreateFrame("StatusBar", nil, view)
    bar:SetMinMaxValues(0,1)
    local track, border = Track(view)
    local e = {frame=frame, view=view, bar=bar, track=track, border=border,
        title=Label(bar), time=Label(bar), short=short, r=r, g=g, b=b,
        sample=sample, sampleTime=sampleTime}
    -- Do not hide the timer itself. OnHide destroys its active swing.
    view:Hide()
    hooksecurefunc(frame.StatusBar.TimeLabel, "SetFormattedText", function() Progress(e) end)
    hooksecurefunc(frame, "ApplyRangePresentation", function() Range(e) end)
    hooksecurefunc(frame, "SetAlpha", function() Range(e) end)
    return e
end

-- Keep a fixed gap between the abbreviation and the countdown. Changing
-- digits must not shift the label or the position of the next weapon.
local function PositionText(e)
    local source = e.frame.StatusBar
    local title, time = e.title, e.time
    local showTitle = source.TypeLabel:IsShown()
    e.showTime = source.TimeLabel:IsShown()
    e.coloredTime = not showTitle
    title:SetShown(showTitle)
    time:SetShown(e.showTime)
    title:SetText(e.short)
    title:ClearAllPoints()
    time:ClearAllPoints()
    if showTitle and e.showTime then
        title:SetPoint("RIGHT", e.view, "CENTER", -5, 0)
        time:SetPoint("LEFT", e.view, "CENTER", 0, 0)
    else
        title:SetPoint("CENTER", e.view)
        time:SetPoint("CENTER", e.view)
    end
end

-- Verify the native systems before anchoring any presentation frames.
local function CheckAnchor(frame)
    local forbidden = frame:IsForbidden()
    local restricted = frame:IsAnchoringRestricted()
    local aspects = frame:GetInheritableForbiddenAspects(Enum.ScriptObjectPropagationPath.Layout)
    assert(not issecretvalue(forbidden) and not forbidden
        and not issecretvalue(restricted) and not restricted
        and not issecretvalue(aspects) and aspects == 0,
        frame:GetName().." is not a safe layout anchor")
end

local function HasGeometry(frame)
    local left, bottom, width, height = frame:GetRect()
    return not issecretvalue(left) and not issecretvalue(bottom)
        and not issecretvalue(width) and not issecretvalue(height)
        and left ~= nil and bottom ~= nil and width ~= nil and height ~= nil
        and width > 0 and height > 0
end

local function PaintLane(e, p, separate, width, height)
    local view, bar = e.view, e.bar
    e.track:SetShown(separate)
    e.border:SetShown(separate and p.style == "resource")
    -- All fills and text live inside the lane. No pip/spark is created.
    local insetX = separate and math.min(5, width / 4) or 0
    local insetY = separate and math.min(4, height / 4) or 0
    local h = math.max(1, height - 2*insetY)
    if p.style == "marker" then h = math.min(h, p.thickness) end
    bar:ClearAllPoints()
    bar:SetSize(math.max(1, width - 2*insetX), h)
    bar:SetPoint("CENTER", view)
    if p.style == "slim" then
        bar:SetStatusBarTexture(e.frame.barTexture)
        bar:SetStatusBarColor(1,1,1)
    else
        bar:SetStatusBarTexture("UI-HUD-CoolDownManager-Bar")
        bar:SetStatusBarColor(e.r,e.g,e.b)
    end
    Snap(bar:GetStatusBarTexture())
    PositionText(e)
    e.remaining = p.direction == "remaining"
    view:Show()
    Range(e)
end

local function Separate(p)
    -- The group is only an invisible parent here, not a positioning system.
    group:SetScale(1)
    group:ClearAllPoints()
    group:SetAllPoints(UIParent)
    group.track:Hide()
    group.border:Hide()
    for _, e in ipairs(entries) do
        if e.visible then
            local f, view = e.frame, e.view
            view:SetScale(UI.ScaleRatio(f, group))
            view:ClearAllPoints()
            view:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT")
            local width, height = f:GetSize()
            view:SetSize(width, height)
            PaintLane(e, p, true, width, height)
        end
    end
end

local function Combined(p, count)
    -- Fixed native main-hand anchor, even when only ranged is active.
    -- Grow upward from its bottom edge, away from the action bars.
    local source = entries[1].frame
    local width, height = source:GetSize()
    local rail = p.layout == "rail"
    local padX = math.min(5, width / 4)
    local padY = math.min(4, height / 4)
    local innerW = width - 2*padX
    local fillH = height - 2*padY
    -- At the native minimum height (15), the inset fill is only 7.5 high.
    -- Give the labels room inside the track without widening the fill.
    local laneH = math.min(height, math.max(14, fillH))
    local stride = laneH + p.spacing
    local totalH = rail and height or height + (count-1)*stride
    local gap = rail and math.min(2, innerW / (2*count)) or 0
    local laneW = rail and (innerW - (count-1)*gap)/count or innerW

    group:SetScale(UI.ScaleRatio(source, UIParent))
    group:ClearAllPoints()
    group:SetPoint("BOTTOMLEFT", source, "BOTTOMLEFT")
    group:SetSize(width, totalH)
    group.track:Show()
    group.border:SetShown(p.style == "resource")
    local index = 0
    for _, e in ipairs(entries) do
        if e.visible then
            local view = e.view
            view:SetScale(1)
            view:ClearAllPoints()
            local x = padX + (rail and index*(laneW+gap) or 0)
            local y = (height - laneH)/2 + (rail and 0 or index*stride)
            view:SetPoint("BOTTOMLEFT", group, "BOTTOMLEFT", x, y)
            view:SetSize(laneW, laneH)
            PaintLane(e, p, false, laneW, fillH)
            index = index + 1
        end
    end
end

local function Refresh()
    queued = false
    if failed or not entries then return end
    local p = Profile()
    local count = 0
    for _, e in ipairs(entries) do
        local f = e.frame
        e.visible = f:IsVisible() and (not f.isInEditMode or f:IsRangeCheckEnabled())
            and HasGeometry(f)
        if e.visible then count = count + 1 else e.view:Hide() end
    end
    if count == 0 then group:Hide(); return end

    -- A hidden, never-positioned managed main-hand system can lack a rect.
    -- Never invent coordinates or pick a moving group anchor. Show the real
    -- native separate positions until the user positions main hand in Edit Mode.
    if p.layout == "separate" then
        Separate(p)
    elseif HasGeometry(entries[1].frame) then
        missingAnchorWarned = false
        Combined(p, count)
    else
        if not missingAnchorWarned then
            print("NativeUI | Swing Timer: position Main Hand in Blizzard Edit Mode to anchor combined layouts. Showing native separate positions for now.")
            missingAnchorWarned = true
        end
        Separate(p)
    end
    group:Show()
end

local function RestoreNative()
    failed = true
    queued = false
    if group then group:Hide() end
    if entries then
        for _, e in ipairs(entries) do
            e.visible = false
            e.frame.Background:Show()
            e.frame.Border:Show()
            e.frame.StatusBar:Show()
        end
    end
    UI.initialized.SwingTimer = false
end

local function ApplyLayout()
    if not UI.Try("SwingTimer", "layout", Refresh) then RestoreNative() end
end

local function Schedule()
    if failed or queued then return end
    queued = true
    C_Timer.After(0, ApplyLayout)
end

local function Set(name, key, value)
    if options[key] and not Valid(key,value) then return end
    Profile(name)[key] = value
    Schedule()
end

local settings = {{name="NativeUI - Swing Timer", kind=LEM.SettingType.Divider}}
local function Controls()
    local function Add(key, title, low, high, step, desc)
        local setting = {key=key, name=title, default=defaults[key], desc=desc,
            get=function(name) return Profile(name)[key] end,
            set=function(name, value) Set(name, key, value) end}
        if options[key] then
            setting.kind = LEM.SettingType.Dropdown
            setting.values = {}
            for _, item in ipairs(options[key]) do
                table.insert(setting.values, {value=item[1], text=item[2]})
            end
        else
            setting.kind = LEM.SettingType.Slider
            setting.minValue, setting.maxValue, setting.valueStep = low, high, step
        end
        settings[#settings+1] = setting
        return setting
    end
    Add("layout","Presentation",nil,nil,nil,
        "Separate uses each Blizzard timer position. Combined layouts use Main Hand position, width, height and scale. Move the original Main Hand handle in Edit Mode.")
    Add("style","Appearance",nil,nil,nil,
        "Choose a native bevel, compact texture or thin progress fill.")
    Add("direction","Progress",nil,nil,nil,"Countdown text always shows Blizzard's remaining time.")
    Add("spacing","Lane spacing",0,12,1).hidden = function(name) return Profile(name).layout ~= "stack" end
    Add("thickness","Fill height",2,8,1).hidden = function(name) return Profile(name).style ~= "marker" end
end
Controls()

UI.settings.SwingTimer = function(category)
    for _, setting in ipairs(settings) do
        if setting.values then
            local proxy = Settings.RegisterProxySetting(category, "NativeSwingTimer_"..setting.key,
                Settings.VarType.String, setting.name, setting.default, function() return setting.get(active) end,
                function(value) setting.set(active,value) end)
            Settings.CreateDropdown(category, proxy, function()
                local list = Settings.CreateControlTextContainer()
                for _, item in ipairs(setting.values) do list:Add(item.value,item.text) end
                return list:GetData()
            end, setting.desc)
        end
    end
end

local function InstallFrames()
    assert(SwingTimerMainHandFrame and SwingTimerOffHandFrame and SwingTimerRangedFrame,
        "Blizzard_SwingTimer frames unavailable")
    for _, f in ipairs({SwingTimerMainHandFrame, SwingTimerOffHandFrame, SwingTimerRangedFrame}) do CheckAnchor(f) end
    group = CreateFrame("Frame", "NativeSwingTimerGroup", UIParent)
    group:SetRolesets("swingTimers")
    group:EnableMouse(false)
    group:Hide()
    group.track, group.border = Track(group)
    entries = {
        CreateLane(SwingTimerMainHandFrame, "MH", 1,0.76,0.35, 0.74,"0.6"),
        CreateLane(SwingTimerOffHandFrame, "OH", 0.47,0.78,1, 0.40,"1.2"),
        CreateLane(SwingTimerRangedFrame, "R", 0.56,0.90,0.42, 0.20,"2.4"),
    }
    for _, e in ipairs(entries) do
        for _, script in ipairs({"OnShow","OnHide","OnSizeChanged"}) do e.frame:HookScript(script,Schedule) end
        -- Size and visibility changes already fire the scripts above. During
        -- editing all native frames stay shown, even when eligibility changes.
        hooksecurefunc(e.frame, "UpdateFrameState", function(frame)
            if frame.isInEditMode and frame:IsRangeCheckEnabled() ~= e.visible then Schedule() end
        end)
        for _, method in ipairs({"SetIsInEditMode", "UpdateSystemSettingScale",
            "UpdateSystemSettingShowBarTitle", "UpdateSystemSettingShowTime"}) do
            hooksecurefunc(e.frame, method, Schedule)
        end
    end
    -- Extend the real native dialogs; no second drag handle or saved position.
    LEM:AddSystemSettings(Enum.EditModeSystem.SwingTimer, settings)
    LEM:RegisterCallback("create", function(name, _, source)
        if source and layouts[source] then layouts[name] = CopyTable(layouts[source]) end
    end)
    LEM:RegisterCallback("rename", function(old, name)
        layouts[name], layouts[old] = layouts[old], nil
    end)
    LEM:RegisterCallback("delete", function(name) layouts[name] = nil end)
    LEM:RegisterCallback("layout", function(name)
        active = name or "Modern"
        Schedule()
    end)
    active = LEM:GetActiveLayoutName() or active
    Refresh()
    -- Only retire Blizzard artwork after the renderer has been configured.
    for _, e in ipairs(entries) do
        e.frame.Background:Hide()
        e.frame.Border:Hide()
        e.frame.StatusBar:Hide()
    end
    UI.initialized.SwingTimer = true
end

-- Blizzard_SwingTimer is a startup addon. Defer only a login in combat.
local loader = CreateFrame("Frame")
loader:RegisterEvent("PLAYER_LOGIN")
loader:SetScript("OnEvent", function(self, event)
    self:UnregisterEvent(event)
    if InCombatLockdown() then
        self:RegisterEvent("PLAYER_REGEN_ENABLED")
    elseif not UI.Try("SwingTimer", "installation", InstallFrames) then
        RestoreNative()
    end
end)
