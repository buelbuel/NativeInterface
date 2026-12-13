-- Model native region ownership and reject writes outside the visual skin.
local H = {}
local names = {"SwingTimerMainHandFrame", "SwingTimerOffHandFrame", "SwingTimerRangedFrame"}

local function texture(atlas, alpha, shown)
    local t = {atlas=atlas, alpha=alpha, shown=shown, writes=0, points={}}
    function t:SetColorTexture(...) self.writes=self.writes+1; self.color={...}; self.atlas=nil end
    function t:SetAtlas(atlas) self.atlas=atlas; self.writes=self.writes+1 end
    function t:SetTexture(file) self.writes=self.writes+1; self.file=file; self.atlas=nil end
    function t:SetTextureSliceMargins(...) self.margins={...} end
    function t:SetTextureSliceMode(mode) self.sliceMode=mode end
    function t:SetVertexColor(...) self.tint={...} end
    function t:SetGradient(...) self.gradient={...} end
    function t:SetWidth(w) self.width=w end
    function t:ClearAllPoints() self.points={} end
    function t:SetPoint(...) self.points[#self.points+1]={...} end
    return t
end

function H.LoadNative()
    for i,name in ipairs(names) do
        local bar = {alpha=0.4, value=0.65, min=0, max=1, width=170, height=10}
        local fill = texture('native-fill', 1, true)
        function bar:GetStatusBarTexture() return fill end
        function bar:SetStatusBarTexture(atlas) fill:SetAtlas(atlas) end
        bar.Pip = texture('native-pip', 1, i==1)
        bar.TypeLabelShadow = texture('native-shadow', 1, i~=2)
        bar.TypeLabel = {shown=i~=2, color='red', font='GameFontHighlightSmall'}
        bar.TimeLabel = {shown=i==2, color='red', font='GameFontHighlightSmall', text='1.2'}
        _G[name] = {StatusBar=bar, Background=texture('native-bg', 0.4, true),
            Border=texture('native-border', 0.4, true), width=180, height=18,
            shown=i==1, scale=0.8, alpha=0.7, swingDuration=2.6, swingEndTime=42}
    end
end

function H.Reset()
    for _,name in ipairs(names) do _G[name]=nil end
    H.listeners={}
    H.created={}
    UIParent={}
    SlashCmdList={}
    SLASH_NATIVESWINGTIMER1=nil
    NativeSwingTimerDB=nil
    Enum={UITextureSliceMode={Stretched=0}}
    CreateColor=function(...) return {...} end
    CreateFrame=function(kind, name, parent)
        assert(kind=='Frame' and not name and not parent, 'skin must not create swing UI frames')
        local f={}
        H.created[#H.created+1]=f
        function f:RegisterEvent(e) assert(e=='ADDON_LOADED', 'skin must not register '..e); H.listeners[f]=true end
        function f:UnregisterEvent() H.listeners[f]=nil end
        function f:SetScript(script, callback) assert(script=='OnEvent', 'skin must not install '..script); self.onEvent=callback end
        return f
    end
    hooksecurefunc=function() error('static skin does not need a hook') end
    SetCVar=function() error('skin must not change CVars') end
end

function H.Fire(addon)
    for f in pairs(H.listeners) do f.onEvent(f, 'ADDON_LOADED', addon) end
end

return H
