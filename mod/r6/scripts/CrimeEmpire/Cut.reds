// Crime Empire: V's cut. Everything the rackets and the jobs bring in is split as it comes
// in. The outfit keeps its part in the bankroll: that is the setting, one for everything, and
// a single job can have its own. V's cut is what is left; it waits on the ledger and is paid
// out to V's pocket every few days. Whatever the outfit did not get, the crew takes for prep
// the outfit paid for, unless a lieutenant who ran the job or stands at the racket counts it.
// Nobody minds a fair hand. A heavy one is noticed now and then, and V has to answer for it.
// See "Your cut" in docs/GUIDE.md.

module CrimeEmpire

// Tuning.
public abstract class CECutConfig {
    public static func Steps() -> Int32 { return 4; }
    public static func Fair() -> Int32 { return 1; }           // the step nobody minds; a new save starts on it
    public static func AtRacket() -> Int32 { return 50; }      // percent of a job's chance: they see one door, not the count
    public static func PerCatch() -> Int32 { return 10; }      // likelier for each time they caught V before
    public static func BigPay() -> Int32 { return 7000; }      // a job paying this (in the table's numbers) or more
    public static func BigJob() -> Int32 { return 15; }        // is that much likelier to be counted
    public static func AnswerDays() -> Int32 { return 3; }
    public static func PaidBack() -> Int32 { return 3; }       // loyalty for handing it over
    public static func ToldOff() -> Int32 { return 5; }        // loyalty lost to "that's the boss's cut"
    public static func LieCaught() -> Int32 { return 8; }      // and to an excuse they don't believe
    public static func PerMemory() -> Int32 { return 2; }      // more of either for each time before
    public static func PayEvery() -> Int32 { return 7; }       // days between V's payouts, counted on the empire's calendar

    public static func Name(step: Int32) -> String {
        switch step {
            case 0: return "Lean";
            case 1: return "Fair";
            case 2: return "Heavy";
        }
        return "Greedy";
    }

    // Percent of what comes in that V takes.
    public static func Percent(step: Int32) -> Int32 {
        switch step {
            case 0: return 5;
            case 1: return 10;
            case 2: return 20;
        }
        return 35;
    }

    // Percent chance that the one who ran the job counts it.
    public static func Notice(step: Int32) -> Int32 { return CECutConfig.NoticeAt(CECutConfig.Percent(step)); }

    // The same for any percent, since one job can be cut a little more or less than the rest:
    // nothing up to Fair, 25 at Heavy, 55 at Greedy, and on up from there.
    public static func NoticeAt(percent: Int32) -> Int32 {
        if percent <= 10 { return 0; }
        if percent <= 20 { return (percent - 10) * 25 / 10; }
        return Min(25 + (percent - 20) * 2, 95);
    }

    // One job's cut moves by this much a press, and this far from the usual one either way.
    public static func JobStep() -> Int32 { return 5; }
    public static func JobReach() -> Int32 { return 25; }

    // How closely each of them counts, in percent of that chance.
    public static func Eye(id: String) -> Int32 {
        switch id {
            case "june": return 150;     // the fixer priced the job herself
            case "static": return 120;
            case "kenji": return 100;
        }
        return 50;                       // Brick counts slow
    }

    // Percent chance that an excuse is believed.
    public static func Belief(id: String) -> Int32 {
        switch id {
            case "june": return 30;
            case "static": return 40;
            case "kenji": return 55;
        }
        return 75;
    }
}

public abstract class CECut {
    // The step everything is cut at unless a job has its own.
    public static func Dial(sys: ref<CrimeEmpireSystem>) -> Int32 {
        let set = sys.GetFact("cut");
        return set > 0 ? Min(set - 1, CECutConfig.Steps() - 1) : CECutConfig.Fair();
    }

    public static func Percent(step: Int32) -> Int32 { return CECutConfig.Percent(step); }

    // How far one job's cut is from the usual one, in percent of the pay: -25 to 25.
    // jobcut_<slot> is the day * 100 + the presses + 6: tomorrow's board knows nothing of it.
    public static func JobShift(sys: ref<CrimeEmpireSystem>, slot: Int32) -> Int32 {
        let code = sys.GetFact("jobcut_" + IntToString(slot)) - 1;
        if code < 0 || code / 100 != sys.GetDay() { return 0; }
        return Clamp(code % 100 - 5, -5, 5) * CECutConfig.JobStep();
    }

    public static func HasOwn(sys: ref<CrimeEmpireSystem>, slot: Int32) -> Bool { return CECut.JobShift(sys, slot) != 0; }

    // The percent a job on today's board is cut at.
    public static func ForJob(sys: ref<CrimeEmpireSystem>, slot: Int32) -> Int32 {
        return Clamp(CECut.Percent(CECut.Dial(sys)) + CECut.JobShift(sys, slot), 0, 100);
    }

    // 0: as everything else.
    public static func SetJob(sys: ref<CrimeEmpireSystem>, slot: Int32, shift: Int32) -> Void {
        let presses = Clamp(shift, -CECutConfig.JobReach(), CECutConfig.JobReach()) / CECutConfig.JobStep();
        sys.SetFact("jobcut_" + IntToString(slot), presses == 0 ? 0 : sys.GetDay() * 100 + presses + 6);
    }

    // The percent of the job somebody is out on.
    public static func OfJob(sys: ref<CrimeEmpireSystem>, crewId: String) -> Int32 {
        let set = sys.GetFact("crewcut_" + crewId);
        return set > 0 ? Min(set - 1, 100) : CECut.Percent(CECut.Dial(sys));
    }

