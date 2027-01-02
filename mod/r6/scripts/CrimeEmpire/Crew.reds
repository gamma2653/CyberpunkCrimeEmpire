// Crime Empire: the crew in person. Lieutenants stand at V's rackets or the
// headquarters, one of them can come along to a fight, and how loyal they are
// decides what they do there. See "Crew in person" in docs/GUIDE.md.

module CrimeEmpire

// Tuning.
public abstract class CECrewConfig {
    public static func MeetRange() -> Float { return 4.0; }       // V this close: they offer to talk
    public static func ComeRange() -> Float { return 10.0; }      // V this close: they can be told to come
    public static func ComeByPhone() -> Int32 { return 2; }       // hired crew before a call will do
    public static func CheckIn() -> Int32 { return 2; }           // loyalty for a word with them, once a day
    public static func CheckInCap() -> Int32 { return 70; }
    public static func HoldBackChance() -> Float { return 0.40; } // restless: stays out of the fight
    public static func WalkChance() -> Float { return 0.30; }     // restless: leaves halfway through it
    public static func WalkCost() -> Int32 { return 5; }          // loyalty lost by walking off
    public static func WarnUnder() -> Int32 { return 40; }        // loyalty at which they text V
    public static func WarnOver() -> Int32 { return 50; }         // and at which that is forgotten
    public static func WarnWaits() -> Int32 { return 3; }         // days the text waits for an answer
    public static func TurnUnder() -> Int32 { return 15; }        // loyalty under which they may turn on V
    public static func TurnWait() -> Int32 { return 1; }          // days between the text and that
    public static func TurnChance() -> Float { return 0.25; }
    public static func TurnSeconds() -> Float { return 5.0; }     // between the announcement and the first shot
    public static func WalkSeconds() -> Float { return 6.0; }     // before one who walks off is gone
    public static func ReachRange() -> Float { return 25.0; }     // farther than this from a fight: brought to it
    public static func LeftBehind() -> Float { return 150.0; }    // V this far: they go their own way until the next fight
    public static func LeaveRange() -> Float { return 40.0; }     // V this far: someone with nothing to do here goes
    public static func HomeRange() -> Float { return 30.0; }      // this near a racket's spot counts as being at it

    // One record each, in the order of CEConfig.Crew(). All are in tweakdb.bin.
    public static func Record(index: Int32) -> String {
        let records = ["Character.afterlife_merc_fast_melee_m_hard", "Character.afterlife_merc_generic_medium_range_m_hard", "Character.afterlife_merc_netrunner_w_hard", "Character.afterlife_merc_generic_medium_range_w_hard"];
        return records[index];
    }

    // Always the same look, the one in their picture on the phone (tools/portraits.py).
    public static func Look(index: Int32) -> CName {
        if index == 0 { return n"gang__cyberpunk_ma_merc_solo__lvl2_05"; }
        if index == 1 { return n"gang__cyberpunk_ma_merc_solo__lvl2_04"; }
        if index == 2 { return n"gang__cyberpunk_wa_gang_cyberpunk_wa_08_1"; }
        return index == 3 ? n"gang__cyberpunk_wa_gang_cyberpunk_wa_05" : n"random";
    }
}

@if(ModuleExists("Codeware"))
public static func CEHasWorld() -> Bool { return true; }

@if(!ModuleExists("Codeware"))
public static func CEHasWorld() -> Bool { return false; }

// The rules, for this feature and for any other that asks. Facts: with (crew
// index + 1), with_from (the post they left, + 1), and per lieutenant warned_,
// checkin_ and stood_ (each a day + 1).
public abstract class CECrewRules {
    // Dormant when turned off, and without Codeware, where nobody can be met.
    public static func IsOn(sys: ref<CrimeEmpireSystem>) -> Bool {
        return sys.GetSettings().crewInPerson && (CEHasWorld() || sys.IsQuiet());
    }

    public static func IndexOf(sys: ref<CrimeEmpireSystem>, id: String) -> Int32 {
        let crew = sys.GetCrew();
        let i = 0;
        while i < ArraySize(crew) {
            if Equals(crew[i].id, id) { return i; }
            i += 1;
        }
        return -1;
    }

    // Hired, and not on a job, striking or laid up.
    public static func IsAround(sys: ref<CrimeEmpireSystem>, id: String) -> Bool {
        return sys.IsHired(id) && sys.GetFact("crewback_" + id) <= 0;
    }

    // What the lieutenants say each in their own way. Brick's are the words a person recorded.
    public static func HereLine(id: String) -> String {
        switch id {
            case "kenji": return "Choom, I'm three steps behind you. Hang up and point.";
            case "static": return "You're calling me. I'm right behind you. Turn around.";
            case "june": return "I can hear you without the holo, V. Point, and I'll go.";
        }
        return "I'm with you, choom. Point, and I'll go.";
    }

    public static func HurtLine(id: String) -> String {
        switch id {
            case "kenji": return "Gig went sideways, and so did the car. I walked away, but I'm no use to you till a ripper's patched me up.";
            case "static": return "Gig went sideways. Their ICE bit back. I jacked out, but I'm no use to you till a ripper's looked at me.";
            case "june": return "Gig went sideways. Somebody knew my face. I talked my way out, mostly, but I'm no use to you till a ripper's patched me up.";
        }
        return "Gig went sideways. I got out, but I'm no use to you till a ripper's patched me up.";
    }

    public static func PaidLine(id: String, eddies: String) -> String {
        switch id {
            case "kenji": return "Gig's done. Nobody even got my plates. E$" + eddies + " is in the bankroll, less your cut.";
            case "static": return "Gig's done. The logs say I was never there. E$" + eddies + " is in the bankroll, less your cut.";
            case "june": return "Gig's done, and the client thinks it was their idea. E$" + eddies + " is in the bankroll, less your cut.";
        }
        return "Gig's done, nice and clean. E$" + eddies + " is in the bankroll, less your cut.";
    }

    // PaidLine() as it was recorded (voice/lines.json), from when job pay went to the takings.
    public static func PaidSpoken(id: String) -> String {
        switch id {
            case "kenji": return "Gig's done. Nobody even got my plates. E$# is in with the takings.";
            case "static": return "Gig's done. The logs say I was never there. E$# is in with the takings.";
            case "june": return "Gig's done, and the client thinks it was their idea. E$# is in with the takings.";
        }
        return "Gig's done, nice and clean. E$# is in with the takings.";
    }

    public static func UnhappyLine(id: String) -> String {
        switch id {
            case "kenji": return "We gotta talk. I keep wrecking cars for this and I'm not seeing the eddies. Fix that, or find some other gonk to drive you.";
            case "static": return "We gotta talk. I keep frying my nerves for this, and the eddies aren't in any account I can find. Fix that, or find another runner.";
            case "june": return "We have to talk. I keep vouching for you, and my cut doesn't cover the lies. Fix that, or find someone else to smile at your clients.";
        }
        return "We gotta talk. I keep bleeding for this and I'm not seeing the eddies. Fix that, or find some other gonk to watch your six.";
    }

    // Who is with V; "" for nobody. Sent on a job or posted, they no longer are.
    public static func With(sys: ref<CrimeEmpireSystem>) -> String {
        let i = sys.GetFact("with") - 1;
        let crew = sys.GetCrew();
        if !CECrewRules.IsOn(sys) || i < 0 || i >= ArraySize(crew) { return ""; }
        let id = crew[i].id;
        return CECrewRules.IsAround(sys, id) && sys.GetFact("crewpost_" + id) <= 0 ? id : "";
    }

    // The racket where a lieutenant is: their post, the headquarters, or one of
    // V's with a spot. "" while they are away, with V, or there is no such place.
    public static func PlaceOf(sys: ref<CrimeEmpireSystem>, id: String) -> String {
        if !CECrewRules.IsAround(sys, id) || Equals(CECrewRules.With(sys), id) { return ""; }
        let post = sys.GetCrewPost(id);
        if StrLen(post) > 0 { return post; }
        let base = sys.GetBase();
        if StrLen(base) > 0 && sys.IsOwned(base) { return base; }
        let homes: array<String>;
        let owned = sys.OwnedAll();
        for b in owned {
            if sys.HasLocation(b.id) { ArrayPush(homes, b.id); }
        }
        if ArraySize(homes) == 0 { return ""; }
        return homes[CECrewRules.IndexOf(sys, id) % ArraySize(homes)];
    }

    // How many stand at a racket in person.
    public static func StandingAt(sys: ref<CrimeEmpireSystem>, racket: String) -> Int32 {
        if !CECrewRules.IsOn(sys) || !sys.HasLocation(racket) { return 0; }
        let n = 0;
        let crew = sys.GetCrew();
        for c in crew {
            if Equals(CECrewRules.PlaceOf(sys, c.id), racket) { n += 1; }
        }
        return n;
    }

