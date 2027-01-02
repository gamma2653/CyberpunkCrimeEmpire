-- Lua side of the empire: a thin layer over the redscript CrimeEmpireSystem
-- (mod/r6/scripts/CrimeEmpire/Empire.reds), which owns every rule and number,
-- and CrimeEmpireWorld (World.reds), which runs fights at the rackets.
-- The overlay window and the standing terminal use this; the browser site
-- calls the system directly.

local G = require("modules/gameapi")
local Config = require("modules/config")

local E = {}

local NOT_FOUND = "Crime Empire system not found (are the redscript files installed?)"

local function system()
    local container = Game.GetScriptableSystemsContainer()
    return container and container:Get("CrimeEmpire.CrimeEmpireSystem")
end

local function world()
    return Game.GetScriptableSystemsContainer():Get("CrimeEmpire.CrimeEmpireWorld")
end

E.system = system   -- for playtest.lua, which writes facts itself

-- True when there is an empire to act on, otherwise false and why not.
function E.ready()
    if not G.inSession() then return false, "Load a save first" end
    if not system() then return false, NOT_FOUND end
    return true
end

-- Somebody else than V is being played, as in Johnny's flashbacks: nothing of the empire is shown then.
function E.isSomebodyElse()
    local s = system()
    return s ~= nil and s:IsSomebodyElse()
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
function E.anotherWar() return result(system():DebugAnotherWar()) end
function E.story() return result(system():DebugStory()) end
function E.stronghold() return result(system():DebugStronghold()) end
function E.reset() system():Reset(); return true end
function E.wash() return result(system():Wash()) end
function E.drawClean() return result(system():WithdrawClean()) end
-- Testing: changes one number (CrimeEmpireSystem.DebugSet says which there are).
function E.set(what, id, value) return result(system():DebugSet(what, id, value)) end
function E.go(id) return result(system():DebugGo(id)) end
-- The marking pass: where a racket is, and where its people stand. Every change is
-- written to spots.txt in the mod folder, one racket a line, so nothing marked is lost.
function E.exportSpots()
    local s = system()
    local f = io.open("spots.txt", "w")
    if not f then return false, "spots.txt could not be written" end
    for _, b in ipairs(s:GetBusinesses()) do f:write(s:DebugSpotLine(b.id) .. "\n") end
    f:close()
    return true
end
-- The look round afterwards: somebody at every post, and what V made of the place.
-- The verdicts are in spots-review.txt in the mod folder, the latest line for a racket counts.
function E.showPosts(id)
    local w = world()
    if not w then return false, "Needs Codeware" end
    return false, w:DebugShowPosts(id)
end
function E.hidePosts()
    local w = world()
    if w then w:DebugHidePosts() end
    return true
end
function E.verdicts()
    local out = {}
    local f = io.open("spots-review.txt", "r")
    if not f then return out end
    for l in f:lines() do
        local id, what = l:match("^([%w_]+)|(%a+)")
        if id then out[id] = what end
    end
    f:close()
    return out
end
function E.verdict(id, what)
    local f = io.open("spots-review.txt", "a")
    if not f then return false, "spots-review.txt could not be written" end
    f:write(id .. "|" .. what .. "|" .. system():DebugSpotLine(id) .. "\n")
    f:close()
    return true
end
-- The walk-through (modules/walk.lua): what V made of each thing to look at. In review.txt in
-- the mod folder, one press a line, the latest line for a check counts.
function E.reviews()
    local out = {}
    local f = io.open("review.txt", "r")
    if not f then return out end
    for l in f:lines() do
        local id, what, note = l:match("^([%w_-]+)|(%a+)|(.*)$")
        if id then out[id] = { what = what, note = note } end
    end
    f:close()
    return out
end
function E.review(id, what, note)
    local f = io.open("review.txt", "a")
    if not f then return false, "review.txt could not be written" end
    f:write(id .. "|" .. what .. "|" .. tostring(note or ""):gsub("[\r\n|]", " ") .. "\n")
    f:close()
    return true
end
function E.anchor(id) local ok, why = result(system():DebugAnchor(id)); E.exportSpots(); return ok, why end
function E.post(id) local ok, why = result(system():DebugAddPost(id)); E.exportSpots(); return ok, why end
-- The post nearest V faces the way V faces; those shown for a look are stood again.
function E.turnPost(id, shown)
    local ok, why = result(system():DebugTurnPost(id))
    E.exportSpots()
    if ok and shown then E.showPosts(id) end
    return ok, why
end
function E.clearPosts(id) local ok, why = result(system():DebugClearPosts(id)); E.exportSpots(); return ok, why end
function E.facts() return system():DebugFacts() or {} end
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
        local row = { owner = r.owner, text = r.text, title = r.title, note = r.note, tone = r.tone, buttons = {} }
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