    // The percent of the job V is doing in person.
    public static func OfMine(sys: ref<CrimeEmpireSystem>) -> Int32 {
        let set = sys.GetFact("mycut");
        return set > 0 ? Min(set - 1, 100) : CECut.Percent(CECut.Dial(sys));
    }

    public static func CanShift(sys: ref<CrimeEmpireSystem>, slot: Int32, up: Bool) -> Bool {
        let shift = CECut.JobShift(sys, slot) + (up ? CECutConfig.JobStep() : -CECutConfig.JobStep());
        let percent = CECut.Percent(CECut.Dial(sys)) + shift;
        return shift >= -CECutConfig.JobReach() && shift <= CECutConfig.JobReach() && percent >= 0 && percent <= 100;
    }

    // How a job on today's board is split, in words, and the two buttons that move it. The Jobs
    // page and the text about a job both say it with these, so they cannot come to differ.
    public static func SplitLine(sys: ref<CrimeEmpireSystem>, slot: Int32) -> String {
        return "The outfit keeps " + IntToString(CECut.Keeps(CECut.ForJob(sys, slot))) + "%, you take " + IntToString(CECut.ForJob(sys, slot)) + "%" + (CECut.HasOwn(sys, slot) ? " of this one." : ", as usual.");
    }

    public static func StepLabel(up: Bool) -> String { return "Cut " + (up ? "+" : "-") + IntToString(CECutConfig.JobStep()); }

    public static func StepCommand(slot: Int32, up: Bool) -> String { return (up ? "jobup:" : "jobdown:") + IntToString(slot); }

    // The outfit's part: what the buttons and the pages name. V's cut is the rest.
    public static func Keeps(percent: Int32) -> Int32 { return 100 - percent; }

    // Days until what waits on the ledger is paid out: 1 to PayEvery.
    public static func PayIn(day: Int32) -> Int32 {
        return CECutConfig.PayEvery() - Max(day, 0) % CECutConfig.PayEvery();
    }

    public static func Kept(pocket: Int32) -> String {
        return pocket > 0 ? ", less your cut: E$" + CEFormat.Eddies(pocket) + " set aside for you" : "";
    }

    // Eddies out of the outfit for one in V's pocket, for the page.
    public static func Rate(sys: ref<CrimeEmpireSystem>) -> Int32 {
        return Max(FloorF(sys.EmpireScale() / CEScale.PocketWorth() + 0.5), 1);
    }

    public static func Caught(sys: ref<CrimeEmpireSystem>, crewId: String) -> Int32 { return sys.GetFact("cutseen_" + crewId); }

    // Percent chance that this lieutenant notices, on a job of theirs.
    public static func Chance(sys: ref<CrimeEmpireSystem>, crewId: String, percent: Int32, big: Bool) -> Int32 {
        let base = CECutConfig.NoticeAt(percent);
        if base <= 0 { return 0; }
        return Clamp(base * CECutConfig.Eye(crewId) / 100 + CECutConfig.PerCatch() * CECut.Caught(sys, crewId) + (big ? CECutConfig.BigJob() : 0), 0, 95);
    }

    // One of them, about one thing, at a time.
    private static func IsAsking(sys: ref<CrimeEmpireSystem>, who: Int32) -> Bool {
        let job = CEPhone.Find(sys, CECutFeature.Job(), who);
        let racket = CEPhone.Find(sys, CECutFeature.Racket(), who);
        return (IsDefined(job) && job.IsWaiting()) || (IsDefined(racket) && racket.IsWaiting());
    }

    // A job of theirs came in, and V took `pocket` of it.
    public static func Seen(sys: ref<CrimeEmpireSystem>, crewId: String, percent: Int32, payout: Int32, pocket: Int32, slot: Int32) -> Void {
        let who = CECrewRules.IndexOf(sys, crewId);
        if who < 0 || !sys.IsHired(crewId) || CECut.IsAsking(sys, who) { return; }
        let chance = CECut.Chance(sys, crewId, percent, payout >= sys.Grow(CECutConfig.BigPay()));
        if chance > 0 && sys.Happens(Cast<Float>(chance) / 100.0) {
            CEPhone.Send(sys, CECutFeature.Job(), who, pocket);
        }
    }

    // V collected. Whoever is posted at an open racket saw that door's share of it; one of them at most says so.
    public static func SeenAtRackets(sys: ref<CrimeEmpireSystem>, percent: Int32, takings: Int32, pocket: Int32) -> Void {
        if CECutConfig.NoticeAt(percent) <= 0 { return; }
        let perDay = sys.GetPerDay();
        let crew = sys.GetCrew();
        let who = 0;
        while who < ArraySize(crew) {
            let c = crew[who];
            let b = sys.FindBusiness(sys.GetCrewPost(c.id));
            if IsDefined(b) && sys.IsHired(c.id) && sys.IsOwned(b.id) && sys.ClosedDays(b.id) == 0 && !CECut.IsAsking(sys, who) {
                let chance = CECut.Chance(sys, c.id, percent, false) * CECutConfig.AtRacket() / 100;
                if chance > 0 && sys.Happens(Cast<Float>(chance) / 100.0) {
                    let share = perDay > 0 ? Cast<Int32>(Cast<Float>(pocket) * Cast<Float>(sys.DayIncome(b)) / Cast<Float>(perDay)) : pocket;
                    CEPhone.Send(sys, CECutFeature.Racket(), who, Clamp(share, 1, pocket));
                    return;
                }
            }
            who += 1;
        }
    }

