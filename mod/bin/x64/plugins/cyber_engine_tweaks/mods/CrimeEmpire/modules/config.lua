-- Settings for the Lua side only. Game rules and numbers (businesses, heat,
-- raids, bribes) live in mod/r6/scripts/CrimeEmpire/Empire.reds.

local Config = {}

-- Written by the release workflow from release.json. Do not change it by hand.
Config.version = "0.2.1"

-- How often the day clock is checked, in real seconds.
Config.tickInterval = 2.0

Config.terminal = {
    range = 1.5,           -- metres from the spot where the menu appears
    heightTolerance = 2.0, -- so a spot on one floor does not trigger on the next
    checkInterval = 0.2,   -- real seconds between position checks
    refreshInterval = 2.0  -- real seconds between looks whether an open page has changed
}

-- Choices a feature offers wherever V stands (its rows for the page "prompt").
Config.prompt = {
    checkInterval = 0.5    -- real seconds between looks for one
}

return Config
