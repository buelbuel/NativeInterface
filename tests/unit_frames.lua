-- Lua-only regression tests of the addon, using Forever FrameXML field names.
local addon = arg[1] or 'NativeSquareUnitFrames/NativeSquareUnitFrames.lua'
local selected = assert(arg[2], 'pass a case: small_frames, indicators, classification, native_portrait_alpha, lifecycle')
local unpack = table.unpack or unpack
local frames, timers = {}, {}
local locked = false
local writes = 0
local methods = {}
local function write()
    assert(not locked, 'UI layout write during combat lockdown')
    writes = writes + 1
end
local function region(name, parent, width, height, atlas)
    return setmetatable({name=name, parent=parent, width=width, height=height, atlas=atlas,
        points={}, masks={}, alpha=1, shown=true, scripts={}, events={}, hooks={}, textures={}}, {__index=methods})
end
function methods:GetParent() return self.parent end
function methods:GetAtlas() return self.atlas end
function methods:IsShown() return self.shown end
function methods:Show() write(); self.shown=true end
function methods:Hide() write(); self.shown=false end
function methods:SetShown(shown) if shown then self:Show() else self:Hide() end end
function methods:GetAlpha() return self.alpha end
function methods:SetAlpha(a) write(); self.alpha=a end
function methods:GetWidth() return self.width end
function methods:GetHeight() return self.height end
function methods:SetWidth(w) write(); self.width=w end
function methods:SetHeight(h) write(); self.height=h end
function methods:SetSize(w,h) self:SetWidth(w); self:SetHeight(h) end
function methods:SetColorTexture(...) write(); self.color={...} end
function methods:SetVertexColor(...) self:SetColorTexture(...) end
function methods:SetTexture(...) write(); self.texture={...} end
function methods:SetDrawLayer(...) write(); self.layer={...} end
function methods:CreateMaskTexture() write(); return region('mask', self) end
function methods:CreateTexture()
    write()
    local tex = region('texture', self)
    self.textures[#self.textures+1]=tex
    return tex
end
function methods:AddMaskTexture(mask) write(); self.masks[mask]=true end
function methods:RemoveMaskTexture(mask) write(); assert(self.masks[mask]); self.masks[mask]=nil end
function methods:GetNumPoints() return #self.points end
function methods:GetPoint(i) return unpack(self.points[i or 1]) end
function methods:SetPoint(p, r, rp, x, y)
    write()
    for i, old in ipairs(self.points) do
        if old[1] == p then self.points[i]={p,r,rp,x,y}; return end
    end
    self.points[#self.points+1]={p,r,rp,x,y}
end
function methods:ClearAllPoints() write(); self.points={} end
function methods:SetScript(name, fn) self.scripts[name]=fn end
function methods:HookScript(name, fn) self.hooks[name]=fn end
function methods:RegisterEvent(name) self.events[name]=true end
function methods:UnregisterEvent(name) self.events[name]=nil end
function methods:RegisterUnitEvent(name) self:RegisterEvent(name) end
function CreateFrame(kind)
    assert(kind == 'Frame', 'addon must not create unit buttons or status bars')
    local frame = region(kind)
    frames[#frames+1] = frame
    return frame
end
function InCombatLockdown() return locked end
function issecretvalue() return false end
function hooksecurefunc(a, b, c)
    local owner, key, callback
    if type(a) == 'string' then owner, key, callback = _G, a, b else owner, key, callback = a, b, c end
    local original = assert(owner[key])
    owner[key] = function(...) original(...); callback(...) end
end
C_Timer = {After=function(delay, callback) assert(delay == 0); timers[#timers+1]=callback end}
local function drain()
    local scheduled = timers
    timers = {}
    for _, fn in ipairs(scheduled) do fn() end
    assert(#timers == 0, 'unexpected repeated scheduling')
end
local function event(name, ...)
    for _, frame in ipairs(frames) do
        if frame.events[name] then frame.scripts.OnEvent(frame, name, ...) end
    end
end
local function child(parent, key, w, h, atlas, relative)
    local result = region(key, parent, w, h, atlas)
    parent[key] = result
    result:SetPoint('TOPLEFT', relative or parent, 'TOPLEFT', 1, -1)
    return result
end
local function large(name, player)
    local f = region(name, nil, 232, 100)
    local prefix = player and 'Player' or 'Target'
    local container = child(f, prefix..'FrameContainer')
    local content = child(f, prefix..'FrameContent')
    local main = child(content, prefix..'FrameContentMain')
    local context = child(content, prefix..'FrameContentContextual')
    local portrait = child(container, player and 'PlayerPortrait' or 'Portrait', 60, 60)
    child(container, 'FrameTexture', 232, 100, 'UI-HUD-UnitFrame-'..prefix..'-PortraitOn')
    local bars = child(main, 'HealthBarsContainer', 124, 15)
    child(bars, 'HealthBar', 124, 20)
    local powerParent = player and child(main, 'ManaBarArea') or main
    child(powerParent, 'ManaBar', 124, 10)
    child(main, 'LevelBackgroundCircle', 21, 21)
    child(main, 'LevelText', 16, 10, nil, main.LevelBackgroundCircle)
    if player then
        child(container, 'VehicleFrameTexture').shown=false
        child(container, 'AlternatePowerFrameTexture')
        child(container, 'FrameFlash')
        child(main, 'StatusTexture')
        child(main, 'PvpBackgroundIcon', 21, 21)
        child(child(main, 'HitIndicator'), 'HitText')
        local rest = child(context, 'PlayerRestLoop', 232, 100)
        child(rest, 'RestTexture', 30, 30)
        rest:SetPoint('BOTTOMRIGHT', context, 'BOTTOMRIGHT', 0, 0)
        child(context, 'ReadyCheck', 40, 40, nil, portrait)
        child(context, 'PlayerPortraitCornerIcon')
        child(context, 'AttackIcon', 20, 20)
        child(context, 'RoleIcon', 12, 12)
        child(context, 'GroupIndicator', 60, 16)
        child(context, 'PvpTimerText', 22, 10, nil, main.PvpBackgroundIcon)
        f.state, f.unit = 'player', 'player'
    else
        child(container, 'Flash')
        child(container, 'BossPortraitFrameTexture', 70, 70).shown=false
        child(main, 'ReputationColor', 135, 20)
        child(context, 'NumericalThreat', 40, 20, nil, main.ReputationColor)
        child(context, 'HighLevelTexture', 15, 15, nil, main.LevelBackgroundCircle)
        child(context, 'RaidTargetIcon', 26, 26, nil, portrait)
        child(context, 'QuestIcon', 20, 20, nil, portrait)
        child(context, 'BossIcon', 20, 20, nil, portrait)
        child(context, 'PvpBackgroundIcon', 22, 22)
        child(context, 'PingIconFrame', 24, 24)
        f.CheckClassification = function(self, atlas, bossAtlas)
            container.FrameTexture.atlas=atlas
            container.BossPortraitFrameTexture.atlas=bossAtlas
            container.BossPortraitFrameTexture.shown=bossAtlas ~= nil
        end
    end
    child(context, 'LeaderIcon', 16, 16)
    child(context, 'GuideIcon', 16, 16)
    return f, container, main, context
end
local p, pc, pm, px = large('PlayerFrame', true)
local t, tc, tm, tx = large('TargetFrame')
local f, fc, fm, fx = large('FocusFrame')
PlayerFrame, TargetFrame, FocusFrame = p, t, f
PlayerLevelText = pm.LevelText
local SMALL_ATLAS = 'UI-HUD-UnitFrame-TargetofTarget-PortraitOn'
local function small(name)
    local frame = region(name, nil, 120, 49)
    child(frame, 'Portrait', 37, 37)
    child(frame, 'FrameTexture', 120, 49, SMALL_ATLAS)
    child(frame, 'Name', 77, 12, nil, frame.Portrait)
    child(frame, 'HealthBar', 75, 11, nil, frame.Portrait)
    child(frame, 'ManaBar', 78, 7, nil, frame.HealthBar)
    return frame
end
PetFrame=small('PetFrame')
PetFrame.unit='pet'
PetPortrait, PetFrameTexture, PetName = PetFrame.Portrait, PetFrame.FrameTexture, PetFrame.Name
PetFrameHealthBar, PetFrameManaBar = PetFrame.HealthBar, PetFrame.ManaBar
PetFrameFlash=child(PetFrame, 'Flash')
PetAttackModeTexture=child(PetFrame, 'Attack')
PetHitIndicator=child(PetFrame, 'Hit')
t.totFrame=small('TargetFrameToT')
f.totFrame=small('FocusFrameToT')
function PlayerFrame_UpdateArt() end
local function load()
    dofile(addon)
    event('PLAYER_LOGIN')
    drain()
end
local function clipped(tex) return next(tex.masks) ~= nil end
local cases = {}
function cases.small_frames()
    local originalPetBarPoint=PetFrameHealthBar.points[1]
    local originalToTBarPoint=t.totFrame.HealthBar.points[1]
    load()
    assert(not PetPortrait:IsShown(), 'pet portrait is still visible')
    assert(not t.totFrame.Portrait:IsShown() and not f.totFrame.Portrait:IsShown(), 'target-of-target portrait is still visible')
    assert(clipped(PetFrameTexture) and clipped(PetFrameFlash) and clipped(PetAttackModeTexture), 'pet artwork or status overlay not clipped')
    assert(clipped(t.totFrame.FrameTexture) and clipped(f.totFrame.FrameTexture))
    assert(PetHitIndicator.points[1][2] == PetFrameHealthBar, 'pet combat feedback left over the portrait')
    assert(PetFrameHealthBar.points[1]==originalPetBarPoint and t.totFrame.HealthBar.points[1]==originalToTBarPoint, 'compact layout moved the native bars')
end
function cases.indicators()
    local loop = px.PlayerRestLoop
    local original = loop.points[2]
    local timer = px.PvpTimerText
    load()
    assert(loop.points[2]==original, 'addon moved the full-size rest animation container')
    assert(loop.RestTexture.points[1][2]==pm.HealthBarsContainer, 'animated texture not anchored to the bars')
    assert(px.ReadyCheck.points[1][2]~=pc.PlayerPortrait and timer.points[1][3]=='BOTTOM')
    assert(tx.RaidTargetIcon.points[1][2]~=tc.Portrait and tx.QuestIcon.points[1][2]~=tc.Portrait)
    assert(tx.HighLevelTexture.points[1][2]==tm.LevelBackgroundCircle, 'skull and level badge separated')
end
function cases.classification()
    load()
    local function cap() return tc.textures[2].color end
    local ordinary=cap()
    t:CheckClassification('UI-HUD-UnitFrame-Target-PortraitOn', 'UI-HUD-UnitFrame-Target-PortraitOn-Boss-Gold')
    drain()
    local elite=cap()
    assert(elite[1]~=ordinary[1], 'elite classification disappeared with dragon art')
    t:CheckClassification('UI-HUD-UnitFrame-Target-Rare-PortraitOn', 'UI-HUD-UnitFrame-Target-PortraitOn-Boss-Rare-Silver-Winged')
    drain()
    assert(cap()[3]>elite[3], 'rare classification must retain silver treatment')
    assert(tc.BossPortraitFrameTexture.alpha==0 and clipped(tc.Flash))
end
function cases.native_portrait_alpha()
    load()
    local portrait=tc.Portrait
    portrait:SetAlpha(1) -- TargetFrame:OnEvent and UpdateAuras write portrait alpha.
    assert(not portrait:IsShown(), 'native portrait alpha update exposed the portrait')
end
function cases.lifecycle()
    local nativeRest=px.PlayerRestLoop.RestTexture.points[1]
    load()
    writes=0
    event('EDIT_MODE_LAYOUTS_UPDATED')
    drain()
    assert(writes==0, 'unchanged Edit Mode refresh rewrote regions')
    locked=true
    p.state='vehicle'
    PetFrame.unit='player'
    PlayerFrame_UpdateArt(p)
    drain()
    assert(not pc.PlayerPortrait:IsShown() and not PetPortrait:IsShown())
    locked=false
    event('PLAYER_REGEN_ENABLED')
    drain()
    assert(pc.PlayerPortrait:IsShown() and PetPortrait:IsShown() and not clipped(PetFrameTexture))
    local actual=px.PlayerRestLoop.RestTexture.points[1]
    for i=1,5 do assert(actual[i]==nativeRest[i], 'vehicle layout did not restore native rest anchor') end
    p.state='player'
    PetFrame.unit='pet'
    PlayerFrame_UpdateArt(p)
    PlayerFrame_UpdateArt(p)
    assert(#timers==1)
    drain()
    assert(not pc.PlayerPortrait:IsShown() and not PetPortrait:IsShown())
end
assert(cases[selected], 'unknown test: '..selected)()
print('PASS '..selected)