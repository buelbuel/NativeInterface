-- Forever: keep native unit frames and indicators; remove only portrait art.
local events = CreateFrame("Frame")
local records = setmetatable({}, {__mode="k"})
local hooked = setmetatable({}, {__mode="k"})
local playerArtHooked = false
local function PublicAtlas(texture)
    local atlas = texture and texture:GetAtlas()
    if issecretvalue and issecretvalue(atlas) then return end
    return atlas
end
local pending, dirty = false, false
local unpack = unpack or table.unpack
local WHITE = "Interface\\Buttons\\WHITE8X8"

local function SetHidden(record, texture, hide)
    if not texture then return end
    local old = record.hidden[texture]
    if hide then
        if old == nil then record.hidden[texture] = texture:GetAlpha() end
        if texture:GetAlpha() ~= 0 then texture:SetAlpha(0) end
    elseif old ~= nil then
        texture:SetAlpha(old)
        record.hidden[texture] = nil
    end
end

-- A mask preserves the original atlas, geometry, draw layer and animation.
-- Only the bar-side of the atlas is visible; no replacement bars are created.
local function SetClipped(record, texture, clip)
    if not texture then return end
    local state = record.masks[texture]
    if clip then
        if not state then
            local parent = texture:GetParent()
            local shared = record.masksByParent[parent]
            if not shared then
                local mask = parent:CreateMaskTexture(nil, "ARTWORK")
                mask:SetTexture(WHITE, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
                mask:SetSnapToPixelGrid(false)
                mask:SetTexelSnappingBias(0)
                shared = {mask=mask}
                record.masksByParent[parent] = shared
            end
            state = {shared=shared}
            record.masks[texture] = state
        end
        local shared = state.shared
        local mask, art, join = shared.mask, record.art, record.join
        if shared.art~=art or shared.join~=join then
            -- Crop only the portrait side. Leave room on the other three
            -- sides for native glow, flash and overlay textures.
            mask:ClearAllPoints()
            if record.player then
                mask:SetPoint("TOPLEFT", art, "TOPLEFT", join[1], 32)
                mask:SetPoint("BOTTOMRIGHT", art, "BOTTOMRIGHT", 32, -32)
            else
                mask:SetPoint("TOPRIGHT", art, "TOPLEFT", join[1], 32)
                mask:SetPoint("BOTTOMLEFT", art, "BOTTOMLEFT", -32, -32)
            end
            shared.art, shared.join = art, join
        end
        if not state.applied then
            texture:AddMaskTexture(mask)
            state.applied = true
        end
    elseif state and state.applied then
        texture:RemoveMaskTexture(state.shared.mask)
        state.applied = false
    end
end

-- Keep the existing protected unit button and original health/power geometry.
-- Move only the independent artwork/indicator regions; restore native anchors
-- if a vehicle or portrait-off layout takes over.
local function Matches(region, point)
    if region:GetNumPoints() ~= 1 then return false end
    local a,b,c,d,e = region:GetPoint(1)
    return a==point[1] and b==point[2] and c==point[3] and d==point[4] and e==point[5]
end
local function Move(record, region, point, relative, relativePoint, x, y)
    if not region or not region.GetNumPoints or not relative then return end
    local desired = {point,relative,relativePoint,x,y}
    if Matches(region,desired) then return end
    local state = record.positions[region]
    if not state or not Matches(region,state.applied) then
        local original={}
        for i=1,region:GetNumPoints() do original[i]={region:GetPoint(i)} end
        state={original=original}; record.positions[region]=state
    end
    region:ClearAllPoints()
    region:SetPoint(unpack(desired))
    state.applied=desired
end
local function RestorePositions(record)
    for region,state in pairs(record.positions) do
        if Matches(region,state.applied) then
            region:ClearAllPoints()
            for _,p in ipairs(state.original) do region:SetPoint(unpack(p)) end
        end
        record.positions[region]=nil
    end
end

-- The combined native atlas has no border on the side that met the portrait.
-- Add a three-line bronze end cap, matching its dark/light/dark bevel.
local EDGE = {0.20,0.12,0.06,1}
local INNER = {0.34,0.23,0.12,1}
local HIGHLIGHT = {
    bronze={0.63,0.45,0.26,1}, gold={0.88,0.68,0.35,1},
    silver={0.74,0.74,0.75,1}, boss={1.0,0.78,0.40,1},
}
local CLASS_EDGE = {
    ["UI-HUD-UnitFrame-Target-PortraitOn-Boss-Gold"] = "gold",
    ["UI-HUD-UnitFrame-Target-PortraitOn-Boss-Gold-Winged"] = "boss",
    ["UI-HUD-UnitFrame-Target-PortraitOn-Boss-Rare-Silver-Winged"] = "silver",
}
local PLAYER = "UI-HUD-UnitFrame-Player-PortraitOn"
local CLASS = PLAYER .. "-ClassResource"
local TARGET = "UI-HUD-UnitFrame-Target-PortraitOn"
local RARE = "UI-HUD-UnitFrame-Target-Rare-PortraitOn"
local MINUS = "UI-HUD-UnitFrame-Target-MinusMob-PortraitOn"
local SMALL = "UI-HUD-UnitFrame-TargetofTarget-PortraitOn"

-- UIUnitFrame atlas members for Forever 1.60.1 (71346): cut column, top
-- rail and bottom rail, measured from the member's top-left in UI units.
-- The bronze C60 and default HUD sheets are not the same drawing, and the
-- C60 minus-mob member on the 1x sheet is smaller than its 2x counterpart.
local bronzePlayer, bronzeClass, bronzeSmall = {68,12.5,58}, {68,12.5,69}, {44,5,38}
local bronzeLarge2x = {128,8.5,54.5}
local defaultPlayer, defaultClass, defaultSmall = {70,25.5,58}, {73,25.5,69}, {46,16,36}
local defaultTarget, defaultTarget2x = {126,22.5,55}, {126,23,55.5}
local JOINS = {
    [8036204] = {[PLAYER]=bronzePlayer, [CLASS]=bronzeClass, [TARGET]={128,9,54.5},
        [MINUS]={108,8,46}, [SMALL]=bronzeSmall},
    [8036209] = {[PLAYER]=bronzePlayer, [CLASS]=bronzeClass, [TARGET]=bronzeLarge2x,
        [MINUS]=bronzeLarge2x, [SMALL]=bronzeSmall},
    [4631591] = {[PLAYER]=defaultPlayer, [CLASS]=defaultClass, [TARGET]=defaultTarget,
        [RARE]=defaultTarget, [MINUS]={126,22.5,47}, [SMALL]=defaultSmall},
    [4642466] = {[PLAYER]=defaultPlayer, [CLASS]=defaultClass, [TARGET]=defaultTarget2x,
        [RARE]=defaultTarget2x, [MINUS]={126,22.5,46.5}, [SMALL]=defaultSmall},
}
local function GetJoin(art, atlas)
    if not atlas then return end
    local file = art:GetTextureFileID()
    if issecretvalue and issecretvalue(file) then return end
    local sheet = JOINS[file]
    if not sheet then
        local info = C_Texture and C_Texture.GetAtlasInfo(atlas)
        sheet = info and JOINS[info.file]
    end
    return sheet and sheet[atlas]
end

local function FinishEdge(record, container, art, join, style)
    local side=record.player and "LEFT" or "RIGHT"
    local inward=record.player and 1 or -1
    if not record.edge then
        record.edge={}
        for i=1,3 do
            local t=container:CreateTexture(nil,"ARTWORK",nil,2)
            t:SetWidth(i==2 and 2 or 1)
            t:SetSnapToPixelGrid(false)
            t:SetTexelSnappingBias(0)
            record.edge[i]=t
        end
        record.edge[1]:SetColorTexture(unpack(EDGE))
        record.edge[3]:SetColorTexture(unpack(INNER))
    end
    style = style or "bronze"
    if record.edgeStyle ~= style then
        record.edge[2]:SetColorTexture(unpack(HIGHLIGHT[style]))
        record.edgeStyle = style
    end
    if record.art~=art or record.join~=join then
        local cut,top,bottom=unpack(join)
        local offset=0
        for _,t in ipairs(record.edge) do
            local x=cut+inward*offset
            t:ClearAllPoints()
            t:SetPoint("TOP"..side,art,"TOPLEFT",x,-top)
            t:SetPoint("BOTTOM"..side,art,"TOPLEFT",x,-bottom)
            offset=offset+t:GetWidth()
        end
        record.art,record.join=art,join
    end
    for _,t in ipairs(record.edge) do if not t:IsShown() then t:Show() end end
end

local function PlaceIndicators(record, main, context)
    local b=record.bars
    local player=record.player
    local side=player and "LEFT" or "RIGHT"
    local facing=player and "RIGHT" or "LEFT"
    local inward=player and 1 or -1
    local badge=main.LevelBackgroundCircle
    -- Camelot's text already follows the badge. SmallCircle's opaque rim
    -- starts ~5 UI units in; overlap 6 so its rim, not just its padding, joins.
    Move(record,badge,facing,record.edge[1],side,inward*6,0)
    if not context then return end
    if player then
        -- Move the flipbook texture, not its full-size animation container.
        local rest=context.PlayerRestLoop and context.PlayerRestLoop.RestTexture
        Move(record,rest,"BOTTOMLEFT",b,"TOPLEFT",0,22)
        Move(record,context.AttackIcon,"BOTTOMLEFT",b,"TOPLEFT",4,22)
        local hit=main.HitIndicator and main.HitIndicator.HitText
        Move(record,hit,"BOTTOM",b,"TOP",0,54)
        Move(record,context.ReadyCheck,"BOTTOMLEFT",b,"TOPRIGHT",2,23)
        Move(record,context.LeaderIcon,"BOTTOMLEFT",b,"TOPLEFT",32,21)
        Move(record,context.GuideIcon,"BOTTOMLEFT",b,"TOPLEFT",32,21)
        Move(record,context.GroupIndicator,"BOTTOMRIGHT",b,"TOPRIGHT",0,21)
        Move(record,context.RoleIcon,"TOPLEFT",b,"TOPRIGHT",5,19)
        Move(record,main.PvpBackgroundIcon,"TOP",badge,"BOTTOM",0,-2)
        Move(record,context.PvpTimerText,"TOP",main.PvpBackgroundIcon,"BOTTOM",0,-1)
        Move(record,context.PVPIcon,"CENTER",main.PvpBackgroundIcon,"CENTER",0,0)
        Move(record,context.PrestigePortrait,"CENTER",main.PvpBackgroundIcon,"CENTER",0,0)
    else
        Move(record,context.HighLevelTexture,"CENTER",badge,"CENTER",0,0)
        Move(record,context.RaidTargetIcon,"BOTTOMRIGHT",b,"TOPRIGHT",-40,22)
        Move(record,context.BossIcon,"BOTTOM",badge,"TOP",0,1)
        Move(record,context.QuestIcon,"BOTTOM",badge,"TOP",0,1)
        Move(record,context.LeaderIcon,"BOTTOMLEFT",b,"TOPLEFT",0,21)
        Move(record,context.GuideIcon,"BOTTOMLEFT",b,"TOPLEFT",0,21)
        Move(record,context.NumericalThreat,"BOTTOM",b,"TOPLEFT",31,22)
        Move(record,context.PvpBackgroundIcon,"TOP",badge,"BOTTOM",0,-2)
        Move(record,context.PvpIcon,"CENTER",context.PvpBackgroundIcon,"CENTER",0,0)
        Move(record,context.PrestigePortrait,"CENTER",context.PvpBackgroundIcon,"CENTER",0,0)
        Move(record,context.PetBattleIcon,"BOTTOM",badge,"TOP",0,1)
        Move(record,context.PingIconFrame,"BOTTOMRIGHT",b,"TOPRIGHT",0,22)
    end
end

-- TargetFrame writes portrait alpha during aura and target changes. Visibility is
-- independent of those fades and leaves Blizzard's native alpha untouched.
local function HidePortrait(record, portrait)
    if portrait:IsShown() then
        portrait:Hide()
        record.portrait = portrait
    end
end

local function Restore(record)
    if not record then return end
    if record.portrait then
        record.portrait:Show()
        record.portrait = nil
    end
    RestorePositions(record)
    if record.edge then for _,t in ipairs(record.edge) do if t:IsShown() then t:Hide() end end end
    for texture in pairs(record.hidden) do SetHidden(record, texture, false) end
    for texture in pairs(record.masks) do SetClipped(record, texture, false) end
end

local function ApplyFrame(frame, player)
    if not frame then return end
    local c = player and frame.PlayerFrameContainer or frame.TargetFrameContainer
    local content = player and frame.PlayerFrameContent or frame.TargetFrameContent
    local main = content and (player and content.PlayerFrameContentMain or content.TargetFrameContentMain)
    local context = content and (player and content.PlayerFrameContentContextual or content.TargetFrameContentContextual)
    local bars = main and main.HealthBarsContainer
    local portrait = c and (player and c.PlayerPortrait or c.Portrait)
    local art = c and c.FrameTexture
    if not (c and bars and portrait and art) then return end
    local record = records[frame]
    -- Leave vehicle and unfamiliar layouts alone instead of assuming the same cut.
    local atlas = PublicAtlas(art)
    local ordinary
    if player then
        ordinary = atlas == PLAYER and frame.state ~= "vehicle"
            and not (c.VehicleFrameTexture and c.VehicleFrameTexture:IsShown())
    else
        ordinary = atlas == MINUS or atlas == TARGET or atlas == RARE
    end
    local edgeArt = art
    if player and c.AlternatePowerFrameTexture and c.AlternatePowerFrameTexture:IsShown() then
        edgeArt = c.AlternatePowerFrameTexture
    end
    local join = ordinary and GetJoin(edgeArt, PublicAtlas(edgeArt))
    if not join then Restore(record); return end
    if not record then
        record = {bars=bars, player=player, hidden={}, masks={}, masksByParent={}, positions={}}
        records[frame] = record
    end
    local style
    if not player then
        local dragon = c.BossPortraitFrameTexture
        if dragon and dragon:IsShown() then style = CLASS_EDGE[PublicAtlas(dragon)] end
    end
    FinishEdge(record,c,edgeArt,join,style)
    SetClipped(record, art, true)
    if player then
        SetClipped(record, c.AlternatePowerFrameTexture, true)
        SetClipped(record, c.FrameFlash, true)
        SetClipped(record, main.StatusTexture, true)
        -- Only this corner embellishment is decorative; leave AttackIcon,
        -- PlayerRestLoop, ReadyCheck, PvP, level and all other indicators alone.
        SetHidden(record, context and context.PlayerPortraitCornerIcon, true)
    else
        SetClipped(record, c.Flash, true)
        SetClipped(record, main.ReputationColor, true)
        -- Dragon surround belongs to the portrait; native BossIcon/QuestIcon
        -- and the level/skull display remain under Blizzard's control.
        SetHidden(record, c.BossPortraitFrameTexture, true)
    end
    HidePortrait(record, portrait)
    PlaceIndicators(record,main,context)
end

local function ApplySmall(frame, pet)
    if not frame then return end
    local art = pet and PetFrameTexture or frame.FrameTexture
    local bars = pet and PetFrameHealthBar or frame.HealthBar
    if not (art and bars and frame.Portrait) then return end
    local record = records[frame]
    local atlas = PublicAtlas(art)
    local join = atlas == SMALL and GetJoin(art, atlas)
    if not join or (pet and PlayerFrame and PlayerFrame.state == "vehicle") then
        Restore(record)
        return
    end
    if not record then
        record = {player=true, hidden={}, masks={}, masksByParent={}, positions={}}
        records[frame] = record
    end
    FinishEdge(record, frame, art, join)
    HidePortrait(record, frame.Portrait)
    SetClipped(record, art, true)
    if pet then
        SetClipped(record, PetFrameFlash, true)
        SetClipped(record, PetAttackModeTexture, true)
        Move(record, PetHitIndicator, "BOTTOM", bars, "TOP", 0, 15)
    end
end

local function Apply()
    pending=false
    if InCombatLockdown() then dirty=true; return end
    dirty=false
    ApplyFrame(PlayerFrame,true)
    ApplyFrame(TargetFrame,false)
    ApplyFrame(FocusFrame,false)
    ApplySmall(PetFrame, true)
    ApplySmall(TargetFrame and TargetFrame.totFrame)
    ApplySmall(FocusFrame and FocusFrame.totFrame)
end
local function Queue()
    if InCombatLockdown() then dirty=true; return end
    if not pending then pending=true; C_Timer.After(0,Apply) end
end
local function HookFrame(frame)
    if not frame or hooked[frame] then return end
    hooked[frame]=true
    if type(frame.CheckClassification)=="function" then hooksecurefunc(frame,"CheckClassification",Queue) end
end
local function Install()
    HookFrame(TargetFrame); HookFrame(FocusFrame)
    if not playerArtHooked and type(PlayerFrame_UpdateArt)=="function" then
        hooksecurefunc("PlayerFrame_UpdateArt",Queue)
        playerArtHooked=true
    end
end
events:SetScript("OnEvent",function(_,event)
    if event=="PLAYER_REGEN_ENABLED" then if dirty then Queue() end; return end
    if event=="PLAYER_LOGIN" or event=="PLAYER_ENTERING_WORLD" then Install() end
    Queue()
end)
for _,event in ipairs({"PLAYER_LOGIN","PLAYER_ENTERING_WORLD","PLAYER_REGEN_ENABLED","EDIT_MODE_LAYOUTS_UPDATED"}) do
    events:RegisterEvent(event)
end
