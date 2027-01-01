// Crime Empire: people V met in the game's own side stories, and what they can do for
// the empire once their story is told. V asks them in or keeps them out of it. While
// NCPD is all over V they stay away by themselves.
// Reads the game's quest facts, and never writes them. See "Friends of V" in docs/GUIDE.md.

module CrimeEmpire

public abstract class CEFriendsConfig {
    public static func TooHot() -> Int32 { return 70; }       // heat from which they stay away
    public static func RaidShare() -> Int32 { return 25; }    // percent less seized
    public static func RaidChance() -> Int32 { return 25; }   // percent fewer raids
    public static func Income() -> Int32 { return 15; }
    public static func WashCut() -> Int32 { return 5; }       // points
    public static func AnswerDays() -> Int32 { return 4; }
}

public class CEFriend extends IScriptable {
    public let id: String;
    public let name: String;
    public let fact: String;      // the game's, one or more with "|" between: their story is told.
                                  // "quest:" is a quest by name, for the one that sets no fact.
    public let what: String;      // what they do, for the page
    public let text: String;

    public static func Make(id: String, name: String, fact: String, what: String, text: String) -> ref<CEFriend> {
        let f = new CEFriend();
        f.id = id;
        f.name = name;
        f.fact = fact;
        f.what = what;
        f.text = text;
        return f;
    }
}

// Facts: friend_<id> 1 asked, 2 in, 3 kept out of it.
public abstract class CEFriends {
    // Append only: texts in the inbox store the index.
    public static func Table() -> array<ref<CEFriend>> {
        return [
            CEFriend.Make("panam", "Panam Palmer", "sq027_done", "Aldecaldo trucks move your goods out of town: NCPD raids seize a quarter less.",
                "Hey. The family drives out empty half the time. Need something out of the city, no questions, no badges? We know the roads. Say the word."),
            CEFriend.Make("judy", "Judy Alvarez", "sq026_done", "Tunes your BDs: the den, the karaoke lounge and the escorts earn 15% more.",
                "Saw what your den runs. V, those BDs are pure scop. If people blow eddies on them anyway, let me at least make them preem. And safe."),
            CEFriend.Make("river", "River Ward", "sq029_done|sq021_done", "Hears what NCPD plans: a quarter fewer raids.",
                "I'm not gonna like what you do for a living. But I still hear things from the precinct. Rather you weren't home when the badges knock."),
            CEFriend.Make("kerry", "Kerry Eurodyne", "sq028_done|quest:sq017_kerry", "His label's books take your money: laundering costs 5 points less.",
                "So my accountant says the label isn't losing enough eddies to look legit. And I thought: who do I know with way too many of them?")
        ];
    }

    public static func Get(sys: ref<CrimeEmpireSystem>, id: String) -> Int32 { return sys.GetFact("friend_" + id); }
    public static func IsIn(sys: ref<CrimeEmpireSystem>, id: String) -> Bool { return CEFriends.Get(sys, id) == 2; }
    public static func Helps(sys: ref<CrimeEmpireSystem>, id: String) -> Bool {
        return CEFriends.IsIn(sys, id) && sys.GetSettings().friendsOfV && sys.GetHeat() < CEFriendsConfig.TooHot();
    }
}

public class CEFriendsFeature extends CEFeature {
    private let m_wait: Float;
    private let m_testing: Bool;
    private let m_done: array<String>;   // self-test: what the game would say

    public static func Offer() -> Int32 { return 1400; }   // a = index in the table

    public func Owner() -> Int32 { return 14; }

    public func FactKeys(sys: ref<CrimeEmpireSystem>) -> array<String> {
        let keys: array<String>;
        let table = CEFriends.Table();
        for f in table { ArrayPush(keys, "friend_" + f.id); }
        return keys;
    }

    private func IsSet(sys: ref<CrimeEmpireSystem>, fact: String) -> Bool {
        if StrBeginsWith(fact, "quest:") { return CETies.NamedState(sys, StrAfterFirst(fact, ":")) == EnumInt(gameJournalEntryState.Succeeded); }
        return CETies.State(sys, fact) > 0;
    }

    private func IsTold(sys: ref<CrimeEmpireSystem>, f: ref<CEFriend>) -> Bool {
        let facts = StrSplit(f.fact, "|");
        for fact in facts {
            if sys.IsQuiet() ? ArrayContains(this.m_done, fact) : this.IsSet(sys, fact) { return true; }
        }
        return false;
    }

    public func WorldTick(world: ref<CrimeEmpireWorld>, sys: ref<CrimeEmpireSystem>, player: ref<PlayerPuppet>, dt: Float) -> Void {
        this.m_wait += dt;
        if this.m_wait < 30.0 { return; }
        this.m_wait = 0.0;
        this.Look(sys);
    }

    public func RunDay(sys: ref<CrimeEmpireSystem>, day: Int32) -> Void { this.Look(sys); }

