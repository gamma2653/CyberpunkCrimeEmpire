// For other mods: how V's empire stands with a gang. docs/DEVELOPMENT.md, "For other mods".
// Guard a call with @if(ModuleExists("CrimeEmpire.Gangs")). What is in this file stays as it is.
// Gangs are "tyger", "valentinos", "sixth", "animals", "voodoo" and "barghest".

module CrimeEmpire.Gangs

import CrimeEmpire.*

public abstract class CrimeEmpireGangs {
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
}
