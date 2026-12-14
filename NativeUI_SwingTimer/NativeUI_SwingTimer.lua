local UI = NativeUI
local store = UI.Register("SwingTimer")
if not store then return end
-- Forever 16001. Only the native SwingTimerMixin runs a clock.
local LEM = UI.EditMode
local loader = CreateFrame("Frame")
local group, entries, queued, pending
local db = store
db.layouts = db.layouts or {}
local active = "Modern"
local origin = {point="CENTER", x=0, y=-205}
local defaults = {layout="separate", style="slim", direction="elapsed",
    width=240, height=16, spacing=3, thickness=4}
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
    if not db.layouts[name] then
        local p = {point=origin.point, x=origin.x, y=origin.y}
        for key, value in pairs(defaults) do p[key] = value end
        -- Preserve the pre-0.5 global choices as seeds for existing layouts.
        if Valid("layout", db.layout) then p.layout = db.layout end
        if Valid("style", db.style) then p.style = db.style end
        db.layouts[name] = p
    end
    return db.layouts[name]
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
    UI.Shadow(text)
    return text
end

-- Called after native SetFormattedText (after SetValue in Reset/OnUpdate).
-- ClearSwingTimer ends with ApplyRangePresentation, including when hidden.
local function Progress(e)
    if not e.visible then return end
    local source = e.frame.StatusBar
    local running = e.frame:HasSwingTimer()
    local sample = e.frame.isInEditMode and not running
    local value = sample and e.sample or source:GetValue()
    -- SetValue accepts restricted values. If a client restricts this
    -- fraction, mirror the leading edge in C instead of doing Lua math.
    local reverse = e.remaining and issecretvalue(value)
    if e.reverse ~= reverse then
        e.reverse = reverse
        e.bar:SetReverseFill(reverse)
    end
    if e.remaining and not reverse and (running or sample) then value = 1 - value end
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
    if not e.visible then return end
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
    frame.Background:Hide()
    frame.Border:Hide()
    frame.StatusBar:Hide()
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

local function DrawLane(e, p, index, count, height, stride)
    local view, bar = e.view, e.bar
    local separate = p.layout == "separate"
    local rail = p.layout == "rail"
    -- Forever's SwingTimerFrameTemplate insets the fill by 5 horizontally
    -- and 4 vertically. Shared tracks need that margin only at the outside.
    local width = p.width - 10
    local x, y = 5, 4 + (index-1)*stride
    local h = height - 8
    if rail then
        width = (width - (count-1)*2) / count
        x = x + (index-1)*(width+2)
    elseif separate then
        x, y = 0, y-4
    end
    view:ClearAllPoints()
    view:SetPoint("TOPLEFT", group, "TOPLEFT", x, -y)
    view:SetSize(separate and p.width or width, separate and height or h)
    e.track:SetShown(separate)
    e.border:SetShown(separate and p.style == "resource")

    -- The old marker preference now draws a thin, continuous fill.
    if p.style == "marker" then h = math.min(h, p.thickness) end
    bar:SetSize(width, h)
    bar:SetPoint("CENTER", view)
    if p.style == "slim" then
        bar:SetStatusBarTexture(e.frame.barTexture)
        bar:SetStatusBarColor(1,1,1)
    else
        bar:SetStatusBarTexture(UI.fill)
        bar:SetStatusBarColor(e.r,e.g,e.b)
    end
    Snap(bar:GetStatusBarTexture())
    PositionText(e)
    e.remaining = p.direction == "remaining"
    view:Show()
    Range(e)
end

-- BaseLayoutMixin filters ignoreInLayout before measuring children. Keep
-- Blizzard's saved anchors, layoutIndex and managed registration intact.
local function GroupSource(e, grouped)
    local f = e.frame
    if grouped and e.grouped and not f.ignoreInLayout then
        -- The action-bar override manager can reset this flag.
        f.ignoreInLayout = true
        if f.layoutParent then f.layoutParent:MarkDirty() end
    end
    if grouped ~= e.grouped then
        if grouped then
            e.oldIgnore = f.ignoreInLayout
            f.ignoreInLayout = true
        elseif e.grouped then
            f.ignoreInLayout = e.oldIgnore
            if f.isInEditMode then f:HighlightSystem() end
        end
        e.grouped = grouped
        if f.layoutParent then f.layoutParent:MarkDirty() end
    end
    if grouped and f.isHighlighted then f:ClearHighlight() end
end

