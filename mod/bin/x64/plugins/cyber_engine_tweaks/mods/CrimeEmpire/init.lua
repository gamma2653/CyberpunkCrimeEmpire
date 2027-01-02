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
    errors = {},       -- the last error of each place, so a repeated one is printed once
    going = nil,       -- { id, left, wait }: V on the way to a racket's spot
}

local function reportError(where, err)
    local msg = tostring(err)
    if msg ~= mod.errors[where] then
        print(string.format("[CrimeEmpire] error in %s: %s", where, msg))
        mod.errors[where] = msg
    end
end

-- For the console helpers: false, after saying why, when there is no empire to act on.
local function ready()
    local ok, reason = Empire.ready()
    if not ok then print("[CrimeEmpire] " .. reason) end
    return ok
end

local function placeTerminal()
    if not G.inSession() then return false, "Load a save first" end
    local i, saved = Terminals.add(G.player():GetWorldPosition())
    if not saved then
        return false, "The terminal works for now, but terminals.json could not be written: it will be gone after a restart.", i
    end
    G.notify("Terminal placed. Close the overlay to use it.")
    return true, nil, i
end

local function removeTerminal(i)
    local saved = Terminals.remove(i)
    TerminalMenu.close()
    if not saved then
        return false, "Removed for now, but terminals.json could not be written: the terminal will be back after a restart."
    end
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
    review = function(a) return Empire.review(a[1], a[2], a[3]) end,
    anchor = Empire.anchor,
    post = Empire.post,
    turnPost = function(a) return Empire.turnPost(a[1], a[2]) end,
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
    if not ok then
        reportError("loading terminals", err)
    elseif err then
        print("[CrimeEmpire] " .. err)   -- what was wrong with the file
    end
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
registerForEvent("onOverlayClose", function()
    mod.overlayOpen = false
    mod.status = nil
    UI.wipe = false   -- asked again next time
end)

-- What the window draws, or nil and why there is nothing (no reason: no save is loaded).
local function snapshot()
    -- The empire is V's, and so is the pocket it is paid from.
    if G.inSession() and Empire.isSomebodyElse() then
        return nil, "You are not playing as V. The empire waits until you are."
    end
    local view = Empire.view(UI.reading)
    if view then return view end
    if not G.inSession() then return nil end
    local _, why = Empire.ready()
    return nil, why
end

registerForEvent("onDraw", function()
    if not mod.overlayOpen then return end
    local ok, view, problem = pcall(snapshot)
    if not ok then
        reportError("view", view)
        view, problem = nil, "Something went wrong; see the CET console."
    end
    if view then
        view.terminals = Terminals.spots
    else
        mod.status = nil   -- it was about another save
    end
    local action = UI.draw(view, mod.status, problem)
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

mod.advance = function(days) if ready() then Empire.runDays(days or 1) end end
mod.reset = function() if ready() then Empire.reset() end end
mod.placeTerminal = function()
    local ok, reason, i = placeTerminal()
    if not ok then print("[CrimeEmpire] " .. reason) end
    return ok, reason, i
end
mod.selftest = function() runSelfTest() end
mod.money = function(amount) if ready() then Empire.giveMoney(amount or 50000) end end
mod.district = function()
    local v = Empire.view()
    print("[CrimeEmpire] district: " .. tostring(v and v.district or "no save loaded"))
end

mod.playtest = function(name) Playtest.start(name) end
mod.notes = function() Playtest.notes() end
-- How things stand with CyberBane (Bane.reds), for when the two disagree.
mod.bane = function()
    if ready() then print("[CrimeEmpire] " .. tostring(Empire.system():RunCommand(18, "bane_report"))) end
end
-- For a playtest beside CyberBane: GetMod("CrimeEmpire").anger("tyger") lowers that gang's standing there.
mod.anger = function(gang)
    if ready() then print("[CrimeEmpire] " .. tostring(Empire.system():RunCommand(18, "bane_anger:" .. tostring(gang)))) end
end

return mod
