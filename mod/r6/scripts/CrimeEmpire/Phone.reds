// Crime Empire: the phone. Lieutenants and gangs text V, and V answers from
// there. Other features send through CEPhone and write their own messages in
// CEFeature.Write(). See "The phone" in docs/GUIDE.md.

module CrimeEmpire

// One text. Only numbers are stored; the owner writes the rest again on every read.
public class CEMessage extends IScriptable {
    public let slot: Int32;
    public let kind: Int32;       // the owner's Owner() * 100 + the owner's own number 0-99
    public let a: Int32;          // what it is about: an index or an amount, the owner's choice
    public let b: Int32;
    public let day: Int32;        // empire day it arrived
    public let seq: Int32;        // higher = newer
    public let sender: String;    // "crew:<id>", "gang:<id>", "fixer", "ncpd", "lookout", or a plain name
    public let text: String;      // Write() may mark *stressed words*; everybody else gets it without the marks
    public let marked: String;    // the same with them, or ""
    public let replies: array<String>;
    public let costs: array<Int32>;   // eddies each reply costs, 0 = free; same length as replies
    public let days: Int32;       // days it waits for an answer; 0 = until its slot is needed
    public let answered: Int32;   // 0 not yet, n = reply n-1 was chosen, -1 ran out unanswered
    public let unread: Bool;      // not yet shown on an inbox page
    public let spoken: String;    // the text's recording, where the text itself changes; see CEVoices.Plain
    public let hint: String;      // what each reply does, in plain words; shown under it, never said

    public func Reply(label: String, cost: Int32) -> Void {
        ArrayPush(this.replies, label);
        ArrayPush(this.costs, cost);
    }

    // For Write() once V has answered: puts the reply V chose back in its place.
    public func Chosen(label: String) -> Void {
        while ArraySize(this.replies) < this.answered - 1 { this.Reply("", 0); }
        this.Reply(label, 0);
    }

    public func IsWaiting() -> Bool { return this.answered == 0 && ArraySize(this.replies) > 0; }
}

// Tuning.
public abstract class CEPhoneConfig {
    public static func Slots() -> Int32 { return 12; }
    public static func ReachAnywhere() -> Int32 { return 1; }   // hired crew before V can answer wherever V stands
    public static func ReachGuards() -> Int32 { return 2; }     // before guards and strikes go out by text
    public static func ReachTakings() -> Int32 { return 3; }    // before somebody brings the takings over
    public static func JobDays() -> Int32 { return 1; }
    public static func TestCost() -> Int32 { return 100; }
    public static func TestDays() -> Int32 { return 2; }
}

// The threads. Per slot, as facts: the kind + 1 (0 = empty), a, b, the day, a
// sequence number, and the state: 1 once read, plus 2 for ran out or
// 2 * (n + 1) for reply n.
public abstract class CEPhone {
    // Sends a message of yours. Returns its slot, or -1 if its owner cannot write it.
    public static func Send(sys: ref<CrimeEmpireSystem>, kind: Int32, a: Int32, b: Int32) -> Int32 {
        let slot = CEPhone.SendSilently(sys, kind, a, b);
        if slot >= 0 { CEPhone.Deliver(sys, CEPhone.Read(sys, slot)); }
        return slot;
    }

    // The same without the on-screen notice.
    public static func SendSilently(sys: ref<CrimeEmpireSystem>, kind: Int32, a: Int32, b: Int32) -> Int32 {
        let draft = new CEMessage();
        draft.slot = -1;
        draft.kind = kind;
        draft.a = a;
        draft.b = b;
        draft.day = sys.GetDay();
        draft.unread = true;
        let owner = sys.FindFeature(kind / 100);
        if kind < 0 || !IsDefined(owner) || !owner.Write(sys, draft) { return -1; }

        let pushed: ref<CEMessage>;
        let slot = CEPhone.FreeSlot(sys);
        if slot < 0 {
            pushed = CEPhone.Oldest(sys);
            slot = pushed.slot;
        }
        sys.AddFact("msg_seq", 1);
        sys.SetFact(CEPhone.Key("k", slot), kind + 1);
        sys.SetFact(CEPhone.Key("a", slot), a);
        sys.SetFact(CEPhone.Key("b", slot), b);
        sys.SetFact(CEPhone.Key("d", slot), draft.day);
        sys.SetFact(CEPhone.Key("s", slot), 0);
        sys.SetFact(CEPhone.Key("q", slot), sys.GetFact("msg_seq"));
        // Told only now, so a handler that sends something finds the inbox in order.
        if IsDefined(pushed) && pushed.answered == 0 && ArraySize(pushed.replies) > 0 { CEPhone.TellIgnored(sys, pushed); }
        return slot;
    }

    // The newest unanswered message of that kind about a, or null.
    public static func Find(sys: ref<CrimeEmpireSystem>, kind: Int32, a: Int32) -> ref<CEMessage> {
        let list = CEPhone.Messages(sys);
        for m in list {
            if m.kind == kind && m.a == a && m.answered == 0 { return m; }
        }
        return null;
    }

    // Withdraws the unanswered messages of that kind about a. Ignored() is not called.
    public static func Drop(sys: ref<CrimeEmpireSystem>, kind: Int32, a: Int32) -> Void {
        let slot = 0;
        while slot < CEPhoneConfig.Slots() {
            if sys.GetFact(CEPhone.Key("k", slot)) == kind + 1 && sys.GetFact(CEPhone.Key("a", slot)) == a && sys.GetFact(CEPhone.Key("s", slot)) < 2 {
                CEPhone.Clear(sys, slot);
            }
            slot += 1;
        }
    }

    // Removes every message of that kind, answered or not; a = -1 for about anything.
    public static func Forget(sys: ref<CrimeEmpireSystem>, kind: Int32, a: Int32) -> Void {
        let slot = 0;
        while slot < CEPhoneConfig.Slots() {
            if sys.GetFact(CEPhone.Key("k", slot)) == kind + 1 && (a < 0 || sys.GetFact(CEPhone.Key("a", slot)) == a) { CEPhone.Clear(sys, slot); }
            slot += 1;
        }
    }

    // Newest first.
    public static func Messages(sys: ref<CrimeEmpireSystem>) -> array<ref<CEMessage>> {
        let list: array<ref<CEMessage>>;
        let slot = 0;
        while slot < CEPhoneConfig.Slots() {
            let m = CEPhone.Read(sys, slot);
            if IsDefined(m) {
                let at = 0;
                while at < ArraySize(list) && list[at].seq > m.seq { at += 1; }
                ArrayInsert(list, at, m);
            }
            slot += 1;
        }
        return list;
    }

    // Unanswered messages that have replies.
    public static func Waiting(sys: ref<CrimeEmpireSystem>) -> Int32 {
        let n = 0;
        let list = CEPhone.Messages(sys);
        for m in list {
            if m.IsWaiting() { n += 1; }
        }
        return n;
    }

    // V chooses a reply. Returns "" or why not.
    public static func Answer(sys: ref<CrimeEmpireSystem>, slot: Int32, choice: Int32) -> String {
        let m = CEPhone.Read(sys, slot);
        if !IsDefined(m) { return "That message is gone"; }
        if m.answered != 0 { return "Already answered"; }
        if choice < 0 || choice >= ArraySize(m.replies) { return "No such reply"; }
        let cost = m.costs[choice];
        let own = Max(cost - sys.GetBank(), 0);   // what the bankroll can't cover comes out of V's pocket
        if !sys.TakeMoney(cost) { return "Not enough eddies"; }
        // Marked first, so whatever the handler does sees it as answered.
        let before = sys.GetFact(CEPhone.Key("s", slot));
        m.answered = choice + 1;
        sys.SetFact(CEPhone.Key("s", slot), 1 + 2 * (choice + 2));
        let owner = sys.FindFeature(m.kind / 100);
        let why = owner.Answered(sys, m, choice);
        let there = sys.GetFact(CEPhone.Key("k", slot)) > 0 && sys.GetFact(CEPhone.Key("q", slot)) == m.seq;
        if StrLen(why) > 0 {
            // Each part back to where it came from.
            sys.GiveMoney(cost - own);
            if own > 0 {
                sys.GivePocket(own);
                sys.Notify("E$" + CEFormat.Eddies(own) + " of it is back in your pocket");
            }
            if there { sys.SetFact(CEPhone.Key("s", slot), before); }
            return why;
        }
        if there && !IsDefined(CEPhone.Read(sys, slot)) { CEPhone.Clear(sys, slot); }
        return "";
    }

