// For other mods: the rackets, whose they are and where. docs/DEVELOPMENT.md, "For other mods".
// Guard a call with @if(ModuleExists("CrimeEmpire.Rackets")). What is in this file stays as it is.
// A racket goes by a name such as "kabuki_bd": All() lists those in the game now. That can change,
// so ask again rather than keep the list. Any other name gets false, "" or nothing.

module CrimeEmpire.Rackets

import CrimeEmpire.*

public abstract class CrimeEmpireRackets {
    // V is in the business in this playthrough: owns a racket, or a gang holds one of V's.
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

    // V's, and not one a gang has taken from V. It may be shut for a few days.
    public static func IsOwned(game: GameInstance, racket: String) -> Bool {
        return IsDefined(CrimeEmpireRackets.Find(game, racket)) && CrimeEmpireSystem.GetInstance(game).IsOwned(racket);
    }

    // It was V's and a gang holds it now.
    public static func IsHeld(game: GameInstance, racket: String) -> Bool {
        return IsDefined(CrimeEmpireRackets.Find(game, racket)) && CrimeEmpireSystem.GetInstance(game).IsHeld(racket);
    }

    // A gang is attacking it now, to trash or to take it, and V can still get there. Not a drive-by,
    // sabotage or a stash raid: CrimeEmpireFights tells of those once V is there.
    public static func IsUnderAttack(game: GameInstance, racket: String) -> Bool {
        return CrimeEmpireRackets.IsOwned(game, racket) && CrimeEmpireSystem.GetInstance(game).IsUnderSiege(racket);
    }

    // It has a place in the world in this playthrough. Most get one soon after a save is first loaded,
    // the rest once V has been to their part of the city. With "Rackets find their own spots" turned
    // off in the settings, only those that had one before or that V marked.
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
