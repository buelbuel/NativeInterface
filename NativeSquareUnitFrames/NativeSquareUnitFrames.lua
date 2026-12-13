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
            if not record.mask then
                local parent = texture:GetParent()
                local mask = parent:CreateMaskTexture(nil, "ARTWORK")
                mask:SetTexture(WHITE, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
                local frame = record.frame
                if record.player then
                    mask:SetPoint("TOPLEFT", record.power, "LEFT", 0, 100)
                    mask:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 24, -24)
                else
                    mask:SetPoint("TOPRIGHT", record.power, "RIGHT", 0, 100)
                    mask:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", -24, -24)
                end
                record.mask = mask
            end
            state = {mask=record.mask, applied=false}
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
local function FinishEdge(record, container, short, style)
    local side=record.player and "LEFT" or "RIGHT"
    local sign=record.player and -1 or 1
    if not record.edge then
        record.edge={}
        for i=1,3 do
            local t=container:CreateTexture(nil,"ARTWORK",nil,2)
            t:SetWidth(i==2 and 2 or 1)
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
    if record.shortEdge~=short then
        for i,t in ipairs(record.edge) do
            local x=(i-1)*-sign + sign*2 + (short and 4 or 0)
            local top = record.compact and (record.bars:GetHeight()+11) or (record.bars:GetHeight()+21)
            local lower = short and record.bars or record.power
            t:ClearAllPoints()
            t:SetPoint("BOTTOM"..side,lower,"BOTTOM"..side,x,-2)
            t:SetPoint("TOP"..side,lower,"TOP"..side,x,short and 21 or top)
        end
        record.shortEdge=short
    end
    for _,t in ipairs(record.edge) do if not t:IsShown() then t:Show() end end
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
    local manaArea = main and (player and main.ManaBarArea or main)
    local power = manaArea and manaArea.ManaBar
    local portrait = c and (player and c.PlayerPortrait or c.Portrait)
    local art = c and c.FrameTexture
    if not (c and bars and power and portrait and art) then return end
    local record = records[frame]
    -- Leave vehicle and unfamiliar layouts alone instead of assuming the same cut.
    local atlas = PublicAtlas(art)
    local short = atlas == "UI-HUD-UnitFrame-Target-MinusMob-PortraitOn"
    local ordinary
    if player then
        ordinary = atlas == "UI-HUD-UnitFrame-Player-PortraitOn" and frame.state ~= "vehicle"
            and not (c.VehicleFrameTexture and c.VehicleFrameTexture:IsShown())
    else
        ordinary = short or atlas == "UI-HUD-UnitFrame-Target-PortraitOn" or atlas == "UI-HUD-UnitFrame-Target-Rare-PortraitOn"
    end
    if not ordinary then Restore(record); return end
    if not record then
        record = {frame=frame, bars=bars, power=power, player=player, hidden={}, masks={}, positions={}}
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
    HidePortrait(record, portrait)
    local style
    if not player then
        local dragon = c.BossPortraitFrameTexture
        if dragon and dragon:IsShown() then style = CLASS_EDGE[PublicAtlas(dragon)] end
    end
    FinishEdge(record,c,short,style)
    PlaceIndicators(record,main,context)
end

local function ApplySmall(frame, pet)
    if not frame then return end
    local art = pet and PetFrameTexture or frame.FrameTexture
    local bars = pet and PetFrameHealthBar or frame.HealthBar
    local power = pet and PetFrameManaBar or frame.ManaBar
    if not (art and bars and power and frame.Portrait) then return end
    local record = records[frame]
    if PublicAtlas(art) ~= "UI-HUD-UnitFrame-TargetofTarget-PortraitOn" or (pet and PlayerFrame and PlayerFrame.state == "vehicle") then
        Restore(record)
        return
    end
    if not record then
        record = {frame=frame, bars=bars, power=power, player=true, compact=true, hidden={}, masks={}, positions={}}
        records[frame] = record
    end
    HidePortrait(record, frame.Portrait)
    SetClipped(record, art, true)
    if pet then
        SetClipped(record, PetFrameFlash, true)
        SetClipped(record, PetAttackModeTexture, true)
        Move(record, PetHitIndicator, "BOTTOM", bars, "TOP", 0, 15)
    end
    FinishEdge(record, frame, false)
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
