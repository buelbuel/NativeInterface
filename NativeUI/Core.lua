local UI = {modules={}, settings={}, initialized={}, failures={}}
NativeUI = UI
UI.version = C_AddOns.GetAddOnMetadata("NativeUI", "Version")
UI.catalog = {
    {key="Minimap", title="Minimap"},
    {key="DamageMeter", title="Damage Meter"},
    {key="SwingTimer", title="Swing Timer"},
    {key="ActionBars", title="Action Bars"},
    {key="PriceHistory", title="Price History"},
}

-- Report at the original stack, and retain the error for /nativeui status.
function UI.Try(key, stage, run)
    return xpcall(run, function(err)
        local message = key.." "..stage.." failed - "..tostring(err)
        UI.failures[key] = message
        print("NativeUI | "..message)
        geterrorhandler()("NativeUI | "..message)
    end)
end

local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent", function(self, event, name)
    if name == "NativeUI" then
        if type(NativeUIDB) ~= "table" then NativeUIDB = {} end
        if type(NativeUIDB.modules) ~= "table" then NativeUIDB.modules = {} end
        self:UnregisterEvent(event)
    end
end)

function UI.Register(key)
    for _, module in ipairs(UI.catalog) do
        if key == module.key then
            if UI.modules[key] then return end
            local store = NativeUIDB.modules
            if type(store[key]) ~= "table" then store[key] = {} end
            UI.modules[key] = store[key]
            return store[key]
        end
    end
end

function UI.ScaleRatio(source, target)
    local scale = target:GetEffectiveScale()
    if scale and scale > 0 then return source:GetEffectiveScale() / scale end
end

function UI.Smooth(tex)
    tex:SetSnapToPixelGrid(false)
    tex:SetTexelSnappingBias(0)
    return tex
end

SLASH_NATIVEUI1 = "/nativeui"
SlashCmdList.NATIVEUI = function()
    print("NativeUI", UI.version, "Settings", UI.category and "registered" or "unavailable")
    local guid = UnitGUID("player")
    for _, module in ipairs(UI.catalog) do
        local key = module.key
        local name = "NativeUI_"..key
        local installed = C_AddOns.DoesAddOnExist(name)
        local enabled = installed and C_AddOns.GetAddOnEnableState(name, guid) > Enum.AddOnEnableState.None
        local _, loaded = C_AddOns.IsAddOnLoaded(name)
        print(module.title, "installed", installed, "enabled", enabled, "loaded", loaded,
            "initialized", UI.initialized[key] or false)
        if installed and C_AddOns.DoesAddOnHaveLoadError(name) then print(name, "load error") end
        if UI.failures[key] then print(UI.failures[key]) end
    end
end
