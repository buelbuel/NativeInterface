local _, module = ...
local floor, min, max = math.floor, math.min, math.max
local TILE = 1600 / 3 -- yards per ADT
local PREFETCH, FADE_START, FADE_END = 1.65, 2.05, 2.85

-- World X points north, Y west. The WDT origin is the corner of tile 32,32.
-- Reject inset, rotated or mixed-world projections instead of fitting the art.
function module.Project(mapID)
    local world, nw = C_Map.GetWorldPosFromMapPos(mapID, CreateVector2D(0, 0))
    local other, se = C_Map.GetWorldPosFromMapPos(mapID, CreateVector2D(1, 1))
    if hasanysecretvalues(world, nw, other, se) then return end
    if not nw or not se or world ~= other or not module.tiles[world] then return end
    local north, west = nw:GetXY()
    local south, east = se:GetXY()
    if hasanysecretvalues(north, west, south, east) then return end
    if not (north > south and west > east) then return end
    local function Matches(x, y)
        local id, pos = C_Map.GetWorldPosFromMapPos(mapID, CreateVector2D(x, y))
        if hasanysecretvalues(id, pos) or id ~= world or not pos then return false end
        local n, w = pos:GetXY()
        if hasanysecretvalues(n, w) then return false end
        return math.abs(n - Lerp(north, south, y)) < .1 and math.abs(w - Lerp(west, east, x)) < .1
    end
    if not (Matches(1, 0) and Matches(0, 1) and Matches(.5, .5)) then return end
    return {
        world = world, files = module.tiles[world], left = 32 - west / TILE, top = 32 - north / TILE,
        width = (west - east) / TILE, height = (north - south) / TILE,
    }
end

-- A single grid for the whole terrain instance. Its origin is the
-- northwest corner of ADT 0,0, which need not be inside the map.
function module.Grid(sheet)
    local p = module.Project(sheet.id)
    if not p then return end
    local w, h = sheet.w / p.width, sheet.h / p.height
    return {world=p.world, files=p.files, w=w, h=h, x=sheet.x-p.left*w, y=sheet.y-p.top*h}
end

function module.DrawTerrain(view, grid, draw)
    -- Relative to a 4,000-yard zone at fit. The fade is independent of
    -- which zone is under the viewport, including over water.
    local zoom = grid.w * view.zoom * 4000 / TILE
    if zoom < PREFETCH then return end
    local a = Saturate((zoom - FADE_START) / (FADE_END - FADE_START))
    a = a * a * (3 - 2 * a)
    local x1 = max(0, floor((view.left-grid.x)/grid.w)-1)
    local x2 = min(63, floor((view.right-grid.x)/grid.w)+1)
    local y1 = max(0, floor((view.top-grid.y)/grid.h)-1)
    local y2 = min(63, floor((view.bottom-grid.y)/grid.h)+1)
    for x=x1,x2 do
        for y=y1,y2 do
            local file = grid.files[x*64+y]
            if file then
                draw(view, file, 6, grid.x+x*grid.w, grid.y+y*grid.h, grid.w, grid.h, a)
            end
        end
    end
    return a
end
