-- Skin the original Blizzard damage meter. No combat data collection.
local events=CreateFrame("Frame")
local skinned=setmetatable({}, {__mode="k"})
local ownerHooked=false
local function Stroke(parent,relative,point,y,r,g,b)
    local t=parent:CreateTexture(nil,"ARTWORK",nil,0)
    t:SetColorTexture(r,g,b,0.9)
    t:SetPoint(point.."LEFT",relative,point.."LEFT",0,y)
    t:SetPoint(point.."RIGHT",relative,point.."RIGHT",0,y)
    t:SetHeight(1); return t
end
local function Skin(window)
    if not window or skinned[window] or not window.Header then return end
    local container=window.MinimizeContainer
    local body=container and container.Background
    if not body then return end
    skinned[window]=true

    -- FrameXML uses the header's bottom edge to place the scroll box. Keep
    -- the native controls anchored at the top and give the rows three more pixels.
    local header=window.Header
    header:SetHeight(29)
    header:SetColorTexture(0.09,0.073,0.05,1)
    body:SetColorTexture(0.055,0.048,0.038,1)
    body:ClearAllPoints()
    body:SetPoint("TOPLEFT",header,"BOTTOMLEFT",0,0)
    body:SetPoint("BOTTOMRIGHT",container,"BOTTOMRIGHT",0,0)
    Stroke(window,header,"TOP",0,0.53,0.38,0.20)
    Stroke(window,header,"BOTTOM",0,0.34,0.24,0.12)
end
local function Install()
    local owner=DamageMeter
    if not owner then return end
    if not ownerHooked and type(owner.SetupSessionWindow)=="function" then
        ownerHooked=true
        hooksecurefunc(owner,"SetupSessionWindow",function(self,index) if self.GetSessionWindow then Skin(self:GetSessionWindow(index)) end end)
    end
    if type(owner.ForEachSessionWindow)=="function" then owner:ForEachSessionWindow(Skin) end
end
events:SetScript("OnEvent",function(_,event,name)
    if event~="ADDON_LOADED" or name=="Blizzard_DamageMeter" then Install() end
end)
events:RegisterEvent("ADDON_LOADED"); events:RegisterEvent("PLAYER_LOGIN"); events:RegisterEvent("PLAYER_ENTERING_WORLD")
