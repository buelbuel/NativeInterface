-- Run from the NativeSwingTimer directory: lua tests/run.lua
local H = dofile('tests/harness.lua')
local function load() dofile('NativeSwingTimer.lua') end
local count = 0
local function test(name, fn)
    H.Reset()
    fn()
    count=count+1
    print('PASS '..name)
end

test('skins the three native frames in place', function()
    H.LoadNative()
    load()
    local main, off, ranged = SwingTimerMainHandFrame, SwingTimerOffHandFrame, SwingTimerRangedFrame
    for _,f in ipairs({main, off, ranged}) do
        local b=f.StatusBar
        assert(f.Background.color and f.Border.file and f.Border.margins[1]==1)
        local fill=b:GetStatusBarTexture()
        assert(b.Pip.width==2 and b.Pip.points[1][2]==fill and b.Pip.points[2][2]==fill)
        assert(b.Pip.points[1][3]=='TOPRIGHT' and b.Pip.points[2][3]=='BOTTOMRIGHT')
        assert(b.TypeLabelShadow.gradient and b.TypeLabelShadow.points[2][2]==b)
    end
    assert(main.StatusBar:GetStatusBarTexture().color[1] > off.StatusBar:GetStatusBarTexture().color[1])
    assert(ranged.StatusBar:GetStatusBarTexture().color[2] > ranged.StatusBar:GetStatusBarTexture().color[1])
    assert(#H.created==0, 'no helper required when the native frames exist')
end)

test('leaves native visibility, timer state, dimensions, opacity and text alone', function()
    H.LoadNative()
    load()
    for i,f in ipairs({SwingTimerMainHandFrame, SwingTimerOffHandFrame, SwingTimerRangedFrame}) do
        local b=f.StatusBar
        assert(f.shown==(i==1) and b.Pip.shown==(i==1))
        assert(b.TypeLabelShadow.shown==(i~=2) and b.TypeLabel.shown==(i~=2) and b.TimeLabel.shown==(i==2))
        assert(f.swingDuration==2.6 and f.swingEndTime==42 and b.value==0.65 and b.min==0 and b.max==1)
        assert(f.width==180 and f.height==18 and f.scale==0.8 and b.width==170 and b.height==10)
        assert(f.alpha==0.7 and b.alpha==0.4 and f.Background.alpha==0.4 and f.Border.alpha==0.4)
        assert(b.TypeLabel.color=='red' and b.TimeLabel.color=='red' and b.TimeLabel.text=='1.2')
        assert(b.TypeLabel.font=='GameFontHighlightSmall' and b.TimeLabel.font=='GameFontHighlightSmall')
    end
    assert(NativeSwingTimerDB==nil and SLASH_NATIVESWINGTIMER1==nil and next(SlashCmdList)==nil)
end)

test('waits for the native module once and ignores unrelated loads', function()
    load()
    assert(#H.created==1 and next(H.listeners))
    H.LoadNative()
    H.Fire('UnrelatedAddon')
    assert(not SwingTimerMainHandFrame.Background.color)
    H.Fire('Blizzard_SwingTimer')
    assert(SwingTimerMainHandFrame.Background.writes==1 and not next(H.listeners))
    H.Fire('Blizzard_SwingTimer')
    assert(SwingTimerMainHandFrame.Background.writes==1)
end)

test('border asset has a one-pixel edge and transparent center', function()
    local file=assert(io.open('Border.tga', 'rb'))
    local data=file:read('*a')
    file:close()
    assert(#data==18+8*8*4 and data:byte(3)==2 and data:byte(13)==8 and data:byte(15)==8)
    for y=0,7 do
        for x=0,7 do
            local edge=x==0 or x==7 or y==0 or y==7
            assert(data:byte(18+4*(8*y+x+1))==(edge and 255 or 0))
        end
    end
end)

if arg[1] then
    test('the extracted Blizzard range and Edit Mode handlers still control the skinned regions', function()
        H.LoadNative()
        load()
        CVarCallbackRegistry={SetCVarCachable=function() end}
        dofile(arg[1]..'/Blizzard_SwingTimer/Blizzard_SwingTimer.lua')
        local f=SwingTimerMainHandFrame
        setmetatable(f, {__index=SwingTimerMixin})
        local b=f.StatusBar
        local function alpha(region, value) region.alpha=value end
        local function textColor(region, r) region.r=r end
        b.SetAlpha=alpha
        f.Background.SetAlpha=alpha
        f.Border.SetAlpha=alpha
        b.TypeLabel.SetTextColor=textColor
        b.TimeLabel.SetTextColor=textColor
        RED_FONT_COLOR={GetRGB=function() return 0.9, 0, 0 end}
        HIGHLIGHT_FONT_COLOR={GetRGB=function() return 1, 1, 1 end}
        f.swingDuration=nil
        f.isOutOfRange=true
        f:ApplyRangePresentation()
        assert(b.alpha==0.4 and f.Border.alpha==0.4 and f.Background.alpha==0.4)
        assert(b.TypeLabel.r==0.9 and b.TimeLabel.r==0.9)
        f.UpdateShownState=function() end -- Combat/CVar visibility remains outside the fixture.
        f:SetIsInEditMode(true)
        assert(b.alpha==1 and f.Border.alpha==1 and f.Background.alpha==1)
        assert(b.TypeLabel.r==1 and b.TimeLabel.r==1 and f.alpha==0.7)
    end)
end

print(('%d tests passed'):format(count))
