local UI = NativeUI
local db = UI.Register("ActionBars")
if not db then return end

-- Cosmetic only: no secure attributes, replacement buttons, state drivers,
-- binding changes, custom cooldowns or action bar layout.
local defaults = {
    style = "compact", keys = "compact", keyOpacity = 1,
    hideMacros = false, rangeTint = false, desaturate = false,
    subtleProc = false, hidePage = false, compactCooldown = false,
}
for key, value in pairs(defaults) do
    if type(db[key]) ~= type(value) then db[key] = value end
end
if db.style ~= "native" and db.style ~= "borderless" and db.style ~= "square" then db.style = "compact" end
if db.keys ~= "native" and db.keys ~= "hidden" then db.keys = "compact" end
db.keyOpacity = math.max(0, math.min(1, db.keyOpacity))

local buttons = {}
local loader = CreateFrame("Frame")
local page, pageAlpha
local appearanceQueued, fullRefreshPending
local function Known(value)
    return not issecretvalue(value)
end

local function Edge(button, point)
    local edge = UI.Smooth(button:CreateTexture(nil, "OVERLAY", nil, 1))
    edge:SetColorTexture(0.28, 0.26, 0.22, 0.95)
    if point == "TOP" or point == "BOTTOM" then
        edge:SetPoint(point.."LEFT", button.icon, point.."LEFT")
        edge:SetPoint(point.."RIGHT", button.icon, point.."RIGHT")
        edge:SetHeight(1)
    else
        edge:SetPoint("TOP"..point, button.icon, "TOP"..point)
        edge:SetPoint("BOTTOM"..point, button.icon, "BOTTOM"..point)
        edge:SetWidth(1)
    end
    return edge
end

local function PrepareArt(button, state)
    -- Only allocate these cosmetic regions when the options need them.
    if (db.style == "compact" or db.style == "square") and not state.edges then
        state.edges = {Edge(button,"TOP"), Edge(button,"BOTTOM"),
            Edge(button,"LEFT"), Edge(button,"RIGHT")}
    end
    if db.rangeTint and not state.tint then
        local tint = button:CreateTexture(nil, "ARTWORK", nil, 1)
        tint:SetColorTexture(0.85, 0.05, 0.05, 0.28)
        tint:SetAllPoints(button.icon)
        if state.iconMasked and not state.full then tint:AddMaskTexture(button.IconMask) end
        tint:Hide()
        state.tint = tint
    end
end

-- A zero-gap grid is not a zero-gap image while Blizzard's rounded
-- mask and inset artwork are still applied. Expand the existing icon
-- to the existing button, without changing its hit box or container.
local function ApplyShape(button, state)
    local full = db.style == "square" or db.style == "borderless"
    state.style = db.style
    if full == state.full then return end
    local icon, mask = button.icon, button.IconMask
    if full then
        if state.iconMasked then
            icon:RemoveMaskTexture(mask)
            if state.tint then state.tint:RemoveMaskTexture(mask) end
        end
        icon:ClearAllPoints()
        icon:SetAllPoints(button)
        -- Spell art itself often contains a baked-in decorative border.
        icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    else
        icon:ClearAllPoints()
        if state.iconWidth > 0 and state.iconHeight > 0 then
            icon:SetSize(state.iconWidth, state.iconHeight)
        end
        for _, point in ipairs(state.iconPoints) do icon:SetPoint(unpack(point)) end
        icon:SetTexCoord(unpack(state.iconCoords))
        if state.iconMasked then
            icon:AddMaskTexture(mask)
            if state.tint then state.tint:AddMaskTexture(mask) end
        end
    end
    state.full = full
end

local function ApplyArt(button, state)
    local occupied = button.icon:IsShown()
    if not Known(occupied) then return end
    -- Keep native empty-slot art and all pressed, checked, highlight,
    -- equipped-item and spell FX textures.
    button.NormalTexture:SetAlpha(occupied and state.style ~= "native" and 0 or state.normalAlpha)
    button.SlotArt:SetAlpha(occupied and state.full and 0 or state.slotArtAlpha)
    button.SlotBackground:SetAlpha(occupied and state.full and 0 or state.slotBackgroundAlpha)
    if state.edges then
        for _, edge in ipairs(state.edges) do
            edge:SetShown(occupied and (state.style == "compact" or state.style == "square"))
        end
    end
    if state.tint then
        if not db.rangeTint then state.outOfRange = nil end
        state.tint:SetShown(occupied and db.rangeTint and state.outOfRange == true)
    end
