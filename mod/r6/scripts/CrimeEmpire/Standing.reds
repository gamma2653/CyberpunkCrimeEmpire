// Crime Empire: how each gang stands with V. Moved by what V does, for the
// empire and in the game's own story; an alliance is a deal on top of it.
// Ground.reds decides from it how a gang's guards treat V.

module CrimeEmpire

public abstract class CEStandingConfig {
    public static func Limit() -> Int32 { return 100; }        // it runs from -100 to 100
    public static func FriendlyAt() -> Int32 { return 40; }
    public static func EnemyAt() -> Int32 { return -40; }
    public static func EnemyPressure() -> Int32 { return 75; } // where a gang comes in force
}

public abstract class CEStanding {
    // V is in the business: owns a racket, or a gang holds one of V's. Until then
    // no gang treats V as anything but a stranger, whatever the number says.
    public static func Started(sys: ref<CrimeEmpireSystem>) -> Bool {
        let list = sys.GetBusinesses();
        for b in list {
            if sys.GetLevel(b.id) > 0 { return true; }
        }
        return false;
    }

    public static func Get(sys: ref<CrimeEmpireSystem>, gang: String) -> Int32 { return sys.GetFact("standing_" + gang); }

    // Counts before V has started, too: the gangs remember.
    public static func Move(sys: ref<CrimeEmpireSystem>, gang: String, delta: Int32) -> Void {
        if !IsDefined(sys.FindGang(gang)) || sys.IsBroken(gang) { return; }
        sys.SetFact("standing_" + gang, Clamp(CEStanding.Get(sys, gang) + delta, -CEStandingConfig.Limit(), CEStandingConfig.Limit()));
    }

    public static func IsAlly(sys: ref<CrimeEmpireSystem>, gang: String) -> Bool { return sys.GetFact("ally_" + gang) > 0 && !sys.IsBroken(gang); }

    // Whether the gang is after V now: holds or storms a racket, is about to, or can't stand V.
    public static func IsAngry(sys: ref<CrimeEmpireSystem>, gang: String) -> Bool {
        if sys.HeldCount(gang) > 0 || sys.GetPressure(gang) >= CEStandingConfig.EnemyPressure() { return true; }
        let list = sys.GetBusinesses();
        for b in list {
            if Equals(b.gang, gang) && sys.IsOwned(b.id) && sys.GetForce(b.id) >= 3 { return true; }
        }
        let bosses = sys.FindFeature(3) as CEBossFeature;
        if sys.GetSettings().rivalBosses && IsDefined(bosses) && bosses.GetGrudge(sys, gang) >= CEBossConfig.AngryGrudge() { return true; }
        return CEStanding.Get(sys, gang) <= CEStandingConfig.EnemyAt();
    }

    // 0 enemy, 1 neutral, 2 friendly, 3 ally.
    public static func Level(sys: ref<CrimeEmpireSystem>, gang: String) -> Int32 {
        if !CEStanding.Started(sys) || sys.IsBroken(gang) { return 1; }
        if CEStanding.IsAlly(sys, gang) { return 3; }
        if CEStanding.IsAngry(sys, gang) { return 0; }
        return CEStanding.Get(sys, gang) >= CEStandingConfig.FriendlyAt() ? 2 : 1;
    }

    public static func Name(level: Int32) -> String {
        if level <= 0 { return "ENEMY"; }
        if level == 1 { return "NEUTRAL"; }
        return level == 2 ? "FRIENDLY" : "ALLY";
    }
}

public class CEStandingFeature extends CEFeature {
    public func Owner() -> Int32 { return 6; }

    public func FactKeys(sys: ref<CrimeEmpireSystem>) -> array<String> {
        let keys: array<String>;
        let gangs = sys.GetGangs();
        for g in gangs {
            ArrayPush(keys, "standing_" + g.id);
            ArrayPush(keys, "ally_" + g.id);
        }
        return keys;
    }

    public func Tests() -> array<ref<CETest>> {
        return [
            CETest.Of("standing.level.rules", "gangs"),
            CETest.Of("standing.blank.rules", "")
        ];
    }

    public func SelfTest(sys: ref<CrimeEmpireSystem>, name: String) -> Void {
        if Equals(name, "standing.level.rules") { this.TestLevel(sys); }
        else if Equals(name, "standing.blank.rules") { this.CheckBlank(sys, "standing"); }
    }

    private func TestLevel(sys: ref<CrimeEmpireSystem>) -> Void {
        CEStanding.Move(sys, "tyger", -500);
        sys.Check(CEStanding.Get(sys, "tyger") == -CEStandingConfig.Limit() && CEStanding.Level(sys, "tyger") == 1, "standing: without a racket V is a stranger to everyone");
        sys.Buy("kabuki_bd");
        sys.Check(CEStanding.Level(sys, "tyger") == 0 && CEStanding.Level(sys, "voodoo") == 1, "standing: with one, a gang that can't stand V is an enemy");
        CEStanding.Move(sys, "tyger", CEStandingConfig.Limit() + CEStandingConfig.FriendlyAt());
        sys.Check(CEStanding.Level(sys, "tyger") == 2, "standing: and one that likes V is friendly");
        sys.SetFact("press_tyger", CEStandingConfig.EnemyPressure());
        sys.Check(CEStanding.Level(sys, "tyger") == 0, "standing: but not while it is coming for a racket");
        sys.SetFact("ally_tyger", 1);
        sys.Check(CEStanding.Level(sys, "tyger") == 3, "standing: an ally is an ally");
        sys.SetFact("broken_tyger", 1);
        CEStanding.Move(sys, "voodoo", 10);
        CEStanding.Move(sys, "nobody", 10);
        sys.Check(CEStanding.Level(sys, "tyger") == 1 && CEStanding.Get(sys, "voodoo") == 10, "standing: a broken gang is nobody's friend or enemy");
    }
}
