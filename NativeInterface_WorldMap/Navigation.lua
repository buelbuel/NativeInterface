local _, module = ...
local sheets, ordered, grids = {}, {}, {}
module.sheets, module.ordered, module.grids = sheets, ordered, grids

-- Artwork placement is normalized to the dimensions of Azeroth (947).
local function Add(id, kind, mask)
    local info = C_Map.GetMapInfo(id)
    if not info or C_Map.GetMapGroupID(id) then return end
    local layers = C_Map.GetMapArtLayers(id)
    local art = layers and layers[1]
    if not art or art.layerWidth <= 0 or art.layerHeight <= 0 then return end
    local l,r,t,b = 0,1,0,1
    if id ~= 947 then
        l,r,t,b = C_Map.GetMapRectOnMap(id,947)
        if hasanysecretvalues(l,r,t,b) or not l or not (r>l and b>t and l<1 and r>0 and t<1 and b>0) then return end
    end
    local sheet = {id=id, parent=info.parentMapID, kind=kind, x=l, y=t, w=r-l, h=b-t, art=art, maskName=mask}
    -- Assign overlapping sheets different draw priorities so recycling
    -- a texture cannot change which artwork wins along a border.
    local used = {}
    for _,other in ipairs(ordered) do
        if kind==other.kind and other.x<r and other.x+other.w>l and other.y<b and other.y+other.h>t then
            used[other.priority] = true
        end
    end
    sheet.priority = -8
    while used[sheet.priority] and sheet.priority<7 do sheet.priority=sheet.priority+1 end
    sheets[id], ordered[#ordered+1] = sheet, sheet
    if kind == 2 then
        local grid = module.Grid(sheet)
        if grid then grids[#grids+1] = grid end
    end
end

function module.LoadMaps()
    if sheets[947] then return true end
    Add(947,1)
    if not sheets[947] then return false end
    Add(1414,2,"Edge")
    Add(1415,2,"Edge")
    for id=1411,1452 do
        if id ~= 1414 and id ~= 1415 then Add(id,3,id) end
    end
    Add(2482,3,2482)
    Add(2521,3,"Edge")
    Add(2548,3,2548)
    Add(2652,3,2652)
    for id=1453,1458 do Add(id,5,"City") end
    return true
end

function module.Visible(view, sheet, pad)
    return sheet.x < view.right+pad and sheet.x+sheet.w > view.left-pad
        and sheet.y < view.bottom+pad and sheet.y+sheet.h > view.top-pad
end

-- Read the viewport from the same scroll child that owns the pins.
-- Only artwork culling and wheel interpolation use Azeroth coordinates.
function module.Read(view,scroll,s)
    local w,h = scroll:GetSize()
    local cw,ch = scroll.Child:GetSize()
    local scale = scroll:GetCanvasScale()
    local x,y = scroll:GetNormalizedHorizontalScroll(),scroll:GetNormalizedVerticalScroll()
    if hasanysecretvalues(x,y,scale,w,h,cw,ch) or w<=0 or h<=0 or cw<=0 or ch<=0 or scale<=0 then return end
    local sx,sy = cw*scale/s.w,ch*scale/s.h
    local u,v = s.x+x*s.w,s.y+y*s.h
    local changed = s~=view.sheet or w~=view.width or h~=view.height or sx~=view.sx
        or sy~=view.sy or u~=view.x or v~=view.y
    view.sheet,view.width,view.height = s,w,h
    view.sx,view.sy,view.x,view.y = sx,sy,u,v
    local art = sheets[947].art
    view.base = math.min(w,h*art.layerWidth/art.layerHeight)
    view.zoom = sx/view.base
    view.left,view.top = u-w/(2*sx),v-h/(2*sy)
    view.right,view.bottom = u+w/(2*sx),v+h/(2*sy)
    return changed
end

-- Keep Blizzard's drag, inertia and scroll calculations. Extend only
-- their bounds to the world rectangle in the selected map's units.
function module.Extents(scroll,s)
    local scale = scroll:GetCanvasScale()
    local dx = math.min(.5,scroll:GetWidth()*s.w/(2*scroll.Child:GetWidth()*scale))
    local dy = math.min(.5,scroll:GetHeight()*s.h/(2*scroll.Child:GetHeight()*scale))
    scroll.scrollXExtentsMin,scroll.scrollXExtentsMax = (dx-s.x)/s.w,(1-dx-s.x)/s.w
    scroll.scrollYExtentsMin,scroll.scrollYExtentsMax = (dy-s.y)/s.h,(1-dy-s.y)/s.h
end

function module.Apply(scroll,s,width,u,v,dx,dy)
    local scale = width*s.w/scroll.Child:GetWidth()
    local x = (u-s.x)/s.w - dx/(scale*scroll.Child:GetWidth())
    local y = (v-s.y)/s.h - dy/(scale*scroll.Child:GetHeight())
    local oldX,oldY = scroll:GetCurrentScrollX(),scroll:GetCurrentScrollY()
    scroll:InstantPanAndZoom(scale,x,y,true)
    -- InstantPanAndZoom dispatches scale only. The regular drag path
    -- already sends both notifications as needed.
    if oldX~=scroll:GetCurrentScrollX() or oldY~=scroll:GetCurrentScrollY() then
        scroll:GetMap():OnCanvasPanChanged()
    end
end

function module.Wheel(view,scroll,delta)
    local x,y = scroll:GetCursorPosition()
    local left,top = scroll:GetLeft(),scroll:GetTop()
    if hasanysecretvalues(x,y,left,top) or not left or not top then return end
    local dx = x-left-view.width/2
    local dy = top-y-view.height/2
    view.anchor = {u=view.x+dx/view.sx,v=view.y+dy/view.sy,dx=dx,dy=dy}
    view.target = Clamp((view.target or view.zoom)*1.22^delta,1,160)
end

function module.Step(view,scroll,elapsed)
    local ratio = view.target/view.zoom
    local done = math.abs(ratio-1)<.0003
    local zoom = done and view.target or view.zoom*ratio^(1-math.exp(-24*elapsed))
    local a = view.anchor
    module.Apply(scroll,view.sheet,view.base*zoom,a.u,a.v,a.dx,a.dy)
    if done then view.target=nil end
end

local function Contains(s,u,v)
    return s and u>=s.x and u<=s.x+s.w and v>=s.y and v<=s.y+s.h
end

local function Hit(s,u,v)
    if not Contains(s,u,v) then return end
    local info = C_Map.GetMapInfoAtPosition(s.id,(u-s.x)/s.w,(v-s.y)/s.h)
    for i=1,4 do
        if not info or info.mapID==s.id then return end
        local child = sheets[info.mapID]
        if Contains(child,u,v) then return child end
        info = C_Map.GetMapInfo(info.parentMapID)
    end
end

-- The map ID follows settled input. Use separate entry and exit scales
-- so reversing a wheel step near a border doesn't churn providers.
function module.Destination(view,u,v)
    local current,world = view.sheet,sheets[947]
    if view.zoom < (current==world and 1.85 or 1.45) then return world end
    local land = Hit(world,u,v)
    if not land then
        for _,id in ipairs({1414,1415}) do
            if Hit(sheets[id],u,v) then land=sheets[id]; break end
        end
    end
    if not land and Contains(current,u,v) then land=current end
    if not land then return world end
    local continent = land
    for i=1,4 do
        if not continent or continent.kind<=2 then break end
        continent = sheets[continent.parent]
    end
    if not continent or continent.kind~=2 then return current end
    local zone = Hit(continent,u,v) or land
    if zone.kind==2 and current.kind>=3 and Contains(current,u,v) then zone=current end
    -- A world hit can already identify a city even when the continent
    -- reports its outdoor parent. Use Blizzard's hierarchy at wider scales.
    local city = zone.kind==5 and zone or land.kind==5 and land or Hit(zone,u,v)
    if city and city.kind==5 and view.zoom*city.w>=.88 then return city end
    if zone.kind==5 then zone=sheets[zone.parent] or continent end
    if zone.kind~=3 or view.zoom*zone.w < (current.kind>=3 and .68 or .88) then return continent end
    return zone
end