end

local function ApplyHotkey(button, state)
    local hotkey = button.HotKey
    local key = button.bindingAction and GetBindingKey(button.bindingAction)
    if not key then key = GetBindingKey("CLICK "..button:GetName()..":LeftButton") end
    -- Gamepad glyphs need Blizzard's original font size and anchor.
    local gamepad = key and IsBindingForGamePad(key)
    local compact = db.keys == "compact" and not gamepad
    local size = compact and math.max(8, state.keySize - 2) or state.keySize
    if state.keyFont then hotkey:SetFont(state.keyFont, size, state.keyFlags) end
    local x, y = button.hotkeyTextKeyboardX or 0, button.hotkeyTextKeyboardY or 0
    if gamepad then
        x, y = button.hotkeyTextGamepadX or 0, button.hotkeyTextGamepadY or 0
    elseif compact then
        x, y = -2, -2
    end
    hotkey:SetPoint("TOPRIGHT", button, "TOPRIGHT", x, y)
    hotkey:SetAlpha(db.keys == "hidden" and 0 or db.keyOpacity * state.keyAlpha)
end

local function ApplyProc(button, state)
    -- Only dim the standard alert. Assisted-combat and all other native
    -- alerts retain their original animations, state and visibility.
    local alert = button.SpellActivationAlert
    if not alert then return end
    if state.alert ~= alert then
        state.alert, state.alertAlpha = alert, alert:GetAlpha()
    end
    alert:SetAlpha(db.subtleProc and state.alertAlpha * 0.55 or state.alertAlpha)
end

local function ApplyUsable(button, state, usable, noMana)
    if not db.desaturate and not state.desaturated then return end
    if not Known(usable) or not Known(noMana) or not Known(button.action) then return end
    if not button.action then return end
    if usable == nil or noMana == nil then
        usable, noMana = C_ActionBar.IsUsableAction(button.action)
    end
    local locked = false
    if C_LevelLink then locked = C_LevelLink.IsActionLocked(button.action) end
    local occupied = button.icon:IsShown()
    if not Known(usable) or not Known(noMana) or not Known(locked) or not Known(occupied) then return end
    -- Keep native mana tint and level-link locks. Restore only our own change.
    local gray = db.desaturate and not usable and not noMana and occupied
    if gray then
        button.icon:SetDesaturated(true)
        state.desaturated = true
    elseif state.desaturated then
        button.icon:SetDesaturated(locked == true)
        state.desaturated = nil
    end
end

local function ApplyText(button, state)
    button.Name:SetAlpha(db.hideMacros and 0 or state.nameAlpha)
    local text = button.cooldown:GetCountdownFontString()
    if not text then return end
    if state.countdown ~= text then
        state.countdown = text
        state.cdFont, state.cdSize, state.cdFlags = text:GetFont()
    end
    if state.cdFont then
        local size = db.compactCooldown and math.max(9, state.cdSize - 2) or state.cdSize
        text:SetFont(state.cdFont, size, state.cdFlags)
    end
    -- The native cooldown CVar still controls whether numbers are shown.
end

local function ApplyPage()
    if page then page:SetAlpha(db.hidePage and 0 or pageAlpha) end
end

local function ApplySettings()
    for button, state in pairs(buttons) do
        PrepareArt(button, state)
        ApplyShape(button, state)
        ApplyArt(button, state)
        ApplyHotkey(button, state)
        ApplyText(button, state)
        ApplyProc(button, state)
        ApplyUsable(button, state)
    end
    ApplyPage()
end

