-- Forever's native PLAYER_SWING events, no combat log or inferred target speeds.
local W,H,GAP=190,8,3
local frame=CreateFrame("Frame","NativeSwingTimerFrame",UIParent)
frame:SetSize(W,3*(H+GAP)-GAP); frame:SetClampedToScreen(true); frame:SetMovable(true)
frame:SetPoint("CENTER",UIParent,"CENTER",0,-140); frame:Hide()
local bars={}
local preview=false
local function IsPublicNumber(v) return (not issecretvalue or not issecretvalue(v)) and type(v)=="number" and v>0 and v<120 end
local function MakeBar(label,r,g,b)
    local bar=CreateFrame("StatusBar",nil,frame)
    bar:SetSize(W,H); bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar"); bar:SetStatusBarColor(r,g,b)
    bar:SetMinMaxValues(0,1); bar:SetValue(1)
    local bg=bar:CreateTexture(nil,"BACKGROUND"); bg:SetAllPoints(); bg:SetColorTexture(0.055,0.04,0.025,0.9)
    local border=CreateFrame("Frame",nil,bar,"BackdropTemplate"); border:SetPoint("TOPLEFT",-1,1); border:SetPoint("BOTTOMRIGHT",1,-1)
    border:SetBackdrop({edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1}); border:SetBackdropBorderColor(0.6,0.43,0.22,1)
    bar:Hide(); bar.label=label; return bar
end
local enum=Enum and Enum.PlayerSwingType or {MainHand=0,OffHand=1,Ranged=2}
local order={enum.MainHand,enum.OffHand,enum.Ranged}
bars[order[1]]=MakeBar("Main hand",0.77,0.55,0.26)
bars[order[2]]=MakeBar("Off hand",0.48,0.60,0.72)
bars[order[3]]=MakeBar("Ranged",0.43,0.66,0.32)
local function Layout()
    local n=0
    for _,kind in ipairs(order) do local b=bars[kind]
        if b:IsShown() then b:ClearAllPoints(); b:SetPoint("TOPLEFT",frame,"TOPLEFT",0,-n*(H+GAP)); n=n+1 end
    end
    frame:SetHeight(math.max(H,n*(H+GAP)-GAP)); frame:SetShown(n>0)
end
local function StopAll()
    for _,b in pairs(bars) do b.finish=nil; b:Hide() end
    frame:SetScript("OnUpdate",nil); if not preview then frame:Hide() end
end
local elapsed=0
local function Tick(_,dt)
    elapsed=elapsed+dt; if elapsed<1/30 then return end; elapsed=0
    local now=GetTime(); local changed,active=false,false
    for _,kind in ipairs(order) do local b=bars[kind]
        if b.finish then
            local left=b.finish-now
            if left<=0 then b.finish=nil; if not preview then b:Hide(); changed=true else b:SetValue(1) end
            else b:SetValue(left); active=true end
        end
    end
    if changed then Layout() end
    if not active then frame:SetScript("OnUpdate",nil) end
end
local function Start(duration,kind)
    if (issecretvalue and issecretvalue(kind)) or not IsPublicNumber(duration) then return end
    local bar=bars[kind]; if not bar then return end
    bar.finish=GetTime()+duration; bar:SetMinMaxValues(0,duration); bar:SetValue(duration)
    if not bar:IsShown() then bar:Show(); Layout() end
    if not frame:GetScript("OnUpdate") then elapsed=0; frame:SetScript("OnUpdate",Tick) end
end
local eventFrame=CreateFrame("Frame")
eventFrame:SetScript("OnEvent",function(_,event,...)
    if event=="PLAYER_SWING" then Start(...)
    elseif event=="PLAYER_LOGIN" then
        local db=NativeSwingTimerDB
        if type(db)~="table" then db={}; NativeSwingTimerDB=db end
        if type(db.x)=="number" and type(db.y)=="number" then frame:ClearAllPoints(); frame:SetPoint("CENTER",UIParent,"CENTER",db.x,db.y) end
    elseif not preview then StopAll() end
end)
for _,e in ipairs({"PLAYER_SWING","PLAYER_LOGIN","PLAYER_ENTERING_WORLD","PLAYER_DEAD","PLAYER_REGEN_ENABLED"}) do eventFrame:RegisterEvent(e) end
frame:RegisterForDrag("LeftButton"); frame:EnableMouse(false)
frame:SetScript("OnDragStart",function(self) if preview and not InCombatLockdown() then self:StartMoving() end end)
frame:SetScript("OnDragStop",function(self)
    self:StopMovingOrSizing(); local x,y=self:GetCenter(); local ux,uy=UIParent:GetCenter()
    if x and y and ux and uy then NativeSwingTimerDB=NativeSwingTimerDB or {}; NativeSwingTimerDB.x=x-ux; NativeSwingTimerDB.y=y-uy; self:ClearAllPoints(); self:SetPoint("CENTER",UIParent,"CENTER",x-ux,y-uy) end
end)
SLASH_NATIVESWINGTIMER1="/nst"
SlashCmdList.NATIVESWINGTIMER=function(msg)
    if InCombatLockdown() then print("Native Swing Timer: adjust out of combat."); return end
    if msg=="unlock" then
        preview=true; frame:EnableMouse(true)
        for _,kind in ipairs(order) do local b=bars[kind]; b:SetMinMaxValues(0,1); b:SetValue(0.7); b:Show() end; Layout()
        print("Native Swing Timer: drag the bars, then /nst lock.")
    elseif msg=="lock" then preview=false; frame:EnableMouse(false); StopAll()
    elseif msg=="reset" then NativeSwingTimerDB={}; frame:ClearAllPoints(); frame:SetPoint("CENTER",UIParent,"CENTER",0,-140)
    else print("Native Swing Timer: /nst unlock | lock | reset") end
end
