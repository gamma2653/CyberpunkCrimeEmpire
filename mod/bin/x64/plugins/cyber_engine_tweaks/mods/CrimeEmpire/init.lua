-- Crime Empire: run rackets across Night City.
-- In game: stand at a terminal spot (placed from the CET overlay) and the empire's
-- choices appear like any other interaction. The CET overlay window does the same.
-- Console helpers: GetMod("CrimeEmpire").advance(3) simulates 3 days;
-- .reset() wipes this save's empire; .placeTerminal() makes V's spot a terminal;
-- .selftest() checks the rules and prints the result; .money(50000) adds to the bankroll;
-- .district() prints the district names the game reports where V stands;
-- .playtest() lists setups for playtesting, .notes() prints a line for the notes.

local Config = require("modules/config")
local G = require("modules/gameapi")
local Empire = require("modules/empire")
local Terminals = require("modules/terminals")
local TerminalMenu = require("modules/terminalmenu")
local UI = require("modules/ui")
local AutoTest = require("modules/autotest")
local Playtest = require("modules/playtest")

local mod = {
    overlayOpen = false,
    timer = 0,
    status = nil,
    lastError = nil,
    going = nil,       -- { id, left, wait }: V on the way to a racket's spot
}

local function reportError(where, err)
    local msg = tostring(err)
    if msg ~= mod.lastError then
        print(string.format("[CrimeEmpire] error in %s: %s", where, msg))
        mod.lastError = msg
    end
end

local function placeTerminal()
    if not G.inSession() then return false, "Load a save first" end
    local i = Terminals.add(G.player():GetWorldPosition())
    G.notify("Terminal placed. Close the overlay to use it.")
    return true, nil, i
end

local function removeTerminal(i)
    Terminals.remove(i)
    TerminalMenu.close()
    return true
end

local function runSelfTest(group)
    local lines = Empire.selfTest(group)
    for _, line in ipairs(lines) do print("[CrimeEmpire] " .. tostring(line)) end
    local summary = tostring(lines[1] or "Self-test returned nothing")
    G.notify(summary)
    return not summary:find("FAIL"), summary
end

-- The ground there may not be loaded yet: keep V at the spot for a few seconds.
local function goTo(id)
    local ok, reason = Empire.go(id)
    if ok then mod.going = { id = id, left = 4, wait = 0.25 } end
    return ok, reason
end

local function keepGoing(delta)
    local g = mod.going
    if not g then return end
    g.left = g.left - delta
    g.wait = g.wait - delta
    if g.wait > 0 then return end
    g.wait = 0.25
    if g.left <= 0 or not G.inSession() or not Empire.go(g.id) then mod.going = nil end
end

local function printFacts()
    for _, text in ipairs(Empire.facts()) do print("[CrimeEmpire] " .. tostring(text)) end
    return false, "Printed to the CET console."
end

local actions = {
    advance = function(days) Empire.runDays(days or 1); return true end,
    giveMoney = function(amount) Empire.giveMoney(amount or 50000); return true end,
    selfTest = function(group)
        local ok, summary = runSelfTest(group)
        return ok, summary
    end,
    buy = Empire.buy,
    upgrade = Empire.upgrade,
    collect = Empire.collect,
    bribe = Empire.bribe,
    mark = Empire.mark,
    attack = function(a) return Empire.attack(a[1], a[2]) end,
    lose = Empire.lose,
    restore = Empire.restore,
    abortFight = Empire.abortFight,
    war = Empire.war,
    anotherWar = Empire.anotherWar,
    story = Empire.story,
    stronghold = Empire.stronghold,
    wash = Empire.wash,
    drawClean = Empire.drawClean,
    set = function(a) return Empire.set(a[1], a[2], a[3]) end,
    go = goTo,
    showPosts = Empire.showPosts,
    hidePosts = Empire.hidePosts,
    verdict = function(a) return Empire.verdict(a[1], a[2]) end,
    anchor = Empire.anchor,
    post = Empire.post,
    clearPosts = Empire.clearPosts,
    exportSpots = function() local ok, why = Empire.exportSpots(); return ok, why or "Written to spots.txt" end,
    facts = printFacts,
    reset = Empire.reset,
    command = function(a) return Empire.command(a[1], a[2]) end,
    placeTerminal = placeTerminal,
    removeTerminal = removeTerminal,
}