    // Why this one cannot come along now; "" when they can. near: V is within ComeRange.
    public static func WhyNotCome(sys: ref<CrimeEmpireSystem>, id: String, near: Bool) -> String {
        if !CECrewRules.IsOn(sys) { return "Lieutenants in person are turned off, or Codeware is missing"; }
        let c = sys.FindCrew(id);
        if !IsDefined(c) || !sys.IsHired(id) { return "Not on the crew"; }
        if !CECrewRules.IsAround(sys, id) { return c.name + " is away"; }
        let other = sys.FindCrew(CECrewRules.With(sys));
        if IsDefined(other) { return Equals(other.id, id) ? c.name + " is with you already" : other.name + " is with you. One at a time."; }
        if !near && CEPhone.Reach(sys) < CECrewConfig.ComeByPhone() { return "Go and get them. With " + IntToString(CECrewConfig.ComeByPhone()) + " on the crew a call will do."; }
        return "";
    }

    // They leave their post for as long as they are with V.
    public static func Join(sys: ref<CrimeEmpireSystem>, id: String) -> Void {
        sys.SetFact("with", CECrewRules.IndexOf(sys, id) + 1);
        sys.SetFact("with_from", sys.GetFact("crewpost_" + id));
        sys.SetFact("crewpost_" + id, 0);
    }

    // Nobody is with V. Whoever was goes back to the post they left, if V still has the place.
    public static func Release(sys: ref<CrimeEmpireSystem>) -> Void {
        let i = sys.GetFact("with") - 1;
        let from = sys.GetFact("with_from");
        sys.SetFact("with", 0);
        sys.SetFact("with_from", 0);
        let crew = sys.GetCrew();
        let list = sys.AllBusinesses();
        if i < 0 || i >= ArraySize(crew) || from <= 0 || from > ArraySize(list) { return; }
        let id = crew[i].id;
        if sys.IsHired(id) && sys.GetFact("crewpost_" + id) <= 0 && sys.IsOwned(list[from - 1].id) { sys.SetFact("crewpost_" + id, from); }
    }

    // Whoever has been sent elsewhere is no longer with V.
    public static func Tidy(sys: ref<CrimeEmpireSystem>) -> Void {
        if sys.GetFact("with") > 0 && Equals(CECrewRules.With(sys), "") { CECrewRules.Release(sys); }
    }

    public static func WhyNotCheckIn(sys: ref<CrimeEmpireSystem>, id: String, near: Bool) -> String {
        if !CECrewRules.IsOn(sys) || !CECrewRules.IsAround(sys, id) || !near { return "You have to be there"; }
        if sys.GetFact("checkin_" + id) == sys.GetDay() + 1 { return "You talked today"; }
        return sys.GetLoyalty(id) >= CECrewConfig.CheckInCap() ? "They're fine. Words won't make them any better." : "";
    }

    public static func CheckIn(sys: ref<CrimeEmpireSystem>, id: String) -> Void {
        sys.SetFact("checkin_" + id, sys.GetDay() + 1);
        sys.AddLoyalty(id, Min(CECrewConfig.CheckIn(), CECrewConfig.CheckInCap() - sys.GetLoyalty(id)));
    }

    // ---- in a fight ----------------------------------------------------------

    // Only after a text at least a day old that no bonus has answered since.
    public static func CanTurn(sys: ref<CrimeEmpireSystem>, id: String) -> Bool {
        let warned = sys.GetFact("warned_" + id);
        return sys.IsHired(id) && warned > 0 && sys.GetDay() - (warned - 1) >= CECrewConfig.TurnWait()
            && sys.GetFact("bonus_" + id) < warned && sys.GetLoyalty(id) < CECrewConfig.TurnUnder();
    }

    // What the one V brought does: 0 fights, 1 holds back, 2 fights but walks off
    // halfway, 3 turns on V. Only the restless do anything but fight.
    public static func Outcome(sys: ref<CrimeEmpireSystem>, id: String) -> Int32 {
        if !sys.IsRestless(id) { return 0; }
        if CECrewRules.CanTurn(sys, id) && sys.Roll(CECrewConfig.TurnChance()) { return 3; }
        if sys.Roll(CECrewConfig.HoldBackChance()) { return 1; }
        return CECrewRules.Walks(sys) ? 2 : 0;
    }

    public static func Walks(sys: ref<CrimeEmpireSystem>) -> Bool { return sys.Roll(CECrewConfig.WalkChance()); }

    public static func WalkOff(sys: ref<CrimeEmpireSystem>, id: String) -> Void {
        sys.AddLoyalty(id, -CECrewConfig.WalkCost());
        CECrewRules.Release(sys);
    }

    // They went down. A loyal one shrugs off the first time in a day; anyone else
    // is laid up. True when laid up.
    public static func GoDown(sys: ref<CrimeEmpireSystem>, id: String) -> Bool {
        let c = sys.FindCrew(id);
        if !IsDefined(c) || !CECrewRules.IsAround(sys, id) { return false; }
        let today = sys.GetDay() + 1;
        if sys.IsLoyal(id) && sys.GetFact("stood_" + id) != today {
            sys.SetFact("stood_" + id, today);
            sys.Notify(c.name + " took a bad one, and says it's nothing");
            return false;
        }
        if Equals(CECrewRules.With(sys), id) { CECrewRules.Release(sys); }
        sys.SetFact("crewback_" + id, today + sys.InjuryDays());
        sys.SetFact("crewjob_" + id, 0);
        sys.SetFact("strike_" + id, 0);
        sys.AddLoyalty(id, -CEConfig.LoyaltyHurt());
        sys.Notify(c.name + " went down and is laid up for " + CEFormat.Days(sys.InjuryDays()));
        return true;
    }

    // Off the crew for good, whatever becomes of them.
    public static func Betray(sys: ref<CrimeEmpireSystem>, id: String) -> Void {
        let c = sys.FindCrew(id);
        sys.Emit("crew_gone", id, 2);
        sys.Dismiss(id);
        sys.Notify(c.name + " turned on you");
    }
}

// Someone of the crew who is in the world.
public class CECrewBody extends IScriptable {
    public let crew: String;
    public let npc: EntityID;
    public let pos: Vector4;      // where they were put
    public let age: Float;        // seconds since then
    public let group: CName;      // whose side they were on before V's
    public let greeted: Bool;     // on V's side
    public let following: Bool;
    public let outlined: Bool;    // by this feature; in a fight the world marks its guards
    public let down: Bool;
    public let leaving: Bool;     // no business here: gone once V is out of sight
    public let goneIn: Float;     // walking off: seconds until they are gone
}

public class CECrewFeature extends CEFeature {
    private let m_bodies: array<ref<CECrewBody>>;
    private let m_fighter: String;    // who came along to the fight under way
    private let m_outcome: Int32;     // and what they do there, as Outcome()
    private let m_walked: String;     // who walked off, until V has left the place
    private let m_turnCrew: String;   // who is about to turn on V
    private let m_turnIn: Float;
    private let m_turnNow: String;    // Testing button: turn them on the next tick
    private let m_traitors: array<EntityID>;   // who turned on V, until V has left them behind
    private let m_testNear: Int32;    // self-test: 0 measures, 1 V is near everybody, 2 near nobody
    private let m_testLoyalty: Int32;
    private let m_testTold: Bool;

    public static func Unhappy() -> Int32 { return 200; }

    public func Owner() -> Int32 { return 2; }

    public func FactKeys(sys: ref<CrimeEmpireSystem>) -> array<String> {
        let keys: array<String> = ["with", "with_from"];
        let crew = sys.GetCrew();
        for c in crew {
            for prefix in ["warned_", "checkin_", "stood_"] { ArrayPush(keys, prefix + c.id); }
        }
        return keys;
    }

    // ---- the day ---------------------------------------------------------------

    public func RunDay(sys: ref<CrimeEmpireSystem>, day: Int32) -> Void {
        CECrewRules.Tidy(sys);
        if !CECrewRules.IsOn(sys) { return; }
        let crew = sys.GetCrew();
        let i = 0;
        while i < ArraySize(crew) {
            let id = crew[i].id;
            let warned = sys.GetFact("warned_" + id) > 0;
            if sys.IsHired(id) && warned && sys.GetLoyalty(id) >= CECrewConfig.WarnOver() {
                sys.SetFact("warned_" + id, 0);
                CEPhone.Drop(sys, CECrewFeature.Unhappy(), i);
            } else if sys.IsHired(id) && !warned && sys.GetLoyalty(id) < CECrewConfig.WarnUnder() {
                sys.SetFact("warned_" + id, day + 1);
                CEPhone.Send(sys, CECrewFeature.Unhappy(), i, 0);
            }
            i += 1;
        }
    }

