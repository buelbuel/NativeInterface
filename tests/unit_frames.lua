-- Lua-only regression tests of the addon, using Forever FrameXML field names.
local addon = arg[1] or 'NativeSquareUnitFrames/NativeSquareUnitFrames.lua'
local selected = assert(arg[2], 'pass a case: endcaps, clipping, badge, small_frames, indicators, classification, native_portrait_alpha, lifecycle')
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
function methods:GetTextureFileID() return self.file end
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
function methods:SetSnapToPixelGrid(value) write(); self.snap=value end
function methods:SetTexelSnappingBias(value) write(); self.bias=value end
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
local BASE_FILE, BASE_2X, BRONZE_FILE, BRONZE_2X = 4631591, 4642466, 8036204, 8036209
local function centeredArt(tex, w, h, file, y)
    tex:SetSize(w,h)
    tex:ClearAllPoints()
    tex:SetPoint('CENTER',tex.parent,'CENTER',0,y or 0)
    tex.file=file
    return tex
end
local function large(name, player)
    local f = region(name, nil, 232, 100)
    local prefix = player and 'Player' or 'Target'
    local container = child(f, prefix..'FrameContainer',232,100)
    local content = child(f, prefix..'FrameContent',232,100)
    local main = child(content, prefix..'FrameContentMain',232,100)
    for _,layer in ipairs({container,content,main}) do
        layer:SetPoint('TOPLEFT',layer.parent,'TOPLEFT',0,0)
    end
    local context = child(content, prefix..'FrameContentContextual')
    local portrait = child(container, player and 'PlayerPortrait' or 'Portrait', 60, 60)
    centeredArt(child(container, 'FrameTexture', nil, nil, 'UI-HUD-UnitFrame-'..prefix..'-PortraitOn'),
        player and 198 or 192, player and 71 or 67, BASE_FILE)
    local bars = child(main, 'HealthBarsContainer', player and 124 or 126, 15)
    if player then
        bars:SetPoint('TOPLEFT',main,'TOPLEFT',87,-46)
    else
        bars:ClearAllPoints()
        bars:SetPoint('BOTTOMRIGHT',container,'LEFT',147,-9)
    end
    child(bars, 'HealthBar', bars.width, 20)
    local powerParent = player and child(main, 'ManaBarArea',232,100) or main
    local power=child(powerParent, 'ManaBar', player and 124 or 134, 10)
    power:ClearAllPoints()
    if player then power:SetPoint('TOPLEFT',main,'TOPLEFT',87,-61)
    else power:SetPoint('TOPRIGHT',bars,'BOTTOMRIGHT',4,-1) end
    local badge=child(main, 'LevelBackgroundCircle', 39, 39)
    local level=child(main, 'LevelText', 16, 10, nil, badge)
    level:ClearAllPoints()
    level:SetPoint('CENTER',badge,'CENTER',0,-0.5)
    if player then
        child(container, 'VehicleFrameTexture').shown=false
        centeredArt(child(container, 'AlternatePowerFrameTexture', nil, nil,
            'UI-HUD-UnitFrame-Player-PortraitOn-ClassResource'),198,74,BASE_FILE,-1.5).shown=false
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
        child(main, 'ReputationColor', 135, 18):ClearAllPoints()
        main.ReputationColor:SetPoint('TOPRIGHT',main,'TOPRIGHT',-82,-26)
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
    centeredArt(child(frame, 'FrameTexture', nil, nil, SMALL_ATLAS),120,49,BASE_FILE)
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
-- A small rectangle solver for the native and addon anchor forms used here.
local function isSide(p, side) return p:find(side,1,true) ~= nil end
local function fraction(p, near, far)
    if isSide(p,near) then return 0 end
    if isSide(p,far) then return 1 end
    return 0.5
end
local function axis(widget, xy)
    local near,far,size,offset = 'LEFT','RIGHT',widget.width,4
    if xy=='y' then near,far,size,offset = 'BOTTOM','TOP',widget.height,5 end
    local k, coord
    for _,p in ipairs(widget.points) do
        local low,high=axis(p[2],xy)
        local at=fraction(p[3],near,far)
        local here=fraction(p[1],near,far)
        local dest=low+(high-low)*at+p[offset]
        if k and k~=here then size=(dest-coord)/(here-k) end
        k,coord=here,dest
    end
    local low = k and coord-k*size or 0
    return low,low+size
