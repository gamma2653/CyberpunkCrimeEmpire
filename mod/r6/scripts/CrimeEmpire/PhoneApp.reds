// Crime Empire: lieutenants' texts in the phone's own Messages. Nothing there yet.

module CrimeEmpire

public abstract class CEPhoneApp {
    public static func IsThere() -> Bool { return false; }
    public static func Open(sys: ref<CrimeEmpireSystem>, player: ref<GameObject>) -> array<ref<IScriptable>> { let none: array<ref<IScriptable>>; return none; }
    public static func Notify(sys: ref<CrimeEmpireSystem>, m: ref<CEMessage>, title: String) -> Bool { return false; }
}
