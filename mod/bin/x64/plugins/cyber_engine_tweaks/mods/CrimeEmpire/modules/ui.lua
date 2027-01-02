-- CET overlay window. Draws from a snapshot (Empire.view) and returns the clicked
-- action, so no game call or error can happen between ImGui.Begin and ImGui.End.
-- One tab per part of the empire, as on the Endersité site; Debug has tabs of its own.

local UI = {
    racket = nil,      -- picked on the Debug tab
    wipe = false,      -- the wipe button was pressed once
    reading = false,   -- the Messages tab was open when last drawn; for Empire.view
}

local WHITE, GOOD, WARN, BAD, QUIET = { 1, 1, 1 }, { 0.4, 1, 0.6 }, { 1, 0.85, 0.3 }, { 1, 0.35, 0.3 }, { 0.6, 0.6, 0.6 }
local TONES = { [0] = WHITE, GOOD, WARN, BAD, QUIET }

local function fmt(n)
    local s = tostring(math.floor(math.abs(n)))
    local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
    return (n < 0 and "-" or "") .. out
end

-- Text that breaks at the window's edge.
local function say(text, color)
    color = color or WHITE
    ImGui.PushStyleColor(ImGuiCol.Text, color[1], color[2], color[3], 1)
    ImGui.TextWrapped(tostring(text))
    ImGui.PopStyleColor()
end

-- Buttons side by side, on as many lines as the window needs. Call the result
-- with a label; true when pressed. One that is off is drawn as grey text.
local function line()
    local room = ImGui.GetContentRegionAvail()
    local used = 0
    return function(label, enabled)
        local width = ImGui.CalcTextSize((label:gsub("##.*", ""))) + 16
        if used > 0 and used + width <= room then
            ImGui.SameLine()
        else
            used = 0
        end
        used = used + width + 8
        if enabled == false then
            ImGui.TextColored(0.6, 0.6, 0.6, 1, (label:gsub("##.*", "")))
            return false
        end
        return ImGui.Button(label)
    end
end

-- The rackets of one district. Returns the clicked action, or nil.
local function drawRackets(v, district)
    local action = nil
    for _, row in ipairs(v.businesses) do
        local b = row.def
        if b.district == district then
            ImGui.PushID(b.id)
            local button
            if row.level > 0 then
                say(string.format("%s, level %d, E$%s a day%s", b.name, row.level, fmt(row.income), row.state and ("  " .. row.state) or ""), row.state and BAD or GOOD)
                button = line()
                if row.upgradeCost and row.owned and button(string.format("Expand (E$%s)", fmt(row.upgradeCost))) then
                    action = { kind = "upgrade", id = b.id }
                end
                if button(row.marked and "Move its spot here" or "Mark its spot here") then
                    action = { kind = "mark", id = b.id }
                end
            else
                say(string.format("%s, E$%s a day", b.name, fmt(row.income)))
                button = line()
                if button(row.locked and string.format("Needs Street Cred %d", b.cred) or string.format("Take over (E$%s)", fmt(b.cost)), not row.locked) then
                    action = { kind = "buy", id = b.id }
                end
            end
            ImGui.PopID()
        end
    end
    return action
end

-- The features' rows for one page. Returns the clicked action, or nil.
local function drawRows(rows)
    local action = nil
    for i, row in ipairs(rows) do
        ImGui.PushID("row" .. row.owner .. "." .. i)
        say(row.text, TONES[row.tone])
        if row.note ~= "" then say(row.note, QUIET) end
        local button = line()
        for n, b in ipairs(row.buttons) do
            if button(b.label .. "##" .. n, b.enabled) then
                action = { kind = "command", id = { row.owner, b.command } }
            end
        end
        ImGui.PopID()
    end
    return action
end

local function rowsOr(rows, nothing)
    if #rows == 0 then say(nothing, QUIET) end
    return drawRows(rows)
end

-- ---- the tabs ------------------------------------------------------------------

