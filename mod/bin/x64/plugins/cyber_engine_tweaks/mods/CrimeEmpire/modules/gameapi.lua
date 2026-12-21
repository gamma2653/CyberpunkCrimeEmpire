-- Thin wrappers around the game API, so the rest of the mod never touches it directly.
-- Everything here must only be called while a game session is running (see inSession).

local Config = require("modules/config")

local G = {}

local function moneyId()
    return ItemID.FromTDBID(TweakDBID.new("Items.money"))
end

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

function G.getFact(key)
    return Game.GetQuestsSystem():GetFactStr(Config.factPrefix .. key) or 0
end

function G.setFact(key, value)
    Game.GetQuestsSystem():SetFactStr(Config.factPrefix .. key, math.floor(value))
end

function G.gameDay()
    local ts = Game.GetTimeSystem():GetGameTimeStamp()
    return math.floor(ts / Config.secondsPerDay)
end

function G.money()
    return Game.GetTransactionSystem():GetItemQuantity(G.player(), moneyId())
end

function G.giveMoney(amount)
    if amount <= 0 then return true end
    return Game.GetTransactionSystem():GiveItem(G.player(), moneyId(), amount)
end

function G.takeMoney(amount)
    if amount <= 0 then return true end
    if G.money() < amount then return false end
    return Game.GetTransactionSystem():RemoveItem(G.player(), moneyId(), amount)
end

function G.streetCred()
    local p = G.player()
    local ok, v = pcall(function()
        return Game.GetStatsSystem():GetStatValue(p:GetEntityID(), gamedataStatType.StreetCred)
    end)
    if ok and v then return math.floor(v) end
    return 0
end

-- On-screen message plus a line in the CET console.
function G.notify(message)
    print("[CrimeEmpire] " .. message)
    pcall(function() G.player():SetWarningMessage(message) end)
end

return G
