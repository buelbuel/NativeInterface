local UI = NativeInterface
local db = UI.Register("Minimap")
if not db then return end
local positions = {
    {"NATIVE", "Native"},
    {"LEFT_TOP", "Left Top"}, {"LEFT_BOTTOM", "Left Bottom"},
    {"RIGHT_TOP", "Right Top"}, {"RIGHT_BOTTOM", "Right Bottom"},
    {"TOP_LEFT", "Top Left"}, {"TOP_RIGHT", "Top Right"},
    {"BOTTOM_LEFT", "Bottom Left"}, {"BOTTOM_RIGHT", "Bottom Right"},
    {"HIDDEN", "Hidden"},
}
db.compartmentPosition = db.compartmentPosition or "NATIVE"
if type(db.consolidateButtons) ~= "boolean" then db.consolidateButtons = true end
if type(db.exclusions)~="table" then db.exclusions={} end
if db.appearance~="modern" then db.appearance="native" end
local events = CreateFrame("Frame")
local MASK = "Interface\\ChatFrame\\ChatFrameBackground"
local border, queued, layoutRunning
local hooked = setmetatable({}, { __mode = "k" })
local librarySeen
local directions = setmetatable({}, { __mode = "k" })
local abs, max, min, sqrt = math.abs, math.max, math.min, math.sqrt
local select = select
local BLOCKED = { "pin", "waypoint", "quest", "route", "marker", "node", "objective", "arrow" }
local stemCache = setmetatable({}, { __mode = "k" })
local dirty = setmetatable({}, { __mode = "k" })
local needDiscovery, needGeometry, needMask
local ScheduleWork
local RIM = 6

function GetMinimapShape() return "SQUARE" end

local function CanLayout()
    if InCombatLockdown() then
        events:RegisterEvent("PLAYER_REGEN_ENABLED")
        return false
    end
    return Minimap and MinimapBackdrop and MinimapCluster
end

local function Anchor(frame, x, y)
    if frame.IsProtected and frame:IsProtected() then return end
    local ratio = UI.ScaleRatio(Minimap, frame)
    if not ratio then return end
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
    Minimap:SetQuestBlobRingAlpha(0)
    if MinimapCompassTexture then MinimapCompassTexture:SetAlpha(0) end
    if MinimapCompassTextureUnderlay then MinimapCompassTextureUnderlay:SetAlpha(0) end
end

local function CreateBorderPiece(atlas, useAtlasSize)
    local tex = MinimapBackdrop:CreateTexture(nil, "OVERLAY", nil, 2)
    tex:SetAtlas(atlas, useAtlasSize)
    return UI.Smooth(tex)
end

