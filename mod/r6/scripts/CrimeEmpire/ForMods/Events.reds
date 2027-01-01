// For other mods: be told when something happens. docs/DEVELOPMENT.md, "For other mods".
// Guard what uses this with @if(ModuleExists("CrimeEmpire.Events")).
//
// Extend CrimeEmpireListener, write the functions you want, and hand one to CrimeEmpireEvents.Listen
// once a save is loaded: it answers false while Crime Empire is not there yet, so try again later.
// It is forgotten when the save is left. You are told within a few seconds of the thing, not in
// the same instant, and not of what happened while you were not listening.
//
// The functions below stay as they are. One added later has an empty body here, so a listener
// written for a newer Crime Empire compiles with an older one and is simply not told.

module CrimeEmpire.Events

import CrimeEmpire.*

public abstract class CrimeEmpireListener extends IScriptable {
    // A fight of Crime Empire's began around V. gang: who V is up against, "" for hired security.
    // racket: where, as CrimeEmpireRackets names them, "" when it is not at one.
    public func OnFightStarted(gang: String, racket: String) -> Void {}
    // It is over, however it went.
    public func OnFightEnded(gang: String, racket: String) -> Void {}
    // A racket is V's and running: bought, or won back.
    public func OnRacketTaken(racket: String) -> Void {}
    // A gang took one from V.
    public func OnRacketLost(racket: String, gang: String) -> Void {}
}

public abstract class CrimeEmpireEvents {
    public static func Listen(game: GameInstance, listener: ref<CrimeEmpireListener>) -> Bool {
        let sys = CrimeEmpireSystem.GetInstance(game);
        if !IsDefined(sys) || !IsDefined(listener) { return false; }
        sys.AddListener(listener);
        return true;
    }

    public static func Forget(game: GameInstance, listener: ref<CrimeEmpireListener>) -> Void {
        let sys = CrimeEmpireSystem.GetInstance(game);
        if IsDefined(sys) { sys.RemoveListener(listener); }
    }
}
