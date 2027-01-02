// Crime Empire: plug-in points. A feature is one class in a file of its own,
// with one line in CrimeEmpireSystem.Features(). It hears what happens, changes
// numbers, runs its own day, and puts rows with buttons on the site, in the
// overlay and in the terminal menu. See "Adding a feature" in docs/DEVELOPMENT.md.

module CrimeEmpire

// A line on a page, with a button for each thing V can do about it.
public class CERow extends IScriptable {
    public let owner: Int32;            // set by the system when it collects rows
    public let text: String;
    public let title: String;           // short name for the choice prompt, which has one line for it; "" = the text
    public let note: String;            // smaller grey line under it; "" for none
    public let tone: Int32;             // 0 plain, 1 good, 2 warning, 3 bad
    public let buttons: array<String>;  // labels
    public let commands: array<String>; // what each button passes to its feature's Command()
    public let enabled: array<Bool>;

    public static func Make(text: String, note: String, tone: Int32) -> ref<CERow> {
        let r = new CERow();
        r.text = text;
        r.note = note;
        r.tone = tone;
        return r;
    }

    // Adds a button and returns the row, so calls can be chained.
    public func Button(label: String, command: String, enabled: Bool) -> ref<CERow> {
        ArrayPush(this.buttons, label);
        ArrayPush(this.commands, command);
        ArrayPush(this.enabled, enabled);
        return this;
    }
}

// Everything here does nothing; a feature overrides what it needs.
public abstract class CEFeature extends IScriptable {
    // Stable number: 1 phone, 2 crew, 3 bosses, 4 city power, 5 trouble, 6 standing, 7 ground, 8 story ties, 10 the site, 11 the fixers, 12 the Relic, 13 personal errands, 14 friends of V, 15 the endgame, 16 what people say, 17 calls, 18 CyberBane, 19 V's cut, 9 the self-test's double., 20 the journal
    public func Owner() -> Int32 { return 0; }

    // Every fact it uses, without the prefix.
    public func FactKeys(sys: ref<CrimeEmpireSystem>) -> array<String> { let none: array<String>; return none; }

    // Self-test, after a feature's own checks: a blank empire holds none of its facts.
    protected func CheckBlank(sys: ref<CrimeEmpireSystem>, name: String) -> Void {
        sys.TestBlank();
        let keys = this.FactKeys(sys);
        let clean = ArraySize(keys) > 0;
        for key in keys {
            if sys.GetFact(key) != 0 { clean = false; }
        }
        sys.Check(clean, name + ": a blank empire holds none of its facts");
    }

    // Once per simulated day. Takings, heat and pressure may be changed here, through their facts.
    public func RunDay(sys: ref<CrimeEmpireSystem>, day: Int32) -> Void {}

    // Something happened. Often in the middle of the day loop: send messages and
    // set your own facts, but leave takings, heat and pressure to RunDay.
    public func Heard(sys: ref<CrimeEmpireSystem>, event: String, id: String, amount: Int32) -> Void {}

    // Changes a number, or returns it as it came.
    public func Modify(sys: ref<CrimeEmpireSystem>, what: String, id: String, value: Int32) -> Int32 { return value; }

    // Lines for a page: a site tab, "testing" or "prompt".
    public func Rows(sys: ref<CrimeEmpireSystem>, page: String) -> array<ref<CERow>> { let none: array<ref<CERow>>; return none; }

    // Things that need V now.
    public func Alerts(sys: ref<CrimeEmpireSystem>) -> array<String> { let none: array<String>; return none; }

    // One of its buttons was pressed. Returns "" or why not.
    public func Command(sys: ref<CrimeEmpireSystem>, command: String) -> String { return ""; }

    // The phone (Phone.reds). Fill in m.sender, m.text, m.days and the replies (m.Reply) for one
    // of your messages. False: the matter is over and the message vanishes. Once m.answered is
    // above 0 the reply V chose must still be in its place (m.Chosen), to be shown.
    public func Write(sys: ref<CrimeEmpireSystem>, m: ref<CEMessage>) -> Bool { return false; }

    // V chose reply `choice` (0-based). Its cost has been taken; return a reason and it is given back and the message stays open.
    public func Answered(sys: ref<CrimeEmpireSystem>, m: ref<CEMessage>, choice: Int32) -> String { return ""; }

