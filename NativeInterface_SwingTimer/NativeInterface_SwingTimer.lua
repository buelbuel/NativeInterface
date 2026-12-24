local UI = NativeInterface
local db = UI.Register("SwingTimer")
if not db then return end

local group, entries, queued, failed, missingAnchorWarned
local loader = CreateFrame("Frame")
local defaults = {layout="stack", style="resource", direction="elapsed",
    spacing=3, thickness=4}
local options = {
    layout={
        {value="separate", text="Separate bars"},
        {value="stack", text="Combined stack"},
        {value="rail", text="Single track"},
    },
    style={
        {value="resource", text="Native"},
        {value="slim", text="Modern"},
        {value="marker", text="Thin fill"},
    },
    direction={
        {value="elapsed", text="Elapsed (fills)"},
        {value="remaining", text="Remaining (right to left)"},
    },
}

local function Valid(key, value)
    for _, item in ipairs(options[key]) do
        if item.value == value then return true end
    end
end

local preferencesReady
local function InitializePreferences()
    if preferencesReady then return end
    for key, value in pairs(defaults) do
        if type(db[key]) ~= type(value) or (options[key] and not Valid(key, db[key])) then
            db[key] = value
        end
    end
    db.spacing = math.max(0, math.min(12, db.spacing))
    db.thickness = math.max(2, math.min(8, db.thickness))
    preferencesReady = true
end

local function Track(parent)
    local background = UI.Smooth(parent:CreateTexture(nil, "BACKGROUND"))
    background:SetAtlas("ui-swingtimerbar-background")
    background:SetAllPoints(parent)
    local border = UI.Smooth(parent:CreateTexture(nil, "BORDER"))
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
-- ClearSwingTimer uses plain SetText and needs a separate notification.
local function Progress(e)
    if failed or not e.visible then return end
    local source = e.frame.StatusBar
    local running = e.frame:HasSwingTimer()
    local sample = e.frame.isInEditMode and not running
    local value = sample and e.sample or source:GetValue()
    -- SetValue accepts restricted values. If a client restricts this
    -- fraction, mirror the leading edge in C instead of doing Lua math.
    local restricted = issecretvalue(value)
    local reverse = e.remaining and restricted
    if e.reverse ~= reverse then
        e.reverse = reverse
        e.bar:SetReverseFill(reverse)
    end
    if e.remaining and not reverse and (sample or running) then value = 1 - value end
    if restricted then
        e.lastValue = nil
        e.bar:SetValue(value)
    elseif value ~= e.lastValue then
        e.lastValue = value
        e.bar:SetValue(value)
    end
    if e.showTime then
        local text = sample and e.sampleTime or source.TimeLabel:GetText()
        -- Never compare, retain or inspect restricted countdown values.
        if issecretvalue(text) then
            e.lastTime, e.timeInitialized = nil, false
            e.time:SetText(text)
        elseif e.lastTime ~= text or not e.timeInitialized then
            e.lastTime, e.timeInitialized = text, true
            e.time:SetText(text)
        end
    end
end

local function TrackOpacity()
    local opacity = 0
    for _, lane in ipairs(entries) do
        if lane.visible then opacity = math.max(opacity, lane.view:GetAlpha()) end
    end
    if group.lastOpacity == opacity then return end
    group.lastOpacity = opacity
    group.track:SetAlpha(opacity)
    group.border:SetAlpha(opacity)
end

local function Opacity(e)
    if failed or not e.visible then return end
    local f = e.frame
    local alpha = f.StatusBar:GetAlpha() * f:GetAlpha()
    if e.alpha == alpha then return end
    e.alpha = alpha
    e.view:SetAlpha(alpha)
    if group.track:IsShown() then TrackOpacity() end
end

local function Range(e)
    if failed or not e.visible then return end
    Opacity(e)
    local out = e.frame:IsOutOfRange()
    if e.out == out and e.coloredTitle == e.showTitle then return end
    e.out, e.coloredTitle = out, e.showTitle
    if out then
        e.title:SetTextColor(1,0.2,0.2)
        e.time:SetTextColor(1,0.2,0.2)
    else
        e.title:SetTextColor(e.r,e.g,e.b)
        if not e.showTitle then e.time:SetTextColor(e.r,e.g,e.b)
        else e.time:SetTextColor(1,1,1) end
    end
