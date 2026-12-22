-- The few game calls the Lua side still makes itself. Everything about the
-- empire goes through the redscript system (see empire.lua).

local G = {}

function G.player()
    local ok, p = pcall(Game.GetPlayer)
    if ok then return p end
    return nil
end

-- True when a save is loaded and the player exists (not in the main menu).
function G.inSession()
    local p = G.player()
    if p == nil then return false end
    local ok, preGame = pcall(function()
        return Game.GetSystemRequestsHandler():IsPreGame()
    end)
    if ok and preGame then return false end
    return true
end

-- On-screen message plus a line in the CET console.
function G.notify(message)
    print("[CrimeEmpire] " .. message)
    pcall(function() G.player():SetWarningMessage(message) end)
end

return G