    // Features first (one may know a gang by its boss), then the plain names.
    public static func SenderName(sys: ref<CrimeEmpireSystem>, sender: String) -> String {
        let features = sys.Features();
        for f in features {
            let name = f.SenderName(sys, sender);
            if StrLen(name) > 0 { return name; }
        }
        return CEPhone.PlainName(sys, sender);
    }

    public static func PlainName(sys: ref<CrimeEmpireSystem>, sender: String) -> String {
        if StrBeginsWith(sender, "crew:") {
            let c = sys.FindCrew(StrAfterFirst(sender, ":"));
            return IsDefined(c) ? c.name : "One of yours";
        }
        if StrBeginsWith(sender, "gang:") {
            let g = sys.FindGang(StrAfterFirst(sender, ":"));
            return IsDefined(g) ? "The " + g.name : "A gang";
        }
        if Equals(sender, "fixer") { return CEStory.Fixer(); }
        if Equals(sender, "ncpd") { return "NCPD"; }
        if Equals(sender, "lookout") { return "Your lookout"; }
        return sender;
    }

    // What a message is about, in a word. Legend() says what the words mean.
    public static func Topic(kind: Int32) -> String {
        let n = kind % 100;
        switch kind / 100 {
            case 1: return n == 3 || n == 2 ? "MONEY" : (n == 4 || n == 5 ? "JOB" : (n == 7 ? "NEWS" : (n == 99 ? "TEST" : "THREAT")));
            case 2: return "CREW";
            case 3: return n == 1 || n == 3 ? "OFFER" : (n == 4 ? "NEWS" : "THREAT");
            case 5: return "THREAT";
            case 6: return n == 0 ? "OFFER" : "NEWS";
            case 8: return n == 0 ? "OFFER" : "NEWS";
            case 11: return n == 4 ? "OFFER" : "FIXER";
            case 12: return n == 6 ? "THREAT" : (n == 10 ? "MONEY" : (n < 4 || n == 5 ? "CREW" : "NEWS"));
            case 13: return "CREW";
            case 14: return "OFFER";
            case 17: return "TEST";
            case 19: return "CREW";
        }
        return "NEWS";
    }

    // Pairs: the word, and what to expect of it.
    public static func Legend() -> array<String> {
        return [
            "THREAT", "Somebody is after what is yours. Leave it and they come anyway. Where you can go and fight, it is a red diamond on your map.",
            "OFFER", "A deal, from a gang, a fixer or a friend. It runs out by itself. More deals are on the Offers page.",
            "JOB", "Work for your crew, or how it went. You can send somebody, or do it yourself for half again the pay.",
            "MONEY", "What came in, and what NCPD took.",
            "CREW", "One of your lieutenants wants something from you. What you say changes their loyalty.",
            "FIXER", "What a fixer thinks of the way you do business. On bad terms they pay less, and may stop calling.",
            "NEWS", "Good to know. Nothing to answer."
        ];
    }

    // How much V can run by phone: hired crew, 0 to 4.
    public static func Reach(sys: ref<CrimeEmpireSystem>) -> Int32 { return Min(sys.HiredCount(), 4); }

    // ---- inside ------------------------------------------------------------

    public static func Key(part: String, slot: Int32) -> String { return "msg" + part + "_" + IntToString(slot); }

    // The message in a slot, as its owner writes it now; null when there is none.
    public static func Read(sys: ref<CrimeEmpireSystem>, slot: Int32) -> ref<CEMessage> {
        if slot < 0 || slot >= CEPhoneConfig.Slots() { return null; }
        let kind = sys.GetFact(CEPhone.Key("k", slot)) - 1;
        if kind < 0 { return null; }
        let owner = sys.FindFeature(kind / 100);
        if !IsDefined(owner) { return null; }
        let state = sys.GetFact(CEPhone.Key("s", slot));
        let m = new CEMessage();
        m.slot = slot;
        m.kind = kind;
        m.a = sys.GetFact(CEPhone.Key("a", slot));
        m.b = sys.GetFact(CEPhone.Key("b", slot));
        m.day = sys.GetFact(CEPhone.Key("d", slot));
        m.seq = sys.GetFact(CEPhone.Key("q", slot));
        m.unread = state == 0;
        m.answered = state / 2 == 1 ? -1 : Max(state / 2 - 1, 0);
        if !owner.Write(sys, m) { return null; }
        CEDialogue.Unmark(m);
        return m;
    }

    public static func Clear(sys: ref<CrimeEmpireSystem>, slot: Int32) -> Void {
        for part in ["k", "a", "b", "d", "s", "q"] { sys.SetFact(CEPhone.Key(part, slot), 0); }
    }

    public static func ClearAll(sys: ref<CrimeEmpireSystem>) -> Void {
        let slot = 0;
        while slot < CEPhoneConfig.Slots() {
            CEPhone.Clear(sys, slot);
            slot += 1;
        }
    }

    // Once a day: whatever is over goes, and whatever waited too long is told so.
    public static func RunDay(sys: ref<CrimeEmpireSystem>, day: Int32) -> Void {
        let slot = 0;
        while slot < CEPhoneConfig.Slots() {
            let m = CEPhone.Read(sys, slot);
            if !IsDefined(m) {
                CEPhone.Clear(sys, slot);
            } else if m.answered == 0 && m.days > 0 && day - m.day >= m.days {
                sys.SetFact(CEPhone.Key("s", slot), sys.GetFact(CEPhone.Key("s", slot)) + 2);
                CEPhone.TellIgnored(sys, m);
            }
            slot += 1;
        }
    }

    // An empty slot, or one whose message is over; -1 when the inbox is full.
    private static func FreeSlot(sys: ref<CrimeEmpireSystem>) -> Int32 {
        let slot = 0;
        while slot < CEPhoneConfig.Slots() {
            if !IsDefined(CEPhone.Read(sys, slot)) { return slot; }
            slot += 1;
        }
        return -1;
    }

    // The message that makes room: the oldest that needs nothing from V, else the oldest.
    private static func Oldest(sys: ref<CrimeEmpireSystem>) -> ref<CEMessage> {
        let list = CEPhone.Messages(sys);
        let i = ArraySize(list) - 1;
        while i >= 0 {
            if !list[i].IsWaiting() { return list[i]; }
            i -= 1;
        }
        return list[ArraySize(list) - 1];
    }

    private static func TellIgnored(sys: ref<CrimeEmpireSystem>, m: ref<CEMessage>) -> Void {
        m.answered = -1;
        let owner = sys.FindFeature(m.kind / 100);
        owner.Ignored(sys, m);
    }

    // The one place a message leaves for the screen: as a call when it matters (Calls.reds),
    // else as a notice, or read aloud (Dialogue.reds) when V's settings say so.
    private static func Deliver(sys: ref<CrimeEmpireSystem>, m: ref<CEMessage>) -> Void {
        if !IsDefined(m) || sys.IsQuiet() || sys.IsSomebodyElse() { return; }   // it waits under Messages
        if CECalls.Feature(sys).Ring(sys, m, false) { return; }
        CEDialogue.Feature(sys).Say(sys, m, false);
    }

    // V has seen or heard it.
    public static func MarkRead(sys: ref<CrimeEmpireSystem>, m: ref<CEMessage>) -> Void {
        if m.slot >= 0 && sys.GetFact(CEPhone.Key("s", m.slot)) == 0 { sys.SetFact(CEPhone.Key("s", m.slot), 1); }
    }

    // Tells a page drawn before the message changed from one that is up to date.
    public static func Stamp(m: ref<CEMessage>) -> Int32 { return m.seq * 10 + ArraySize(m.replies); }

    // The phone's own pop-up for those with a thread there (PhoneApp.reds), else the game's
    // notification, the kind it shows for an access point's reward.
    public static func Notice(sys: ref<CrimeEmpireSystem>, m: ref<CEMessage>, missed: Bool) -> Void {
        let name = CEPhone.SenderName(sys, m.sender);
        if CEPhoneApp.Notify(sys, m, missed ? name + " (missed call)" : name) { return; }
        let notice = new CustomNotificationEvent();
        notice.header = (missed ? "Missed call from " : "New message from ") + name;
        notice.description = m.text;
        GameInstance.GetUISystem(sys.GetGameInstance()).QueueEvent(notice);
    }
}

// The pages, and the mod's own events as texts.
public class CEPhoneFeature extends CEFeature {
    private let m_jobShownAt: Float;
    private let m_testOver: Bool;
    private let m_testIgnored: Int32;
    private let m_legend: Bool;   // open on the page

