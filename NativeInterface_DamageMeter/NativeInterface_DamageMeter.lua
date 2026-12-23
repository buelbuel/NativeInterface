local UI = NativeInterface
local store = UI.Register("DamageMeter")
if not store then return end

local defaults = { header = "native", background = "native", showHandle = true, editHeader = true }
for key, value in pairs(defaults) do
    if type(store[key]) ~= type(value) then store[key] = value end
end

local headers = { {"native", "Native"}, {"modern", "Modern"}, {"transparent", "Transparent"}, {"headerless", "Headerless"} }
local backgrounds = { {"native", "Native"}, {"flat", "Flat"}, {"transparent", "Transparent"} }
if store.header ~= "native" and store.header ~= "transparent" and store.header ~= "headerless" and store.header ~= "modern" then store.header = defaults.header end
if store.background ~= "native" and store.background ~= "flat" and store.background ~= "transparent" then store.background = defaults.background end
local live = {}
for key in pairs(defaults) do live[key] = store[key] end
local headerSetting
local events = CreateFrame("Frame")
local windows = {}

-- Keep appearance strictly on window chrome. Never hook or modify pooled
-- entries: Blizzard initializes them with restricted combat data.

local function AddDropdown(root, title, dropdown)
    -- SetupMenu replaces the generator when the window's state changes.
    local submenu = root:CreateButton(title)
    Menu.PopulateDescription(dropdown.menuGenerator, dropdown, submenu)
    return submenu
end

local function GenerateMenu(window, root)
    AddDropdown(root, "Meter type", window.DamageMeterTypeDropdown)
    AddDropdown(root, "Session", window.SessionDropdown)
    local actions = AddDropdown(root, "Window", window.SettingsDropdown)
    for _, action in actions:EnumerateElementDescriptions() do
        if MenuUtil.GetElementText(action) == DAMAGE_METER_OPEN_EDIT_MODE then
            action:SetEnabled(function() return not InCombatLockdown() end)
        end
    end

    root:CreateButton(window:IsMinimized() and "Expand" or "Minimize", function()
        window:GetDamageMeterOwner():SetSessionWindowMinimized(window, not window:IsMinimized())
    end)
    if not headerSetting then return end
    root:CreateDivider()
    local modes = root:CreateButton("NativeInterface header")
    local function Selected(value) return store.header == value end
    local function Select(value) headerSetting:SetValue(value) end
    for _, option in ipairs(headers) do
        modes:CreateRadio(option[2], Selected, Select, option[1])
    end
end

local function FlatPanel(container, header)
    local panel = container:CreateTexture(nil, "BACKGROUND")
    if header then
        panel:SetPoint("TOPLEFT", header, "BOTTOMLEFT")
        panel:SetPoint("BOTTOMRIGHT", container)
    else
        panel:SetAllPoints(container.Background)
    end
    panel:SetColorTexture(unpack(UI.colors.surface))
    return panel
end

-- Leave the button, its 60x60 hit area, animations and drag scripts alone.
local function SizeGrip(button, source)
    local left = source and not source:IsRightSide()
    local corner = left and "BOTTOMLEFT" or "BOTTOMRIGHT"
    local x = source and (left and 3 or -3) or -12
    for _, art in ipairs({button:GetNormalTexture(), button:GetHighlightTexture(), button:GetPushedTexture()}) do
        art:ClearAllPoints()
        art:SetPoint(corner, button, corner, x, source and 3 or 12)
        art:SetSize(14, 14)
    end
end

local function ShowGrip(button)
    local alpha = live.showHandle and 1 or 0
    button:GetNormalTexture():SetAlpha(alpha)
    button:GetHighlightTexture():SetAlpha(alpha)
    button:GetPushedTexture():SetAlpha(alpha)
end

local function HeaderMode(window)
    -- A collapsed meter has no rows. A click-through one still has a working cog.
    if live.editHeader and EditModeManagerFrame:IsEditModeActive() then return "native" end
    if live.header == "headerless" and (window:IsMinimized() or window:IsNonInteractive()) then
        return "native"
    end
    return live.header
