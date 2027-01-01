// Crime Empire: something personal. Each lieutenant asks V for one thing of their own,
// once they trust V a little: go somewhere, and decide something there. Being there for
// them is part of what makes them cover for V later (Relic.reds).
// See "Something personal" in docs/GUIDE.md.

module CrimeEmpire

// Tuning.
public abstract class CEErrandsConfig {
    public static func AskAt() -> Int32 { return 55; }          // loyalty
    public static func AskChance() -> Int32 { return 20; }      // percent a day
    public static func AskAgain() -> Int32 { return 10; }       // days after a no
    public static func AnswerDays() -> Int32 { return 4; }
    public static func Near() -> Float { return 25.0; }         // metres: V is there
    public static func MinAway() -> Float { return 150.0; }
}

public class CEErrand extends IScriptable {
    public let id: String;           // whose
    public let title: String;
    public let district: String;
    public let ask: String;
    public let there: String;
    public let yes: String;          // costs `price`
    public let price: Int32;
    public let yesLoyalty: Int32;
    public let no: String;           // costs nothing but `noHeat`
    public let noLoyalty: Int32;
    public let noHeat: Int32;
    public let after: String;
}

// Facts: err_who, whose is open (index + 1); err_step 1 asked, 2 on the way, 3 there;
// err_x, err_y, err_z, err_set the place; err_next the next day somebody may ask;
// err_done_<id> 1 or 2, what V chose.
public abstract class CEErrands {
    public static func Of(id: String) -> ref<CEErrand> {
        let e = new CEErrand();
        e.id = id;
        if Equals(id, "brick") {
            e.title = "Brick's sister";
            e.district = "Heywood";
            e.ask = "Not biz. My sister took eddies off a credshark in Heywood, and he wants his interest or her fingers. I need you on my six. You chippin' in?";
            e.there = "That's him, by the phone. For E$6,000 he forgets her name. Or he takes a good look at our chrome and he forgets it for free.";
            e.yes = "Pay him off";
            e.price = 6000;
            e.yesLoyalty = 20;
            e.no = "Lean on him";
            e.noLoyalty = 25;
            e.noHeat = 8;
            e.after = "She called. Slept the whole night. I owe you, choom, and I don't throw that word around.";
        } else if Equals(id, "kenji") {
            e.title = "Kenji's race";
            e.district = "Westbrook";
            e.ask = "Race in Westbrook tonight, and the car that flatlined my brother is on the grid. Don't wanna go. Don't wanna go alone, either.";
            e.there = "Same paint, different gonk at the wheel. I could buy it and feed it to a crusher. Or we just watch it delta.";
            e.yes = "Buy it, crush it";
            e.price = 8000;
            e.yesLoyalty = 25;
            e.no = "Watch it leave together";
            e.noLoyalty = 18;
            e.after = "Drove home at the speed limit. First time in my life. Thanks for riding along, choom.";
        } else if Equals(id, "static") {
            e.title = "Static's old crew";
            e.district = "Watson";
            e.ask = "Ran with a crew in Watson before you. One of them never jacked out. Eleven months in an ice bath, meat breathing, nobody home. I have to go see.";
            e.there = "Meat's still breathing. A clinic could keep it that way for years. Or I pull the plug, and you hold the light.";
            e.yes = "Pay for the clinic";
            e.price = 7000;
            e.yesLoyalty = 20;
            e.no = "Hold the light";
            e.noLoyalty = 22;
            e.after = "I killed the daemon that pinged me their pulse. Every day, eleven months. It's quiet now.";
        } else {
            e.title = "Juniper's old partner";
            e.district = "City Center";
            e.ask = "An old partner of mine downtown is selling my name to people I buried. Time they saw who's chippin' in with me now. Coming?";
            e.there = "Corner table, cheap corpo suit. They'd sell me the client list for E$9,000. Or you stand there, smile, and let them count your chrome.";
            e.yes = "Buy the list";
            e.price = 9000;
            e.yesLoyalty = 20;
            e.no = "Stand there and smile";
            e.noLoyalty = 20;
            e.noHeat = 4;
            e.after = "They deltaed out of town. Didn't even finish the drink. You have a terrible smile, V. Never let a ripper fix it.";
        }
        return e;
    }

    // V was there for them: their own errand, or out of a gang's cellar.
    public static func IsDone(sys: ref<CrimeEmpireSystem>, id: String) -> Bool { return sys.GetFact("err_done_" + id) > 0; }

