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
if db.style == "square" then db.style = "borderless" end
if db.style ~= "native" and db.style ~= "borderless" then db.style = "compact" end
if db.keys ~= "native" and db.keys ~= "hidden" then db.keys = "compact" end
db.keyOpacity = math.max(0, math.min(1, db.keyOpacity))

local buttons = {}
local loader = CreateFrame("Frame")
local page, pageAlpha, hovering, settingsPending
-- Only the last settings applied outside combat may affect live event handlers.
local active = {}

-- Forever insets its cooldown frames by 3 units (2 for charges). The
-- highlights have their margin in the atlas itself. Reuse the native
-- regions so Blizzard still drives every state, swipe and animation.
local highlightAtlas = "UI-HUD-ActionBar-IconFrame-Mouseover"
local function FitOverlays(button, state, full)
    if full then
        state.swipes = {}
        for _, swipe in ipairs({button.cooldown, button.lossOfControlCooldown, button.chargeCooldown}) do
            state.swipes[swipe] = RegionUtil.GetPointsArray(swipe)
            swipe:ClearAllPoints()
            swipe:SetAllPoints(button.icon)
        end
        local width, height = button.icon:GetSize()
        state.highlights = {}
        for _, art in ipairs({button.HighlightTexture, button.CheckedTexture,
            button.SpellHighlightTexture, button.NewActionTexture}) do
            local w, h = art:GetSize()
            if art:GetAtlas() == highlightAtlas and not hasanysecretvalues(w, h, width, height) then
                state.highlights[art] = {blend = art:GetBlendMode(), width = w, height = h}
                art:SetTexture("Interface\\Buttons\\ButtonHilight-Square")
                art:SetTexCoord(0, 1, 0, 1)
                art:SetBlendMode("ADD")
                art:SetSize(width, height)
            end
        end
    else
        for swipe, points in pairs(state.swipes) do RegionUtil.ApplyRegionPoints(swipe, points) end
        for art, original in pairs(state.highlights) do
            art:SetAtlas(highlightAtlas, false, nil, true)
            art:SetBlendMode(original.blend)
            art:SetSize(original.width, original.height)
        end
        state.swipes, state.highlights = nil, nil
    end
end

-- Only called outside combat. Keep the icon, button and container anchored
-- exactly as Blizzard placed them.
local function ApplyShape(button, state)
    local full = active.style == "borderless"
    local icon, mask = button.icon, button.IconMask
    if full ~= state.full then
        if full then
            state.coords = {icon:GetTexCoord()}
            if state.masked then
                icon:RemoveMaskTexture(mask)
                if state.tint then state.tint:RemoveMaskTexture(mask) end
            end
            icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        else
            icon:SetTexCoord(unpack(state.coords))
            state.coords = nil
            if state.masked then
                icon:AddMaskTexture(mask)
                if state.tint then state.tint:AddMaskTexture(mask) end
            end
        end
        FitOverlays(button, state, full)
        state.full = full
    end
    if active.rangeTint and not state.tint then
        local tint = button:CreateTexture(nil, "ARTWORK", nil, -2)
        tint:SetColorTexture(0.85, 0.05, 0.05, 0.28)
        tint:SetAllPoints(icon)
        if state.masked and not full then tint:AddMaskTexture(mask) end
        tint:Hide()
        state.tint = tint
    end
end

local function ApplyArt(button, state)
    local occupied = button.icon:IsShown()
    local style = not issecretvalue(occupied) and occupied and active.style or "native"
    if state.style == style then return end
    -- Only fade decoration. Blizzard owns empty slots, button states,
    -- equipped borders, flash, cooldowns and all spell effects.
    local normal = state.normalAlpha
    if style == "compact" then normal = normal * 0.35
    elseif style ~= "native" then normal = 0 end
    button.NormalTexture:SetAlpha(normal)
    local bare = style == "borderless"
    button.SlotArt:SetAlpha(bare and 0 or state.slotArtAlpha)
    button.SlotBackground:SetAlpha(bare and 0 or state.slotBackgroundAlpha)
    state.style = style
end

local function ShortKey(key)
    local short = key:gsub("BUTTON(%d+)$","M%1"):gsub("NUMPAD(%d+)$","N%1")
        :gsub("MOUSEWHEELUP$","MW+"):gsub("MOUSEWHEELDOWN$","MW-")
    if short == key then return GetBindingText(key, 1) end
    return (short:gsub("CTRL%-","C"):gsub("SHIFT%-","S"):gsub("ALT%-","A"))
end