local function home(v)
    local action = nil
    if v.fight ~= "" then say(v.fight, BAD) end
    for _, text in ipairs(v.alerts) do say(text, WARN) end
    if v.war then say(v.war, WARN) end
    if v.job then say(v.job, WARN) end
    say(string.format("Income E$%s a day. Uncollected E$%s.", fmt(v.perDay), v.takingsText))
    local button = line()
    if button("Collect for the bankroll", v.takings > 0) then action = { kind = "collect" } end
    if button(string.format("Launder (-%d%%)", v.washCut), v.takings > 0 and v.washing == 0) then action = { kind = "wash" } end
    ImGui.ProgressBar(v.heat / v.heatMax, 360, 0, string.format("Heat %d / %d", v.heat, v.heatMax))
    if v.heat >= v.raidThreshold then say("NCPD is watching. Raids possible each day.", BAD) end
    button = line()
    if button(string.format("Bribe NCPD (E$%s)", fmt(v.bribeCost)), v.heat > 0) then action = { kind = "bribe" } end
    ImGui.Separator()
    say("Story: " .. v.story)
    action = drawRows(v.rows.ops) or action
    if #v.log > 0 then
        ImGui.Separator()
        for _, text in ipairs(v.log) do say(text, QUIET) end
    end
    return action
end

local function rackets(v)
    local action = nil
    for _, d in ipairs(v.districts) do
        -- "###" keeps the header's identity (and open state) when the count changes.
        if ImGui.CollapsingHeader(string.format("%s  %d/%d###district%s", d.name, d.owned, d.total, d.name)) then
            action = drawRackets(v, d.name) or action
        end
    end
    return action
end

local function people(v)
    local action = rowsOr(v.rows.crew, "Nobody on the crew. Hire at Endersité, under People.")
    ImGui.Separator()
    action = rowsOr(v.rows.jobs, "Jobs are on the board at Endersité, under People.") or action
    ImGui.Separator()
    say("Fixers")
    return drawRows(v.rows.fixers) or action
end

local function money(v)
    local action = nil
    say(string.format("Bankroll E$%s", v.bankText))
    say("The outfit's street money. Buys rackets, gear, crew and bribes.", QUIET)
    say(string.format("Pocket E$%s", fmt(v.pocket)))
    say("Your own eddies. They cover what the bankroll can't; your cut is the only way back.", QUIET)
    say(string.format("Clean E$%s%s", v.cleanText, v.washing > 0 and string.format(", and E$%s in %d day(s)", fmt(v.washing), v.washDays) or ""), GOOD)
    say("Takings you laundered. Officials, a headquarters and city power take nothing else.", QUIET)
    say(string.format("Takings E$%s", v.takingsText))
    say("Collect them for the bankroll, or launder them. What is in the bankroll can't be laundered.", QUIET)
    local button = line()
    if button("Collect for the bankroll", v.takings > 0) then action = { kind = "collect" } end
    if button(string.format("Launder (-%d%%, up to E$%s)", v.washCut, fmt(v.washCap)), v.takings > 0 and v.washing == 0) then action = { kind = "wash" } end
    if button("Draw the clean money into the bankroll", v.clean > 0) then action = { kind = "drawClean" } end
    ImGui.Separator()
    return drawRows(v.rows.money) or action
end

local function setup(v)
    local action = nil
    say("Terminals: stand at one of these spots to run the empire without a computer.")
    if ImGui.Button("Make this spot a terminal") then action = { kind = "placeTerminal" } end
    for i, spot in ipairs(v.terminals or {}) do
        ImGui.PushID("terminal" .. i)
        ImGui.Text(string.format("%s  (%.0f, %.0f, %.0f)", spot.name or ("Terminal " .. i), spot.x, spot.y, spot.z))
        ImGui.SameLine()
        if ImGui.Button("Remove") then action = { kind = "removeTerminal", id = i } end
        ImGui.PopID()
    end
    ImGui.Separator()
    say("Everything else is under Settings > Mods > Crime Empire.", QUIET)
    return action
