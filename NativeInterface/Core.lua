local UI = {modules={}, settings={}, initialized={}, failures={}}
NativeInterface = UI
UI.colors = {
    surface = {.085, .089, .097, 1},
    border = {.29, .30, .32, 1},
    header = {.105, .11, .12, 1},
    track = {.12, .125, .133, 1},
    text = {.86, .87, .88, 1},
    range = {.88, .22, .17, .24},
}
UI.version = C_AddOns.GetAddOnMetadata("NativeInterface", "Version")
UI.catalog = {
    {key="Minimap", title="Minimap"},
    {key="DamageMeter", title="Damage Meter"},
    {key="SwingTimer", title="Swing Timer"},
    {key="ActionBars", title="Action Bars"},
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

local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent", function(self, event, name)
    if name == "NativeInterface" then
        if type(NativeInterfaceDB) ~= "table" then NativeInterfaceDB = {} end
        if type(NativeInterfaceDB.modules) ~= "table" then NativeInterfaceDB.modules = {} end
        self:UnregisterEvent(event)
    end
end)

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

-- Static one-unit edge, attached to a visual region rather than a new frame.
function UI.Edge(owner, anchor)
    local edges = {}
    local function Strip(p1, p2, horizontal)
        local tex = owner:CreateTexture(nil, "OVERLAY", nil, -1)
        tex:SetColorTexture(unpack(UI.colors.border))
        tex:SetPoint(p1, anchor, p1)
        tex:SetPoint(p2, anchor, p2)
        if horizontal then tex:SetHeight(1) else tex:SetWidth(1) end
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
