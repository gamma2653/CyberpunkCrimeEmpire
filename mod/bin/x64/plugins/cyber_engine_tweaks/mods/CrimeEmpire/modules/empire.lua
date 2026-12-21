-- Game rules: owning businesses, daily takings, heat, raids, bribes.
-- State is read from quest facts every time, so loading another save just works.

local Config = require("modules/config")
local G = require("modules/gameapi")

local E = {}

-- Recent events for the UI. Kept in memory only, so it clears on game restart.
E.log = {}
local function logEvent(text)
    table.insert(E.log, 1, text)
    while #E.log > 8 do table.remove(E.log) end
end

local function clamp(v, lo, hi)
    if v < lo then return lo end
    if v > hi then return hi end
    return v
end

local function fmt(n)
    local s = tostring(math.floor(n))
    local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
    return (out:gsub("^,", ""))
end
E.fmt = fmt

function E.level(id) return G.getFact("lvl_" .. id) end

function E.incomeFor(b, lvl)
    if lvl <= 0 then return 0 end
    return math.floor(b.income * Config.incomeMult[lvl])
end

function E.heatFor(b, lvl)
    if lvl <= 0 then return 0 end
    return b.heat * Config.heatMult[lvl]
end

function E.upgradeCost(b, lvl)
    return math.floor(b.cost * Config.upgradeCostFactor * lvl)
end

function E.bribeCost(heat)
    return Config.bribe.base + Config.bribe.perHeat * heat
end

-- Simulate one game day. Mutates the state table s.
local function processDay(s)
    local income, heatGain, owned = 0, 0, {}
    for _, b in ipairs(Config.businesses) do
        local lvl = s.levels[b.id]
        if lvl > 0 then
            income = income + E.incomeFor(b, lvl)
            heatGain = heatGain + E.heatFor(b, lvl)
            table.insert(owned, b)
        end
    end
    s.takings = s.takings + income
    s.dayIncome = s.dayIncome + income
    s.heat = clamp(s.heat + heatGain - Config.heat.decayPerDay, 0, Config.heat.max)

    local h = Config.heat
    if #owned > 0 and s.heat >= h.raidThreshold then
        local chance = math.min(h.raidMaxChance, (s.heat - h.raidBase) / 100)
        if math.random() < chance then
            local target = owned[math.random(#owned)]
            local seized = math.floor(s.takings * h.raidSeizeShare)
            s.takings = s.takings - seized
            s.heat = clamp(s.heat - h.raidHeatDrop, 0, h.max)
            s.raids = s.raids + 1
            local msg = string.format("NCPD raided your %s and seized E$%s", target.name, fmt(seized))
            logEvent(msg)
            G.notify(msg)
        end
    end
end

local function readState()
    local s = {
        takings = G.getFact("takings"),
        heat = G.getFact("heat"),
        raids = G.getFact("raids"),
        levels = {},
        dayIncome = 0,
    }
    for _, b in ipairs(Config.businesses) do s.levels[b.id] = E.level(b.id) end
    return s
end

local function writeState(s)
    G.setFact("takings", s.takings)
    G.setFact("heat", math.floor(s.heat + 0.5))
    G.setFact("raids", s.raids)
end

local function ownsAnything(s)
    for _, lvl in pairs(s.levels) do if lvl > 0 then return true end end
    return false
end

-- Run the simulation for n days now (used by tick and by the debug command).
function E.runDays(n)
    local s = readState()
    if not ownsAnything(s) then return end
    for _ = 1, n do processDay(s) end
    writeState(s)
    if s.dayIncome > 0 then
        local msg = string.format("Your businesses brought in E$%s (%d day%s)", fmt(s.dayIncome), n, n == 1 and "" or "s")
        logEvent(msg)
        G.notify(msg)
    end
end

-- Called every few seconds. The last processed day is stored as day + 1, so 0 means "never".
function E.tick()
    if not G.inSession() then return end
    local today = G.gameDay()
    local stored = G.getFact("lastday")
    if stored == 0 then
        G.setFact("lastday", today + 1)
        return
    end
    local last = stored - 1
    if today <= last then
        if today < last then G.setFact("lastday", today + 1) end
        return
    end
    local days = math.min(today - last, Config.maxCatchUpDays)
    G.setFact("lastday", today + 1)
    E.runDays(days)
end

-- Actions. Each returns true on success, or false and a reason.

function E.buy(id)
    for _, b in ipairs(Config.businesses) do
        if b.id == id then
            if E.level(id) > 0 then return false, "Already yours" end
            if G.streetCred() < b.cred then return false, "Needs Street Cred " .. b.cred end
            if not G.takeMoney(b.cost) then return false, "Not enough eddies" end
            G.setFact("lvl_" .. id, 1)
            logEvent("Took over the " .. b.name)
            G.notify("You now run the " .. b.name)
            return true
        end
    end
    return false, "Unknown business"
end

function E.upgrade(id)
    for _, b in ipairs(Config.businesses) do
        if b.id == id then
            local lvl = E.level(id)
            if lvl <= 0 then return false, "Not yours" end
            if lvl >= Config.maxLevel then return false, "Fully upgraded" end
            if not G.takeMoney(E.upgradeCost(b, lvl)) then return false, "Not enough eddies" end
            G.setFact("lvl_" .. id, lvl + 1)
            logEvent(string.format("Expanded the %s to level %d", b.name, lvl + 1))
            return true
        end
    end
    return false, "Unknown business"
end

function E.collect()
    local takings = G.getFact("takings")
    if takings <= 0 then return false, "Nothing to collect" end
    if not G.giveMoney(takings) then return false, "Could not give eddies" end
    G.setFact("takings", 0)
    G.setFact("heat", clamp(G.getFact("heat") + Config.heat.collectBump, 0, Config.heat.max))
    logEvent("Collected E$" .. fmt(takings))
    return true
end

function E.bribe()
    local heat = G.getFact("heat")
    if heat <= 0 then return false, "No heat to cool" end
    local cost = E.bribeCost(heat)
    if not G.takeMoney(cost) then return false, "Not enough eddies" end
    G.setFact("heat", clamp(heat - Config.bribe.heatDrop, 0, Config.heat.max))
    logEvent(string.format("Paid NCPD E$%s to look away", fmt(cost)))
    return true
end

-- Snapshot for the UI, so drawing never calls the game API.
function E.view()
    if not G.inSession() then return nil end
    local v = {
        money = G.money(),
        cred = G.streetCred(),
        heat = G.getFact("heat"),
        takings = G.getFact("takings"),
        raids = G.getFact("raids"),
        perDay = 0,
        businesses = {},
        log = E.log,
    }
    v.bribeCost = E.bribeCost(v.heat)
    for _, b in ipairs(Config.businesses) do
        local lvl = E.level(b.id)
        v.perDay = v.perDay + E.incomeFor(b, lvl)
        table.insert(v.businesses, {
            def = b,
            level = lvl,
            income = E.incomeFor(b, math.max(lvl, 1)),
            upgradeCost = lvl > 0 and lvl < Config.maxLevel and E.upgradeCost(b, lvl) or nil,
            locked = v.cred < b.cred,
        })
    end
    return v
end

-- Debug: wipe this save's empire.
function E.reset()
    for _, b in ipairs(Config.businesses) do G.setFact("lvl_" .. b.id, 0) end
    for _, k in ipairs({ "takings", "heat", "raids", "lastday" }) do G.setFact(k, 0) end
    E.log = {}
end

return E