end

-- ---- debug ---------------------------------------------------------------------

local function set(what, id, value) return { kind = "set", id = { what, id or "", value or 0 } } end

local function debugTime(v)
    local action = nil
    say(string.format("Empire day %d", v.day))
    local button = line()
    for _, days in ipairs({ 1, 3, 7, 14 }) do
        if button(string.format("+%d day%s", days, days > 1 and "s" or "")) then action = { kind = "advance", id = days } end
    end
    say(string.format("Bankroll E$%s", v.bankText))
    button = line()
    for _, n in ipairs({ 50000, 1000000, 100000000 }) do
        if button("+E$" .. fmt(n) .. "##street") then action = { kind = "giveMoney", id = n } end
    end
    say(string.format("Takings E$%s", v.takingsText))
    button = line()
    if button("+E$40,000##takings") then action = set("takings", nil, 40000) end
    if button("+E$10,000,000##takings") then action = set("takings", nil, 10000000) end
    if button("None##takings") then action = set("takings", nil, -v.takings) end
    say(string.format("Clean money E$%s, in the books E$%s", v.cleanText, fmt(v.washing)))
    button = line()
    if button("+E$100,000##clean") then action = set("clean", nil, 100000) end
    if button("+E$50,000,000##clean") then action = set("clean", nil, 50000000) end
    if button("None##clean") then action = set("clean", nil, -v.clean) end
    if button("Finish laundering on the next day", v.washing > 0) then action = set("washed") end
    say(string.format("Heat %d", v.heat))
    button = line()
    for _, n in ipairs({ -100, -10, 10, 50 }) do
        if button((n == -100 and "None" or string.format("%+d", n)) .. "##heat") then action = set("heat", nil, n) end
    end
    return action
end

local function debugRackets(v)
    local action = nil
    local row = v.businesses[1]
    for _, r in ipairs(v.businesses) do
        if r.def.id == UI.racket then row = r end
    end
    if not row then return nil end
    if ImGui.BeginCombo("Racket", row.def.name) then
        for _, r in ipairs(v.businesses) do
            local label = string.format("%s (%s)%s", r.def.name, r.def.district, r.held and ", held" or (r.owned and ", yours" or ""))
            -- CET answers true for the one already picked as well, pressed or not.
            local current = r.def.id == row.def.id
            if ImGui.Selectable(label .. "##" .. r.def.id, current) and not current then UI.racket = r.def.id end
        end
        ImGui.EndCombo()
    end
    local id = row.def.id
    say(string.format("%s, %s", row.def.district, row.state or (row.owned and "quiet" or "not yours")), QUIET)
    local button = line()
    if button("Take V there", row.marked) then action = { kind = "go", id = id } end
    if button("Give it to V", not row.owned) then action = set("own", id) end
    if button("Level +1", row.owned and row.level < 3) then action = set("level", id, 1) end
    if button("Level -1", row.owned and row.level > 1) then action = set("level", id, -1) end
    if button("Give it up", row.level > 0) then action = set("drop", id) end
    say("The gang attacks it now:")
    button = line()
    for force, label in ipairs({ "As angry as they are", "Hotheads", "A crew", "In force" }) do
        if button(label, row.owned) then action = { kind = "attack", id = { id, force - 1 } } end
    end
    button = line()
    if button("The gang takes it", row.owned) then action = { kind = "lose", id = id } end
    if button("The gang gives it back", row.held) then action = { kind = "restore", id = id } end
    ImGui.Separator()
    button = line()
    if button("Give V every racket") then action = set("ownall") end
    if button("Call off every fight and send everyone away") then action = { kind = "abortFight" } end
    return action
end