end

local function Skin(window)
    -- SetupSessionWindow also runs when Blizzard reuses a hidden window.
    if windows[window] then return end

    local container, header = window.MinimizeContainer, window.Header
    local source = container.SourceWindow
    local nativeHeight = header:GetHeight()
    local panel, spells, panelEdge, sourceEdge
    local mode, background, showHandle
    local headerFill = window:CreateTexture(nil, "BACKGROUND", nil, 1)
    headerFill:SetAllPoints(header)
    headerFill:SetColorTexture(unpack(UI.colors.header))
    headerFill:Hide()
    local headerEdge = UI.Edge(window, header)
    local textColors = {}
    for _, label in ipairs({window.SessionTimer, window.SessionDropdown.SessionName, window.DamageMeterTypeDropdown.TypeName}) do
        local r,g,b,a = label:GetTextColor()
        if not hasanysecretvalues(r,g,b,a) then textColors[label]={r,g,b,a} end
    end

    -- The session window outlives recycled rows and owns the context menu.
    local function MouseDown(_, button)
        if button == "RightButton" and live.header == "headerless" and not window:IsNonInteractive()
            and (mode == "headerless" or window:IsMinimized()) then
            MenuUtil.CreateContextMenu(window, GenerateMenu)
        end
    end

    local function ApplyHeader(nextMode)
        mode = nextMode
        local visible = mode ~= "headerless"
        local modern = mode == "modern"
        local compact = modern or mode == "transparent"
        -- Both native scroll-bar layouts anchor to Header.BOTTOMLEFT, with a
        -- two-unit inset. Keep a positive extent so the atlas cannot size it.
        header:SetHeight(visible and (compact and 28 or nativeHeight) or 1)
        header:SetShown(mode == "native")
        headerFill:SetShown(modern)
        UI.ShowEdge(headerEdge, modern)
        for label, color in pairs(textColors) do
            label:SetTextColor(unpack(modern and UI.colors.text or color))
        end
        window.MinimizeButton:SetShown(visible)
        window.SettingsDropdown:SetShown(visible)
        window.SessionDropdown:SetShown(visible)
        window.DamageMeterTypeDropdown:SetShown(visible)
        window.SessionTimer:SetShown(visible)
        -- These two anchors carry the entire control strip in Forever.
        window.MinimizeButton:SetPoint("TOPRIGHT", header, "TOPRIGHT", -3, compact and -3 or -5)
        window.SessionTimer:SetPoint("TOPLEFT", header, "TOPLEFT", 1, compact and -7 or -9)
        if compact then
            container.Background:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 0, 0)
        else
            container.Background:SetPoint("TOPLEFT", container, "TOPLEFT", 0, 0)
        end


    end

    local function Opacity()
        if background ~= "flat" or not panel then return end
        local alpha = window:GetBackgroundAlpha()
        panel:SetAlpha(alpha)
        spells:SetAlpha(alpha)
        local edge = live.header == "modern"
        UI.ShowEdge(panelEdge, edge, alpha)
        UI.ShowEdge(sourceEdge, edge, alpha)
    end

    local function Refresh()
        local nextMode = HeaderMode(window)
        if nextMode ~= mode then ApplyHeader(nextMode); Opacity() end
        if live.background ~= background then
            background = live.background
            container.Background:SetShown(background == "native")
            source.Background:SetShown(background == "native")
            if background == "flat" and not panel then
                panel, spells = FlatPanel(container, header), FlatPanel(source)
                panelEdge, sourceEdge = UI.Edge(container, panel), UI.Edge(source, spells)
            end
            if panel then
                panel:SetShown(background == "flat")
                spells:SetShown(background == "flat")
                if background == "flat" then Opacity() else
                    UI.ShowEdge(panelEdge,false)
                    UI.ShowEdge(sourceEdge,false)
                end
            end
        end
        if showHandle ~= live.showHandle then
            showHandle = live.showHandle
            ShowGrip(container.ResizeButton)
            ShowGrip(source.ResizeButton)
        end
    end

    SizeGrip(container.ResizeButton)
    local right = source:IsRightSide()
    SizeGrip(source.ResizeButton, source)
    hooksecurefunc(source, "AnchorToSessionWindow", function()
        if right ~= source:IsRightSide() then
            right = source:IsRightSide()
            SizeGrip(source.ResizeButton, source)
        end
    end)
    -- Coalesce window-only cosmetics outside the native update stack.
    local queued
    local function QueueRefresh()
        if queued then return end
        queued = true
        C_Timer.After(0, function()
            queued = nil
            Refresh()
            Opacity()
        end)
    end
    hooksecurefunc(window, "UpdateBackground", QueueRefresh)
    hooksecurefunc(window, "SetMinimized", QueueRefresh)
    hooksecurefunc(window, "SetNonInteractive", QueueRefresh)
    -- The ScrollBox handles the wheel. Leave empty-space drags on the window.
    window:HookScript("OnMouseDown", MouseDown)
    if container.ScrollBox:IsMouseClickEnabled() then
        container.ScrollBox:HookScript("OnMouseDown", MouseDown)
    end
    container.ResizeButton:HookScript("OnMouseDown", MouseDown)
    if window:IsNonInteractive() then
        window:EnableMouse(false)
        container.ResizeButton:EnableMouse(false)
    end
    windows[window] = Refresh
    Refresh()
