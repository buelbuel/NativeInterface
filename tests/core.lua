-- Load the production core before an isolated module fixture.
return function(lem, legacy)
    local create = CreateFrame
    local events = {}
    function events:RegisterEvent() end
    function events:UnregisterEvent() end
    function events:SetScript(_,fn) self.callback=fn end
    CreateFrame=function() return events end
    C_AddOns = {GetAddOnMetadata=function() return "2.0.0" end, IsAddOnLoaded=function(name) return name=="FakeAddon" end}
    local core = loadfile("NativeUI/Core.lua") or assert(loadfile("../NativeUI/Core.lua"))
    core("NativeUI",{LibEditMode=lem})
    NativeUIDB={legacy=legacy}
    events:callback("ADDON_LOADED","NativeUI")
    CreateFrame=create
end