    public static func Who(sys: ref<CrimeEmpireSystem>) -> ref<CECrew> {
        let crew = sys.GetCrew();
        let i = sys.GetFact("err_who") - 1;
        return i >= 0 && i < ArraySize(crew) && sys.IsHired(crew[i].id) ? crew[i] : null;
    }

    // There is a place on the map to go to.
    public static func HasPlace(sys: ref<CrimeEmpireSystem>) -> Bool { return IsDefined(CEErrands.Who(sys)) && sys.GetFact("err_step") == 2 && sys.GetFact("err_set") > 0; }
    public static func Where(sys: ref<CrimeEmpireSystem>) -> Vector4 { return sys.PosFrom("err_x", "err_y", "err_z"); }

    public static func Title(sys: ref<CrimeEmpireSystem>) -> String {
        let c = CEErrands.Who(sys);
        if !IsDefined(c) { return "Errand"; }
        let e = CEErrands.Of(c.id);
        return e.title;
    }

    public static func Clear(sys: ref<CrimeEmpireSystem>) -> Void {
        for key in ["err_who", "err_step", "err_x", "err_y", "err_z", "err_set"] { sys.SetFact(key, 0); }
    }
}

public class CEErrandsFeature extends CEFeature {
    private let m_testing: Bool;

    public static func Ask() -> Int32 { return 1300; }     // a = crew index
    public static func There() -> Int32 { return 1301; }
    public static func After() -> Int32 { return 1302; }

    public func Owner() -> Int32 { return 13; }

    public func FactKeys(sys: ref<CrimeEmpireSystem>) -> array<String> {
        let keys: array<String> = ["err_who", "err_step", "err_x", "err_y", "err_z", "err_set", "err_next"];
        let crew = sys.GetCrew();
        for c in crew { ArrayPush(keys, "err_done_" + c.id); }
        return keys;
    }

    private func IsOn(sys: ref<CrimeEmpireSystem>) -> Bool { return sys.GetSettings().crewErrands && (!sys.IsQuiet() || this.m_testing); }

    public func RunDay(sys: ref<CrimeEmpireSystem>, day: Int32) -> Void {
        if !this.IsOn(sys) { return; }
        if sys.GetFact("err_who") > 0 {
            if !IsDefined(CEErrands.Who(sys)) { CEErrands.Clear(sys); }
            return;
        }
        if day < sys.GetFact("err_next") { return; }
        let crew = sys.GetCrew();
        let i = 0;
        while i < ArraySize(crew) {
            let id = crew[i].id;
            if CECrewRules.IsAround(sys, id) && !CEErrands.IsDone(sys, id) && sys.GetLoyalty(id) >= CEErrandsConfig.AskAt() && sys.Happens(Cast<Float>(CEErrandsConfig.AskChance()) / 100.0) {
                this.Begin(sys, i);
                return;
            }
            i += 1;
        }
    }

    private func Begin(sys: ref<CrimeEmpireSystem>, who: Int32) -> Void {
        CEErrands.Clear(sys);
        sys.SetFact("err_who", who + 1);
        sys.SetFact("err_step", 1);
        CEPhone.Send(sys, CEErrandsFeature.Ask(), who, 0);
    }

    // V said yes. Without a place on the map they meet off it, and get to the point.
    private func Go(sys: ref<CrimeEmpireSystem>) -> Void {
        let c = CEErrands.Who(sys);
        let e = CEErrands.Of(c.id);
        sys.SetFact("err_step", 2);
        let player = sys.Player();
        let here = IsDefined(player) ? player.GetWorldPosition() : Vector4.EmptyVector();
        let spot = sys.IsQuiet() ? null : sys.JobSpot(CETerritory.EnumOf(e.district), here, CEErrandsConfig.MinAway(), sys.Hash(sys.GetDay(), 1300));
        if !IsDefined(spot) || !CEHasWorld() {
            this.Arrive(sys);
            return;
        }
        sys.PosTo("err_x", "err_y", "err_z", spot.pos);
        sys.SetFact("err_set", 1);
        sys.Notify(c.name + " is waiting: " + spot.name + ". It's on your map.");
    }

    private func Arrive(sys: ref<CrimeEmpireSystem>) -> Void {
        sys.SetFact("err_step", 3);
        CEPhone.Send(sys, CEErrandsFeature.There(), sys.GetFact("err_who") - 1, 0);
    }

    public func WorldTick(world: ref<CrimeEmpireWorld>, sys: ref<CrimeEmpireSystem>, player: ref<PlayerPuppet>, dt: Float) -> Void {
        if !CEErrands.HasPlace(sys) || !this.IsOn(sys) { return; }
        if Vector4.Distance(player.GetWorldPosition(), CEErrands.Where(sys)) < CEErrandsConfig.Near() { this.Arrive(sys); }
    }

