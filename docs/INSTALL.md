# Getting in

[<< back to the front page](../README.md)

## What you need

Cyberpunk 2077 **2.51** and these mods, each with whatever its own page asks for:

| Mod | Needed? | For |
|---|---|---|
| [redscript](https://www.nexusmods.com/cyberpunk2077/mods/1511) | **Yes** | the rules |
| [Cyber Engine Tweaks](https://www.nexusmods.com/cyberpunk2077/mods/107) 1.39 or newer | **Yes** | the day clock, terminal spots and the overlay |
| [Codeware](https://www.nexusmods.com/cyberpunk2077/mods/7780) | Recommended | everything that happens in the street. It needs [RED4ext](https://www.nexusmods.com/cyberpunk2077/mods/2380). |
| [Browser Extension](https://www.nexusmods.com/cyberpunk2077/mods/10038) | Recommended | Endersité, the site on the computers |
| [Mod Settings](https://www.nexusmods.com/cyberpunk2077/mods/4885) | With Browser Extension | the settings page |
| [Audioware](https://www.nexusmods.com/cyberpunk2077/mods/12001) | Optional | the voices of everybody who calls or texts V. Without it there are subtitles only. It needs Codeware. |

Take the versions made for your version of the game. Start the game once with only these, to see that they work, before adding Crime Empire.

## Download

Get **`CrimeEmpire-<version>.zip`** from the [latest release](https://github.com/gamma2653/CyberpunkCrimeEmpire/releases/latest), under *Assets*. Not "Source code": that is the workshop, not the mod.

To try what is not in a version yet, there are the development builds: on the [releases page](https://github.com/gamma2653/CyberpunkCrimeEmpire/releases), the newest one marked *Pre-release*, such as `0.2.0-dev.3`. One is made with every change, and none is played through. Back up your saves first.

## Mod Organizer 2

1. Click **Install a new mod from an archive** (the first button of the toolbar, or Ctrl+M) and pick the zip.
2. Keep the name "Crime Empire" and click **OK**. There is nothing to choose or move: `archive`, `bin` and `r6` are already where MO2 wants them.
3. Tick **Crime Empire** in the list on the left. Its place in the order does not matter.
4. Start the game from MO2.

Crime Empire itself needs no Root Builder. Cyber Engine Tweaks and RED4ext do, unless you install those two into the game folder by hand.

## By hand

Extract the zip into the game folder, the one that holds `bin`, `r6` and `archive`, and let the folders merge. On Steam: right-click the game, *Manage > Browse local files*.

Vortex has not been tried.

## Check that it works

1. Load a save and open the Cyber Engine Tweaks overlay. There is a **Crime Empire** window.
2. With Browser Extension, use a computer with a NET tab, such as the one in V's apartment: **Endersité** is on the browser's home page.

If the game shows a redscript error at the start, something in the first table is missing or made for another version of the game. The message names the file.

## Update

- **MO2:** install the new zip under the same name and choose **Replace**. Merge would leave files behind that the new version no longer has.
- **By hand:** delete everything listed under [Remove](#remove), then extract the new zip.

Terminal spots you placed yourself are in `terminals.json`, in the mod's `CrimeEmpire` folder or in MO2's *Overwrite*. Copy it first and put it back after. If there is a `terminals.json.bad` beside it, that is a damaged list the mod kept: copy it too if you still want to rescue spots from it. The empire itself is in your saves.

## Remove

Untick or remove the mod in MO2, or delete these from the game folder:

```
bin/x64/plugins/cyber_engine_tweaks/mods/CrimeEmpire
r6/scripts/CrimeEmpire
r6/scripts/SiteKit
r6/audioware/CrimeEmpire
archive/pc/mod/CrimeEmpire.archive
```

Do it outside a fight. The empire's numbers stay in the save, where nothing reads them any more. Keep a save from before the mod in any case.
