local ADDON = ...
local MASK = "Interface\\ChatFrame\\ChatFrameBackground"
local border, db, queued, pending, settingsRegistered
local hooked = setmetatable({}, { __mode = "k" })
local librarySeen
local pingHooked
local directions = setmetatable({}, { __mode = "k" })
local installed = setmetatable({}, { __mode = "k" })
local layoutRunning, loggedIn
local abs, max, min, sqrt = math.abs, math.max, math.min, math.sqrt
local select = select
local BLOCKED = { "pin", "waypoint", "quest", "route", "marker", "node", "objective", "arrow" }
local stemCache = setmetatable({}, { __mode = "k" })
local dirty = setmetatable({}, { __mode = "k" })
local needDiscovery, needGeometry, needMask
local ScheduleWork, Track
local function HookOnce(object, name, callback, script)
    if not object then return end
    local state = installed[object] or {}
    installed[object] = state
    if state[name] then return end
    if script then
        if not object.HasScript or not object:HasScript(name) or not object.HookScript then return end
        object:HookScript(name, callback)
    else
        if type(object[name]) ~= "function" then return end
        hooksecurefunc(object, name, callback)
    end
    state[name] = true
end
local RIM = 6

function GetMinimapShape() return "SQUARE" end

local function CanLayout()
    if InCombatLockdown() then pending = true; return false end
    return Minimap and MinimapBackdrop and MinimapCluster
end

local function Anchor(frame, x, y)
    if frame.IsProtected and frame:IsProtected() then return end
    local fs = frame:GetEffectiveScale()
    if not fs or fs <= 0 then return end
    local ratio = Minimap:GetEffectiveScale() / fs
    local point, relative, relativePoint, oldX, oldY = frame:GetPoint(1)
    if frame:GetNumPoints() == 1 and point == "CENTER" and relative == Minimap
        and relativePoint == "CENTER" and abs((oldX or 0) - x * ratio) < 0.01
        and abs((oldY or 0) - y * ratio) < 0.01 then return end
    frame:ClearAllPoints()
    frame:SetPoint("CENTER", Minimap, "CENTER", x * ratio, y * ratio)
end

local function ApplyMask()
    Minimap:SetMaskTexture(MASK)
    -- The native quest perimeter uses circular geometry. Keep quest fills
    -- and objective markers, but suppress the incompatible ring.
    if type(Minimap.SetQuestBlobRingAlpha) == "function" then
        Minimap:SetQuestBlobRingAlpha(0)
    end
    if MinimapCompassTexture then MinimapCompassTexture:SetAlpha(0) end
    if MinimapCompassTextureUnderlay then MinimapCompassTextureUnderlay:SetAlpha(0) end
end

local function CreateBorderPiece(atlas, useAtlasSize)
    local tex = MinimapBackdrop:CreateTexture(nil, "OVERLAY", nil, 2)
    tex:SetAtlas(atlas, useAtlasSize)
    if tex.SetSnapToPixelGrid then tex:SetSnapToPixelGrid(false) end
    if tex.SetTexelSnappingBias then tex:SetTexelSnappingBias(0) end
    return tex
end

local function EnsureBorder()
    if border then return end
    -- Reuse Blizzard's native square map border art (Blizzard_BattlefieldMap)
    -- instead of shipping custom TGA border artwork.
    local topLeft = CreateBorderPiece("battlefieldminimap-border-topleft", true)
    topLeft:SetPoint("TOPLEFT", Minimap, "TOPLEFT", -11, 11)

    local topRight = CreateBorderPiece("battlefieldminimap-border-topright", true)
    topRight:SetPoint("TOPRIGHT", Minimap, "TOPRIGHT", 9, 11)

    local bottomLeft = CreateBorderPiece("battlefieldminimap-border-bottomleft", true)
    bottomLeft:SetPoint("BOTTOMLEFT", Minimap, "BOTTOMLEFT", -11, -10)

    local bottomRight = CreateBorderPiece("battlefieldminimap-border-bottomright", true)
    bottomRight:SetPoint("BOTTOMRIGHT", Minimap, "BOTTOMRIGHT", 9, -10)

    local top = CreateBorderPiece("battlefieldminimap-border-top", false)
    top:SetPoint("TOPLEFT", topLeft, "TOPRIGHT")
    top:SetPoint("BOTTOMRIGHT", topRight, "BOTTOMLEFT")

    local bottom = CreateBorderPiece("battlefieldminimap-border-bottom", false)
    bottom:SetPoint("TOPLEFT", bottomLeft, "TOPRIGHT")
    bottom:SetPoint("BOTTOMRIGHT", bottomRight, "BOTTOMLEFT")

    local left = CreateBorderPiece("battlefieldminimap-border-left", false)
    left:SetPoint("TOPLEFT", topLeft, "BOTTOMLEFT")
    left:SetPoint("BOTTOMRIGHT", bottomLeft, "TOPRIGHT")

    local right = CreateBorderPiece("battlefieldminimap-border-right", false)
    right:SetPoint("TOPLEFT", topRight, "BOTTOMLEFT")
    right:SetPoint("BOTTOMRIGHT", bottomRight, "TOPRIGHT")

    border = {
        topLeft = topLeft, topRight = topRight,
        bottomLeft = bottomLeft, bottomRight = bottomRight,
        top = top, bottom = bottom, left = left, right = right,
    }