end

local function CreateLane(frame, short, r, g, b, sample, sampleTime)
    local view = CreateFrame("Frame", nil, group)
    view:SetClipsChildren(true)
    local bar = CreateFrame("StatusBar", nil, view)
    bar:SetMinMaxValues(0,1)
    bar:SetPoint("CENTER", view)
    local track, border = Track(view)
    local flat = view:CreateTexture(nil, "BACKGROUND")
    flat:SetAllPoints()
    flat:SetColorTexture(unpack(UI.colors.surface))
    local e = {frame=frame, view=view, flat=flat, bar=bar, track=track, border=border,
        edge=UI.Edge(view, flat), title=Label(bar), time=Label(bar), r=r, g=g, b=b,
        sample=sample, sampleTime=sampleTime}
    e.title:SetText(short)
    -- Do not hide the timer itself. OnHide destroys its active swing.
    view:Hide()
    hooksecurefunc(frame.StatusBar.TimeLabel, "SetFormattedText", function() Progress(e) end)
    hooksecurefunc(frame, "ClearSwingTimer", function() Progress(e) end)
    hooksecurefunc(frame, "ApplyRangePresentation", function() Range(e) end)
    hooksecurefunc(frame, "SetAlpha", function() Opacity(e) end)
    return e
end

-- Keep a fixed gap between the abbreviation and the countdown. Changing
-- digits must not shift the label or the position of the next weapon.
local function PositionText(e)
    local source = e.frame.StatusBar
    local title, time = e.title, e.time
    local showTitle = source.TypeLabel:IsShown()
    local showTime = source.TimeLabel:IsShown()
    if showTime == e.showTime and showTitle == e.showTitle then return end
    e.showTime, e.showTitle = showTime, showTitle
    title:SetShown(showTitle)
    time:SetShown(showTime)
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

local function PaintLane(e, p, ownTrack, width, height)
    local view, bar = e.view, e.bar
    e.flat:SetShown(p.style == "slim")
    UI.ShowEdge(e.edge, p.style == "slim")
    e.track:SetShown(ownTrack and p.style == "resource")
    e.border:SetShown(ownTrack and p.style == "resource")
    -- All fills and text live inside the lane. No pip/spark is created.
    local insetX = p.style == "slim" and UI.Pixel(view) or (ownTrack and math.min(5, width / 4) or 0)
    local insetY = p.style == "slim" and UI.Pixel(view) or (ownTrack and math.min(4, height / 4) or 0)
    local h = math.max(1, height - 2*insetY)
    if p.style == "marker" then h = math.min(h, p.thickness) end
    bar:SetSize(math.max(1, width - 2*insetX), h)
    local slim = p.style == "slim"
    if e.slim ~= slim then
        e.slim = slim
        if slim then
            bar:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
            bar:SetStatusBarColor(e.r*.84,e.g*.84,e.b*.84)
        else
            bar:SetStatusBarTexture("UI-HUD-CoolDownManager-Bar")
            bar:SetStatusBarColor(e.r,e.g,e.b)
        end
        UI.Smooth(bar:GetStatusBarTexture())
    end
    PositionText(e)
    e.remaining = p.direction == "remaining"
    view:Show()
    Range(e)
    Progress(e)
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
    -- A native bevel belongs to one native-height bar, not a tall stack.
    local framedStack = not rail and p.style == "resource"
    local padX = math.min(5, width / 4)
    local padY = math.min(4, height / 4)
    local innerW = width - 2*padX
    local fillH = height - 2*padY
    -- At the native minimum height (15), the inset fill is only 7.5 high.
    -- Give the labels room inside the track without widening the fill.
    local laneH = framedStack and height or math.min(height, math.max(14, fillH))
    local stride = laneH + p.spacing
    local totalH = rail and height or height + (count-1)*stride
    local gap = rail and math.min(2, innerW / (2*count)) or 0
    local laneW = framedStack and width or (rail and (innerW - (count-1)*gap)/count or innerW)

    group:SetScale(UI.ScaleRatio(source, UIParent))
    group:ClearAllPoints()
    group:SetPoint("BOTTOMLEFT", source, "BOTTOMLEFT")
    group:SetSize(width, totalH)
    group.track:SetShown(rail and p.style == "resource")
    group.border:SetShown(rail and p.style == "resource")
    local index = 0
    for _, e in ipairs(entries) do
        if e.visible then
            local view = e.view
            view:SetScale(1)
            view:ClearAllPoints()
            local x = framedStack and 0 or padX + (rail and index*(laneW+gap) or 0)
            local y = (height - laneH)/2 + (rail and 0 or index*stride)
            view:SetPoint("BOTTOMLEFT", group, "BOTTOMLEFT", x, y)
            view:SetSize(laneW, laneH)
            PaintLane(e, p, framedStack, laneW, framedStack and height or fillH)
            index = index + 1
        end
    end