    public func Heard(sys: ref<CrimeEmpireSystem>, event: String, id: String, amount: Int32) -> Void {
        if !Equals(event, "crew_gone") { return; }
        let i = CECrewRules.IndexOf(sys, id);
        if sys.GetFact("with") == i + 1 {
            sys.SetFact("with", 0);
            sys.SetFact("with_from", 0);
        }
        for prefix in ["warned_", "checkin_", "stood_"] { sys.SetFact(prefix + id, 0); }
        CEPhone.Forget(sys, CECrewFeature.Unhappy(), i);
    }

    // They stand there themselves, so nobody stands in for them. The lookout stays.
    public func Modify(sys: ref<CrimeEmpireSystem>, what: String, id: String, value: Int32) -> Int32 {
        if !Equals(what, "street_guards") { return value; }
        let here = CECrewRules.StandingAt(sys, id);
        return here > 0 ? Max(value - here, 1) : value;
    }

    // ---- the warning -------------------------------------------------------------

    public func Write(sys: ref<CrimeEmpireSystem>, m: ref<CEMessage>) -> Bool {
        let crew = sys.GetCrew();
        if m.kind != CECrewFeature.Unhappy() || m.a < 0 || m.a >= ArraySize(crew) { return false; }
        let c = crew[m.a];
        if !sys.IsHired(c.id) { return false; }
        m.sender = "crew:" + c.id;
        m.days = CECrewConfig.WarnWaits();
        m.text = CECrewRules.UnhappyLine(c.id);
        let bonus = "Bonus (E$" + CEFormat.Eddies(sys.BonusCost(c)) + ")";
        if m.answered > 0 {
            m.Chosen(m.answered == 1 ? bonus : "Later");
            return true;
        }
        m.Reply(bonus, 0);
        m.Reply("Later", 0);
        m.hint = "Bonus: loyalty +" + IntToString(CEConfig.LoyaltyBonus()) + ". Later: they stay unhappy, and may walk out or turn on you.";
        return true;
    }

    public func Answered(sys: ref<CrimeEmpireSystem>, m: ref<CEMessage>, choice: Int32) -> String {
        let crew = sys.GetCrew();
        return choice == 0 ? sys.PayBonus(crew[m.a].id) : "";
    }

    // ---- pages -------------------------------------------------------------------

    public func Rows(sys: ref<CrimeEmpireSystem>, page: String) -> array<ref<CERow>> {
        let rows: array<ref<CERow>>;
        if Equals(page, "testing") {
            ArrayPush(rows, CERow.Make("Crew in person", "", 0)
                .Button("Hire Brick and post him at the nearest racket", "test_post", true)
                .Button("Brick comes with V", "test_with", true)
                .Button("Make Brick restless (loyalty 10, warned yesterday)", "test_restless", true)
                .Button("Brick turns on V now", "test_turn", true));
            return rows;
        }
        if !CECrewRules.IsOn(sys) { return rows; }
        if Equals(page, "crew") {
            let crew = sys.GetCrew();
            for c in crew {
                if sys.IsHired(c.id) { ArrayPush(rows, this.MakeRow(sys, c, c.name + ": " + this.Where(sys, c.id))); }
            }
        } else if Equals(page, "prompt") && !sys.IsSomebodyElse() {
            let c = sys.FindCrew(this.Beside(sys));
            if IsDefined(c) { ArrayPush(rows, this.MakeRow(sys, c, c.name + " (" + this.Mood(sys, c.id) + ")")); }
        }
        return rows;
    }

    private func MakeRow(sys: ref<CrimeEmpireSystem>, c: ref<CECrew>, text: String) -> ref<CERow> {
        let loyalty = sys.GetLoyalty(c.id);
        let near = this.IsNear(sys, c.id, CECrewConfig.ComeRange());
        let row = CERow.Make(text, "Loyalty " + IntToString(loyalty) + ", " + this.Mood(sys, c.id) + ".", sys.IsLoyal(c.id) ? 1 : (sys.IsRestless(c.id) ? 3 : (loyalty < CECrewConfig.WarnUnder() ? 2 : 0)));
        if Equals(CECrewRules.With(sys), c.id) {
            row.Button("Stay here", "stay:" + c.id, true);
        } else {
            row.Button("Come with me", "come:" + c.id, Equals(CECrewRules.WhyNotCome(sys, c.id, near), ""));
        }
        row.Button("Check in", "check:" + c.id, Equals(CECrewRules.WhyNotCheckIn(sys, c.id, near), ""));
        row.Button("Bonus (E$" + CEFormat.Eddies(sys.BonusCost(c)) + ")", "bonus:" + c.id, sys.CanBonus(c.id) && sys.GetMoney() >= sys.BonusCost(c));
        return row;
    }

    private func Mood(sys: ref<CrimeEmpireSystem>, id: String) -> String {
        if sys.IsLoyal(id) { return "loyal"; }
        if sys.IsRestless(id) { return "restless"; }
        return sys.GetLoyalty(id) < CECrewConfig.WarnUnder() ? "unhappy" : "steady";
    }

    private func Where(sys: ref<CrimeEmpireSystem>, id: String) -> String {
        if Equals(CECrewRules.With(sys), id) {
            return this.IsNear(sys, id, CECrewConfig.LeftBehind()) ? "with you" : "will meet you at the next fight";
        }
        if CETrouble.IsHeld(sys, id) { return "held by a gang"; }
        if !CECrewRules.IsAround(sys, id) {
            let doing = "away, ";   // lent to a fixer, or on the way home
            if sys.IsStriking(id) || sys.GetFact("crewjob_" + id) > 0 { doing = "out on a job, "; }
            else if sys.IsInjured(id) { doing = "laid up, "; }
            return doing + CEFormat.Days(sys.CrewDaysLeft(id)) + " left";
        }
        let post = sys.GetCrewPost(id);
        if StrLen(post) > 0 && !sys.IsInPlay(post) { return "posted at the " + sys.PlaceName(post) + ", which is switched off"; }
        let b = sys.FindBusiness(CECrewRules.PlaceOf(sys, id));
        if !IsDefined(b) { return "around, but none of your rackets has a spot yet"; }
        let metres = sys.SpotDistance(b.id);
        return (Equals(sys.GetCrewPost(id), b.id) ? "guarding the " : "at the ") + b.name + (metres >= 0 ? ", " + IntToString(metres) + " m away" : ", which has no spot yet");
    }

    public func Command(sys: ref<CrimeEmpireSystem>, command: String) -> String {
        if StrBeginsWith(command, "test_") { return this.TestCommand(sys, command); }
        let id = StrAfterFirst(command, ":");
        let c = sys.FindCrew(id);
        if !IsDefined(c) { return "Unknown crew member"; }
        let near = this.IsNear(sys, id, CECrewConfig.ComeRange());
        if StrBeginsWith(command, "come:") {
            let why = CECrewRules.WhyNotCome(sys, id, near);
            if StrLen(why) > 0 { return why; }
            CECrewRules.Tidy(sys);
            CECrewRules.Join(sys, id);
            sys.Notify(c.name + (near ? " is with you" : " will meet you at your next fight"));
            return "";
        }
        if StrBeginsWith(command, "stay:") {
            if !Equals(CECrewRules.With(sys), id) { return c.name + " is not with you"; }
            CECrewRules.Release(sys);
            sys.Notify(c.name + " goes back to work");
            return "";
        }
        if StrBeginsWith(command, "check:") {
            let why = CECrewRules.WhyNotCheckIn(sys, id, near);
            if StrLen(why) > 0 { return why; }
            CECrewRules.CheckIn(sys, id);
            sys.Notify(c.name + " says things are " + (sys.GetLoyalty(id) < CECrewConfig.WarnUnder() ? "not good. At least you asked." : "all right. Good of you to ask."));
            return "";
        }
        return StrBeginsWith(command, "bonus:") ? sys.PayBonus(id) : "Unknown command";
    }

    // ---- testing -----------------------------------------------------------------

    private func TestCommand(sys: ref<CrimeEmpireSystem>, command: String) -> String {
        if !CECrewRules.IsOn(sys) { return "Lieutenants in person are turned off, or Codeware is missing"; }
        if Equals(command, "test_post") {
            let nearest = "";
            let owned = sys.OwnedAll();
            for b in owned {
                if sys.HasLocation(b.id) && (StrLen(nearest) == 0 || sys.SpotDistance(b.id) < sys.SpotDistance(nearest)) { nearest = b.id; }
            }
            if StrLen(nearest) == 0 { return "None of your rackets has a spot"; }
            this.TestHire(sys);
            if Equals(CECrewRules.With(sys), "brick") { CECrewRules.Release(sys); }
            return sys.PostGuard("brick", nearest);
        }
        if Equals(command, "test_restless") {
            this.TestHire(sys);
            this.MakeRestless(sys, "brick");
            return "";
        }
        if !Equals(command, "test_with") && !Equals(command, "test_turn") { return "Unknown command"; }
        this.TestHire(sys);
        if !Equals(CECrewRules.With(sys), "brick") {
            CECrewRules.Release(sys);
            CECrewRules.Join(sys, "brick");
        }
        if Equals(command, "test_turn") { this.m_turnNow = "brick"; }
        return "";
    }

