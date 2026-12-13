-- Lua UI objects only. Pass Blizzard_SwingTimer.lua to exercise the real
-- Forever mixin. Offline runs replay its SetValue/label/range call order.
local H = {}
local names = {"SwingTimerMainHandFrame","SwingTimerOffHandFrame","SwingTimerRangedFrame"}
local function region(kind, parent)
    local f = {kind=kind, parent=parent, shown=true, points={}, scripts={}, hooks={},
        width=180, height=18, alpha=1, value=0, children={}}
    if parent then table.insert(parent.children,f) end
    function f:SetParent(p) self.parent=p end
    function f:GetParent() return self.parent end
    function f:SetShown(v)
        if self.shown==v then return end
        self.shown=v
        if not v and self.OnHide then self:OnHide() end
        local cb=self.hooks[v and "OnShow" or "OnHide"]
        if cb then cb(self) end
    end
    function f:Show() self:SetShown(true) end
    function f:Hide() self:SetShown(false) end
    function f:IsShown() return self.shown end
    function f:SetSize(w,h) self.width,self.height=w,h end
    function f:SetWidth(w) self.width=w end
    function f:SetHeight(h) self.height=h end
    function f:GetWidth() return self.width end
    function f:GetHeight() return self.height end
    function f:SetPoint(...) table.insert(self.points,{...}) end
    function f:ClearAllPoints() self.points={};self.all=nil end
    function f:SetAllPoints(p) self.all=p end
    function f:SetReverseFill(v) self.reverse=v end
    function f:SetValue(v) self.value=v end
    function f:GetValue() return self.value end
    function f:SetText(s) self.text=s end
    function f:GetText() return self.text end
    function f:SetFormattedText(...) self:SetText(string.format(...)) end
    function f:SetAlpha(a) self.alpha=a end
    function f:GetAlpha() return self.alpha end
    function f:SetAtlas(a) self.atlas=a end
    function f:SetColorTexture(...) self.color={...}; self.atlas=nil end
    function f:SetTextColor(...) self.color={...} end
    function f:SetStatusBarTexture(a) self.fill=self.fill or region("Texture",self); self.fill:SetAtlas(a) end
    function f:GetStatusBarTexture() return self.fill end
    function f:CreateTexture() return region("Texture",self) end
    function f:CreateFontString() return region("FontString",self) end
    function f:SetScript(k,v) self.scripts[k]=v end
    function f:HookScript(k,v) self.hooks[k]=v end
    function f:RegisterEvent(k) H.events[k]=self end
    function f:UnregisterEvent(k) H.events[k]=nil end
    for _,m in ipairs({"SetRolesets","SetClampedToScreen","SetSnapToPixelGrid","SetTexelSnappingBias",
        "SetJustifyH","SetWordWrap","SetShadowColor","SetShadowOffset","SetMinMaxValues","SetStatusBarColor"}) do
        f[m]=function() end
    end
    return f
end

function H.Reset()
    H.events,H.timers,H.callbacks,H.settings,H.frames,H.lanes={},{},{},{},{},{}
    H.combat,H.clock,H.enabled,H.speeds=false,0,true,{2,3,4}
    for _,name in ipairs(names) do _G[name]=nil end
    UIParent=region("Frame")
    NativeSwingTimerDB=nil
    function issecretvalue(v) return type(v)=="table" and v.restricted==true end
    function InCombatLockdown() return H.combat end
    function GetTime() return H.clock end
    function UnitAttackSpeed() return H.speeds[1],H.speeds[2],H.speeds[3] end
    function UnitAffectingCombat() return H.combat end
    Enum={PlayerSwingType={MainHand=0,OffHand=1,Ranged=2},EditModeSwingTimerVisibility={Always=0,InCombat=1,Hidden=2}}
    CVarCallbackRegistry={SetCVarCachable=function() end,GetCVarValueBool=function() return H.enabled end}
    C_SwingTimer={EnableRangeCheck=function() end,IsTargetWithinSwingRange=function() return true end}
    EditModeSystemMixin={OnSystemHide=function() end}
    RED_FONT_COLOR={GetRGB=function() return 1,0,0 end}
    HIGHLIGHT_FONT_COLOR={GetRGB=function() return 1,1,1 end}
    SwingTimerManagerFrame={UpdateSwingEventRegistration=function() end}
    function CopyTable(t)
        local c={}
        for k,v in pairs(t) do c[k]=type(v)=="table" and CopyTable(v) or v end
        return c
    end
    function CreateFrame(kind,name,parent)
        local f=region(kind,parent)
        if kind=="StatusBar" then table.insert(H.lanes,f) end
        if name then _G[name]=f end
        return f
    end
    function hooksecurefunc(obj,k,fn)
        local original=assert(obj[k],k)
        obj[k]=function(...) original(...); fn(...) end
    end
    C_Timer={After=function(t,cb) assert(t==0);table.insert(H.timers,cb) end}
    Settings={
        RegisterVerticalLayoutCategory=function() return {} end,
        RegisterProxySetting=function(_,k,_,_,_,get,set)
            H.settings[k]={get=get,set=set}
        end,
        CreateDropdown=function() end,RegisterAddOnCategory=function() end,
    }
    H.lem={
        SettingType={Slider=1,Dropdown=2},
        AddFrame=function(_,frame,cb) H.move=cb;H.group=frame end,
        AddFrameSettings=function(_,_,settings) H.controls=settings end,
        RegisterCallback=function(_,event,cb) H.callbacks[event]=cb end,
    }
    if arg[1] then dofile(arg[1]) end
    if arg[2] then
        local file=assert(io.open(arg[2]))
        local mixin=file:read("*a"):match("(EditModeSwingTimerSystemMixin = {}.-)EditModeVehicleSeatIndicatorSystemMixin =")
        file:close()
        assert(loadstring(assert(mixin)))()
        Enum.EditModeSwingTimerSetting={ShowBarTitle=5,ShowTime=6,Opacity=1,Visibility=2}
    end
