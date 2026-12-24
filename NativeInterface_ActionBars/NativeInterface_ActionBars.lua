local UI = NativeInterface
local db = UI.Register("ActionBars")
if not db then return end

-- Cosmetic only: no secure attributes, replacement buttons, state drivers,
-- binding changes, custom cooldowns or action bar layout.
local defaults = {
    style = "native", keyText = "auto", keyOpacity = 1,
    macroNames = "auto", rangeTint = true, desaturate = true,
    subtleProc = true, cooldownText = "auto",
}
for key, value in pairs(defaults) do
    if type(db[key]) ~= type(value) then db[key] = value end
end
if db.style ~= "native" and db.style ~= "compact" and db.style ~= "borderless" and db.style ~= "modern" then db.style = defaults.style end
if db.keyText ~= "auto" and db.keyText ~= "native" and db.keyText ~= "compact" and db.keyText ~= "hidden" then db.keyText = defaults.keyText end
if db.macroNames ~= "auto" and db.macroNames ~= "show" and db.macroNames ~= "hide" then db.macroNames = defaults.macroNames end
if db.cooldownText ~= "auto" and db.cooldownText ~= "native" and db.cooldownText ~= "compact" then db.cooldownText = defaults.cooldownText end
db.keyOpacity = math.max(0, math.min(1, db.keyOpacity))

local buttons, pendingAlerts = {}, {}
local loader = CreateFrame("Frame")
local settingsPending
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
local function FullStyle(style)
    return style == "borderless" or style == "modern"
end
local function ApplyShape(button, state)
    local full = FullStyle(active.style)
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
    if active.style == "modern" and not state.edge then
        state.edge = UI.Edge(button, icon)
    end
    if active.rangeTint and not state.tint then
        local tint = button:CreateTexture(nil, "ARTWORK", nil, -2)
        tint:SetColorTexture(unpack(UI.colors.range))
        tint:SetAllPoints(icon)
        if state.masked and not full then tint:AddMaskTexture(mask) end
        tint:Hide()
        state.tint, state.outOfRange = tint, false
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
    local bare = FullStyle(style)
    if bare ~= FullStyle(state.style) then
        button.SlotArt:SetAlpha(bare and 0 or state.slotArtAlpha)
        button.SlotBackground:SetAlpha(bare and 0 or state.slotBackgroundAlpha)
    end
    UI.ShowEdge(state.edge, style == "modern")
    state.style = style
end

local function ShortKey(key)
    local prefix, base = "", key
    while true do
        local modifier, rest = base:match("^([A-Z]+)%-(.+)$")
        local mark = modifier == "CTRL" and "C" or modifier == "SHIFT" and "S" or modifier == "ALT" and "A"
        if not mark then break end
        prefix, base = prefix..mark, rest
    end
    local aliases = {MOUSEWHEELUP="MW+", MOUSEWHEELDOWN="MW-", SPACE="Sp", BACKSPACE="Bk",
        DELETE="Del", INSERT="Ins", PAGEUP="PgU", PAGEDOWN="PgD", HOME="Hm", END="End"}
    local short = aliases[base] or base:match("^BUTTON(%d+)$") and ("M"..base:match("^BUTTON(%d+)$"))
        or base:match("^NUMPAD(%d+)$") and ("N"..base:match("^NUMPAD(%d+)$"))
        or GetBindingText(base, 1)
    return prefix..short
end

