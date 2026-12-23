-- CET overlay window. Draws from a snapshot (Empire.view) and returns the clicked
-- action, so no game call or error can happen between ImGui.Begin and ImGui.End.

local UI = {}

local function fmt(n)
    local s = tostring(math.floor(n))
    local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
    return (out:gsub("^,", ""))
end

-- The rackets of one district. Returns the clicked action, or nil.
local function drawRackets(v, district)
    local action = nil
    for _, row in ipairs(v.businesses) do
        local b = row.def
        if b.district == district then
            ImGui.PushID(b.id)
            if row.level > 0 then
                local title = string.format("%s  [%s]  level %d", b.name, b.district, row.level)
                if row.state then
                    ImGui.TextColored(1, 0.35, 0.3, 1, title .. "  " .. row.state)
                else
                    ImGui.TextColored(0.4, 1, 0.6, 1, title)
                end
                ImGui.Text(string.format("    E$%s per day", fmt(row.income)))
                if row.upgradeCost and row.owned then
                    ImGui.SameLine()
                    if ImGui.Button(string.format("Expand (E$%s)", fmt(row.upgradeCost))) then
                        action = { kind = "upgrade", id = b.id }
                    end
                end
                ImGui.SameLine()
                if ImGui.Button(row.marked and "Move its spot here" or "Mark its spot here") then
                    action = { kind = "mark", id = b.id }
                end
            else
                ImGui.Text(string.format("%s  [%s]", b.name, b.district))
                ImGui.Text(string.format("    E$%s per day", fmt(row.income)))
                ImGui.SameLine()
                if row.locked then
                    ImGui.TextColored(0.6, 0.6, 0.6, 1, string.format("needs Street Cred %d", b.cred))
                elseif ImGui.Button(string.format("Take over (E$%s)", fmt(b.cost))) then
                    action = { kind = "buy", id = b.id }
                end
            end
            ImGui.PopID()
        end
    end
    return action
end

-- Row colours by tone: plain, good, warning, bad.
local TONES = { [0] = { 1, 1, 1 }, { 0.4, 1, 0.6 }, { 1, 0.85, 0.3 }, { 1, 0.35, 0.3 } }

-- The features' rows for one page. Returns the clicked action, or nil.
local function drawRows(rows)
    local action = nil
    for i, row in ipairs(rows) do
        ImGui.PushID("row" .. row.owner .. "." .. i)
        local c = TONES[row.tone] or TONES[0]
        ImGui.TextColored(c[1], c[2], c[3], 1, row.text)
        if row.note ~= "" then ImGui.TextColored(0.6, 0.6, 0.6, 1, "    " .. row.note) end
        for n, b in ipairs(row.buttons) do
            if n > 1 then ImGui.SameLine() end
            if not b.enabled then
                ImGui.TextColored(0.6, 0.6, 0.6, 1, b.label)
            elseif ImGui.Button(b.label .. "##" .. n) then
                action = { kind = "command", id = { row.owner, b.command } }
            end
        end
        ImGui.PopID()
    end
    return action
end

local ROW_HEADERS = {
    { page = "ops", title = "Operations" },
    { page = "crew", title = "Crew" },
    { page = "turf", title = "Turf" },
    { page = "jobs", title = "Jobs" },
    { page = "inbox", title = "Messages and offers" },
    { page = "money", title = "Money" },
}