    private func TestHire(sys: ref<CrimeEmpireSystem>) -> Void {
        sys.SetFact("crew_brick", 1);
        for key in ["crewback_brick", "crewout_brick", "crewjob_brick", "strike_brick"] { sys.SetFact(key, 0); }
    }

    // Loyalty 10, with the text a day old and unanswered.
    private func MakeRestless(sys: ref<CrimeEmpireSystem>, id: String) -> Void {
        let i = CECrewRules.IndexOf(sys, id);
        if sys.GetDay() < 1 { sys.SetFact("eday", 1); }
        sys.SetFact("loyal_" + id, 11);
        sys.SetFact("bonus_" + id, 0);
        sys.SetFact("warned_" + id, sys.GetDay());
        CEPhone.Forget(sys, CECrewFeature.Unhappy(), i);
        let slot = CEPhone.SendSilently(sys, CECrewFeature.Unhappy(), i, 0);
        if slot >= 0 { sys.SetFact(CEPhone.Key("d", slot), sys.GetDay() - 1); }
    }

    public func CallOff(sys: ref<CrimeEmpireSystem>) -> Void {
        CECrewRules.Release(sys);
        if sys.IsQuiet() { return; }   // the self-test touches nobody in the world
        this.m_turnCrew = "";
        this.m_turnNow = "";
        ArrayClear(this.m_traitors);
        ArrayClear(this.m_bodies);
        this.ClearStreet(sys);
    }

    @if(ModuleExists("Codeware"))
    private func ClearStreet(sys: ref<CrimeEmpireSystem>) -> Void {
        CrimeEmpireWorld.GetInstance(sys.GetGameInstance()).DespawnTagged(n"CrimeEmpire.Crew");
    }

    @if(!ModuleExists("Codeware"))
    private func ClearStreet(sys: ref<CrimeEmpireSystem>) -> Void {}

    // ---- where they are in the world ---------------------------------------------

    private func Body(id: String) -> ref<CECrewBody> {
        for b in this.m_bodies {
            if Equals(b.crew, id) { return b; }
        }
        return null;
    }

    // On their feet within range of V.
    @if(ModuleExists("Codeware"))
    private func IsNear(sys: ref<CrimeEmpireSystem>, id: String, range: Float) -> Bool {
        if this.m_testNear > 0 { return this.m_testNear == 1; }
        let b = this.Body(id);
        let player = sys.Player();
        let world = CrimeEmpireWorld.GetInstance(sys.GetGameInstance());
        return IsDefined(b) && IsDefined(player) && IsDefined(world) && b.goneIn <= 0.0 && world.IsUp(b.npc, player.GetWorldPosition(), range);
    }

    @if(!ModuleExists("Codeware"))
    private func IsNear(sys: ref<CrimeEmpireSystem>, id: String, range: Float) -> Bool { return this.m_testNear == 1; }

    // The lieutenant V could talk to now, or "". One who follows V is always
    // close, so V has to be looking at them.
    @if(ModuleExists("Codeware"))
    private func Beside(sys: ref<CrimeEmpireSystem>) -> String {
        let player = sys.Player();
        let world = CrimeEmpireWorld.GetInstance(sys.GetGameInstance());
        if !IsDefined(player) || !IsDefined(world) || world.Kind() != 0 || StrLen(this.m_turnCrew) > 0 { return ""; }
        let here = player.GetWorldPosition();
        let best = CECrewConfig.MeetRange();
        let who = "";
        for b in this.m_bodies {
            if b.greeted && !b.leaving && this.IsNear(sys, b.crew, best) {
                let there = GameInstance.GetDynamicEntitySystem().GetEntity(b.npc) as GameObject;
                let way = Vector4.Normalize(there.GetWorldPosition() - here);
                if !b.following || Vector4.Dot(player.GetWorldForward(), way) > 0.9 {
                    best = Vector4.Distance(there.GetWorldPosition(), here);
                    who = b.crew;
                }
            }
        }
        return who;
    }

    @if(!ModuleExists("Codeware"))
    private func Beside(sys: ref<CrimeEmpireSystem>) -> String { return ""; }

    // Said a moment later, over whatever the fight says on the same tick.
    @if(ModuleExists("Codeware"))
    private func Tell(world: ref<CrimeEmpireWorld>, sys: ref<CrimeEmpireSystem>, text: String) -> Void {
        world.Log("crew: " + text);
        let later = new CECrewSay();
        later.world = world;
        later.text = text;
        GameInstance.GetDelaySystem(sys.GetGameInstance()).DelayCallback(later, 0.3, false);
    }

    @if(ModuleExists("Codeware"))
    private func Remove(world: ref<CrimeEmpireWorld>, b: ref<CECrewBody>) -> Void {
        if EntityID.IsDefined(b.npc) { world.Despawn(b.npc); }
        ArrayRemove(this.m_bodies, b);
    }

    // Walkable ground a few steps from a point. The world's Around() measures
    // routes to the last fight or guarded racket, so it only serves there.
    @if(ModuleExists("Codeware"))
    private func Ground(world: ref<CrimeEmpireWorld>, nav: ref<NavigationSystem>, center: Vector4, n: Int32) -> Vector4 {
        if Vector4.Distance(world.Center(), center) < 1.0 { return world.Around(center, n, 5, 2.5); }
        let i = 0;
        while i < 6 {
            let angle = 0.5 + 1.05 * Cast<Float>(n + i);
            let spot = world.SnapCenter(nav, center + new Vector4(2.5 * CosF(angle), 2.5 * SinF(angle), 0.0, 0.0));
            let route = nav.CalculatePathOnlyHumanNavmesh(spot, center, NavGenAgentSize.Human, 1.0);
            if IsDefined(route) {
                let points = route.path;
                let last = ArraySize(points) - 1;
                if last >= 0 && Vector4.Distance(points[last], center) < 2.5 { return spot; }
            }
            i += 1;
        }
        return center;
    }

    @if(ModuleExists("Codeware"))
    private func Put(world: ref<CrimeEmpireWorld>, sys: ref<CrimeEmpireSystem>, id: String, near: Vector4) -> ref<CECrewBody> {
        let nav = GameInstance.GetNavigationSystem(sys.GetGameInstance());
        let i = CECrewRules.IndexOf(sys, id);
        let center = world.SnapCenter(nav, near);
        let b = new CECrewBody();
        b.crew = id;
        b.pos = this.Ground(world, nav, center, i);
        // Back to the middle, facing out.
        let outward = new Vector4(2.0 * b.pos.X - center.X, 2.0 * b.pos.Y - center.Y, b.pos.Z, 1.0);
        b.npc = world.SpawnLook(CECrewConfig.Record(i), CECrewConfig.Look(i), b.pos, outward, n"CrimeEmpire.Crew");
        ArrayPush(this.m_bodies, b);
        return b;
    }

    // Has them within reach of a point: as they are, or put there anew.
    @if(ModuleExists("Codeware"))
    private func Bring(world: ref<CrimeEmpireWorld>, sys: ref<CrimeEmpireSystem>, id: String, to: Vector4) -> ref<CECrewBody> {
        let b = this.Body(id);
        if IsDefined(b) {
            let coming = world.IsComing(b.npc) && Vector4.Distance(b.pos, to) < CECrewConfig.ReachRange();
            if b.goneIn <= 0.0 && (coming || world.IsUp(b.npc, to, CECrewConfig.ReachRange())) { return b; }
            this.Remove(world, b);
        }
        return this.Put(world, sys, id, to);
    }

    @if(ModuleExists("Codeware"))
    private func Follow(npc: ref<ScriptedPuppet>, player: ref<PlayerPuppet>, on: Bool) -> Void {
        if !on {
            AIHumanComponent.SetCurrentRole(npc, new AINoRole());
            return;
        }
        let names: array<CName>;
        let role = new AIFollowerRole();
        role.followerRef = CreateEntityReference("#player", names);
        role.SetFollowTarget(player);
        AIHumanComponent.SetCurrentRole(npc, role);
    }

    // ---- every tick ----------------------------------------------------------------