    public static func Demand() -> Int32 { return 100; }
    public static func Attack() -> Int32 { return 101; }
    public static func Raid() -> Int32 { return 102; }
    public static func Payday() -> Int32 { return 103; }
    public static func Job() -> Int32 { return 104; }
    public static func JobResult() -> Int32 { return 105; }
    public static func Lost() -> Int32 { return 106; }
    public static func Welcome() -> Int32 { return 107; }
    public static func Test() -> Int32 { return 199; }

    public func Owner() -> Int32 { return 1; }

    public func FactKeys(sys: ref<CrimeEmpireSystem>) -> array<String> {
        let keys: array<String> = ["msg_seq"];
        let slot = 0;
        while slot < CEPhoneConfig.Slots() {
            for part in ["k", "a", "b", "d", "s", "q"] { ArrayPush(keys, CEPhone.Key(part, slot)); }
            slot += 1;
        }
        return keys;
    }

    // ---- sending -----------------------------------------------------------

    public func RunDay(sys: ref<CrimeEmpireSystem>, day: Int32) -> Void {
        CEPhone.RunDay(sys, day);
        this.OfferJob(sys, day);
    }

    // The rules already put all of these on screen, so they arrive silently.
    public func Heard(sys: ref<CrimeEmpireSystem>, event: String, id: String, amount: Int32) -> Void {
        if Equals(event, "demand") {
            CEPhone.Forget(sys, CEPhoneFeature.Demand(), sys.BusinessIndex(id));
            CEPhone.SendSilently(sys, CEPhoneFeature.Demand(), sys.BusinessIndex(id), 0);
        } else if Equals(event, "attack") {
            CEPhone.Forget(sys, CEPhoneFeature.Attack(), sys.BusinessIndex(id));
            let slot = CEPhone.SendSilently(sys, CEPhoneFeature.Attack(), sys.BusinessIndex(id), amount);
            CECalls.Feature(sys).Ring(sys, CEPhone.Read(sys, slot), true);
        } else if Equals(event, "raid") {
            // Kenji drove, or he did not: that stays as it was, whoever is hired later.
            CEPhone.SendSilently(sys, CEPhoneFeature.Raid(), sys.BusinessIndex(id) + (sys.IsHired("kenji") ? 100 : 0), amount);
        } else if Equals(event, "payday") {
            let from = this.Accountant(sys);
            if from >= 0 {
                CEPhone.Forget(sys, CEPhoneFeature.Payday(), -1);
                CEPhone.SendSilently(sys, CEPhoneFeature.Payday(), amount, from + 1);
            }
        } else if Equals(event, "job_done") {
            CEPhone.SendSilently(sys, CEPhoneFeature.JobResult(), this.CrewIndex(sys, id), amount);
        } else if Equals(event, "job_failed") {
            CEPhone.SendSilently(sys, CEPhoneFeature.JobResult(), this.CrewIndex(sys, id), -1);
        } else if Equals(event, "lost") {
            CEPhone.Forget(sys, CEPhoneFeature.Lost(), sys.BusinessIndex(id));
            CEPhone.SendSilently(sys, CEPhoneFeature.Lost(), sys.BusinessIndex(id), 0);
        }
    }

    // The best-paying job left on today's board, from whoever would do it.
    private func OfferJob(sys: ref<CrimeEmpireSystem>, day: Int32) -> Void {
        let crew = sys.BestFreeCrew();
        if !IsDefined(crew) { return; }
        let best: ref<CEJob>;
        let jobs = sys.GetJobs();
        for job in jobs {
            if !sys.IsJobTaken(job.slot) && (!IsDefined(best) || job.payout > best.payout) { best = job; }
        }
        if !IsDefined(best) { return; }
        CEPhone.Forget(sys, CEPhoneFeature.Job(), -1);
        // One notice however many days are caught up at once.
        let now = EngineTime.ToFloat(GameInstance.GetSimTime(sys.GetGameInstance()));
        let code = day * 10 + best.slot;
        if now == this.m_jobShownAt {
            CEPhone.SendSilently(sys, CEPhoneFeature.Job(), code, this.CrewIndex(sys, crew.id) + 1);
        } else {
            CEPhone.Send(sys, CEPhoneFeature.Job(), code, this.CrewIndex(sys, crew.id) + 1);
        }
        if !sys.IsQuiet() { this.m_jobShownAt = now; }
    }

    private func CrewIndex(sys: ref<CrimeEmpireSystem>, id: String) -> Int32 {
        let crew = sys.GetCrew();
        let i = 0;
        while i < ArraySize(crew) {
            if Equals(crew[i].id, id) { return i; }
            i += 1;
        }
        return -1;
    }

    private func CrewAt(sys: ref<CrimeEmpireSystem>, index: Int32) -> ref<CECrew> {
        let crew = sys.GetCrew();
        return index >= 0 && index < ArraySize(crew) ? crew[index] : null;
    }

    private func RacketAt(sys: ref<CrimeEmpireSystem>, index: Int32) -> ref<CEBusiness> {
        let list = sys.GetBusinesses();
        return index >= 0 && index < ArraySize(list) ? list[index] : null;
    }

    // Who counts the money: Juniper, else the best of the crew; -1 with nobody hired.
    private func Accountant(sys: ref<CrimeEmpireSystem>) -> Int32 {
        if sys.IsHired("june") { return this.CrewIndex(sys, "june"); }
        let best: ref<CECrew>;
        let crew = sys.GetCrew();
        for c in crew {
            if sys.IsHired(c.id) && (!IsDefined(best) || sys.SkillOf(c) > sys.SkillOf(best)) { best = c; }
        }
        return IsDefined(best) ? this.CrewIndex(sys, best.id) : -1;
    }

    // ---- writing -----------------------------------------------------------

    public func Write(sys: ref<CrimeEmpireSystem>, m: ref<CEMessage>) -> Bool {
        switch m.kind {
            case 100: return this.WriteDemand(sys, m);
            case 101: return this.WriteAttack(sys, m);
            case 102: return this.WriteRaid(sys, m);
            case 103: return this.WritePayday(sys, m);
            case 104: return this.WriteJob(sys, m);
            case 105: return this.WriteJobResult(sys, m);
            case 106: return this.WriteLost(sys, m);
            case 107: return this.WriteWelcome(sys, m);
            case 199: return this.WriteTest(m);
        }
        return false;
    }

    // There is a text about the demand on that racket, answered or not.
    public static func HasDemand(sys: ref<CrimeEmpireSystem>, id: String) -> Bool {
        let list = CEPhone.Messages(sys);
        for m in list { if m.kind == CEPhoneFeature.Demand() && m.a == sys.BusinessIndex(id) { return true; } }
        return false;
    }

    // What V can do about a demand now: 0 pay, 1 post a guard, 2 strike back, 3 let them come.
    // Whoever strikes is back tomorrow, too late for an attack that is already on.
    private func DemandActs(sys: ref<CrimeEmpireSystem>, b: ref<CEBusiness>) -> array<Int32> {
        let acts: array<Int32>;
        if sys.DemandSlot(b.id) >= 0 { ArrayPush(acts, 0); }
        if CEPhone.Reach(sys) >= CEPhoneConfig.ReachGuards() && IsDefined(sys.BestFreeCrew()) {
            ArrayPush(acts, 1);
            if !sys.IsUnderSiege(b.id) { ArrayPush(acts, 2); }
        }
        ArrayPush(acts, 3);
        return acts;
    }

    private func DemandLabel(sys: ref<CrimeEmpireSystem>, b: ref<CEBusiness>, act: Int32, crew: ref<CECrew>) -> String {
        let who = IsDefined(crew) ? crew.name : "somebody";
        if act == 0 { return "Pay E$" + CEFormat.Eddies(sys.GetDemandCost(b.gang)); }
        if act == 1 { return "Post " + who + " there"; }
        return act == 2 ? "Send " + who + " to hit them first" : "Don't pay";
    }

    // Who a reply would send: a guard to stand there, else whoever is best.
    private func DemandCrew(sys: ref<CrimeEmpireSystem>, act: Int32) -> ref<CECrew> { return act == 1 ? sys.BestFreeGuard() : sys.BestFreeCrew(); }