-- Blizzard reads HotKey:GetText() during Update and range checks. Keep
-- that string, its anchors, the unbound range dot and gamepad glyphs intact.
local function ApplyHotkey(button, state, editing)
    local key = GetBindingKey(button.bindingAction)
    if not issecretvalue(key) and not key then
        key = GetBindingKey("CLICK "..button:GetName()..":LeftButton")
    end
    if issecretvalue(key) then key = nil end
    local compact = key ~= nil and not editing and active.keys == "compact" and not IsBindingForGamePad(key)
    if compact then
        if not state.label then
            local parent = button.TextOverlayContainer
            local label = parent:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmallGray")
            local _, height = button.HotKey:GetFont()
            label:SetFontHeight(math.max(8, height - 2))
            label:SetPoint("TOPLEFT", parent, "TOPLEFT", 2, -2)
            label:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -2, -2)
            label:SetJustifyH("RIGHT")
            label:SetWordWrap(false)
            state.label = label
        end
        if state.key ~= key then
            state.label:SetText(ShortKey(key))
            state.key = key
        end
        state.label:SetAlpha(active.keyOpacity * state.keyAlpha)
    end
    if state.label and state.compact ~= compact then state.label:SetShown(compact) end
    state.compact = compact
    local alpha = state.keyAlpha
    if key and not editing then
        alpha = (compact or active.keys == "hidden") and 0 or active.keyOpacity * alpha
    end
    button.HotKey:SetAlpha(alpha)
end

local function ApplyRange(button, state, outOfRange)
    if state.compact then
        -- Sample after Blizzard has colored the binding, even with tint off.
        local r, g, b = button.HotKey:GetVertexColor()
        if not hasanysecretvalues(r, g, b) and r then state.label:SetVertexColor(r, g, b) end
    end
    if not state.tint then return end
    local occupied = button.icon:IsShown()
    local slot = button.action
    if not active.rangeTint or hasanysecretvalues(occupied, slot) or not occupied or not slot then
        outOfRange = false
    elseif outOfRange == nil then
        local inRange = C_ActionBar.IsActionInRange(slot)
        outOfRange = not issecretvalue(inRange) and inRange == false
    end
    if state.outOfRange ~= outOfRange then
        state.tint:SetShown(outOfRange)
        state.outOfRange = outOfRange
    end
end

-- Forever's 45-unit icon has a 39-unit inner face (3 units on each
-- side). Scale the centered alert as a unit so the burst and loop match.
local procScale = 45 / 39
local function ApplyProc(button, state)
    local alert = button.SpellActivationAlert
    if not alert then return end
    if state.alert ~= alert then
        local alpha, scale = alert:GetAlpha(), alert:GetScale()
        if hasanysecretvalues(alpha, scale) then return end
        state.alert, state.alertAlpha, state.alertScale = alert, alpha, scale
        state.dimmed, state.enlarged = false, false
    end
    if active.subtleProc ~= state.dimmed then
        alert:SetAlpha(state.alertAlpha * (active.subtleProc and 0.55 or 1))
        state.dimmed = active.subtleProc
    end
    if state.full ~= state.enlarged then
        -- Blizzard can create the first alert during combat. Leave its
        -- geometry alone until PLAYER_REGEN_ENABLED.
        if InCombatLockdown() then
            loader:RegisterEvent("PLAYER_REGEN_ENABLED")
            return
        end
        alert:SetScale(state.alertScale * (state.full and procScale or 1))
        state.enlarged = state.full
    end
end

local function ApplyUsable(button, state, gray)
    if not active.desaturate and not state.desaturated then return end
    local slot, occupied = button.action, button.icon:IsShown()
    if hasanysecretvalues(slot, occupied) or not slot or not occupied then return end
    if active.desaturate and gray == nil then
        local usable, noMana = C_ActionBar.IsUsableAction(slot)
        if hasanysecretvalues(usable, noMana) then return end
        gray = not usable and not noMana
    end
    if active.desaturate and gray then
        -- Native Update resets desaturation, even for an unchanged slot.
        button.icon:SetDesaturated(true)
        state.desaturated = true
    elseif state.desaturated then
        local locked = C_LevelLink and C_LevelLink.IsActionLocked(slot)
        if issecretvalue(locked) then return end
        button.icon:SetDesaturated(locked == true)
        state.desaturated = nil
    end
end

local function ApplyPage()
    local hide = active.hidePage and not hovering and not KeybindFrames_InQuickKeybindMode()
    page:SetAlpha(hide and 0 or pageAlpha)
end