    private func Finish(sys: ref<CrimeEmpireSystem>, choice: Int32) -> Void {
        let c = CEErrands.Who(sys);
        let e = CEErrands.Of(c.id);
        let i = CECrewRules.IndexOf(sys, c.id);
        sys.SetFact("err_done_" + c.id, choice + 1);
        CEJournal.Say(sys, "errand", true);
        sys.AddLoyalty(c.id, choice == 0 ? e.yesLoyalty : e.noLoyalty);
        if choice == 1 && e.noHeat > 0 { sys.AddHeat(e.noHeat); }
        if Equals(c.id, "june") && choice == 0 { sys.SetFact("jobbonus", Max(sys.GetJobBonus(), 10)); }
        CEErrands.Clear(sys);
        CEPhone.Send(sys, CEErrandsFeature.After(), i, 0);
    }

    public func Heard(sys: ref<CrimeEmpireSystem>, event: String, id: String, amount: Int32) -> Void {
        if Equals(event, "crew_gone") {
            let who = CEErrands.Who(sys);
            if IsDefined(who) && Equals(who.id, id) { CEErrands.Clear(sys); }
            sys.SetFact("err_done_" + id, 0);
        } else if Equals(event, "rescued") {
            sys.SetFact("err_done_" + id, 1);
            let who = CEErrands.Who(sys);
            if IsDefined(who) && Equals(who.id, id) {
                CEJournal.Say(sys, "errand", true);   // it counts as done, so it has not failed
                CEErrands.Clear(sys);
            }
        }
    }

    // ---- texts ----------------------------------------------------------------------

    public func Write(sys: ref<CrimeEmpireSystem>, m: ref<CEMessage>) -> Bool {
        let crew = sys.GetCrew();
        if m.a < 0 || m.a >= ArraySize(crew) || !sys.IsHired(crew[m.a].id) { return false; }
        let e = CEErrands.Of(crew[m.a].id);
        m.sender = "crew:" + e.id;
        let open = sys.GetFact("err_who") == m.a + 1;
        if m.kind == CEErrandsFeature.Ask() {
            m.text = e.ask;
            if m.answered > 0 { m.Chosen(m.answered == 1 ? "Got your six" : "Not now"); return true; }
            if m.answered == 0 && (!open || sys.GetFact("err_step") != 1) { return false; }
            m.days = CEErrandsConfig.AnswerDays();
            m.Reply("Got your six", 0);
            m.Reply("Not now", 0);
            m.hint = "Got your six: " + (CEHasWorld() ? "a place goes on your map, and what they need is waiting there." : "you go with them, and decide what happens there.") + " Not now: they may ask again in " + CEFormat.Days(CEErrandsConfig.AskAgain()) + ".";
            return true;
        }
        if m.kind == CEErrandsFeature.There() {
            m.text = e.there;
            if m.answered > 0 { m.Chosen(m.answered == 1 ? e.yes : e.no); return true; }
            if !open || sys.GetFact("err_step") != 3 { return false; }
            m.Reply(e.yes, sys.Price(e.price));
            m.Reply(e.no, 0);
            m.hint = "Either way they are closer to you for having come." + (e.noHeat > 0 ? " The free one brings heat +" + IntToString(e.noHeat) + "." : "");
            return true;
        }
        if m.kind == CEErrandsFeature.After() { m.text = e.after; return true; }
        return false;
    }

    public func Answered(sys: ref<CrimeEmpireSystem>, m: ref<CEMessage>, choice: Int32) -> String {
        if m.kind == CEErrandsFeature.Ask() {
            if choice == 0 { this.Go(sys); } else { this.NotNow(sys); }
        } else if m.kind == CEErrandsFeature.There() {
            this.Finish(sys, choice);
        }
        return "";
    }

    private func NotNow(sys: ref<CrimeEmpireSystem>) -> Void {
        CEErrands.Clear(sys);
        sys.SetFact("err_next", sys.GetDay() + CEErrandsConfig.AskAgain());
    }

    public func Ignored(sys: ref<CrimeEmpireSystem>, m: ref<CEMessage>) -> Void {
        if m.kind == CEErrandsFeature.Ask() { this.NotNow(sys); }
        // Pushed out of a full inbox while V stood there: the Crew page still has it.
    }

    // ---- pages -------------------------------------------------------------------------

