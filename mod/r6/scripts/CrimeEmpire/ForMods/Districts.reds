// For other mods: V's hold on a district. docs/DEVELOPMENT.md, "For other mods".
// Guard a call with @if(ModuleExists("CrimeEmpire.Districts")). What is in this file stays as it is.
// Districts go by names such as "Watson", "Westbrook", "Heywood", "Santo Domingo", "Pacifica",
// "City Center" and "Dogtown": CrimeEmpireRackets.District gives the one a racket is in. A name it
// does not know gets 0.

module CrimeEmpire.Districts

import CrimeEmpire.*

public abstract class CrimeEmpireDistricts {
    // 0 none, 1 a foothold, 2 most of its rackets, 3 all of them.
    public static func Control(game: GameInstance, district: String) -> Int32 {
        let sys = CrimeEmpireSystem.GetInstance(game);
        return IsDefined(sys) ? sys.GetControl(district) : 0;
    }

    public static func RacketsOwned(game: GameInstance, district: String) -> Int32 {
        let sys = CrimeEmpireSystem.GetInstance(game);
        return IsDefined(sys) ? sys.DistrictOwned(district) : 0;
    }
}
