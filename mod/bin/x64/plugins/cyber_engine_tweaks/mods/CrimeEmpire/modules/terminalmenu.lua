-- The in-world menu: when V stands at a terminal spot, the empire's choices appear
-- like any other interaction. Scroll to pick, use key to confirm.

local Config = require("modules/config")
local G = require("modules/gameapi")
local Empire = require("modules/empire")
local Terminals = require("modules/terminals")
local Menu = require("modules/choicemenu")

local TM = {
    page = "main",
    dismissed = false, -- "Close" picked; stays closed until V steps away
    timer = 0,
}

local fmt = Empire.fmt

-- Successful actions already show their own message (the redscript system does that).
local function result(ok, reason)
    if not ok and reason then
        G.notify(reason)
    end
end

local function buildMain(v)
    local choices, cbs = {}, {}
    local function add(text, inactive, cb)
        table.insert(choices, Menu.createChoice(text, inactive))
        table.insert(cbs, cb or function() end)
    end

    add(string.format("Collect takings (E$%s)", fmt(v.takings)), v.takings <= 0, function()
        result(Empire.collect()); TM.render(true)
    end)
    add(string.format("Pay off NCPD, heat -%d (E$%s)", v.bribeHeatDrop, fmt(v.bribeCost)), v.heat <= 0, function()
        result(Empire.bribe()); TM.render(true)
    end)
    add("Rackets", false, function() TM.page = "rackets"; TM.render(false) end)
    add("Close", false, function() TM.dismissed = true; Menu.hide() end)

    local title = string.format("Operations   E$%s/day   Heat %d/%d", fmt(v.perDay), v.heat, v.heatMax)
    return Menu.createHub(title, choices), cbs
end

local function buildRackets(v)
    local choices, cbs = {}, {}
    local function add(text, inactive, cb)
        table.insert(choices, Menu.createChoice(text, inactive))
        table.insert(cbs, cb or function() end)
    end

    for _, row in ipairs(v.businesses) do
        local b = row.def
        if row.level > 0 and row.upgradeCost then
            add(string.format("Expand %s to level %d (E$%s)", b.name, row.level + 1, fmt(row.upgradeCost)), false, function()
                result(Empire.upgrade(b.id)); TM.render(true)
            end)
        elseif row.level > 0 then
            add(string.format("%s (level %d)", b.name, row.level), true)
        elseif row.locked then
            add(string.format("%s (needs Street Cred %d)", b.name, b.cred), true)
        else
            add(string.format("Take over %s (E$%s)", b.name, fmt(b.cost)), false, function()
                result(Empire.buy(b.id)); TM.render(true)
            end)
        end
    end
    add("Back", false, function() TM.page = "main"; TM.render(false) end)

    local title = string.format("Rackets   Street Cred %d   E$%s", v.cred, fmt(v.money))
    return Menu.createHub(title, choices), cbs
end

-- Rebuild the current page. keepIndex keeps the selected row (after an action).
function TM.render(keepIndex)
    local v = Empire.view()
    if not v then Menu.hide(); return end
    local hub, cbs
    if TM.page == "rackets" then
        hub, cbs = buildRackets(v)
    else
        hub, cbs = buildMain(v)
    end
    Menu.show(hub, cbs, keepIndex)
end

function TM.close()
    Menu.hide()
    TM.page = "main"
end

-- Call every frame.
function TM.update(delta)
    Menu.update()

    TM.timer = TM.timer + delta
    if TM.timer < Config.terminal.checkInterval then return end
    TM.timer = 0

    if not G.inSession() or #Terminals.spots == 0 then
        TM.close()
        return
    end

    local here = Terminals.at(G.player():GetWorldPosition())
    if here == nil then
        TM.close()
        TM.dismissed = false
        return
    end
    if TM.dismissed or Menu.shown then return end
    TM.page = "main"
    TM.render(false)
end

function TM.init()
    Menu.init()
end

return TM