-- Blizzard reads HotKey:GetText() during Update and range checks. Keep
-- that string, its anchors, the unbound range dot and gamepad glyphs intact.
local function ApplyHotkey(button, state, editing, opacityOnly)
    local key = state.binding
    if active.keys == "native" and active.keyOpacity == 1 then
        key, state.binding = nil, nil
    elseif not opacityOnly or state.binding == nil then
        key = GetBindingKey(button.bindingAction)
        if not issecretvalue(key) and not key then
            state.click = state.click or "CLICK "..button:GetName()..":LeftButton"
            key = GetBindingKey(state.click)
        end
        if issecretvalue(key) then key = nil end
        state.binding = key
    end
    local compact = key ~= nil and not editing and active.keys == "compact" and not IsBindingForGamePad(key)
    if compact then
        if not state.label then
            local parent = button.TextOverlayContainer
            local label = parent:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmallGray")
            local _, height = button.HotKey:GetFont()
            label:SetFontHeight(math.min(11, math.max(9, height - 3)))
            label:SetShadowOffset(1, -1)
            label:SetShadowColor(0, 0, 0, 1)
            label:SetPoint("TOPLEFT", button.icon, "TOPLEFT", 2, -2)
            label:SetPoint("TOPRIGHT", button.icon, "TOPRIGHT", -2, -2)
            label:SetJustifyH("RIGHT")
            label:SetWordWrap(false)
            state.label = label
        end
        if state.key ~= key then
            state.label:SetText(ShortKey(key))
            state.key = key
        end
        local opacity = active.keyOpacity * state.keyAlpha * (active.style == "modern" and .9 or 1)
        if state.opacity ~= opacity then
            state.label:SetAlpha(opacity)
            state.opacity = opacity
        end
    end
    if state.label and state.compact ~= compact then state.label:SetShown(compact) end
    state.compact = compact
    local alpha = state.keyAlpha
    if key and not editing then
        alpha = (compact or active.keys == "hidden") and 0 or active.keyOpacity * alpha
    end
    if state.alpha ~= alpha then
        button.HotKey:SetAlpha(alpha)
        state.alpha = alpha
    end
end

local function ApplyRange(button, state, outOfRange)
    if state.compact then
        -- Sample after Blizzard has colored the binding, even with tint off.
        local r, g, b = button.HotKey:GetVertexColor()
        if not hasanysecretvalues(r, g, b) and r then
            if active.style == "modern" and math.abs(r-g) < .06 and math.abs(g-b) < .06 and r > .4 then
                r,g,b = unpack(UI.colors.muted)
            end
            if r ~= state.r or g ~= state.g or b ~= state.b then
                state.label:SetTextColor(r, g, b)
                state.r, state.g, state.b = r, g, b
            end
        end
    end
    if not state.tint or (not active.rangeTint and not state.outOfRange) then return end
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
            pendingAlerts[button] = state
            loader:RegisterEvent("PLAYER_REGEN_ENABLED")
            return
        end
        alert:SetScale(state.alertScale * (state.full and procScale or 1))
        state.enlarged = state.full
    end
end

local desaturated = {}
local function ApplyUsable(button, state, gray, reset)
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
        if reset or not state.desaturated then button.icon:SetDesaturated(true) end
        desaturated[button] = state
        state.desaturated = true
    elseif state.desaturated then
        local locked = C_LevelLink and C_LevelLink.IsActionLocked(slot)
        if issecretvalue(locked) then return end
        button.icon:SetDesaturated(locked == true)
        desaturated[button] = nil
        state.desaturated = nil
    end
end

local function Listen(event, enabled)
    if enabled then loader:RegisterEvent(event) else loader:UnregisterEvent(event) end
end

local function ApplySettings(key)
    local editing = KeybindFrames_InQuickKeybindMode()
    if key then
        active[key] = db[key]
    else
        for option in pairs(defaults) do active[option] = db[option] end
    end
    local modern = active.style == "modern"
    active.keys = db.keyText == "auto" and (modern and "compact" or "native") or db.keyText
    active.hideMacros = db.macroNames == "hide" or (db.macroNames == "auto" and modern)
    active.compactCooldown = db.cooldownText == "compact" or (db.cooldownText == "auto" and modern)
    if not key or key == "style" or key == "rangeTint" or key == "keyText"
        or key == "desaturate" or key == "subtleProc" then
        active.range = active.rangeTint or active.keys == "compact"
        active.proc = active.subtleProc or FullStyle(active.style)
        active.dynamic = active.range or active.proc or active.desaturate or active.style ~= "native"
        Listen("ACTION_RANGE_CHECK_UPDATE", active.range)
        Listen("ACTION_USABLE_CHANGED", active.desaturate)
        Listen("SPELL_ACTIVATION_OVERLAY_GLOW_SHOW", active.proc)
        Listen("SPELL_UPDATE_ICON", active.desaturate or active.proc)
        Listen("PLAYER_ENTERING_WORLD", active.dynamic)
    end
    if not key or key == "style" or key == "keyText" or key == "keyOpacity" then
        local custom = active.keys ~= "native" or active.keyOpacity ~= 1
        Listen("UPDATE_BINDINGS", custom)
        Listen("GAME_PAD_ACTIVE_CHANGED", custom)
    end
    for button, state in pairs(buttons) do
        if not key or key == "style" or key == "rangeTint" then
            ApplyShape(button, state)
            ApplyArt(button, state)
        end
        if not key or key == "style" or key == "keyText" or key == "keyOpacity" then
            ApplyHotkey(button, state, editing, key == "keyOpacity")
        end
        if not key or key == "style" or key == "keyText" or key == "rangeTint" then ApplyRange(button, state) end
        if (not key or key == "style" or key == "macroNames") and active.hideMacros ~= state.hiddenName then
            button.Name:SetAlpha(active.hideMacros and 0 or state.nameAlpha)
            state.hiddenName = active.hideMacros
        end
        if (not key or key == "style" or key == "cooldownText") and (active.compactCooldown or state.cdSize) then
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
        if not key or key == "desaturate" then ApplyUsable(button, state, nil, true) end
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

