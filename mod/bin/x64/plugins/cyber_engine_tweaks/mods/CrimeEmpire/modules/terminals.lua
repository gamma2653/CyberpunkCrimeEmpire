-- Terminal spots: places in the world where V can run the empire.
-- Stored in terminals.json in the mod folder (shared by all saves), because
-- where your desk is does not change between playthroughs.

local Config = require("modules/config")

local T = { spots = {} }

local FILE = "terminals.json"
local BAD = "terminals.json.bad"   -- a file that could not be read, kept before it is written over

-- Writes a whole file. True when all of it went in.
local function write(path, text)
    local f = io.open(path, "w")
    if not f then return false end
    local written = f:write(text)
    local closed = f:close()
    return (written and closed) and true or false
end

-- Takes the spots out of the file's text. False when any of it could not be read.
local function read(text)
    local ok, data = pcall(json.decode, text)
    if not ok then return false end
    -- No spots at all: an encoder may write an empty list as null.
    if data == nil then return text:match("^%s*null%s*$") ~= nil end
    if type(data) ~= "table" then return false end
    local whole = #data > 0 or next(data) == nil
    for _, s in ipairs(data) do
        if type(s) == "table" and type(s.x) == "number" and type(s.y) == "number" and type(s.z) == "number" then
            table.insert(T.spots, { x = s.x, y = s.y, z = s.z, name = type(s.name) == "string" and s.name or nil })
        else
            whole = false
        end
    end
    return whole
end

-- Returns nothing when all went well, otherwise what to tell V.
function T.load()
    T.spots = {}
    local f = io.open(FILE, "r")
    if not f then return end
    local text = f:read("*a") or ""
    f:close()
    if not text:match("%S") or read(text) then return end
    -- The next spot placed or removed writes the file again, so keep what is in it now.
    local kept = write(BAD, text)
    return string.format("%s is damaged; %d terminal spot(s) could be read. %s", FILE, #T.spots,
        kept and ("The file as it was is kept as " .. BAD .. ".") or "No copy of it could be made: save one before placing a terminal.")
end

-- True when the spots are in the file.
function T.save()
    -- Encoded first: opening the file for writing empties it.
    local ok, text = pcall(json.encode, T.spots)
    if not ok or type(text) ~= "string" then return false end
    return write(FILE, text)
end

-- Adds the given world position as a terminal. Returns its index, and whether it was saved.
function T.add(pos, name)
    table.insert(T.spots, { x = pos.x, y = pos.y, z = pos.z, name = name or ("Terminal " .. (#T.spots + 1)) })
    local saved = T.save()
    return #T.spots, saved
end

-- Returns whether the file is up to date.
function T.remove(i)
    if not T.spots[i] then return true end
    table.remove(T.spots, i)
    return T.save()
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
