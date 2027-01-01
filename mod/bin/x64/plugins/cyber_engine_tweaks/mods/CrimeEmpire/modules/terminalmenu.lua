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
    dismissed = false, -- "Close" picked; stays closed until V steps away or loads a save
    timer = 0,
    list = nil,        -- the page on screen (see newList), to notice when it changes
    age = 0,           -- seconds since that was last compared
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

-- A page before it is drawn: plain texts, so that two can be compared. Returns it and
-- a function that adds a choice. id: what the choice does, where its text may not tell.
local function newList()
    local list = { title = "", texts = {}, ids = {}, off = {}, cbs = {} }
    return list, function(text, inactive, cb, id)
        table.insert(list.texts, text)
        table.insert(list.ids, id or text)
        table.insert(list.off, inactive and true or false)
        table.insert(list.cbs, cb or function() end)
    end
end

local function sameList(a, b)
    if a.title ~= b.title or #a.texts ~= #b.texts then return false end
    for i, text in ipairs(a.texts) do
        if text ~= b.texts[i] or a.ids[i] ~= b.ids[i] or a.off[i] ~= b.off[i] then return false end
    end
    return true
end

-- Where the choice at a place in the old list is in the new one: the one that does the
-- same, else the one that reads the same, else whatever is at that place now.
local function follow(old, new, at)
    for _, field in ipairs({ "ids", "texts" }) do
        local on = old[field][at]
        if on == nil or new[field][at] == on then return at end
        for i, other in ipairs(new[field]) do
            if other == on then return i end
        end
    end
    return at
end

local function buildMain(v)
    local list, add = newList()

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

    list.title = string.format("Operations   E$%s/day   Heat %d/%d", fmt(v.perDay), v.heat, v.heatMax)
    return list
end

local function buildRackets(v)
    local list, add = newList()

    for _, row in ipairs(v.businesses) do
        local b = row.def
        if row.held then
            add(string.format("%s: %s", b.name, row.state), true)
        elseif row.level > 0 and row.upgradeCost then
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

    list.title = string.format("Rackets   Street Cred %d   Bankroll E$%s", v.cred, v.bankText)
    return list
end

-- A page of the features' rows: a choice for each button, or just the text.
local function buildRows(rows, title)
    local list, add = newList()

    for _, row in ipairs(rows) do
        if #row.buttons == 0 then add(cut(row.text, 90), true) end
        for _, b in ipairs(row.buttons) do
            local text = cut(b.label .. ": " .. row.text, 90)
            -- Two messages can read the same once cut; their commands differ.
            local id = row.owner .. ":" .. tostring(b.command)
            if b.enabled then
                add(text, false, function()
                    result(Empire.command(row.owner, b.command)); TM.render(true)
                end, id)
            else
                add(text, true, nil, id)
            end
        end
    end
    add("Back", false, function() TM.page = "main"; TM.render(false) end)
    list.title = title
    return list
end

-- The current page as it would be now, or nil without an empire.
local function build()
    local v = Empire.view(TM.page == "inbox")
    if not v then return nil end
    if TM.page == "rackets" then return buildRackets(v) end
    for _, p in ipairs(ROW_PAGES) do
        if TM.page == p.page then return buildRows(v.rows[p.page], p.title) end
    end
    return buildMain(v)
end

local function show(list, keepIndex)
    local choices = {}
    for i, text in ipairs(list.texts) do
        table.insert(choices, Menu.createChoice(text, list.off[i]))
    end
    TM.list = list
    TM.age = 0
    Menu.show(Menu.createHub(list.title, choices), list.cbs, keepIndex)
end

-- Rebuild the current page. keepIndex keeps the selected row (after an action).
function TM.render(keepIndex)
    local list = build()
    if not list then Menu.hide(); return end
    show(list, keepIndex)
end

-- Days pass and texts arrive while V stands there: draw the page again when it has changed.
local function refresh()
    TM.age = 0
    local list = build()
    if not list then Menu.hide(); return end
    if TM.list then
        if sameList(TM.list, list) then return end
        -- Stay on the choice V was on when others came or went above it.
        Menu.index = follow(TM.list, list, Menu.index + 1) - 1
    end
    show(list, true)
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
    TM.list = nil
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
    TM.age = TM.age + TM.timer
    TM.timer = 0

    if not G.inSession() then
        TM.close()
        TM.dismissed = false
        prompt.later = {}
        return
    end
    -- The empire is V's: nothing of it is offered in a flashback.
    if Empire.isSomebodyElse() then
        TM.close()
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
    if TM.dismissed then return end
    if Menu.shown then
        -- Not while a prompt of the game's hides it: a text nobody sees is not read.
        if TM.age >= Config.terminal.refreshInterval and not Menu.suppressed then refresh() end
        return
    end
    TM.page = "main"
    TM.render(false)
end

function TM.init()
    Menu.init()
end

return TM
