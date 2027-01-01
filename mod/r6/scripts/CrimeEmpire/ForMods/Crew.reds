// For other mods: who works for V. docs/DEVELOPMENT.md, "For other mods".
// Guard a call with @if(ModuleExists("CrimeEmpire.Crew")). What is in this file stays as it is.

module CrimeEmpire.Crew

import CrimeEmpire.*

public abstract class CrimeEmpireCrew {
    // One of the four lieutenants ("brick", "kenji", "static", "june") works for V.
    public static func IsHired(game: GameInstance, lieutenant: String) -> Bool {
        let sys = CrimeEmpireSystem.GetInstance(game);
        return IsDefined(sys) && IsDefined(sys.FindCrew(lieutenant)) && sys.IsHired(lieutenant);
    }
}