end
local function assertCap(owner, art, left, cut, top, bottom)
    local outer, highlight, inner = unpack(owner.textures)
    local origin=axis(art,'x')
    local _, ceiling=axis(art,'y')
    local seam=origin+cut
    for i,strip in ipairs({outer, highlight, inner}) do
        local lo, hi=axis(strip,'y')
        assert(lo==ceiling-bottom and hi==ceiling-top, owner.name..': cap protrudes beyond its atlas rails')
        lo,hi=axis(strip,'x')
        local widths={0,1,3,4}
        local near,far=widths[i],widths[i+1]
        assert(lo==seam+(left and near or -far) and hi==seam+(left and far or -near),
            owner.name..': bevel bands must abut and mirror from the cut')
    end
end
function cases.endcaps()
    local playerArt=centeredArt(pc.FrameTexture,198,71,BRONZE_FILE)
    local targetArt=centeredArt(tc.FrameTexture,194,68,BRONZE_FILE)
    load()
    assertCap(pc,playerArt,true,68,12.5,58)
    assertCap(tc,targetArt,false,128,9,54.5)
    local classArt=centeredArt(pc.AlternatePowerFrameTexture,198,74,BRONZE_2X,-1.5)
    pc.FrameTexture:Hide()
    classArt:Show()
    PlayerFrame_UpdateArt(p)
    drain()
    assertCap(pc,classArt,true,68,12.5,69)
    for _,layer in ipairs({classArt,pc.FrameFlash,pm.StatusTexture}) do
        assert(axis(assert(next(layer.masks)),'x')==axis(classArt,'x')+68)
    end
    centeredArt(tc.FrameTexture,192,67,BASE_2X)
    t:CheckClassification('UI-HUD-UnitFrame-Target-Rare-PortraitOn')
    drain()
    assertCap(tc,targetArt,false,126,23,55.5)
end
function cases.clipping()
    local art=centeredArt(tc.FrameTexture,194,68,BRONZE_FILE)
    load()
    local function checkCut(x)
        for _,layer in ipairs({art,tc.Flash,tm.ReputationColor}) do
            local mask=assert(next(layer.masks), layer.name..' leaks into the portrait')
            local _,right=axis(mask,'x')
            assert(right==axis(art,'x')+x, layer.name..' is not clipped at the bevel')
        end
    end
    checkCut(128)
    centeredArt(art,163,57,BRONZE_FILE)
    t:CheckClassification('UI-HUD-UnitFrame-Target-MinusMob-PortraitOn')
    drain()
    checkCut(108)
    assertCap(tc,art,false,108,8,46)
    t:CheckClassification('unknown')
    drain()
    assert(not clipped(art) and not clipped(tm.ReputationColor) and tc.Portrait:IsShown())
end
function cases.badge()
    load()
    for _,sample in ipairs({{pc,pm,true},{tc,tm,false},{fc,fm,false}}) do
        local side,main,left=unpack(sample)
        local cap=side.textures[1]
        local cx1,cx2=axis(cap,'x')
        local cy1,cy2=axis(cap,'y')
        local badge=main.LevelBackgroundCircle
        local x1,x2=axis(badge,'x')
        local y1,y2=axis(badge,'y')
        assert(left and x2==cx1+6 or not left and x1==cx2-6, 'opaque rim must overlap the bevel past the atlas padding')
        assert(y1+y2==cy1+cy2, 'level badge must be centered on the bevel')
        assert(main.LevelText.points[1][2]==badge and main.LevelText.points[1][5]==-0.5,
            'native level text must follow with its original offset')
    end
    assert(tx.HighLevelTexture.points[1][2]==tm.LevelBackgroundCircle, 'native skull left behind')
end
function cases.small_frames()
    local originalPetBarPoint=PetFrameHealthBar.points[1]
    local originalToTBarPoint=t.totFrame.HealthBar.points[1]
    PetFrameTexture.file=BRONZE_FILE
    load()
    assertCap(PetFrame,PetFrameTexture,true,44,5,38)
    assertCap(t.totFrame,t.totFrame.FrameTexture,true,46,16,36)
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