-- Only queue our own state. Forever maintains the visible slot -> button
-- sets across paging, forms and OnShow/OnHide, including shared slots.
local changed = {}
local queued, bindings, procs, globalUpdate

local function MarkSlot(frames, field, value)
    if not frames then return end
    for button in pairs(frames) do
        local state = buttons[button]
        if state then
            state[field] = value
            changed[button] = state
        end
    end
end

local function Refresh()
    queued = false
    if bindings then
        bindings = false
        if InCombatLockdown() then
            -- Let Blizzard show the new device glyph until combat ends.
            for button, state in pairs(buttons) do
                if state.compact then
                    state.label:SetAlpha(0)
                    button.HotKey:SetAlpha(state.keyAlpha)
                    state.opacity, state.alpha = 0, state.keyAlpha
                end
            end
        end
        RequestApply("keyText")
    end
    if procs and not globalUpdate and active.proc then
        for button in pairs(ActionButtonSpellAlertManager.activeAlerts) do
            local state = buttons[button]
            if state and state.alert ~= button.SpellActivationAlert then ApplyProc(button, state) end
        end
    end
    for button, state in pairs(globalUpdate and buttons or changed) do
        local visible = button:IsVisible()
        if not issecretvalue(visible) and visible then
            local update = globalUpdate or state.update
            if update and active.style ~= "native" then ApplyArt(button, state) end
            if active.range and (update or state.range ~= nil) then
                ApplyRange(button, state, state.range)
            end
            if active.desaturate and (update or state.repair or state.gray ~= nil) then
                ApplyUsable(button, state, state.gray, update or state.repair)
            end
            if update and active.proc and state.alert ~= button.SpellActivationAlert then
                ApplyProc(button, state)
            end
        end
        state.update, state.range, state.gray, state.repair = nil, nil, nil, nil
    end
    wipe(changed)
    globalUpdate, procs = false, false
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
    if active.dynamic and not issecretvalue(button) and buttons[button] then
        local state = buttons[button]
        -- Any pending slot-specific values may now refer to the old page.
        state.update, state.range, state.gray = true, nil, nil
        changed[button] = state
        Queue()
    end
end

local function BindingsChanged()
    if active.keys == "native" and active.keyOpacity == 1 then
        return
    end
    bindings = true
    Queue()
end

-- Native OnShow updates a slot even if its action did not change.
-- Individual hooks also cover slots revealed by an Edit Mode layout.
local function ButtonShown(button)
    ActionChanged(nil, button)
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
    button:HookScript("OnShow", ButtonShown)
    buttons[button] = {
        style = "native", full = false, masked = masked, hiddenName = false,
        slotArtAlpha = button.SlotArt:GetAlpha(), slotBackgroundAlpha = button.SlotBackground:GetAlpha(),
        normalAlpha = normalAlpha, alpha = keyAlpha, keyAlpha = keyAlpha, nameAlpha = button.Name:GetAlpha(),
    }
end

