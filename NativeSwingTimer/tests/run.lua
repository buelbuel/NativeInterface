-- Run from the NativeSwingTimer directory: lua tests/run.lua
local out = print
local H = dofile("tests/harness.lua")
local tests, failures = 0, 0
local main, off, ranged = 0, 1, 2 -- Enum.PlayerSwingType in Forever

local function test(name, run)
    tests = tests + 1
    H.Reset()
    dofile("NativeSwingTimer.lua")
    local ok, err = pcall(run)
    if not ok then failures = failures + 1 end
    out((ok and "PASS " or "FAIL ") .. name .. (err and ("\n     " .. err) or ""))
end

local function bar(kind) return H.bars[kind + 1] end
local function swing(kind, duration) H.Fire("PLAYER_SWING", duration, kind) end
local function ticking() return H.timer:GetScript("OnUpdate") ~= nil end
local function eq(actual, expected)
    assert(actual == expected, ("expected %s, got %s"):format(tostring(expected), tostring(actual)))
end
local function near(actual, expected)
    assert(math.abs(actual - expected) < 0.06, ("expected ~%.2f, got %.2f"):format(expected, actual))
end

test("native payload starts each hand independently", function()
    swing(off, 1.8)
    eq(bar(main):IsShown(), false)
    eq(bar(off).max, 1.8)
    swing(ranged, 2.9)
    eq(bar(ranged).max, 2.9)
    swing(main, 2.6)
    eq(bar(main).max, 2.6)
end)

test("countdown expires with no idle OnUpdate", function()
    eq(ticking(), false)
    swing(main, 2.6)
    eq(ticking(), true)
    H.Advance(1)
    near(bar(main).value, 1.6)
    H.Advance(1.7)
    eq(bar(main):IsShown(), false)
    eq(ticking(), false)
end)

test("unreadable or invalid swing payloads are ignored", function()
    swing(main, H.Secret())
    swing(H.Secret(), 2.6)
    swing(99, 2.6)
    swing(main, 0)
    swing(off, 999)
    eq(H.timer:IsShown(), false)
    eq(ticking(), false)
end)

test("weapon change restarts only running timers using current speeds", function()
    swing(main, 2.6)
    swing(ranged, 2.9)
    H.Advance(0.5)
    H.speeds.main, H.speeds.ranged = 2, 2.3
    H.Fire("WEAPON_SLOT_CHANGED")
    eq(bar(main).value, 2)
    eq(bar(ranged).value, 2.3)
    eq(bar(off):IsShown(), false)
    H.Advance(0.5)
    near(bar(main).value, 1.5)
end)

test("weapon change clears a removed off-hand weapon", function()
    swing(off, 1.8)
    H.speeds.off = nil
    H.Fire("WEAPON_SLOT_CHANGED")
    eq(bar(off):IsShown(), false)
    eq(ticking(), false)
end)

test("idle weapon change does not start a timer", function()
    H.Fire("WEAPON_SLOT_CHANGED")
    eq(H.timer:IsShown(), false)
    eq(ticking(), false)
end)

test("secret speed leaves the last readable countdown alone", function()
    swing(main, 2.6)
    H.Advance(0.5)
    local before = bar(main).value
    H.speeds.main = H.Secret()
    H.Fire("WEAPON_SLOT_CHANGED")
    eq(bar(main).value, before)
    H.Advance(2.2)
    eq(bar(main):IsShown(), false)
end)

test("haste keeps the current countdown; next swing uses its reported duration", function()
    swing(main, 2.6)
    H.Advance(1)
    H.speeds.main = 1.3
    H.Fire("UNIT_ATTACK_SPEED", "player")
    near(bar(main).value, 1.6)
    eq(bar(main).max, 2.6)
    swing(main, 1.3)
    eq(bar(main).max, 1.3)
    eq(bar(main).value, 1.3)
end)

test("unit inventory changes only clear a missing player weapon", function()
    swing(off, 1.8)
    swing(main, 2.6)
    H.Advance(0.5)
    H.speeds.off = nil
    H.Fire("UNIT_INVENTORY_CHANGED", "target")
    eq(bar(off):IsShown(), true)
    H.Fire("UNIT_INVENTORY_CHANGED", "player")
    eq(bar(off):IsShown(), false)
    near(bar(main).value, 2.1)
end)

test("speed update clears a now-unavailable ranged weapon", function()
    swing(ranged, 2.9)
    H.speeds.ranged = 0
    H.Fire("UNIT_ATTACK_SPEED", "player")
    eq(bar(ranged):IsShown(), false)
    eq(ticking(), false)
end)

test("stopping melee clears both hands without clearing ranged", function()
    swing(main, 2.6)
    swing(off, 1.8)
    swing(ranged, 2.9)
    H.Fire("PLAYER_LEAVE_COMBAT")
    eq(bar(main):IsShown(), false)
    eq(bar(off):IsShown(), false)
    eq(bar(ranged):IsShown(), true)
    eq(ticking(), true)
end)

test("stopping auto-repeat clears only the ranged timer", function()
    swing(off, 1.8)
    swing(ranged, 2.9)
    H.Fire("STOP_AUTOREPEAT_SPELL")
    eq(bar(ranged):IsShown(), false)
    eq(bar(off):IsShown(), true)
    eq(ticking(), true)
end)

test("stop events do not start a new cycle", function()
    swing(main, 2.6)
    H.Fire("PLAYER_LEAVE_COMBAT")
    H.Advance(0.5)
    eq(H.timer:IsShown(), false)
    eq(ticking(), false)
end)

test("death, world entry, and leaving combat clear timers", function()
    for _, event in ipairs({ "PLAYER_DEAD", "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED" }) do
        swing(main, 2.6)
        H.Fire(event)
        eq(H.timer:IsShown(), false)
        eq(ticking(), false)
    end
end)

test("preview is static and lock hides it", function()
    swing(main, 2.6)
    SlashCmdList.NATIVESWINGTIMER("unlock")
    swing(ranged, 2.9)
    H.Fire("WEAPON_SLOT_CHANGED")
    for _, kind in ipairs({ main, off, ranged }) do
        eq(bar(kind):IsShown(), true)
        eq(bar(kind).value, 0.7)
    end
    eq(ticking(), false)
    SlashCmdList.NATIVESWINGTIMER("lock")
    eq(H.timer:IsShown(), false)
end)

out(("%d tests, %d failed"):format(tests, failures))
os.exit(failures == 0 and 0 or 1)