-- Runs the redscript self-test, or one group of it, and returns its lines (summary first).
function E.selfTest(group)
    local s = system()
    if not s then return { "FAIL  " .. NOT_FOUND } end
    return (group and s:SelfTestGroup(group) or s:SelfTest()) or {}
end

local testGroups = nil   -- the same all session

-- Snapshot for the UIs, so drawing never calls the game. reading: the texts are on
-- screen. Otherwise they are only glanced at: "inbox" marks them read, and a
-- lieutenant does not ring about a text V has read.
function E.view(reading)
    if not G.inSession() then return nil end
    local s = system()
    if not s then return nil end
    local w = world()

    if not testGroups then
        testGroups = {}
        for _, g in ipairs(s:TestGroups() or {}) do table.insert(testGroups, tostring(g)) end
    end
    local pos = G.player():GetWorldPosition()

    local v = {
        version = Config.version,
        pos = { x = pos.x, y = pos.y, z = pos.z },
        testGroups = testGroups,
        clean = s:GetClean(),
        washing = s:GetWashing(),
        washDays = s:WashDaysLeft(),
        washCut = s:WashCut(),
        washCap = s:WashCap(),
        hitThreshold = s:GetGangHitThreshold(),
        gangs = {},
        crew = {},
        money = s:GetMoney(),
        bank = s:GetBank(),
        bankText = s:BankText(),
        takingsText = s:TakingsText(),
        cleanText = s:CleanText(),
        pocket = s:GetPocket(),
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
    local threats = {}   -- listed after the attacks, as on the site
    for _, page in ipairs({ "ops", "crew", "turf", "jobs", "fixers", "inbox", "money", "testing" }) do
        v.rows[page] = E.rows((page == "inbox" and not reading) and "inbox_glance" or page)
    end
    -- What the site shows on Books (V's cut) is on the Money page here.
    for _, row in ipairs(E.rows("books")) do table.insert(v.rows.money, row) end
    if s:HasMyJob() then
        v.job = string.format("Your job: %s, %d day(s) left (on your map)", s:GetMyJob().title, s:MyJobDaysLeft())
    end
    local wars = {}
    for _, war in ipairs(s:GetWars() or {}) do
        table.insert(wars, string.format("%s against %s, %d day(s) left",
            s:FindGang(s:GetWarA(war)).name, s:FindGang(s:GetWarB(war)).name, s:GetWarDays(war)))
    end
    if #wars > 0 then
        v.war = (#wars > 1 and "Gang wars: " or "Gang war: ") .. table.concat(wars, "; ") .. " (pick a side at Endersité, under City > War)"
    end
    for _, g in ipairs(s:GetGangs() or {}) do
        table.insert(v.gangs, { id = g.id, name = g.name, pressure = s:GetPressure(g.id), broken = s:IsBroken(g.id) })
    end
    for _, c in ipairs(s:GetCrew() or {}) do
        table.insert(v.crew, { id = c.id, name = c.name, hired = s:IsHired(c.id), loyalty = s:GetLoyalty(c.id) })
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
        local owned, closed = s:IsOwned(b.id), s:ClosedDays(b.id)
        if owned and s:IsUnderSiege(b.id) then
            local alert = string.format(s:GetForce(b.id) >= 3 and "Under attack: the %s are storming the %s. Get there today."
                or "Trouble: the %s are at the %s. Run them off today, or they trash it.", s:FindGang(b.gang).name, b.name)
            if not s:HasFightLocation(b.id) then alert = alert .. " No spot marked: your guards are on their own." end
            table.insert(v.alerts, alert)
        elseif owned and s:IsThreatened(b.id) then
            table.insert(threats, string.format("The %s want the %s. They attack in %d day(s).", s:FindGang(b.gang).name, b.name, s:ThreatDays(b.id)))
        end
        if owned and closed > 0 then
            state = (state and state .. ", " or "") .. string.format("closed for %d day(s)", closed)
        end
        table.insert(v.businesses, {
            def = { id = b.id, name = b.name, district = b.district, zone = b.zone, cost = s:PriceOf(b), cred = b.cred },
            level = level,
            owned = owned,
            held = s:IsHeld(b.id),
            state = state,
            marked = s:HasLocation(b.id),
            posts = s:GuardPostCount(b.id),
            byHand = s:IsMarkedByHand(b.id),
            -- As on the site: V's own with boosts, fit-outs and the district, the others as they come.
            income = owned and s:DayIncome(b) or s:IncomeFor(b, math.max(level, 1)),
            upgradeCost = upgrade >= 0 and upgrade or nil,
            locked = not s:MeetsCred(b.cred),
        })
    end
    for _, line in ipairs(threats) do table.insert(v.alerts, line) end
    for _, line in ipairs(s:GetAlerts() or {}) do table.insert(v.alerts, tostring(line)) end
    return v
end

return E