-- Returns nil or { kind = "buy"|"upgrade"|"collect"|"bribe"|..., id = ... }
function UI.draw(v, status)
    local action = nil
    if ImGui.Begin("Crime Empire", ImGuiWindowFlags.AlwaysAutoResize) then
        if v == nil then
            ImGui.Text("Load a save to run your empire.")
        else
            ImGui.Text(string.format("Eddies: E$%s    Street Cred: %d    Raids so far: %d", fmt(v.money), v.cred, v.raids))
            ImGui.Text(string.format("Rank: %s    Empire day %d    Offers waiting: %d (see the Endersité site)", v.rank, v.day, v.offers))
            ImGui.Text(string.format("Income: E$%s per day    Uncollected: E$%s", fmt(v.perDay), fmt(v.takings)))
            if ImGui.Button("Collect takings") then action = { kind = "collect" } end
            ImGui.SameLine()
            if v.heat > 0 then
                if ImGui.Button(string.format("Bribe NCPD (E$%s)", fmt(v.bribeCost))) then action = { kind = "bribe" } end
            else
                ImGui.TextColored(0.6, 0.6, 0.6, 1, "No heat to cool")
            end

            ImGui.ProgressBar(v.heat / v.heatMax, 360, 0, string.format("Heat %d / %d", v.heat, v.heatMax))
            if v.heat >= v.raidThreshold then
                ImGui.TextColored(1, 0.35, 0.3, 1, "NCPD is watching. Raids possible each day.")
            end

            if v.fight ~= "" then
                ImGui.TextColored(1, 0.35, 0.3, 1, v.fight)
            end
            for _, line in ipairs(v.alerts) do ImGui.TextColored(1, 0.85, 0.3, 1, line) end

            if v.war then ImGui.TextColored(1, 0.85, 0.3, 1, v.war) end
            if v.job then ImGui.TextColored(1, 0.85, 0.3, 1, v.job) end
            ImGui.Text("Story: " .. v.story)

            ImGui.Separator()
            for _, d in ipairs(v.districts) do
                -- "###" keeps the header's identity (and open state) when the count changes.
                if ImGui.CollapsingHeader(string.format("%s  %d/%d###district%s", d.name, d.owned, d.total, d.name)) then
                    action = drawRackets(v, d.name) or action
                end
            end
            for _, h in ipairs(ROW_HEADERS) do
                if #v.rows[h.page] > 0 and ImGui.CollapsingHeader(h.title .. "###rows" .. h.page) then
                    action = drawRows(v.rows[h.page]) or action
                end
            end
            ImGui.Separator()
            ImGui.Text("Terminals (stand here to run the empire in game)")
            if ImGui.Button("Make this spot a terminal") then action = { kind = "placeTerminal" } end
            for i, spot in ipairs(v.terminals or {}) do
                ImGui.PushID("terminal" .. i)
                ImGui.Text(string.format("    %s  (%.0f, %.0f, %.0f)", spot.name or ("Terminal " .. i), spot.x, spot.y, spot.z))
                ImGui.SameLine()
                if ImGui.Button("Remove") then action = { kind = "removeTerminal", id = i } end
                ImGui.PopID()
            end

            ImGui.Separator()
            if ImGui.CollapsingHeader("Testing") then
                ImGui.Text("Simulate days, add eddies, or run the rules self-test (results in the CET console).")
                if ImGui.Button("Advance 1 day") then action = { kind = "advance", id = 1 } end
                ImGui.SameLine()
                if ImGui.Button("Advance 3 days") then action = { kind = "advance", id = 3 } end
                ImGui.SameLine()
                if ImGui.Button("Advance 7 days") then action = { kind = "advance", id = 7 } end
                if ImGui.Button("Give E$50,000") then action = { kind = "giveMoney", id = 50000 } end
                ImGui.SameLine()
                if ImGui.Button("Run self-test") then action = { kind = "selfTest" } end
                ImGui.Text("You are in: " .. (v.district ~= "" and v.district or "(no district reported)"))
                ImGui.Text("Fights: attack one of your rackets now (as hard as the gang is angry, or pick), hand it to its gang, or take a held one back.")
                for _, row in ipairs(v.businesses) do
                    if row.owned then
                        ImGui.PushID("test" .. row.def.id)
                        if ImGui.Button("Attack " .. row.def.name) then action = { kind = "attack", id = { row.def.id, 0 } } end
                        for force, label in ipairs({ "Hotheads", "Crew", "In force" }) do
                            ImGui.SameLine()
                            if ImGui.Button(label) then action = { kind = "attack", id = { row.def.id, force } } end
                        end
                        ImGui.SameLine()
                        if ImGui.Button("Lose it") then action = { kind = "lose", id = row.def.id } end
                        ImGui.PopID()
                    elseif row.held then
                        ImGui.PushID("test" .. row.def.id)
                        if ImGui.Button("Give back the " .. row.def.name) then action = { kind = "restore", id = row.def.id } end
                        ImGui.PopID()
                    end
                end
                if ImGui.Button(v.war and "End the gang war today" or "Start a gang war") then action = { kind = "war" } end
                ImGui.SameLine()
                if ImGui.Button("Advance the story") then action = { kind = "story" } end
                ImGui.SameLine()
                if ImGui.Button("Open a stronghold in this district") then action = { kind = "stronghold" } end
                if ImGui.Button("Call off the fight and despawn everyone") then action = { kind = "abortFight" } end
                action = drawRows(v.rows.testing) or action
            end

            ImGui.Separator()
            if status then ImGui.TextColored(1, 0.85, 0.3, 1, status) end
            for _, line in ipairs(v.log) do ImGui.Text(line) end
        end
    end
    ImGui.End()
    return action
end

return UI
