-- Lua side of the empire: a thin layer over the redscript CrimeEmpireSystem
-- (mod/r6/scripts/CrimeEmpire/Empire.reds), which owns every rule and number,
-- and CrimeEmpireWorld (World.reds), which runs fights at the rackets.
-- The overlay window and the standing terminal use this; the browser site
-- calls the system directly.

local G = require("modules/gameapi")

local E = {}

local function system()
    return Game.GetScriptableSystemsContainer():Get("CrimeEmpire.CrimeEmpireSystem")
end

local function world()
    return Game.GetScriptableSystemsContainer():Get("CrimeEmpire.CrimeEmpireWorld")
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

function E.tick(dt)
    if not G.inSession() then return end
    local s = system()
    if s then
        s:Tick()
        for _, line in ipairs(s:TakeDebug() or {}) do print("[CrimeEmpire] " .. tostring(line)) end
    end
    local w = world()
    if w then
        w:Update(dt or 2.0)
        for _, line in ipairs(w:TakeLog() or {}) do print("[CrimeEmpire] " .. tostring(line)) end
    end
end

function E.runDays(days) system():RunDays(days) end
function E.buy(id) return result(system():Buy(id)) end
function E.upgrade(id) return result(system():Upgrade(id)) end
function E.collect() return result(system():Collect()) end
function E.bribe() return result(system():Bribe()) end
function E.mark(id) return result(system():MarkLocation(id)) end
-- force: 1 a few hotheads, 2 a crew, 3 in force; nothing for what their pressure calls for
function E.attack(id, force) return result(system():DebugAttack(id, force or 0)) end
function E.lose(id) return result(system():DebugLose(id)) end
function E.restore(id) return result(system():DebugRestore(id)) end
function E.war() return result(system():DebugWar()) end
function E.story() return result(system():DebugStory()) end
function E.stronghold() return result(system():DebugStronghold()) end
function E.reset() system():Reset() end
function E.lastMessage() return system():GetLastMessage() end
function E.giveMoney(amount) system():DebugGiveMoney(amount) end

-- What the features (Features.reds) put on a page, copied into plain tables:
-- { owner, text, note, tone, buttons = { { label, command, enabled }, ... } }
function E.rows(page)
    local out = {}
    if not G.inSession() then return out end
    local s = system()
    if not s then return out end
    for _, r in ipairs(s:GetRows(page) or {}) do
        local row = { owner = r.owner, text = r.text, note = r.note, tone = r.tone, buttons = {} }
        local commands, enabled = r.commands or {}, r.enabled or {}
        for i, label in ipairs(r.buttons or {}) do
            table.insert(row.buttons, { label = label, command = commands[i], enabled = enabled[i] })
        end
        table.insert(out, row)
    end
    return out
end

function E.command(owner, command) return result(system():RunCommand(owner, command)) end

function E.abortFight()
    local w = world()
    if w then w:Abort() end
    return true
end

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
    local w = world()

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
        district = s:GetPlayerDistrictChain(),
        fight = w and w:GetStatus() or "",
        log = s:GetLog() or {},
        story = s:GetStoryGoal(),
        war = nil,
        districts = {},
        businesses = {},
        alerts = {},
        rows = {},
    }
    for _, line in ipairs(s:GetAlerts() or {}) do table.insert(v.alerts, tostring(line)) end
    for _, page in ipairs({ "ops", "crew", "turf", "jobs", "inbox", "money", "testing" }) do
        v.rows[page] = E.rows(page)
    end
    if s:HasMyJob() then
        v.job = string.format("Your job: %s, %d day(s) left (on your map)", s:GetMyJob().title, s:MyJobDaysLeft())
    end
    if s:IsWarOn() then
        v.war = string.format("Gang war: %s against %s, %d day(s) left (pick a side on the Turf page)",
            s:FindGang(s:GetWarA()).name, s:FindGang(s:GetWarB()).name, s:GetWarDays())
    end
    for _, d in ipairs(s:GetDistricts() or {}) do
        table.insert(v.districts, { name = d, owned = s:DistrictOwned(d), total = s:DistrictTotal(d) })
    end
    for _, b in ipairs(s:GetBusinesses() or {}) do
        local level = s:GetLevel(b.id)
        local upgrade = s:UpgradeCost(b, level)
        local state = nil
        if s:IsHeld(b.id) then
            if s:IsRetaking(b.id) then
                state = "HELD, retake open"
            else
                state = string.format("HELD by the gang (%d/%d worn down)", s:GetWear(b.id), s:WearTarget(b.id))
            end
        elseif s:IsUnderSiege(b.id) then
            state = ({ "a few hotheads outside", "a crew outside", "UNDER ATTACK" })[s:GetForce(b.id)]
        elseif s:IsThreatened(b.id) then
            state = string.format("attack in %d day(s)", s:ThreatDays(b.id))
        end
        table.insert(v.businesses, {
            def = { id = b.id, name = b.name, district = b.district, zone = b.zone, cost = s:PriceOf(b), cred = b.cred },
            level = level,
            owned = s:IsOwned(b.id),
            held = s:IsHeld(b.id),
            state = state,
            marked = s:HasLocation(b.id),
            income = s:IncomeFor(b, math.max(level, 1)),
            upgradeCost = upgrade >= 0 and upgrade or nil,
            locked = not s:MeetsCred(b.cred),
        })
    end
    return v
end

return E