    // One at a time, and only once V has something to be asked into.
    private func Look(sys: ref<CrimeEmpireSystem>) -> Void {
        if (sys.IsQuiet() && !this.m_testing) || !sys.GetSettings().friendsOfV || !CEStanding.Started(sys) { return; }
        let table = CEFriends.Table();
        let i = 0;
        while i < ArraySize(table) {
            if CEFriends.Get(sys, table[i].id) == 1 && IsDefined(CEPhone.Find(sys, CEFriendsFeature.Offer(), i)) { return; }
            i += 1;
        }
        i = 0;
        while i < ArraySize(table) {
            if CEFriends.Get(sys, table[i].id) == 0 && this.IsTold(sys, table[i]) {
                sys.SetFact("friend_" + table[i].id, 1);
                CEPhone.Send(sys, CEFriendsFeature.Offer(), i, 0);
                return;
            }
            i += 1;
        }
    }

    public func Modify(sys: ref<CrimeEmpireSystem>, what: String, id: String, value: Int32) -> Int32 {
        if Equals(what, "raid_share") && CEFriends.Helps(sys, "panam") { return value - sys.Percent(value, CEFriendsConfig.RaidShare()); }
        if Equals(what, "raid_chance") && CEFriends.Helps(sys, "river") { return value - sys.Percent(value, CEFriendsConfig.RaidChance()); }
        if Equals(what, "wash_cut") && CEFriends.Helps(sys, "kerry") { return value - CEFriendsConfig.WashCut(); }
        if Equals(what, "income") && (Equals(id, "kabuki_bd") || Equals(id, "jpt_karaoke") || Equals(id, "charter_escort")) && CEFriends.Helps(sys, "judy") {
            return value + sys.Percent(value, CEFriendsConfig.Income());
        }
        return value;
    }

    public func Write(sys: ref<CrimeEmpireSystem>, m: ref<CEMessage>) -> Bool {
        let table = CEFriends.Table();
        if m.kind != CEFriendsFeature.Offer() || m.a < 0 || m.a >= ArraySize(table) { return false; }
        let f = table[m.a];
        m.sender = f.name;
        m.text = f.text;
        if m.answered > 0 {
            m.Chosen(m.answered == 1 ? "You're in" : "I'd rather keep you out of it");
            return true;
        }
        if m.answered == 0 && CEFriends.Get(sys, f.id) != 1 { return false; }
        m.days = CEFriendsConfig.AnswerDays();
        m.Reply("You're in", 0);
        m.Reply("I'd rather keep you out of it", 0);
        m.hint = "In: " + f.what + " You can change your mind under City power (Money in the overlay).";
        return true;
    }

    public func Answered(sys: ref<CrimeEmpireSystem>, m: ref<CEMessage>, choice: Int32) -> String {
        let table = CEFriends.Table();
        let f = table[m.a];
        sys.SetFact("friend_" + f.id, choice == 0 ? 2 : 3);
        return "";
    }

    // Unanswered is a no, and V can still change it on the page.
    public func Ignored(sys: ref<CrimeEmpireSystem>, m: ref<CEMessage>) -> Void {
        let table = CEFriends.Table();
        let f = table[m.a];
        sys.SetFact("friend_" + f.id, 3);
    }

    public func Rows(sys: ref<CrimeEmpireSystem>, page: String) -> array<ref<CERow>> {
        let rows: array<ref<CERow>>;
        if !Equals(page, "money") || !sys.GetSettings().friendsOfV { return rows; }
        let table = CEFriends.Table();
        for f in table {
            let state = CEFriends.Get(sys, f.id);
            if state == 2 {
                let hot = !CEFriends.Helps(sys, f.id);
                ArrayPush(rows, CERow.Make(f.name + (hot ? " is staying away: too much heat" : " is in"), f.what + (hot ? " Again below " + IntToString(CEFriendsConfig.TooHot()) + " heat." : ""), hot ? 2 : 1).Button("Keep them out of it", "out:" + f.id, true));
            } else if state > 0 {
                ArrayPush(rows, CERow.Make(f.name + " would help", f.what, 0).Button("Ask them in", "in:" + f.id, true));
            }
        }
        return rows;
    }

    public func Command(sys: ref<CrimeEmpireSystem>, command: String) -> String {
        let id = StrAfterFirst(command, ":");
        if CEFriends.Get(sys, id) == 0 { return "They have nothing to do with this"; }
        if StrBeginsWith(command, "in:") { sys.SetFact("friend_" + id, 2); }
        else if StrBeginsWith(command, "out:") { sys.SetFact("friend_" + id, 3); }
        else { return "Unknown command"; }
        let table = CEFriends.Table();
        let i = 0;
        while i < ArraySize(table) {
            if Equals(table[i].id, id) { CEPhone.Drop(sys, CEFriendsFeature.Offer(), i); }
            i += 1;
        }
        return "";
    }

    public func TestStage(sys: ref<CrimeEmpireSystem>, state: Int32) -> Void {
        let table = CEFriends.Table();
        for f in table { sys.SetFact("friend_" + f.id, 2); }
    }

    // ---- self-test ---------------------------------------------------------------