-- The marking pass, one racket after the other: go there, put the racket at its door,
-- then stand where each of its people should stand.
local function debugSpots(v)
    local action = nil
    local list = v.businesses
    if #list == 0 then return nil end
    UI.spot = math.max(1, math.min(UI.spot or 1, #list))
    local r = list[UI.spot]
    local id = r.def.id
    local done = 0
    for _, b in ipairs(list) do if b.byHand and (b.posts or 0) > 0 then done = done + 1 end end
    say(string.format("%d of %d    %s", UI.spot, #list, r.def.name))
    say(string.format("%s (%s). %s. Guard posts: %d of 6.", r.def.district, r.def.zone or "?", r.byHand and "Anchored by hand" or (r.marked and "At its automatic spot" or "No spot yet"), r.posts or 0), QUIET)
    say(string.format("Done so far: %d of %d (anchored by hand, with at least one post).", done, #list), QUIET)
    local button = line()
    if button("1. Take V there", r.marked) then action = { kind = "go", id = id } end
    if button("2. The racket is HERE (its door)") then action = { kind = "anchor", id = id } end
    if button("3. A guard stands HERE, facing as V does", r.marked and (r.posts or 0) < 6) then action = { kind = "post", id = id } end
    button = line()
    if button("Clear its guard posts", (r.posts or 0) > 0) then action = { kind = "clearPosts", id = id } end
    if button("Previous", UI.spot > 1) then UI.spot = UI.spot - 1 end
    if button("Next", UI.spot < #list) then UI.spot = UI.spot + 1 end
    if button("4. Next, and take V there", UI.spot < #list) then
        UI.spot = UI.spot + 1
        if list[UI.spot].marked then action = { kind = "go", id = list[UI.spot].def.id } end
    end
    ImGui.Separator()
    -- The look round: is it right, now that it is marked?
    if not UI.verdicts then
        local ok, read = pcall(function() return require("modules/empire").verdicts() end)
        UI.verdicts = ok and read or {}
    end
    local good, off = 0, 0
    for _, what in pairs(UI.verdicts) do if what == "good" then good = good + 1 else off = off + 1 end end
    local mine = UI.verdicts[id]
    say(string.format("THE LOOK ROUND    %s.    So far: %d right, %d off, %d to see.", mine == "good" and "This one: looks right" or (mine and "This one: something is off" or "This one: not seen yet"), good, off, #list - good - off), mine == "good" and GOOD or (mine and BAD or WHITE))
    button = line()
    if button("A. Show its people at their posts", (r.posts or 0) > 0) then UI.shownPosts = id; action = { kind = "showPosts", id = id } end
    if button("Take them away") then UI.shownPosts = nil; action = { kind = "hidePosts" } end
    if button("The nearest one faces as V does", (r.posts or 0) > 0) then action = { kind = "turnPost", id = { id, UI.shownPosts == id } } end
    if button("B. The gang takes it (for a retake)", r.owned) then action = { kind = "lose", id = id } end
    if button("The gang gives it back", r.held) then action = { kind = "restore", id = id } end
    button = line()
    if button("C. Looks right") then UI.verdicts[id] = "good"; action = { kind = "verdict", id = { id, "good" } } end
    if button("C. Something is off") then UI.verdicts[id] = "off"; action = { kind = "verdict", id = { id, "off" } } end
    say("A puts somebody on every post and says which posts nobody can walk from to the door. Somebody facing the wrong way: stand by them, look the way they should, and press the third button. A post in the wrong place: Clear its guard posts and mark them again, above.", QUIET)
    ImGui.Separator()
    say("Anchoring clears that racket's posts, so anchor first. Every press is saved to spots.txt.", QUIET)
    button = line()
    if button("Write spots.txt again") then action = { kind = "exportSpots" } end
    return action
end

-- The walk-through: what is new, one thing to look at after the other, each with the buttons
-- that set it up and a verdict. Every press is saved to review.txt.
local function debugWalk(v)
    local action = nil
    local list = require("modules/walk")
    if not UI.reviews then
        local ok, read = pcall(function() return require("modules/empire").reviews() end)
        UI.reviews = ok and read or {}
    end
    UI.walk = math.max(1, math.min(UI.walk or 1, #list))
    local c = list[UI.walk]
    local good, off = 0, 0
    for _, each in ipairs(list) do
        local r = UI.reviews[each.id]
        if r then if r.what == "good" then good = good + 1 else off = off + 1 end end
    end
    local mine = UI.reviews[c.id]
    if UI.walkNoteFor ~= c.id then
        UI.walkNoteFor = c.id
        UI.walkNote = mine and mine.note or ""
    end
    say(string.format("%d of %d    %s", UI.walk, #list, c.title))
    say(string.format("%s    So far: %d right, %d off, %d to see.", c.part, good, off, #list - good - off), QUIET)
    say(mine == nil and "Not seen yet" or (mine.what == "good" and "Your verdict: looks right" or "Your verdict: something is off"), mine == nil and QUIET or (mine.what == "good" and GOOD or BAD))
    ImGui.Separator()
    for i, step in ipairs(c.steps) do say(string.format("%d. %s", i, step)) end
    if c.expect then say("Right when: " .. c.expect, WARN) end
    local button = line()
    for _, b in ipairs(c.buttons or {}) do
        if button(b[1]) then action = b[2] end
    end
    ImGui.Separator()
    say("A note, if you like (what is off, or what you saw):", QUIET)
    ImGui.PushItemWidth(-1)
    UI.walkNote = ImGui.InputText("##walknote", UI.walkNote or "", 400)
    ImGui.PopItemWidth()
    button = line()
    local function verdict(what)
        UI.reviews[c.id] = { what = what, note = UI.walkNote }
        action = { kind = "review", id = { c.id, what, UI.walkNote } }
        if UI.walk < #list then UI.walk = UI.walk + 1 end
    end
    if button("Looks right, next") then verdict("good") end
    if button("Something is off, next") then verdict("off") end
    if button("Previous", UI.walk > 1) then UI.walk = UI.walk - 1 end
    if button("Skip", UI.walk < #list) then UI.walk = UI.walk + 1 end
    if button("First not seen") then
        for i, each in ipairs(list) do if not UI.reviews[each.id] then UI.walk = i; break end end
    end
    say("Every verdict is saved to review.txt in the mod's CET folder as you press it; the latest for a check counts.", QUIET)
    return action
end

local function debugPeople(v)
    local action = nil
    say(string.format("Gang pressure. From %d hotheads may come, from 65 a crew, from 75 they come to take a racket.", v.hitThreshold))
    for _, g in ipairs(v.gangs) do
        ImGui.PushID(g.id)
        say(string.format("%s: %s", g.name, g.broken and "broken" or tostring(g.pressure)), g.broken and QUIET or WHITE)
        if not g.broken then
            local button = line()
            if button("None") then action = set("pressure", g.id, -g.pressure) end
            if button("+10") then action = set("pressure", g.id, 10) end
            if button("+40") then action = set("pressure", g.id, 40) end
        end
        ImGui.PopID()
    end
    ImGui.Separator()
    say("Loyalty of the crew.")
    local hired = false
    for _, c in ipairs(v.crew) do
        if c.hired then
            hired = true
            ImGui.PushID(c.id)
            say(string.format("%s: %d", c.name, c.loyalty))
            local button = line()
            for _, n in ipairs({ -20, 20, 100 }) do
                if button(n == 100 and "Full" or string.format("%+d", n)) then action = set("loyalty", c.id, n) end
            end
            ImGui.PopID()
        end
    end
    if not hired then say("Nobody hired.", QUIET) end
    ImGui.Separator()
    local button = line()
    if button(v.war and "End the gang wars today" or "Start a gang war") then action = { kind = "war" } end
    if v.war and button("Start another gang war") then action = { kind = "anotherWar" } end
    if button("Advance the story") then action = { kind = "story" } end
    if button("Open a stronghold in this district") then action = { kind = "stronghold" } end
    return action
end

local function debugChecks(v)
    local action = nil
    say(string.format("Crime Empire %s, empire day %d", v.version, v.day))
    say("V is in " .. (v.district ~= "" and v.district or "(no district reported)") .. string.format(" at %.1f, %.1f, %.1f", v.pos.x, v.pos.y, v.pos.z))
    say("Fight: " .. (v.fight ~= "" and v.fight or "none"))
    local button = line()
    if button("Print the save's empire to the console") then action = { kind = "facts" } end
    ImGui.Separator()
    say("Self-test: checks the rules on a blank empire, then puts yours back. Results are in the CET console.")
    button = line()
    if button("Run all") then action = { kind = "selfTest" } end
    for _, group in ipairs(v.testGroups) do
        if button(group) then action = { kind = "selfTest", id = group } end
    end
    ImGui.Separator()
    say("Start over: wipes the empire in this save, bankroll included. V's own eddies stay.")
    button = line()
    if not UI.wipe then
        if button("Wipe the empire") then UI.wipe = true end
    else
        if button("Yes, wipe it") then
            UI.wipe = false
            action = { kind = "reset" }
        end
        if button("Keep it") then UI.wipe = false end
    end
    return action
end

-- ---- the window -----------------------------------------------------------------

-- Draws a bar of { title, id, draw } and returns what the open tab's buttons did.
local function tabs(name, list, v)
    local action = nil
    if ImGui.BeginTabBar(name) then
        for _, t in ipairs(list) do
            if ImGui.BeginTabItem(t[1] .. "###" .. t[2]) then
                action = t[3](v) or action
                ImGui.EndTabItem()
            end
        end
        ImGui.EndTabBar()
    end
    return action
end

local DEBUG = {
    { "Time and money", "time", debugTime },
    { "Rackets and fights", "rackets", debugRackets },
    { "Spots", "spots", debugSpots },
    { "Walk-through", "walk", debugWalk },
    { "Gangs and crew", "people", debugPeople },
    { "Events", "events", function(v) return drawRows(v.rows.testing) end },
    { "Checks", "checks", debugChecks },
}

local function debugTab(v)
    say("For testing. These change your save.", WARN)
    return tabs("crimeempire.debug", DEBUG, v)
end

-- problem: why there is no snapshot although a save is loaded.
-- Returns nil or { kind = "buy"|"upgrade"|"collect"|"bribe"|..., id = ... }
function UI.draw(v, status, problem)
    local action = nil
    UI.reading = false
    ImGui.SetNextWindowSize(620, 640, ImGuiCond.FirstUseEver)
    if ImGui.Begin("Crime Empire") then
        if v == nil then
            UI.wipe = false   -- the next save is asked about again
            say(problem or "Load a save to run your empire.", problem and BAD or WHITE)
        else
            say(string.format("Bankroll E$%s    Pocket E$%s    Clean E$%s    Heat %d    Street Cred %d    %s", v.bankText, fmt(v.pocket), v.cleanText, v.heat, v.cred, v.rank))
            if status then say(status, WARN) end
            local waiting = v.offers > 0 and string.format("Messages (%d)", v.offers) or "Messages"
            action = tabs("crimeempire.main", {
                { "Home", "home", home },
                { "Rackets", "rackets", rackets },
                { "People", "people", people },
                { "City", "city", function(s) return rowsOr(s.rows.turf, "Nothing to say about the gangs yet.") end },
                { "Money", "money", money },
                { waiting, "messages", function(s)
                    UI.reading = true
                    if s.offers > 0 then say(string.format("%d offer(s) waiting at Endersité, under Messages.", s.offers), WARN) end
                    return rowsOr(s.rows.inbox, "No texts.")
                end },
                { "Setup", "setup", setup },
                { "Debug", "debug", debugTab },
            }, v)
        end
    end
    ImGui.End()
    return action
end

return UI