end

local function Refresh()
    queued = false
    if failed or not entries then return end
    local p = db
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
            print("NativeInterface | Swing Timer: position Main Hand in Blizzard Edit Mode to anchor combined layouts. Showing native separate positions for now.")
            missingAnchorWarned = true
        end
        Separate(p)
    end
    if group.track:IsShown() then TrackOpacity() end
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
    if failed or queued or not entries then return end
    queued = true
    C_Timer.After(0, ApplyLayout)
end

local function Set(key, value)
    if type(value) ~= type(defaults[key]) or (options[key] and not Valid(key,value)) then return end
    if key == "spacing" then value = math.max(0, math.min(12, value)) end
    if key == "thickness" then value = math.max(2, math.min(8, value)) end
    if db[key] == value then return end
    db[key] = value
    Schedule()
end

UI.settings.SwingTimer = function(category)
    InitializePreferences()
    local function Control(key, name, tooltip, low, high)
        local choices = options[key]
        local proxy = UI.Option("SwingTimer",key,category, "NativeInterface_SwingTimer_"..key,
            choices and Settings.VarType.String or Settings.VarType.Number,
            name, defaults[key], function() return db[key] end,
            function(value) Set(key, value) end)
        if choices then
            Settings.CreateDropdown(category, proxy, function()
                local list = Settings.CreateControlTextContainer()
                for _, item in ipairs(choices) do list:Add(item.value,item.text) end
                return list:GetData()
            end, tooltip)
        else
            Settings.CreateSlider(category, proxy, Settings.CreateSliderOptions(low, high, 1), tooltip)
        end
    end
    Control("layout", "Presentation", "Separate uses each Blizzard timer position. Combined layouts use Main Hand. Move and resize native timers in Edit Mode.")
    Control("style", "Appearance", "Native frames each stacked bar. Modern uses a flat track with a tinted fill. Thin fill shows only progress and enabled labels, without a background.")
    Control("direction", "Progress", "Countdown text always shows Blizzard's remaining time.")
    Control("spacing", "Lane spacing", "Spacing between lanes in Combined stack.", 0, 12)
    Control("thickness", "Fill height", "Height of the Thin fill style.", 2, 8)
end

local function InstallFrames()
    InitializePreferences()
    assert(SwingTimerMainHandFrame and SwingTimerOffHandFrame and SwingTimerRangedFrame,
        "Blizzard_SwingTimer frames unavailable")
    for _, f in ipairs({SwingTimerMainHandFrame, SwingTimerOffHandFrame, SwingTimerRangedFrame}) do CheckAnchor(f) end
    group = CreateFrame("Frame", nil, UIParent)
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
    -- Native frame hooks follow geometry and visibility. A native layout
    -- switch can also reposition hidden timers without changing their size.
    loader:RegisterEvent("EDIT_MODE_LAYOUTS_UPDATED")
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
loader:RegisterEvent("PLAYER_LOGIN")
loader:SetScript("OnEvent", function(self, event)
    if event == "EDIT_MODE_LAYOUTS_UPDATED" then
        Schedule()
        return
    end
    self:UnregisterEvent(event)
    if InCombatLockdown() then
        self:RegisterEvent("PLAYER_REGEN_ENABLED")
    elseif not UI.Try("SwingTimer", "installation", InstallFrames) then
        RestoreNative()
    end
end)