    private func DemandHint(sys: ref<CrimeEmpireSystem>, b: ref<CEBusiness>, acts: array<Int32>) -> String {
        let siege = sys.IsUnderSiege(b.id);
        let hint = "";
        for act in acts {
            let crew = this.DemandCrew(sys, act);
            if act == 0 { hint += siege ? "Pay: they pull out." : "Pay: they back off, for now."; }
            else if act == 1 { hint += " Post: " + crew.name + " guards it until you call them back. Guards alone would hold it " + IntToString(sys.HoldChanceWith(b.id, crew)) + "% of the time, instead of " + IntToString(sys.HoldChance(b.id)) + "%."; }
            else if act == 2 { hint += " Hit first: " + crew.name + " goes without you and is back tomorrow. " + IntToString(sys.StrikeChance(crew, b.gang)) + "% to make them call it off."; }
            else {
                hint += siege ? " Don't pay: get there today and fight," : " Don't pay: they attack in " + CEFormat.Days(sys.ThreatDays(b.id)) + ". Be there and fight,";
                hint += " or it is up to the guards (" + IntToString(sys.HoldChance(b.id)) + "%)." + (sys.HasFightLocation(b.id) ? "" : " It has no spot on your map yet, so only guards can fight for it.");
            }
        }
        return hint;
    }

    // Once answered, b holds what V did * 10 + the crew member's index + 1.
    private func WriteDemand(sys: ref<CrimeEmpireSystem>, m: ref<CEMessage>) -> Bool {
        let b = this.RacketAt(sys, m.a);
        if !IsDefined(b) || !sys.IsOwned(b.id) { return false; }
        m.sender = "gang:" + b.gang;
        if sys.IsUnderSiege(b.id) {
            m.text = CEBossConfig.AtTheDoor(b.gang, b.name);
        } else if sys.IsThreatened(b.id) {
            m.text = CEBossConfig.Dues(b.gang, b.name, CEFormat.Days(sys.ThreatDays(b.id)));
        } else {
            return false;
        }
        if m.answered > 0 {
            m.Chosen(this.DemandLabel(sys, b, m.b / 10, this.CrewAt(sys, m.b % 10 - 1)));
            return true;
        }
        let acts = this.DemandActs(sys, b);
        for act in acts { m.Reply(this.DemandLabel(sys, b, act, this.DemandCrew(sys, act)), 0); }
        m.hint = this.DemandHint(sys, b, acts);
        return true;
    }

    private func WriteAttack(sys: ref<CrimeEmpireSystem>, m: ref<CEMessage>) -> Bool {
        let b = this.RacketAt(sys, m.a);
        if !IsDefined(b) || !sys.IsOwned(b.id) || !sys.IsUnderSiege(b.id) { return false; }
        let g = sys.FindGang(b.gang);
        let guards = sys.GetGuards(b.id);
        let from = ArraySize(guards) > 0 ? guards[0].id : CECalls.Reporter(sys);
        m.sender = StrLen(from) > 0 ? "crew:" + from : "lookout";
        if m.b >= 3 {
            m.text = g.name + " all over the " + b.name + ", and they came to stay. Get here today, or it's on whoever's holding the door.";
        } else {
            m.text = (m.b == 2 ? g.One() + " crew just rolled up" : "Couple of " + g.name + " gonks kicking off") + " at the " + b.name + (Equals(from, "brick") ? ". They'll trash the place if nobody flatlines them soon." : ". They'll trash the place if nobody flatlines them today.");
            // The recordings know it as "A {gang} crew", whichever gang it is.
            if m.b == 2 { m.spoken = CEVoices.Plain(sys, "A " + StrAfterFirst(m.text, " ")); }
        }
        return true;
    }

    private func WriteRaid(sys: ref<CrimeEmpireSystem>, m: ref<CEMessage>) -> Bool {
        let b = this.RacketAt(sys, m.a % 100);
        if !IsDefined(b) { return false; }
        if m.a >= 100 {
            m.sender = "crew:kenji";
            m.text = "Badges hit the " + b.name + ". I deltaed with what I could carry; they still klepped E$" + CEFormat.Eddies(m.b) + ".";
        } else {
            m.sender = "lookout";
            m.text = "NCPD just tossed the " + b.name + ". They klepped E$" + CEFormat.Eddies(m.b) + " and called it evidence.";
        }
        return true;
    }

    private func WritePayday(sys: ref<CrimeEmpireSystem>, m: ref<CEMessage>) -> Bool {
        let c = this.CrewAt(sys, m.b - 1);
        if !IsDefined(c) { return false; }
        m.sender = "crew:" + c.id;
        let counted = Equals(c.id, "brick") ? "Counted the eddies twice myself: E$" : "Counted the eddies twice: E$";
        // Job pay and what the arms brought in a war are in it too. The recordings only name the rackets.
        m.text = counted + CEFormat.Eddies(m.a) + " came in, all told.";
        m.spoken = counted + "# in from the rackets.";
        if m.answered > 0 {
            m.Chosen("Bring it over");
        } else if CEPhone.Reach(sys) >= CEPhoneConfig.ReachTakings() && sys.GetTakings() > 0 {
            m.text += " E$" + CEFormat.Eddies(sys.GetTakings()) + " in the bag. Want it?";
            m.spoken += " E$# in the bag. Want it?";
            m.Reply("Bring it over", 0);
            m.hint = "Bring it over: the takings go to the bankroll, and your cut is set aside for you. Moving cash draws a little heat.";
        }
        return true;
    }

    // What V can say to a job: 0 send them, 1 do it in person, 2 pass.
    private func JobLabel(act: Int32) -> String {
        if act == 0 { return "Do it"; }
        return act == 1 ? "I'll do it myself" : "Pass";
    }

    // While it is open it comes from whoever would go now, so the odds are theirs.
    // Once answered, b holds (what V said + 1) * 10 + the crew member's index + 1; in older
    // saves only the member, and the replies were always all three.
    private func WriteJob(sys: ref<CrimeEmpireSystem>, m: ref<CEMessage>) -> Bool {
        let job = sys.MakeJob(m.a / 10, m.a % 10);
        let c = this.CrewAt(sys, m.b % 10 - 1);
        let free: ref<CECrew>;
        if m.answered == 0 {
            if job.day == sys.GetDay() && sys.IsJobTaken(job.slot) { return false; }
            free = sys.BestFreeCrew();
            if IsDefined(free) { c = free; }
            if IsDefined(c) && !sys.IsHired(c.id) { return false; }
        }
        if !IsDefined(c) { return false; }
        m.sender = "crew:" + c.id;
        m.days = CEPhoneConfig.JobDays();
        let hey = (Equals(c.id, "brick") && m.answered == 0 && !IsDefined(free)) ? "Hey, boss. " : "";
        m.text = hey + "Got a gig on the line. " + job.title + (job.payout > 0 ? ", E$" + CEFormat.Eddies(job.payout) : ", and the heat drops") + ".";
        m.spoken = hey + "Got a gig on the line. " + (m.answered != 0 || IsDefined(free) ? "Want me on it?" : "Nobody's free to run it right now, though.");
        if m.answered == 0 { m.text += IsDefined(free) ? " I'd call it " + IntToString(sys.SuccessChance(job, c)) + "%. Want me on it?" : " Nobody's free to run it right now, though."; }
        if m.answered > 0 {
            m.Chosen(this.JobLabel(m.b >= 10 ? m.b / 10 - 1 : m.answered - 1));
            return true;
        }
        if IsDefined(free) { m.Reply(this.JobLabel(0), 0); }
        m.Reply(this.JobLabel(1), 0);
        m.Reply(this.JobLabel(2), 0);
        if m.answered == 0 {
            m.hint = (IsDefined(free) ? "Do it: " + free.name + " goes and is away " + CEFormat.Days(job.days) + ". " : "") + "Myself: it goes on your map" + (job.payout > 0 ? ", for E$" + CEFormat.Eddies(sys.MyJobPay(job)) : "") + ". Pass: nothing lost."
                + (this.JobOnBoard(sys, m) && job.payout > 0 ? " " + CECut.SplitLine(sys, job.slot) : "");
        }
        return true;
    }

    // The job a text is about is still on today's board, with its own cut to set.
    private func JobOnBoard(sys: ref<CrimeEmpireSystem>, m: ref<CEMessage>) -> Bool {
        return m.kind == CEPhoneFeature.Job() && m.answered == 0 && m.a / 10 == sys.GetDay() && !sys.IsJobTaken(m.a % 10);
    }

