-- Run from the repository root: lua NativeCleanDamageMeter/tests/test_skin.lua
-- Small WoW frame/texture simulation; actual secure execution requires the game.
local cases = {}
local eventFrame

local function texture()
    local t = { alpha = 1, points = {} }
    function t:SetColorTexture(...) self.color = {...}; self.colorWrites = (self.colorWrites or 0) + 1 end
    function t:GetAlpha() return self.alpha end
    function t:SetAlpha(alpha) self.alpha = alpha end
    function t:SetPoint(...) self.points[#self.points + 1] = {...} end
    function t:ClearAllPoints() self.points = {} end
    function t:SetHeight(h) self.height = h end
    return t
end

local function window(alpha)
    local w = { Header = texture(), strokes = {}, scripts = {} }
    w.MinimizeContainer = { Background = texture() }
    local body = w.MinimizeContainer.Background
    body.alpha = alpha
    -- The Blizzard XML anchors this texture to its container's corners.
    body:SetPoint('TOPLEFT', w.MinimizeContainer, 'TOPLEFT', 0, 0)
    body:SetPoint('BOTTOMRIGHT', w.MinimizeContainer, 'BOTTOMRIGHT', 0, 0)
    function w:CreateTexture()
        local t = texture()
        self.strokes[#self.strokes + 1] = t
        return t
    end
    function w:HookScript(name, fn) self.scripts[name] = fn end
    w.Header.height = 32
    function w:SetStyle(style) self.style = style end
    return w
end

function CreateFrame(kind)
    assert(kind == 'Frame')
    local frame = { events = {} }
    function frame:SetScript(name, fn) self[name] = fn end
    function frame:RegisterEvent(event) self.events[event] = true end
    eventFrame = frame
    return frame
end

function hooksecurefunc(object, method, callback)
    local original = object[method]
    object[method] = function(...)
        original(...)
        callback(...)
    end
end

local function start(windows)
    DamageMeter = { windows = windows or {} }
    function DamageMeter:GetSessionWindow(index) return self.windows[index] end
    function DamageMeter:ForEachSessionWindow(fn)
        for _, w in pairs(self.windows) do fn(w) end
    end
    function DamageMeter:SetupSessionWindow(index, data)
        self.windows[index] = data
    end
    assert(loadfile('NativeCleanDamageMeter/NativeCleanDamageMeter.lua'))()
    eventFrame.OnEvent(eventFrame, 'PLAYER_LOGIN')
end

function cases.background_starts_below_header()
    local w = window(0.37)
    start({w})
    local body = w.MinimizeContainer.Background
    assert(#body.points == 2, 'background should have two responsive anchors')
    local top, bottom = body.points[1], body.points[2]
    assert(top[1] == 'TOPLEFT' and top[2] == w.Header and top[3] == 'BOTTOMLEFT',
        'background must begin below the header rather than cover it')
    assert(bottom[1] == 'BOTTOMRIGHT' and bottom[2] == w.MinimizeContainer and bottom[3] == 'BOTTOMRIGHT',
        'background must follow the native container bottom on resize')
    assert(body:GetAlpha() == 0.37, 'background transparency must be preserved')
end

function cases.compact_header()
    local w = window(1)
    start({w})
    assert(w.Header.height < 32 and w.Header.height >= 28, 'header should reclaim a small amount of vertical space without crowding controls')
end

function cases.late_window_reuses_skin()
    start()
    local w = window(0.4)
    DamageMeter:SetupSessionWindow(2, w)
    assert(w.Header.color and #w.strokes == 2, 'new session window was not skinned')
    w:SetStyle('Compact')
    w.MinimizeContainer.Background:SetAlpha(0.12)
    DamageMeter:SetupSessionWindow(2, w)
    eventFrame.OnEvent(eventFrame, 'PLAYER_ENTERING_WORLD')
    assert(w.Header.colorWrites == 1 and #w.strokes == 2, 'native setup or style change reapplied an unchanged skin')
    assert(w.style == 'Compact' and w.MinimizeContainer.Background:GetAlpha() == 0.12)
end

local selected = arg[1]
local count = 0
for name, test in pairs(cases) do
    if not selected or name == selected then
        test()
        count = count + 1
        print('PASS ' .. name)
    end
end
assert(count > 0, 'no matching test')
print(('PASS %d test(s)'):format(count))