    @if(ModuleExists("Codeware"))
    public func WorldTick(world: ref<CrimeEmpireWorld>, sys: ref<CrimeEmpireSystem>, player: ref<PlayerPuppet>, dt: Float) -> Void {
        CECrewRules.Tidy(sys);
        if !CECrewRules.IsOn(sys) {
            if ArraySize(this.m_bodies) > 0 || ArraySize(this.m_traitors) > 0 { this.CallOff(sys); }
            return;
        }
        if !GameInstance.GetDynamicEntitySystem().IsReady() { return; }
        let i = ArraySize(this.m_bodies) - 1;
        while i >= 0 {
            this.UpdateBody(world, sys, player, this.m_bodies[i], dt);
            i -= 1;
        }
        if world.Kind() == 0 { this.Stand(world, sys, player); } else { this.WatchFight(world, sys); }
        if StrLen(this.m_turnNow) > 0 {
            let id = this.m_turnNow;
            this.m_turnNow = "";
            this.Bring(world, sys, id, player.GetWorldPosition());
            this.StartTurn(world, sys, id);
        }
        this.UpdateTurn(world, sys, player, dt);
        this.UpdateTraitors(world, player);
    }

    // Lieutenants take their places at a racket V comes near.
    @if(ModuleExists("Codeware"))
    private func Stand(world: ref<CrimeEmpireWorld>, sys: ref<CrimeEmpireSystem>, player: ref<PlayerPuppet>) -> Void {
        if player.IsReplacer() { return; }   // they work for V, not for whoever else is being played
        let nav = GameInstance.GetNavigationSystem(sys.GetGameInstance());
        let here = player.GetWorldPosition();
        let crew = sys.GetCrew();
        for c in crew {
            let place = CECrewRules.PlaceOf(sys, c.id);
            // Not back at the door the moment the fight they left is over.
            if Equals(this.m_walked, c.id) && (StrLen(place) == 0 || Vector4.Distance(here, sys.GetLocation(place)) > CEWorldConfig.StandLeaveRange()) { this.m_walked = ""; }
            if StrLen(place) > 0 && !Equals(this.m_walked, c.id) && !IsDefined(this.Body(c.id)) && sys.HasLocation(place) && !sys.IsUnderSiege(place) {
                let at = sys.GetLocation(place);
                if Vector4.Distance(here, at) < CEWorldConfig.StandRange() && nav.IsNavmeshStreamedInLocation(at, CEWorldConfig.NavmeshRadius()) {
                    world.Log("crew: " + c.id + " at " + place);
                    this.Put(world, sys, c.id, at);
                }
            }
        }
    }

    // True when they are down; the first time, the rules hear of it.
    @if(ModuleExists("Codeware"))
    private func CheckDown(world: ref<CrimeEmpireWorld>, sys: ref<CrimeEmpireSystem>, b: ref<CECrewBody>) -> Bool {
        let npc = GameInstance.GetDynamicEntitySystem().GetEntity(b.npc) as ScriptedPuppet;
        if b.down { return true; }
        if !IsDefined(npc) || (!npc.IsDead() && !ScriptedPuppet.IsDefeated(npc)) { return false; }
        b.down = true;
        if b.outlined { world.Outline(npc, false, false); }
        if Equals(this.m_turnCrew, b.crew) { this.m_turnCrew = ""; }
        CECrewRules.GoDown(sys, b.crew);
        return true;
    }

    @if(ModuleExists("Codeware"))
    private func UpdateBody(world: ref<CrimeEmpireWorld>, sys: ref<CrimeEmpireSystem>, player: ref<PlayerPuppet>, b: ref<CECrewBody>, dt: Float) -> Void {
        let des = GameInstance.GetDynamicEntitySystem();
        let here = player.GetWorldPosition();
        let fight = world.Kind() != 0;
        b.age += dt;
        let npc = des.GetEntity(b.npc) as ScriptedPuppet;
        if !IsDefined(npc) || !des.IsSpawned(b.npc) {
            // One the game refused stays on the list until V leaves, so it is not asked for every tick.
            let lost = EntityID.IsDefined(b.npc) && !world.IsComing(b.npc) && b.age > 20.0;
            if lost || Vector4.Distance(here, b.pos) > CEWorldConfig.StandLeaveRange() { this.Remove(world, b); }
            return;
        }
        let at = npc.GetWorldPosition();
        let far = Vector4.Distance(here, at);
        if this.CheckDown(world, sys, b) {
            if far > CEWorldConfig.StandLeaveRange() { this.Remove(world, b); }
            return;
        }
        if b.goneIn > 0.0 {
            b.goneIn -= dt;
            if b.goneIn <= 0.0 { this.Remove(world, b); }
            return;
        }
        if !b.greeted {
            b.greeted = true;
            b.group = npc.GetAttitudeAgent().GetAttitudeGroup();
            world.Befriend(npc, player);
        }
        let along = Equals(CECrewRules.With(sys), b.crew);
        // A follower may fight for V, so one who holds back does not follow until it is over.
        let follow = along && !(fight && this.m_outcome == 1 && Equals(this.m_fighter, b.crew));
        if NotEquals(follow, b.following) {
            b.following = follow;
            this.Follow(npc, player, follow);
            world.Befriend(npc, player);   // a change of role may change sides
        }
        if along {
            b.leaving = false;
            if !fight && far > CECrewConfig.LeftBehind() {
                this.Remove(world, b);
                return;
            }
        } else if !Equals(this.m_turnCrew, b.crew) {
            let place = CECrewRules.PlaceOf(sys, b.crew);
            b.leaving = StrLen(place) == 0 || !sys.HasLocation(place) || Vector4.Distance(at, sys.GetLocation(place)) > CECrewConfig.HomeRange();
            if !fight && far > (b.leaving ? CECrewConfig.LeaveRange() : CEWorldConfig.StandLeaveRange()) {
                this.Remove(world, b);
                return;
            }
        }
        let guards = world.Guards();
        if fight && ArrayContains(guards, b.npc) {
            b.outlined = false;   // the world marks its guards, and unmarks them afterwards
            return;
        }
        let show = sys.GetSettings().markOwnPeople && far < CEWorldConfig.TagRange();
        if NotEquals(show, b.outlined) {
            b.outlined = show;
            world.Outline(npc, false, show);
        }
    }

    // ---- fights ----------------------------------------------------------------------

    @if(ModuleExists("Codeware"))
    public func FightBegan(world: ref<CrimeEmpireWorld>, sys: ref<CrimeEmpireSystem>, kind: Int32, id: String, center: Vector4) -> Void {
        this.m_fighter = "";
        this.m_outcome = 0;
        if !CECrewRules.IsOn(sys) { return; }
        if kind == 1 || kind == 6 { this.JoinDefense(world, sys, kind, id, center); }
        // Trouble at a racket goes by its own name; a rescue is not at one.
        if kind == 9 && CETrouble.Kind(sys) != 3 { this.JoinDefense(world, sys, kind, CETrouble.Racket(sys), center); }
        let who = CECrewRules.With(sys);
        // The world gives nobody a side in a street fight between gangs.
        if StrLen(who) == 0 || kind == 5 { return; }
        this.m_fighter = who;
        this.m_outcome = CECrewRules.Outcome(sys, who);
        let player = sys.Player();
        let b = this.Bring(world, sys, who, player.GetWorldPosition());
        world.Log("crew: " + who + " came along, outcome " + IntToString(this.m_outcome));
        if this.m_outcome == 3 {
            this.StartTurn(world, sys, who);
        } else if this.m_outcome == 1 {
            this.Tell(world, sys, sys.FindCrew(who).name + " hangs back. This one is yours.");
        } else {
            world.AddGuard(b.npc);
        }
        // At a stronghold one of the crew's stand-ins was theirs.
        if kind == 7 && EntityID.IsDefined(b.npc) { this.SendHome(world, 1); }
    }

    // Whoever belongs at the racket fights there in person, not a stand-in. In a
    // turf war the fight is down the street and only the posted ones come.
    @if(ModuleExists("Codeware"))
    private func JoinDefense(world: ref<CrimeEmpireWorld>, sys: ref<CrimeEmpireSystem>, kind: Int32, id: String, center: Vector4) -> Void {
        let came = 0;
        let crew = sys.GetCrew();
        for c in crew {
            let posted = Equals(sys.GetCrewPost(c.id), id);
            if Equals(CECrewRules.PlaceOf(sys, c.id), id) && (posted || !sys.IsTurfWar(id)) {
                let b = this.Bring(world, sys, c.id, center);
                world.AddGuard(b.npc);
                if posted && EntityID.IsDefined(b.npc) { came += 1; }
            }
        }
        if kind == 1 || kind == 9 { this.SendHome(world, came); }
    }

    // Takes away this many of the generic guards sent for this fight.
    @if(ModuleExists("Codeware"))
    private func SendHome(world: ref<CrimeEmpireWorld>, count: Int32) -> Void {
        let ids = GameInstance.GetDynamicEntitySystem().GetTaggedIDs(n"CrimeEmpire.Guard");
        let i = 0;
        while i < Min(count, ArraySize(ids)) {
            world.Despawn(ids[i]);
            i += 1;
        }
    }

