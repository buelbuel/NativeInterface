local _, module = ...
local UI = NativeInterface
local db = UI.Register("WorldMap")
if not db then return end
if type(db.zoom) ~= "boolean" then db.zoom = false end
if type(db.terrain) ~= "boolean" then db.terrain = true end

local view = {}
local NONE = MAP_CANVAS_MOUSE_WHEEL_ZOOM_BEHAVIOR_NONE
local scroll, Wake, suspended
local driver = CreateFrame("Frame")
local function Available()
    return scroll and not suspended and not InCombatLockdown() and not scroll:IsForbidden()
        and not scroll:IsProtected() and not scroll.Child:IsProtected()
end

local function Stop()
    view.target,view.anchor,view.dragged = nil,nil,nil
end

-- Keep GetCanvasZoomPercent in range for native nudging and provider
-- fades. Extend only beyond the stock endpoints, using their art layer.
local endpoint = {}
local function Range(levels,scale)
    if levels[1]==endpoint then table.remove(levels,1) end
    if levels[#levels]==endpoint then levels[#levels]=nil end
    if not scale then return end
    local index
    if scale<levels[1].scale then index=1
    elseif scale>levels[#levels].scale then index=#levels+1 end
    if index then
        endpoint.scale=scale
        endpoint.layerIndex=levels[math.min(index,#levels)].layerIndex
        table.insert(levels,index,endpoint)
    end
end

local function Restore()
    if view.levels then Range(view.levels) end
    if view.levels and view.levels==scroll.zoomLevels then
        scroll.baseScale = view.fit
        scroll:CalculateScrollExtents()
    end
    view.levels=nil
    if view.mode and scroll.mouseWheelZoomMode==NONE then
        scroll:SetMouseWheelZoomMode(view.mode)
    end
    view.mode=nil
end

local function Close()
    Stop()
    if view.sheet then
        module.ClearArt(view)
        view.sheet=nil
    end
    driver:SetScript("OnUpdate",nil)
    if view.mode and Available() then Restore() end
end

local function Extents(self)
    local s=view.sheet
    if s and Available() and not hasanysecretvalues(self.mapID) and self.mapID==s.id and self.zoomLevels==view.levels then
        Range(view.levels,self:GetCanvasScale())
        module.Extents(self,s)
    end
end

local function Enable(s)
    if not view.mode then
        view.mode=scroll.mouseWheelZoomMode
        scroll:SetMouseWheelZoomMode(NONE)
    end
    if scroll.zoomLevels~=view.levels then
        if view.levels then Range(view.levels) end
        view.levels,view.fit=scroll.zoomLevels,scroll.baseScale
        -- CanPan compares against baseScale after CreateZoomLevels.
        -- At zone fit the surrounding continent is still draggable.
        scroll.baseScale=math.min(view.fit,view.base*s.w/scroll.Child:GetWidth())
        scroll:CalculateScrollExtents()
    end
end

local function SelectMap()
    local a = view.anchor
    local u,v = view.x,view.y
    if a then u,v=a.u,a.v end
    Stop()
    local s = module.Destination(view,u,v)
    if s==view.sheet then return end
    if s.kind==5 then
        -- A city has its own canvas fit. Never project outdoor coordinates
        -- or terrain onto the local map, even during a wheel transition.
        Close()
        C_Map.OpenWorldMap(s.id)
        Wake()
        return
    end
    -- WORLD_MAP_OPEN lets Blizzard select the map and rebuild providers.
    -- Reproject only after confirming the requested native selection.
    C_Map.OpenWorldMap(s.id)
    local selected = WorldMapFrame:GetMapID()
    if hasanysecretvalues(selected,scroll.mapID) or selected~=s.id
        or scroll.mapID~=s.id or not scroll:IsVisible() or InCombatLockdown() then return end
    view.sheet=s
    Enable(s)
    module.Apply(scroll,s,view.sx,u,v,a and a.dx or 0,a and a.dy or 0)
    return true
end

local function Wheel(self,delta)
    if not Available() or not db.zoom or not view.mode or not view.sheet or hasanysecretvalues(self.mapID) or self.mapID~=view.sheet.id
        or self.mouseWheelZoomMode~=NONE or self:IsPanning() or delta==0 then return end
    if module.Read(view,self,view.sheet)~=nil then module.Wheel(view,self,delta); Wake() end
end

local function Update(self,elapsed)
    if not Available() or not self:IsVisible() then Stop(); return end
    local id = WorldMapFrame:GetMapID()
    if not db.zoom or hasanysecretvalues(id,self.mapID) or not id or self.mapID~=id or not self:HasZoomLevels()
        or self:IsProtected() or self.Child:IsProtected() or not module.LoadMaps() then Close(); return end
    local s = module.sheets[id]
    -- Blizzard selects the displayable player map on show. Leave city
    -- sheets and local submaps outside the outdoor set entirely native.
    if not s or s.kind==5 then Close(); return end
    local oldSheet,width,height = view.sheet,view.width,view.height
    local zoom,x,y = view.zoom,view.x,view.y
    local changed = module.Read(view,self,s)
    if changed==nil then Close(); return end
    local resized = s==oldSheet and (width~=view.width or height~=view.height)
    if s~=oldSheet or resized or self:IsGamepadZooming() then Stop() end
    Enable(s)
    if resized then
        module.Apply(self,s,view.base*zoom,x,y,0,0)
    elseif self:IsPanning() then
        if changed then view.dragged=true end
    elseif view.target then
        module.Step(view,self,elapsed)
    elseif view.anchor or (view.dragged and not changed) then
        changed = SelectMap() or changed
    end
    if not view.sheet or hasanysecretvalues(self.mapID) or self.mapID~=view.sheet.id then return end
    if resized or view.anchor or s~=view.sheet then
        changed = module.Read(view,self,view.sheet) or changed
    end
    if changed or view.dirty or (view.retry and GetTime()>=view.retry) then
        view.dirty = module.Paint(view,db.terrain)
        if changed then view.attempts = 0 end
        if view.retry and not view.dirty and (view.attempts or 0)<4 then
            view.attempts = (view.attempts or 0)+1
            C_Timer.After(.5, Wake)
        end
    end
end

-- Run only during actual motion, a pending redraw or a short tile fade.
local function Tick(self, elapsed)
    self:SetScript("OnUpdate",nil)
    if not UI.Try("WorldMap","navigation",function() Update(scroll,elapsed) end) then
        Close()
        return
    end
    if view.sheet and Available() and (view.target or view.anchor or view.dirty
        or (view.dragged and not scroll:IsPanning())) then Wake() end
end

Wake = function()
    if db.zoom and Available() and scroll:IsVisible() then driver:SetScript("OnUpdate",Tick) end
end

local function Suspend()
    Stop()
    driver:SetScript("OnUpdate",nil)
    if not Available() then return end
    local active = view.sheet and not hasanysecretvalues(scroll.mapID) and scroll.mapID==view.sheet.id
    Close()
    if active and scroll:IsVisible() and scroll:HasZoomLevels() then
        local scale=Clamp(scroll:GetCanvasScale(),scroll:GetScaleForMinZoom(),scroll:GetScaleForMaxZoom())
        scroll:InstantPanAndZoom(scale,scroll:GetCurrentScrollX(),scroll:GetCurrentScrollY(),true)
        WorldMapFrame:OnCanvasPanChanged()
    end
end

local hooked
local function Configure()
    if not Available() then return end
    if not db.zoom then
        if view.mode then Suspend() end
        return
    end
    if not hooked then
        hooksecurefunc(scroll,"CalculateScrollExtents",Extents)
        -- A native map change need not change pan or scale.
        hooksecurefunc(WorldMapFrame,"OnMapChanged",function()
            Stop()
            Wake()
        end)
        hooksecurefunc(WorldMapFrame,"OnCanvasPanChanged",Wake)
        hooksecurefunc(WorldMapFrame,"OnCanvasScaleChanged",Wake)
        scroll:HookScript("OnShow",Wake)
        scroll:HookScript("OnMouseWheel",Wheel)
        scroll:HookScript("OnMouseDown",Stop)
        scroll:HookScript("OnMouseUp",Wake)
        scroll:HookScript("OnHide",Close)
        hooked=true
    end
    view.dirty=true
    Wake()
end

UI.settings.WorldMap = function(category)
    local function Checkbox(key, title, tip)
        local setting = UI.Option("WorldMap", key, category, "NativeInterface_WorldMap_"..key,
            Settings.VarType.Boolean, title, key=="terrain", function() return db[key] end, function(value)
                db[key] = value
                Configure()
            end)
        return Settings.CreateCheckbox(category, setting, tip)
    end
    local zoom = Checkbox("zoom", "Continuous Zoom", "Experimental. Pan and zoom across outdoor maps. Wheel zoom pauses during combat. Disable and reload for native navigation.")
    local terrain = Checkbox("terrain", "High-Resolution Terrain", "Fade in minimap terrain at close range. Requires Continuous Zoom.")
    terrain:SetParentInitializer(zoom, function() return db.zoom end)
end

local function Install()
    scroll=WorldMapFrame.ScrollContainer
    Configure()
    UI.initialized.WorldMap=true
end

driver:RegisterEvent("PLAYER_LOGIN")
driver:RegisterEvent("PLAYER_REGEN_ENABLED")
driver:RegisterEvent("PLAYER_REGEN_DISABLED")
driver:SetScript("OnEvent",function(self,event)
    suspended = event=="PLAYER_REGEN_DISABLED" or InCombatLockdown()
    if suspended then
        -- Hide only our scenery. Defer scroll changes until regen.
        Close()
        return
    end
    if UI.initialized.WorldMap then
        -- Close deferred restoring the wheel and zoom limits during combat.
        -- Even a visible map may now have a different native scroll state.
        -- Release the old state before Configure reads the current canvas.
        if view.mode then Close() end
        Configure()
        return
    end
    UI.Try("WorldMap","installation",Install)
end)
