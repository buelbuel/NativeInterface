-- Appearance only. Blizzard owns all swing behavior and Edit Mode settings.
local WHITE = "Interface\\Buttons\\WHITE8X8"
local BORDER = "Interface\\AddOns\\NativeSwingTimer\\Border.tga"

local function Skin(frame, r, g, b)
    local bar = frame.StatusBar
    local fill = bar:GetStatusBarTexture()
    frame.Background:SetColorTexture(0.055, 0.045, 0.035, 1)

    -- Slice the original border region so its edge stays thin when resized.
    local border = frame.Border
    border:SetTexture(BORDER)
    border:SetTextureSliceMargins(1, 1, 1, 1)
    border:SetTextureSliceMode(Enum.UITextureSliceMode.Stretched)
    border:SetVertexColor(0.58, 0.42, 0.25)

    fill:SetColorTexture(r, g, b, 1)
    local pip = bar.Pip
    pip:SetColorTexture(0.91, 0.80, 0.61, 1)
    pip:SetWidth(2)
    pip:ClearAllPoints()
    pip:SetPoint("TOPRIGHT", fill, "TOPRIGHT")
    pip:SetPoint("BOTTOMRIGHT", fill, "BOTTOMRIGHT")

    -- Blizzard still shows/hides this region alongside the title.
    local shadow = bar.TypeLabelShadow
    shadow:SetTexture(WHITE)
    shadow:SetGradient("HORIZONTAL", CreateColor(0, 0, 0, 0.30), CreateColor(0, 0, 0, 0))
    shadow:ClearAllPoints()
    shadow:SetPoint("TOPLEFT", bar, "TOPLEFT")
    shadow:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT")
end

local function Install()
    if not (SwingTimerMainHandFrame and SwingTimerOffHandFrame and SwingTimerRangedFrame) then return false end
    Skin(SwingTimerMainHandFrame, 0.58, 0.40, 0.21)
    Skin(SwingTimerOffHandFrame, 0.29, 0.40, 0.50)
    Skin(SwingTimerRangedFrame, 0.32, 0.46, 0.28)
    return true
end

if not Install() then
    local loader = CreateFrame("Frame")
    loader:RegisterEvent("ADDON_LOADED")
    loader:SetScript("OnEvent", function(self, _, addon)
        if addon == "Blizzard_SwingTimer" and Install() then
            self:UnregisterEvent("ADDON_LOADED")
            self:SetScript("OnEvent", nil)
        end
    end)
end
