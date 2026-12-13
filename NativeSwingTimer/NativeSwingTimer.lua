-- Presentation only. Blizzard owns swing timing, visibility and Edit Mode.
local WHITE = "Interface\\Buttons\\WHITE8X8"
local FILL = "UI-HUD-CoolDownManager-Bar"
local TRACK = "UI-HUD-CoolDownManager-Bar-BG"
local DEFAULT_STYLE, DEFAULT_LAYOUT = "slim", "separate"
local styles = { resource=true, slim=true, marker=true }
local layouts = { separate=true, stack=true, rail=true }
local frames, saved, queued, pending, settingsRegistered
local loader = CreateFrame("Frame")

local function InitDB()
    if type(NativeSwingTimerDB) ~= "table" then NativeSwingTimerDB = {} end
    saved = NativeSwingTimerDB
    if not styles[saved.style] then saved.style = DEFAULT_STYLE end
    if not layouts[saved.layout] then saved.layout = DEFAULT_LAYOUT end
end

local function Capture(region)
    local points = {}
    for i=1,region:GetNumPoints() do
        points[i] = {region:GetPoint(i)}
    end
    return points
end

local function Restore(region, points)
    region:ClearAllPoints()
    for _, point in ipairs(points) do region:SetPoint(unpack(point)) end
end

local function Attach(region, relative, left, top, right, bottom)
    region:ClearAllPoints()
    region:SetPoint("TOPLEFT", relative, "TOPLEFT", left, top)
    region:SetPoint("BOTTOMRIGHT", relative, "BOTTOMRIGHT", right, bottom)
end

local function Setup(frame, r, g, b)
    local bar = frame.StatusBar
    local entry = {
        frame=frame, bar=bar, background=frame.Background,
        barPoints=Capture(bar), backgroundPoints=Capture(frame.Background),
        r=r, g=g, b=b,
    }
    bar:SetStatusBarTexture(FILL)
    entry.fill = bar:GetStatusBarTexture()
    entry.fill:SetVertexColor(r,g,b,1)
    frame.Border:SetColorTexture(0,0,0,0)
    local pip = bar.Pip
    pip:ClearAllPoints()
    pip:SetPoint("TOPRIGHT", entry.fill, "TOPRIGHT")
    pip:SetPoint("BOTTOMRIGHT", entry.fill, "BOTTOMRIGHT")
    local shadow = bar.TypeLabelShadow
    shadow:SetTexture(WHITE)
    shadow:SetGradient("HORIZONTAL", CreateColor(0,0,0,0.30), CreateColor(0,0,0,0))
    shadow:ClearAllPoints()
    shadow:SetPoint("TOPLEFT", bar, "TOPLEFT")
    shadow:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT")
    return entry
end

local function Paint(entry, style, sharedTrack, group)
    local bar, frame, background = entry.bar, entry.frame, entry.background
    local marker = style == "marker"
    entry.fill:SetAlpha(marker and 0 or 1)
    if marker then
        bar.Pip:SetColorTexture(entry.r, entry.g, entry.b, 1)
        bar.Pip:SetWidth(3)
    else
        bar.Pip:SetColorTexture(0.91,0.80,0.61,1)
        bar.Pip:SetWidth(2)
    end
    if not sharedTrack then
        background:SetColorTexture(0,0,0,0)
    elseif style == "resource" then
        background:SetAtlas(TRACK)
    else
        background:SetColorTexture(0.055,0.045,0.035,0.92)
    end
    -- The resource-style separate frame uses its own native footprint.
    -- Compact modes put the track directly behind the actual fill.
    if not group and style == "resource" then
        Restore(background, entry.backgroundPoints)
    else
        Attach(background, bar, -1, 1, 1, -1)
    end
end

local function PositionSeparate(entry, style)
    if style == "resource" then
        Restore(entry.bar, entry.barPoints)
    else
        -- Reduce decorative padding without changing Blizzard's outer size.
        Attach(entry.bar, entry.frame, 2,-1,-2,1)
    end
end

local function HasText(entry)
    return entry.bar.TypeLabel:IsShown() or entry.bar.TimeLabel:IsShown()
end

