-- Skin the original Blizzard damage meter. No combat data collection.
local events = CreateFrame("Frame")
local skinned = setmetatable({}, { __mode = "k" })
local skinnedEntry = setmetatable({}, { __mode = "k" })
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

local function TameResizeButton(button, source)
    if not button then return end
    local left = source and not source:IsRightSide()
    local corner = left and "BOTTOMLEFT" or "BOTTOMRIGHT"
    local x = source and (left and 3 or -3) or -11
    -- Keep native hit area, drag scripts, and anchor. Only shrink the art.
    for _, getter in ipairs({ "GetNormalTexture", "GetHighlightTexture", "GetPushedTexture" }) do
        local tex = button[getter] and button[getter](button)
        if tex then
            tex:ClearAllPoints()
            tex:SetPoint(corner, button, corner, x, source and 3 or 10)
            tex:SetSize(14, 14)
            tex:SetVertexColor(0.82, 0.68, 0.46)
        end
    end
end

local function Shadow(text)
    if not text then return end
    text:SetShadowColor(0, 0, 0, 1)
    text:SetShadowOffset(1, -1)
end

local function AlignEntry(entry)
    -- All four native styles use this same RIGHT anchor with a 25-unit
    -- gutter. Leave the other anchors (especially Thin's text row) intact.
    local bar = entry.StatusBar
    bar.Name:SetPoint("RIGHT", bar.Value, "LEFT", -8, 0)
end

local function SkinEntry(entry)
    local bar = entry and entry.StatusBar
    if not bar or skinnedEntry[entry] then return end
    skinnedEntry[entry] = true
    Shadow(bar.Name)
    Shadow(bar.Value)
    PixelSnap(bar:GetStatusBarTexture())
    PixelSnap(bar.Background)
    -- Darken the value end without replacing class tint or the native
    -- Bordered/Thin artwork. Keep the gradient below the OVERLAY text.
    local shade = PixelSnap(bar:CreateTexture(nil, "ARTWORK", nil, 2))
    shade:SetTexture("Interface\\Buttons\\WHITE8X8")
    shade:SetGradient("HORIZONTAL", CreateColor(0,0,0,0), CreateColor(0,0,0,0.36))
    shade:SetAllPoints(bar)
    AlignEntry(entry)
    hooksecurefunc(entry, "UpdateStyle", AlignEntry)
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
    TameResizeButton(sourceWindow.ResizeButton, sourceWindow)
    hooksecurefunc(sourceWindow, "AnchorToSessionWindow", function(self)
        TameResizeButton(self.ResizeButton, self)
    end)

    -- The source window initializes spell rows directly in the scroll view.
    -- Scrolling can acquire new rows without ever calling Refresh.
    local scrollBox = sourceWindow.ScrollBox
    scrollBox:ForEachFrame(SkinEntry)
    ScrollUtil.AddAcquiredFrameCallback(scrollBox, function(_, entry)
        SkinEntry(entry)
    end)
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
    header:SetHeight(28)
    Shadow(window.SessionTimer)
    Shadow(window.SessionDropdown.SessionName)
    Shadow(window.DamageMeterTypeDropdown.TypeName)
    StrokeH(window, header, "BOTTOM", 0, 0.72, 0.52, 0.26, 0.75)
    body:SetColorTexture(0.055, 0.048, 0.038, 1)
    body:ClearAllPoints()
    body:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 0, 0)
    body:SetPoint("BOTTOMRIGHT", container, "BOTTOMRIGHT", 0, 0)

    -- Put body frame edges on MinimizeContainer so minimizing collapses cleanly.
    local edges = {
        StrokeH(container, body, "BOTTOM", 0, 0.34, 0.24, 0.12),
        StrokeV(container, body, "LEFT", 0, 0.34, 0.24, 0.12),
        StrokeV(container, body, "RIGHT", 0, 0.34, 0.24, 0.12),
    }
    local function SyncEdges()
        local alpha = body:GetAlpha()
        for _, edge in ipairs(edges) do edge:SetAlpha(alpha) end
    end
    SyncEdges()
    hooksecurefunc(window, "UpdateBackground", SyncEdges)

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
