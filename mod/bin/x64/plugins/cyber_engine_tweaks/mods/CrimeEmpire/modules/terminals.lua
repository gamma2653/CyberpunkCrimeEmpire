-- Terminal spots: places in the world where V can run the empire.
-- Stored in terminals.json in the mod folder (shared by all saves), because
-- where your desk is does not change between playthroughs.

local Config = require("modules/config")

local T = { spots = {} }

local FILE = "terminals.json"

function T.load()
    T.spots = {}
    local f = io.open(FILE, "r")
    if not f then return end
    local text = f:read("*a")
    f:close()
    local ok, data = pcall(json.decode, text)
    if ok and type(data) == "table" then
        for _, s in ipairs(data) do
            if type(s.x) == "number" and type(s.y) == "number" and type(s.z) == "number" then
                table.insert(T.spots, { x = s.x, y = s.y, z = s.z, name = s.name })
            end
        end
    end
end

function T.save()
    local f = io.open(FILE, "w")
    if not f then return false end
    f:write(json.encode(T.spots))
    f:close()
    return true
end

-- Adds the given world position as a terminal. Returns its index.
function T.add(pos, name)
    table.insert(T.spots, { x = pos.x, y = pos.y, z = pos.z, name = name or ("Terminal " .. (#T.spots + 1)) })
    T.save()
    return #T.spots
end

function T.remove(i)
    if T.spots[i] then
        table.remove(T.spots, i)
        T.save()
    end
end

-- Index of the terminal V is standing at, or nil.
function T.at(pos)
    local r2 = Config.terminal.range * Config.terminal.range
    for i, s in ipairs(T.spots) do
        local dx, dy, dz = pos.x - s.x, pos.y - s.y, pos.z - s.z
        if dx * dx + dy * dy <= r2 and math.abs(dz) <= Config.terminal.heightTolerance then
            return i
        end
    end
    return nil
end

return T