local function ApplySettings(key)
    local editing = KeybindFrames_InQuickKeybindMode()
    if key then active[key] = db[key] else active = CopyTable(db) end
    if not key or key == "hidePage" then ApplyPage() end
    if key == "hidePage" then return end
    for button, state in pairs(buttons) do
        if not key or key == "style" or key == "rangeTint" then
            ApplyShape(button, state)
            ApplyArt(button, state)
        end
        if not key or key == "keys" or key == "keyOpacity" then
            ApplyHotkey(button, state, editing)
        end
        if not key or key == "keys" or key == "rangeTint" then ApplyRange(button, state) end
        if not key or key == "hideMacros" then
            button.Name:SetAlpha(active.hideMacros and 0 or state.nameAlpha)
        end
        if not key or key == "compactCooldown" then
            local text = button.cooldown:GetCountdownFontString()
            if active.compactCooldown and not state.cdSize then
                local _, height = text:GetFont()
                state.cdSize = height
                text:SetFontHeight(math.max(9, state.cdSize - 2))
            elseif not active.compactCooldown and state.cdSize then
                text:SetFontHeight(state.cdSize)
                state.cdSize = nil
            end
        end
        if not key or key == "style" or key == "subtleProc" then ApplyProc(button, state) end
        if not key or key == "desaturate" then ApplyUsable(button, state) end
    end
end

local function RequestApply(key)
    if not UI.initialized.ActionBars then return end
    if InCombatLockdown() then
        settingsPending = true
        loader:RegisterEvent("PLAYER_REGEN_ENABLED")
    else
        UI.Try("ActionBars", "appearance", function() ApplySettings(key) end)
    end
end

-- Collect the native notifications for a frame. A range or usability
-- change only affects that slot, which may be displayed on several bars.
local changed, ranges, unusable = {}, {}, {}
local queued, all, bindings, procs

local function Refresh()
    queued = false
    if bindings then
        bindings = false
        if InCombatLockdown() then
            -- A device switch can replace the binding while cosmetics are
            -- deferred. Show Blizzard's current glyph until we can rebuild.
            for button, state in pairs(buttons) do
                if state.compact then
                    state.label:SetAlpha(0)
                    button.HotKey:SetAlpha(state.keyAlpha)
                end
            end
        end
        RequestApply("keys")
        ApplyPage()
    end
    local scan = all or procs or next(ranges) or next(unusable)
    for button in pairs(scan and buttons or changed) do
        local state = buttons[button]
        local slot = button.action
        if issecretvalue(slot) then slot = nil end
        local update = all or changed[button]
        if update then ApplyArt(button, state) end
        if update or ranges[slot] ~= nil then ApplyRange(button, state, ranges[slot]) end
        if update or unusable[slot] ~= nil then ApplyUsable(button, state, unusable[slot]) end
        if (update or procs) and (state.full or active.subtleProc) and state.alert ~= button.SpellActivationAlert then
            ApplyProc(button, state)
        end
    end
    wipe(changed)
    wipe(ranges)
    wipe(unusable)
    all, procs = false, false
end

local function RunRefresh()
    UI.Try("ActionBars", "appearance", Refresh)
end

local function Queue()
    if queued then return end
    queued = true
    C_Timer.After(0, RunRefresh)
end

local function ActionChanged(_, button)
    if not issecretvalue(button) and buttons[button] then
        changed[button] = true
        Queue()
    end
end

local function BindingsChanged()
    bindings = true
    Queue()
end

-- A bar becoming visible runs the buttons' OnShow -> Update without an
-- action change. Recheck only that bar, after the native scripts finish.
local function BarShown(bar)
    if not (active.desaturate or active.rangeTint or active.subtleProc or active.style == "borderless") then return end
    for _, button in ipairs(bar.actionButtons) do
        if buttons[button] then changed[button] = true end
    end
    Queue()
end

local function Skin(button)
    local icon = button.icon
    local masked = false
    local count = icon:GetNumMaskTextures()
    local normalAlpha, keyAlpha = button.NormalTexture:GetAlpha(), button.HotKey:GetAlpha()
    if hasanysecretvalues(count, normalAlpha, keyAlpha) then return end
    for i = 1, count do
        local mask = icon:GetMaskTexture(i)
        if issecretvalue(mask) then return end
        if mask == button.IconMask then masked = true; break end
    end
    buttons[button] = {
        style = "native", full = false, masked = masked,
        slotArtAlpha = button.SlotArt:GetAlpha(), slotBackgroundAlpha = button.SlotBackground:GetAlpha(),
        normalAlpha = normalAlpha, keyAlpha = keyAlpha, nameAlpha = button.Name:GetAlpha(),
    }
end