-- The lieutenants' pictures on V's phone. The sheet is archive/pc/mod/CrimeEmpire.archive;
-- Calls.reds falls back to the game's "unknown" picture when a record is missing.
local function addPortraits()
    for _, id in ipairs({ "brick", "kenji", "static", "june" }) do
        local name = "PhoneAvatars.CrimeEmpire_" .. id
        TweakDB:CloneRecord(name, "PhoneAvatars.Avatar_Unknown")
        TweakDB:SetFlat(name .. ".atlasResourcePath", "crimeempire\\portraits.inkatlas")
        TweakDB:SetFlat(name .. ".atlasPartName", id)
    end
end

registerForEvent("onTweak", function()
    local ok, err = pcall(addPortraits)
    if not ok then reportError("adding portraits", err) end
end)

registerForEvent("onInit", function()
    pcall(function() math.randomseed(os.time()) end)
    local ok, err = pcall(Terminals.load)
    if not ok then reportError("loading terminals", err) end
    ok, err = pcall(TerminalMenu.init)
    if not ok then reportError("terminal menu init", err) end
    ok, err = pcall(AutoTest.init)
    if not ok then reportError("autotest init", err) end
    print(string.format("[CrimeEmpire] %s loaded; %d terminal spot(s)", Config.version, #Terminals.spots))
end)

registerForEvent("onUpdate", function(delta)
    local ok, err = pcall(TerminalMenu.update, delta)
    if not ok then reportError("terminal menu", err) end

    ok, err = pcall(keepGoing, delta)
    if not ok then
        mod.going = nil
        reportError("going to a racket", err)
    end

    if AutoTest.active then
        ok, err = pcall(AutoTest.update, delta)
        if not ok then AutoTest.fail("script error: " .. tostring(err)) end
    end

    mod.timer = mod.timer + delta
    if mod.timer < Config.tickInterval then return end
    local elapsed = mod.timer
    mod.timer = 0
    ok, err = pcall(Empire.tick, elapsed)
    if not ok then reportError("tick", err) end
end)

registerForEvent("onShutdown", function()
    pcall(TerminalMenu.close)
end)

registerForEvent("onOverlayOpen", function() mod.overlayOpen = true end)
registerForEvent("onOverlayClose", function() mod.overlayOpen = false end)

registerForEvent("onDraw", function()
    if not mod.overlayOpen then return end
    local ok, view = pcall(Empire.view, UI.reading)
    if not ok then
        reportError("view", view)
        view = nil
    end
    if view then view.terminals = Terminals.spots end
    local action = UI.draw(view, mod.status)
    if action then
        local fn = actions[action.kind]
        local ok2, done, reason = pcall(fn, action.id)
        if not ok2 then
            reportError(action.kind, done)
            mod.status = "Something went wrong; see the CET console."
        elseif done then
            mod.status = nil
        else
            mod.status = reason
        end
    end
end)

mod.advance = function(days) Empire.runDays(days or 1) end
mod.reset = function() Empire.reset() end
mod.placeTerminal = function() return placeTerminal() end
mod.selftest = function() runSelfTest() end
mod.money = function(amount) Empire.giveMoney(amount or 50000) end
mod.district = function()
    local v = Empire.view()
    print("[CrimeEmpire] district: " .. tostring(v and v.district or "no save loaded"))
end

mod.playtest = function(name) Playtest.start(name) end
mod.notes = function() Playtest.notes() end
-- How things stand with CyberBane (Bane.reds), for when the two disagree.
mod.bane = function() print("[CrimeEmpire] " .. tostring(Empire.system():RunCommand(18, "bane_report"))) end
-- For a playtest beside CyberBane: GetMod("CrimeEmpire").anger("tyger") lowers that gang's standing there.
mod.anger = function(gang) print("[CrimeEmpire] " .. tostring(Empire.system():RunCommand(18, "bane_anger:" .. tostring(gang)))) end

return mod