    // Half the enemies down: the moment one who won't see it through picks.
    @if(ModuleExists("Codeware"))
    private func WatchFight(world: ref<CrimeEmpireWorld>, sys: ref<CrimeEmpireSystem>) -> Void {
        if this.m_outcome != 2 || StrLen(this.m_fighter) == 0 || !Equals(CECrewRules.With(sys), this.m_fighter) { return; }
        let foes = world.Enemies();
        if ArraySize(foes) == 0 || 2 * (world.Standing(foes) + world.Riding()) > ArraySize(foes) + world.Riding() { return; }
        let b = this.Body(this.m_fighter);
        CECrewRules.WalkOff(sys, this.m_fighter);
        this.m_walked = this.m_fighter;
        if IsDefined(b) && !b.down {
            let npc = GameInstance.GetDynamicEntitySystem().GetEntity(b.npc) as ScriptedPuppet;
            if IsDefined(npc) && b.following { this.Follow(npc, sys.Player(), false); }
            b.following = false;
            b.goneIn = CECrewConfig.WalkSeconds();
        }
        this.Tell(world, sys, sys.FindCrew(this.m_fighter).name + " has had enough, and walks.");
        this.m_fighter = "";
    }

    @if(ModuleExists("Codeware"))
    public func FightEnded(world: ref<CrimeEmpireWorld>, sys: ref<CrimeEmpireSystem>, kind: Int32, id: String, won: Bool) -> Void {
        for b in this.m_bodies { this.CheckDown(world, sys, b); }
        let fought = this.m_outcome == 0 || this.m_outcome == 2;
        if won && fought && StrLen(this.m_fighter) > 0 && Equals(CECrewRules.With(sys), this.m_fighter) { sys.AddLoyalty(this.m_fighter, CEConfig.LoyaltyWin()); }
        this.m_fighter = "";
        this.m_outcome = 0;
    }

    // ---- turning on V ------------------------------------------------------------------

    @if(ModuleExists("Codeware"))
    private func StartTurn(world: ref<CrimeEmpireWorld>, sys: ref<CrimeEmpireSystem>, id: String) -> Void {
        this.m_turnCrew = id;
        this.m_turnIn = CECrewConfig.TurnSeconds();
        this.m_testTold = true;
        this.WarnTurn(world, sys);
    }

    @if(ModuleExists("Codeware"))
    private func WarnTurn(world: ref<CrimeEmpireWorld>, sys: ref<CrimeEmpireSystem>) -> Void {
        this.Tell(world, sys, sys.FindCrew(this.m_turnCrew).name + " isn't covering you any more. That gun is coming round to you.");
    }

    // The seconds only run while they are there to be seen.
    @if(ModuleExists("Codeware"))
    private func UpdateTurn(world: ref<CrimeEmpireWorld>, sys: ref<CrimeEmpireSystem>, player: ref<PlayerPuppet>, dt: Float) -> Void {
        if StrLen(this.m_turnCrew) == 0 { return; }
        let id = this.m_turnCrew;
        let b = this.Body(id);
        if !IsDefined(b) || !sys.IsHired(id) {
            this.m_turnCrew = "";
            return;
        }
        let npc = GameInstance.GetDynamicEntitySystem().GetEntity(b.npc) as ScriptedPuppet;
        if !IsDefined(npc) || !b.greeted { return; }
        if this.m_turnIn > 0.0 {
            this.m_turnIn -= dt;
            // The fight's own count would replace it on the next tick.
            if this.m_turnIn > 0.0 { this.WarnTurn(world, sys); }
            return;
        }
        this.m_turnCrew = "";
        if b.following { this.Follow(npc, player, false); }
        world.Outline(npc, false, false);
        npc.GetAttitudeAgent().SetAttitudeGroup(b.group);
        CEWorldUtil.SetStance(player, npc, EAIAttitude.AIA_Hostile);
        CEWorldUtil.MakeHostile(npc, player, true);
        ArrayRemove(this.m_bodies, b);
        let others = world.Guards();
        for mate in this.m_bodies {
            if mate.greeted && !mate.down { ArrayPush(others, mate.npc); }
        }
        for other in others {
            let friend = GameInstance.GetDynamicEntitySystem().GetEntity(other) as ScriptedPuppet;
            if IsDefined(friend) && other != b.npc { CEWorldUtil.MakeFight(npc, friend); }
        }
        ArrayPush(this.m_traitors, b.npc);
        CECrewRules.Betray(sys, id);
        this.Tell(world, sys, sys.FindCrew(id).name + " has turned on you!");
    }

    // Marked red until dead; gone once V has left them behind.
    @if(ModuleExists("Codeware"))
    private func UpdateTraitors(world: ref<CrimeEmpireWorld>, player: ref<PlayerPuppet>) -> Void {
        let i = ArraySize(this.m_traitors) - 1;
        while i >= 0 {
            let id = this.m_traitors[i];
            let npc = GameInstance.GetDynamicEntitySystem().GetEntity(id) as ScriptedPuppet;
            if !IsDefined(npc) || Vector4.Distance(npc.GetWorldPosition(), player.GetWorldPosition()) > CECrewConfig.LeftBehind() {
                world.Despawn(id);
                ArrayErase(this.m_traitors, i);
            } else {
                let up = !npc.IsDead() && !ScriptedPuppet.IsDefeated(npc);
                // Every tick: the world may still have them down as a guard, in green.
                world.Outline(npc, false, false);
                world.Outline(npc, true, up);
            }
            i -= 1;
        }
    }

    // ---- self-test -----------------------------------------------------------------------

    public func Tests() -> array<ref<CETest>> {
        return [
            CETest.Of("crew.places.rules", ""),
            CETest.Of("crew.company.rules", ""),
            CETest.Of("crew.fights.rules", "loyalty"),
            CETest.Of("crew.warning.rules", "loyalty phone"),
            CETest.Of("crew.off.rules", ""),
            CETest.Of("crew.blank.rules", ""),
            CETest.Of("crew.company.world", "fight"),
            CETest.Of("crew.betrayal.world", "fight loyalty")
        ];
    }

    public func SelfTest(sys: ref<CrimeEmpireSystem>, name: String) -> Void {
        let s = sys.GetSettings();
        let on = s.crewInPerson;
        s.crewInPerson = true;
        this.m_testNear = 2;
        if Equals(name, "crew.places.rules") { this.TestPlaces(sys); }
        else if Equals(name, "crew.company.rules") { this.TestCompany(sys); }
        else if Equals(name, "crew.fights.rules") { this.TestFights(sys); }
        else if Equals(name, "crew.warning.rules") { this.TestWarning(sys); }
        else if Equals(name, "crew.off.rules") { this.TestOff(sys); }
        else if Equals(name, "crew.blank.rules") { this.CheckBlank(sys, "crew"); }
        this.m_testNear = 0;
        s.crewInPerson = on;
    }

    // A blank empire with the Kabuki den, which has a spot, and this many hired.
    private func Stage(sys: ref<CrimeEmpireSystem>, hired: Int32) -> Void {
        sys.TestBlank();
        sys.TestForce(1);
        sys.GetSettings().crewInPerson = true;
        this.m_testNear = 2;
        sys.SetFact("lvl_kabuki_bd", 1);
        sys.SetFact("posset_kabuki_bd", 1);
        let crew = sys.GetCrew();
        let i = 0;
        while i < hired {
            sys.SetFact("crew_" + crew[i].id, 1);
            i += 1;
        }
    }

    private func TestPlaces(sys: ref<CrimeEmpireSystem>) -> Void {
        this.Stage(sys, 0);
        sys.Check(Equals(CECrewRules.With(sys), "") && Equals(CECrewRules.PlaceOf(sys, "brick"), ""), "crew: a new empire has nobody with V, and nobody unhired anywhere");
        this.Stage(sys, 1);
        sys.Check(Equals(CECrewRules.PlaceOf(sys, "brick"), "kabuki_bd"), "crew: with no post they are at one of V's rackets");
        sys.SetFact("posset_kabuki_bd", 0);
        sys.Check(Equals(CECrewRules.PlaceOf(sys, "brick"), ""), "crew: which has to have a spot");
        sys.SetFact("posset_kabuki_bd", 1);
        sys.SetFact("lvl_heywood_chop", 1);
        sys.SetFact("posset_heywood_chop", 1);
        sys.SetFact("crew_kenji", 1);
        sys.Check(!Equals(CECrewRules.PlaceOf(sys, "brick"), CECrewRules.PlaceOf(sys, "kenji")), "crew: they spread over the rackets");
        sys.SetFact("base_id", sys.BusinessIndex("heywood_chop") + 1);
        sys.SetFact("base_lvl", 1);
        sys.Check(Equals(CECrewRules.PlaceOf(sys, "brick"), "heywood_chop") && Equals(CECrewRules.PlaceOf(sys, "kenji"), "heywood_chop"), "crew: with a headquarters they are there");
        sys.PostGuard("brick", "kabuki_bd");
        sys.Check(Equals(CECrewRules.PlaceOf(sys, "brick"), "kabuki_bd"), "crew: a posted one is at the post");
        sys.SetFact("crewback_brick", sys.GetDay() + 2);
        sys.Check(Equals(CECrewRules.PlaceOf(sys, "brick"), ""), "crew: one who is away is nowhere");
    }