    public static func Said(id: String, racket: Bool) -> String {
        if racket {
            switch id {
                case "brick": return "I stand at that door all day, boss. I see what comes in. Running the place don't eat as much as the outfit's missing.";
                case "kenji": return "Been watching the till where you posted me. Overhead's what it always was. The outfit's end got thinner anyway.";
                case "static": return "The place you parked me at: takings up, costs flat, the outfit's part down. I checked twice. Then once more, to be fair to you.";
            }
            return "The house I'm minding earns more than the outfit sees, and its costs don't explain the gap, V. I think we both know what does.";
        }
        switch id {
            case "brick": return "Thought prep ate the rest of that job, boss. Then I added up the prep. I count slow. I still count.";
            case "kenji": return "I drove that run. I know what it paid and what the prep cost. The outfit's end came home light, and prep didn't do it.";
            case "static": return "I logged that payout, and the prep bill. Take one from the other and the outfit's end is still short. Want to tell me why?";
        }
        return "I priced that job myself, V, prep included. The outfit got less than that leaves. I would rather hear it from you than work it out.";
    }

    public static func Replies() -> array<String> {
        return ["Prep ran over", "That's the boss's cut"];
    }
}

public class CECutFeature extends CEFeature {
    public static func Job() -> Int32 { return 1900; }      // a = crew index, b = what V pocketed
    public static func Racket() -> Int32 { return 1901; }

    public static func OwnerId() -> Int32 { return 19; }
    public func Owner() -> Int32 { return CECutFeature.OwnerId(); }

    public func FactKeys(sys: ref<CrimeEmpireSystem>) -> array<String> {
        let keys: array<String> = ["cut", "mycut", "due", "due_hi"];
        let slot = 0;
        while slot < CEConfig.MaxJobsPerDay() {
            ArrayPush(keys, "jobcut_" + IntToString(slot));
            slot += 1;
        }
        let crew = sys.GetCrew();
        for c in crew {
            ArrayPush(keys, "crewcut_" + c.id);
            ArrayPush(keys, "cutseen_" + c.id);
        }
        return keys;
    }

    // V's cut has its own calendar: every PayEvery days what waits on the ledger reaches V's pocket.
    public func RunDay(sys: ref<CrimeEmpireSystem>, day: Int32) -> Void {
        if day > 0 && day % CECutConfig.PayEvery() == 0 { sys.PayOut(); }
    }

    public func Heard(sys: ref<CrimeEmpireSystem>, event: String, id: String, amount: Int32) -> Void {
        if Equals(event, "crew_gone") {
            sys.SetFact("crewcut_" + id, 0);
            sys.SetFact("cutseen_" + id, 0);
        }
    }

    // ---- texts ------------------------------------------------------------------------

    private static func GiveBack(amount: Int32) -> String { return "Here's your end  (E$" + CEFormat.Eddies(amount) + ")"; }

    public func Write(sys: ref<CrimeEmpireSystem>, m: ref<CEMessage>) -> Bool {
        if m.kind != CECutFeature.Job() && m.kind != CECutFeature.Racket() { return false; }
        let crew = sys.GetCrew();
        if m.a < 0 || m.a >= ArraySize(crew) || !sys.IsHired(crew[m.a].id) { return false; }
        let id = crew[m.a].id;
        let replies = CECut.Replies();
        m.sender = "crew:" + id;
        m.text = CECut.Said(id, m.kind == CECutFeature.Racket());
        if m.answered > 0 {
            m.Chosen(m.answered == 1 ? CECutFeature.GiveBack(m.b) : replies[m.answered - 2]);
            return true;
        }
        m.days = CECutConfig.AnswerDays();
        m.Reply(CECutFeature.GiveBack(m.b), 0);
        m.Reply(replies[0], 0);
        m.Reply(replies[1], 0);
        m.hint = "Here's your end: it comes out of your pocket, and they think better of you. Prep ran over: they may believe the outfit's costs ate it; if they don't, it costs more than owning up. The boss's cut: they swallow it, and remember.";
        return true;
    }

    public func Answered(sys: ref<CrimeEmpireSystem>, m: ref<CEMessage>, choice: Int32) -> String {
        if m.kind != CECutFeature.Job() && m.kind != CECutFeature.Racket() { return ""; }
        let crew = sys.GetCrew();
        let c = crew[m.a];
        if choice == 0 {
            if !sys.TakePocket(m.b) { return "You don't have that on you"; }
            sys.AddLoyalty(c.id, CECutConfig.PaidBack());
            sys.Notify(c.name + " takes it, and nods. That's the end of it.");
        } else if choice == 1 && sys.Roll(Cast<Float>(CECutConfig.Belief(c.id)) / 100.0) {
            sys.Notify(c.name + " lets it go. This time.");
        } else {
            this.Remembered(sys, c, choice == 1 ? CECutConfig.LieCaught() : CECutConfig.ToldOff(), choice == 1);
        }
        return "";
    }

    public func Ignored(sys: ref<CrimeEmpireSystem>, m: ref<CEMessage>) -> Void {
        if m.kind != CECutFeature.Job() && m.kind != CECutFeature.Racket() { return; }
        let crew = sys.GetCrew();
        if m.a >= 0 && m.a < ArraySize(crew) && sys.IsHired(crew[m.a].id) { this.Remembered(sys, crew[m.a], CECutConfig.ToldOff(), false); }
    }

    private func Remembered(sys: ref<CrimeEmpireSystem>, c: ref<CECrew>, loss: Int32, lied: Bool) -> Void {
        sys.AddLoyalty(c.id, -(loss + CECutConfig.PerMemory() * CECut.Caught(sys, c.id)));
        sys.AddFact("cutseen_" + c.id, 1);
        sys.Notify(lied ? c.name + " doesn't believe a word of it, and will count every eddie from now on." : c.name + " says nothing. They will remember it.");
    }

