-- Only the game-facing UI and event API are mocked; the real addon is loaded by the suite.
local H = {}
local noop = function() end
local methods = {}
for _, name in ipairs({
    "SetSize", "SetPoint", "ClearAllPoints", "SetMovable", "SetClampedToScreen",
    "SetStatusBarTexture", "SetStatusBarColor", "SetHeight", "SetAllPoints",
    "SetColorTexture", "SetBackdrop", "SetBackdropBorderColor", "EnableMouse",
    "RegisterForDrag",
}) do methods[name] = noop end

function methods:SetScript(name, fn) self.scripts[name] = fn end
function methods:GetScript(name) return self.scripts[name] end
function methods:RegisterEvent(name) self.events[name] = true end
function methods:RegisterUnitEvent(name, unit) self.events[name] = unit end
function methods:Show() self.shown = true end
function methods:Hide() self.shown = false end
function methods:IsShown() return self.shown end
function methods:SetShown(shown) self.shown = shown end
function methods:SetValue(value) self.value = value end
function methods:SetMinMaxValues(_, max) self.max = max end
function methods:CreateTexture() return setmetatable({}, { __index = methods }) end

local function createFrame(kind, name, parent)
    local frame = setmetatable({
        kind = kind, name = name, parent = parent, events = {}, scripts = {}, shown = true,
    }, { __index = methods })
    H.frames[#H.frames + 1] = frame
    if name == "NativeSwingTimerFrame" then H.timer = frame end
    if kind == "StatusBar" then H.bars[#H.bars + 1] = frame end
    return frame
end

-- Stock Lua cannot create real secret numbers; a proxy traps numeric comparisons.
local function rejectComparison() error("secret value was compared") end
local secret = { __lt = rejectComparison, __le = rejectComparison }
function H.Secret() return setmetatable({}, secret) end

function H.Fire(event, ...)
    for _, frame in ipairs(H.frames) do
        local filter = frame.events[event]
        if filter == true or (filter and filter == (...)) then
            frame.scripts.OnEvent(frame, event, ...)
        end
    end
end

function H.Advance(seconds)
    local step = 1 / 60
    for _ = 1, math.floor(seconds / step) do
        H.now = H.now + step
        for _, frame in ipairs(H.frames) do
            if frame.shown and frame.scripts.OnUpdate then frame.scripts.OnUpdate(frame, step) end
        end
    end
end

function H.Reset()
    H.frames, H.bars, H.timer = {}, {}, nil
    H.now = 1000
    H.speeds = { main = 2.6, off = 1.8, ranged = 2.9 }
    UIParent = createFrame("Frame", "UIParent")
    NativeSwingTimerDB = nil
    SlashCmdList = {}
    InCombatLockdown = function() return false end
    GetTime = function() return H.now end
    issecretvalue = function(v) return getmetatable(v) == secret end
    UnitAttackSpeed = function(unit)
        assert(unit == "player", "only player speeds can be read")
        return H.speeds.main, H.speeds.off, H.speeds.ranged
    end
    Enum = { PlayerSwingType = { MainHand = 0, OffHand = 1, Ranged = 2 } }
    CreateFrame = createFrame
    print = noop
end

return H