    public func Rows(sys: ref<CrimeEmpireSystem>, page: String) -> array<ref<CERow>> {
        let rows: array<ref<CERow>>;
        if Equals(page, "testing") {
            ArrayPush(rows, CERow.Make("Something personal", "", 0).Button("The next lieutenant asks", "ask", sys.GetFact("err_who") == 0 && sys.HiredCount() > 0));
            return rows;
        }
        let c = CEErrands.Who(sys);
        if !Equals(page, "crew") || !IsDefined(c) { return rows; }
        let e = CEErrands.Of(c.id);
        let step = sys.GetFact("err_step");
        if step == 2 {
            ArrayPush(rows, CERow.Make(e.title + ": " + c.name + " is waiting for you in " + e.district + ".", "On your map.", 2).Button("I can't make it", "drop", true));
        } else if step == 3 {
            let price = sys.Price(e.price);
            ArrayPush(rows, CERow.Make(e.title, e.there, 2).Button(e.yes + " (E$" + CEFormat.Eddies(price) + ")", "yes", sys.GetMoney() >= price).Button(e.no, "no", true));
        }
        return rows;
    }

    public func Command(sys: ref<CrimeEmpireSystem>, command: String) -> String {
        if Equals(command, "ask") {
            let crew = sys.GetCrew();
            let i = 0;
            while i < ArraySize(crew) {
                if sys.IsHired(crew[i].id) && !CEErrands.IsDone(sys, crew[i].id) {
                    this.Begin(sys, i);
                    return "";
                }
                i += 1;
            }
            return "Nobody has anything left to ask";
        }
        let c = CEErrands.Who(sys);
        if !IsDefined(c) { return "That's over"; }
        if Equals(command, "drop") {
            sys.AddLoyalty(c.id, -3);
            this.NotNow(sys);
            return "";
        }
        if sys.GetFact("err_step") != 3 { return "You're not there yet"; }
        let e = CEErrands.Of(c.id);
        let i = CECrewRules.IndexOf(sys, c.id);
        if Equals(command, "yes") {
            if !sys.TakeMoney(sys.Price(e.price)) { return "Not enough eddies"; }
            CEPhone.Drop(sys, CEErrandsFeature.There(), i);
            this.Finish(sys, 0);
            return "";
        }
        if Equals(command, "no") {
            CEPhone.Drop(sys, CEErrandsFeature.There(), i);
            this.Finish(sys, 1);
            return "";
        }
        return "Unknown command";
    }

    public func CallOff(sys: ref<CrimeEmpireSystem>) -> Void { CEErrands.Clear(sys); }

    public func TestStage(sys: ref<CrimeEmpireSystem>, state: Int32) -> Void {
        sys.SetFact("err_who", state);
        sys.SetFact("err_step", 3);
    }

    // ---- self-test ------------------------------------------------------------------------

    public func Tests() -> array<ref<CETest>> {
        return [
            CETest.Of("errands.texts.rules", "crew phone format"),
            CETest.Of("errands.asking.rules", "crew phone"),
            CETest.Of("errands.choice.rules", "crew phone money"),
            CETest.Of("errands.blank.rules", "crew"),
            CETest.Of("errands.visit.world", "crew")
        ];
    }

    public func SelfTest(sys: ref<CrimeEmpireSystem>, name: String) -> Void {
        if !StrBeginsWith(name, "errands.") { return; }
        let s = sys.GetSettings();
        let on = s.crewErrands;
        s.crewErrands = true;
        this.m_testing = true;
        if Equals(name, "errands.texts.rules") { this.TestTexts(sys); }
        else if Equals(name, "errands.asking.rules") { this.TestAsking(sys); }
        else if Equals(name, "errands.choice.rules") { this.TestChoice(sys); }
        else if Equals(name, "errands.blank.rules") { this.CheckBlank(sys, "errands"); }
        this.m_testing = false;
        s.crewErrands = on;
    }

    private func TestTexts(sys: ref<CrimeEmpireSystem>) -> Void {
        let bad = "";
        let crew = sys.GetCrew();
        let districts = sys.GetDistricts();
        for c in crew {
            let e = CEErrands.Of(c.id);
            if StrLen(e.ask) > 160 || StrLen(e.there) > 160 || StrLen(e.after) > 160 || !ArrayContains(districts, e.district) || e.price <= 0 || e.yesLoyalty <= 0 || e.noLoyalty <= 0 { bad += " " + c.id; }
        }
        sys.Check(Equals(bad, ""), "errands: every lieutenant has one, and it fits" + bad);
    }

