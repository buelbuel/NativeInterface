-- Skin the original Blizzard damage meter. No combat data collection.
local WHITE = "Interface\\Buttons\\WHITE8X8"
local events = CreateFrame("Frame")
local skinned = setmetatable({}, { __mode = "k" })
local skinnedEntry = setmetatable({}, { __mode = "k" })
local hookedEntry = setmetatable({}, { __mode = "k" })
local ownerHooked = false

local function PixelSnap(tex)
    if tex.SetSnapToPixelGrid then tex:SetSnapToPixelGrid(false) end
    if tex.SetTexelSnappingBias then tex:SetTexelSnappingBias(0) end
    return tex
end

local function StrokeH(parent, relative, point, y, r, g, b, a)
    local t = PixelSnap(parent:CreateTexture(nil, "ARTWORK", nil, 1))
    t:SetColorTexture(r, g, b, a or 0.9)
    t:SetPoint(point .. "LEFT", relative, point .. "LEFT", 0, y)
    t:SetPoint(point .. "RIGHT", relative, point .. "RIGHT", 0, y)
    t:SetHeight(1)
    return t
end

local function StrokeV(parent, relative, point, x, r, g, b, a)
    local t = PixelSnap(parent:CreateTexture(nil, "ARTWORK", nil, 1))
    t:SetColorTexture(r, g, b, a or 0.9)
    t:SetPoint("TOP" .. point, relative, "TOP" .. point, x, 0)
    t:SetPoint("BOTTOM" .. point, relative, "BOTTOM" .. point, x, 0)
    t:SetWidth(1)
    return t
end

local function TameResizeButton(button)
    if not button then return end
    if button.SetSize then button:SetSize(14, 14) end
    if button.ClearAllPoints and button.SetPoint then
        button:ClearAllPoints()
        button:SetPoint("BOTTOMRIGHT", -2, 2)
    end
    for _, getter in ipairs({ "GetNormalTexture", "GetHighlightTexture", "GetPushedTexture" }) do
        local tex = button[getter] and button[getter](button)
        if tex and tex.SetVertexColor then
            tex:SetVertexColor(0.72, 0.56, 0.34)
        end
    end
end

local function StyleEntryTrack(entry)
    local bar = entry and entry.StatusBar
    if not bar then return end
    local bg = bar.Background
    if bg then
        bg:ClearAllPoints()
        bg:SetPoint("TOPLEFT", bar, "TOPLEFT", 0, 0)
        bg:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", 0, 0)
        bg:SetColorTexture(0.08, 0.068, 0.052, 0.70)
    end
    local edge = bar.BackgroundEdge
    if edge and edge.Hide then
        edge:Hide()
    end
end

local function SkinEntry(entry)
    if not entry or not entry.StatusBar then return end
    if not skinnedEntry[entry] then
        skinnedEntry[entry] = true
        local bar = entry.StatusBar
        if bar.SetStatusBarTexture then
            bar:SetStatusBarTexture(WHITE)
        end
    end
    StyleEntryTrack(entry)
    if not hookedEntry[entry] and type(entry.UpdateStyle) == "function" then
        hookedEntry[entry] = true
        hooksecurefunc(entry, "UpdateStyle", StyleEntryTrack)
    end
end

local function SkinSourceWindow(sourceWindow)
    if not sourceWindow or skinned[sourceWindow] then return end
    local bg = sourceWindow.Background
    if not bg then return end
    skinned[sourceWindow] = true

    bg:SetColorTexture(0.055, 0.048, 0.038, 0.94)
    StrokeH(sourceWindow, bg, "TOP", 0, 0.53, 0.38, 0.20)
    StrokeH(sourceWindow, bg, "BOTTOM", 0, 0.34, 0.24, 0.12)
    StrokeV(sourceWindow, bg, "LEFT", 0, 0.34, 0.24, 0.12)
    StrokeV(sourceWindow, bg, "RIGHT", 0, 0.34, 0.24, 0.12)
    TameResizeButton(sourceWindow.ResizeButton)

    local scrollBox = sourceWindow.ScrollBox
    if scrollBox and type(scrollBox.ForEachFrame) == "function" then
        scrollBox:ForEachFrame(SkinEntry)
        if type(sourceWindow.Refresh) == "function" then
            hooksecurefunc(sourceWindow, "Refresh", function(self)
                if self.ScrollBox and type(self.ScrollBox.ForEachFrame) == "function" then
                    self.ScrollBox:ForEachFrame(SkinEntry)
                end
            end)
        end
    end
end

local function Skin(window)
    if not window or skinned[window] or not window.Header then return end
    local container = window.MinimizeContainer
    local body = container and container.Background
    if not body then return end
    skinned[window] = true

    -- FrameXML anchors the scroll box to Header's bottom edge. Keep native
    -- controls intact while reclaiming header height and removing panel chrome.
    local header = window.Header
    header:SetHeight(26)
    header:SetColorTexture(0.09, 0.073, 0.05, 1)
    body:SetColorTexture(0.055, 0.048, 0.038, 1)
    body:ClearAllPoints()
    body:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 0, 0)
    body:SetPoint("BOTTOMRIGHT", container, "BOTTOMRIGHT", 0, 0)

    StrokeH(window, header, "TOP", 0, 0.53, 0.38, 0.20)
    StrokeH(window, header, "BOTTOM", 0, 0.34, 0.24, 0.12)
    StrokeV(window, header, "LEFT", 0, 0.34, 0.24, 0.12)
    StrokeV(window, header, "RIGHT", 0, 0.34, 0.24, 0.12)

    -- Put body frame edges on MinimizeContainer so minimizing collapses cleanly.
    StrokeH(container, body, "BOTTOM", 0, 0.34, 0.24, 0.12)
    StrokeV(container, body, "LEFT", 0, 0.34, 0.24, 0.12)
    StrokeV(container, body, "RIGHT", 0, 0.34, 0.24, 0.12)

    TameResizeButton(container.ResizeButton)
    SkinEntry(container.LocalPlayerEntry)
    if type(window.ForEachEntryFrame) == "function" then
        window:ForEachEntryFrame(SkinEntry)
    end
    if type(window.SetupEntry) == "function" then
        hooksecurefunc(window, "SetupEntry", function(_, entry)
            SkinEntry(entry)
        end)
    end
    SkinSourceWindow(container.SourceWindow)
end

local function Install()
    local owner = DamageMeter
    if not owner then return end
    if not ownerHooked and type(owner.SetupSessionWindow) == "function" then
        ownerHooked = true
        hooksecurefunc(owner, "SetupSessionWindow", function(self, index)
            if self.GetSessionWindow then Skin(self:GetSessionWindow(index)) end
        end)
    end
    if type(owner.ForEachSessionWindow) == "function" then
        owner:ForEachSessionWindow(Skin)
    end
end

events:SetScript("OnEvent", function(_, event, name)
    if event ~= "ADDON_LOADED" or name == "Blizzard_DamageMeter" then Install() end
end)
events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