    // On the Messages page a job's cut is set as on the Jobs page, by the same command.
    private func AddCutButtons(sys: ref<CrimeEmpireSystem>, m: ref<CEMessage>, row: ref<CERow>) -> Void {
        if !this.JobOnBoard(sys, m) || !m.IsWaiting() { return; }
        let slot = m.a % 10;
        let job = sys.MakeJob(m.a / 10, slot);
        if job.payout <= 0 { return; }
        row.Button(CECut.StepLabel(false), "cut:" + CECut.StepCommand(slot, false), CECut.CanShift(sys, slot, false));
        row.Button(CECut.StepLabel(true), "cut:" + CECut.StepCommand(slot, true), CECut.CanShift(sys, slot, true));
    }

    private func WriteJobResult(sys: ref<CrimeEmpireSystem>, m: ref<CEMessage>) -> Bool {
        let c = this.CrewAt(sys, m.a);
        if !IsDefined(c) { return false; }
        m.sender = "crew:" + c.id;
        if m.b < 0 {
            m.text = CECrewRules.HurtLine(c.id);
        } else if m.b > 0 {
            m.text = CECrewRules.PaidLine(c.id, CEFormat.Eddies(m.b));
            m.spoken = CECrewRules.PaidSpoken(c.id);
        } else {
            m.text = "Gig's done. Nobody's singing to the badges.";
        }
        return true;
    }

    private func WriteLost(sys: ref<CrimeEmpireSystem>, m: ref<CEMessage>) -> Bool {
        let b = this.RacketAt(sys, m.a);
        if !IsDefined(b) || !sys.IsHeld(b.id) { return false; }
        m.sender = "gang:" + b.gang;
        m.text = CEBossConfig.Kept(b.gang, b.name);
        m.Reply("Buy it back (E$" + CEFormat.Eddies(sys.BuyBackCost(b)) + ")", 0);
        m.Reply("I'm coming for it", 0);
        m.hint = "Buy it back: it is yours again right away. Coming for it: " + (sys.HasLocation(b.id) ? "a fight to take it back goes on your map." : "it has no spot yet, so mark it on the Rackets page first.");
        return true;
    }

    // News, with nothing to answer: the fixer has vouched for V on Endersité.
    private func WriteWelcome(sys: ref<CrimeEmpireSystem>, m: ref<CEMessage>) -> Bool {
        m.sender = "fixer";
        m.text = "Secure wire, so read it once. Endersité takes no applications: somebody vouches, or you stare at an empty page. I vouched. Handle: V. Key: " + sys.AccountKey() + ". Any computer, NETdir://endersite.net.";
        m.spoken = "Secure wire, so read it once. Endersité takes no applications. Somebody vouches, or you stare at an empty page. I vouched.";
        return true;
    }

    // The Testing button's message (b = 0) and the self-test's: 1 refuses every
    // answer, 2 runs out, 3 can be over, 4 is news, 5 is a long one, 10 and up a recorded one.
    private func WriteTest(m: ref<CEMessage>) -> Bool {
        if m.b == 3 && this.m_testOver { return false; }
        m.sender = "fixer";
        m.text = "Testing the line. You there?";
        if m.b == 5 { m.text = "I bury people from every side, mijo. A quarrel I can bless. A Heywood that falls apart, I cannot. Think about it."; }
        if m.b >= 10 {   // a recorded line, to hear the voice chosen in the settings
            let who = CEVoices.People();
            if m.b - 10 >= ArraySize(who) { return false; }
            m.sender = CEVoices.SenderOf(who[m.b - 10]);
            m.text = CEVoices.Sample(who[m.b - 10]);
            return true;
        }
        if m.b == 2 { m.days = CEPhoneConfig.TestDays(); }
        if m.b == 4 { return true; }
        m.Reply("Loud and clear", 0);
        m.Reply("Have a drink on me", CEPhoneConfig.TestCost());
        return true;
    }

    // ---- answers -----------------------------------------------------------

    public func Answered(sys: ref<CrimeEmpireSystem>, m: ref<CEMessage>, choice: Int32) -> String {
        if m.kind == CEPhoneFeature.Demand() { return this.AnswerDemand(sys, m, choice); }
        if m.kind == CEPhoneFeature.Payday() { return sys.Collect(); }
        if m.kind == CEPhoneFeature.Job() {
            // With nobody free there is no "Do it", as in WriteJob().
            let crew = sys.BestFreeCrew();
            let act = IsDefined(crew) ? choice : choice + 1;
            // Remember what V said, and to whom.
            let who = IsDefined(crew) ? this.CrewIndex(sys, crew.id) + 1 : m.b % 10;
            sys.SetFact(CEPhone.Key("b", m.slot), (act + 1) * 10 + who);
            if act == 2 { return ""; }
            if m.a / 10 != sys.GetDay() { return "That job is gone"; }
            return act == 1 ? sys.TakeJobMyself(m.a % 10) : sys.TakeJob(m.a % 10);
        }
        if m.kind == CEPhoneFeature.Lost() {
            let b = this.RacketAt(sys, m.a);
            return choice == 0 ? sys.BuyBack(b.id) : sys.StartRetake(b.id);
        }
        return m.kind == CEPhoneFeature.Test() && m.b == 1 ? "Refused" : "";
    }

    private func AnswerDemand(sys: ref<CrimeEmpireSystem>, m: ref<CEMessage>, choice: Int32) -> String {
        let b = this.RacketAt(sys, m.a);
        let acts = this.DemandActs(sys, b);
        let act = acts[choice];
        let crew = this.DemandCrew(sys, act);
        sys.SetFact(CEPhone.Key("b", m.slot), act * 10 + (IsDefined(crew) ? this.CrewIndex(sys, crew.id) + 1 : 0));
        if act == 0 { return sys.AcceptOffer(sys.DemandSlot(b.id)); }
        if act == 1 { return sys.PostGuard(crew.id, b.id); }
        return act == 2 ? sys.StrikeBack(b.gang) : "";
    }

    public func Ignored(sys: ref<CrimeEmpireSystem>, m: ref<CEMessage>) -> Void {
        if m.kind == CEPhoneFeature.Test() { this.m_testIgnored += 1; }
    }

    // ---- pages -------------------------------------------------------------

    public func Rows(sys: ref<CrimeEmpireSystem>, page: String) -> array<ref<CERow>> {
        let rows: array<ref<CERow>>;
        if Equals(page, "testing") {
            ArrayPush(rows, CERow.Make("Phone", "", 0).Button("Send a test message", "test", true).Button("Clear messages", "clear", true));
            let voices = CEVoices.People();
            let row: ref<CERow>;
            let i = 0;
            while i < ArraySize(voices) {
                if i % 4 == 0 {
                    row = CERow.Make(i == 0 ? "Hear their voices" : "", CEVoices.CanPlay() ? "" : "Needs Audioware", 0);
                    ArrayPush(rows, row);
                }
                row.Button(CEPhone.PlainName(sys, CEVoices.SenderOf(voices[i])), "hear:" + IntToString(i), CEVoices.CanPlay());
                i += 1;
            }
        } else if Equals(page, "prompt") {
            if sys.IsSomebodyElse() || !sys.GetSettings().phoneAnywhere || CEPhone.Reach(sys) < CEPhoneConfig.ReachAnywhere() { return rows; }
            let list = CEPhone.Messages(sys);
            for m in list {
                if m.IsWaiting() {
                    // The replies come once V has heard what they are to.
                    if !CEDialogue.Feature(sys).Offer(sys, m) { return rows; }
                    let row = this.MakeRow(sys, m);
                    row.title = CEPhone.SenderName(sys, m.sender);
                    row.Button("Say that again", "again:" + IntToString(m.slot), true);
                    ArrayPush(rows, row);
                    return rows;
                }
            }
        } else if Equals(page, "inbox") || Equals(page, "inbox_glance") {
            // Each sender's texts together, whoever wrote last first. A glance is for whoever
            // collects the page without showing it: nothing counts as read.
            let shown = Equals(page, "inbox");
            let left = CEPhone.Messages(sys);
            while ArraySize(left) > 0 {
                let sender = left[0].sender;
                let i = 0;
                while i < ArraySize(left) {
                    let m = left[i];
                    if Equals(m.sender, sender) {
                        let line = this.MakeRow(sys, m);
                        this.AddCutButtons(sys, m, line);
                        ArrayPush(rows, line);
                        if shown { CEPhone.MarkRead(sys, m); }
                        ArrayErase(left, i);
                    } else {
                        i += 1;
                    }
                }
            }
            if ArraySize(rows) > 0 {
                ArrayPush(rows, CERow.Make("What the labels mean", "", 0).Button(this.m_legend ? "Hide" : "Show", "legend", true));
                let words = CEPhone.Legend();
                let w = 0;
                while this.m_legend && w + 1 < ArraySize(words) {
                    ArrayPush(rows, CERow.Make(words[w], words[w + 1], 0));
                    w += 2;
                }
            }
        }
        return rows;
    }

