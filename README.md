# Crime Empire (Cyberpunk 2077 mod, prototype)

Build a criminal empire in Night City: take over rackets in each district, collect their takings, and keep NCPD heat under control.

This is the tier-1 prototype: a Cyber Engine Tweaks (Lua) mod with its UI in the CET overlay. Its job is to find out whether the loop is fun before investing in redscript, world content or custom UI.

## Requirements

- Cyberpunk 2077 2.51
- Cyber Engine Tweaks 1.39 or newer (nothing else)

## Install (MO2)

The mod lives in `mod/`, laid out like the game folder. In Mod Organizer 2, create an empty mod (for example "Crime Empire (dev)") and copy the contents of `mod/` into it, or link it there so edits show up without copying. Enable it in the profile you play.

## Playing

### In the world (terminals)

Pick where your operation is run from, for example the desk in V's apartment:

1. Stand on the spot, open the CET overlay and press **Make this spot a terminal** in the "Crime Empire" window (or run `GetMod("CrimeEmpire").placeTerminal()` in the CET console).
2. Close the overlay. Whenever V stands within 1.5 m of the spot, the empire's choices appear like any other interaction: scroll to pick, use key to confirm.

- **Operations** shows income per day and heat, with Collect takings, Pay off NCPD, Rackets and Close.
- **Rackets** lists every business: take it over, expand it, or see what Street Cred it needs.
- **Close** hides the menu until V steps away and comes back.
- The menu steps aside whenever the game shows its own prompt (looking at a door, a computer or a person), so the two never fight over the scroll wheel. Place the spot where nothing else is in reach, a step back from the desk rather than right at the computer.

Terminal spots are saved in `terminals.json` in the mod folder and shared by all saves. Remove them from the overlay window.

### In the CET overlay

Open the CET overlay with a save loaded and the "Crime Empire" window appears. It has every action the terminal has, plus terminal placement.

- **Take over** a business for a one-off price. Each needs some Street Cred.
- Every in-game day, each business adds its income to your **uncollected takings** and adds **heat**.
- **Collect takings** to turn them into eddies. Moving cash adds a little heat.
- Heat falls by 4 a day on its own. Above 40, NCPD may **raid** you: they seize a quarter of the uncollected takings, and heat drops.
- **Bribe NCPD** to cut heat by 25. It costs more the hotter you are.
- **Expand** a business (up to level 3) for more income and more heat.

State is stored in quest facts (`crimeempire_*`), which are written into the save, so each playthrough has its own empire and loading an older save rolls it back with everything else. Days missed while sleeping or skipping time are caught up, up to 14 at once.

## Console helpers (CET console)

```lua
GetMod("CrimeEmpire").advance(3)  -- simulate 3 days now
GetMod("CrimeEmpire").reset()     -- wipe this save's empire
GetMod("CrimeEmpire").placeTerminal()  -- make V's current spot a terminal
```

## Layout

```
mod/bin/x64/plugins/cyber_engine_tweaks/mods/CrimeEmpire/
  init.lua             CET events, tick timer, overlay
  modules/config.lua   businesses and tuning numbers
  modules/gameapi.lua  every call into the game (facts, money, time, Street Cred, messages)
  modules/empire.lua   the rules: daily takings, heat, raids, buy, expand, collect, bribe
  modules/ui.lua       ImGui window; draws a snapshot and returns the clicked action
  modules/terminals.lua     terminal spots, saved to terminals.json
  modules/terminalmenu.lua  the Operations and Rackets pages shown at a terminal
  modules/choicemenu.lua    native-looking choice list driven from Lua
```

## Status

Prototype written 2026-12-20; terminals added 2026-12-21. **Neither has run in game yet.** The terminal menu adds these game hooks to check: `InteractionUIBase.OnDialogsData` (override), the `UIInteractions` blackboard (`DialogChoiceHubs`, `ActiveChoiceHubID`, `SelectedIndex`), `PlayerPuppet.OnAction` with `ChoiceScrollUp/Down/ChoiceApply`, and `gameinteractionsvisListChoiceHubData` / `ListChoiceData`. Game calls it relies on and should be checked first: `QuestsSystem:GetFactStr/SetFactStr`, `TimeSystem:GetGameTimeStamp`, `TransactionSystem:GetItemQuantity/GiveItem/RemoveItem` with `Items.money`, `StatsSystem:GetStatValue(..., gamedataStatType.StreetCred)`, `PlayerPuppet:SetWarningMessage`.

## Roadmap

1. **Prototype (this).** Tune numbers until a run from first purchase to the full set feels right.
2. **In-world terminal.** Done as player-placed terminal spots with a native choice menu. Still open: a styled screen (Codeware UI) instead of a choice list, and fixer texts for raids and payouts (needs Phone Extension Framework).
3. **Turf.** Map pins on owned businesses, crew NPCs guarding them, rival gangs contesting a district (Tyger Claws, Valentinos, Maelstrom and so on), lieutenants with perks.
4. **Jobs.** Phone-delivered missions tied to the empire. Text only, or reused voice lines.

Port the rules to redscript at step 2, so state lives in persistent script fields and survives patches without CET.

## Design questions still open

- Is V a kingpin who delegates, or still out running the jobs?
- What does the money buy once eddies stop mattering by mid-game: upkeep, bribes, cyberware, something unique to the empire?
- When does it unlock: from the start, or after a story point?
