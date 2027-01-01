// Crime Empire: what other mods could ask in 0.2.0 and 0.2.1. It stays, with these names and
// arguments, for a mod written against it, and nothing is added to it: what other mods ask
// now is in ForMods/, one file for each thing to ask about (docs/DEVELOPMENT.md, "For other
// mods"). Every function here is answered there.

module CrimeEmpire.Api

import CrimeEmpire.*
import CrimeEmpire.Fights.*
import CrimeEmpire.Gangs.*
import CrimeEmpire.Districts.*
import CrimeEmpire.Rackets.*
import CrimeEmpire.Crew.*

public func CrimeEmpireApiLevel() -> Int32 = 1

public abstract class CrimeEmpireAPI {
    public static func ApiLevel() -> Int32 { return CrimeEmpireApiLevel(); }
    public static func IsRunning(game: GameInstance) -> Bool { return CrimeEmpireRackets.HasAny(game); }
    public static func FightOn(game: GameInstance) -> Bool { return CrimeEmpireFights.IsOn(game); }
    public static func FightGang(game: GameInstance) -> String { return CrimeEmpireFights.Gang(game); }
    public static func Standing(game: GameInstance, gang: String) -> Int32 { return CrimeEmpireGangs.Standing(game, gang); }
    public static func IsAlly(game: GameInstance, gang: String) -> Bool { return CrimeEmpireGangs.IsAlly(game, gang); }
    public static func IsBroken(game: GameInstance, gang: String) -> Bool { return CrimeEmpireGangs.IsBroken(game, gang); }
    public static func Control(game: GameInstance, district: String) -> Int32 { return CrimeEmpireDistricts.Control(game, district); }
    public static func RacketsOwned(game: GameInstance, district: String) -> Int32 { return CrimeEmpireDistricts.RacketsOwned(game, district); }
    public static func IsHired(game: GameInstance, lieutenant: String) -> Bool { return CrimeEmpireCrew.IsHired(game, lieutenant); }
}