    public func Tests() -> array<ref<CETest>> {
        return [
            CETest.Of("friends.offer.rules", "story phone"),
            CETest.Of("friends.help.rules", "story money heat"),
            CETest.Of("friends.blank.rules", "story"),
            CETest.Of("friends.sources.world", "story")
        ];
    }

    public func SelfTest(sys: ref<CrimeEmpireSystem>, name: String) -> Void {
        if !StrBeginsWith(name, "friends.") { return; }
        let s = sys.GetSettings();
        let on = s.friendsOfV;
        s.friendsOfV = true;
        this.m_testing = true;
        ArrayClear(this.m_done);
        sys.SetFact("lvl_kabuki_bd", 1);
        if Equals(name, "friends.offer.rules") { this.TestOffer(sys); }
        else if Equals(name, "friends.help.rules") { this.TestHelp(sys); }
        else if Equals(name, "friends.blank.rules") { this.CheckBlank(sys, "friends"); }
        ArrayClear(this.m_done);
        this.m_testing = false;
        s.friendsOfV = on;
    }

    private func TestOffer(sys: ref<CrimeEmpireSystem>) -> Void {
        let table = CEFriends.Table();
        let bad = "";
        for f in table { if StrLen(f.text) > 160 || StrLen(f.fact) == 0 { bad += " " + f.id; } }
        sys.Check(Equals(bad, ""), "friends: each has a story, and words that fit" + bad);
        this.Look(sys);
        let list = CEPhone.Messages(sys);
        sys.Check(ArraySize(list) == 0, "friends: nobody writes before their story is told");
        ArrayPush(this.m_done, table[0].fact);
        ArrayPush(this.m_done, table[1].fact);
        this.Look(sys);
        this.Look(sys);
        list = CEPhone.Messages(sys);
        sys.Check(ArraySize(list) == 1 && Equals(list[0].sender, table[0].name), "friends: then they do, one at a time");
        sys.Check(Equals(CEPhone.Answer(sys, list[0].slot, 1), "") && !CEFriends.IsIn(sys, "panam"), "friends: V can keep them out of it");
        this.Look(sys);
        let m = CEPhone.Find(sys, CEFriendsFeature.Offer(), 1);
        sys.Check(IsDefined(m) && Equals(CEPhone.Answer(sys, m.slot, 0), "") && CEFriends.IsIn(sys, "judy"), "friends: or ask them in");
        sys.Check(Equals(this.Command(sys, "in:panam"), "") && CEFriends.IsIn(sys, "panam") && StrLen(this.Command(sys, "in:kerry")) > 0, "friends: and change their mind, about those they know");
    }

    private func TestHelp(sys: ref<CrimeEmpireSystem>) -> Void {
        let cut = sys.WashCut();
        for id in ["panam", "judy", "river", "kerry"] { sys.SetFact("friend_" + id, 2); }
        sys.Check(sys.Modify("raid_share", "kabuki_bd", 100) == 75 && sys.Modify("raid_chance", "", 100) == 75 && sys.WashCut() == cut - CEFriendsConfig.WashCut(), "friends: roads, a warning and creative accounting");
        sys.Check(sys.Modify("income", "kabuki_bd", 100) == 115 && sys.Modify("income", "heywood_chop", 100) == 100, "friends: better BDs where there are any");
        sys.SetFact("heat", CEFriendsConfig.TooHot());
        sys.Check(sys.Modify("raid_share", "kabuki_bd", 100) == 100 && sys.WashCut() == cut, "friends: with NCPD all over V they stay away");
        sys.SetFact("heat", 0);
        sys.GetSettings().friendsOfV = false;
        sys.Check(sys.Modify("raid_chance", "", 100) == 100, "friends: turned off, nothing");
        sys.GetSettings().friendsOfV = true;
    }

    @if(ModuleExists("Codeware"))
    public func AutoTest(t: ref<CrimeEmpireTest>, name: String, player: ref<PlayerPuppet>) -> Bool {
        if !Equals(name, "friends.sources.world") { return false; }
        let sys = t.Empire();
        let table = CEFriends.Table();
        for f in table { t.Say("INFO  friend " + f.id + ": " + f.fact + (this.IsTold(sys, f) ? " told" : " not yet")); }
        for f in ["sq026_done", "sq027_done", "sq028_done", "sq029_done", "sq004_done", "sq006_done", "sq011_done", "sq012_done", "sq017_done", "sq018_done", "sq021_done", "sq023_done", "sq025_done", "sq030_done", "sq031_done"] { t.Say("INFO  fact " + f + " " + IntToString(CETies.State(sys, f))); }
        let journal = GameInstance.GetJournalManager(player.GetGame());
        let context: JournalRequestContext;
        context.stateFilter.active = true;
        context.stateFilter.succeeded = true;
        let quests: array<wref<JournalEntry>>;
        journal.GetQuests(context, quests);
        for q in quests { if StrBeginsWith(q.GetId(), "sq0") || StrBeginsWith(q.GetId(), "q1") { t.Say("INFO  quest " + q.GetId() + " " + IntToString(EnumInt(journal.GetEntryState(q)))); } }
        t.Expect(true, "friends: read what the save says");
        t.Next();
        return true;
    }
}
