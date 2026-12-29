local UI = {modules={}, settings={}, initialized={}, failures={}}
NativeInterface = UI
UI.colors = {
    surface = {22/255, 23/255, 25/255, 1},
    border = {8/255, 9/255, 11/255, 1},
    header = {32/255, 34/255, 38/255, 1},
    text = {230/255, 232/255, 235/255, 1},
}
UI.version = C_AddOns.GetAddOnMetadata("NativeInterface", "Version")
UI.catalog = {
    {key="Minimap", title="Minimap"},
    {key="DamageMeter", title="Damage Meter"},
    {key="SwingTimer", title="Swing Timer"},
    {key="WorldMap", title="World Map"},
}

-- Report at the original stack, and retain the error for /ni.
function UI.Try(key, stage, run)
    return xpcall(run, function(err)
        local message = key.." "..stage.." failed - "..tostring(err)
        UI.failures[key] = message
        print("NativeInterface | "..message)
        geterrorhandler()("NativeInterface | "..message)
    end)
end

-- All shipped NativeInterface_ActionBars versions return immediately when
-- Register rejects them. Disabling the leftover addon affects future loads.
local function RetireActionBars(self)
    local name = "NativeInterface_ActionBars"
    if not C_AddOns.DoesAddOnExist(name) then
        NativeInterfaceDB.actionBarsRemovalNotified = nil
        return
    end
    if not NativeInterfaceDB.actionBarsRemovalNotified then
        print("NativeInterface | Action Bars is retired. Close WoW and remove Interface/AddOns/"..name..".")
        NativeInterfaceDB.actionBarsRemovalNotified = true
    end
    if InCombatLockdown() then
        self:RegisterEvent("PLAYER_REGEN_ENABLED")
        return
    end
    -- No character argument targets all characters, including mixed states.
    if C_AddOns.GetAddOnEnableState(name) ~= Enum.AddOnEnableState.None then
        C_AddOns.DisableAddOn(name)
        C_AddOns.SaveAddOns()
    end
end

local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent", function(self, event, name)
    if event == "ADDON_LOADED" then
        if name ~= "NativeInterface" then return end
        if type(NativeInterfaceDB) ~= "table" then NativeInterfaceDB = {} end
        if type(NativeInterfaceDB.modules) ~= "table" then NativeInterfaceDB.modules = {} end
        self:UnregisterEvent(event)
        self:RegisterEvent("PLAYER_LOGIN")
    else
        self:UnregisterEvent(event)
        RetireActionBars(self)
    end
end)

-- A leftover SavedVariables entry is never permission to load a module.
function UI.Register(key)
    for _, module in ipairs(UI.catalog) do
        if key == module.key then
            if UI.modules[key] then return end
            local store = NativeInterfaceDB.modules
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

-- A physical pixel at the current effective scale, with a safe UI-unit fallback.
function UI.Pixel(owner)
    local scale = owner:GetEffectiveScale()
    if PixelUtil and PixelUtil.GetPixelToUIUnitFactor and not issecretvalue(scale) and scale and scale > 0 then
        local factor = PixelUtil.GetPixelToUIUnitFactor()
        if not issecretvalue(factor) and factor and factor > 0 then return factor / scale end
    end
    return 1
end

-- Static edge, attached to a visual region rather than a new frame.
function UI.Edge(owner, anchor)
    local edges = {}
    local function Strip(p1, p2, horizontal)
        local tex = owner:CreateTexture(nil, "OVERLAY", nil, -1)
        tex:SetColorTexture(unpack(UI.colors.border))
        tex:SetPoint(p1, anchor, p1)
        tex:SetPoint(p2, anchor, p2)
        local pixel = UI.Pixel(owner)
        if horizontal then tex:SetHeight(pixel) else tex:SetWidth(pixel) end
        tex:Hide()
        edges[#edges+1] = tex
    end
    Strip("TOPLEFT", "TOPRIGHT", true)
    Strip("BOTTOMLEFT", "BOTTOMRIGHT", true)
    Strip("TOPLEFT", "BOTTOMLEFT", false)
    Strip("TOPRIGHT", "BOTTOMRIGHT", false)
    return edges
end

function UI.ShowEdge(edges, shown, alpha)
    if not edges then return end
    for _, tex in ipairs(edges) do
        if alpha then tex:SetAlpha(alpha) end
        tex:SetShown(shown)
    end
end

SLASH_NATIVEINTERFACE1 = "/ni"
SlashCmdList.NATIVEINTERFACE = function(msg)
    if msg=="terrain" and UI.ReportTerrain then return UI.ReportTerrain() end
    if msg=="options" and UI.category then
        Settings.OpenToCategory(UI.category:GetID())
        return
    end
    print("NativeInterface", UI.version, "Settings", UI.category and "registered" or "unavailable")
    local guid = UnitGUID("player")
    for _, module in ipairs(UI.catalog) do
        local key = module.key
        local name = "NativeInterface_"..key
        local installed = C_AddOns.DoesAddOnExist(name)
        local enabled = installed and C_AddOns.GetAddOnEnableState(name, guid) > Enum.AddOnEnableState.None
        local _, loaded = C_AddOns.IsAddOnLoaded(name)
        print(module.title, "installed", installed, "enabled", enabled, "loaded", loaded,
            "initialized", UI.initialized[key] or false)
        if installed and C_AddOns.DoesAddOnHaveLoadError(name) then print(name, "load error") end
        if UI.failures[key] then print(UI.failures[key]) end
    end
end