    // ---- pages --------------------------------------------------------------------------

    public func Rows(sys: ref<CrimeEmpireSystem>, page: String) -> array<ref<CERow>> {
        let rows: array<ref<CERow>>;
        // On the site the dial is on Books, beside the bankroll; the overlay and the terminals
        // show the "books" rows on their Money page (empire.lua).
        if !Equals(page, "books") { return rows; }
        let dial = CECut.Dial(sys);
        let percent = CECutConfig.Percent(dial);
        let due = sys.GetDue();
        let waiting = CERow.Make("Waiting for you: E$" + sys.DueText() + ", paid out in " + CEFormat.Days(CECut.PayIn(sys.GetDay())),
            "Your cut of everything that came in since the last payout. It reaches your pocket by itself, every " + CEFormat.Days(CECutConfig.PayEvery()) + ". Until then it sits on the ledger, not in the bankroll: nothing the outfit buys or loses touches it.", due > 0 ? 1 : 0);
        waiting.title = "Your cut";
        ArrayPush(rows, waiting);
        let row = CERow.Make("The outfit keeps " + IntToString(CECut.Keeps(percent)) + "% of what comes in. Your cut is the " + IntToString(percent) + "% left (" + CECutConfig.Name(dial) + ")",
            "Set what the outfit keeps; what is left is yours. Every E$" + CEFormat.Eddies(CECut.Rate(sys)) + " of yours is worth E$1 in your pocket. At 95% and 90% nobody looks: what the outfit did not get, the crew takes for prep. Keep less for it and a lieutenant who ran the job or stands at the door may count.", dial >= 2 ? 2 : 0);
        row.title = "Your cut";
        let step = 0;
        while step < CECutConfig.Steps() {
            row.Button(IntToString(CECut.Keeps(CECutConfig.Percent(step))) + "% (" + CECutConfig.Name(step) + ")", "dial:" + IntToString(step), step != dial);
            step += 1;
        }
        ArrayPush(rows, row);
        let who = CERow.Make("Of every E$100 that comes in: E$" + IntToString(CECut.Keeps(percent)) + " to the bankroll, E$" + IntToString(percent) + " set aside for you",
            "Takings and job pay alike, whoever did the job. The crew takes no share of a job: each lieutenant is paid a wage out of the bankroll, E$" + CEFormat.Eddies(sys.GetWages()) + " a day now, and so is the upkeep, E$" + CEFormat.Eddies(sys.GetUpkeep()) + " a day. No fixer takes a part of a job on the board.", 0);
        who.title = "Your cut";
        ArrayPush(rows, who);
        return rows;
    }

    public func Command(sys: ref<CrimeEmpireSystem>, command: String) -> String {
        if StrBeginsWith(command, "dial:") {
            let step = StringToInt(StrAfterFirst(command, "dial:"));
            if step < 0 || step >= CECutConfig.Steps() { return "Unknown cut"; }
            sys.SetFact("cut", step + 1);
            sys.Notify("The outfit keeps " + IntToString(CECut.Keeps(CECutConfig.Percent(step))) + "% from here on. Your cut is the " + IntToString(CECutConfig.Percent(step)) + "% left (" + CECutConfig.Name(step) + ")");
            return "";
        }
        if StrBeginsWith(command, "jobup:") || StrBeginsWith(command, "jobdown:") {
            // One job's cut, five points a press, no further than 25 from the usual one.
            let up = StrBeginsWith(command, "jobup:");
            let slot = StringToInt(StrAfterFirst(command, ":"));
            if slot < 0 || slot >= sys.JobsPerDay() || sys.IsJobTaken(slot) { return "That job is gone"; }
            if !CECut.CanShift(sys, slot, up) { return up ? "That is as much as you can take from one job" : "That is as little as you can take from one job"; }
            CECut.SetJob(sys, slot, CECut.JobShift(sys, slot) + (up ? CECutConfig.JobStep() : -CECutConfig.JobStep()));
            return "";
        }
        return "Unknown command";
    }

    public func TestStage(sys: ref<CrimeEmpireSystem>, state: Int32) -> Void {
        sys.SetFact("cut", state == 3 ? CECutConfig.Steps() : 0);
        if state == 3 {
            let crew = sys.GetCrew();
            let who = 0;
            while who < ArraySize(crew) {
                if sys.IsHired(crew[who].id) { CEPhone.SendSilently(sys, CECutFeature.Racket(), who, 123456789); }
                who += 1;
            }
        }
    }

    // ---- self-test ------------------------------------------------------------------------

    public func Tests() -> array<ref<CETest>> {
        return [
            CETest.Of("cut.dial.rules", "money crew"),
            CETest.Of("cut.job.rules", "money crew phone jobs"),
            CETest.Of("cut.racket.rules", "money crew phone"),
            CETest.Of("cut.answers.rules", "money crew phone"),
            CETest.Of("cut.bankroll.rules", "money"),
            CETest.Of("cut.scale.rules", "money"),
            CETest.Of("cut.blank.rules", "money")
        ];
    }

    public func SelfTest(sys: ref<CrimeEmpireSystem>, name: String) -> Void {
        if Equals(name, "cut.dial.rules") { this.TestDial(sys); }
        else if Equals(name, "cut.job.rules") { this.TestJob(sys); }
        else if Equals(name, "cut.racket.rules") { this.TestRacket(sys); }
        else if Equals(name, "cut.answers.rules") { this.TestAnswers(sys); }
        else if Equals(name, "cut.bankroll.rules") { this.TestBankroll(sys); }
        else if Equals(name, "cut.scale.rules") { this.TestScale(sys); }
        else if Equals(name, "cut.blank.rules") { this.CheckBlank(sys, "cut"); }
    }