end

local function RefreshAll()
    for _, refresh in pairs(windows) do refresh() end
end

local function ApplySettings()
    if InCombatLockdown() then
        events:RegisterEvent("PLAYER_REGEN_ENABLED")
        return
    end
    for key in pairs(defaults) do live[key] = store[key] end
    RefreshAll()
    if UI.initialized.DamageMeter then ShowGrip(DamageMeter.EditModeResizeButton) end
end

UI.settings.DamageMeter = function(category)
    local function Control(key, name, tooltip, options)
        local kind = options and Settings.VarType.String or Settings.VarType.Boolean
        local setting = UI.Option("DamageMeter",key,category, "NativeInterface_DamageMeter_" .. key,
            kind, name, defaults[key], function() return store[key] end, function(value)
                store[key] = value
                ApplySettings()
            end)
        if options then
            Settings.CreateDropdown(category, setting, function()
                local choices = Settings.CreateControlTextContainer()
                for _, option in ipairs(options) do choices:Add(option[1], option[2]) end
                return choices:GetData()
            end, tooltip)
        else
            Settings.CreateCheckbox(category, setting, tooltip)
        end
        return setting
    end
    headerSetting = Control("header", "Header",
        "Headerless meters use right-click on empty window space for menus. Rows keep Blizzard clicks. Minimized and noninteractive meters keep controls.", headers)
    Control("background", "Background", "Applies to meter and breakdown panels. Bar tracks stay visible.", backgrounds)
    Control("showHandle", "Show resize handle", "Hiding the artwork keeps the native resize area active.")
    Control("editHeader", "Restore native header in Edit Mode", "Temporarily show Blizzard's full header while editing.")
end

local function Install()
    assert(DamageMeter, "Blizzard_DamageMeter unavailable")
    DamageMeter:ForEachSessionWindow(Skin)
    hooksecurefunc(DamageMeter, "SetupSessionWindow", function(owner, index)
        local window = owner:GetSessionWindow(index)
        C_Timer.After(0, function() Skin(window) end)
    end)
    SizeGrip(DamageMeter.EditModeResizeButton)
    ShowGrip(DamageMeter.EditModeResizeButton)
    EventRegistry:RegisterCallback("EditMode.Enter", RefreshAll, events)
    EventRegistry:RegisterCallback("EditMode.Exit", RefreshAll, events)
    UI.initialized.DamageMeter = true
end

events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function(self, event)
    self:UnregisterEvent(event)
    if event == "PLAYER_LOGIN" then
        UI.Try("DamageMeter", "installation", Install)
    elseif event == "PLAYER_REGEN_ENABLED" then
        UI.Try("DamageMeter", "appearance", ApplySettings)
    end
end)
