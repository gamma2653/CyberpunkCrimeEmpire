// Crime Empire: what other mods may ask. While the module CrimeEmpire.Api exists, every
// function of CrimeEmpireAPI below exists, with these names and arguments: guard a call with
// @if(ModuleExists("CrimeEmpire.Api")), and your mod compiles to nothing without this one.
// A function is never removed or renamed; a later level gets a marker module of its own
// (CrimeEmpire.Api2). Nothing here changes the empire: it only answers.
//
// Gangs are "tyger", "valentinos", "sixth", "animals", "voodoo" and "barghest". Districts are
// "Watson", "Westbrook", "Heywood", "Santo Domingo", "Pacifica", "City Center" and "Dogtown".
// docs/DEVELOPMENT.md, "For other mods".

module CrimeEmpire.Api

import CrimeEmpire.*

public func CrimeEmpireApiLevel() -> Int32 = 1

public abstract class CrimeEmpireAPI {
    public static func ApiLevel() -> Int32 { return CrimeEmpireApiLevel(); }

    // V owns at least one racket in this playthrough.
    public static func IsRunning(game: GameInstance) -> Bool {
        let sys = CrimeEmpireSystem.GetInstance(game);
        return IsDefined(sys) && CEStanding.Started(sys);
    }

    // A fight of Crime Empire's is on around V: an attack on a racket, a retake, a stronghold or a job.
    // A mod that sends people after V should wait for it to end.
    public static func FightOn(game: GameInstance) -> Bool {
        let world = CrimeEmpireWorld.GetInstance(game);
        return IsDefined(world) && world.Kind() != 0;
    }

    // The gang V is fighting there: "" for none, and for hired security.
    public static func FightGang(game: GameInstance) -> String {
        let sys = CrimeEmpireSystem.GetInstance(game);
        let world = CrimeEmpireWorld.GetInstance(game);
        if !IsDefined(sys) || !IsDefined(world) || world.Kind() == 0 { return ""; }
        // In a street fight between two gangs, the one whose turf it is.
        let gang = world.Kind() == 5 ? sys.GangAt(world.FightId()) : world.Gang();
        return IsDefined(sys.FindGang(gang)) ? gang : "";
    }

    // -100 to 100: what a gang thinks of V's empire. 0 for a name it does not know.
    public static func Standing(game: GameInstance, gang: String) -> Int32 {
        let sys = CrimeEmpireSystem.GetInstance(game);
        return IsDefined(sys) && IsDefined(sys.FindGang(gang)) ? CEStanding.Get(sys, gang) : 0;
    }

    public static func IsAlly(game: GameInstance, gang: String) -> Bool {
        let sys = CrimeEmpireSystem.GetInstance(game);
        return IsDefined(sys) && IsDefined(sys.FindGang(gang)) && CEStanding.IsAlly(sys, gang);
    }

    // The empire broke this gang for good.
    public static func IsBroken(game: GameInstance, gang: String) -> Bool {
        let sys = CrimeEmpireSystem.GetInstance(game);
        return IsDefined(sys) && IsDefined(sys.FindGang(gang)) && sys.IsBroken(gang);
    }

    // V's hold on a district: 0 none, 1 a foothold, 2 most of its rackets, 3 all of them.
    public static func Control(game: GameInstance, district: String) -> Int32 {
        let sys = CrimeEmpireSystem.GetInstance(game);
        return IsDefined(sys) ? sys.GetControl(district) : 0;
    }

    public static func RacketsOwned(game: GameInstance, district: String) -> Int32 {
        let sys = CrimeEmpireSystem.GetInstance(game);
        return IsDefined(sys) ? sys.DistrictOwned(district) : 0;
    }

    // One of the four lieutenants ("brick", "kenji", "static", "june") works for V.
    public static func IsHired(game: GameInstance, lieutenant: String) -> Bool {
        let sys = CrimeEmpireSystem.GetInstance(game);
        return IsDefined(sys) && IsDefined(sys.FindCrew(lieutenant)) && sys.IsHired(lieutenant);
    }
}
