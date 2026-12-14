local UI = NativeUI
local function Header(layout, title)
    layout:AddInitializer(CreateSettingsListSectionHeaderInitializer(title))
end

local function Reload(layout)
    layout:AddInitializer(CreateSettingsButtonInitializer("Apply module changes", "Reload UI", function()
        if InCombatLockdown() then
            print("NativeUI | Reload after combat.")
        else
            ReloadUI()
        end
    end, "Reload after changing module checkboxes.", false))
end

local function Module(root, overview, category, layout, module, guid)
    local key = module.key
    local name = "NativeUI_"..key
    if not C_AddOns.DoesAddOnExist(name) then
        Header(overview, module.title.." (missing)")
        Header(layout, "Install the "..name.." folder and reload.")
        return
    end
    local function Enabled()
        return C_AddOns.GetAddOnEnableState(name, guid) > Enum.AddOnEnableState.None
    end
    local function Set(value)
        local change = value and C_AddOns.EnableAddOn or C_AddOns.DisableAddOn
        change(name, guid)
        C_AddOns.SaveAddOns()
    end
    local state = UI.modules[key] and "loaded" or "not loaded"
    if module.conflict then state = "legacy copy active" end
    local setting = Settings.RegisterProxySetting(root, "NativeUI_Enable_"..key,
        Settings.VarType.Boolean, module.title.." ("..state..")", true, Enabled, Set)
    Settings.CreateCheckbox(root, setting, "Checked means enabled for this character after reload.")
    if module.conflict then
        Header(layout, "Remove "..module.old.." and reload.")
    elseif not UI.modules[key] then
        Header(layout, "Enable in NativeUI and reload.")
    elseif UI.settings[key] then
        UI.settings[key](category)
    elseif key == "UnitFrames" then
        Header(layout, "Select a unit frame in Edit Mode to customize it.")
    elseif key == "DamageMeter" then
        Header(layout, "Use Blizzard’s Damage Meter controls in Edit Mode.")
    end
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("PLAYER_LOGIN")
loader:SetScript("OnEvent", function(self)
    self:UnregisterEvent("PLAYER_LOGIN")
    local root, layout = Settings.RegisterVerticalLayoutCategory("NativeUI")
    Header(layout, "NativeUI "..UI.version.."   •   Current session")
    Header(layout, "Checkbox changes require a reload.")
    local _, general = Settings.RegisterVerticalLayoutSubcategory(root, "General")
    Header(general, "Module choices apply to this character.")
    Header(general, "Use Edit Mode to move and resize frames.")
    Reload(general)
    local guid = UnitGUID("player")
    for _, module in ipairs(UI.catalog) do
        local category, page = Settings.RegisterVerticalLayoutSubcategory(root, module.title)
        if not UI.Try(module.key, "settings", function()
            Module(root, layout, category, page, module, guid)
        end) then
            Header(page, "Settings failed to load. Run /nativeui status.")
        end
    end
    Reload(layout)
    Settings.RegisterAddOnCategory(root)
    UI.category = root
end)
