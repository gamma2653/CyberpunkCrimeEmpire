-- Lua side of the empire: a thin layer over the redscript CrimeEmpireSystem
-- (mod/r6/scripts/CrimeEmpire/Empire.reds), which owns every rule and number.
-- The overlay window and the standing terminal use this; the browser site
-- calls the system directly.

local G = require("modules/gameapi")

local E = {}

local function system()
    return Game.GetScriptableSystemsContainer():Get("CrimeEmpire.CrimeEmpireSystem")
end

-- Actions return "" on success, otherwise the reason. Turn that into ok, reason.
local function result(reason)
    if reason == nil or reason == "" then return true end
    return false, reason
end

function E.fmt(n)
    local s = tostring(math.floor(n))
    local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
    return (out:gsub("^,", ""))
end

function E.tick()
    if not G.inSession() then return end
    local s = system()
    if s then s:Tick() end
end

function E.runDays(days) system():RunDays(days) end
function E.buy(id) return result(system():Buy(id)) end
function E.upgrade(id) return result(system():Upgrade(id)) end
function E.collect() return result(system():Collect()) end
function E.bribe() return result(system():Bribe()) end
function E.reset() system():Reset() end
function E.lastMessage() return system():GetLastMessage() end
function E.giveMoney(amount) system():DebugGiveMoney(amount) end

-- Runs the redscript self-test and returns its lines (summary first).
function E.selfTest()
    local s = system()
    if not s then return { "FAIL  Crime Empire system not found (are the redscript files installed?)" } end
    return s:SelfTest() or {}
end

-- Snapshot for the UIs, so drawing never calls the game.
function E.view()
    if not G.inSession() then return nil end
    local s = system()
    if not s then return nil end

    local v = {
        money = s:GetMoney(),
        cred = s:GetStreetCred(),
        heat = s:GetHeat(),
        takings = s:GetTakings(),
        raids = s:GetRaids(),
        rank = s:GetRankName(),
        day = s:GetDay(),
        offers = s:GetOfferCount(),
        perDay = s:GetPerDay(),
        bribeCost = s:GetBribeCost(),
        heatMax = s:GetHeatMax(),
        raidThreshold = s:GetRaidThreshold(),
        bribeHeatDrop = s:GetBribeHeatDrop(),
        log = s:GetLog() or {},
        businesses = {},
    }
    for _, b in ipairs(s:GetBusinesses() or {}) do
        local level = s:GetLevel(b.id)
        local upgrade = s:UpgradeCost(b, level)
        table.insert(v.businesses, {
            def = { id = b.id, name = b.name, district = b.district, cost = s:PriceOf(b), cred = b.cred },
            level = level,
            income = s:IncomeFor(b, math.max(level, 1)),
            upgradeCost = upgrade >= 0 and upgrade or nil,
            locked = not s:MeetsCred(b.cred),
        })
    end
    return v
end

return E