end

local function ApplyGeometry()
    EnsureBorder()
    -- A separately exposed native north tag is not hidden or replaced.
    -- Forever builds that bake it into the round atlas retain no separate tag.
    local diel = MinimapCluster.DielFrame
    if diel and Minimap:GetEffectiveScale() > 0 then
        -- Keep Blizzard's native inverse scale and place the indicator on the top edge.
        local half = diel:GetWidth() * diel:GetEffectiveScale() / Minimap:GetEffectiveScale() / 2
        Anchor(diel, max(0, Minimap:GetWidth()/2 - half), Minimap:GetHeight()/2 + RIM)
    end
end

-- Keep a launcher's direction independent of our previous square anchor.
-- A fresh anchor from its owner (e.g. after a drag) supersedes our cached one.
local function Snap(frame)
    if not frame or not frame:IsShown() or not CanLayout() then return end
    if frame.IsProtected and frame:IsProtected() then return end
    if frame.isMoving or (frame.IsDragging and frame:IsDragging()) then return end
    local fs, ms = frame:GetEffectiveScale(), Minimap:GetEffectiveScale()
    if not fs or not ms or fs <= 0 or ms <= 0 then return end
    local point, relative, relativePoint, px, py = frame:GetPoint(1)
    local state = directions[frame]
    local same = state and frame:GetNumPoints() == 1 and point == "CENTER"
        and relative == Minimap and relativePoint == "CENTER"
        and abs((px or 0) - state.px) < 0.01
        and abs((py or 0) - state.py) < 0.01
    local width, height = Minimap:GetWidth(), Minimap:GetHeight()
    if same and state.width == width and state.height == height
        and state.ms == ms and state.fs == fs then return end
    local x, y
    if same then
        x, y = state.x, state.y
    else
        local cx, cy = frame:GetCenter()
        local mx, my = Minimap:GetCenter()
        if not cx or not cy or not mx or not my then return end
        x, y = cx * fs / ms - mx, cy * fs / ms - my
    end
    local w, h = width/2 + RIM, height/2 + RIM
    if w <= 0 or h <= 0 then return end
    local distance = max(abs(x)/w, abs(y)/h)
    if distance < 0.01 then return end
    local sx, sy = x/distance, y/distance
    Anchor(frame, sx, sy)
    state = state or {}
    state.x, state.y, state.px, state.py = x, y, sx*ms/fs, sy*ms/fs
    state.width, state.height, state.ms, state.fs = width, height, ms, fs
    directions[frame] = state
end

-- Only conventional addon-owned legacy launchers with a centre anchor qualify.
-- Do not infer identity from size or a drag handler alone.
local function LauncherStem(frame)
    local cached = stemCache[frame]
    if cached ~= nil then return cached end
    local stem = false
    local name = frame:IsObjectType("Button") and frame:GetName()
    if name then
        stem = name:match("^(.+)MinimapButton$") or name:match("^(.+)MiniMapButton$") or false
        if stem then
            local lower = name:lower()
            for i = 1, #BLOCKED do
                if lower:find(BLOCKED[i], 1, true) then stem = false; break end
            end
        end
    end
    stemCache[frame] = stem
    return stem
end

local function LegacyLauncher(frame, parent)
    local stem = LauncherStem(frame)
    if not stem or (frame.IsProtected and frame:IsProtected()) then return false end
    -- If the addon API is present, require that the named owner is loaded.
    if C_AddOns and C_AddOns.IsAddOnLoaded then
        if not C_AddOns.IsAddOnLoaded(stem) then return false end
    elseif not frame:GetScript("OnDragStart") then
        return false
    end
    local point, relative, relativePoint, x, y = frame:GetPoint(1)
    local width, height = frame:GetSize()
    if not width or not height or width < 18 or height < 18 or width > 64 or height > 64 then return false end
    if point ~= "CENTER" or (relative ~= Minimap and relative ~= parent)
        or relativePoint ~= "CENTER" or not x or not y then return false end
    local half = min(Minimap:GetWidth(), Minimap:GetHeight())/2
    local ms, fs = Minimap:GetEffectiveScale(), frame:GetEffectiveScale()
    if not ms or not fs or ms <= 0 or fs <= 0 then return false end
    local radius = sqrt(x*x+y*y) * fs/ms
    return radius >= half*0.68 and radius <= half*1.65
