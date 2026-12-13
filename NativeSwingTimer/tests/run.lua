-- Run from NativeSwingTimer: lua tests/run.lua
local H=dofile("tests/harness.lua")
local function load() dofile("NativeSwingTimer.lua") end
local count=0
local function test(name,fn)
    H.Reset()
    fn()
    count=count+1
    print("PASS "..name)
end

local function native()
    return SwingTimerMainHandFrame,SwingTimerOffHandFrame,SwingTimerRangedFrame
end

test("skins native frames with a configurable appearance", function()
    H.LoadNative()
    load()
    local main,off,ranged=native()
    assert(#H.created==1)
    assert(NativeSwingTimerDB.style=="slim" and NativeSwingTimerDB.layout=="separate")
    for _,f in ipairs({main,off,ranged}) do
        local b=f.StatusBar
        local fill=b:GetStatusBarTexture()
        assert(f.Background.color[4]==0.92 and f.Border.color[4]==0)
        assert(fill.atlas=="UI-HUD-CoolDownManager-Bar" and fill.alpha==1)
        assert(b.Pip.width==2 and b.Pip.points[1][2]==fill and b.Pip.points[2][2]==fill)
        assert(b.TypeLabelShadow.gradient and b.TypeLabelShadow.points[2][2]==b)
        assert(b.points[1][2]==f and b.points[1][4]==2)
    end
    H.Set("style","resource")
    assert(main.Background.atlas=="UI-HUD-CoolDownManager-Bar-BG")
    assert(main.StatusBar.points[1][4]==5)
    H.Set("style","marker")
    assert(main.StatusBar:GetStatusBarTexture().alpha==0 and main.StatusBar.Pip.width==3)
    assert(main.StatusBar.Pip.color[1]>off.StatusBar.Pip.color[1])
    H.Set("style","slim")
    assert(main.StatusBar:GetStatusBarTexture().alpha==1 and main.StatusBar.Pip.width==2)
end)

test("never changes native visibility, timer values, frame size, opacity or text",function()
    H.LoadNative()
    load()
    local main,off,ranged=native()
    H.Set("layout","stack")
    H.Set("style","marker")
    for i,f in ipairs({main,off,ranged}) do
        local b=f.StatusBar
        assert(f.shown==(i==1) and b.Pip.shown==(i==1))
        assert(b.TypeLabelShadow.shown==(i~=2) and b.TypeLabel.shown==(i~=2) and b.TimeLabel.shown==(i==2))
        assert(f.swingDuration==2.6 and f.swingEndTime==42 and b.value==0.65 and b.min==0 and b.max==1)
        assert(f.width==180 and f.height==18 and f.scale==0.8)
        assert(f.alpha==0.7 and b.alpha==0.4 and f.Background.alpha==0.4 and f.Border.alpha==0.4)
        assert(b.TypeLabel.color=="red" and b.TimeLabel.color=="red" and b.TimeLabel.text=="1.2")
    end
    assert(SLASH_NATIVESWINGTIMER1==nil and next(SlashCmdList)==nil)
end)

test("groups visible lanes and collapses missing weapons",function()
    H.LoadNative()
    load()
    local main,off,ranged=native()
    H.Set("layout","stack")
    H.Show(off,true)
    H.Show(ranged,true)
    assert(off.StatusBar.points[1][2]==main.StatusBar)
    assert(ranged.StatusBar.points[1][2]==off.StatusBar)
    assert(off.StatusBar.points[3][5]==-19)
    H.Show(off,false)
    assert(ranged.StatusBar.points[1][2]==main.StatusBar)
    H.Show(main,false)
    assert(ranged.StatusBar.points[1][2]==ranged)
    H.Set("layout","separate")
    assert(main.StatusBar.points[1][2]==main and off.StatusBar.points[1][2]==off)
end)

test("single rail has independent colored markers and respects native labels",function()
    H.LoadNative()
    load()
    local main,off,ranged=native()
    H.Show(off,true)
    H.Show(ranged,true)
    H.Set("layout","rail")
    assert(off.StatusBar.points[1][3]=="BOTTOMLEFT","text requires stack")
    for _,f in ipairs({main,off,ranged}) do H.Text(f,false,false) end
    assert(off.StatusBar.points[1][2]==main.StatusBar and off.StatusBar.points[1][3]=="TOPLEFT")
    assert(ranged.StatusBar.points[1][2]==main.StatusBar)
    assert(main.Background.color[4]==0.92 and off.Background.color[4]==0 and ranged.Background.color[4]==0)
    for _,f in ipairs({main,off,ranged}) do
        assert(f.StatusBar:GetStatusBarTexture().alpha==0 and f.StatusBar.Pip.width==3)
        assert(f.StatusBar.value==0.65)
    end
    H.Text(off,true,false)
    assert(off.StatusBar.points[1][3]=="BOTTOMLEFT" and off.StatusBar.TypeLabel.shown)
    assert(off.StatusBar:GetStatusBarTexture().alpha==1)
end)

test("restores individual visual anchors in Edit Mode",function()
    H.LoadNative()
    load()
    local main,off=native()
    H.Show(off,true)
    H.Set("layout","stack")
    assert(off.StatusBar.points[1][2]==main.StatusBar)
    off:SetIsInEditMode(true)
    H.Drain()
    assert(off.StatusBar.points[1][2]==off)
    off:SetIsInEditMode(false)
    H.Drain()
    assert(off.StatusBar.points[1][2]==main.StatusBar)
end)

test("defers protected geometry if a future client protects swing frames",function()
    H.LoadNative()
    load()
    local main,off=native()
    H.Show(off,true)
    H.combat=true
    off.protected=true
    H.Set("layout","stack")
    assert(off.StatusBar.points[1][2]==off)
    H.combat=false
    H.Fire("PLAYER_REGEN_ENABLED")
    assert(off.StatusBar.points[1][2]==main.StatusBar)
end)

test("loads late native module exactly once and persists appearance choices",function()
    NativeSwingTimerDB={style="resource",layout="stack"}
    load()
    H.LoadNative()
    local main=native()
    H.Fire("ADDON_LOADED","UnrelatedAddon")
    assert(main.Background.atlas=="native-bg")
    H.Fire("ADDON_LOADED","Blizzard_SwingTimer")
    assert(main.Background.atlas=="UI-HUD-CoolDownManager-Bar-BG")
    local writes=main.Background.writes
    H.Fire("ADDON_LOADED","Blizzard_SwingTimer")
    H.Fire("PLAYER_LOGIN")
    assert(main.Background.writes==writes and NativeSwingTimerDB.layout=="stack")
end)

test("no custom border asset is required",function()
    local file=io.open("Border.tga","rb")
    if file then file:close() end
    assert(not file)
end)

print(("%d tests passed"):format(count))
