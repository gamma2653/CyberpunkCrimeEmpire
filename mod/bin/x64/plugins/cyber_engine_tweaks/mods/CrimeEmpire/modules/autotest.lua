-- The automated in-game test, Lua side: finds out whether to run, loads the test
-- save by name, writes the results and quits. The tests are in AutoTest.reds.
-- Only runs when autotest.json exists in this mod's folder; tools/autotest.ps1
-- gives it to the "Crime Empire Test" MO2 profile and to no other.

local G = require("modules/gameapi")
local Empire = require("modules/empire")
local Playtest = require("modules/playtest")

local T = { active = false }

local RESULT = "autotest-result.txt"
local SHOT = "autotest-shot.txt"
local cfg = nil
local started = 0        -- os.time() when the game came up
local loading = false
local begun = false
local finished = false

local function write(path, mode, text)
    local f = io.open(path, mode)
    if f then
        f:write(text .. "\n")
        f:close()
    end
end

local function log(line)
    print("[CrimeEmpire] autotest: " .. line)
    write(RESULT, "a", line)
end

local function finish(line)
    if finished then return end
    finished = true
    log(line)
    Game.GetSystemRequestsHandler():ExitGame()
end

function T.fail(why) finish("ABORT " .. why) end

local function tester()
    return Game.GetScriptableSystemsContainer():Get("CrimeEmpire.CrimeEmpireTest")
end

-- Builds each playtest setup, reads it back and runs three days of it. All in one
-- frame after the last test, while saving is still blocked.
local function playtests()
    local ok, err = pcall(function()
        Empire.system():GetSettings().relicMode = Enum.new("CrimeEmpire.CERelicMode", "Full")
    end)
    if not ok then log("INFO  the Relic stays off: " .. tostring(err)) end
    for _, name in ipairs(Playtest.names) do
        log("INFO  playtest: " .. name)
        local ready, wrong, spotless = Playtest.start(name)
        log((ready and "PASS" or "FAIL") .. "  playtest " .. name .. " took" .. (ready and "" or ", but not: " .. tostring(wrong)))
        log((spotless == "" and "PASS" or "FAIL") .. "  playtest " .. name .. ": every racket has a spot" .. (spotless == "" and "" or ", but not: " .. tostring(spotless)))
        log("INFO  " .. tostring(Playtest.notes()))
        for _ = 1, 3 do
            Empire.runDays(1)
            log("INFO  " .. tostring(Playtest.notes()))
        end
        for _, row in ipairs(Empire.rows("inbox")) do log("INFO  text: " .. tostring(row.title) .. ": " .. tostring(row.text)) end
        for _, alert in ipairs(Empire.view().alerts) do log("INFO  alert: " .. alert) end
    end
end

function T.init()
    local f = io.open("autotest.json", "r")
    if not f then return end
    local text = f:read("*a")
    f:close()
    cfg = json.decode(text)
    if type(cfg) ~= "table" or type(cfg.save) ~= "string" or type(cfg.tests) ~= "string" then
        print("[CrimeEmpire] autotest.json is not usable; no test")
        return
    end
    T.active = true
    started = os.time()
    write(RESULT, "w", "INFO  started")

    -- The main menu asks for the list of saves. Load ours, by its exact name:
    -- V's real saves are in the same list.
    ObserveAfter("SingleplayerMenuGameController", "OnSavesForLoadReady", function(_, saves)
        if loading or finished then return end
        for i, name in ipairs(saves or {}) do
            if name == cfg.save then
                loading = true
                log("INFO  loading " .. name .. " (" .. i .. " of " .. #saves .. ")")
                Game.GetSystemRequestsHandler():LoadSavedGame(i - 1)
                return
            end
        end
        T.fail("save " .. cfg.save .. " is not in the list of " .. #(saves or {}))
    end)
end

function T.update(delta)
    if finished then return end
    if os.time() - started > (cfg.maxSeconds or 1200) then
        T.fail("out of time")
        return
    end
    if not G.inSession() then return end
    if not loading then
        T.fail("a game was loaded that the test did not ask for")
        return
    end
    local t = tester()
    if not t then return end
    if not begun then
        begun = true
        t:Start(cfg.tests)
    end
    -- V died, or a mission was failed: the game loaded a save, where nothing keeps V from saving.
    if not t:IsRunning() then
        T.fail("the game loaded a save in the middle of the test")
        return
    end
    for _, line in ipairs(t:Tick(delta) or {}) do
        line = tostring(line)
        if line == "DONE" then
            if cfg.playtest then
                local ok, err = pcall(playtests)
                if not ok then log("FAIL  playtest setups: " .. tostring(err)) end
            end
            finish("DONE")
        elseif line:sub(1, 5) == "ABORT" then
            finish(line)
        elseif line:sub(1, 5) == "SHOT " then
            write(SHOT, "w", line:sub(6))
        else
            log(line)
        end
    end
end

return T