end

-- Defer only the affected launcher until its owner's event handler has finished.
local function QueueLauncher(frame)
    dirty[frame] = true
    ScheduleWork()
end

Track = function(frame)
    if not frame then return end
    if not hooked[frame] then
        HookOnce(frame, "OnShow", QueueLauncher, true)
        HookOnce(frame, "OnDragStop", QueueLauncher, true)
        hooked[frame] = true
    end
    dirty[frame] = true
end

-- Consume GetChildren's return values directly: no temporary child table.
local function ScanChildren(parent, ...)
    for i = 1, select("#", ...) do
        local frame = select(i, ...)
        if not hooked[frame] and LegacyLauncher(frame, parent) then Track(frame) end
    end
end

local function IconCreated(_, frame)
    if frame then QueueLauncher(frame) end
end

local function LibraryChanged(lib, name)
    local frame = name and lib.GetMinimapButton and lib:GetMinimapButton(name)
    if frame then
        QueueLauncher(frame)
    else
        -- Older libraries may create the button later or omit the callback.
        ScheduleWork(true)
    end
end

local function Discover()
    local lib = LibStub and LibStub:GetLibrary("LibDBIcon-1.0", true)
    if lib then
        if librarySeen ~= lib and lib.RegisterCallback then
            lib.RegisterCallback(hooked, "LibDBIcon_IconCreated", IconCreated)
            librarySeen = lib
        end
        HookOnce(lib, "Refresh", LibraryChanged)
        HookOnce(lib, "Register", LibraryChanged)
        if lib.GetButtonList and lib.GetMinimapButton then
            for _, name in ipairs(lib:GetButtonList() or {}) do Track(lib:GetMinimapButton(name)) end
        end
    end
    ScanChildren(Minimap, Minimap:GetChildren())
    ScanChildren(MinimapBackdrop, MinimapBackdrop:GetChildren())
end

local function RunLayout()
    local discover, geometry, mask = needDiscovery, needGeometry, needMask
    needDiscovery, needGeometry, needMask = false, false, false
    if mask then ApplyMask() end
    if geometry then
        ApplyGeometry()
        local eventButton = MinimapBackdrop.ExternalEventURLButton
        if eventButton then Anchor(eventButton, -Minimap:GetWidth()/2 - RIM, -20) end
        for frame in pairs(hooked) do dirty[frame] = true end
    end
    if discover then Discover() end
    for frame in pairs(dirty) do
        if not hooked[frame] then Track(frame) end
        dirty[frame] = nil
        Snap(frame)
    end
end

local function FlushWork()
    queued = false
    if not CanLayout() then return end
    layoutRunning = true
    local ok, err = pcall(RunLayout)
    layoutRunning = false
    if not ok then
        -- The next real event can retry, without an unbounded error loop.
        needDiscovery, needGeometry, needMask = true, true, true
        geterrorhandler()(err)
        return
    end
    if needDiscovery or needGeometry or needMask or next(dirty) then ScheduleWork() end
end

ScheduleWork = function(discover, geometry, mask)
    needDiscovery = needDiscovery or discover
    needGeometry = needGeometry or geometry
    needMask = needMask or mask
    if queued or layoutRunning then return end
    if InCombatLockdown() then pending = true; return end
    queued = true
    C_Timer.After(0, FlushWork)
end

local function ScheduleGeometry() ScheduleWork(false, true) end
local function RecoverShape() ScheduleWork(false, true, true) end
local function DiscoverAndRecover() ScheduleWork(true, true, true) end
local function DiscoverLate() ScheduleWork(true) end

local function HideCompartmentIfRequested()
    if db and db.hideCompartment and AddonCompartmentFrame then
        if InCombatLockdown() then pending = true; return end
        AddonCompartmentFrame:Hide()
    end
end

local function ApplyCompartment()
    if not db or not AddonCompartmentFrame then return end
    if InCombatLockdown() then pending = true; return end
    if db.hideCompartment then
        AddonCompartmentFrame:Hide()
    elseif AddonCompartmentFrame.UpdateDisplay then
        -- Respect Blizzard's addon count and game rules instead of forcing Show().
        AddonCompartmentFrame:UpdateDisplay()
    end
end