local function Install()
    for _, bar in ipairs({MainActionBar, MultiBarBottomLeft, MultiBarBottomRight,
        MultiBarRight, MultiBarLeft, MultiBar5, MultiBar6, MultiBar7}) do
        for _, button in ipairs(bar.actionButtons) do Skin(button) end
        bar:HookScript("OnShow", BarShown)
    end
    assert(next(buttons), "Blizzard action buttons unavailable")
    page = MainActionBar.ActionBarPageNumber
    pageAlpha = page:GetAlpha()
    for _, arrow in ipairs({page.UpButton, page.DownButton}) do
        arrow:HookScript("OnEnter", function() hovering = true; ApplyPage() end)
        arrow:HookScript("OnLeave", function() hovering = false; ApplyPage() end)
    end
    ApplySettings()
    -- UpdateAction emits this after UpdateShownButtons, including paging,
    -- shapeshifting and drag/drop. Never hook or call the secure methods.
    EventRegistry:RegisterCallback("ActionButton.OnActionChanged", ActionChanged, loader)
    EventRegistry:RegisterCallback("ActionButton.OnAssistedCombatRotationFrameChanged", ActionChanged, loader)
    EventRegistry:RegisterCallback("QuickKeybindFrame.QuickKeybindModeEnabled", BindingsChanged, loader)
    EventRegistry:RegisterCallback("QuickKeybindFrame.QuickKeybindModeDisabled", BindingsChanged, loader)
    for _, event in ipairs({
        "PLAYER_ENTERING_WORLD", "SPELL_UPDATE_ICON", "UPDATE_BINDINGS", "GAME_PAD_ACTIVE_CHANGED",
        "ACTION_USABLE_CHANGED", "ACTION_RANGE_CHECK_UPDATE", "SPELL_ACTIVATION_OVERLAY_GLOW_SHOW",
    }) do loader:RegisterEvent(event) end
    UI.initialized.ActionBars = true
end

UI.settings.ActionBars = function(category)
    local function Control(key, name, tooltip, choices)
        local kind = choices and Settings.VarType.String
            or (key == "keyOpacity" and Settings.VarType.Number or Settings.VarType.Boolean)
        local setting = Settings.RegisterProxySetting(category, "NativeUI_ActionBars_"..key,
            kind, name, defaults[key], function() return db[key] end, function(value)
                if db[key] == value then return end
                db[key] = value
                RequestApply(key)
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
    Control("style", "Button appearance", "Compact softens the native frame. Borderless fills the button with the icon, highlights and cooldown swipe.",
        {{"native","Native"},{"compact","Compact"},{"borderless","Borderless"}})
    Control("keys", "Keybind text", "Compact shortens mouse and numpad bindings. Gamepad glyphs stay native.",
        {{"native","Native"},{"compact","Compact"},{"hidden","Hidden"}})
    Control("keyOpacity", "Keybind opacity", "Opacity of bound keys. Unbound range indicators stay visible.")
    Control("hideMacros", "Hide macro names", "Hide action names while keeping item counts and charges visible.")
    Control("rangeTint", "Out-of-range tint", "Add a subtle red overlay when Blizzard reports an action out of range.")
    Control("desaturate", "Desaturate unusable actions", "Keep native mana tint and level-link lock indicators.")
    Control("subtleProc", "Subtle proc glow", "Dim standard spell activation alerts without changing their animations.")
    Control("hidePage", "Hide page controls", "Reveal the page arrows and number on mouseover or in Quick Keybind Mode.")
    Control("compactCooldown", "Compact cooldown text", "Use smaller text when Blizzard shows cooldown numbers.")
end

loader:RegisterEvent("PLAYER_LOGIN")
loader:SetScript("OnEvent", function(self, event, ...)
    if event == "PLAYER_LOGIN" or event == "PLAYER_REGEN_ENABLED" then
        self:UnregisterEvent(event)
        if InCombatLockdown() then
            self:RegisterEvent("PLAYER_REGEN_ENABLED")
        elseif not UI.initialized.ActionBars then
            UI.Try("ActionBars", "installation", Install)
        elseif settingsPending then
            settingsPending = nil
            RequestApply()
        else
            for button, state in pairs(buttons) do
                if state.alert and state.full ~= state.enlarged then ApplyProc(button, state) end
            end
        end
        return
    elseif event == "UPDATE_BINDINGS" or event == "GAME_PAD_ACTIVE_CHANGED" then
        return BindingsChanged()
    elseif event == "ACTION_RANGE_CHECK_UPDATE" then
        if not active.rangeTint and active.keys ~= "compact" then return end
        local slot, inRange, checksRange = ...
        if issecretvalue(slot) then return end
        ranges[slot] = not hasanysecretvalues(checksRange, inRange) and checksRange and not inRange
    elseif event == "ACTION_USABLE_CHANGED" then
        if not active.desaturate then return end
        local changes = ...
        if issecrettable(changes) then return end
        for _, change in ipairs(changes) do
            if not issecrettable(change) and not hasanysecretvalues(change.slot, change.usable, change.noMana) then
                unusable[change.slot] = not change.usable and not change.noMana
            end
        end
    elseif event == "SPELL_ACTIVATION_OVERLAY_GLOW_SHOW" then
        if not active.subtleProc and active.style ~= "borderless" then return end
        procs = true
    else
        all = true
    end
    Queue()
end)
