-- Crime Empire (prototype): run rackets across Night City from the CET overlay.
-- Console helpers: GetMod("CrimeEmpire").advance(3) simulates 3 days; .reset() wipes this save's empire.

local Config = require("modules/config")
local Empire = require("modules/empire")
local UI = require("modules/ui")

local mod = {
    overlayOpen = false,
    timer = 0,
    status = nil,
    lastError = nil,
}

local function reportError(where, err)
    local msg = tostring(err)
    if msg ~= mod.lastError then
        print(string.format("[CrimeEmpire] error in %s: %s", where, msg))
        mod.lastError = msg
    end
end

registerForEvent("onInit", function()
    pcall(function() math.randomseed(os.time()) end)
    print("[CrimeEmpire] loaded; open the CET overlay to manage your empire")
end)

registerForEvent("onUpdate", function(delta)
    mod.timer = mod.timer + delta
    if mod.timer < Config.tickInterval then return end
    mod.timer = 0
    local ok, err = pcall(Empire.tick)
    if not ok then reportError("tick", err) end
end)

registerForEvent("onOverlayOpen", function() mod.overlayOpen = true end)
registerForEvent("onOverlayClose", function() mod.overlayOpen = false end)

registerForEvent("onDraw", function()
    if not mod.overlayOpen then return end
    local ok, view = pcall(Empire.view)
    if not ok then
        reportError("view", view)
        view = nil
    end
    local action = UI.draw(view, mod.status)
    if action then
        local fn = Empire[action.kind]
        local ok2, done, reason = pcall(fn, action.id)
        if not ok2 then
            reportError(action.kind, done)
            mod.status = "Something went wrong; see the CET console."
        elseif done then
            mod.status = nil
        else
            mod.status = reason
        end
    end
end)

mod.advance = function(days) Empire.runDays(days or 1) end
mod.reset = function() Empire.reset() end

return mod
