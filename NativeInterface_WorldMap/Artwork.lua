local _, module = ...
local min,max,ceil = math.min,math.max,math.ceil
local active, layers = {}, {}
local world, height, now, waiting
local WIDTH = 4096
local generation = 0

-- Terrain sits just above exploration and at the back of the next level.
-- Keep every other piece of scenery down on the canvas.
local draws = {"BACKGROUND","BACKGROUND","BORDER","ARTWORK","OVERLAY","BACKGROUND"}
local sublevels = {-5,-4,nil,nil,-2,-8}
local function Layout(view)
    local canvas = WorldMapFrame:GetCanvas()
    if not world then
        world = CreateFrame("Frame",nil,canvas)
        world:EnableMouse(false)
        for level=1,6 do
            local layer = CreateFrame("Frame",nil,world)
            layer:SetAllPoints(world)
            layers[level] = {frame=layer,pool=CreateTexturePool(layer,draws[level])}
        end
    end
    world:Show()
    local s = view.sheet
    local cw,ch = canvas:GetSize()
    local level = canvas:GetFrameLevel()
    if view.artSheet~=s or view.cw~=cw or view.ch~=ch or world:GetFrameLevel()~=level then
        world:SetFrameLevel(level)
        for i=1,5 do layers[i].frame:SetFrameLevel(level) end
        height = WIDTH*s.w*ch/(s.h*cw)
        world:SetSize(WIDTH,height)
        world:SetScale(cw/(WIDTH*s.w))
        world:ClearAllPoints()
        world:SetPoint("TOPLEFT",canvas,"TOPLEFT",-s.x*WIDTH,s.y*height)
        view.artSheet,view.cw,view.ch = s,cw,ch
    end
    -- Read Forever's ordering without modifying the manager or any pin.
    local levels = WorldMapFrame:GetPinFrameLevelsManager()
    local terrainLevel = levels:GetValidFrameLevel("PIN_FRAME_LEVEL_MAP_EXPLORATION") + 1
    local terrain = layers[6].frame
    if terrain:GetFrameLevel()~=terrainLevel then terrain:SetFrameLevel(terrainLevel) end
end

local function Place(region,x,y,w,h)
    region:ClearAllPoints()
    region:SetPoint("TOPLEFT",world,"TOPLEFT",x*WIDTH,-y*height)
    region:SetSize(w*WIDTH,h*height)
end

local path = "Interface\\AddOns\\NativeInterface_WorldMap\\Masks\\"

local function Fade(value, low, high)
    local t = Saturate((value-low)/(high-low))
    return t*t*(3-2*t)
end

local function Padded(n)
    local size = 1
    while size<n do size=size*2 end
    return size
end

-- Cache placements only. Edge files of exploration overlays are padded
-- to powers of two, unlike the fixed-size base layer.
local function AddTiles(s, files, x,y,w,h, overlay)
    local art = s.art
    local tw,th = art.tileWidth,art.tileHeight
    local sx,sy = s.w/art.layerWidth,s.h/art.layerHeight
    local columns = ceil(w/tw)
    for index,file in ipairs(files) do
        local dx,dy = (index-1)%columns*tw,math.floor((index-1)/columns)*th
        local width,height = min(w-dx,tw),min(h-dy,th)
        if file>0 and width>0 and height>0 then
            s.tiles[#s.tiles+1] = {
                x=s.x+(x+dx)*sx, y=s.y+(y+dy)*sy, w=width*sx, h=height*sy,
                u=width/(overlay and Padded(width) or tw), v=height/(overlay and Padded(height) or th),
                file=file, level=overlay and 4 or s.kind, priority=s.priority,
            }
        end
    end
end

