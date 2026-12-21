-- Tuning for the Crime Empire prototype. All money is in eddies, all time in game days.

local Config = {}

-- Every value the mod keeps lives in a quest fact with this prefix. Facts are
-- written into the save file, so each playthrough has its own empire.
Config.factPrefix = "crimeempire_"

Config.secondsPerDay = 86400
-- Most game days processed at once (after a long sleep or a time skip).
Config.maxCatchUpDays = 14
-- How often the mod checks the game clock, in real seconds.
Config.tickInterval = 2.0

Config.maxLevel = 3
Config.incomeMult = { 1.0, 1.6, 2.3 }
Config.heatMult = { 1.0, 1.3, 1.6 }
-- Upgrading from level L costs purchase price * factor * L.
Config.upgradeCostFactor = 0.75

Config.heat = {
    max = 100,
    decayPerDay = 4,      -- heat lost every day on its own
    collectBump = 2,      -- moving cash draws attention
    raidThreshold = 40,   -- no raids below this
    raidBase = 30,        -- chance per day = (heat - raidBase) / 100 ...
    raidMaxChance = 0.6,  -- ... capped here
    raidHeatDrop = 25,    -- a raid lets things cool off
    raidSeizeShare = 0.25 -- share of uncollected takings NCPD seizes
}

Config.terminal = {
    range = 1.5,           -- metres from the spot where the menu appears
    heightTolerance = 2.0, -- so a spot on one floor does not trigger on the next
    checkInterval = 0.2    -- real seconds between position checks
}

Config.bribe = {
    base = 2000,
    perHeat = 100,
    heatDrop = 25
}

-- id: stable key used in fact names; never rename once saves use it.
Config.businesses = {
    { id = "kabuki_bd",       name = "Kabuki BD den",              district = "Watson",        cost = 12000,  income = 700,  heat = 3, cred = 5 },
    { id = "heywood_chop",    name = "Heywood chop shop",          district = "Heywood",       cost = 25000,  income = 1400, heat = 5, cred = 10 },
    { id = "jpt_pachinko",    name = "Japantown pachinko parlour", district = "Westbrook",     cost = 40000,  income = 2000, heat = 4, cred = 15 },
    { id = "arroyo_clinic",   name = "Arroyo back-alley clinic",   district = "Santo Domingo", cost = 55000,  income = 2700, heat = 5, cred = 20 },
    { id = "pacifica_arms",   name = "Pacifica arms cache",        district = "Pacifica",      cost = 80000,  income = 3800, heat = 8, cred = 30 },
    { id = "cc_databroker",   name = "City Center data broker",    district = "City Center",   cost = 120000, income = 5200, heat = 6, cred = 40 },
    { id = "dogtown_market",  name = "Dogtown black market",       district = "Dogtown",       cost = 150000, income = 6500, heat = 9, cred = 45 },
}

return Config
