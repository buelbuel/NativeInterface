-- Forever: keep native unit frames and indicators; remove only portrait art.
local events = CreateFrame("Frame")
local records = setmetatable({}, {__mode="k"})
local hooked = setmetatable({}, {__mode="k"})
local globalHooks = {}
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
            local mask = parent:CreateMaskTexture(nil, "ARTWORK")
            mask:SetTexture(WHITE, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
            local frame, bars = record.frame, record.bars
            if record.player then
                mask:SetPoint("TOPLEFT", bars, "LEFT", 0, 100)
                mask:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 24, -24)
            else
                mask:SetPoint("TOPRIGHT", bars, "RIGHT", 0, 100)
                mask:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", -24, -24)
            end
            state = {mask=mask, applied=false}
            record.masks[texture] = state
        end
        if not state.applied then
            texture:AddMaskTexture(state.mask)
            state.applied = true
        end
    elseif state and state.applied then
        texture:RemoveMaskTexture(state.mask)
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
local EDGE = {{0.20,0.12,0.06},{0.73,0.55,0.32},{0.34,0.23,0.12}}
local function FinishEdge(record, container, short)
    local side=record.player and "LEFT" or "RIGHT"
    local direction=record.player and 1 or -1
    if not record.edge then
        record.edge={}
        for i,color in ipairs(EDGE) do
            local t=container:CreateTexture(nil,"BACKGROUND",nil,4)
            t:SetColorTexture(color[1],color[2],color[3],1)
            t:SetWidth(1)
            record.edge[i]=t
        end
    end
    if record.shortEdge~=short then
        for i,t in ipairs(record.edge) do
            local x=(i-2)*direction
            t:ClearAllPoints()
            t:SetPoint("TOP"..side,record.bars,"TOP"..side,x,18)
            t:SetPoint("BOTTOM"..side,record.bars,"BOTTOM"..side,x,short and -2 or -12)
        end
        record.shortEdge=short
    end
    for _,t in ipairs(record.edge) do t:Show() end
end

local function PlaceIndicators(record, main, context)
    local b=record.bars
    local player=record.player
    local side=player and "LEFT" or "RIGHT"
    local facing=player and "RIGHT" or "LEFT"
    local sign=player and -1 or 1
    local badge=main.LevelBackgroundCircle
    local level=player and (_G.PlayerLevelText or main.LevelText) or main.LevelText
    Move(record,badge,facing,b,side,sign*3,0)
    Move(record,level,"CENTER",badge,"CENTER",0,0)
    if not context then return end
    if player then
        -- Rest and combat are mutually exclusive in native PlayerFrame_UpdateStatus.
        Move(record,context.PlayerRestLoop,"BOTTOM",badge,"TOP",0,0)
        Move(record,context.AttackIcon,"BOTTOM",badge,"TOP",0,1)
        local hit=main.HitIndicator and main.HitIndicator.HitText
        Move(record,hit,"BOTTOM"..side,b,"TOP"..side,0,20)
        Move(record,context.ReadyCheck,"BOTTOM",b,"TOP",0,18)
        Move(record,main.PvpBackgroundIcon,"TOP",badge,"BOTTOM",0,-2)
        Move(record,context.PVPIcon,"CENTER",main.PvpBackgroundIcon,"CENTER",0,0)
        Move(record,context.PrestigePortrait,"CENTER",main.PvpBackgroundIcon,"CENTER",0,0)
    else
        Move(record,context.RaidTargetIcon,"BOTTOM",b,"TOP",0,18)
        Move(record,context.BossIcon,"BOTTOM",badge,"TOP",0,1)
        Move(record,context.QuestIcon,"BOTTOM",badge,"TOP",0,1)
        Move(record,context.PvpBackgroundIcon,"TOP",badge,"BOTTOM",0,-2)
        Move(record,context.PvpIcon,"CENTER",context.PvpBackgroundIcon,"CENTER",0,0)
        Move(record,context.PrestigePortrait,"CENTER",context.PvpBackgroundIcon,"CENTER",0,0)
        Move(record,context.PetBattleIcon,"BOTTOM",badge,"TOP",0,1)
        Move(record,context.PingIconFrame,"BOTTOM"..facing,b,"TOP"..side,sign*2,18)
    end
end

local function Restore(record)
    if not record then return end
    RestorePositions(record)
    if record.edge then for _,t in ipairs(record.edge) do t:Hide() end end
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
    if not (c and bars and portrait and art and art.AddMaskTexture and c.CreateMaskTexture) then return end
    local record = records[frame]
    -- Vehicles and unrelated portrait-off layouts retain their own artwork.
    local atlas = art:GetAtlas()
    local ordinary = type(atlas)=="string" and atlas:lower():find("portraiton",1,true) ~= nil
    if player and (frame.unit=="vehicle" or frame.state=="vehicle" or (c.VehicleFrameTexture and c.VehicleFrameTexture:IsShown())) then ordinary=false end
    if not ordinary then Restore(record); return end
    if not record then
        record = {frame=frame, bars=bars, player=player, hidden={}, masks={}, positions={}}
        records[frame] = record
    end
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
        -- Dragon surround belongs to the portrait; native BossIcon/QuestIcon
        -- and the level/skull display remain under Blizzard's control.
        SetHidden(record, c.BossPortraitFrameTexture, true)
    end
    SetHidden(record, portrait, true)
    local short = (not player and atlas:lower():find("minusmob",1,true) ~= nil) or false
    FinishEdge(record,c,short)
    PlaceIndicators(record,main,context)
end

local function Apply()
    pending=false
    if InCombatLockdown() then dirty=true; return end
    dirty=false
    ApplyFrame(PlayerFrame,true)
    ApplyFrame(TargetFrame,false)
    ApplyFrame(FocusFrame,false)
end
local function Queue()
    if InCombatLockdown() then dirty=true; return end
    if not pending then pending=true; C_Timer.After(0,Apply) end
end
local function HookFrame(frame)
    if not frame or hooked[frame] then return end
    hooked[frame]=true
    frame:HookScript("OnShow",Queue)
    if type(frame.CheckClassification)=="function" then hooksecurefunc(frame,"CheckClassification",Queue) end
    if type(frame.UpdateSystemSetting)=="function" then hooksecurefunc(frame,"UpdateSystemSetting",Queue) end
end
local function Install()
    HookFrame(PlayerFrame); HookFrame(TargetFrame); HookFrame(FocusFrame)
    for _,name in ipairs({"PlayerFrame_UpdateArt","PlayerFrame_ToPlayerArt","PlayerFrame_ToVehicleArt"}) do
        if not globalHooks[name] and type(_G[name])=="function" then
            hooksecurefunc(name,Queue); globalHooks[name]=true
        end
    end
end
events:SetScript("OnEvent",function(_,event,unit)
    if event=="UNIT_PORTRAIT_UPDATE" and unit~="player" and unit~="target" and unit~="focus" then return end
    if event=="PLAYER_REGEN_ENABLED" then if dirty then Queue() end; return end
    Install(); Queue()
end)
for _,event in ipairs({"PLAYER_LOGIN","PLAYER_ENTERING_WORLD","PLAYER_TARGET_CHANGED","PLAYER_FOCUS_CHANGED","PLAYER_REGEN_ENABLED","EDIT_MODE_LAYOUTS_UPDATED","UNIT_PORTRAIT_UPDATE"}) do
    events:RegisterEvent(event)
end