local function RegisterSettings()
    if settingsRegistered or not Settings or not Settings.RegisterCanvasLayoutCategory then return end
    local panel = CreateFrame("Frame")
    panel.name = "Native Square Minimap"
    local heading = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    heading:SetPoint("TOPLEFT", 16, -16)
    heading:SetText(panel.name)
    local checkbox = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
    checkbox:SetPoint("TOPLEFT", heading, "BOTTOMLEFT", 0, -16)
    local label = checkbox:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    label:SetPoint("LEFT", checkbox, "RIGHT", 4, 0)
    label:SetText("Hide addon compartment button")
    checkbox:SetScript("OnClick", function(self)
        db.hideCompartment = self:GetChecked() and true or false
        ApplyCompartment()
    end)
    panel:SetScript("OnShow", function() checkbox:SetChecked(db.hideCompartment) end)
    checkbox:SetChecked(db.hideCompartment)
    local category = Settings.RegisterCanvasLayoutCategory(panel, panel.name)
    Settings.RegisterAddOnCategory(category)
    settingsRegistered = true
end

-- Blizzard's stock handler pings only inside the inscribed circle.
-- Add the missing plain-left-click corner area, without replacing the native handler.
local function CornerPing(map, button, down)
    if button ~= "LeftButton" or down or InCombatLockdown() or IsModifierKeyDown()
        or type(map.PingLocation) ~= "function" then return end
    local scale = map:GetEffectiveScale()
    local cx, cy = map:GetCenter()
    if not cx or not cy or not scale or scale <= 0 then return end
    local x, y = GetCursorPosition()
    x, y = x / scale - cx, y / scale - cy
    local w, h = map:GetWidth()/2, map:GetHeight()/2
    if abs(x) < w and abs(y) < h and x*x + y*y >= w*w then
        map:PingLocation(x, y)
    end
end

local function InstallHooks()
    if not MinimapCluster or not Minimap then return end
    HookOnce(MinimapCluster, "UpdateMinimapConfig", RecoverShape)
    HookOnce(MinimapCluster, "SetEditModeScale", ScheduleGeometry)
    HookOnce(MinimapCluster, "SetHeaderUnderneath", ScheduleGeometry)
    HookOnce(MinimapCluster, "ApplyExternalEventURLButtonAnchor", ScheduleGeometry)
    HookOnce(Minimap, "OnSizeChanged", ScheduleGeometry, true)
    HookOnce(Minimap, "OnShow", RecoverShape, true)
    -- Use whichever native release handler is actually installed; never both.
    if not pingHooked then
        local script = Minimap:GetScript("OnMouseUp") and "OnMouseUp"
            or (Minimap:GetScript("OnClick") and "OnClick")
        if script and Minimap:HasScript(script) then
            HookOnce(Minimap, script, CornerPing, true)
            pingHooked = true
        end
    end
    -- OpenMap lives inside the native world map. Recheck after it closes,
    -- but do not modify any of its map frames, pins, zoom or routing code.
    HookOnce(WorldMapFrame, "OnHide", RecoverShape, true)
    HookOnce(AddonCompartmentFrame, "UpdateDisplay", HideCompartmentIfRequested)
    HookOnce(AddonCompartmentFrame, "OnShow", HideCompartmentIfRequested, true)
end

-- Establish shape before other addons position their launchers; batch discovery at login.
InstallHooks()
if CanLayout() then ApplyMask(); ApplyGeometry() end
local events = CreateFrame("Frame")
for _, event in ipairs({"ADDON_LOADED", "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED", "SETTINGS_LOADED"}) do
    if not C_EventUtils or not C_EventUtils.IsEventValid or C_EventUtils.IsEventValid(event) then
        events:RegisterEvent(event)
    end
end
events:SetScript("OnEvent", function(_, event, name)
    if event == "ADDON_LOADED" then
        if name == ADDON then
            NativeSquareMinimapDB = type(NativeSquareMinimapDB) == "table" and NativeSquareMinimapDB or {}
            db = NativeSquareMinimapDB
            if db.hideCompartment == nil then db.hideCompartment = false end
            RegisterSettings()
            ApplyCompartment()
        elseif loggedIn then
            -- Load-on-demand addons can introduce legacy buttons or native frames.
            InstallHooks()
            DiscoverLate()
            ApplyCompartment()
        end
    elseif event == "PLAYER_LOGIN" then
        loggedIn = true
        InstallHooks()
        if db then RegisterSettings(); ApplyCompartment() end
        DiscoverAndRecover()
        C_Timer.After(1, DiscoverLate)
    elseif event == "SETTINGS_LOADED" then
        if db then RegisterSettings(); ApplyCompartment() end
    elseif event == "PLAYER_REGEN_ENABLED" then
        if not pending then return end
        pending = false
        ApplyCompartment()
        ScheduleWork()
    elseif event == "PLAYER_ENTERING_WORLD" then
        InstallHooks()
        ApplyCompartment()
        DiscoverAndRecover()
    end
end)