    private func TestDial(sys: ref<CrimeEmpireSystem>) -> Void {
        let bank = sys.GetBank();
        let pocket = sys.GetPocket();
        let due = sys.GetDue();
        sys.Check(CECut.Dial(sys) == CECutConfig.Fair() && CECutConfig.Notice(CECutConfig.Fair()) == 0 && CECutConfig.Notice(0) == 0, "cut: it starts fair, and nobody minds fair or less");
        sys.Check(Equals(CECut.Kept(0), "") && StrContains(CECut.Kept(1500), "less your cut: E$1,500"), "cut: a notice says V's cut comes out of the amount, when there is one");
        sys.SetTakings(1000);
        sys.Check(Equals(sys.Collect(), "") && sys.GetBank() == bank + 900 && sys.GetDue() == due + 100 && sys.GetPocket() == pocket && sys.GetTakings() == 0, "cut: a tenth of the takings is set aside for V, the rest is the bankroll's");
        sys.Check(Equals(this.Command(sys, "dial:3"), "") && CECut.Dial(sys) == 3 && !Equals(this.Command(sys, "dial:4"), ""), "cut: V sets it");
        sys.SetTakings(1000);
        sys.Collect();
        sys.Check(sys.GetBank() == bank + 900 + 650 && sys.GetDue() == due + 100 + 350 && sys.GetStat("cut") == 450, "cut: and a greedy hand takes more");
        this.RunDay(sys, CECutConfig.PayEvery() + 1);
        sys.Check(sys.GetPocket() == pocket && sys.GetDue() == due + 450 && CECut.PayIn(CECutConfig.PayEvery() + 1) == CECutConfig.PayEvery() - 1 && CECut.PayIn(CECutConfig.PayEvery()) == CECutConfig.PayEvery() && CECut.PayIn(0) == CECutConfig.PayEvery(), "cut: it waits on the ledger");
        this.RunDay(sys, 2 * CECutConfig.PayEvery());
        sys.Check(sys.GetPocket() == pocket + due + 450 && sys.GetDue() == 0 && sys.GetBank() == bank + 1550, "cut: and is paid out by itself, on its own calendar");
        this.RunDay(sys, 3 * CECutConfig.PayEvery());
        sys.Check(sys.GetPocket() == pocket + due + 450 && !Equals(this.Command(sys, "pickup"), ""), "cut: once, and there is nothing to press");
        let rows = this.Rows(sys, "books");
        let elsewhere = this.Rows(sys, "money");
        sys.Check(ArraySize(elsewhere) == 0, "cut: the dial is on Books and nowhere else");
        let none = this.Rows(sys, "crew");
        sys.Check(ArraySize(rows) == 3 && ArraySize(rows[0].buttons) == 0 && ArraySize(rows[1].buttons) == CECutConfig.Steps() && !rows[1].enabled[3] && rows[1].enabled[0] && ArraySize(rows[2].buttons) == 0 && ArraySize(none) == 0, "cut: what waits, the dial and who is paid from what are on the Money page");
        sys.Check(StrFindFirst(rows[1].buttons[0], "95%") >= 0 && StrFindFirst(rows[1].buttons[3], "65%") >= 0 && StrFindFirst(rows[1].text, "keeps 65%") >= 0 && StrFindFirst(rows[2].text, "E$65 to the bankroll, E$35") >= 0, "cut: the dial names what the outfit keeps, and V's cut is the rest");
    }

    // A job on today's board that pays, or -1.
    private func PaidJob(sys: ref<CrimeEmpireSystem>) -> Int32 {
        let jobs = sys.GetJobs();
        for job in jobs {
            if job.payout > 0 { return job.slot; }
        }
        return -1;
    }