end

function H.Native()
    for i,name in ipairs(names) do
        local f=region("Frame",UIParent)
        _G[name],H.frames[i]=f,f
        f.swingType,f.visibility,f.typeText,f.barTexture=i-1,0,name,"native"..i
        f.layoutParent={MarkDirty=function(self) self.dirty=true end}
        f.Background,f.Border=f:CreateTexture(),f:CreateTexture()
        local b=region("StatusBar",f)
        f.StatusBar=b
        b.Pip,b.TypeLabelShadow=b:CreateTexture(),b:CreateTexture()
        b.TypeLabel,b.TimeLabel=b:CreateFontString(),b:CreateFontString()
        function f:HighlightSystem() self.isHighlighted=true end
        function f:ClearHighlight() self.isHighlighted=false end
        function f:UpdateSystemSettingVisibility() self:UpdateFrameState() end
        function f:UpdateSystemSettingShowBarTitle(v) b.TypeLabel:SetShown(v) end
        function f:UpdateSystemSettingShowTime(v) b.TimeLabel:SetShown(v) end
        if arg[1] then
            for k,v in pairs(SwingTimerMixin) do f[k]=v end
            if arg[2] then
                for k,v in pairs(EditModeSwingTimerSystemMixin) do f[k]=v end
                f.settings={[5]=true,[6]=true}
                function f:GetSettingValueBool(key) return self.settings[key] end
                function f:GetSettingValue(key) return self.settings[key] end
                function f:UpdateSystemSettingVisibility()
                    self.settings[2]=self.visibility
                    EditModeSwingTimerSystemMixin.UpdateSystemSettingVisibility(self)
                end
                for _,method in ipairs({"UpdateSystemSettingShowBarTitle","UpdateSystemSettingShowTime"}) do
                    local update=f[method]
                    local id=method=="UpdateSystemSettingShowTime" and 6 or 5
                    f[method]=function(self,v) self.settings[id]=v;update(self) end
                end
            end
            f:InitializeBarPresentation()
            f:ClearSwingTimer()
        else
            b.TypeLabel:SetText(name)
            b.TimeLabel:SetText("0.0")
            b.Pip:Hide()
            function f:ApplyRangePresentation() b:SetAlpha(self.out and 0.4 or 1) end
            function f:IsOutOfRange() return self.out end
            function f:SetOutOfRange(v) self.out=v; self:ApplyRangePresentation() end
            function f:ShouldHandleSwing() return self.visibility~=2 and H.speeds[i]~=nil end
            function f:IsRangeCheckEnabled() return self.eligible end
            function f:UpdateFrameState()
                self.eligible=H.enabled and self:ShouldHandleSwing()
                self:SetShown(self.isInEditMode or self.eligible)
            end
            function f:SetIsInEditMode(v) self.isInEditMode=v;self:UpdateFrameState() end
        end
        f:UpdateFrameState()
    end
end

function H.Drain()
    for i=1,3 do
        local t=H.timers
        H.timers={}
        for _,fn in ipairs(t) do fn() end
        if #H.timers==0 then return end
    end
    error("refresh loop")
end
function H.Fire(k,addon)
    local f=H.events[k]
    if f then f.scripts.OnEvent(f,k,addon) end
    H.Drain()
end
function H.Start(late)
    if not late then H.Native() end
    dofile("../tests/core.lua")(H.lem,{NativeSwingTimerDB=NativeSwingTimerDB})
    assert(loadfile("NativeUI_SwingTimer.lua"))("NativeUI_SwingTimer",{})
    NativeUI.settings.SwingTimer({})
    NativeSwingTimerDB=NativeUIDB.modules.SwingTimer
    H.Fire("PLAYER_LOGIN")
end
function H.Set(key,v)
    H.settings["NativeSwingTimer_"..key].set(v)
    H.Drain()
end
function H.Control(name,v)
    for _,c in ipairs(H.controls) do
        if c.name==name then c.set("Modern",v);H.Drain();return end
    end
    error(name)
end
function H.Swing()
    for i,f in ipairs(H.frames) do
        if arg[1] then
            f:OnEvent("PLAYER_SWING",H.speeds[i],i-1)
        else
            f.StatusBar.Pip:Show()
            f.StatusBar:SetValue(1/H.speeds[i])
            f.StatusBar.TimeLabel:SetFormattedText("%.1f",H.speeds[i]-1)
        end
    end
    H.clock=1
    if arg[1] then
        for _,f in ipairs(H.frames) do f.scripts.OnUpdate(f,1) end
    end
end
return H
