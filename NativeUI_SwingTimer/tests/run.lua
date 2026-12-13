local H=dofile("tests/harness.lua")
local count=0
local function test(name,fn)
    H.Reset()
    fn()
    count=count+1
    print("PASS "..name)
end
local function visibleTracks()
    local n=H.group.shown and H.group.track.shown and 1 or 0
    for _,b in ipairs(H.lanes) do
        if b.parent.shown and b.parent.children[2].shown then n=n+1 end
    end
    return n
end
test("single track keeps all native titles and timers on one rail",function()
    H.Start()
    H.Set("layout","rail")
    H.Swing()
    assert(visibleTracks()==1 and H.group.height==32)
    for i,b in ipairs(H.lanes) do
        local f=H.frames[i]
        assert(f.shown and not f.Background.shown and not f.Border.shown and not f.StatusBar.shown)
        assert(f.ignoreInLayout and b.parent.parent==H.group and b.parent.all==H.group)
        assert(b.value==f.StatusBar.value and b.fill.alpha==0 and b.children[1].shown)
        assert(b.children[2].text==({"MH","OH","R"})[i] and b.children[3].text==i..".0")
        assert(b.children[2].points[1][4] < b.children[3].points[1][4])
        if i>1 then
            local prev=H.lanes[i-1]
            assert(prev.value~=b.value and prev.children[1].color[1]~=b.children[1].color[1])
            assert(prev.children[1].points[1][5]>b.children[1].points[1][5])
        end
        f:UpdateSystemSettingShowBarTitle(false)
        f:UpdateSystemSettingShowTime(false)
    end
    H.Drain()
    assert(H.group.height==16 and visibleTracks()==1)
    H.frames[2]:UpdateSystemSettingShowTime(true)
    H.Drain()
    assert(H.group.height==32 and H.lanes[2].children[3].points[1][4]==120)
end)
test("stack packs available lanes and defers managed transitions in combat",function()
    H.Start()
    H.Set("layout","stack")
    H.Control("Group width",312)
    H.Control("Lane or track height",20)
    H.Control("Lane spacing",5)
    assert(H.group.width==312 and H.group.height==70 and visibleTracks()==3)
    H.combat=true
    H.speeds[2]=nil
    H.frames[2]:UpdateFrameState()
    H.Drain()
    assert(H.group.height==45 and H.lanes[3].parent.points[1][5]==-25)
    H.Set("layout","separate")
    assert(H.group.shown)
    H.frames[1].visibility=2
    H.frames[1]:UpdateSystemSettingVisibility()
    H.Drain()
    assert(H.group.height==20)
    H.combat=false
    H.Fire("PLAYER_REGEN_ENABLED")
    assert(not H.group.shown and H.lanes[3].parent.parent==H.frames[3])
    assert(not H.frames[3].ignoreInLayout and H.frames[3].layoutParent.dirty)
end)
test("saved group and preview survive drag, layout copy, rename and separate mode",function()
    NativeSwingTimerDB={layout="rail",style="resource"}
    H.Start(true)
    H.Native()
    H.Fire("ADDON_LOADED","Other")
    assert(#H.lanes==0)
    H.Fire("ADDON_LOADED","Blizzard_SwingTimer")
    H.Fire("ADDON_LOADED","Blizzard_SwingTimer")
    assert(#H.lanes==3 and H.group.track.atlas=="UI-HUD-CoolDownManager-Bar-BG")
    H.frames[2].visibility=2
    H.frames[2]:UpdateSystemSettingVisibility()
    for _,f in ipairs(H.frames) do f:SetIsInEditMode(true);f:HighlightSystem() end
    local speeds=UnitAttackSpeed
    UnitAttackSpeed=function() error("addon read attack speeds") end
    H.Drain()
    UnitAttackSpeed=speeds
    assert(visibleTracks()==1 and not H.lanes[2].parent.shown and not H.frames[1].isHighlighted)
    assert(H.lanes[1].value>0 and H.frames[1].StatusBar.value==0)
    H.move(H.group,"Modern","TOP",88,-99)
    H.callbacks.create("Raid",3,"Modern")
    H.Control("Layout","separate")
    assert(H.frames[1].isHighlighted and not H.group.shown)
    H.callbacks.rename("Raid","Raid 2")
    H.callbacks.layout("Raid 2")
    H.Drain()
    assert(H.group.shown and H.group.points[1][4]==88 and visibleTracks()==1)
    H.callbacks.layout("Modern")
    H.Drain()
    assert(not H.group.shown)
    H.callbacks.delete("Raid 2")
    assert(not NativeSwingTimerDB.layouts["Raid 2"])
end)
test("style, direction, opacity and global disable remain independent",function()
    H.Start()
    H.Swing()
    local b=H.lanes[3]
    assert(b.fill.atlas=="native3" and b.fill.alpha==1)
    H.Set("style","resource")
    assert(b.fill.atlas=="UI-HUD-CoolDownManager-Bar")
    H.Set("style","marker")
    H.Set("direction","remaining")
    H.Set("layout","stack")
    H.Control("Marker width",6)
    H.frames[3]:SetAlpha(0.5)
    H.Drain()
    assert(b.children[1].width==6 and b.fill.alpha==0 and b.parent.alpha==0.5)
    assert(b.value==0.75 and H.frames[3].StatusBar.value==0.25)
    H.enabled=false
    for _,f in ipairs(H.frames) do f:UpdateFrameState() end
    H.Drain()
    assert(not H.group.shown and visibleTracks()==0)
end)
test("restricted progress passes straight through and the marker still travels left",function()
    H.Start()
    H.Set("layout","rail")
    H.Set("direction","remaining")
    local source=H.frames[1].StatusBar
    local restricted=setmetatable({restricted=true},{__sub=function() error("secret arithmetic") end})
    source.Pip:Show()
    source:SetValue(restricted)
    source.TimeLabel:SetFormattedText("%.1f",1)
    local b=H.lanes[1]
    assert(b.value==restricted and b.reverse and b.children[1].points[1][1]=="LEFT")
    source:SetValue(0.75)
    source.TimeLabel:SetFormattedText("%.1f",0.5)
    assert(b.value==0.25 and not b.reverse and b.children[1].points[1][1]=="RIGHT")
end)
test("managed exclusion recovers when a combat override resets it",function()
    H.Start()
    H.Set("layout","rail")
    local f=H.frames[1]
    H.combat=true
    f:SetAlpha(1)
    f.ignoreInLayout=false
    H.Drain()
    assert(not f.ignoreInLayout)
    H.combat=false
    H.Fire("PLAYER_REGEN_ENABLED")
    assert(f.ignoreInLayout)
end)
if arg[1] then
    test("Forever mixin handles range, reset, expiry and first combat swing",function()
        H.Start()
        H.Set("layout","rail")
        local f,b=H.frames[1],H.lanes[1]
        f.visibility=1
        f:UpdateSystemSettingVisibility()
        H.Drain()
        assert(not f.shown)
        f:OnEvent("PLAYER_SWING",2,0)
        H.combat=true
        f:OnEvent("PLAYER_IN_COMBAT_CHANGED")
        H.Drain()
        assert(f.swingEndTime==2 and b.children[1].shown)
        f:OnEvent("PLAYER_SWING_RANGE_UPDATE",0,false,true)
        assert(b.parent.alpha==1)
        H.speeds[1]=3
        f:OnEvent("WEAPON_SLOT_CHANGED")
        assert(f.swingEndTime==3 and b.children[3].text=="3.0")
        f:SetOutOfRange(true)
        H.clock=3
        f.scripts.OnUpdate(f,3)
        H.Drain()
        assert(not f.swingEndTime and not b.children[1].shown and b.parent.alpha==0.4)
        assert(b.children[3].text=="0.0")
    end)
end
print(count.." tests passed")