    private func TestCompany(sys: ref<CrimeEmpireSystem>) -> Void {
        this.Stage(sys, 1);
        sys.PostGuard("brick", "kabuki_bd");
        sys.Check(!Equals(this.Command(sys, "come:brick"), "") && Equals(CECrewRules.With(sys), ""), "crew: with one hired V has to go and get them");
        this.m_testNear = 1;
        sys.Check(Equals(this.Command(sys, "come:brick"), "") && Equals(CECrewRules.With(sys), "brick"), "crew: told in person, they come along");
        sys.Check(Equals(sys.GetCrewPost("brick"), "") && Equals(CECrewRules.PlaceOf(sys, "brick"), ""), "crew: and leave their post");
        sys.Check(Equals(this.Command(sys, "stay:brick"), "") && Equals(CECrewRules.With(sys), "") && Equals(sys.GetCrewPost("brick"), "kabuki_bd"), "crew: told to stay, they go back to it");
        sys.SetFact("crewback_brick", sys.GetDay() + 2);
        sys.Check(!Equals(this.Command(sys, "come:brick"), ""), "crew: one who is away cannot come");

        this.Stage(sys, 2);
        sys.Check(Equals(this.Command(sys, "come:brick"), "") && Equals(CECrewRules.With(sys), "brick"), "crew: with two hired a call will do");
        sys.Check(!Equals(this.Command(sys, "come:kenji"), "") && Equals(CECrewRules.With(sys), "brick"), "crew: one at a time");
        sys.SetFact("crewback_brick", sys.GetDay() + 2);
        sys.Check(Equals(CECrewRules.With(sys), "") && Equals(this.Command(sys, "come:kenji"), "") && Equals(CECrewRules.With(sys), "kenji"), "crew: sent away, they are no longer with V");
        sys.Fire("kenji");
        sys.Check(sys.GetFact("with") == 0, "crew: nor when they are let go");

        this.Stage(sys, 1);
        sys.Check(!Equals(this.Command(sys, "check:brick"), ""), "crew: checking in takes being there");
        this.m_testNear = 1;
        let before = sys.GetLoyalty("brick");
        let first = this.Command(sys, "check:brick");
        let again = this.Command(sys, "check:brick");
        sys.Check(Equals(first, "") && !Equals(again, "") && sys.GetLoyalty("brick") == before + CECrewConfig.CheckIn(), "crew: checking in helps a little, once a day");
        sys.SetFact("checkin_brick", 0);
        sys.SetFact("loyal_brick", CECrewConfig.CheckInCap());
        first = this.Command(sys, "check:brick");
        sys.SetFact("checkin_brick", 0);
        again = this.Command(sys, "check:brick");
        sys.Check(Equals(first, "") && !Equals(again, "") && sys.GetLoyalty("brick") == CECrewConfig.CheckInCap(), "crew: and only so far");
        let rows = this.Rows(sys, "crew");
        sys.Check(ArraySize(rows) == 1 && ArraySize(rows[0].buttons) == 3, "crew: a row for each one hired");
    }

    private func TestFights(sys: ref<CrimeEmpireSystem>) -> Void {
        this.Stage(sys, 2);
        sys.SetFact("loyal_brick", 91);
        sys.TestForce(2);
        sys.Check(CECrewRules.Outcome(sys, "brick") == 0, "crew: a loyal one always fights");
        sys.SetFact("loyal_brick", 51);
        sys.Check(CECrewRules.Outcome(sys, "brick") == 0, "crew: so does a steady one");
        sys.SetFact("loyal_brick", 21);
        sys.Check(CECrewRules.Outcome(sys, "brick") == 1 && CECrewRules.Walks(sys), "crew: a restless one may hold back, or walk off");
        sys.TestForce(1);
        sys.Check(CECrewRules.Outcome(sys, "brick") == 0 && !CECrewRules.Walks(sys), "crew: or fight like the rest");

        this.Command(sys, "come:brick");
        CECrewRules.WalkOff(sys, "brick");
        sys.Check(sys.GetLoyalty("brick") == 20 - CECrewConfig.WalkCost() && Equals(CECrewRules.With(sys), ""), "crew: walking off costs loyalty and leaves V alone");

        sys.SetFact("loyal_brick", 51);
        sys.PostGuard("brick", "kabuki_bd");
        this.Command(sys, "come:brick");
        let laidUp = CECrewRules.GoDown(sys, "brick");
        sys.Check(laidUp && sys.IsInjured("brick") && sys.CrewDaysLeft("brick") == sys.InjuryDays(), "crew: one who goes down is laid up");
        sys.Check(sys.GetLoyalty("brick") == 50 - CEConfig.LoyaltyHurt() && Equals(CECrewRules.With(sys), ""), "crew: and thinks less of V, who is alone");
        this.Command(sys, "come:kenji");
        sys.SetFact("loyal_kenji", 91);
        laidUp = CECrewRules.GoDown(sys, "kenji");
        sys.Check(!laidUp && !sys.IsInjured("kenji") && sys.GetLoyalty("kenji") == 90 && Equals(CECrewRules.With(sys), "kenji"), "crew: a loyal one gets up again");
        laidUp = CECrewRules.GoDown(sys, "kenji");
        sys.Check(laidUp && sys.IsInjured("kenji"), "crew: once a day");
        this.TestWin(sys);
    }

    @if(ModuleExists("Codeware"))
    private func TestWin(sys: ref<CrimeEmpireSystem>) -> Void {
        // Whatever is under way in the world is put back afterwards.
        let bodies = this.m_bodies;
        let fighter = this.m_fighter;
        let outcome = this.m_outcome;
        ArrayClear(this.m_bodies);
        this.Stage(sys, 2);
        this.Command(sys, "come:brick");
        let before = sys.GetLoyalty("brick");
        let world = CrimeEmpireWorld.GetInstance(sys.GetGameInstance());
        this.m_fighter = "brick";
        this.m_outcome = 0;
        this.FightEnded(world, sys, 1, "kabuki_bd", false);
        sys.Check(sys.GetLoyalty("brick") == before, "crew: a fight V leaves changes nothing");
        this.m_fighter = "brick";
        this.FightEnded(world, sys, 1, "kabuki_bd", true);
        sys.Check(sys.GetLoyalty("brick") == before + CEConfig.LoyaltyWin(), "crew: a win together raises loyalty");
        this.m_fighter = "brick";
        this.m_outcome = 1;
        this.FightEnded(world, sys, 1, "kabuki_bd", true);
        sys.Check(sys.GetLoyalty("brick") == before + CEConfig.LoyaltyWin(), "crew: but not for one who held back");
        this.m_bodies = bodies;
        this.m_fighter = fighter;
        this.m_outcome = outcome;
    }

    @if(!ModuleExists("Codeware"))
    private func TestWin(sys: ref<CrimeEmpireSystem>) -> Void {}