local function Refresh()
    queued = false
    if not entries then return end
    local p = Profile()
    local count, hasText = 0, false
    pending = InCombatLockdown()
    for _, e in ipairs(entries) do
        local f = e.frame
        -- Separate exposes Blizzard's weapon settings handles in Edit Mode.
        -- Neither those handles nor the managed layout position our artwork.
        if not pending then GroupSource(e, not (f.isInEditMode and p.layout == "separate")) end
        e.visible = f:IsShown() and (not f.isInEditMode or f:IsRangeCheckEnabled())
        if e.visible then
            count = count + 1
            hasText = hasText or f.StatusBar.TypeLabel:IsShown() or f.StatusBar.TimeLabel:IsShown()
        else
            e.view:Hide()
        end
    end
    if count == 0 then group:Hide(); return end

    local separate = p.layout == "separate"
    local height = math.max(p.height, hasText and 22 or 12)
    local stride = p.layout == "rail" and 0 or (separate and height or height-8) + p.spacing
    group:ClearAllPoints()
    group:SetPoint(p.point, UIParent, p.point, p.x, p.y)
    group:SetSize(p.width, height + (count-1)*stride)
    group.track:SetShown(not separate)
    group.border:SetShown(not separate and p.style == "resource")
    local index = 0
    for _, e in ipairs(entries) do
        if e.visible then
            index = index + 1
            DrawLane(e, p, index, count, height, stride)
        end
    end
    group:Show()
end

local function Schedule()
    if queued then return end
    queued = true
    C_Timer.After(0, Refresh)
end

local function Set(name, key, value)
    if options[key] and not Valid(key,value) then return end
    Profile(name)[key] = value
    Schedule()
end

local settings = {}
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
    Add("layout","Layout",nil,nil,nil,
        "Drag Swing timers in Edit Mode to position all three presentations. Choose Separate bars to edit Blizzard weapon settings.")
    Add("style","Appearance",nil,nil,nil,
        "Single track puts each weapon in its own section of the same bar.")
    Add("direction","Progress",nil,nil,nil,"Countdown text always shows Blizzard's remaining time.")
    Add("width","Group width",200,480,4)
    Add("height","Lane or track height",12,32,1,"Text needs at least 22 including the frame.")
    Add("spacing","Lane spacing",0,12,1).hidden = function(name) return Profile(name).layout == "rail" end
    Add("thickness","Fill height",2,8,1).hidden = function(name) return Profile(name).style ~= "marker" end
end
Controls()

UI.settings.SwingTimer = function(category)
    for _, setting in ipairs(settings) do
        if setting.values then
            local proxy = Settings.RegisterProxySetting(category, "NativeSwingTimer_"..setting.key,
                "string", setting.name, setting.default, function() return setting.get(active) end,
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
    if entries or not db or not (SwingTimerMainHandFrame and SwingTimerOffHandFrame and SwingTimerRangedFrame) then return end
    if InCombatLockdown() then pending = true; return end
    group = CreateFrame("Frame", "NativeSwingTimerGroup", UIParent)
    group:SetRolesets("swingTimers")
    group:SetClampedToScreen(true)
    group:Hide()
    group.track, group.border = Track(group)
    entries = {
        CreateLane(SwingTimerMainHandFrame, "MH", 1,0.76,0.35, 0.74,"0.6"),
        CreateLane(SwingTimerOffHandFrame, "OH", 0.47,0.78,1, 0.40,"1.2"),
        CreateLane(SwingTimerRangedFrame, "R", 0.56,0.90,0.42, 0.20,"2.4"),
    }
    for _, e in ipairs(entries) do
        for _, script in ipairs({"OnShow","OnHide"}) do e.frame:HookScript(script,Schedule) end
        for _, method in ipairs({"SetIsInEditMode","HighlightSystem","SetAlpha","UpdateSystemSettingVisibility",
            "UpdateSystemSettingShowBarTitle","UpdateSystemSettingShowTime","UpdateFrameState"}) do
            hooksecurefunc(e.frame, method, Schedule)
        end
    end
    LEM:AddFrame(group, function(_, name, point, x, y)
        local p = Profile(name)
        p.point, p.x, p.y = point, x, y
    end, origin, "Swing timers")
    LEM:AddFrameSettings(group, settings)
    loader:UnregisterEvent("ADDON_LOADED")
    Schedule()
    UI.initialized.SwingTimer = true
end

local function Install()
    UI.Try("SwingTimer", "installation", InstallFrames)
end

loader:SetScript("OnEvent", function(_, event, addon)
    if event == "PLAYER_LOGIN" then
        UI.Layouts(db, function(name) active = name; Schedule() end)
        UI.AfterCombat(Install)
    elseif event == "ADDON_LOADED" and addon == "Blizzard_SwingTimer" then
        UI.AfterCombat(Install)
    elseif event == "PLAYER_REGEN_ENABLED" and pending then
        if entries then Schedule() else Install() end
    end
end)
loader:RegisterEvent("ADDON_LOADED")
loader:RegisterEvent("PLAYER_LOGIN")
loader:RegisterEvent("PLAYER_REGEN_ENABLED")
