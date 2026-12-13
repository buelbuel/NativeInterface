-- Forever 16001. Only the native SwingTimerMixin runs a clock.
local _, ns = ...
local LEM = ns.LibEditMode
local loader = CreateFrame("Frame")
local group, entries, db, queued, pending
local active = "Modern"
local origin = {point="CENTER", x=0, y=-205}
local defaults = {layout="separate", style="slim", direction="elapsed",
    width=240, height=16, spacing=3, thickness=4}
local options = {
    layout={{"separate","Separate bars"},{"stack","Combined stack"},{"rail","Single track"}},
    style={{"resource","Native bevel"},{"slim","Compact texture"},{"marker","Minimal markers"}},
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

local function Snap(texture)
    texture:SetSnapToPixelGrid(false)
    texture:SetTexelSnappingBias(0)
    return texture
end

local function Track(parent)
    local t = Snap(parent:CreateTexture(nil, "BACKGROUND"))
    t:Hide()
    return t
end

local function PaintTrack(t, bar, style)
    t:ClearAllPoints()
    if style == "resource" then
        t:SetAtlas("UI-HUD-CoolDownManager-Bar-BG")
        t:SetPoint("TOPLEFT", bar, "TOPLEFT", -2, 3)
        t:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", 6, -7)
    elseif style == "slim" then
        t:SetAtlas("ui-damagemeters-bar-shadowbg")
        t:SetAllPoints(bar)
    else
        t:SetColorTexture(0.47, 0.39, 0.28, 0.8)
        t:SetHeight(2)
        t:SetPoint("LEFT", bar)
        t:SetPoint("RIGHT", bar)
    end
    t:Show()
end

local function Label(parent)
    local text = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    text:SetWordWrap(false)
    text:SetShadowColor(0,0,0,1)
    text:SetShadowOffset(1,-1)
    return text
end

-- Called after native SetFormattedText (after SetValue in Reset/OnUpdate).
-- ClearSwingTimer ends with ApplyRangePresentation, including when hidden.
local function Progress(e)
    if not e.visible then return end
    local source = e.frame.StatusBar
    local running = source.Pip:IsShown()
    local sample = e.frame.isInEditMode and not running
    local value = sample and e.sample or source:GetValue()
    -- SetValue accepts restricted values. If a client restricts this
    -- fraction, mirror the leading edge in C instead of doing Lua math.
    local reverse = e.remaining and issecretvalue(value)
    if e.reverse ~= reverse then
        e.reverse = reverse
        e.bar:SetReverseFill(reverse)
        local edge = reverse and "LEFT" or "RIGHT"
        e.pip:ClearAllPoints()
        e.pip:SetPoint(edge, e.bar:GetStatusBarTexture(), edge, 0, e.offset)
    end
    if e.remaining and not reverse and (running or sample) then value = 1 - value end
    e.bar:SetValue(value)
    e.pip:SetShown(running or sample)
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
end

local function Range(e)
    if not e.visible then return end
    local f = e.frame
    local alpha = f.StatusBar:GetAlpha()
    e.view:SetAlpha(alpha * (e.grouped and f:GetAlpha() or 1))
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
    local view = CreateFrame("Frame", nil, frame)
    local bar = CreateFrame("StatusBar", nil, view)
    bar:SetMinMaxValues(0,1)
    local pip = Snap(bar:CreateTexture(nil, "ARTWORK", nil, 2))
    local e = {frame=frame, view=view, bar=bar, pip=pip, track=Track(view),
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

local function PositionText(e, rail, slot, slots, width)
    local source = e.frame.StatusBar
    local title, time = e.title, e.time
    local showTitle = source.TypeLabel:IsShown()
    e.showTime = source.TimeLabel:IsShown()
    e.coloredTime = rail and not showTitle
    title:SetShown(showTitle)
    time:SetShown(e.showTime)
    title:ClearAllPoints()
    time:ClearAllPoints()
    if not (showTitle or e.showTime) then return end

    local cell = rail and width / slots or width
    local x = rail and (slot - 0.5) * cell or width / 2
    local y = rail and -7 or 0
    local anchor = rail and "TOPLEFT" or "LEFT"
    local compact = rail or cell < 128
    local reserve = e.showTime and math.min(40, cell * 0.54) or 0
    title:SetText(compact and e.short or source.TypeLabel:GetText())
    local pairWidth = rail and e.showTime and math.min(cell,72) or cell
    title:SetWidth(math.max(1, pairWidth - reserve - 8))
    time:SetWidth(math.max(1, reserve))
    if rail and not (showTitle and e.showTime) then
        local single = showTitle and title or time
        single:SetJustifyH("CENTER")
        single:SetPoint("CENTER", e.view, anchor, x, y)
    else
        local half = pairWidth / 2
        title:SetJustifyH("LEFT")
        time:SetJustifyH("RIGHT")
        title:SetPoint("LEFT", e.view, anchor, x-half+4, y)
        time:SetPoint("RIGHT", e.view, anchor, x+half-4, y)
    end
end

local function DrawLane(e, p, index, count, slot, slots, height, gap)
    local rail = p.layout == "rail"
    local view, bar, pip = e.view, e.bar, e.pip
    local parent = e.grouped and group or e.frame
    if view:GetParent() ~= parent then view:SetParent(parent) end
    view:ClearAllPoints()
    if p.layout == "stack" then
        view:SetSize(p.width, height)
        view:SetPoint("TOPLEFT", group, "TOPLEFT", 0, -(index-1)*(height+gap))
    else
        view:SetAllPoints(parent)
    end
    local width = e.grouped and p.width or parent:GetWidth()
    if not e.grouped then height = parent:GetHeight() end
    local bevel = p.style == "resource"
    local inset = bevel and 6 or 3
    local h = math.max(3, height - (bevel and 8 or 2))
    if p.style == "slim" then h = math.min(h, height * 0.64) end
    if rail then h = math.max(h, count * 3) end
    bar:ClearAllPoints()
    bar:SetSize(math.max(1,width-2*inset), h)
    bar:SetPoint("CENTER", view, "CENTER", 0, rail and slots > 0 and -8 or 0)
    bar:SetStatusBarTexture(bevel and "UI-HUD-CoolDownManager-Bar" or e.frame.barTexture)
    local fill = Snap(bar:GetStatusBarTexture())
    local marker = rail or p.style == "marker"
    fill:SetAlpha(marker and 0 or 1)
    if bevel then bar:SetStatusBarColor(e.r,e.g,e.b) else bar:SetStatusBarColor(1,1,1) end
    pip:SetWidth(marker and p.thickness or 2)
    -- Separate vertical notches stay readable even at identical progress.
    local segment = rail and h / count or h
    pip:SetHeight(segment)
    e.offset = rail and h/2-(index-0.5)*segment or 0
    e.reverse = nil
    if marker then pip:SetColorTexture(e.r,e.g,e.b,1)
    else pip:SetColorTexture(1,0.88,0.64,1) end
    if rail then
        e.track:Hide()
        if index == 1 then PaintTrack(group.track, bar, p.style) end
    else
        PaintTrack(e.track, bar, p.style)
    end
    PositionText(e, rail, slot, slots, width)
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
        if InCombatLockdown() then
            pending = true
        else
            f.ignoreInLayout = true
            f.layoutParent:MarkDirty()
        end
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

local applied
local function Refresh()
    queued = false
    if not entries then return end
    local p = Profile()
    local grouped = p.layout ~= "separate"
    -- Defer changes to Blizzard's managed layout. Ordinary combat show/hide
    -- only reflows our own views, never the native timer frames.
    pending = InCombatLockdown() and entries[1].grouped ~= grouped
    if pending then
        if not applied then return end
        p = applied
        grouped = p.layout ~= "separate"
    else
        applied = CopyTable(p)
    end
    local count, slots = 0, 0
    for _, e in ipairs(entries) do
        local f = e.frame
        GroupSource(e, grouped)
        -- In Edit Mode all source frames are shown. Forever registers
        -- range checks exactly for enabled, equipped, non-hidden timers.
        -- Calling ShouldHandleSwing here would re-read restricted speeds.
        e.visible = f:IsShown() and (not grouped or not f.isInEditMode or f:IsRangeCheckEnabled())
        e.hasText = f.StatusBar.TypeLabel:IsShown() or f.StatusBar.TimeLabel:IsShown()
        if e.visible then
            count = count + 1
            if e.hasText then slots = slots + 1 end
        else
            e.view:Hide()
        end
    end
    group.track:Hide()
    local rail = p.layout == "rail"
    local gap = p.spacing
    local height = p.height
    if grouped then
        if not rail and slots > 0 then height = math.max(14, height) end
        group:ClearAllPoints()
        group:SetPoint(p.point, UIParent, p.point, p.x, p.y)
        group:SetSize(p.width, rail and height + (slots > 0 and 16 or 0)
            or height + math.max(0,count-1)*(height+gap))
    end
    group:SetShown(grouped and count > 0)
    local index, slot = 0, 0
    for _, e in ipairs(entries) do
        if e.visible then
            index = index + 1
            if e.hasText then slot = slot + 1 end
            DrawLane(e, p, index, count, slot, slots, height, gap)
        end
    end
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

local function Controls()
    local category = Settings.RegisterVerticalLayoutCategory("Native Swing Timer")
    local settings = {}
    local function Add(key, title, low, high, step, desc)
        local setting = {name=title, default=defaults[key], desc=desc,
            get=function(name) return Profile(name)[key] end,
            set=function(name, value) Set(name, key, value) end}
        if options[key] then
            setting.kind = LEM.SettingType.Dropdown
            setting.values = {}
            for _, item in ipairs(options[key]) do
                table.insert(setting.values, {value=item[1], text=item[2]})
            end
            local proxy = Settings.RegisterProxySetting(category, "NativeSwingTimer_"..key,
                "string", title, defaults[key], function() return Profile()[key] end,
                function(value) Set(active,key,value) end)
            Settings.CreateDropdown(category, proxy, function()
                local list = Settings.CreateControlTextContainer()
                for _, item in ipairs(options[key]) do list:Add(item[1],item[2]) end
                return list:GetData()
            end, desc)
        else
            setting.kind = LEM.SettingType.Slider
            setting.minValue, setting.maxValue, setting.valueStep = low, high, step
        end
        settings[#settings+1] = setting
        return setting
    end
    Add("layout","Layout",nil,nil,nil,
        "Per Edit Mode layout. Use Separate bars to edit Blizzard weapon settings. Grouped layouts move together in Edit Mode.")
    Add("style","Appearance",nil,nil,nil,
        "Single track always uses colored markers. Appearance changes its shared track.")
    Add("direction","Progress",nil,nil,nil,"Countdown text always shows Blizzard's remaining time.")
    Add("width","Group width",200,480,4)
    Add("height","Lane or track height",12,32,1,"Text lanes use at least 14. Single track adds a shared text row when needed.")
    Add("spacing","Lane spacing",0,12,1).hidden = function(name) return Profile(name).layout ~= "stack" end
    Add("thickness","Marker width",2,8,1).hidden = function(name)
        local p = Profile(name)
        return p.layout ~= "rail" and p.style ~= "marker"
    end
    LEM:AddFrameSettings(group, settings)
    Settings.RegisterAddOnCategory(category)
end

local function Install()
    if entries or not db or not (SwingTimerMainHandFrame and SwingTimerOffHandFrame and SwingTimerRangedFrame) then return end
    if InCombatLockdown() then pending = true; return end
    group = CreateFrame("Frame", "NativeSwingTimerGroup", UIParent)
    group:SetRolesets("swingTimers")
    group:SetClampedToScreen(true)
    group:Hide()
    group.track = Track(group)
    entries = {
        CreateLane(SwingTimerMainHandFrame, "MH", 1,0.76,0.35, 0.74,"0.6"),
        CreateLane(SwingTimerOffHandFrame, "OH", 0.47,0.78,1, 0.40,"1.2"),
        CreateLane(SwingTimerRangedFrame, "R", 0.56,0.90,0.42, 0.20,"2.4"),
    }
    for _, e in ipairs(entries) do
        for _, script in ipairs({"OnShow","OnHide","OnSizeChanged"}) do e.frame:HookScript(script,Schedule) end
        for _, method in ipairs({"SetIsInEditMode","HighlightSystem","SetAlpha","UpdateSystemSettingVisibility",
            "UpdateSystemSettingShowBarTitle","UpdateSystemSettingShowTime","UpdateFrameState"}) do
            hooksecurefunc(e.frame, method, Schedule)
        end
    end
    LEM:AddFrame(group, function(_, name, point, x, y)
        local p = Profile(name)
        p.point, p.x, p.y = point, x, y
    end, origin, "Swing timers")
    LEM:RegisterCallback("layout", function(name) active = name or "Modern"; Schedule() end)
    LEM:RegisterCallback("create", function(name, _, source)
        if source then db.layouts[name] = CopyTable(Profile(source)) end
    end)
    LEM:RegisterCallback("rename", function(old, name)
        db.layouts[name], db.layouts[old] = db.layouts[old], nil
    end)
    LEM:RegisterCallback("delete", function(name) db.layouts[name] = nil end)
    Controls()
    loader:UnregisterEvent("ADDON_LOADED")
    Schedule()
end

loader:SetScript("OnEvent", function(_, event, addon)
    if event == "PLAYER_LOGIN" then
        NativeSwingTimerDB = type(NativeSwingTimerDB) == "table" and NativeSwingTimerDB or {}
        db = NativeSwingTimerDB
        db.layouts = db.layouts or {}
        Install()
    elseif event == "ADDON_LOADED" and addon == "Blizzard_SwingTimer" then
        Install()
    elseif event == "PLAYER_REGEN_ENABLED" and pending then
        if entries then Schedule() else Install() end
    end
end)
loader:RegisterEvent("ADDON_LOADED")
loader:RegisterEvent("PLAYER_LOGIN")
loader:RegisterEvent("PLAYER_REGEN_ENABLED")