    private func MakeRow(sys: ref<CrimeEmpireSystem>, m: ref<CEMessage>) -> ref<CERow> {
        let note = "Day " + IntToString(m.day);
        if m.answered < 0 {
            note += ". You never answered.";
        } else if m.answered > 0 {
            note += m.answered <= ArraySize(m.replies) ? ". You: " + m.replies[m.answered - 1] : ". Answered.";
        } else if m.IsWaiting() && m.days > 0 {
            note += ". Waits " + CEFormat.Days(Max(m.day + m.days - sys.GetDay(), 1)) + " for an answer.";
        }
        if m.IsWaiting() && StrLen(m.hint) > 0 { note += (StrEndsWith(note, ".") ? " " : ". ") + m.hint; }
        let row = CERow.Make("[" + CEPhone.Topic(m.kind) + "] " + CEPhone.SenderName(sys, m.sender) + ": " + m.text, note, m.IsWaiting() ? 2 : 0);
        if !m.IsWaiting() { return row; }
        let i = 0;
        while i < ArraySize(m.replies) {
            let cost = m.costs[i];
            let label = cost > 0 ? m.replies[i] + " (E$" + CEFormat.Eddies(cost) + ")" : m.replies[i];
            row.Button(label, "reply:" + IntToString(m.slot) + ":" + IntToString(i) + ":" + IntToString(CEPhone.Stamp(m)), cost <= 0 || sys.GetMoney() >= cost);
            i += 1;
        }
        return row;
    }

    public func Alerts(sys: ref<CrimeEmpireSystem>) -> array<String> {
        let out: array<String>;
        let n = CEPhone.Waiting(sys);
        if n > 0 { ArrayPush(out, n == 1 ? "A text is waiting for your answer, under Messages." : IntToString(n) + " texts are waiting for your answer, under Messages."); }
        return out;
    }

    // "reply:<slot>:<choice>", with or without the stamp.
    public func Command(sys: ref<CrimeEmpireSystem>, command: String) -> String {
        if Equals(command, "test") { return CEPhone.Send(sys, CEPhoneFeature.Test(), 0, 0) >= 0 ? "" : "It would not send"; }
        if Equals(command, "legend") {
            this.m_legend = !this.m_legend;
            return "";
        }
        if Equals(command, "clear") {
            CEPhone.ClearAll(sys);
            return "";
        }
        // A job's cut, from its text: the cut's own command does it.
        if StrBeginsWith(command, "cut:") {
            sys.RunCommand(CECutFeature.OwnerId(), StrAfterFirst(command, "cut:"));
            return "";
        }
        let parts = StrSplit(command, ":");
        if ArraySize(parts) == 2 && Equals(parts[0], "hear") { 
            // One sample at a time (a = 1), or trying the voices would push V's texts out.
            CEPhone.Forget(sys, CEPhoneFeature.Test(), 1);
            let slot = CEPhone.SendSilently(sys, CEPhoneFeature.Test(), 1, 10 + StringToInt(parts[1]));
            if slot < 0 { return "It would not send"; }
            CEDialogue.Feature(sys).Say(sys, CEPhone.Read(sys, slot), true);
            return "";
        }
        if ArraySize(parts) == 2 && Equals(parts[0], "again") {
            let old = CEPhone.Read(sys, StringToInt(parts[1]));
            if !IsDefined(old) { return "That message is gone"; }
            CEDialogue.Feature(sys).Again(sys, old);
            return "";
        }
        if ArraySize(parts) < 3 || !Equals(parts[0], "reply") { return "Unknown command"; }
        let slot = StringToInt(parts[1]);
        if ArraySize(parts) > 3 {
            let m = CEPhone.Read(sys, slot);
            if !IsDefined(m) || CEPhone.Stamp(m) != StringToInt(parts[3]) { return "That message has changed. Look again."; }
        }
        return CEPhone.Answer(sys, slot, StringToInt(parts[2]));
    }

    // ---- self-test ---------------------------------------------------------

    public func Tests() -> array<ref<CETest>> {
        return [
            CETest.Of("phone.messages.rules", ""),
            CETest.Of("phone.waiting.rules", ""),
            CETest.Of("phone.full.rules", ""),
            CETest.Of("phone.demand.rules", "takeover"),
            CETest.Of("phone.news.rules", "takeover"),
            CETest.Of("phone.crew.rules", "crew"),
            CETest.Of("phone.blank.rules", "")
        ];
    }

    public func SelfTest(sys: ref<CrimeEmpireSystem>, name: String) -> Void {
        let s = sys.GetSettings();
        let popups = s.phonePopups;
        let anywhere = s.phoneAnywhere;
        s.phonePopups = true;
        s.phoneAnywhere = true;
        this.m_testOver = false;
        this.m_testIgnored = 0;
        if Equals(name, "phone.messages.rules") { this.TestThreads(sys); }
        else if Equals(name, "phone.waiting.rules") { this.TestWaiting(sys); }
        else if Equals(name, "phone.full.rules") { this.TestFull(sys); }
        else if Equals(name, "phone.demand.rules") { this.TestDemand(sys); }
        else if Equals(name, "phone.news.rules") { this.TestNews(sys); }
        else if Equals(name, "phone.crew.rules") { this.TestCrewTexts(sys); }
        else if Equals(name, "phone.blank.rules") { this.CheckBlank(sys, "phone"); }
        this.m_testOver = false;
        s.phonePopups = popups;
        s.phoneAnywhere = anywhere;
    }

    private func TestThreads(sys: ref<CrimeEmpireSystem>) -> Void {
        let test = CEPhoneFeature.Test();
        sys.TestForce(1);
        let list = CEPhone.Messages(sys);
        sys.Check(ArraySize(list) == 0 && CEPhone.Waiting(sys) == 0, "phone: a new empire has an empty inbox");
        let first = CEPhone.Send(sys, test, 7, 0);
        let news = CEPhone.Send(sys, test, 8, 4);
        list = CEPhone.Messages(sys);
        sys.Check(ArraySize(list) == 2 && list[0].slot == news && list[1].slot == first && list[1].a == 7 && list[1].unread && StrLen(list[1].text) > 0, "phone: sent and read back, newest first");
        sys.Check(CEPhone.Waiting(sys) == 1, "phone: only a message with replies waits");
        let glance = sys.GetRows("inbox_glance");
        let kept = CEPhone.Read(sys, first);
        sys.Check(ArraySize(glance) >= 2 && kept.unread, "phone: collected without being shown, it stays unread");
        sys.Check(Equals(CEPhone.Topic(CEPhoneFeature.Welcome()), "NEWS") && Equals(CEPhone.Topic(CECutFeature.Job()), "CREW") && Equals(CEPhone.Topic(CECutFeature.Racket()), "CREW") && Equals(CEPhone.Topic(CEPhoneFeature.Lost()), "THREAT"), "phone: a welcome is no threat, and a lieutenant's question is no news");
        let rows = sys.GetRows("inbox");
        let m = CEPhone.Read(sys, first);
        sys.Check(StrBeginsWith(rows[0].text, "[TEST] "), "phone: each with a word for what it is about");
        let shown = ArraySize(rows);
        this.Command(sys, "legend");
        rows = sys.GetRows("inbox");
        let legend = CEPhone.Legend();
        sys.Check(ArraySize(rows) == shown + ArraySize(legend) / 2, "phone: and a legend for the words");
        this.Command(sys, "legend");
        sys.Check(ArraySize(rows) >= 2 && !m.unread && m.answered == 0, "phone: shown on the page, it is read but still open");
        sys.Check(CEPhone.Send(sys, 198, 0, 0) == -1, "phone: a message nobody can write is not sent");
        m = CEPhone.Find(sys, test, 7);
        sys.Check(IsDefined(m) && m.slot == first && !IsDefined(CEPhone.Find(sys, test, 9)), "phone: found by what it is about");
        CEPhone.Drop(sys, test, 7);
        sys.Check(!IsDefined(CEPhone.Find(sys, test, 7)) && IsDefined(CEPhone.Find(sys, test, 8)) && this.m_testIgnored == 0, "phone: withdrawn without a word");

        first = CEPhone.Send(sys, test, 1, 0);
        let money = sys.GetMoney();
        let why = CEPhone.Answer(sys, first, 1);
        m = CEPhone.Read(sys, first);
        sys.Check(Equals(why, "") && sys.GetMoney() == money - CEPhoneConfig.TestCost() && m.answered == 2, "phone: an answer costs what it says");
        why = CEPhone.Answer(sys, first, 0);
        sys.Check(!Equals(why, "") && sys.GetMoney() == money - CEPhoneConfig.TestCost(), "phone: nothing is answered twice");
        first = CEPhone.Send(sys, test, 2, 1);
        money = sys.GetMoney();
        why = CEPhone.Answer(sys, first, 1);
        m = CEPhone.Read(sys, first);
        sys.Check(Equals(why, "Refused") && sys.GetMoney() == money && m.answered == 0, "phone: a refused answer is paid back and stays open");
        let bank = sys.GetBankBig();
        sys.SetBig("bank", Cast<Int64>(CEPhoneConfig.TestCost() - 40));
        sys.GivePocket(40);
        let pocket = sys.GetPocket();
        why = CEPhone.Answer(sys, first, 1);
        sys.Check(Equals(why, "Refused") && sys.GetBank() == CEPhoneConfig.TestCost() - 40 && sys.GetPocket() == pocket, "phone: and V's own part goes back to V's pocket");
        sys.TakePocket(40);
        sys.SetBig("bank", bank);
        let old = sys.GetFact("msg_seq") * 10;
        why = this.Command(sys, "reply:" + IntToString(first) + ":0:" + IntToString(old));
        sys.Check(!Equals(why, "") && !Equals(why, "Refused"), "phone: a button from an old page does nothing");
    }

