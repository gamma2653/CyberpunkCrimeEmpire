-- Playtest setups: turn a copy of a save into an empire part of the way up, so a
-- person can play that part without the weeks before it. See docs/PLAYTEST.md.
--   GetMod("CrimeEmpire").playtest()            what there is
--   GetMod("CrimeEmpire").playtest("pressure")  wipes this save's empire and builds that one
--   GetMod("CrimeEmpire").notes()               one line of numbers for the notes
-- The numbers are written as facts, so Street Cred, prices and settings don't change them.

local G = require("modules/gameapi")
local Empire = require("modules/empire")

local P = {}

-- rackets: id = { level, upgrade bits }. The bits are those in CEConfig (Empire.reds).
-- story: the chapter that waits for V's next rank, so none opens at the start.
-- colleagues: fixers whose district V has long run half of; they don't text about it now.
local SETUPS = {
    pressure = {
        about = "four rackets, two lieutenants, little money, and the Tyger Claws close to a demand",
        day = 24, earned = 110000, story = 4,
        money = 12000, takings = 6000, clean = 0, heat = 45,
        rackets = {
            kabuki_bd = { 2, { 0 } }, jpt_pachinko = { 1, {} },
            heywood_chop = { 2, { 7 } }, glen_garage = { 1, {} },
        },
        crew = { brick = 60, kenji = 50 },
        pressure = { tyger = 74, valentinos = 40 },
        -- No gang war before day 31: gangs at war make no demands, and this slice is about one.
        facts = { grudge_tyger = 40, fx_col_padre = 1, war_cool = 24 + 7 + 1 },
    },
    kingpin = {
        about = "twelve rackets, a full crew, a headquarters and clean money, one good week from the top rank",
        day = 60, earned = 550000, story = 5,
        money = 150000, takings = 40000, clean = 150000, heat = 60,
        base = "jpt_pachinko",
        rackets = {
            kabuki_bd = { 3, { 0, 1, 7, 8 } }, lc_clinic = { 2, { 0 } }, waterfront_skim = { 2, { 6 } },
            heywood_chop = { 3, { 0, 1, 7 } }, glen_garage = { 2, { 0 } }, wells_cards = { 2, {} },
            jpt_pachinko = { 3, { 0, 1, 3, 5 } }, jpt_karaoke = { 2, { 0 } },
            arroyo_clinic = { 2, { 0 } }, arroyo_scrap = { 1, {} },
            pacifica_arms = { 1, { 1 } }, cc_databroker = { 1, {} },
        },
        crew = { brick = 85, june = 65, kenji = 50, static = 35 },
        pressure = { tyger = 55, valentinos = 35, sixth = 50, animals = 68, voodoo = 45 },
        -- hq: safehouse and police scanner. officials: the desk sergeant. power_own: the discount.
        facts = {
            hq = 1 + 2, officials = 1, power_own = 8, grudge_animals = 55, grudge_tyger = 30,
            fx_col_regina = 1, fx_col_wakako = 1, fx_col_padre = 1, fx_col_capitan = 1,
        },
    },
}

-- The same empire, with a crew that has begun to see that V isn't well.
SETUPS.late = setmetatable({
    about = "the kingpin empire, with a crew that has begun to notice the Relic (for a save late in the story)",
    crew = { brick = 85, june = 70, kenji = 55, static = 45 },
    more = { aware_brick = 60, aware_static = 60, aware_june = 40, aware_kenji = 20 },
}, { __index = SETUPS.kingpin })

-- The same empire for a game with CyberBane beside it: Watson and Heywood are locked down (every
-- racket V's, so the streets are V's there too), the Valentinos like V enough to be asked for a
-- truce or tribute, and the Animals are angry.
SETUPS.cyberbane = setmetatable({
    about = "the kingpin empire, for trying it beside CyberBane: two districts locked down, friendly Valentinos, angry Animals",
    more = { standing_valentinos = 60, standing_animals = -50 },
}, { __index = SETUPS.kingpin })

P.names = { "pressure", "kingpin", "late", "cyberbane" }

-- What a playtest assumes. The enum settings can't be compared here; the runbook names them.
local DEFAULTS = {
    incomePercent = 100, pricePercent = 100, wagePercent = 100, heatPercent = 100, gangPercent = 100,
    troublePercent = 100, offerChance = 35, raidsEnabled = true, gangHitsEnabled = true,
    takeoversEnabled = true, hostileTurf = true, heldFightBack = true, rivalBosses = true, alliances = true,
    gangWars = true, storyEnabled = true, storyAnytime = false, storyTies = true, autoSpots = true,
    guardsOnStreet = true, gangGuards = true, driveIn = true, crewInPerson = true, notices = true,
    phonePopups = true, phoneCalls = true, spokenTexts = false, phoneAnywhere = true, policeLookAway = true, shopDiscounts = true,
    crewErrands = true, friendsOfV = true, lifepathStart = true, ignoreStreetCred = false,
}

local function say(text, ...)
    print("[CrimeEmpire] " .. (select("#", ...) > 0 and string.format(text, ...) or text))