    private func TestWarning(sys: ref<CrimeEmpireSystem>) -> Void {
        let kind = CECrewFeature.Unhappy();
        this.Stage(sys, 1);
        sys.RunDays(1);
        sys.Check(sys.GetFact("warned_brick") == 0 && !IsDefined(CEPhone.Find(sys, kind, 0)), "crew: a steady one has nothing to complain about");
        sys.SetFact("loyal_brick", 6);
        sys.TestForce(2);
        sys.Check(!CECrewRules.CanTurn(sys, "brick") && CECrewRules.Outcome(sys, "brick") != 3, "crew: nobody turns without a warning");
        sys.TestForce(1);
        sys.RunDays(1);
        let m = CEPhone.Find(sys, kind, 0);
        sys.Check(IsDefined(m) && Equals(m.sender, "crew:brick") && ArraySize(m.replies) == 2, "crew: an unhappy one texts V");
        if !IsDefined(m) { return; }
        sys.Check(!CECrewRules.CanTurn(sys, "brick"), "crew: and does not turn on the same day");
        CEPhone.Answer(sys, m.slot, 1);
        sys.RunDays(1);
        sys.Check(!IsDefined(CEPhone.Find(sys, kind, 0)), "crew: they say it once");
        sys.TestForce(2);
        sys.Check(CECrewRules.CanTurn(sys, "brick") && CECrewRules.Outcome(sys, "brick") == 3, "crew: a day later they may turn");
        sys.TestForce(1);
        sys.Check(CECrewRules.Outcome(sys, "brick") != 3, "crew: or not");
        sys.SetFact("loyal_brick", CECrewConfig.TurnUnder() + 1);
        sys.Check(!CECrewRules.CanTurn(sys, "brick"), "crew: only the worst of them");
        sys.SetFact("loyal_brick", 61);
        sys.RunDays(1);
        sys.Check(sys.GetFact("warned_brick") == 0, "crew: back in good spirits, it is forgotten");

        this.Stage(sys, 1);
        this.MakeRestless(sys, "brick");
        m = CEPhone.Find(sys, kind, 0);
        sys.TestForce(2);
        sys.Check(IsDefined(m) && CECrewRules.CanTurn(sys, "brick"), "crew: warned yesterday, they may turn today");
        if !IsDefined(m) { return; }
        let why = CEPhone.Answer(sys, m.slot, 0);
        sys.Check(Equals(why, "") && sys.GetLoyalty("brick") == 10 + CEConfig.LoyaltyBonus(), "crew: a bonus by text raises loyalty");
        sys.SetFact("loyal_brick", 6);
        sys.Check(!CECrewRules.CanTurn(sys, "brick"), "crew: and they won't turn after that");

        this.MakeRestless(sys, "brick");
        CECrewRules.Join(sys, "brick");
        CECrewRules.Betray(sys, "brick");
        sys.Check(!sys.IsHired("brick") && sys.GetFact("with") == 0 && sys.GetFact("warned_brick") == 0 && !IsDefined(CEPhone.Find(sys, kind, 0)), "crew: one who turns is gone, and leaves nothing behind");
    }

    private func TestOff(sys: ref<CrimeEmpireSystem>) -> Void {
        this.Stage(sys, 2);
        sys.PostGuard("brick", "kabuki_bd");
        sys.PostGuard("kenji", "kabuki_bd");
        let s = sys.GetSettings();
        let present = sys.StreetGuards("kabuki_bd");
        s.crewInPerson = false;
        let plain = sys.StreetGuards("kabuki_bd");
        sys.Check(plain == 3 && present == plain - 2, "crew: no stand-ins for those who are there themselves");
        this.m_testNear = 1;
        let rows = this.Rows(sys, "crew");
        sys.Check(!Equals(this.Command(sys, "come:brick"), "") && ArraySize(rows) == 0, "crew: turned off, nobody comes along");
        sys.SetFact("loyal_brick", 11);
        sys.RunDays(1);
        sys.Check(sys.GetFact("warned_brick") == 0, "crew: and nobody complains");
        s.crewInPerson = true;
        sys.SetFact("loyal_brick", 51);
        this.Command(sys, "come:brick");
        s.crewInPerson = false;
        sys.RunDays(1);
        sys.Check(sys.GetFact("with") == 0 && Equals(sys.GetCrewPost("brick"), "kabuki_bd"), "crew: whoever was along is back at their post");
        s.crewInPerson = true;
    }

    // ---- automated test --------------------------------------------------------------------

    @if(ModuleExists("Codeware"))
    public func AutoTest(t: ref<CrimeEmpireTest>, name: String, player: ref<PlayerPuppet>) -> Bool {
        if Equals(name, "crew.company.world") {
            this.RunCompany(t, player);
            return true;
        }
        if Equals(name, "crew.betrayal.world") {
            this.RunTurn(t, player);
            return true;
        }
        return false;
    }

    // Brick's body, in a list for the test's helpers; empty while there is none.
    @if(ModuleExists("Codeware"))
    private func TestBody() -> array<EntityID> {
        let ids: array<EntityID>;
        let b = this.Body("brick");
        if IsDefined(b) { ArrayPush(ids, b.npc); }
        return ids;
    }

    // Fails and moves on when a step takes too long.
    @if(ModuleExists("Codeware"))
    private func TimedOut(t: ref<CrimeEmpireTest>, seconds: Float, label: String) -> Bool {
        if t.Time() < seconds { return false; }
        t.Expect(false, label);
        t.Empire().TestForce(0);
        t.Next();
        return true;
    }

    @if(ModuleExists("Codeware"))
    private func RunCompany(t: ref<CrimeEmpireTest>, player: ref<PlayerPuppet>) -> Void {
        let sys = t.Empire();
        let world = t.World();
        let phase = t.Phase();
        let brick = this.TestBody();
        if phase == 0 {
            sys.GetSettings().crewInPerson = true;
            sys.TestOwn(t.Racket());
            this.TestHire(sys);
            CECrewRules.Release(sys);
            sys.SetFact("loyal_brick", 51);
            sys.PostGuard("brick", t.Racket());
            t.Enter(1);
            t.MoveTo(sys.GetLocation(t.Racket()));
        } else if phase == 1 {
            if t.CountUp(brick) == 0 {
                this.TimedOut(t, 40.0, "crew: Brick never turned up at his post");
                return;
            }
            if t.Time() < 8.0 { return; }
            let b = this.Body("brick");
            let npc = t.Npc(b.npc);
            t.Expect(t.Grounded(brick), "crew: Brick stands on the ground");
            t.Expect(Equals(GameObject.GetAttitudeTowards(npc, player), EAIAttitude.AIA_Friendly), "crew: Brick is friendly to V");
            t.Expect(b.outlined, "crew: Brick is outlined");
            t.Enter(2);
            t.Face(brick);
            t.Shot("crew");
        } else if phase == 2 {
            let why = this.Command(sys, "come:brick");
            t.Expect(Equals(why, "") && Equals(CECrewRules.With(sys), "brick"), "crew: Brick comes along " + why);
            this.m_testLoyalty = sys.GetLoyalty("brick");
            why = sys.DebugAttack(t.Racket(), 1);
            t.Expect(Equals(why, ""), "crew: an attack is staged " + why);
            t.Enter(3);
        } else if phase == 3 {
            if world.Kind() != 1 || world.TestSeen() < sys.AttackerCount(t.Racket()) {
                this.TimedOut(t, 40.0, "crew: the attack never started");
                return;
            }
            let guards = world.Guards();
            t.Expect(ArraySize(brick) == 1 && ArrayContains(guards, brick[0]), "crew: Brick fights beside V");
            t.Enter(4);
        } else {
            t.KillDownTo(world.Enemies(), 0);
            if sys.IsUnderSiege(t.Racket()) || world.Kind() != 0 {
                this.TimedOut(t, 30.0, "crew: the fight was not won");
                return;
            }
            t.Expect(t.CountUp(brick) == 1, "crew: Brick is still standing");
            t.Expect(sys.GetLoyalty("brick") > this.m_testLoyalty, "crew: and thinks more of V");
            t.Next();
        }
    }

    @if(ModuleExists("Codeware"))
    private func RunTurn(t: ref<CrimeEmpireTest>, player: ref<PlayerPuppet>) -> Void {
        let sys = t.Empire();
        let world = t.World();
        let phase = t.Phase();
        let traitor = this.m_traitors;
        if phase == 0 {
            sys.GetSettings().crewInPerson = true;
            sys.TestOwn(t.Racket());
            this.TestHire(sys);
            CECrewRules.Release(sys);
            this.MakeRestless(sys, "brick");
            CECrewRules.Join(sys, "brick");
            this.m_testTold = false;
            t.Enter(1);
            t.MoveTo(sys.GetLocation(t.Racket()));
        } else if phase == 1 {
            sys.TestForce(2);
            sys.DebugAttack(t.Racket(), 1);
            t.Enter(2);
        } else if phase == 2 {
            if !this.m_testTold {
                this.TimedOut(t, 40.0, "crewturn: Brick never turned");
                return;
            }
            sys.TestForce(0);
            t.Expect(sys.IsHired("brick") && ArraySize(traitor) == 0, "crewturn: it is announced before it happens");
            t.Enter(3);
        } else if phase == 3 {
            if t.CountUp(traitor) == 0 {
                this.TimedOut(t, 30.0, "crewturn: announced, but Brick did nothing");
                return;
            }
            t.Expect(Equals(GameObject.GetAttitudeTowards(t.Npc(traitor[0]), player), EAIAttitude.AIA_Hostile), "crewturn: Brick is hostile");
            t.Enter(4);
            t.Face(traitor);
            t.Shot("crewturn");
        } else if phase == 4 {
            t.KillDownTo(traitor, 0);
            t.Enter(5);
        } else {
            if t.Time() < 4.0 { return; }
            t.Expect(t.CountUp(traitor) == 0 && !sys.IsHired("brick"), "crewturn: Brick is dead, and off the crew");
            t.Next();
        }
    }
}

// Something said on screen a moment from now.
@if(ModuleExists("Codeware"))
public class CECrewSay extends DelayCallback {
    public let world: wref<CrimeEmpireWorld>;
    public let text: String;

    public func Call() -> Void {
        if IsDefined(this.world) { this.world.Say(this.text); }
    }
}