    private func TestWaiting(sys: ref<CrimeEmpireSystem>) -> Void {
        let test = CEPhoneFeature.Test();
        sys.TestForce(1);
        let first = CEPhone.Send(sys, test, 3, 2);
        sys.RunDays(CEPhoneConfig.TestDays() - 1);
        let m = CEPhone.Read(sys, first);
        sys.Check(m.answered == 0 && this.m_testIgnored == 0, "phone: it waits its days");
        sys.RunDays(2);
        m = CEPhone.Read(sys, first);
        sys.Check(m.answered == -1 && this.m_testIgnored == 1, "phone: then it has run out, once");
        this.m_testOver = false;
        first = CEPhone.Send(sys, test, 4, 3);
        this.m_testOver = true;
        sys.RunDays(1);
        sys.Check(sys.GetFact(CEPhone.Key("k", first)) == 0, "phone: a matter that is over clears its message");

        sys.Check(Equals(CEPhone.SenderName(sys, "crew:kenji"), "Kenji Mori") && Equals(CEPhone.PlainName(sys, "gang:tyger"), "The Tyger Claws"), "phone: crew and gangs sign with their names");
        sys.Check(Equals(CEPhone.SenderName(sys, "fixer"), CEStory.Fixer()) && Equals(CEPhone.SenderName(sys, "ncpd"), "NCPD") && Equals(CEPhone.SenderName(sys, "lookout"), "Your lookout") && Equals(CEPhone.SenderName(sys, "A stranger"), "A stranger"), "phone: so does everybody else");
    }

    private func TestFull(sys: ref<CrimeEmpireSystem>) -> Void {
        let test = CEPhoneFeature.Test();
        sys.TestBlank();
        this.m_testIgnored = 0;
        let middle = -1;
        let i = 0;
        while i < CEPhoneConfig.Slots() {
            let slot = CEPhone.Send(sys, test, i, 0);
            if i == 5 { middle = slot; }
            i += 1;
        }
        CEPhone.Answer(sys, middle, 0);
        let extra = CEPhone.Send(sys, test, 50, 0);
        sys.Check(extra == middle && this.m_testIgnored == 0 && IsDefined(CEPhone.Find(sys, test, 0)), "phone: a full inbox drops an answered message first");
        CEPhone.Send(sys, test, 51, 0);
        sys.Check(!IsDefined(CEPhone.Find(sys, test, 0)) && IsDefined(CEPhone.Find(sys, test, 1)) && IsDefined(CEPhone.Find(sys, test, 51)) && this.m_testIgnored == 1, "phone: then the oldest open one, which counts as ignored");
    }

    // A blank empire where the Tyger Claws demand the Kabuki den. Returns the text.
    private func StageDemand(sys: ref<CrimeEmpireSystem>, hired: Int32) -> ref<CEMessage> {
        sys.TestBlank();
        sys.TestForce(1);
        sys.GetSettings().takeoversEnabled = true;
        sys.SetFact("lvl_kabuki_bd", 1);
        sys.SetPressure("tyger", 90);
        let crew = sys.GetCrew();
        let i = 0;
        while i < hired {
            sys.SetFact("crew_" + crew[i].id, 1);
            i += 1;
        }
        sys.RunDays(1);
        return CEPhone.Find(sys, CEPhoneFeature.Demand(), sys.BusinessIndex("kabuki_bd"));
    }

    private func TestDemand(sys: ref<CrimeEmpireSystem>) -> Void {
        let m = this.StageDemand(sys, 0);
        sys.Check(IsDefined(m) && Equals(m.sender, "gang:tyger") && sys.DemandSlot("kabuki_bd") >= 0, "phone: a demand arrives as a text that can be paid");
        if !IsDefined(m) { return; }
        sys.Check(sys.GetOfferCount() == 0 && StrLen(m.hint) > 0, "phone: once, not among the offers too, and says what each answer does");
        let none = CEPhone.Answer(sys, m.slot, 1);
        sys.Check(Equals(none, "") && sys.IsThreatened("kabuki_bd") && sys.GetOfferCount() == 0, "phone: not paying is an answer, and they still come");
        CEPhone.Forget(sys, CEPhoneFeature.Demand(), sys.BusinessIndex("kabuki_bd"));
        sys.Check(sys.GetOfferCount() == 1, "phone: with the text gone the demand is among the offers");
        m = this.StageDemand(sys, 0);
        if !IsDefined(m) { return; }
        sys.Check(ArraySize(m.replies) == 2, "phone: with nobody hired V can pay or wait");
        let prompt = this.Rows(sys, "prompt");
        sys.Check(ArraySize(prompt) == 0, "phone: and answers at a computer or terminal");
        let cost = sys.GetDemandCost("tyger");
        let money = sys.GetMoney();
        let why = CEPhone.Answer(sys, m.slot, 0);
        sys.Check(Equals(why, "") && sys.GetMoney() == money - cost, "phone: paying by text costs the demand, once");
        sys.Check(!sys.IsThreatened("kabuki_bd") && sys.DemandSlot("kabuki_bd") < 0, "phone: and settles the threat and the offer");
        sys.Check(sys.GetFact(CEPhone.Key("k", m.slot)) == 0, "phone: and the text is gone");

        m = this.StageDemand(sys, 1);
        sys.Check(IsDefined(m) && ArraySize(m.replies) == 2, "phone: one lieutenant is not enough to send guards by text");
        prompt = this.Rows(sys, "prompt");
        sys.Check(ArraySize(prompt) == 1, "phone: but enough to answer from anywhere");
        sys.TestElse(true);
        prompt = this.Rows(sys, "prompt");
        sys.TestElse(false);
        sys.Check(ArraySize(prompt) == 0, "phone: but not while somebody else than V is played");
        sys.GetSettings().phoneAnywhere = false;
        prompt = this.Rows(sys, "prompt");
        sys.Check(ArraySize(prompt) == 0, "phone: unless that is turned off");
        sys.GetSettings().phoneAnywhere = true;

        m = this.StageDemand(sys, 2);
        let best = sys.BestFreeGuard();
        sys.Check(Equals(best.id, "brick") && sys.HoldChanceWith("kabuki_bd", best) > sys.HoldChance("kabuki_bd"), "phone: Brick is the one to guard it, not the most skilled");
        sys.Check(IsDefined(m) && ArraySize(m.replies) == 4, "phone: two lieutenants can guard or strike by text");
        why = CEPhone.Answer(sys, m.slot, 1);
        sys.Check(Equals(why, "") && Equals(sys.GetCrewPost(best.id), "kabuki_bd"), "phone: 'Post ... there' posts the crew member");
        m = CEPhone.Read(sys, m.slot);
        sys.Check(IsDefined(m) && m.answered == 2 && Equals(m.replies[1], "Post " + best.name + " there"), "phone: and the text remembers who");
        m = this.StageDemand(sys, 2);
        best = sys.BestFreeCrew();
        why = CEPhone.Answer(sys, m.slot, 2);
        sys.Check(Equals(why, "") && sys.IsStriking(best.id), "phone: 'hit them first' sends them out");
        m = this.StageDemand(sys, 2);
        sys.DebugAttack("kabuki_bd", 3);
        m = CEPhone.Find(sys, CEPhoneFeature.Demand(), sys.BusinessIndex("kabuki_bd"));
        sys.Check(!IsDefined(m) || ArraySize(m.replies) == 3, "phone: with the attack on it is too late to hit them first");
    }