local function Prepare(view,s)
    local files = C_Map.GetMapArtLayerTextures(s.id,1)
    if not files or not files[1] then
        view.retry = now+.5
        return
    end
    s.tiles = {}
    AddTiles(s,files,0,0,s.art.layerWidth,s.art.layerHeight)
    if s.kind == 3 then
        local seen = {}
        for _,piece in ipairs(C_MapExplorationInfo.GetExploredMapTextures(s.id) or {}) do
            local x,y,w,h = piece.offsetX,piece.offsetY,piece.textureWidth,piece.textureHeight
            seen[table.concat({w,h,x,y},":")] = true
            if not piece.isShownByMouseOver then AddTiles(s,piece.fileDataIDs,x,y,w,h,true) end
        end
        for key,ids in pairs(module.MapReveal[C_Map.GetMapArtID(s.id)] or {}) do
            if not seen[key] then
                local w,h,x,y = strsplit(":",key)
                local pieces = {}
                for id in ids:gmatch("%d+") do pieces[#pieces+1] = tonumber(id) end
                AddTiles(s,pieces,tonumber(x),tonumber(y),tonumber(w),tonumber(h),true)
            end
        end
    end
end

-- Keep mask UVs fixed. Stretching a cropped mask over the viewport
-- changes the apparent territory as the camera moves.
local function Mask(s,level)
    if not s.maskName then return end
    s.masks = s.masks or {}
    if not s.masks[level] then
        local mask = NativeInterface.Smooth(layers[level].frame:CreateMaskTexture())
        local name = s.maskName
        if level==3 and type(name)=="number" then name=name.."Base" end
        mask:SetTexture(path..name..".tga","CLAMPTOBLACKADDITIVE","CLAMPTOBLACKADDITIVE")
        s.masks[level] = mask
        s.maskHeight=nil
    end
    if s.maskHeight~=height then
        for _,mask in pairs(s.masks) do Place(mask,s.x,s.y,s.w,s.h) end
        s.maskHeight=height
    end
    return s.masks[level]
end

local function Release(key,entry)
    local texture = entry.texture
    if entry.mask then texture:RemoveMaskTexture(entry.mask) end
    texture:SetTexture(nil)
    entry.pool:Release(texture)
    active[key] = nil
end

local function Draw(view,file,level,x,y,w,h,alpha,tile,sheet)
    local key = tile or file
    local entry = active[key]
    if not entry then
        if level==6 and not C_UIFileAsset.IsKnownFile(file) then return end
        local pool = layers[level].pool
        local tex,new = pool:Acquire()
        if new then NativeInterface.Smooth(tex) end
        tex:SetDrawLayer(draws[level],sublevels[level] or tile.priority)
        if not tex:SetTexture(file,nil,nil,"TRILINEAR") then
            pool:Release(tex)
            view.retry = now+.5
            return
        end
        Place(tex,x,y,w,h)
        tex:SetTexCoord(0,tile and tile.u or 1,0,tile and tile.v or 1)
        local mask = sheet and Mask(sheet,level)
        if mask then tex:AddMaskTexture(mask) end
        tex:SetAlpha(0)
        tex:Show()
        entry = {texture=tex,mask=mask,pool=pool,start=now,height=height}
        active[key] = entry
    end
    if entry.height~=height then
        Place(entry.texture,x,y,w,h)
        if entry.mask then Mask(sheet,level) end
        entry.height=height
    end
    entry.generation = generation
    local tex = entry.texture
    if not entry.ready then
        -- The client can resolve art IDs to another file. Pooled textures
        -- are cleared on release, so wait on the current binding itself.
        if tex:IsObjectLoaded() and (not entry.mask or entry.mask:IsObjectLoaded()) then
            entry.ready = now
        else
            if now-entry.start<2 then waiting=true end
            view.retry = now+.5
            return
        end
    end
    local blend = level==1 and 1 or min(1,(now-entry.ready)/.10)
    if blend<1 then waiting = true end
    tex:SetAlpha(alpha*blend)
end

function module.ClearArt(view)
    if world then world:Hide() end
    view.artSheet=nil
    for key,entry in pairs(active) do Release(key,entry) end
    for _,s in ipairs(module.ordered) do
        s.tiles = nil
    end
end

function module.Paint(view,terrain)
    Layout(view)
    generation,now,waiting = generation+1,GetTime(),false
    view.retry = nil
    local pad = .14/view.zoom
    for _,s in ipairs(module.ordered) do
        if module.Visible(view,s,pad) then
            local density = view.zoom*s.w*1000/s.art.layerWidth
            local alpha
            if s.kind==1 then alpha=1
            elseif s.kind==2 then alpha=Fade(view.zoom,1.25,2.1)
            elseif s.kind==3 then alpha=Fade(view.zoom,3,4.6)*Fade(density,.07,.21)
            else alpha=Fade(density,.38,.84) end
            local preload = s.kind==2 or (s.kind==3 and view.zoom>2.7 and density>.06)
                or (s.kind==5 and density>.28)
            if alpha>0 or preload then
                if not s.tiles then Prepare(view,s) end
                if s.tiles then
                    for _,tile in ipairs(s.tiles) do
                        if module.Visible(view,tile,pad) then
                            Draw(view,tile.file,tile.level,tile.x,tile.y,tile.w,tile.h,alpha,tile,s)
                        end
                    end
                end
            end
        end
    end
    if terrain then
        for _,grid in ipairs(module.grids) do
            module.DrawTerrain(view,grid,Draw)
        end
    end
    for key,entry in pairs(active) do
        if entry.generation~=generation then Release(key,entry) end
    end
    return waiting
end

-- Read the same grid and texture binding used by Draw, only on /ni terrain.
function NativeInterface.ReportTerrain()
    if InCombatLockdown() or not world or not world:IsVisible() or not WorldMapFrame.ScrollContainer:IsMouseOver() then
        print("NativeInterface | Outside combat, point at the zoomed map and run /ni terrain.")
        return
    end
    local id = WorldMapFrame:GetMapID()
    local x,y = WorldMapFrame:GetNormalizedCursorPosition()
    if hasanysecretvalues(id,x,y) or not x or not y or not module.sheets[id] then return end
    local s = module.sheets[id]
    local u,v = s.x+x*s.w,s.y+y*s.h
    local location = ("NativeInterface %s | map %d (%.1f, %.1f)"):format(NativeInterface.version,id,x*100,y*100)
    for _,grid in ipairs(module.grids) do
        local col,row = math.floor((u-grid.x)/grid.w),math.floor((v-grid.y)/grid.h)
        if col>=0 and col<64 and row>=0 and row<64 then
            local file = grid.files[col*64+row]
            if file then
                local entry = active[file]
                local state = C_UIFileAsset.IsKnownFile(file) and "inactive" or "unknown file"
                if entry then
                    local tex = entry.texture
                    local alpha = tex:GetAlpha()
                    state = tex:IsObjectLoaded() and "loaded" or "loading"
                    if not issecretvalue(alpha) then state = state..(", alpha %.2f"):format(alpha) end
                end
                print(location, "tile", col, row, "file", file, state, "level", layers[6].frame:GetFrameLevel())
                return
            end
        end
    end
    print(location, "no terrain tile in the grid")
end