    // It ran out of days, or was pushed out of a full inbox, unanswered. Anything sent from here should have no replies.
    public func Ignored(sys: ref<CrimeEmpireSystem>, m: ref<CEMessage>) -> Void {}

    // Another name for a sender ("gang:tyger" and so on); "" = not mine.
    public func SenderName(sys: ref<CrimeEmpireSystem>, sender: String) -> String { return ""; }

    // Testing: cancel whatever it has staged.
    public func CallOff(sys: ref<CrimeEmpireSystem>) -> Void {}

    // The site's formatting tests: its longest lines. state 2 everything V can have, 3 everything going wrong.
    public func TestStage(sys: ref<CrimeEmpireSystem>, state: Int32) -> Void {}

    // Its tests, both kinds; see CrimeEmpireSystem.Tests() for the names.
    public func Tests() -> array<ref<CETest>> { let none: array<ref<CETest>>; return none; }

    // Runs its rules test `name`, through sys.Check(), on a blank empire. Checks nothing when it is not one of its own.
    public func SelfTest(sys: ref<CrimeEmpireSystem>, name: String) -> Void {}

    // Every tick of the world layer. Never called without Codeware.
    public func WorldTick(world: ref<CrimeEmpireWorld>, sys: ref<CrimeEmpireSystem>, player: ref<PlayerPuppet>, dt: Float) -> Void {}

    // kind: as CrimeEmpireWorld.m_kind. id: the racket, "stronghold", "job" or "trouble"; in FightBegan sys.RacketOf(id) is the
    // racket, if it is at one. Note it there: trouble that was settled is forgotten by the time of FightEnded.
    public func FightBegan(world: ref<CrimeEmpireWorld>, sys: ref<CrimeEmpireSystem>, kind: Int32, id: String, center: Vector4) -> Void {}
    public func FightEnded(world: ref<CrimeEmpireWorld>, sys: ref<CrimeEmpireSystem>, kind: Int32, id: String, won: Bool) -> Void {}

    // One step of its world test `name`; false when it is not one of its own.
    @if(ModuleExists("Codeware"))
    public func AutoTest(t: ref<CrimeEmpireTest>, name: String, player: ref<PlayerPuppet>) -> Bool { return false; }
}

// One test: feature.thing.rules or feature.thing.world, and words to find it by.
public class CETest {
    public let name: String;
    public let tags: String;

    public static func Of(name: String, tags: String) -> ref<CETest> {
        let t = new CETest();
        t.name = name;
        t.tags = tags;
        return t;
    }
}

// A feature that exists only during the self-test, to try the plug-in points.
public class CETestFeature extends CEFeature {
    public let m_paydays: Int32;
    public let m_paid: Int32;
    public let m_command: String;

    public static func Id() -> Int32 { return 9; }
    public static func Key() -> String { return "test_days"; }
    public static func Income() -> Int32 { return 100; }
    public static func Extra() -> Int32 { return 7; }

    public func Owner() -> Int32 { return CETestFeature.Id(); }

    public func FactKeys(sys: ref<CrimeEmpireSystem>) -> array<String> { return [CETestFeature.Key()]; }

    public func RunDay(sys: ref<CrimeEmpireSystem>, day: Int32) -> Void {
        sys.AddFact(CETestFeature.Key(), 1);
        sys.AddBig("takings", CETestFeature.Extra());
    }

    public func Heard(sys: ref<CrimeEmpireSystem>, event: String, id: String, amount: Int32) -> Void {
        if Equals(event, "payday") {
            this.m_paydays += 1;
            this.m_paid += amount;
        }
    }

    public func Modify(sys: ref<CrimeEmpireSystem>, what: String, id: String, value: Int32) -> Int32 {
        return Equals(what, "income") ? value + CETestFeature.Income() : value;
    }

    public func Rows(sys: ref<CrimeEmpireSystem>, page: String) -> array<ref<CERow>> {
        let rows: array<ref<CERow>>;
        if Equals(page, "testing") { ArrayPush(rows, CERow.Make("A row", "", 0).Button("A button", "a:b", true)); }
        return rows;
    }

    public func Command(sys: ref<CrimeEmpireSystem>, command: String) -> String {
        this.m_command = command;
        return Equals(command, "a:b") ? "" : "Unknown command";
    }
}