local function Refresh()
    queued = false
    if not frames then return end
    -- These are ordinary presentation regions, not secure action buttons.
    -- If a future client protects them, postpone geometry until combat ends.
    if InCombatLockdown() then
        for _, entry in ipairs(frames) do
            if (entry.frame.IsProtected and entry.frame:IsProtected())
                or (entry.bar.IsProtected and entry.bar:IsProtected()) then
                pending = true
                return
            end
        end
    end
    pending = false
    local layout, style = saved.layout, saved.style
    local visible, editing = {}, false
    for _, entry in ipairs(frames) do
        if entry.frame.isInEditMode then editing = true end
        if entry.frame:IsShown() then visible[#visible+1] = entry end
    end
    if editing then layout = "separate" end
    -- Keep native text options authoritative. One shared rail cannot fit
    -- multiple independent labels; automatically use compact lanes instead.
    if layout == "rail" then
        for _, entry in ipairs(visible) do
            if HasText(entry) then layout = "stack"; break end
        end
    end
    -- Always restore independent anchors first. No native frame, its
    -- managed-container footprint, or its saved position is moved.
    for _, entry in ipairs(frames) do
        PositionSeparate(entry, style)
        Paint(entry, style, true, false)
    end
    if layout == "separate" or #visible == 0 then return end

    local leader, previous = visible[1], nil
    for _, entry in ipairs(visible) do
        local bar = entry.bar
        if layout == "rail" then
            if entry ~= leader then
                Attach(bar, leader.bar, 0,0,0,0)
            end
            Paint(entry, "marker", entry == leader, true)
        else
            if previous then
                -- Anchor to the preceding visual lane, not the native
                -- frame. Keep the follower's own height and scale.
                local height = math.max(2, entry.frame:GetHeight() - (style == "resource" and 8 or 2))
                bar:ClearAllPoints()
                bar:SetPoint("TOPLEFT", previous.bar, "BOTTOMLEFT", 0,-3)
                bar:SetPoint("TOPRIGHT", previous.bar, "BOTTOMRIGHT", 0,-3)
                bar:SetPoint("BOTTOMLEFT", previous.bar, "BOTTOMLEFT", 0,-3-height)
                bar:SetPoint("BOTTOMRIGHT", previous.bar, "BOTTOMRIGHT", 0,-3-height)
            end
            Paint(entry, style, true, true)
        end
        previous = entry
    end
end

local function Schedule()
    if queued then return end
    queued = true
    C_Timer.After(0, Refresh)
end

local function Install()
    if frames then return true end
    if not (SwingTimerMainHandFrame and SwingTimerOffHandFrame and SwingTimerRangedFrame) then return false end
    frames = {
        Setup(SwingTimerMainHandFrame, 0.88,0.64,0.30),
        Setup(SwingTimerOffHandFrame, 0.40,0.65,0.90),
        Setup(SwingTimerRangedFrame, 0.42,0.78,0.36),
    }
    for _, entry in ipairs(frames) do
        local frame = entry.frame
        for _, script in ipairs({"OnShow","OnHide","OnSizeChanged"}) do
            frame:HookScript(script, Schedule)
        end
        for _, method in ipairs({"SetIsInEditMode","UpdateSystemSettingScale",
            "UpdateSystemSettingShowBarTitle","UpdateSystemSettingShowTime"}) do
            if type(frame[method]) == "function" then hooksecurefunc(frame, method, Schedule) end
        end
    end
    Refresh()
    return true
end

local function RegisterSettings()
    if settingsRegistered or not Settings or not Settings.RegisterProxySetting
        or not Settings.RegisterVerticalLayoutCategory then return end
    local category = Settings.RegisterVerticalLayoutCategory("Native Swing Timer")
    local function Dropdown(key, name, default, values, tooltip)
        local setting = Settings.RegisterProxySetting(category, "NativeSwingTimer_" .. key,
            "string", name, default, function() return saved[key] end,
            function(value)
                if (key == "style" and styles[value]) or (key == "layout" and layouts[value]) then
                    saved[key] = value
                    Schedule()
                end
            end)
        Settings.CreateDropdown(category, setting, function()
            local options = Settings.CreateControlTextContainer()
            for _, item in ipairs(values) do options:Add(item[1], item[2]) end
            return options:GetData()
        end, tooltip)
    end
    Dropdown("style", "Bar appearance", DEFAULT_STYLE,
        {{"resource","Native bevel"},{"slim","Slim textured bar"},{"marker","Progress marker only"}},
        "Changes only the appearance of the native swing timers. Set bar size, visibility, labels and countdown in Edit Mode.")
    Dropdown("layout", "Layout", DEFAULT_LAYOUT,
        {{"separate","Separate (native positions)"},{"stack","Compact stack"},{"rail","Single track (colored markers)"}},
        "Groups visible timers at the first visible native timer, using its width. Single track uses compact lanes if any native title or time is enabled. Edit Mode always shows individual native frames.")
    Settings.RegisterAddOnCategory(category)
    settingsRegistered = true
end

InitDB()
RegisterSettings()
if not Install() then loader:RegisterEvent("ADDON_LOADED") end
loader:RegisterEvent("PLAYER_LOGIN")
loader:RegisterEvent("PLAYER_REGEN_ENABLED")
loader:SetScript("OnEvent", function(self, event, addon)
    if event == "ADDON_LOADED" and addon == "Blizzard_SwingTimer" then
        if Install() then self:UnregisterEvent("ADDON_LOADED") end
    elseif event == "PLAYER_LOGIN" then
        RegisterSettings()
        if Install() then self:UnregisterEvent("ADDON_LOADED") end
        self:UnregisterEvent("PLAYER_LOGIN")
    elseif event == "PLAYER_REGEN_ENABLED" and pending then
        Schedule()
    end
end)