    private func TestJob(sys: ref<CrimeEmpireSystem>) -> Void {
        sys.SetFact("crew_brick", 1);
        let slot = this.PaidJob(sys);
        if slot < 0 {
            sys.RunDays(1);
            slot = this.PaidJob(sys);
        }
        let job = sys.MakeJob(sys.GetDay(), slot);
        let up = "jobup:" + IntToString(slot);
        let down = "jobdown:" + IntToString(slot);
        sys.Check(!CECut.HasOwn(sys, slot) && CECut.ForJob(sys, slot) == 10, "cut: a job is cut as everything else");
        this.Command(sys, down);
        sys.Check(CECut.HasOwn(sys, slot) && CECut.ForJob(sys, slot) == 5, "cut: unless V takes a little less of it");
        this.Command(sys, down);
        sys.Check(CECut.ForJob(sys, slot) == 0 && !Equals(this.Command(sys, down), "") && CECut.ForJob(sys, slot) == 0, "cut: down to nothing, and no lower");
        let presses = 0;
        while presses < 7 {
            this.Command(sys, up);
            presses += 1;
        }
        sys.Check(CECut.ForJob(sys, slot) == 35 && CECut.JobShift(sys, slot) == 25 && !Equals(this.Command(sys, up), "") && CECut.ForJob(sys, slot) == 35, "cut: or more, 25 points past the usual at most");
        presses = 0;
        while presses < 5 {
            this.Command(sys, down);
            presses += 1;
        }
        sys.Check(!CECut.HasOwn(sys, slot) && sys.GetFact("jobcut_" + IntToString(slot)) == 0, "cut: and back to the usual");
        CECut.SetJob(sys, slot, 25);
        sys.SetFact("cut", 1);
        sys.Check(CECut.ForJob(sys, slot) == 30, "cut: it moves with the usual one");
        sys.SetFact("cut", 2);
        sys.Check(Equals(sys.TakeJob(slot), "") && CECut.OfJob(sys, "brick") == 35 && !Equals(this.Command(sys, up), ""), "cut: it goes with whoever takes the job");
        sys.SetFact("cut", 1);
        let pocket = sys.GetDue() + sys.GetPocket();
        sys.TestForce(2);
        sys.RunDays(job.days);
        sys.TestForce(0);
        let m = CEPhone.Find(sys, CECutFeature.Job(), 0);
        let took = sys.Percent(job.payout, 35);
        sys.Check(sys.GetDue() + sys.GetPocket() == pocket + took && sys.GetFact("crewcut_brick") == 0, "cut: V's share is set aside when it comes in (" + IntToString(sys.GetDue() + sys.GetPocket() - pocket) + " of " + IntToString(job.payout) + ")");
        sys.Check(IsDefined(m) && m.b == took && Equals(m.sender, "crew:brick") && ArraySize(m.replies) == 3, "cut: and the one who did the job may have counted");
        sys.Check(CECut.Chance(sys, "brick", 10, true) == 0 && CECut.Chance(sys, "brick", 5, true) == 0 && CECut.Chance(sys, "june", 35, false) > CECut.Chance(sys, "brick", 35, false) && CECut.Chance(sys, "brick", 35, true) > CECut.Chance(sys, "brick", 35, false),
            "cut: never a fair one; the fixer counts closer than the muscle, and a big job is counted sooner");
        sys.Check(CECutConfig.NoticeAt(20) == 25 && CECutConfig.NoticeAt(35) == 55 && CECutConfig.NoticeAt(15) == 12 && CECutConfig.NoticeAt(45) > 55 && CECutConfig.NoticeAt(100) == 95, "cut: and the more of it V takes, the likelier");
        let tomorrow = sys.GetDay();
        sys.SetFact("jobcut_0", (tomorrow - 1) * 100 + 10);
        sys.Check(!CECut.HasOwn(sys, 0), "cut: yesterday's choice says nothing about today's board");
        sys.SetFact("mycut", 0);
        sys.Check(CECut.OfMine(sys) == CECut.Percent(CECut.Dial(sys)), "cut: a job V does in person is cut as everything else");
        sys.SetFact("mycut", 26);
        sys.Check(CECut.OfMine(sys) == 25, "cut: unless it had a cut of its own on the board");
        sys.SetFact("mycut", 0);
    }

    private func TestRacket(sys: ref<CrimeEmpireSystem>) -> Void {
        sys.SetFact("crew_june", 1);
        sys.SetFact("crew_brick", 1);
        sys.SetFact("lvl_kabuki_bd", 1);
        sys.SetFact("lvl_heywood_chop", 1);
        sys.Check(Equals(sys.PostGuard("june", "kabuki_bd"), ""), "cut: a lieutenant at a racket");
        sys.TestForce(2);
        sys.SetTakings(10000);
        sys.Collect();
        sys.Check(!IsDefined(CEPhone.Find(sys, CECutFeature.Racket(), 3)), "cut: sees nothing wrong with a fair hand");
        sys.SetFact("cut", 4);
        sys.SetTakings(10000);
        let pocket = sys.GetDue();
        sys.Collect();
        let m = CEPhone.Find(sys, CECutFeature.Racket(), 3);
        let took = sys.GetDue() - pocket;
        sys.Check(IsDefined(m) && m.b > 0 && m.b < took && Equals(m.sender, "crew:june"), "cut: but may notice a greedy one, as far as that door goes");
        sys.SetTakings(10000);
        sys.Collect();
        sys.Check(!IsDefined(CEPhone.Find(sys, CECutFeature.Racket(), 0)), "cut: nobody who stands at no door sees the till");
        sys.TestForce(1);
        sys.PostGuard("brick", "heywood_chop");
        sys.SetTakings(10000);
        sys.Collect();
        sys.TestForce(0);
        sys.Check(!IsDefined(CEPhone.Find(sys, CECutFeature.Racket(), 0)), "cut: and it is a chance, not a rule");
    }

    private func TestAnswers(sys: ref<CrimeEmpireSystem>) -> Void {
        sys.SetFact("crew_brick", 1);
        sys.SetFact("crew_kenji", 1);
        sys.SetFact("crew_june", 1);
        let start = CEConfig.LoyaltyStart();
        let pocket = sys.GetPocket();
        sys.GivePocket(500);
        let slot = CEPhone.SendSilently(sys, CECutFeature.Job(), 0, 500);
        sys.Check(Equals(CEPhone.Answer(sys, slot, 0), "") && sys.GetPocket() == pocket && sys.GetLoyalty("brick") == start + CECutConfig.PaidBack() && CECut.Caught(sys, "brick") == 0, "cut: handing it over costs what V took, and mends it");
        slot = CEPhone.SendSilently(sys, CECutFeature.Job(), 1, 2000000000);
        sys.Check(!Equals(CEPhone.Answer(sys, slot, 0), ""), "cut: which V has to have");
        sys.TestForce(2);
        sys.Check(Equals(CEPhone.Answer(sys, slot, 1), "") && sys.GetLoyalty("kenji") == start && CECut.Caught(sys, "kenji") == 0, "cut: an excuse may be believed");
        slot = CEPhone.SendSilently(sys, CECutFeature.Racket(), 1, 10);
        sys.TestForce(1);
        CEPhone.Answer(sys, slot, 1);
        sys.TestForce(0);
        sys.Check(sys.GetLoyalty("kenji") == start - CECutConfig.LieCaught() && CECut.Caught(sys, "kenji") == 1, "cut: or not, and that costs more than the truth");
        slot = CEPhone.SendSilently(sys, CECutFeature.Job(), 3, 10);
        CEPhone.Answer(sys, slot, 2);
        sys.Check(sys.GetLoyalty("june") == start - CECutConfig.ToldOff() && CECut.Caught(sys, "june") == 1, "cut: V can tell them that is how it is");
        slot = CEPhone.SendSilently(sys, CECutFeature.Job(), 3, 10);
        CEPhone.Answer(sys, slot, 2);
        sys.Check(sys.GetLoyalty("june") == start - 2 * CECutConfig.ToldOff() - CECutConfig.PerMemory() && CECut.Chance(sys, "june", 20, false) == CECutConfig.Notice(2) * CECutConfig.Eye("june") / 100 + 2 * CECutConfig.PerCatch(),
            "cut: the second time costs more, and they watch closer after each");
        sys.Emit("crew_gone", "june", 0);
        sys.Check(CECut.Caught(sys, "june") == 0, "cut: what they remember leaves with them");
        let bad = "";
        let crew = sys.GetCrew();
        for c in crew {
            if StrLen(CECut.Said(c.id, false)) > 160 || StrLen(CECut.Said(c.id, true)) > 160 || Equals(CECut.Said(c.id, false), CECut.Said(c.id, true)) { bad += " " + c.id; }
        }
        sys.Check(Equals(bad, ""), "cut: each of them says it their own way, and it fits" + bad);
    }

