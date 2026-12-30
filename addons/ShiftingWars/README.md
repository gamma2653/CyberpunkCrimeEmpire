# Shifting Wars

An add-on for [CyberBane](https://www.nexusmods.com/cyberpunk2077/mods/35847) that lets other mods say which gangs are at war right now. By itself it does nothing: [Crime Empire](../../README.md) uses it, and any mod can.

CyberBane's gangs hate each other by a fixed list. Who pays a bounty for a dead rival, whose people clash on a contested street and whom you please by hurting a gang all follow it. With Shifting Wars, two gangs that go to war in Crime Empire are rivals in CyberBane for as long as that war lasts, and stop being rivals when it ends. The rivalries CyberBane came with are never removed.

## Install

It needs CyberBane and what CyberBane needs (redscript, Codeware). Install `ShiftingWars-<version>.zip` as any mod: with Mod Organizer 2, or by extracting it into the game folder. It is one script, saves nothing and can be removed at any time.

## Not supported by CyberBane

CyberBane's add-on API has no call to change who is at war, so this writes to its list of rivalries directly. That is not part of what its author promises to keep, and an update of CyberBane can break it without a word. If the gangs' rivalries look wrong, remove this first. Please report problems here, not to CyberBane.

## For mod authors

```swift
@if(ModuleExists("ShiftingWars"))
import ShiftingWars.*

@if(ModuleExists("ShiftingWars"))
func MyWarBegan() -> Void {
    ShiftingWarsAPI.Declare(n"TygerClaws", n"Animals");   // false when nothing changed
}
```

`End(a, b)`, `EndAll()`, `IsDeclared(a, b)`, `AreRivals(a, b)` and `IsReady()` are described at the top of [the script](mod/r6/scripts/ShiftingWars/ShiftingWars.reds). Nothing is saved: declare your wars again each session. A rivalry of CyberBane's own stays when a war declared on top of it ends.
