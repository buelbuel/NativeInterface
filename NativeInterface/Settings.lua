local UI = NativeInterface
local function Header(layout, title)
    layout:AddInitializer(CreateSettingsListSectionHeaderInitializer(title))
end

-- Apply presets through the same proxies as manual edits. Keep module
-- enablement, placement and unrelated customizations independent.
local options = {}
local modern = {
    Minimap = {appearance="modern"},
    DamageMeter = {header="modern", background="flat"},
    SwingTimer = {style="slim"},
    ActionBars = {style="modern", keyText="auto", macroNames="auto", cooldownText="auto", keyOpacity=1},
}
function UI.Option(module, key, category, variable, kind, title, default, get, set)
    local setting=Settings.RegisterProxySetting(category,variable,kind,title,default,get,set)
    options[module]=options[module] or {}
    options[module][key]=setting
    return setting
end

local function Apply(module, preset)
    if InCombatLockdown() then print("NativeInterface | Change presets after combat.");return end
    for name,controls in pairs(options) do
        if not module or name==module then
            for key,setting in pairs(controls) do
                local value=modern[name][key]
                if preset=="modern" and value~=nil then setting:SetValue(value)
                elseif not preset or value~=nil then setting:SetValueToDefault() end
            end
            if not preset and name=="Minimap" then UI.ClearExclusions() end
        end
    end
end
local function Appearance(layout, module)
    local presets = not module or module=="ActionBars" or module=="DamageMeter"
    Header(layout,presets and "Appearance" or "Reset")
    local function Button(title,text,preset,tip)
        layout:AddInitializer(CreateSettingsButtonInitializer(title,text,function() Apply(module,preset) end,tip,false))
    end
    if presets then
        Button("Native appearance","Native","native","Restore Blizzard artwork for "..(module and "this module." or "loaded modules."))
        Button("Modern appearance","Modern","modern",module and "Apply the Modern style to this module." or "Use the shared charcoal palette, flat timers and clean action icons.")
    end
    Button("Reset settings","Reset",nil,"Restore defaults for this page. On the main page this resets all loaded modules. Keeps enablement and Edit Mode positions.")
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
        Appearance(layout,key)
    end
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("PLAYER_LOGIN")
loader:SetScript("OnEvent", function(self)
    self:UnregisterEvent("PLAYER_LOGIN")
    local root, layout = Settings.RegisterVerticalLayoutCategory("NativeInterface")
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
    Appearance(layout)
    Settings.RegisterAddOnCategory(root)
    UI.category = root
end)