local function EnsureBorder()
    if border then return end
    -- Blizzard_BattlefieldMap's corner and edge atlases follow the map size.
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

    border = {topLeft,topRight,bottomLeft,bottomRight,top,bottom,left,right}
    border.flat={}
    for _,edge in ipairs({"TOP","BOTTOM","LEFT","RIGHT"}) do
        local line=MinimapBackdrop:CreateTexture(nil,"OVERLAY",nil,2)
        line:SetColorTexture(unpack(UI.colors.border))
        if edge=="TOP" or edge=="BOTTOM" then
            line:SetHeight(UI.Pixel(MinimapBackdrop))
            line:SetPoint(edge.."LEFT",Minimap,edge.."LEFT")
            line:SetPoint(edge.."RIGHT",Minimap,edge.."RIGHT")
        else
            line:SetWidth(UI.Pixel(MinimapBackdrop))
            line:SetPoint("TOP"..edge,Minimap,"TOP"..edge)
            line:SetPoint("BOTTOM"..edge,Minimap,"BOTTOM"..edge)
        end
        border.flat[#border.flat+1]=line
    end
end

local function ApplyBorder()
    EnsureBorder()
    local modern=db.appearance=="modern"
    for _,piece in ipairs(border) do piece:SetShown(not modern) end
    for _,piece in ipairs(border.flat) do piece:SetShown(modern) end
end

local function ApplyGeometry()
    ApplyBorder()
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
    if not frame:IsShown() then return end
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

-- Only conventional addon-owned launchers with a centre anchor qualify.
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

local function IsAddonLauncher(frame, parent)
    local stem = LauncherStem(frame)
    if not stem or (frame.IsProtected and frame:IsProtected()) then return false end
    if not C_AddOns.IsAddOnLoaded(stem) then return false end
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
    if not frame then return end
    dirty[frame] = true
    ScheduleWork()
end

local function Track(frame)
    if not frame then return end
    if not hooked[frame] then
        frame:HookScript("OnShow", QueueLauncher)
        frame:HookScript("OnDragStop", QueueLauncher)
        hooked[frame] = true
    end
    dirty[frame] = true
end

-- Consume GetChildren's return values directly: no temporary child table.
local names, brokers = {}, {}
local function ScanChildren(parent, ...)
    for i = 1, select("#", ...) do
        local frame = select(i, ...)
        if not hooked[frame] and IsAddonLauncher(frame, parent) then
            names[frame] = LauncherStem(frame)
            Track(frame)
        end
    end
end

local compartment = AddonCompartmentFrame
local controls = {}
local function WatchControl(frame)
    if not frame then return end
    controls[#controls + 1] = frame
    local function Changed() ScheduleWork(false, true) end
    frame:HookScript("OnShow", Changed)
    frame:HookScript("OnHide", Changed)
    frame:HookScript("OnSizeChanged", Changed)
end

-- In Native mode keep the calendar attachment exact. Move only our existing
-- top-edge indicator when the two would occupy the same space.
local function AvoidCalendarOverlap()
    local diel = MinimapCluster.DielFrame
    if not diel then return end
    local scale = Minimap:GetEffectiveScale()
    local mx, my = Minimap:GetCenter()
    local cx, cy = compartment:GetCenter()
    local dx, dy = diel:GetCenter()
    if not mx or not cx or not dx or scale <= 0 then return end
    local c, d = compartment:GetEffectiveScale()/scale, diel:GetEffectiveScale()/scale
    local width = (compartment:GetWidth()*c + diel:GetWidth()*d)/2 + 4*c
    local height = (compartment:GetHeight()*c + diel:GetHeight()*d)/2 + 4*c
    if abs(cx*c - dx*d) < width and abs(cy*c - dy*d) < height then
        Anchor(diel, cx*c - mx - width, dy*d - my)
    end
end

-- Forever resets the calendar anchor whenever Edit Mode flips the header.
local nativeAnchor, nativeIgnore, nativeInsets
local function RememberAnchor()
    nativeAnchor = { compartment:GetPoint(1) }
end

-- Extend the cluster's screen clamp to include the button on any edge.
-- The saved Edit Mode anchor and the cluster's measured size stay unchanged.
local function ReserveSpace(x, y, w, h)
    local cluster = MinimapCluster
    local left, right, top, bottom = unpack(nativeInsets)
    if x then
        local mx, my = Minimap:GetCenter()
        local ratio = UI.ScaleRatio(Minimap, cluster)
        left = min(left, (mx+x-w)*ratio - cluster:GetLeft())
        right = max(right, (mx+x+w)*ratio - cluster:GetRight())
        top = max(top, (my+y+h)*ratio - cluster:GetTop())
        bottom = min(bottom, (my+y-h)*ratio - cluster:GetBottom())
    end
    local l, r, t, b = cluster:GetClampRectInsets()
    if left ~= l or right ~= r or top ~= t or bottom ~= b then
        cluster:SetClampRectInsets(left, right, top, bottom)
    end
end

-- Work in minimap units. The header can flip and the Diel frame scales inversely.
local function PositionCompartment()
    local position = db.compartmentPosition
    local shown = compartment:IsShown()
    if shown then
        -- The cluster's direct child otherwise sits behind the nested map and backdrop.
        compartment:SetFrameStrata(Minimap:GetFrameStrata())
        compartment:SetFrameLevel(max(Minimap:GetFrameLevel(), MinimapBackdrop:GetFrameLevel()) + 10)
    end
    local custom = shown and position ~= "NATIVE" and position ~= "HIDDEN"
    local ignore = custom and true or nativeIgnore
    if not custom then
        local _, relative = compartment:GetPoint(1)
        if relative == Minimap and nativeAnchor[1] then
            compartment:ClearAllPoints()
            compartment:SetPoint(unpack(nativeAnchor))
        end
    end
    if compartment.ignoreInLayout ~= ignore then
        compartment.ignoreInLayout = ignore
        MinimapCluster:Layout()
    end
    if not custom then
        ReserveSpace()
        if shown then AvoidCalendarOverlap() end
        return
    end

    local scale = Minimap:GetEffectiveScale()
    if not Minimap:GetCenter() or scale <= 0 then return end
    local horizontal = position:find("^TOP_") or position:find("^BOTTOM_")
    local sx = position:find("LEFT") and -1 or 1
    local sy = position:find("TOP") and 1 or -1
    local ratio = compartment:GetEffectiveScale() / scale
    local w, h = compartment:GetWidth()*ratio/2, compartment:GetHeight()*ratio/2
    local gap = 4*ratio
    local x = sx*(Minimap:GetWidth()/2 + (horizontal and -w or RIM + gap + w))
    local y = sy*(Minimap:GetHeight()/2 + (horizontal and RIM + gap + h or -h))
    -- Side buttons slide toward the middle. Above/below buttons clear
    -- the header outwards, retaining their left or right alignment.
    local direction = horizontal and sy or -sy
    local mx, my = Minimap:GetCenter()
    for pass = 1, #controls do
        local previous = y
        for _, frame in ipairs(controls) do
            if frame:IsShown() then
                local cx, cy = frame:GetCenter()
                if cx then
                    local r = frame:GetEffectiveScale()/scale
                    local dx = frame:GetWidth()*r/2 + w + gap
                    local dy = frame:GetHeight()*r/2 + h + gap
                    cx, cy = cx*r - mx, cy*r - my
                    if abs(x-cx) < dx and abs(y-cy) < dy then y = cy + direction*dy end
                end
            end
        end
        if previous == y then break end
    end
    Anchor(compartment, x, y)
    ReserveSpace(x, y, w + gap, h + gap)
end

local owned, hidden, routed = {}, {}, {}
local updating, ready, restoreDisplay
local function Key(name)
    return name:gsub("|cn[^:]+:", ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):lower():gsub("[%s_-]", "")
end

local function Entry(frame, name)
    local obj = frame.dataObject
    return {
        text = name,
        icon = obj.icon,
        func = function(_, input)
            local click = frame:GetScript("OnClick")
            if click then click(frame, input.buttonName, false) end
        end,
        funcOnEnter = function(row)
            if obj.OnTooltipShow then
                GameTooltip:SetOwner(row, "ANCHOR_LEFT")
                obj.OnTooltipShow(GameTooltip)
                GameTooltip:Show()
            elseif obj.OnEnter then obj.OnEnter(row) end
        end,
        funcOnLeave = function(row)
            if GameTooltip:IsOwned(row) then GameTooltip:Hide() end
            if obj.OnLeave then obj.OnLeave(row) end
        end,
    }
end

-- A TOC action can ignore the mouse button. Keep its default click and
-- send alternate clicks to the broker's original script while consolidated.
local function RouteClicks(entry, frame)
    local original = entry.func
    local function click(data, input, menu)
        local handler = frame:GetScript("OnClick")
        if handler and input and input.buttonName ~= "LeftButton" then
            return handler(frame, input.buttonName, false)
        end
        return original(data, input, menu)
    end
    routed[entry] = { original = original, click = click, frame = frame }
    entry.func = click
end

-- Forever exposes RegisterAddon but no unregister. Remove only our exact tables.
local function LauncherID(frame,name)
    return brokers[frame] and ("broker:"..name) or ("button:"..frame:GetName())
end

local function SyncButtons(geometry)
    local entries = compartment.registeredAddons
    local enabled = ready and db.consolidateButtons and db.compartmentPosition ~= "HIDDEN"
    if not enabled and not next(owned) and not next(hidden) then
        if geometry then PositionCompartment() end
        return
    end
    local existing, present, wanted = {}, {}, {}
    for _, entry in ipairs(entries) do
        present[entry] = true
        if not owned[entry] then
            local key = Key(entry.text)
            existing[key] = existing[key] and true or entry -- ambiguous titles stay visible
        end
    end
    if enabled then
        for frame, name in pairs(names) do
            local broker = brokers[frame]
            local parent = frame:GetParent()
            if not db.exclusions[LauncherID(frame,name)]
                and (frame:IsShown() or hidden[frame]) and not frame:IsProtected()
                and (parent == Minimap or parent == MinimapBackdrop) and frame:IsEnabled()
                and not (broker and frame.db and frame.db.hide)
                and frame:GetScript("OnClick") and not frame:GetScript("OnMouseWheel") then
                local key = Key(name)
                local title, callback
                if C_AddOns.IsAddOnLoaded(name) then
                    title = select(2, C_AddOns.GetAddOnInfo(name))
                    callback = C_AddOns.GetAddOnMetadata(name, "AddonCompartmentFunc")
                end
                local native = title and existing[Key(title)]
                local direct = broker and frame.compartmentData
                if direct and present[direct] and type(direct.func) == "function"
                    and frame.dataObject and type(frame.dataObject.OnClick) == "function" then
                    wanted[frame] = direct
                elseif type(native) == "table" and type(native.func) == "function"
                    and callback and type(_G[callback]) == "function" then
                    wanted[frame] = native
                    existing[Key(title)] = true
                elseif broker and frame.dataObject and type(frame.dataObject.OnClick) == "function"
                    and not existing[key] and not native and not callback then
                    wanted[frame] = true
                    existing[key] = true
                end
            end
        end
    end
    local changed
    for i = #entries, 1, -1 do
        local entry = entries[i]
        local frame = owned[entry]
        if frame then
            if wanted[frame] == true then
                wanted[frame] = entry
                entry.icon = frame.dataObject.icon
            else
                owned[entry] = nil
                table.remove(entries, i)
                changed = true
            end
        end
    end
    local added
    for frame, entry in pairs(wanted) do
        if entry == true then
            entry = Entry(frame, names[frame])
            compartment:RegisterAddon(entry)
            owned[entry] = frame
            added = true
        end
    end
    if changed then compartment:UpdateDisplay() end
    if db.compartmentPosition == "HIDDEN" then compartment:Hide() end
    if geometry or added or changed then PositionCompartment() end
    local accessible = compartment:IsVisible() and compartment:IsEnabled()
        and compartment:IsMouseEnabled() and compartment:GetEffectiveAlpha() > 0
    for entry, route in pairs(routed) do
        if not accessible or wanted[route.frame] ~= entry or entry.func ~= route.click then
            if entry.func == route.click then entry.func = route.original end
            routed[entry] = nil
        end
    end
    for frame in pairs(hidden) do
        if not frame:IsProtected() and (not wanted[frame] or not accessible) then
            hidden[frame] = nil
            if not (brokers[frame] and frame.db and frame.db.hide) then frame:Show() end
        end
    end
    if accessible then
        for frame, target in pairs(wanted) do
            if brokers[frame] and type(target) == "table" and not owned[target]
                and target ~= frame.compartmentData and not routed[target] then
                RouteClicks(target, frame)
            end
            if frame:IsShown() then
                hidden[frame] = true
                frame:Hide()
            end
        end
    end
end

local function Remember(frame, name)
    if not frame then return end
    names[frame], brokers[frame] = name, true
    QueueLauncher(frame)
end

local function Discover()
    local lib = LibStub and LibStub:GetLibrary("LibDBIcon-1.0", true)
    if lib and lib ~= librarySeen and lib.GetMinimapButton then
        -- Register fires IconCreated. Enumerate existing buttons only once.
        local function Changed(owner, name)
            Remember(owner:GetMinimapButton(name), name)
        end
        if lib.RegisterCallback then
            lib.RegisterCallback(hooked, "LibDBIcon_IconCreated", function(_, frame, name) Remember(frame, name) end)
        elseif lib.Register then
            hooksecurefunc(lib, "Register", Changed)
        end
        if lib.Refresh then hooksecurefunc(lib, "Refresh", Changed) end
        if lib.Hide then
            hooksecurefunc(lib, "Hide", function(owner, name)
                local frame = owner:GetMinimapButton(name)
                if frame and hidden[frame] then
                    hidden[frame] = nil
                    QueueLauncher(frame)
                end
            end)
        end
        librarySeen = lib
        if lib.GetButtonList then
            for _, name in ipairs(lib:GetButtonList() or {}) do Remember(lib:GetMinimapButton(name), name) end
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
    updating = true
    if db.compartmentPosition == "HIDDEN" then
        compartment:Hide()
    elseif restoreDisplay then
        restoreDisplay = false
        compartment:UpdateDisplay()
    end
    SyncButtons(geometry)
    updating = false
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
    local ok = UI.Try("Minimap", "layout", RunLayout)
    updating = false
    layoutRunning = false
    if not ok then
        -- The next real event can retry, without an unbounded error loop.
        needDiscovery, needGeometry, needMask = true, true, true
        return
    end
    if needDiscovery or needGeometry or needMask or next(dirty) then ScheduleWork() end
end

ScheduleWork = function(discover, geometry, mask)
    needDiscovery = needDiscovery or discover
    needGeometry = needGeometry or geometry
    needMask = needMask or mask
    if queued or layoutRunning then return end
    if not CanLayout() then return end
    queued = true
    C_Timer.After(0, FlushWork)
end

local function ScheduleGeometry() ScheduleWork(false, true) end
local function RecoverShape() ScheduleWork(false, true, true) end
function UI.ClearExclusions()
    wipe(db.exclusions)
    ScheduleWork(true,true)
end

local function Exclusions(button)
    if InCombatLockdown() then print("NativeInterface | Choose launchers after combat.");return end
    MenuUtil.CreateContextMenu(button,function(_,root)
        root:CreateTitle("Keep on minimap")
        local choices,ids={},{}
        for frame,name in pairs(names) do
            local id=LauncherID(frame,name)
            if not ids[id] then choices[#choices+1]=id end
            ids[id]=name
        end
        for id in pairs(db.exclusions) do
            if not ids[id] then
                choices[#choices+1]=id
                ids[id]=id:gsub("^%w+:","").." (unloaded)"
            end
        end
        table.sort(choices,function(a,b) return ids[a]<ids[b] end)
        local function Checked(id) return db.exclusions[id]==true end
        local function Toggle(id)
            db.exclusions[id]=not db.exclusions[id] or nil
            ScheduleWork(false,true)
        end
        for _,id in ipairs(choices) do
            local suffix=id:match("^broker:") and " (LibDBIcon)" or ""
            root:CreateCheckbox(ids[id]..suffix,Checked,Toggle,id)
        end
        if #choices==0 then root:CreateTitle("No launchers detected") end
        if next(db.exclusions) then root:CreateButton("Clear exclusions",UI.ClearExclusions) end
        if root.SetScrollMode then root:SetScrollMode(360) end
    end)
end

UI.settings.Minimap = function(category,layout)
    local appearance=UI.Option("Minimap","appearance",category,"NativeInterface_MapBorder",Settings.VarType.String,
        "Map border","native",function() return db.appearance end,
        function(value)
            db.appearance=value
            if CanLayout() then ApplyBorder() else needGeometry=true end
        end)
    Settings.CreateDropdown(category,appearance,function()
        local list=Settings.CreateControlTextContainer()
        list:Add("native","Native")
        list:Add("modern","Modern")
        return list:GetData()
    end)
    local position = UI.Option("Minimap","compartmentPosition",category, "NativeInterface_CompartmentPosition", Settings.VarType.String,
        "AddOn Compartment", "NATIVE", function() return db.compartmentPosition end,
        function(value)
            restoreDisplay = value ~= "HIDDEN"
            db.compartmentPosition = value
            ScheduleGeometry()
        end)
    Settings.CreateDropdown(category, position, function()
        local list = Settings.CreateControlTextContainer()
        for _, item in ipairs(positions) do list:Add(item[1], item[2]) end
        return list:GetData()
    end)
    local consolidate = UI.Option("Minimap","consolidateButtons",category, "NativeInterface_ConsolidateButtons", Settings.VarType.Boolean,
        "Consolidate addon buttons", true, function() return db.consolidateButtons end,
        function(value)
            db.consolidateButtons = value
            ScheduleWork(value, true)
        end)
    Settings.CreateCheckbox(category, consolidate)
    layout:AddInitializer(CreateSettingsButtonInitializer("Keep on minimap","Choose launchers",Exclusions,
        "Checked launchers stay on the map when consolidation is on. Buttons hidden by their addon stay hidden.",false))
end

-- Blizzard's stock handler pings only inside the inscribed circle.
-- Add the missing plain-left-click corner area, without replacing the native handler.
local function CornerPing(map, button)
    if button ~= "LeftButton" or InCombatLockdown() or IsModifierKeyDown() then return end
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

local function Install()
    hooksecurefunc(MinimapCluster, "UpdateMinimapConfig", RecoverShape)
    hooksecurefunc(MinimapCluster, "SetEditModeScale", ScheduleGeometry)
    Minimap:HookScript("OnSizeChanged", ScheduleGeometry)
    Minimap:HookScript("OnShow", RecoverShape)
    Minimap:HookScript("OnMouseUp", CornerPing)
    WorldMapFrame:HookScript("OnHide", RecoverShape)
    nativeIgnore = compartment.ignoreInLayout
    nativeInsets = { MinimapCluster:GetClampRectInsets() }
    hooksecurefunc(MinimapCluster, "UpdateClampOffsets", function(cluster)
        nativeInsets = { cluster:GetClampRectInsets() }
        ScheduleGeometry()
    end)
    RememberAnchor()
    hooksecurefunc(MinimapCluster, "SetHeaderUnderneath", function()
        RememberAnchor()
        ScheduleGeometry()
    end)
    hooksecurefunc(MinimapCluster, "OnSystemPositionChange", ScheduleGeometry)
    hooksecurefunc(MinimapCluster, "ApplySystemAnchor", ScheduleGeometry)
    WatchControl(MinimapCluster.DielFrame)
    WatchControl(GameTimeFrame)
    WatchControl(MinimapCluster.Tracking and MinimapCluster.Tracking.Button)
    WatchControl(MinimapCluster.ZoneTextButton)
    WatchControl(MinimapCluster.IndicatorFrame)
    WatchControl(Minimap.ZoomIn)
    WatchControl(Minimap.ZoomOut)
    WatchControl(MinimapBackdrop.ExternalEventURLButton)
    WatchControl(ExpansionLandingPageMinimapButton)
    WatchControl(TimeManagerClockButton)
    local function DisplayChanged()
        if not updating then ScheduleGeometry() end
    end
    compartment:HookScript("OnEnable", DisplayChanged)
    compartment:HookScript("OnDisable", DisplayChanged)
    compartment:HookScript("OnShow", DisplayChanged)
    compartment:HookScript("OnHide", DisplayChanged)
    hooksecurefunc(compartment, "UpdateDisplay", DisplayChanged)
    events:RegisterEvent("UI_SCALE_CHANGED")
    events:RegisterEvent("DISPLAY_SIZE_CHANGED")
    events:RegisterEvent("ADDON_LOADED")
    events:RegisterEvent("PLAYER_ENTERING_WORLD")
    ScheduleWork(true, true, true)
    UI.initialized.Minimap = true
end

-- Establish the square before other addons position their launchers.
if CanLayout() then
    UI.Try("Minimap", "initial shape", function()
        ApplyMask()
        ApplyGeometry()
    end)
end
events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function(self, event)
    if event == "PLAYER_LOGIN" then
        self:UnregisterEvent(event)
        UI.Try("Minimap", "login", Install)
    elseif event == "ADDON_LOADED" then
        -- A load-on-demand addon may have added a launcher.
        ScheduleWork(true)
    elseif event == "UI_SCALE_CHANGED" or event == "DISPLAY_SIZE_CHANGED" then
        ScheduleGeometry()
    elseif event == "PLAYER_ENTERING_WORLD" then
        ready = true
        ScheduleWork(true, true, true)
    elseif event == "PLAYER_REGEN_ENABLED" then
        self:UnregisterEvent(event)
        ScheduleWork()
    end
end)