    private func TestAsking(sys: ref<CrimeEmpireSystem>) -> Void {
        sys.SetFact("crew_static", 1);
        sys.TestForce(2);
        this.RunDay(sys, 1);
        sys.Check(sys.GetFact("err_who") == 0, "errands: nobody asks a stranger");
        sys.SetFact("loyal_static", 61);
        this.RunDay(sys, 2);
        let m = CEPhone.Find(sys, CEErrandsFeature.Ask(), 2);
        sys.Check(IsDefined(m) && Equals(CEPhone.Answer(sys, m.slot, 1), "") && sys.GetFact("err_who") == 0, "errands: V can say no");
        this.RunDay(sys, 3);
        sys.Check(sys.GetFact("err_who") == 0, "errands: and is left alone for a while");
        this.RunDay(sys, sys.GetDay() + CEErrandsConfig.AskAgain());
        sys.TestForce(0);
        sys.Check(sys.GetFact("err_who") == 3, "errands: but not forever");
        sys.Emit("crew_gone", "static", 0);
        sys.Check(sys.GetFact("err_who") == 0, "errands: it leaves with them");
    }

    private func TestChoice(sys: ref<CrimeEmpireSystem>) -> Void {
        sys.SetFact("crew_static", 1);
        sys.SetFact("crew_brick", 1);
        this.Begin(sys, 2);
        let m = CEPhone.Find(sys, CEErrandsFeature.Ask(), 2);
        CEPhone.Answer(sys, m.slot, 0);
        m = CEPhone.Find(sys, CEErrandsFeature.There(), 2);
        let money = sys.GetMoney();
        let e = CEErrands.Of("static");
        sys.Check(IsDefined(m) && Equals(CEPhone.Answer(sys, m.slot, 0), "") && sys.GetMoney() == money - e.price && sys.GetLoyalty("static") == CEConfig.LoyaltyStart() + e.yesLoyalty, "errands: V goes, and decides");
        sys.Check(CEErrands.IsDone(sys, "static") && sys.GetFact("err_who") == 0 && IsDefined(CEPhone.Find(sys, CEErrandsFeature.After(), 2)), "errands: and hears about it afterwards");
        this.Begin(sys, 0);
        m = CEPhone.Find(sys, CEErrandsFeature.Ask(), 0);
        CEPhone.Answer(sys, m.slot, 0);
        let heat = sys.GetHeat();
        e = CEErrands.Of("brick");
        sys.Check(Equals(this.Command(sys, "no"), "") && sys.GetHeat() == heat + e.noHeat && CEErrands.IsDone(sys, "brick"), "errands: the other way costs something else");
        sys.SetFact("err_done_brick", 0);
        sys.Emit("rescued", "brick", 0);
        sys.Check(CEErrands.IsDone(sys, "brick"), "errands: getting them out of a gang's hands counts as well");
    }

    // ---- automated test ------------------------------------------------------------------------

    @if(ModuleExists("Codeware"))
    public func AutoTest(t: ref<CrimeEmpireTest>, name: String, player: ref<PlayerPuppet>) -> Bool {
        if !Equals(name, "errands.visit.world") { return false; }
        let sys = t.Empire();
        if t.Phase() == 0 {
            if sys.CountSpots() < 20 && t.Time() < 90.0 { return true; }
            sys.GetSettings().crewErrands = true;
            sys.SetFact("crew_static", 1);
            this.Begin(sys, 2);
            let m = CEPhone.Find(sys, CEErrandsFeature.Ask(), 2);
            let why = IsDefined(m) ? CEPhone.Answer(sys, m.slot, 0) : "no text";
            t.Expect(Equals(why, "") && CEErrands.HasPlace(sys), "errands: a yes puts a place on the map " + why);
            if !CEErrands.HasPlace(sys) { t.Next(); return true; }
            t.Enter(1);
            return true;
        }
        if t.Phase() == 1 {
            let pinned = t.World().TestPinned(CEErrands.Title(sys));
            if !pinned && t.Time() < 25.0 { return true; }
            t.Expect(pinned, "errands: it has its own pin");
            t.Enter(2);
            t.MoveTo(CEErrands.Where(sys));
            return true;
        }
        let m = CEPhone.Find(sys, CEErrandsFeature.There(), 2);
        if !IsDefined(m) && t.Time() < 15.0 { return true; }
        t.Expect(IsDefined(m), "errands: once V is there, there is something to decide");
        t.ShotNow("errand");
        if IsDefined(m) { CEPhone.Answer(sys, m.slot, 1); }
        t.Expect(CEErrands.IsDone(sys, "static"), "errands: and it's done");
        sys.SetFact("crew_static", 0);
        sys.SetFact("err_done_static", 0);
        sys.SetFact("loyal_static", 0);
        t.Next();
        return true;
    }
}
