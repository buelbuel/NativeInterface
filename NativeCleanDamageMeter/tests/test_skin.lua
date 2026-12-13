-- Run from the repository root: lua NativeCleanDamageMeter/tests/test_skin.lua
-- Small WoW frame/texture simulation; actual secure execution requires the game.
local cases = {}
local eventFrame

local function texture()
    local t = { alpha = 1, points = {}, shown = true }
    function t:SetColorTexture(...) self.color = {...}; self.colorWrites = (self.colorWrites or 0) + 1; self.atlas = nil end
    function t:SetAtlas(a) self.atlas = a; self.atlasWrites = (self.atlasWrites or 0) + 1 end
    function t:SetSize(w,h) self.width,self.height=w,h end
    function t:SetVertexColor(...) self.vertexColor = {...} end
    function t:GetAlpha() return self.alpha end
    function t:SetAlpha(alpha) self.alpha = alpha end
    function t:SetPoint(...) self.points[#self.points + 1] = {...} end
    function t:ClearAllPoints() self.points = {} end
    function t:SetHeight(h) self.height = h end
    function t:SetWidth(w) self.width = w end
    function t:Hide() self.shown = false end
    function t:Show() self.shown = true end
    return t
end

local function resizeButton()
    local b = { width = 60, height = 60, points = {}, normal = texture(), highlight = texture(), pushed = texture() }
    function b:SetSize(w, h) self.width, self.height = w, h end
    function b:ClearAllPoints() self.points = {} end
    function b:SetPoint(...) self.points[#self.points + 1] = {...} end
    function b:GetNormalTexture() return self.normal end
    function b:GetHighlightTexture() return self.highlight end
    function b:GetPushedTexture() return self.pushed end
    return b
end

local function entryRow()
    local bg = texture()
    local edge = texture()
    local function label()
        return {SetShadowColor=function(self, ...) self.shadow={...} end,
            SetShadowOffset=function(self, ...) self.offset={...} end}
    end
    local bar = { Background = bg, BackgroundEdge = edge, Name=label(), Value=label(),
        barTexture="UI-HUD-CoolDownManager-Bar" }
    function bar:SetStatusBarTexture(tex) self.barTexture = tex end
    local e = { StatusBar = bar }
    function e:UpdateStyle()
        bg:SetAtlas("ui-damagemeters-bar-shadowbg")
        edge:Show()
    end
    return e
end

local function window(alpha)
    local w = { Header = texture(), strokes = {}, scripts = {}, entries = {} }
    local container = { Background = texture(), strokes = {}, ResizeButton = resizeButton(), LocalPlayerEntry = entryRow() }
    function container:CreateTexture()
        local t = texture()
        self.strokes[#self.strokes + 1] = t
        return t
    end
    local spellEntry = entryRow()
    local sourceWin = {
        Background = texture(),
        strokes = {},
        ResizeButton = resizeButton(),
        ScrollBox = {
            ForEachFrame = function(_, fn) fn(spellEntry) end,
        },
        spellEntry = spellEntry,
    }
    function sourceWin:CreateTexture()
        local t = texture()
        self.strokes[#self.strokes + 1] = t
        return t
    end
    function sourceWin:Refresh() end
    container.SourceWindow = sourceWin
    w.MinimizeContainer = container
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
    function w:SetupEntry(entry) self.entries[#self.entries + 1] = entry end
    function w:ForEachEntryFrame(fn)
        for _, e in ipairs(self.entries) do fn(e) end
    end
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
    assert(w.Header.height < 32 and w.Header.height >= 24, 'header should reclaim vertical space without crowding controls')
    assert(w.Header.atlas == "ui-damagemeters-header-bar" and #w.strokes == 0, 'header should retain native artwork')
    assert(#w.MinimizeContainer.strokes == 3, 'body should have 3 outer border strokes that collapse on minimize')
end

function cases.late_window_reuses_skin()
    start()
    local w = window(0.4)
    DamageMeter:SetupSessionWindow(2, w)
    assert(w.Header.atlas and #w.strokes == 0, 'new session window was not skinned')
    w:SetStyle('Compact')
    w.MinimizeContainer.Background:SetAlpha(0.12)
    DamageMeter:SetupSessionWindow(2, w)
    eventFrame.OnEvent(eventFrame, 'PLAYER_ENTERING_WORLD')
    assert(w.Header.atlasWrites == 1 and #w.strokes == 0, 'native setup or style change reapplied an unchanged skin')
    assert(w.style == 'Compact' and w.MinimizeContainer.Background:GetAlpha() == 0.12)
end

function cases.native_row_styles_and_resize_hit_areas_survive_skin()
    local w = window(0.5)
    start({w})
    local resize = w.MinimizeContainer.ResizeButton
    assert(resize.width == 60 and resize.height == 60)
    assert(resize.normal.width == 14 and resize.normal.height == 14)
    local row = entryRow()
    row.StatusBar.Background:SetAtlas("UI-HUD-CoolDownManager-Bar-BG")
    w:SetupEntry(row)
    assert(row.StatusBar.barTexture == "UI-HUD-CoolDownManager-Bar")
    assert(row.StatusBar.Background.atlas == "UI-HUD-CoolDownManager-Bar-BG")
    assert(row.StatusBar.Name.shadow[4] == 1 and row.StatusBar.Value.offset[2] == -1)
    row:UpdateStyle()
    assert(row.StatusBar.Background.atlas == "ui-damagemeters-bar-shadowbg" and row.StatusBar.BackgroundEdge.shown)
    local src = w.MinimizeContainer.SourceWindow
    assert(src.Background.color and #src.strokes == 4)
    assert(src.ResizeButton.width == 60 and src.ResizeButton.normal.width == 14)
    assert(src.spellEntry.StatusBar.barTexture == "UI-HUD-CoolDownManager-Bar")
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
