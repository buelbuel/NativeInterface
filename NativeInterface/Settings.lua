local _, UI = ...
local function Header(layout, title)
    layout:AddInitializer(CreateSettingsListSectionHeaderInitializer(title))
end

local options = {}
local appearance
function UI.Option(module, key, category, variable, kind, title, default, get, set)
    local setting=Settings.RegisterProxySetting(category,variable,kind,title,default,get,set)
    options[module]=options[module] or {}
    options[module][key]=setting
    return setting
end

local function Reset(layout, module)
    Header(layout,"Reset")
    layout:AddInitializer(CreateSettingsButtonInitializer("Reset settings", "Reset", function()
        if InCombatLockdown() then print("NativeInterface | Reset after combat.");return end
        if not module and not UI.managedTheme then appearance:SetValueToDefault() end
        for name, controls in pairs(options) do
            if not module or name==module then
                for _, setting in pairs(controls) do setting:SetValueToDefault() end
                if name=="Minimap" then UI.ClearExclusions() end
            end
        end
    end, "Restore defaults for this page. The main page resets all loaded modules. Keeps enablement and Edit Mode positions.", false))
end

local function Reload(layout)
    layout:AddInitializer(CreateSettingsButtonInitializer("Apply module changes", "Reload UI", function()
        if InCombatLockdown() then
            print("NativeInterface | Reload after combat.")
        else
            ReloadUI()
        end
    end, "Reload after changing module checkboxes.", false))
end

local function Module(root, overview, category, layout, module, guid)
    local key = module.key
    local name = "NativeInterface_"..key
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
    local setting = Settings.RegisterProxySetting(root, "NativeInterface_Enable_"..key,
        Settings.VarType.Boolean, module.title.." ("..state..")", true, Enabled, Set)
    Settings.CreateCheckbox(root, setting, "Checked means enabled for this character after reload.")
    if not UI.modules[key] then
        Header(layout, "Enable in NativeInterface and reload.")
    else
        UI.settings[key](category,layout)
        Reset(layout,key)
    end
end

local function Build(root, layout)
    appearance = UI.RegisterAppearance(root, NativeInterfaceDB)
    Header(layout, "NativeInterface "..UI.version.."   •   Current session")
    Header(layout, "Reload after enabling or disabling modules.")
    Header(layout, "Use Edit Mode to move and resize frames.")
    local guid = UnitGUID("player")
    for _, module in ipairs(UI.catalog) do
        local category, page = Settings.RegisterVerticalLayoutSubcategory(root, module.title)
        if not UI.Try(module.key, "settings", function()
            Module(root, layout, category, page, module, guid)
        end) then
            Header(page, "Settings failed to load. Run /ni.")
        end
    end
    Reload(layout)
    Reset(layout)
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("PLAYER_LOGIN")
loader:SetScript("OnEvent", function(self)
    self:UnregisterEvent("PLAYER_LOGIN")
    -- Let startup modules finish their own login installation first.
    C_Timer.After(0, function() UI.category = UI.RegisterSuitePage(Build) end)
end)
