// For other mods: is a fight of Crime Empire's on. docs/DEVELOPMENT.md, "For other mods".
// Guard a call with @if(ModuleExists("CrimeEmpire.Fights")). What is in this file stays as it is.

module CrimeEmpire.Fights

import CrimeEmpire.*

public abstract class CrimeEmpireFights {
    // A fight of Crime Empire's is on around V: an attack on a racket, a racket being won back or its
    // gang worn down, the story's lieutenant, a stronghold, a job, a street fight between two gangs,
    // trouble such as a drive-by or a rescue.
    // A mod that sends people after V should wait for it to end.
    public static func IsOn(game: GameInstance) -> Bool {
        let world = CrimeEmpireWorld.GetInstance(game);
        return IsDefined(world) && world.Kind() != 0;
    }

    // The gang V is fighting there: "" for none, and for hired security.
    public static func Gang(game: GameInstance) -> String {
        let sys = CrimeEmpireSystem.GetInstance(game);
        let world = CrimeEmpireWorld.GetInstance(game);
        if !IsDefined(sys) || !IsDefined(world) || world.Kind() == 0 { return ""; }
        // In a street fight between two gangs, the one whose turf it is.
        let gang = world.Kind() == 5 ? sys.GangAt(world.FightId()) : world.Gang();
        return IsDefined(sys.FindGang(gang)) ? gang : "";
    }

    // The racket it is fought at, as CrimeEmpireRackets names them: "" when it is not at one. A turf
    // war is over a racket, and fought in a street near V.
    public static func Racket(game: GameInstance) -> String {
        let sys = CrimeEmpireSystem.GetInstance(game);
        let world = CrimeEmpireWorld.GetInstance(game);
        if !IsDefined(sys) || !IsDefined(world) || world.Kind() == 0 { return ""; }
        return sys.RacketOf(world.FightId());
    }
}
