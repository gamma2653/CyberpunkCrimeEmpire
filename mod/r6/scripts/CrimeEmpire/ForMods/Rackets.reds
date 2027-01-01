// For other mods: the rackets, whose they are and where. docs/DEVELOPMENT.md, "For other mods".
// Guard a call with @if(ModuleExists("CrimeEmpire.Rackets")). What is in this file stays as it is.
// A racket goes by a name such as "kabuki_bd": All() lists them. A name it does not know gets
// false, "" or nothing.

module CrimeEmpire.Rackets

import CrimeEmpire.*

public abstract class CrimeEmpireRackets {
    // V owns at least one racket in this playthrough.
    public static func HasAny(game: GameInstance) -> Bool {
        let sys = CrimeEmpireSystem.GetInstance(game);
        return IsDefined(sys) && CEStanding.Started(sys);
    }

    public static func All(game: GameInstance) -> array<String> {
        let out: array<String>;
        let sys = CrimeEmpireSystem.GetInstance(game);
        if !IsDefined(sys) { return out; }
        let list = sys.GetBusinesses();
        for b in list { ArrayPush(out, b.id); }
        return out;
    }

    public static func District(game: GameInstance, racket: String) -> String {
        let b = CrimeEmpireRackets.Find(game, racket);
        return IsDefined(b) ? b.district : "";
    }

    // The gang whose racket it was, and who comes for it.
    public static func Gang(game: GameInstance, racket: String) -> String {
        let b = CrimeEmpireRackets.Find(game, racket);
        return IsDefined(b) ? b.gang : "";
    }

    // V's, and running: not one a gang has taken from V.
    public static func IsOwned(game: GameInstance, racket: String) -> Bool {
        return IsDefined(CrimeEmpireRackets.Find(game, racket)) && CrimeEmpireSystem.GetInstance(game).IsOwned(racket);
    }

    // It was V's and a gang holds it now.
    public static func IsHeld(game: GameInstance, racket: String) -> Bool {
        return IsDefined(CrimeEmpireRackets.Find(game, racket)) && CrimeEmpireSystem.GetInstance(game).IsHeld(racket);
    }

    // A gang's people are outside it.
    public static func IsUnderAttack(game: GameInstance, racket: String) -> Bool {
        return IsDefined(CrimeEmpireRackets.Find(game, racket)) && CrimeEmpireSystem.GetInstance(game).IsUnderSiege(racket);
    }

    // It has a place in the world in this playthrough. Most have one from the start; the rest get one
    // once V has been to their part of the city.
    public static func HasPlace(game: GameInstance, racket: String) -> Bool {
        return IsDefined(CrimeEmpireRackets.Find(game, racket)) && CrimeEmpireSystem.GetInstance(game).HasLocation(racket);
    }

    // Its door. Ask HasPlace first: without one this is all zeroes.
    public static func Place(game: GameInstance, racket: String) -> Vector4 {
        let none: Vector4;
        if !CrimeEmpireRackets.HasPlace(game, racket) { return none; }
        return CrimeEmpireSystem.GetInstance(game).GetLocation(racket);
    }

    // Where its people stand, V's guards or the gang that holds it. None: they stand around the door.
    public static func GuardPosts(game: GameInstance, racket: String) -> array<Vector4> {
        let none: array<Vector4>;
        if !IsDefined(CrimeEmpireRackets.Find(game, racket)) { return none; }
        return CrimeEmpireSystem.GetInstance(game).GuardPosts(racket);
    }

    private static func Find(game: GameInstance, racket: String) -> ref<CEBusiness> {
        let sys = CrimeEmpireSystem.GetInstance(game);
        return IsDefined(sys) ? sys.FindBusiness(racket) : null;
    }
}
