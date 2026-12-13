-- Model native region ownership. Reject writes to timer state, native frames
-- and native title/time visibility; the addon may only move visual regions.
local H = {}
local names = {"SwingTimerMainHandFrame", "SwingTimerOffHandFrame", "SwingTimerRangedFrame"}
local unpack = unpack or table.unpack

local function anchors(t)
    t.points = {}
    function t:ClearAllPoints() self.points = {} end
    function t:SetPoint(...) self.points[#self.points+1] = {...} end
    function t:GetPoint(i) return unpack(self.points[i]) end
    function t:GetNumPoints() return #self.points end
    return t
end

local function texture(atlas, alpha, shown)
    local t = anchors({atlas=atlas, alpha=alpha, shown=shown, writes=0})
    function t:SetColorTexture(...) self.writes=self.writes+1; self.color={...}; self.atlas=nil end
    function t:SetAtlas(atlas) self.atlas=atlas; self.writes=self.writes+1 end
    function t:SetTexture(file) self.writes=self.writes+1; self.file=file; self.atlas=nil end
    function t:SetVertexColor(...) self.tint={...} end
    function t:SetGradient(...) self.gradient={...} end
    function t:SetWidth(w) self.width=w end
    function t:SetAlpha(a) self.alpha=a end
    function t:IsShown() return self.shown end
    return t
end

function H.LoadNative()
    for i,name in ipairs(names) do
        local bar = anchors({alpha=0.4, value=0.65, min=0, max=1, width=170, height=10})
        local fill = texture("native-fill", 1, true)
        function bar:GetStatusBarTexture() return fill end
        function bar:SetStatusBarTexture(atlas) fill:SetAtlas(atlas) end
        function bar:IsProtected() return false end
        bar.Pip = texture("native-pip", 1, i==1)
        bar.TypeLabelShadow = texture("native-shadow", 1, i~=2)
        bar.TypeLabel = texture(nil,1,i~=2)
        bar.TypeLabel.color,bar.TypeLabel.font="red","GameFontHighlightSmall"
        bar.TimeLabel = texture(nil,1,i==2)
        bar.TimeLabel.color,bar.TimeLabel.font,bar.TimeLabel.text="red","GameFontHighlightSmall","1.2"
        local f = {StatusBar=bar, Background=texture("native-bg", 0.4, true),
            Border=texture("native-border", 0.4, true), width=180, height=18,
            shown=i==1, scale=0.8, alpha=0.7, swingDuration=2.6, swingEndTime=42,hooks={}}
        function f:GetHeight() return self.height end
        function f:IsShown() return self.shown end
        function f:IsProtected() return self.protected or false end
        function f:HookScript(script, cb) self.hooks[script]=cb end
        function f:SetIsInEditMode(value) self.isInEditMode=value end
        function f:UpdateSystemSettingScale() end
        function f:UpdateSystemSettingShowBarTitle() end
        function f:UpdateSystemSettingShowTime() end
        bar:SetPoint("TOPLEFT",f,"TOPLEFT",5,-4)
        bar:SetPoint("BOTTOMRIGHT",f,"BOTTOMRIGHT",-5,4)
        f.Background:SetPoint("TOPLEFT",f,"TOPLEFT",0,0)
        f.Background:SetPoint("BOTTOMRIGHT",f,"BOTTOMRIGHT",0,0)
        _G[name]=f
    end
end

function H.Reset()
    for _,name in ipairs(names) do _G[name]=nil end
    H.listeners={}
    H.created={}
    H.timers={}
    H.settings={}
    H.combat=false
    UIParent={}
    SlashCmdList={}
    SLASH_NATIVESWINGTIMER1=nil
    NativeSwingTimerDB=nil
    CreateColor=function(...) return {...} end
    InCombatLockdown=function() return H.combat end
    C_Timer={After=function(delay,cb)
        assert(delay==0, "no periodic or delayed polling")
        H.timers[#H.timers+1]=cb
    end}
    CreateFrame=function(kind, name, parent)
        assert(kind=="Frame" and not name and not parent, "skin must not create swing UI frames")
        local f={}
        H.created[#H.created+1]=f
        H.listeners[f]={}
        function f:RegisterEvent(e)
            assert(e=="ADDON_LOADED" or e=="PLAYER_LOGIN" or e=="PLAYER_REGEN_ENABLED", "skin must not track "..e)
            H.listeners[f][e]=true
        end
        function f:UnregisterEvent(e) H.listeners[f][e]=nil end
        function f:SetScript(script, callback) assert(script=="OnEvent", "skin must not install "..script); self.onEvent=callback end
        return f
    end
    hooksecurefunc=function(obj,method,cb)
        local fn=obj[method]
        obj[method]=function(...) fn(...); cb(...) end
    end
    SetCVar=function() error("skin must not change CVars") end
    Settings={
        RegisterVerticalLayoutCategory=function(name) return {name=name} end,
        RegisterProxySetting=function(category,key,kind,name,default,get,set)
            assert(kind=="string")
            local s={key=key,get=get,set=set,default=default,name=name}
            H.settings[key]=s
            return s
        end,
        CreateDropdown=function(category,setting,options) setting.options=options() end,
        CreateControlTextContainer=function()
            local c={data={}}
            function c:Add(value,text) self.data[#self.data+1]={value,text} end
            function c:GetData() return self.data end
            return c
        end,
        RegisterAddOnCategory=function() end,
    }
end

function H.Fire(event, addon)
    for f,events in pairs(H.listeners) do
        if events[event] then f.onEvent(f,event,addon) end
    end
    H.Drain()
end

function H.Drain()
    local timers=H.timers
    H.timers={}
    for _,cb in ipairs(timers) do cb() end
    assert(#H.timers==0,"unexpected polling")
end

function H.Set(key,value)
    H.settings["NativeSwingTimer_"..key].set(value)
    H.Drain()
end

function H.Show(frame,shown)
    frame.shown=shown
    frame.hooks[shown and "OnShow" or "OnHide"](frame)
    H.Drain()
end

function H.Text(frame,title,time)
    frame.StatusBar.TypeLabel.shown=title
    frame.StatusBar.TimeLabel.shown=time
    frame:UpdateSystemSettingShowBarTitle()
    frame:UpdateSystemSettingShowTime()
    H.Drain()
end

return H
