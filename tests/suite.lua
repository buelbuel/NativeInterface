-- Load real core and feature files, substituting only client and library APIs.
local modules={"Minimap","UnitFrames","DamageMeter","SwingTimer"}
local function boot(enabled, conflict)
    local frames, checks, categories, buttons = {}, {}, {}, {}
    local saves, reloads, combat = 0,0,false
    function CreateFrame()
        local f={events={}}
        function f:RegisterEvent(event) self.events[event]=true end
        function f:UnregisterEvent(event) self.events[event]=nil end
        function f:SetScript(name, fn) self[name]=fn end
        frames[#frames+1]=f
        return f
    end
    local function fire(event, ...)
        for _,f in ipairs(frames) do
            if f.events[event] then f:OnEvent(event,...) end
        end
    end
    C_Timer={After=function(_,fn) fn() end}
    function UnitGUID() return "player-guid" end
    function InCombatLockdown() return combat end
    function securecallfunction(fn) fn() end
    function ReloadUI() reloads=reloads+1 end
    Enum={AddOnEnableState={None=0}}
    local function key(name,guid)
        assert(guid=="player-guid")
        return assert(name:match("^NativeUI_(.+)$"))
    end
    C_AddOns={
        GetAddOnMetadata=function() return "2.0.0" end,
        DoesAddOnExist=function() return true end,
        IsAddOnLoaded=function(n) return conflict==n end,
        GetAddOnEnableState=function(n,g) return enabled[key(n,g)] and 2 or 0 end,
        EnableAddOn=function(n,g) enabled[key(n,g)]=true end,
        DisableAddOn=function(n,g) enabled[key(n,g)]=false end,
        SaveAddOns=function() saves=saves+1 end,
    }
    function CreateSettingsListSectionHeaderInitializer(name) return name end
    function CreateSettingsButtonInitializer(_,_,cb) buttons[#buttons+1]=cb;return cb end
    local layout={AddInitializer=function() end}
    local root
    Settings={
        VarType={Boolean="boolean"},
        RegisterVerticalLayoutCategory=function(name) assert(not root);root=name;return name,layout end,
        RegisterVerticalLayoutSubcategory=function(parent,name)
            assert(parent==root);categories[#categories+1]=name;return name,layout
        end,
        RegisterAddOnCategory=function(category) assert(category=="NativeUI") end,
        RegisterProxySetting=function(category,id,kind,label,default,get,set)
            assert(not checks[id]);checks[id]={get=get,set=set,category=category};return checks[id]
        end,
        CreateCheckbox=function() end,CreateDropdown=function() end,
    }
    local ns={LibEditMode={SettingType={Dropdown=1,Slider=2},RegisterCallback=function() end}}
    assert(loadfile("NativeUI/Core.lua"))("NativeUI",ns)
    assert(loadfile("NativeUI/Settings.lua"))("NativeUI",ns)
    NativeUIDB=nil
    if arg[1] then dofile(arg[1]) end
    fire("ADDON_LOADED","NativeUI")
    if arg[1] then
        local m=NativeUIDB.modules
        assert(m.UnitFrames.layouts.Raid.player.width==222 and m.UnitFrames.layouts.Raid.player.x==-61)
        assert(m.Minimap.hideCompartment and m.SwingTimer.layouts.Raid.layout=="rail")
        assert(not NativeUIDB.legacy)
    end
    for _,k in ipairs(modules) do
        if enabled[k] then
            local name="NativeUI_"..k
            assert(loadfile(name.."/"..name..".lua"))(name,{})
            fire("ADDON_LOADED",name)
        end
    end
    fire("PLAYER_LOGIN")
    assert(root=="NativeUI" and table.concat(categories,",")=="General,Minimap,Unit Frames,Damage Meter,Swing Timer")
    assert((checks.NativeUI_HideCompartment~=nil)==(enabled.Minimap==true and not conflict))
    assert((checks.NativeSwingTimer_layout~=nil)==(enabled.SwingTimer==true))
    for _,k in ipairs(modules) do
        local check=checks["NativeUI_Enable_"..k]
        local before=NativeUI.modules[k]
        local state=check.get()
        assert((before~=nil)==(state and not (k=="Minimap" and conflict~=nil)))
        check.set(not state)
        assert(check.get()~=state and NativeUI.modules[k]==before)
    end
    assert(saves==4)
    buttons[1]()
    assert(reloads==1)
    combat=true
    local calls=0
    local function work() calls=calls+1 end
    NativeUI.AfterCombat(work)
    NativeUI.AfterCombat(work)
    assert(calls==0)
    combat=false
    fire("PLAYER_REGEN_ENABLED")
    assert(calls==1)
end
boot({})
local all={}
for _,k in ipairs(modules) do boot({[k]=true});all[k]=true end
boot(all)
boot({Minimap=true},"NativeSquareMinimap")
print("PASS core, four isolated modules, full suite, legacy conflict, native settings and combat queue")
