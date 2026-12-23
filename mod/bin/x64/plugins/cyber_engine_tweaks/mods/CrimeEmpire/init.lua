-- Crime Empire: run rackets across Night City.
-- In game: stand at a terminal spot (placed from the CET overlay) and the empire's
-- choices appear like any other interaction. The CET overlay window does the same.
-- Console helpers: GetMod("CrimeEmpire").advance(3) simulates 3 days;
-- .reset() wipes this save's empire; .placeTerminal() makes V's spot a terminal;
-- .selftest() checks the rules and prints the result; .money(50000) adds eddies;
-- .district() prints the district names the game reports where V stands.

local Config = require("modules/config")
local G = require("modules/gameapi")
local Empire = require("modules/empire")
local Terminals = require("modules/terminals")
local TerminalMenu = require("modules/terminalmenu")
local UI = require("modules/ui")
local AutoTest = require("modules/autotest")

local mod = {
    overlayOpen = false,
    timer = 0,
    status = nil,
    lastError = nil,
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

local function runSelfTest()
    local lines = Empire.selfTest()
    for _, line in ipairs(lines) do print("[CrimeEmpire] " .. tostring(line)) end
    local summary = tostring(lines[1] or "Self-test returned nothing")
    G.notify(summary)
    return not summary:find("FAIL"), summary
end

local actions = {
    advance = function(days) Empire.runDays(days or 1); return true end,
    giveMoney = function(amount) Empire.giveMoney(amount or 50000); return true end,
    selfTest = function()
        local ok, summary = runSelfTest()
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
    story = Empire.story,
    stronghold = Empire.stronghold,
    command = function(a) return Empire.command(a[1], a[2]) end,
    placeTerminal = placeTerminal,
    removeTerminal = removeTerminal,
}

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
    local ok, view = pcall(Empire.view)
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

return mod
