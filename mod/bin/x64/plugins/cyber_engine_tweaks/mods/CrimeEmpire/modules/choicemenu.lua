-- A native-looking choice list (the same widget as dialogue and "use" prompts),
-- driven from Lua. Written for this mod.
--
-- Deliberately simple: the menu is only shown while the game itself has no
-- choices on screen. If a native prompt appears (looking at a door, a computer,
-- an NPC), the menu steps aside until it goes away, so the two never compete
-- for the scroll wheel or the use key.
--
-- Game hooks used: InteractionUIBase.OnDialogsData (to add our hub to what the
-- widget draws), the UIInteractions blackboard (which hub and row are selected)
-- and PlayerPuppet.OnAction (ChoiceScrollUp / ChoiceScrollDown / ChoiceApply).

local M = {
    hub = nil,          -- gameinteractionsvisListChoiceHubData
    callbacks = {},     -- [1-based row] = function
    shown = false,      -- we want the menu visible
    suppressed = false, -- a native prompt is up, so ours is hidden for now
    index = 0,          -- selected row, 0-based like the game
    controller = nil,   -- the InteractionUIBase widget controller
    inputThisFrame = false,
}

local function blackboard()
    local defs = GetAllBlackboardDefs().UIInteractions
    return Game.GetBlackboardSystem():Get(GetAllBlackboardDefs().UIInteractions), defs
end

local function nativeHubCount()
    local ok, count = pcall(function()
        local bb, defs = blackboard()
        local data = FromVariant(bb:GetVariant(defs.DialogChoiceHubs))
        return #data.choiceHubs
    end)
    if ok and count then return count end
    return 0
end

-- Ask the widget to redraw from the current blackboard data; our override adds our hub.
local function redraw()
    if not M.controller then return end
    pcall(function()
        local bb, defs = blackboard()
        M.controller:OnDialogsData(bb:GetVariant(defs.DialogChoiceHubs))
    end)
end

local function pushSelection()
    if not M.hub then return end
    pcall(function()
        local bb, defs = blackboard()
        bb:SetInt(defs.ActiveChoiceHubID, M.hub.id)
        bb:SetInt(defs.SelectedIndex, M.index)
    end)
end

local function visible()
    return M.shown and not M.suppressed and M.hub ~= nil
end

function M.createChoice(text, inactive)
    local choice = gameinteractionsvisListChoiceData.new()
    choice.localizedName = text
    choice.inputActionName = "None"
    if inactive then
        pcall(function()
            local t = gameinteractionsChoiceTypeWrapper.new()
            t:SetType(gameinteractionsChoiceType.Inactive)
            choice.type = t
        end)
    end
    return choice
end

local nextId = 0
function M.createHub(title, choices)
    local hub = gameinteractionsvisListChoiceHubData.new()
    hub.title = title
    hub.choices = choices
    hub.activityState = gameinteractionsvisEVisualizerActivityState.Active
    hub.hubPriority = -1
    nextId = (nextId + 1) % 1000
    hub.id = 734000000 + nextId
    return hub
end

-- Show (or replace) the menu. keepIndex keeps the current row when redrawing after an action.
function M.show(hub, callbacks, keepIndex)
    M.hub = hub
    M.callbacks = callbacks or {}
    if not keepIndex then M.index = 0 end
    local count = #hub.choices
    if M.index > count - 1 then M.index = math.max(count - 1, 0) end
    M.shown = true
    M.suppressed = nativeHubCount() > 0
    redraw()
    if not M.suppressed then pushSelection() end
end

function M.hide()
    if not M.shown then return end
    M.shown = false
    M.suppressed = false
    redraw()
    M.hub = nil
    M.callbacks = {}
end

-- Call every frame.
function M.update()
    M.inputThisFrame = false
    if not M.shown then return end
    local native = nativeHubCount() > 0
    if native ~= M.suppressed then
        M.suppressed = native
        redraw()
    end
    if not M.suppressed then pushSelection() end
end

function M.init()
    Observe("InteractionUIBase", "OnInitialize", function(this) M.controller = this end)
    Observe("InteractionUIBase", "OnDialogsData", function(this) M.controller = this end)

    Override("InteractionUIBase", "OnDialogsData", function(_, value, wrapped)
        if not visible() then return wrapped(value) end
        local ok = pcall(function()
            local data = FromVariant(value)
            local hubs = data.choiceHubs
            table.insert(hubs, M.hub)
            data.choiceHubs = hubs
            wrapped(ToVariant(data))
        end)
        if not ok then wrapped(value) end
    end)

    Observe("PlayerPuppet", "OnAction", function(_, action, consumer)
        if not visible() then return end
        local name = Game.NameToString(action:GetName(action))
        if name ~= "ChoiceScrollUp" and name ~= "ChoiceScrollDown" and name ~= "ChoiceApply" then return end
        if action:GetType(action).value ~= "BUTTON_PRESSED" then return end

        consumer:Consume()
        if M.inputThisFrame then return end
        M.inputThisFrame = true

        local count = #M.hub.choices
        if count == 0 then return end
        if name == "ChoiceScrollDown" then
            M.index = (M.index + 1) % count
            pushSelection()
        elseif name == "ChoiceScrollUp" then
            M.index = (M.index - 1) % count
            pushSelection()
        else
            local cb = M.callbacks[M.index + 1]
            if cb then cb() end
        end
    end)
end

return M