    private func TestBankroll(sys: ref<CrimeEmpireSystem>) -> Void {
        let pocket = sys.GetPocket();
        sys.SetFact("bank", 1000);
        sys.Check(sys.GetMoney() == CEScale.Sum(1000, pocket) && sys.GiveMoney(500) && sys.GetBank() == 1500 && sys.GetPocket() == pocket, "bankroll: what the outfit is paid lands there");
        sys.Check(sys.TakeMoney(600) && sys.GetBank() == 900 && sys.GetPocket() == pocket, "bankroll: and what it buys comes out of it");
        sys.GivePocket(300);
        sys.Check(sys.TakeMoney(1100) && sys.GetBank() == 0 && sys.GetPocket() == pocket + 100, "bankroll: what it cannot cover comes out of V's pocket");
        sys.TakePocket(100);
        sys.SetFact("bank", 50);
        sys.Check(!sys.TakeBank(51) && sys.GetBank() == 50 && sys.TakeBank(50) && sys.GetBank() == 0 && sys.GetPocket() == pocket, "bankroll: wages and upkeep never do");
        sys.SetFact("bank", CEScale.Cap() - 5);
        sys.GiveMoney(100);
        sys.AddBig("stat_earned", CEScale.Cap());
        sys.AddBig("stat_earned", CEScale.Cap());
        sys.AddBig("stat_earned", 7);
        sys.Check(sys.GetBank() == CEScale.Cap() && sys.GetStat("earned") == CEScale.Cap() && sys.GetRank() == 4, "bankroll: no number runs over where a price is compared");
        sys.Check(Equals(sys.BankText(), "2,000,000,095") && Equals(sys.EarnedText(), "4,000,000,007"), "bankroll: and the count goes on past two billion (" + sys.BankText() + ", " + sys.EarnedText() + ")");
        sys.Check(sys.TakeBank(2000000000) && sys.GetBank() == 95 && sys.GetFact("bank_hi") == 0, "bankroll: and comes back down");
        sys.SetBig("stat_earned", Cast<Int64>(0));
        sys.SetTakings(CEScale.Cap() - 10);
        sys.AddBig("takings", 500);
        sys.SetTakings(sys.GetTakings() - 100);
        sys.Check(sys.GetTakings() == CEScale.Cap() && Equals(sys.TakingsText(), "2,000,000,390"), "bankroll: takings past two billion keep what the code cannot see (" + sys.TakingsText() + ")");
        let before = sys.GetBankBig();
        sys.Check(Equals(sys.Collect(), "") && Equals(sys.TakingsText(), "390") && sys.GetBankBig() > before, "bankroll: and are collected two billion at a time (" + sys.TakingsText() + ")");
        sys.SetTakings(0);
        sys.SetBig("bank", Cast<Int64>(95));
        sys.AddBig("clean", CEScale.Cap());
        sys.AddBig("clean", CEScale.Cap());
        sys.AddBig("stat_tribute", CEScale.Cap());
        sys.AddBig("stat_tribute", 5);
        sys.Check(Equals(sys.CleanText(), "4,000,000,000") && sys.GetClean() == CEScale.Cap() && Equals(sys.StatText("tribute"), "2,000,000,005"), "bankroll: clean money and the ledger count on as well");
        sys.SetBig("clean", Cast<Int64>(0));
        sys.SetBig("stat_tribute", Cast<Int64>(0));
        sys.Check(Equals(CEFormat.Big(Cast<Int64>(1000000000)), "1,000,000,000") && Equals(CEFormat.Big(Cast<Int64>(999)), "999"), "bankroll: a billion is written with its zeroes");
        sys.SetFact("bank", 0);
        sys.SetClean(700);
        sys.Check(Equals(sys.WithdrawClean(), "") && sys.GetBank() == 700 && sys.GetPocket() == pocket, "bankroll: clean money drawn goes to the outfit, not to V");
    }