    private func TestNews(sys: ref<CrimeEmpireSystem>) -> Void {
        let about = sys.BusinessIndex("kabuki_bd");
        let why = "";
        sys.SetFact("lvl_kabuki_bd", 1);
        sys.DebugAttack("kabuki_bd", 1);
        let m = CEPhone.Find(sys, CEPhoneFeature.Attack(), about);
        sys.Check(IsDefined(m) && Equals(m.sender, "lookout") && m.b == 1 && ArraySize(m.replies) == 0, "phone: the lookout reports an attack");
        sys.DebugLose("kabuki_bd");
        m = CEPhone.Find(sys, CEPhoneFeature.Lost(), about);
        sys.Check(IsDefined(m) && Equals(m.sender, "gang:tyger") && !IsDefined(CEPhone.Find(sys, CEPhoneFeature.Attack(), about)), "phone: whoever takes a racket gloats");
        if !IsDefined(m) { return; }
        sys.Check(StrContains(m.hint, "no spot yet"), "phone: without a spot the text says to mark one first");
        sys.SetFact("posset_kabuki_bd", 1);
        let marked = CEPhone.Read(sys, m.slot);
        sys.Check(IsDefined(marked) && StrContains(marked.hint, "on your map") && !StrContains(marked.hint, "no spot yet"), "phone: with one it promises a fight on the map");
        why = CEPhone.Answer(sys, m.slot, 1);
        sys.Check(Equals(why, "") && sys.IsRetaking("kabuki_bd"), "phone: V can say V is coming");
        sys.Emit("lost", "kabuki_bd", 0);
        m = CEPhone.Find(sys, CEPhoneFeature.Lost(), about);
        why = CEPhone.Answer(sys, m.slot, 0);
        sys.Check(Equals(why, "") && !sys.IsHeld("kabuki_bd") && sys.GetFact(CEPhone.Key("k", m.slot)) == 0, "phone: or buy it back, and that ends it");
        sys.Emit("raid", "kabuki_bd", 500);
        m = CEPhone.Find(sys, CEPhoneFeature.Raid(), about);
        sys.Check(IsDefined(m) && Equals(m.sender, "lookout") && m.b == 500, "phone: a raid is reported");
        sys.SetFact("crew_kenji", 1);
        m = CEPhone.Find(sys, CEPhoneFeature.Raid(), about);
        sys.Check(IsDefined(m) && Equals(m.sender, "lookout"), "phone: by whoever was there, not whoever is hired since");
        sys.Emit("raid", "kabuki_bd", 400);
        sys.SetFact("crew_kenji", 0);
        m = CEPhone.Find(sys, CEPhoneFeature.Raid(), about + 100);
        sys.Check(IsDefined(m) && Equals(m.sender, "crew:kenji") && m.b == 400, "phone: Kenji's stays Kenji's");
    }

    private func NewestOf(sys: ref<CrimeEmpireSystem>, kind: Int32) -> ref<CEMessage> {
        let list = CEPhone.Messages(sys);
        for m in list {
            if m.kind == kind { return m; }
        }
        return null;
    }

    private func TestCrewTexts(sys: ref<CrimeEmpireSystem>) -> Void {
        sys.TestBlank();
        sys.TestForce(1);
        sys.SetFact("lvl_kabuki_bd", 1);
        sys.RunDays(1);
        sys.Check(!IsDefined(this.NewestOf(sys, CEPhoneFeature.Payday())) && !IsDefined(this.NewestOf(sys, CEPhoneFeature.Job())), "phone: with nobody hired nobody texts about money or jobs");
        sys.SetFact("crew_brick", 1);
        sys.RunDays(1);
        let pay = this.NewestOf(sys, CEPhoneFeature.Payday());
        let job = this.NewestOf(sys, CEPhoneFeature.Job());
        sys.Check(IsDefined(pay) && Equals(pay.sender, "crew:brick") && ArraySize(pay.replies) == 0, "phone: a lieutenant reports the takings");
        sys.Check(IsDefined(job) && Equals(job.sender, "crew:brick") && ArraySize(job.replies) == 3, "phone: and offers a job");
        if !IsDefined(job) { return; }
        // Its cut is set from the text as from the Jobs page, and both say the same.
        let before = CECut.ForJob(sys, job.a % 10);
        let lines = sys.GetRows("inbox_glance");
        let cutRow: ref<CERow>;
        for line in lines { if ArrayContains(line.buttons, CECut.StepLabel(true)) { cutRow = line; } }
        sys.Check(IsDefined(cutRow) && ArrayContains(cutRow.buttons, CECut.StepLabel(false)) && StrFindFirst(cutRow.note, CECut.SplitLine(sys, job.a % 10)) >= 0, "phone: a job's text has its split and the two cut buttons");
        this.Command(sys, "cut:" + CECut.StepCommand(job.a % 10, true));
        lines = sys.GetRows("inbox_glance");
        let moved = false;
        for line in lines { if StrFindFirst(line.note, CECut.SplitLine(sys, job.a % 10)) >= 0 { moved = true; } }
        sys.Check(CECut.ForJob(sys, job.a % 10) == before + CECutConfig.JobStep() && moved, "phone: pressing one moves that job's cut, and the text says the new split");
        CECut.SetJob(sys, job.a % 10, 0);
        // Nobody free to send: V can still go, or pass.
        sys.SetFact("crewback_brick", sys.GetDay() + 3);
        let other = CEPhone.SendSilently(sys, CEPhoneFeature.Job(), job.a, job.b);
        let said = CEPhone.Read(sys, other);
        sys.Check(IsDefined(said) && ArraySize(said.replies) == 2 && Equals(said.replies[0], "I'll do it myself"), "phone: with nobody free, nobody can be sent");
        CEPhone.Answer(sys, other, 1);
        sys.SetFact("crewback_brick", 0);
        said = CEPhone.Read(sys, other);
        sys.Check(IsDefined(said) && said.answered == 2 && Equals(said.replies[1], "Pass") && Equals(said.sender, "crew:brick") && !sys.IsJobTaken(job.a % 10), "phone: and passing is remembered as that");
        // Day 3's first job is the witness, who pays nothing.
        let unpaid = new CEMessage();
        unpaid.kind = CEPhoneFeature.Job();
        unpaid.a = 30;
        sys.Check(sys.MakeJob(3, 0).payout == 0 && this.WriteJob(sys, unpaid) && StrContains(unpaid.hint, "it goes on your map. Pass") && !StrContains(unpaid.hint, "E$"), "phone: a job without pay names no amount");
        let why = CEPhone.Answer(sys, job.slot, 0);
        sys.Check(Equals(why, "") && sys.CrewDaysLeft("brick") > 0 && sys.IsJobTaken(job.a % 10), "phone: 'Do it' sends them on it");
        let board = sys.MakeJob(job.a / 10, job.a % 10);
        sys.TestForce(2);
        sys.RunDays(board.days);
        let result = this.NewestOf(sys, CEPhoneFeature.JobResult());
        sys.Check(IsDefined(result) && Equals(result.sender, "crew:brick") && result.b == board.payout, "phone: and they say how it went");

        sys.TestForce(1);
        sys.SetFact("crew_kenji", 1);
        sys.SetFact("crew_june", 1);
        sys.SetFact("lvl_kabuki_bd", 3);
        sys.SetTakings(5000);
        sys.RunDays(1);
        pay = this.NewestOf(sys, CEPhoneFeature.Payday());
        sys.Check(IsDefined(pay) && Equals(pay.sender, "crew:june") && ArraySize(pay.replies) == 1, "phone: with three, Juniper offers to bring it over");
        if !IsDefined(pay) { return; }
        let takings = sys.GetTakings();
        let money = sys.GetMoney() + sys.GetDue();
        why = CEPhone.Answer(sys, pay.slot, 0);
        sys.Check(Equals(why, "") && takings > 0 && sys.GetTakings() == 0 && sys.GetMoney() + sys.GetDue() == money + takings, "phone: and does");
        sys.RunDays(1);
        let open = 0;
        let list = CEPhone.Messages(sys);
        for m in list {
            if m.kind == CEPhoneFeature.Payday() { open += 1; }
        }
        sys.Check(open == 1, "phone: one text about the takings at a time");
    }
}