local function Install()
    for _, bar in ipairs({MainActionBar, MultiBarBottomLeft, MultiBarBottomRight,
        MultiBarRight, MultiBarLeft, MultiBar5, MultiBar6, MultiBar7}) do
        for _, button in ipairs(bar.actionButtons) do Skin(button) end
    end
    assert(next(buttons), "Blizzard action buttons unavailable")
    ApplySettings()
    -- UpdateAction emits this after UpdateShownButtons, including paging,
    -- shapeshifting and drag/drop. Never hook or call the secure methods.
    EventRegistry:RegisterCallback("ActionButton.OnActionChanged", ActionChanged, loader)
    EventRegistry:RegisterCallback("ActionButton.OnAssistedCombatRotationFrameChanged", ActionChanged, loader)
    EventRegistry:RegisterCallback("QuickKeybindFrame.QuickKeybindModeEnabled", BindingsChanged, loader)
    EventRegistry:RegisterCallback("QuickKeybindFrame.QuickKeybindModeDisabled", BindingsChanged, loader)
    UI.initialized.ActionBars = true
end

UI.settings.ActionBars = function(category)
    local function Control(key, name, tooltip, choices)
        local kind = choices and Settings.VarType.String
            or (key == "keyOpacity" and Settings.VarType.Number or Settings.VarType.Boolean)
        local setting = UI.Option("ActionBars",key,category, "NativeInterface_ActionBars_"..key,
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
    Control("style", "Button appearance", "Modern uses square icons, a dark pixel edge and style-aware text defaults. Compact softens native artwork; Borderless removes the edge.",
        {{"native","Native"},{"modern","Modern"},{"compact","Compact"},{"borderless","Borderless"}})
    Control("keyText", "Keybind text", "Automatic uses compact labels in Modern and Blizzard labels otherwise. Gamepad glyphs stay native.",
        {{"auto","Automatic"},{"native","Native"},{"compact","Compact"},{"hidden","Hidden"}})
    Control("keyOpacity", "Keybind opacity", "Opacity of bound keys. Unbound range indicators stay visible.")
    Control("macroNames", "Macro names", "Automatic hides action names in Modern while keeping item counts and charges visible.",
        {{"auto","Automatic"},{"show","Show"},{"hide","Hide"}})
    Control("rangeTint", "Out-of-range tint", "Add a subtle red overlay when Blizzard reports an action out of range.")
    Control("desaturate", "Desaturate unusable actions", "Keep native mana tint and level-link lock indicators.")
    Control("subtleProc", "Subtle proc glow", "Dim standard spell activation alerts without changing their animations.")
    Control("cooldownText", "Cooldown text", "Automatic uses smaller native countdown numbers in Modern.",
        {{"auto","Automatic"},{"native","Native"},{"compact","Compact"}})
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
            for button, state in pairs(pendingAlerts) do ApplyProc(button, state) end
        end
        if not InCombatLockdown() then wipe(pendingAlerts) end
        return
    elseif event == "UPDATE_BINDINGS" or event == "GAME_PAD_ACTIVE_CHANGED" then
        return BindingsChanged()
    elseif event == "ACTION_RANGE_CHECK_UPDATE" then
        local slot, inRange, checksRange = ...
        if issecretvalue(slot) then return end
        local out = not hasanysecretvalues(checksRange, inRange) and checksRange and not inRange
        MarkSlot(ActionBarButtonRangeCheckFrame.actions[slot], "range", out)
        if not next(changed) then return end
    elseif event == "ACTION_USABLE_CHANGED" then
        local changes = ...
        if issecrettable(changes) then return end
        for _, change in ipairs(changes) do
            if not issecrettable(change) and not hasanysecretvalues(change.slot, change.usable, change.noMana) then
                MarkSlot(ActionBarButtonUsableWatcherFrame.actions[change.slot], "gray", not change.usable and not change.noMana)
            end
        end
        if not next(changed) then return end
    elseif event == "SPELL_ACTIVATION_OVERLAY_GLOW_SHOW" then
        procs = true
    elseif event == "SPELL_UPDATE_ICON" then
        -- Native Update clears icon desaturation and can acquire an alert.
        -- Preserve any more recent slot-specific usability event.
        for button, state in pairs(desaturated) do
            state.repair = true
            changed[button] = state
        end
        procs = active.proc
        if not procs and not next(changed) then return end
    elseif event == "PLAYER_ENTERING_WORLD" then
        globalUpdate = true
    else
        return
    end
    Queue()
end)