    // The only test that plays with what the tables' numbers grow into.
    private func TestScale(sys: ref<CrimeEmpireSystem>) -> Void {
        let kabuki = sys.FindBusiness("kabuki_bd");
        let arena = sys.FindBusiness("dogtown_arena");
        let brick = sys.FindCrew("brick");
        let flatWage = sys.WageOf(brick);
        sys.Check(sys.IsFlat() && sys.PriceOf(kabuki) == kabuki.cost && sys.RankAt(4) == 750000 && sys.WalkOut(1000) == 1000 && sys.Grow(1234) == 1234, "scale: the self-test plays with the tables' own numbers");
        sys.SetFact("flat", 0);
        sys.Check(sys.PriceOf(kabuki) == 45000 && sys.PriceOf(arena) == 72000000 && sys.IncomeFor(kabuki, 1) >= 5900 && sys.IncomeFor(kabuki, 1) <= 6000 && sys.PriceOf(arena) / sys.IncomeFor(arena, 1) < 12, "scale: the first racket costs E$45,000 and the last E$72,000,000 (" + IntToString(sys.PriceOf(kabuki)) + ", " + IntToString(sys.PriceOf(arena)) + ")");
        sys.Check(sys.RankAt(0) == 0 && sys.RankAt(1) == 25000 && sys.RankAt(2) == 1000000 && sys.RankAt(3) == 60000000 && sys.RankAt(4) == 1000000000 && sys.RankAt(5) == -1, "scale: a billion makes the Kingpin (" + IntToString(sys.RankAt(4)) + ")");
        let round: array<Int32> = [CEScale.Round(16875000.0), CEScale.Round(99.0), CEScale.Round(1234.0), CEScale.Round(3000000000.0), CEScale.Sum(CEScale.Cap(), 5), CEScale.Sum(7, -5)];
        sys.Check(round[0] == 17000000 && round[1] == 99 && round[2] == 1200 && round[3] == CEScale.Cap() && round[4] == CEScale.Cap() && round[5] == 2,
            "scale: prices are round, and stop where numbers do (" + IntToString(round[0]) + ", " + IntToString(round[1]) + ", " + IntToString(round[2]) + ", " + IntToString(round[3]) + ", " + IntToString(round[4]) + ", " + IntToString(round[5]) + ")");
        sys.Check(sys.WageOf(brick) > flatWage && sys.WageOf(brick) == CEScale.Grow(brick.wage, CEScale.EarnFirst()), "scale: with no racket the outfit is the size of the first");
        sys.SetFact("lvl_kabuki_bd", 1);
        let small = sys.WageOf(brick);
        let job = sys.MakeJob(1, 1);
        let smallRate = CECut.Rate(sys);
        sys.SetFact("lvl_dogtown_arena", 1);
        let bigJob = sys.MakeJob(1, 1);
        sys.Check(sys.WageOf(brick) > small * 50 && (job.payout == 0 || bigJob.payout > job.payout * 50) && sys.GetDemandCost("tyger") * 50 < sys.GetDemandCost("barghest"), "scale: wages and jobs grow with the outfit, a gang's price with what V has on its turf");
        sys.Check(sys.WalkOut(1000000) < 1000000 / 50 && CECut.Rate(sys) > smallRate * 50 && smallRate >= 1, "scale: an eddie out of a big outfit is worth less in V's pocket (" + IntToString(sys.WalkOut(1000000)) + " of 1,000,000)");
        let bad = "";
        let list = sys.GetBusinesses();
        sys.SetPressure("tyger", 60);
        sys.SetFact("offer_0", 1);   // the Inbox truce, from day 0
        let truce = sys.MakeOffer(0);
        sys.Check(IsDefined(truce) && truce.cost == sys.PriceOn("tyger", 10000) && truce.cost < sys.PriceOn("barghest", 10000) / 10, "scale: so does a truce from the Inbox");
        sys.SetFact("offer_0", 0);
        sys.SetPressure("tyger", 0);
        let racketUps = sys.GetRacketUpgrades();
        let empireUps = sys.GetEmpireUpgrades();
        for b in list {
            sys.SetFact("lvl_" + b.id, 3);
            sys.SetFact("upg_" + b.id, 1023);
        }
        let last = 0;
        for b in list {
            let price = sys.PriceOf(b);
            let income = sys.DayIncome(b);
            if price < 45000 || price > 72000000 || income <= 0 || income > price || sys.BuyBackCost(b) <= price || sys.UpkeepOf(b, racketUps[3]) <= 0 { bad += " " + b.id; }
            last = price;
        }
        sys.Check(Equals(bad, "") && last > 0, "scale: every racket has a price and takings that make sense" + bad);
        sys.SetFact("crew_brick", 1);
        let s = sys.GetSettings();
        s.pricePercent = 300;
        s.incomePercent = 300;
        s.wagePercent = 300;
        sys.SetFact("heat", 100);
        let numbers: array<Int32> = [sys.GetPerDay(), sys.GetWages(), sys.GetUpkeep(), sys.GetBribeCost(), sys.GetTributeCost("barghest"), sys.BaseCost(), sys.WashCap(), sys.PriceOf(arena), sys.BuyBackCost(arena), sys.EmpireUpgradePrice(empireUps[5])];
        let wrong = "";
        let i = 0;
        while i < ArraySize(numbers) {
            if numbers[i] <= 0 || numbers[i] > CEScale.Cap() { wrong += " " + IntToString(i); }
            i += 1;
        }
        s.pricePercent = 100;
        s.incomePercent = 100;
        s.wagePercent = 100;
        sys.Check(Equals(wrong, ""), "scale: at three times every setting, with everything owned, nothing runs over" + wrong);
        sys.SetTakings(0);
        sys.SetFact("stat_earned", 0);
        sys.RunDays(1);
        sys.Check(sys.GetTakings() > 1000000 && sys.GetStat("earned") >= sys.GetTakings() && sys.GetRank() >= 2, "scale: a day of the whole city is millions (" + IntToString(sys.GetTakings()) + ")");
        sys.SetFact("flat", 1);
    }
}
