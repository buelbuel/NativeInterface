-- Run from the repository root: lua NativeUI_DamageMeter/tests/test_skin.lua
-- Small WoW frame/texture simulation; actual secure execution requires the game.
local cases = {}
local eventFrame

function CreateColor(...) return {...} end
ScrollUtil = {AddAcquiredFrameCallback=function(box,cb) box.acquired=cb end}
local function texture()
    local t = { alpha = 1, points = {}, shown = true }
    function t:SetTexture(path) self.path=path end
    function t:SetGradient(...) self.gradient={...} end
    function t:SetAllPoints(parent) self.all=parent end
    function t:SetShadowColor(...) self.shadow={...} end
    function t:SetShadowOffset(...) self.offset={...} end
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
    local bar = { Background = bg, BackgroundEdge = edge, Name=texture(), Value=texture(),
        barTexture="UI-HUD-CoolDownManager-Bar" }
    function bar:GetStatusBarTexture() return bg end
    function bar:CreateTexture()
        assert(not self.shade,"pooled row duplicated its overlay")
        self.shade=texture()
        return self.shade
    end
    function bar:SetStatusBarTexture(tex) self.barTexture = tex end
    local e = { StatusBar = bar }
    function e:UpdateStyle()
        bar.Name:ClearAllPoints()
        bar.Name:SetPoint("RIGHT",bar.Value,"LEFT",-25,0)
        bg:SetAtlas("ui-damagemeters-bar-shadowbg")
        edge:Show()
    end
    return e
end

local function window(alpha)
    local w = { Header = texture(), strokes = {}, scripts = {}, entries = {} }
    w.Header.atlas="ui-damagemeters-header-bar"
    w.SessionTimer=texture()
    w.SessionDropdown={SessionName=texture()}
    w.DamageMeterTypeDropdown={TypeName=texture()}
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
    function sourceWin:IsRightSide() return self.right end
    function sourceWin:AnchorToSessionWindow(right) self.right=right end
    container.SourceWindow = sourceWin
    w.MinimizeContainer = container
    local body = w.MinimizeContainer.Background
    function w:UpdateBackground(a) body:SetAlpha(a) end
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
    dofile('tests/core.lua')()
    assert(loadfile('NativeUI_DamageMeter/NativeUI_DamageMeter.lua'))()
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
    assert(w.Header.atlas == "ui-damagemeters-header-bar" and #w.strokes == 1, 'header should retain native artwork')
    assert(#w.MinimizeContainer.strokes == 3, 'body should have 3 outer border strokes that collapse on minimize')
end

function cases.late_window_reuses_skin()
    start()
    local w = window(0.4)
    DamageMeter:SetupSessionWindow(2, w)
    assert(w.Header.atlas and #w.strokes == 1, 'new session window was not skinned')
    w:SetStyle('Compact')
    w.MinimizeContainer.Background:SetAlpha(0.12)
    DamageMeter:SetupSessionWindow(2, w)
    eventFrame.OnEvent(eventFrame, 'PLAYER_ENTERING_WORLD')
    assert(not w.Header.atlasWrites and #w.strokes == 1, 'native setup or style change reapplied an unchanged skin')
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

function cases.source_reflow_and_acquisition()
    local w=window(0.7)
    start({w})
    local src=w.MinimizeContainer.SourceWindow
    local button=src.ResizeButton
    src:AnchorToSessionWindow(false)
    assert(button.normal.points[1][1]=="BOTTOMLEFT" and button.pushed.points[1][4]>0)
    src:AnchorToSessionWindow(true)
    assert(button.normal.points[1][1]=="BOTTOMRIGHT" and #button.points==0)
    local row=entryRow()
    local box=src.ScrollBox
    box:acquired(row)
    row:UpdateStyle()
    box:acquired(row)
    local bar=row.StatusBar
    local right=bar.Name.points[#bar.Name.points]
    assert(right[2]==bar.Value and right[4]==-8)
    assert(bar.shade.gradient and bar.shade.all==bar and bar.Value.shadow)
end

function cases.chrome_respects_background_slider()
    local w=window(0.3)
    start({w})
    assert(w.SessionTimer.shadow and w.SessionDropdown.SessionName.shadow)
    for _,alpha in ipairs({0,0.65,1}) do
        w:UpdateBackground(alpha)
        for _,edge in ipairs(w.MinimizeContainer.strokes) do assert(edge.alpha==alpha) end
    end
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