end

local function bits(list)
    local n = 0
    for _, bit in ipairs(list) do n = n + 2 ^ bit end
    return n
end

local function count(t)
    local n = 0
    for _ in pairs(t) do n = n + 1 end
    return n
end

local function changedSettings(s)
    local out = {}
    local settings = s:GetSettings()
    for name, value in pairs(DEFAULTS) do
        if settings[name] ~= value then table.insert(out, name .. " = " .. tostring(settings[name])) end
    end
    table.sort(out)
    return out
end

-- Every fact of a setup, by key.
local function factsOf(s, setup)
    local facts = {
        eday = setup.day, stat_earned = setup.earned, takings = setup.takings, clean = setup.clean, heat = setup.heat,
    }
    for id, r in pairs(setup.rackets) do
        facts["lvl_" .. id] = r[1]
        facts["upg_" .. id] = bits(r[2])
    end
    for id, loyalty in pairs(setup.crew) do
        facts["crew_" .. id] = 1
        facts["loyal_" .. id] = loyalty + 1   -- 0 means never set
    end
    for id, value in pairs(setup.pressure) do facts["press_" .. id] = value end
    if setup.base then
        facts.base_id = s:BusinessIndex(setup.base) + 1
        facts.base_lvl = 1
    end
    if s:IsHeistDone() then facts.story = setup.story end
    for _, extra in ipairs({ setup.facts or {}, setup.more or {} }) do
        for key, value in pairs(extra) do facts[key] = value end
    end
    return facts
end

local function setMoney(s, amount)
    local have = s:GetMoney()
    if have > amount then s:TakeMoney(have - amount) else s:GiveMoney(amount - have) end
end

function P.list()
    say("Playtest setups (docs/PLAYTEST.md). Each WIPES this save's empire and changes V's eddies:")
    for _, name in ipairs(P.names) do say('  playtest("%s"): %s', name, SETUPS[name].about) end
end

function P.notes()
    local v = Empire.view()
    if not v then return say("Load a save first") end
    local owned, held, crew, pressure = 0, 0, {}, {}
    for _, b in ipairs(v.businesses) do
        if b.owned then owned = owned + 1 end
        if b.held then held = held + 1 end
    end
    for _, c in ipairs(v.crew) do
        if c.hired then table.insert(crew, c.id .. " " .. c.loyalty) end
    end
    for _, g in ipairs(v.gangs) do
        if g.pressure > 0 then table.insert(pressure, g.id .. " " .. g.pressure) end
    end
    local line = string.format("%s | day %d | %s | rackets %d, held %d | E$%s a day | street E$%s | takings E$%s | clean E$%s | heat %d | crew: %s | pressure: %s",
        v.version, v.day, v.rank, owned, held, Empire.fmt(v.perDay), Empire.fmt(v.money), Empire.fmt(v.takings),
        Empire.fmt(v.clean), v.heat, #crew > 0 and table.concat(crew, ", ") or "none",
        #pressure > 0 and table.concat(pressure, ", ") or "none")
    say("%s", line)
    return line
end

-- True when everything took.
function P.start(name)
    if name == nil then return P.list() end
    local setup = SETUPS[name]
    if not setup then
        say("No setup called %s", tostring(name))
        return P.list()
    end
    if not G.inSession() then return say("Load a save first") end
    local s = Empire.system()
    if not s then return say("Crime Empire system not found (are the redscript files installed?)") end

    Empire.abortFight()
    Empire.reset()

    local facts = factsOf(s, setup)
    for key, value in pairs(facts) do s:SetFact(key, value) end
    s:SetFact("rank", s:GetRank())   -- V has had this rank for a while: no fanfare
    setMoney(s, setup.money)

    -- Read it all back, then find each racket a spot (fights need one).
    local wrong = {}
    for key, value in pairs(facts) do
        if s:GetFact(key) ~= value then table.insert(wrong, key) end
    end
    if s:GetMoney() ~= setup.money then table.insert(wrong, "eddies") end
    local spotless = {}
    for id in pairs(setup.rackets) do
        if not s:HasLocation(id) then s:UseAutoSpot(id) end
        if not s:HasLocation(id) then table.insert(spotless, id) end
    end
    table.sort(wrong)
    table.sort(spotless)

    if #wrong > 0 then say("NOT READY. These did not take: %s", table.concat(wrong, ", ")) end
    if #spotless > 0 then say("No spot on the map yet, so no fights there: %s", table.concat(spotless, ", ")) end
    if not s:IsHeistDone() then say("This save is from before The Heist: Ines Varga's story is left out.") end
    local changed = changedSettings(s)
    if #changed > 0 then say("Settings that aren't the default: %s", table.concat(changed, ", ")) end
    P.notes()
    G.notify(string.format("Playtest \"%s\" %s: %d rackets, %d crew. Save to a NEW slot now.",
        name, #wrong + #spotless == 0 and "is ready" or "has problems, see the console", count(setup.rackets), count(setup.crew)))
    return #wrong == 0, table.concat(wrong, ", "), table.concat(spotless, ", ")
end

return P