local function Skin(button)
    if buttons[button] then return end
    local font, size, flags = button.HotKey:GetFont()
    local icon = button.icon
    local points = {}
    for i = 1, icon:GetNumPoints() do points[i] = {icon:GetPoint(i)} end
    local masked = false
    for i = 1, icon:GetNumMaskTextures() do
        if icon:GetMaskTexture(i) == button.IconMask then masked = true; break end
    end
    local state = {
        style = "native", full = false, iconMasked = masked,
        iconPoints = points, iconWidth = icon:GetWidth(), iconHeight = icon:GetHeight(),
        iconCoords = {icon:GetTexCoord()},
        slotArtAlpha = button.SlotArt:GetAlpha(), slotBackgroundAlpha = button.SlotBackground:GetAlpha(),
        normalAlpha = button.NormalTexture:GetAlpha(),
        keyFont = font, keySize = size, keyFlags = flags,
        keyAlpha = button.HotKey:GetAlpha(), nameAlpha = button.Name:GetAlpha(),
        action = Known(button.action) and button.action or nil,
    }
    buttons[button] = state
    -- All allocations and anchor changes happen outside combat.
    PrepareArt(button, state)
end

local function Install()
    -- Forever creates all buttons up front on these eight normal bars.
    local bars = {MainActionBar, MultiBarBottomLeft, MultiBarBottomRight,
        MultiBarRight, MultiBarLeft, MultiBar5, MultiBar6, MultiBar7}
    for _, bar in ipairs(bars) do
        for _, button in ipairs(bar.actionButtons) do Skin(button) end
    end
    assert(next(buttons), "Blizzard action buttons unavailable")
    page = MainActionBar.ActionBarPageNumber
    if page then
        pageAlpha = page:GetAlpha()
        -- Hidden page controls still respond to native mouse/key actions.
        -- Reveal them on hover so the arrow hit targets are never a mystery.
        for _, arrow in ipairs({page.UpButton, page.DownButton}) do
            arrow:HookScript("OnEnter", function()
                if db.hidePage then page:SetAlpha(pageAlpha) end
            end)
            arrow:HookScript("OnLeave", ApplyPage)
        end
    end
    ApplySettings()
    UI.initialized.ActionBars = true
    -- Observe Blizzard events instead of attaching methods to protected
    -- buttons or running appearance changes inside its secure update stack.
    for _, event in ipairs({
        "PLAYER_ENTERING_WORLD", "ACTIONBAR_SLOT_CHANGED", "ACTIONBAR_PAGE_CHANGED",
        "UPDATE_BONUS_ACTIONBAR", "UPDATE_SHAPESHIFT_FORM", "UPDATE_OVERRIDE_ACTIONBAR",
        "UPDATE_BINDINGS", "GAME_PAD_ACTIVE_CHANGED", "EDIT_MODE_LAYOUTS_UPDATED",
        "ACTION_USABLE_CHANGED", "ACTION_RANGE_CHECK_UPDATE",
        "SPELL_ACTIVATION_OVERLAY_GLOW_SHOW", "SPELL_ACTIVATION_OVERLAY_GLOW_HIDE",
    }) do loader:RegisterEvent(event) end
end

local function RefreshAppearance()
    appearanceQueued = false
    if not UI.initialized.ActionBars then return end
    local combat = InCombatLockdown()
    for button, state in pairs(buttons) do
        local action = button.action
        if not Known(action) then
            state.action, state.outOfRange = nil, nil
        elseif state.action ~= action or not button:IsVisible() then
            state.action, state.outOfRange = action, nil
        end
        -- Only texture/color/alpha updates during combat. No button
        -- attributes, anchors, grid fields, or native layout methods.
        ApplyArt(button, state)
        ApplyProc(button, state)
        ApplyUsable(button, state)
        if not combat then
            ApplyHotkey(button, state)
            ApplyText(button, state)
        end
    end
end

local function QueueAppearance()
    if appearanceQueued then return end
    appearanceQueued = true
    C_Timer.After(0, function()
        UI.Try("ActionBars", "appearance", RefreshAppearance)
    end)
end

