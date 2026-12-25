-- luacheck configuration for the Cyber Engine Tweaks (CET) Lua mod.
-- CET runs LuaJIT and injects the game's RTTI types and its own API as globals.

std = "luajit"
max_line_length = false
unused_args = false -- CET callbacks have fixed signatures

read_globals = {
    -- CET API
    "GetMod", "GetSingleton", "registerForEvent", "registerHotkey", "registerInput",
    "Observe", "ObserveAfter", "ObserveBefore", "Override",
    "NewObject", "Enum", "IsDefined", "FromVariant", "ToVariant",
    "json", "spdlog", "dir",
    "ImGui", "ImGuiWindowFlags", "ImGuiCol", "ImGuiCond", "ImGuiStyleVar",

    -- Game types and singletons exposed through RTTI
    "Game", "GetPlayer", "GetAllBlackboardDefs",
    "ItemID", "TweakDBID", "TweakDB", "TweakDBInterface", "CName",
    "Vector4", "Vector3", "EulerAngles", "Quaternion", "HDRColor",
    "gamedataStatType",
    "gameinteractionsvisListChoiceData",
    "gameinteractionsvisListChoiceHubData",
    "gameinteractionsChoiceTypeWrapper",
    "gameinteractionsChoiceType",
    "gameinteractionsvisEVisualizerActivityState",
    "gameinputActionType",
    "ListenerAction",

    -- Optional dependency
    "Codeware",

    -- math.randomseed and friends live in the luajit std; listed here so
    -- seeding the RNG is never flagged as setting a read-only field.
    math = { other_fields = true },
}
