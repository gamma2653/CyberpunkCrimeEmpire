-- The in-world menu: when V stands at a terminal spot, the empire's choices appear
-- like any other interaction. Scroll to pick, use key to confirm.
-- Away from a terminal, the same kind of menu shows what a feature offers V on the
-- spot (its rows for the page "prompt").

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

-- Pages made of the features' rows; on the main page while they have any.
local ROW_PAGES = {
    { page = "inbox", title = "Messages" },
    { page = "crew", title = "Crew" },
    { page = "turf", title = "Turf" },
    { page = "money", title = "Money" },
}

-- Long text would run off the screen. Never cuts a character in half.
local function cut(text, max)
    if #text <= max then return text end
    return (text:sub(1, max):gsub("[\192-\255][\128-\191]*$", "")) .. "..."
end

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

    add(string.format("Collect takings (E$%s)", v.takingsText), v.takings <= 0, function()
        result(Empire.collect()); TM.render(true)
    end)
    add(string.format("Pay off NCPD, heat -%d (E$%s)", v.bribeHeatDrop, fmt(v.bribeCost)), v.heat <= 0, function()
        result(Empire.bribe()); TM.render(true)
    end)
    add("Rackets", false, function() TM.page = "rackets"; TM.render(false) end)
    for _, p in ipairs(ROW_PAGES) do
        if #v.rows[p.page] > 0 then
            add(p.title, false, function() TM.page = p.page; TM.render(false) end)
        end
    end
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

    local title = string.format("Rackets   Street Cred %d   Bankroll E$%s", v.cred, v.bankText)
    return Menu.createHub(title, choices), cbs
end

-- A page of the features' rows: a choice for each button, or just the text.
local function buildRows(rows, title)
    local choices, cbs = {}, {}
    local function add(text, inactive, cb)
        table.insert(choices, Menu.createChoice(text, inactive))
        table.insert(cbs, cb or function() end)
    end

    for _, row in ipairs(rows) do
        if #row.buttons == 0 then add(cut(row.text, 90), true) end
        for _, b in ipairs(row.buttons) do
            local text = cut(b.label .. ": " .. row.text, 90)
            if b.enabled then
                add(text, false, function()
                    result(Empire.command(row.owner, b.command)); TM.render(true)
                end)
            else
                add(text, true)
            end
        end
    end
    add("Back", false, function() TM.page = "main"; TM.render(false) end)
    return Menu.createHub(title, choices), cbs
end

-- Rebuild the current page. keepIndex keeps the selected row (after an action).
function TM.render(keepIndex)
    local v = Empire.view(TM.page == "inbox")
    if not v then Menu.hide(); return end
    local hub, cbs
    if TM.page == "rackets" then
        hub, cbs = buildRackets(v)
    else
        for _, p in ipairs(ROW_PAGES) do
            if TM.page == p.page then hub, cbs = buildRows(v.rows[p.page], p.title) end
        end
        if not hub then hub, cbs = buildMain(v) end
    end
    Menu.show(hub, cbs, keepIndex)
end

-- ---- the prompt, away from a terminal --------------------------------------

local prompt = {
    timer = 0,
    shown = nil, -- what is on screen now, to notice when it changes
    later = {},  -- rows V put off, until they change or go away
}

function TM.close()
    Menu.hide()
    TM.page = "main"
    prompt.shown = nil
end

local function rowKey(row) return row.owner .. ":" .. row.text end

local function checkPrompt()
    local rows = Empire.rows("prompt")
    local offered = {}
    for _, row in ipairs(rows) do offered[rowKey(row)] = true end
    for key in pairs(prompt.later) do
        if not offered[key] then prompt.later[key] = nil end
    end

    local pick = nil
    for _, row in ipairs(rows) do
        if not prompt.later[rowKey(row)] then
            pick = row
            break
        end
    end
    if not pick then
        if prompt.shown then TM.close() end
        return
    end

    local key = rowKey(pick)
    local seen = key
    local choices, cbs = {}, {}
    -- Every choice takes the menu down, then looks for the next thing to ask.
    local function add(text, cb)
        table.insert(choices, Menu.createChoice(text, false))
        table.insert(cbs, function()
            TM.close()
            cb()
            checkPrompt()
        end)
    end
    for _, b in ipairs(pick.buttons) do
        if b.enabled then
            seen = seen .. "|" .. b.label .. "|" .. b.command
            add(cut(b.label, 90), function() result(Empire.command(pick.owner, b.command)) end)
        end
    end
    add("Later", function() prompt.later[key] = true end)

    if prompt.shown == seen then return end
    prompt.shown = seen
    -- The game draws the title on one line that grows out of the screen: names only.
    local title = pick.title
    if title == nil or title == "" then title = pick.text end
    Menu.show(Menu.createHub(cut(title, 60), choices), cbs, false)
end

-- Call every frame.
function TM.update(delta)
    Menu.update()

    prompt.timer = prompt.timer + delta
    TM.timer = TM.timer + delta
    if TM.timer < Config.terminal.checkInterval then return end
    TM.timer = 0

    if not G.inSession() then
        TM.close()
        prompt.later = {}
        return
    end

    local here = Terminals.at(G.player():GetWorldPosition())
    if here == nil then
        if not prompt.shown then TM.close() end
        TM.dismissed = false
        if prompt.timer >= Config.prompt.checkInterval then
            prompt.timer = 0
            checkPrompt()
        end
        return
    end
    -- One menu at a time: at a terminal, its own.
    if prompt.shown then TM.close() end
    if TM.dismissed or Menu.shown then return end
    TM.page = "main"
    TM.render(false)
end

function TM.init()
    Menu.init()
end

return TM