local function UpdateRange(action, inRange, checksRange)
    if not db.rangeTint or not Known(action) then return end
    for button, state in pairs(buttons) do
        if state.tint and Known(button.action) and button.action == action then
            if state.action ~= action then state.action = action end
            if Known(inRange) and Known(checksRange) then
                state.outOfRange = checksRange == true and inRange == false
            else
                state.outOfRange = nil
            end
            local occupied = button.icon:IsShown()
            state.tint:SetShown(Known(occupied) and occupied and state.outOfRange == true)
        end
    end
end

local function RequestApply()
    if not UI.initialized.ActionBars then return end
    if InCombatLockdown() then
        fullRefreshPending = true
        loader:RegisterEvent("PLAYER_REGEN_ENABLED")
    else
        UI.Try("ActionBars", "appearance", ApplySettings)
    end
end

UI.settings.ActionBars = function(category)
    local function Control(key, name, tooltip, choices)
        local kind = choices and Settings.VarType.String
            or (key == "keyOpacity" and Settings.VarType.Number or Settings.VarType.Boolean)
        local setting = Settings.RegisterProxySetting(category, "NativeUI_ActionBars_"..key,
            kind, name, defaults[key], function() return db[key] end, function(value)
                if db[key] == value then return end
                db[key] = value
                RequestApply()
            end)
        if choices then
            Settings.CreateDropdown(category, setting, function()
                local list = Settings.CreateControlTextContainer()
                for _, item in ipairs(choices) do list:Add(item[1], item[2]) end
                return list:GetData()
            end, tooltip)
        elseif key == "keyOpacity" then
            Settings.CreateSlider(category, setting, Settings.CreateSliderOptions(0, 1, 0.1), tooltip)
        else
            Settings.CreateCheckbox(category, setting, tooltip)
        end
    end
    Control("style", "Button appearance", "Square and Borderless fill the whole button with unmasked square spell art. Square adds a thin outline. Native empty slots remain.",
        {{"native","Native"},{"compact","Compact"},{"borderless","Borderless"},{"square","Square"}})
    Control("keys", "Keybind text", "Compact uses smaller keyboard labels; gamepad glyphs stay native.",
        {{"native","Native"},{"compact","Compact"},{"hidden","Hidden"}})
    Control("keyOpacity", "Keybind opacity", "Opacity of native keybind and range text.")
    Control("hideMacros", "Hide macro names", "Hide the action name text, not item counts or charges.")
    Control("rangeTint", "Out-of-range tint", "Add a subtle red overlay when Blizzard reports an action out of range.")
    Control("desaturate", "Desaturate unusable actions", "Keep native mana tint and level-link lock indicators.")
    Control("subtleProc", "Subtle proc glow", "Dim standard spell activation alerts without changing their animations.")
    Control("hidePage", "Hide page controls", "Show the native page arrows and number on mouseover.")
    Control("compactCooldown", "Compact cooldown text", "Use a smaller native countdown font; never change cooldown calculations.")
end

loader:RegisterEvent("PLAYER_LOGIN")
loader:SetScript("OnEvent", function(self, event, ...)
    if event == "PLAYER_LOGIN" or event == "PLAYER_REGEN_ENABLED" then
        self:UnregisterEvent(event)
        if InCombatLockdown() then
            self:RegisterEvent("PLAYER_REGEN_ENABLED")
        elseif not UI.initialized.ActionBars then
            UI.Try("ActionBars", "installation", Install)
        elseif fullRefreshPending then
            fullRefreshPending = false
            UI.Try("ActionBars", "appearance", ApplySettings)
        else
            QueueAppearance()
        end
    elseif event == "ACTION_RANGE_CHECK_UPDATE" then
        UpdateRange(...)
    elseif event == "ACTION_USABLE_CHANGED" then
        if db.desaturate then QueueAppearance() end
    elseif event == "SPELL_ACTIVATION_OVERLAY_GLOW_SHOW" or event == "SPELL_ACTIVATION_OVERLAY_GLOW_HIDE" then
        if db.subtleProc then QueueAppearance() end
    else
        if InCombatLockdown() then self:RegisterEvent("PLAYER_REGEN_ENABLED") end
        QueueAppearance()
    end
end)
