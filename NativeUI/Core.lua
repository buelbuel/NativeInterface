local _, ns = ...
local UI = {EditMode=ns.LibEditMode, modules={}, settings={}}
NativeUI = UI
UI.version = C_AddOns.GetAddOnMetadata("NativeUI", "Version")
UI.catalog = {
    {key="Minimap", title="Minimap", old="NativeSquareMinimap"},
    {key="UnitFrames", title="Unit Frames", old="NativeUnitFrames"},
    {key="DamageMeter", title="Damage Meter", old="NativeCleanDamageMeter"},
    {key="SwingTimer", title="Swing Timer", old="NativeSwingTimer"},
}

local events = CreateFrame("Frame")
local deferred = {}
function UI.AfterCombat(callback)
    if not InCombatLockdown() then return callback() end
    deferred[callback] = true
    events:RegisterEvent("PLAYER_REGEN_ENABLED")
end

local function Upgrade()
    NativeUIDB = type(NativeUIDB) == "table" and NativeUIDB or {}
    local db = NativeUIDB
    db.global = db.global or {}
    db.modules = db.modules or {}
    if db.legacy then
        for _, module in ipairs(UI.catalog) do
            local data = db.legacy[module.old.."DB"]
            if type(data) == "table" and not db.modules[module.key] then
                db.modules[module.key] = data
            end
        end
        db.legacy = nil
    end
    db.schema = 1
end

events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent", function(self, event, name)
    if event == "ADDON_LOADED" and name == "NativeUI" then
        Upgrade()
        self:UnregisterEvent(event)
    elseif event == "PLAYER_REGEN_ENABLED" then
        self:UnregisterEvent(event)
        local work = deferred
        deferred = {}
        for callback in pairs(work) do securecallfunction(callback) end
    end
end)

-- OptionalDeps orders any still-installed legacy implementation first.
function UI.Register(key)
    for _, module in ipairs(UI.catalog) do
        if key == module.key then
            if C_AddOns.IsAddOnLoaded(module.old) then
                module.conflict = true
                return
            end
            if UI.modules[key] then return end
            local store = NativeUIDB.modules
            store[key] = store[key] or {}
            UI.modules[key] = store[key]
            return store[key]
        end
    end
end

function UI.Layouts(db, apply)
    local layouts = db.layouts or {}
    db.layouts = layouts
    local lem = UI.EditMode
    lem:RegisterCallback("create", function(name, _, source)
        if source and layouts[source] then layouts[name] = CopyTable(layouts[source]) end
    end)
    lem:RegisterCallback("rename", function(old, name)
        layouts[name], layouts[old] = layouts[old], nil
    end)
    lem:RegisterCallback("delete", function(name) layouts[name] = nil end)
    lem:RegisterCallback("layout", function(name) apply(name or "Modern") end)
end

UI.fill = "UI-HUD-CoolDownManager-Bar"
UI.white = "Interface\\Buttons\\WHITE8X8"
UI.gold = {0.76, 0.56, 0.24, 1}
function UI.ScaleRatio(source, target)
    local scale = target:GetEffectiveScale()
    if scale and scale > 0 then return source:GetEffectiveScale() / scale end
end

function UI.Edge(parent, layer, level)
    return UI.Smooth(parent:CreateTexture(nil, layer, nil, level))
end
function UI.Smooth(tex)
    if tex.SetSnapToPixelGrid then tex:SetSnapToPixelGrid(false) end
    if tex.SetTexelSnappingBias then tex:SetTexelSnappingBias(0) end
    return tex
end

function UI.Track(track, bar)
    track:SetAtlas("UI-HUD-CoolDownManager-Bar-BG")
    track:SetPoint("TOPLEFT", bar, "TOPLEFT", -2, 3)
    track:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", 6, -7)
    return track
end

function UI.Shadow(text)
    if not text then return end
    text:SetShadowColor(0,0,0,1)
    text:SetShadowOffset(1,-1)
end
