local UI = NativeInterface
local db = UI.Register("ActionBars")
if not db then return end
if type(db.backing) ~= "boolean" then db.backing = false end

-- Leave every button (including flyouts and overlay pools) entirely alone.
-- On a clean login Native or an unchecked option never even visits a bar.
local fills = {}
local function Render(theme)
    if not db.backing or theme == "native" then
        for _, fill in pairs(fills) do fill:Hide() end
        return
    end

    for _, name in ipairs({"MainActionBar", "MultiBarBottomLeft", "MultiBarBottomRight",
        "MultiBarLeft", "MultiBarRight", "MultiBar5", "MultiBar6", "MultiBar7"}) do
        local bar = _G[name]
        if bar and not bar:IsForbidden() then
            local fill = fills[bar]
            if not fill then
                fill = bar:CreateTexture(nil, "BACKGROUND", nil, -8)
                fill:SetAllPoints(bar)
                fill:SetColorTexture(unpack(UI.colors.surface))
                fills[bar] = fill
            end
            fill:SetAlpha(theme == "modern" and 1 or .42)
            fill:Show()
        end
    end
end

UI.renderers.ActionBars = Render
UI.settings.ActionBars = function(category)
    local function Set(value)
        if InCombatLockdown() then return end
        db.backing = value
        Render(UI.theme)
    end
    local setting = UI.Option("ActionBars", "backing", category, "NativeInterface_ActionBars_Backing",
        Settings.VarType.Boolean, "Bar background", false, function() return db.backing end, Set)
    local checkbox = Settings.CreateCheckbox(category, setting,
        "Optional backdrop for Minimal and Modern. Buttons and spell effects stay native. Uncheck and reload for an untouched baseline.")
    checkbox:AddModifyPredicate(function() return not InCombatLockdown() end)
end
UI.initialized.ActionBars = true
