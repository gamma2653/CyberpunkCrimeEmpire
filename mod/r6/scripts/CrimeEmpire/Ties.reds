// Crime Empire: what V did in the game's own quests, and what the empire makes of
// it. Reads the game's quest facts and journal, and never writes them. Each tie
// counts once per playthrough. See "What the streets remember" in docs/GUIDE.md for
// how each source was checked.

module CrimeEmpire

// Tuning.
public abstract class CETiesConfig {
    public static func CheckSeconds() -> Float { return 10.0; }
    public static func Shown() -> Int32 { return 5; }        // on the Story page
    public static func AnswerDays() -> Int32 { return 3; }   // for a gift or an apology
}

// One thing V may have done.
public class CETie extends IScriptable {
    public let id: String;
    public let line: String;             // on the Story page
    // Where the game keeps it. Each entry is a quest fact (set when above 0), or a
    // journal path (set when Succeeded), with "objective:" in front of an objective's.
    public let all: array<String>;       // every one of these,
    public let any: array<String>;       // and one of these, if there are any,
    public let none: array<String>;      // and none of these
    public let gangs: array<String>;     // whose standing moves; the first one texts
    public let deltas: array<Int32>;
    public let text: String;
    // What comes with the text. Only for something V does while already in business.
    public let calm: Int32;              // that gang's pressure falls by this
    public let job: Int32;               // percent better odds for the next job
    public let gift: Int32;              // eddies, if V says yes
    public let price: Int32;             // V may pay this
    public let mend: Int32;              // to get this much standing back

    public static func Of(id: String, line: String, gang: String, delta: Int32, text: String) -> ref<CETie> {
        let t = new CETie();
        t.id = id;
        t.line = line;
        t.text = text;
        return t.Moves(gang, delta);
    }

    public func Moves(gang: String, delta: Int32) -> ref<CETie> {
        ArrayPush(this.gangs, gang);
        ArrayPush(this.deltas, delta);
        return this;
    }
    public func All(source: String) -> ref<CETie> { ArrayPush(this.all, source); return this; }
    public func Any(source: String) -> ref<CETie> { ArrayPush(this.any, source); return this; }
    public func None(source: String) -> ref<CETie> { ArrayPush(this.none, source); return this; }
    public func Calms(points: Int32) -> ref<CETie> { this.calm = points; return this; }
    public func HelpsJob(percent: Int32) -> ref<CETie> { this.job = percent; return this; }
    public func Gives(eddies: Int32) -> ref<CETie> { this.gift = eddies; return this; }
    public func Mends(price: Int32, points: Int32) -> ref<CETie> {
        this.price = price;
        this.mend = points;
        return this;
    }

    public func Sources() -> array<String> {
        let list = this.all;
        for s in this.any { ArrayPush(list, s); }
        for s in this.none { ArrayPush(list, s); }
        return list;
    }
}

public abstract class CETies {
    // The story alone makes no gang a friend or an enemy: a gang's ties add up to less than either takes.
    // Append only: texts in the inbox store the index. The bosses who write are ours, not the game's.
    public static func Table() -> array<ref<CETie>> {
        let list: array<ref<CETie>>;
        let pisces = "objective:quests/side_quest/sq026_04_hiromi/02_penthouse/defeat_tc";
        let olive = "quests/street_stories/wesbrook/japan_town/sts_wbr_jpn_01";
        let orta = "quests/street_stories/heywood/vista_del_rey/sts_hey_rey_01";

        // Pisces
        ArrayPush(list, CETie.Of("clouds_fight", "You took down the Tyger Claw bosses over Clouds.", "tyger", -20,
            "There are empty chairs at my table since your evening in that penthouse. I would accept an apology, if it were heavy enough in eddies.")
            .All(pisces).Mends(8000, 10));
        ArrayPush(list, CETie.Of("clouds_deal", "You let Maiko's deal for Clouds stand.", "tyger", 15,
            "You kept your iron holstered over Clouds when others did not. I shall ask my people to do the same.")
            .All("sq026_done").All("sq026_side_maiko").None(pisces).Calms(15));
        // Monster Hunt
        ArrayPush(list, CETie.Of("jotaro", "You dealt with Jotaro Shobo at the Ho-Oh.", "tyger", -8,
            "Shobo was no ornament to us. He was still ours. Next time you zero one of mine, please ask first.")
            .All("quests/street_stories/watson/kabuki/sts_wat_kab_07"));
        // Olive Branch
        ArrayPush(list, CETie.Of("olive_gift", "You delivered the peace offering to the Tyger Claws, trunk and all.", "tyger", 10,
            "The gift arrived in good order, and you asked no questions. Your next gig will find a few doors unlocked.")
            .All(olive).All("jpn_01_car_delivered").None("jpn_01_alex_is_free").None("jpn_01_tyger_fight").HelpsJob(10));
        ArrayPush(list, CETie.Of("olive_freed", "You let the man out of the trunk meant for the Tyger Claws.", "tyger", -6,
            "We were promised a gift and received an excuse. I am told you opened the box.")
            .All(olive).All("jpn_01_alex_is_free"));
        // I Walk the Line, Transmission
        ArrayPush(list, CETie.Of("voodoo_blood", "Your business with the Voodoo Boys ended in blood.", "voodoo", -35,
            "We know who walked out of the chapel, ranyon, and who was flatlined in it. There is no price for that.")
            .Any("q110_voodoo_queen_dead").Any("q110_placide_killed"));
        ArrayPush(list, CETie.Of("voodoo_peace", "You did the Voodoo Boys' job and left Pacifica in peace.", "voodoo", 15,
            "You ran the gig, and you left the way you came. Rare, for a ranyon. We will look elsewhere for a while.")
            .All("q110_done").None("q110_voodoo_queen_dead").None("q110_placide_killed").None("q110_08a_netwatch_deal").Calms(15));
        ArrayPush(list, CETie.Of("sasquatch", "You brought down Sasquatch in the Grand Imperial Mall.", "animals", -20,
            "You dropped Sasquatch. Big debt, gonk. Pay some of it, or carry it.")
            .All("q110_var_animals_boss_dead").Mends(6000, 10));
        // Beat on the Brat: Rancho Coronado
        ArrayPush(list, CETie.Of("rhino", "You won your fight at the Animals' club.", "animals", 10,
            "Saw you fight at the club. No tricks. Preem hands. I sent somebody to spot you on your next gig.")
            .All("mq025_07_player_wins").HelpsJob(10));
        // Heroes
        ArrayPush(list, CETie.Of("ofrenda", "You stood at Jackie Welles's ofrenda.", "valentinos", 20,
            "They tell me you stood at the ofrenda for Jackie Welles. La familia does not shoot at a man who honors our dead. Not this month.")
            .All("sq018_done").All("sq018_ofrenda_ceremony").Calms(20));
        // Bring Me the Head of Gustavo Orta
        ArrayPush(list, CETie.Of("orta_dead", "You killed Gustavo Orta.", "valentinos", -20,
            "Gustavo Orta was familia. Light a candle, a big one, and I may sleep again.")
            .Moves("sixth", 10).All("rey_01_gustavo_orta_dead").Mends(7000, 10));
        ArrayPush(list, CETie.Of("orta_spared", "You talked Gustavo Orta into leaving town alive.", "valentinos", 10,
            "You were paid to flatline Gustavo Orta, and he is still breathing. La familia took note.")
            .Moves("sixth", -5).All(orta).All("objective:" + orta + "/sts_hey_rey_01/persuade").None("rey_01_gustavo_orta_dead").Calms(10));
        // Stadium Love
        ArrayPush(list, CETie.Of("stadium_win", "You won 6th Street's shooting contest.", "sixth", 15,
            "Heard about your score at the party. That's marksmanship, merc. My people will cover your six on the next gig.")
            .All("mq008_v_wins").None("mq008_representative_defeated").HelpsJob(10));
        ArrayPush(list, CETie.Of("stadium_fight", "You killed the host of 6th Street's party.", "sixth", -20,
            "We invited you in, and you flatlined the host. Reparations are in order. Dismissed.")
            .All("mq008_representative_defeated").Mends(6000, 10));
        // Hacking the Hacker
        ArrayPush(list, CETie.Of("virus", "You put a virus in 6th Street's hideout in Arroyo.", "sixth", -12,
            "Some gonk walked a virus into my Arroyo post. Your description matches. Consider yourself on report.")
            .All("quests/street_stories/santo_domingo/arroyo/sts_std_arr_11"));
        // Phantom Liberty: Firestarter, Run This Town
        ArrayPush(list, CETie.Of("hansen", "Kurt Hansen died the night you came to the Black Sapphire.", "barghest", -20,
            "Colonel Hansen flatlined the night you came to the Black Sapphire. Both facts are in your file.")
            .All("q304_kurt_dead"));
        ArrayPush(list, CETie.Of("succession", "You helped settle who runs Barghest after Hansen.", "barghest", 30,
            "The question of command is settled, and you had a hand in it. There are eddies owed for that. Shall I release them?")
            .Any("mq304_bennett_boss").Any("mq304_jago_boss").Gives(5000));
        return list;
    }

    public static func IsJournal(source: String) -> Bool { return StrContains(source, "/"); }

    // The game's own journal entry for a source; null when there is no such path.
    public static func Entry(sys: ref<CrimeEmpireSystem>, source: String) -> wref<JournalEntry> {
        let journal = GameInstance.GetJournalManager(sys.GetGameInstance());
        if StrBeginsWith(source, "objective:") { return journal.GetEntryByString(StrAfterFirst(source, ":"), "gameJournalQuestObjective"); }
        return journal.GetEntryByString(source, "gameJournalQuest");
    }

    // The same by the quest's own name ("quest", or "quest/phase/objective"), for
    // entries whose place in the journal isn't known. Looks through all of V's quests.
    public static func Named(sys: ref<CrimeEmpireSystem>, name: String) -> wref<JournalEntry> {
        let journal = GameInstance.GetJournalManager(sys.GetGameInstance());
        let context: JournalRequestContext;
        context.stateFilter.inactive = true;
        context.stateFilter.active = true;
        context.stateFilter.succeeded = true;
        context.stateFilter.failed = true;
        let parts = StrSplit(name, "/");
        let list: array<wref<JournalEntry>>;
        journal.GetQuests(context, list);
        let found: wref<JournalEntry>;
        let i = 0;
        while i < ArraySize(parts) {
            found = null;
            for entry in list { if Equals(entry.GetId(), parts[i]) { found = entry; } }
            if !IsDefined(found) { return null; }
            i += 1;
            ArrayClear(list);
            if i < ArraySize(parts) { journal.GetChildren(found, context.stateFilter, list); }
        }
        return found;
    }

    public static func NamedState(sys: ref<CrimeEmpireSystem>, name: String) -> Int32 {
        let entry = CETies.Named(sys, name);
        return IsDefined(entry) ? EnumInt(GameInstance.GetJournalManager(sys.GetGameInstance()).GetEntryState(entry)) : 0;
    }

    // What the game says now: a fact's value, or a journal entry's state (3 = succeeded).
    public static func State(sys: ref<CrimeEmpireSystem>, source: String) -> Int32 {
        if !CETies.IsJournal(source) { return GameInstance.GetQuestsSystem(sys.GetGameInstance()).GetFactStr(source); }
        let entry = CETies.Entry(sys, source);
        if !IsDefined(entry) { return 0; }
        return EnumInt(GameInstance.GetJournalManager(sys.GetGameInstance()).GetEntryState(entry));
    }

    public static func IsSet(sys: ref<CrimeEmpireSystem>, source: String) -> Bool {
        let state = CETies.State(sys, source);
        return CETies.IsJournal(source) ? state == EnumInt(gameJournalEntryState.Succeeded) : state > 0;
    }
}

// Facts: tie_<id>, 0 or the order it was counted in; tie_seq, the last number
// given; tie_ready, 1 once the first look is behind us; tie_owed, how many V has
// not been told about.
public class CETiesFeature extends CEFeature {
    private let m_table: array<ref<CETie>>;
    private let m_wait: Float;
    // Self-test: what the game would say.
    private let m_pretend: Bool;
    private let m_done: array<String>;

    public static func Text() -> Int32 { return 800; }      // a = index in the table
    public static func Summary() -> Int32 { return 801; }   // a = how many

    public func Owner() -> Int32 { return 8; }

    public func Table() -> array<ref<CETie>> {
        if ArraySize(this.m_table) == 0 { this.m_table = CETies.Table(); }
        return this.m_table;
    }

    public func FactKeys(sys: ref<CrimeEmpireSystem>) -> array<String> {
        let keys: array<String> = ["tie_seq", "tie_ready", "tie_owed"];
        let table = this.Table();
        for t in table { ArrayPush(keys, "tie_" + t.id); }
        return keys;
    }

    // ---- counting ------------------------------------------------------------

    public func WorldTick(world: ref<CrimeEmpireWorld>, sys: ref<CrimeEmpireSystem>, player: ref<PlayerPuppet>, dt: Float) -> Void {
        this.m_wait += dt;
        if this.m_wait < CETiesConfig.CheckSeconds() { return; }
        this.m_wait = 0.0;
        this.Look(sys);
    }

    // For playing without Codeware, where nothing ticks.
    public func RunDay(sys: ref<CrimeEmpireSystem>, day: Int32) -> Void { this.Look(sys); }

    // The one way to the game's state. The self-test never gets past it.
    private func IsSet(sys: ref<CrimeEmpireSystem>, source: String) -> Bool {
        if this.m_pretend { return ArrayContains(this.m_done, source); }
        return !sys.IsQuiet() && CETies.IsSet(sys, source);
    }

    private func Happened(sys: ref<CrimeEmpireSystem>, t: ref<CETie>) -> Bool {
        for s in t.all { if !this.IsSet(sys, s) { return false; } }
        for s in t.none { if this.IsSet(sys, s) { return false; } }
        if ArraySize(t.any) == 0 { return true; }
        for s in t.any { if this.IsSet(sys, s) { return true; } }
        return false;
    }

    // Counts whatever is new. One thing V has just done gets a text of its own.
    // Anything else (the first look, several at once, before V was in business)
    // only moves the standing, and all of it together gets one text.
    private func Look(sys: ref<CrimeEmpireSystem>) -> Void {
        if sys.IsQuiet() && !this.m_pretend { return; }
        if !sys.GetSettings().storyTies {
            // Turned on again later, it catches up without a flood.
            if sys.GetFact("tie_ready") != 0 { sys.SetFact("tie_ready", 0); }
            return;
        }
        let table = this.Table();
        let fresh: array<Int32>;
        let i = 0;
        while i < ArraySize(table) {
            let t = table[i];
            if sys.GetFact("tie_" + t.id) == 0 && this.Happened(sys, t) {
                this.Count(sys, t);
                ArrayPush(fresh, i);
            }
            i += 1;
        }
        let started = CEStanding.Started(sys);
        if sys.GetFact("tie_ready") > 0 && started && ArraySize(fresh) == 1 {
            this.Tell(sys, fresh[0]);
        } else if ArraySize(fresh) > 0 {
            sys.AddFact("tie_owed", ArraySize(fresh));
        }
        if sys.GetFact("tie_ready") == 0 { sys.SetFact("tie_ready", 1); }
        if started && sys.GetFact("tie_owed") > 0 {
            CEPhone.Send(sys, CETiesFeature.Summary(), sys.GetFact("tie_owed"), 0);
            sys.SetFact("tie_owed", 0);
        }
    }

    private func Count(sys: ref<CrimeEmpireSystem>, t: ref<CETie>) -> Void {
        sys.AddFact("tie_seq", 1);
        sys.SetFact("tie_" + t.id, sys.GetFact("tie_seq"));
        let i = 0;
        while i < ArraySize(t.gangs) {
            CEStanding.Move(sys, t.gangs[i], t.deltas[i]);
            i += 1;
        }
    }

    private func Tell(sys: ref<CrimeEmpireSystem>, index: Int32) -> Void {
        // -1: a broken gang has nothing more to say, or to give.
        if CEPhone.Send(sys, CETiesFeature.Text(), index, 0) < 0 { return; }
        let table = this.Table();
        let t = table[index];
        if t.calm > 0 { sys.SetPressure(t.gangs[0], sys.GetPressure(t.gangs[0]) - t.calm); }
        if t.job > 0 { sys.SetFact("jobbonus", Max(sys.GetJobBonus(), t.job)); }
    }

    // ---- texts ---------------------------------------------------------------

    public func Write(sys: ref<CrimeEmpireSystem>, m: ref<CEMessage>) -> Bool {
        if m.kind == CETiesFeature.Summary() {
            m.sender = "lookout";
            m.text = "Word travels, choom. The gangs heard about " + (m.a == 1 ? "something you did" : "things you did") + " out there, and they're not forgetting it. I wrote down what I caught. It's on the Story page.";
            return true;
        }
        let table = this.Table();
        if m.kind != CETiesFeature.Text() || m.a < 0 || m.a >= ArraySize(table) { return false; }
        let t = table[m.a];
        if sys.IsBroken(t.gangs[0]) { return false; }
        m.sender = "gang:" + t.gangs[0];
        m.text = t.text;
        if t.gift == 0 && t.price == 0 { return true; }
        let yes = t.gift > 0 ? "Send E$" + CEFormat.Eddies(sys.Grow(t.gift)) : "Make it right";
        if m.answered > 0 {
            m.Chosen(m.answered == 1 ? yes : "No");
            return true;
        }
        m.days = CETiesConfig.AnswerDays();
        m.Reply(yes, t.gift > 0 ? 0 : sys.Price(t.price));
        m.Reply("No", 0);
        m.hint = t.gift > 0 ? "Send it: the money is yours, for nothing. No: nothing changes." : "Make it right: they think better of you. No: nothing changes.";
        return true;
    }

    public func Answered(sys: ref<CrimeEmpireSystem>, m: ref<CEMessage>, choice: Int32) -> String {
        if choice != 0 { return ""; }
        let table = this.Table();
        let t = table[m.a];
        if t.gift > 0 { sys.GiveMoney(sys.Grow(t.gift)); }
        if t.mend > 0 { CEStanding.Move(sys, t.gangs[0], t.mend); }
        return "";
    }

    // ---- the Story page --------------------------------------------------------

    public func Rows(sys: ref<CrimeEmpireSystem>, page: String) -> array<ref<CERow>> {
        let rows: array<ref<CERow>>;
        if !Equals(page, "story") || !sys.GetSettings().storyTies { return rows; }
        let table = this.Table();
        let seq = sys.GetFact("tie_seq");
        while seq > 0 && ArraySize(rows) < CETiesConfig.Shown() {
            for t in table {
                if sys.GetFact("tie_" + t.id) == seq { ArrayPush(rows, CERow.Make(t.line, this.Effect(sys, t), t.deltas[0] > 0 ? 1 : 3)); }
            }
            seq -= 1;
        }
        return rows;
    }

    // "Valentinos -20, 6th Street +10"
    private func Effect(sys: ref<CrimeEmpireSystem>, t: ref<CETie>) -> String {
        let out = "";
        let i = 0;
        while i < ArraySize(t.gangs) {
            let g = sys.FindGang(t.gangs[i]);
            out += (i > 0 ? ", " : "") + g.name + (t.deltas[i] > 0 ? " +" : " ") + IntToString(t.deltas[i]);
            i += 1;
        }
        return out;
    }

    // ---- self-test -------------------------------------------------------------

    public func Tests() -> array<ref<CETest>> {
        return [
            CETest.Of("ties.table.rules", "story gangs"),
            CETest.Of("ties.sources.rules", "story"),
            CETest.Of("ties.once.rules", "story gangs phone"),
            CETest.Of("ties.catchup.rules", "story phone"),
            CETest.Of("ties.start.rules", "story phone"),
            CETest.Of("ties.replies.rules", "story phone money"),
            CETest.Of("ties.off.rules", "story"),
            CETest.Of("ties.blank.rules", "story"),
            CETest.Of("ties.sources.world", "story")
        ];
    }

    public func SelfTest(sys: ref<CrimeEmpireSystem>, name: String) -> Void {
        let s = sys.GetSettings();
        let on = s.storyTies;
        s.storyTies = true;
        this.m_pretend = true;
        ArrayClear(this.m_done);
        if Equals(name, "ties.table.rules") { this.TestTable(sys); }
        else if Equals(name, "ties.sources.rules") { this.TestSources(sys); }
        else if Equals(name, "ties.once.rules") { this.TestOnce(sys); }
        else if Equals(name, "ties.catchup.rules") { this.TestCatchUp(sys); }
        else if Equals(name, "ties.start.rules") { this.TestStart(sys); }
        else if Equals(name, "ties.replies.rules") { this.TestReplies(sys); }
        else if Equals(name, "ties.off.rules") { this.TestOff(sys); }
        else if Equals(name, "ties.blank.rules") { this.CheckBlank(sys, "ties"); }
        ArrayClear(this.m_done);
        this.m_pretend = false;
        s.storyTies = on;
    }

    // Pretends V has done what this row asks for.
    private func Do(id: String) -> Void {
        let table = this.Table();
        for t in table {
            if Equals(t.id, id) {
                for s in t.all { ArrayPush(this.m_done, s); }
                if ArraySize(t.any) > 0 { ArrayPush(this.m_done, t.any[0]); }
            }
        }
    }

    // Texts of ours, and only ours: other features may write too.
    private func Texts(sys: ref<CrimeEmpireSystem>, kind: Int32) -> Int32 {
        let n = 0;
        let list = CEPhone.Messages(sys);
        for m in list { if m.kind == kind { n += 1; } }
        return n;
    }

    private func IndexOf(id: String) -> Int32 {
        let table = this.Table();
        let i = 0;
        while i < ArraySize(table) {
            if Equals(table[i].id, id) { return i; }
            i += 1;
        }
        return -1;
    }

    private func TestTable(sys: ref<CrimeEmpireSystem>) -> Void {
        let table = this.Table();
        let ids: array<String>;
        let lines: array<String>;
        let bad = "";
        for t in table {
            let sources = t.Sources();
            let ok = StrLen(t.id) > 0 && StrLen(t.text) > 0 && StrLen(t.text) <= 160 && StrLen(t.line) > 0 && StrLen(t.line) <= 80;
            ok = ok && !ArrayContains(ids, t.id) && !ArrayContains(lines, t.line);
            ok = ok && ArraySize(t.all) + ArraySize(t.any) > 0 && ArraySize(t.gangs) > 0 && ArraySize(t.gangs) == ArraySize(t.deltas);
            let i = 0;
            while i < ArraySize(t.gangs) {
                if !IsDefined(sys.FindGang(t.gangs[i])) || t.deltas[i] == 0 || Abs(t.deltas[i]) > 40 { ok = false; }
                i += 1;
            }
            // Our own facts are no source, and no source is asked twice.
            i = 0;
            while i < ArraySize(sources) {
                if StrLen(sources[i]) == 0 || StrBeginsWith(sources[i], CEConfig.FactPrefix()) || ArrayFindFirst(sources, sources[i]) != i { ok = false; }
                i += 1;
            }
            // A gift is for a friend, an apology for the other kind, and it never wins back everything.
            if t.gift < 0 || t.price < 0 || t.calm < 0 || t.job < 0 || (t.gift > 0 && t.price > 0) || (t.price > 0 && t.mend <= 0) || (t.mend > 0 && t.price <= 0) { ok = false; }
            if ok && t.deltas[0] < 0 && (t.gift > 0 || t.calm > 0 || t.job > 0 || t.mend >= -t.deltas[0]) { ok = false; }
            if ok && t.deltas[0] > 0 && t.price > 0 { ok = false; }
            if !ok { bad += " " + t.id; }
            ArrayPush(ids, t.id);
            ArrayPush(lines, t.line);
        }
        sys.Check(ArraySize(table) > 0 && StrLen(bad) == 0, "ties: every row is sound" + bad);
        let gangs = sys.GetGangs();
        let far = "";
        for g in gangs {
            let up = 0;
            let down = 0;
            for t in table {
                let i = 0;
                while i < ArraySize(t.gangs) {
                    if Equals(t.gangs[i], g.id) {
                        up += Max(t.deltas[i], 0);
                        down += Min(t.deltas[i], 0);
                    }
                    i += 1;
                }
            }
            if up >= CEStandingConfig.FriendlyAt() || down <= CEStandingConfig.EnemyAt() { far += " " + g.id; }
        }
        sys.Check(StrLen(far) == 0, "ties: the story alone makes no gang a friend or an enemy" + far);
    }

    // Each row by itself: what it asks for sets it off, and each thing that rules it out does.
    private func TestSources(sys: ref<CrimeEmpireSystem>) -> Void {
        let table = this.Table();
        let bad = "";
        for t in table {
            ArrayClear(this.m_done);
            let ok = !this.Happened(sys, t);
            this.Do(t.id);
            ok = ok && this.Happened(sys, t);
            for s in t.none {
                ArrayPush(this.m_done, s);
                if this.Happened(sys, t) { ok = false; }
                ArrayRemove(this.m_done, s);
            }
            for s in t.all {
                ArrayRemove(this.m_done, s);
                if this.Happened(sys, t) { ok = false; }
                ArrayPush(this.m_done, s);
            }
            for s in t.any {
                ArrayClear(this.m_done);
                for a in t.all { ArrayPush(this.m_done, a); }
                ArrayPush(this.m_done, s);
                if !this.Happened(sys, t) { ok = false; }
            }
            if !ok { bad += " " + t.id; }
        }
        sys.Check(StrLen(bad) == 0, "ties: each row counts when it should and only then" + bad);
        this.m_pretend = false;
        ArrayClear(this.m_done);
        let asked = false;
        for t in table {
            let sources = t.Sources();
            for s in sources { if this.IsSet(sys, s) { asked = true; } }
        }
        this.m_pretend = true;
        sys.Check(!asked, "ties: the self-test never reads the game's own state");
    }

    private func TestOnce(sys: ref<CrimeEmpireSystem>) -> Void {
        sys.SetFact("lvl_kabuki_bd", 1);
        this.Look(sys);
        sys.Check(sys.GetFact("tie_seq") == 0 && this.Texts(sys, CETiesFeature.Summary()) == 0, "ties: nothing done, nothing said");
        sys.SetPressure("valentinos", 50);
        this.Do("ofrenda");
        this.Look(sys);
        sys.Check(CEStanding.Get(sys, "valentinos") == 20 && sys.GetPressure("valentinos") == 30, "ties: it moves the standing, and brings what goes with it");
        sys.Check(this.Texts(sys, CETiesFeature.Text()) == 1 && this.Texts(sys, CETiesFeature.Summary()) == 0, "ties: and gets a text");
        this.Look(sys);
        this.Look(sys);
        sys.Check(CEStanding.Get(sys, "valentinos") == 20 && this.Texts(sys, CETiesFeature.Text()) == 1, "ties: once only");
        this.Do("orta_dead");
        this.Look(sys);
        sys.Check(CEStanding.Get(sys, "valentinos") == 0 && CEStanding.Get(sys, "sixth") == 10, "ties: two gangs can see it differently");
        let rows = this.Rows(sys, "story");
        sys.Check(ArraySize(rows) == 2 && StrContains(rows[0].text, "Orta") && Equals(rows[0].note, "Valentinos -20, 6th Street +10"), "ties: the Story page has them, latest first");
        this.Do("stadium_win");
        this.Look(sys);
        sys.Check(sys.GetJobBonus() == 10, "ties: a favor helps the next job");
        sys.SetFact("broken_animals", 1);
        let before = this.Texts(sys, CETiesFeature.Text());
        this.Do("rhino");
        sys.SetFact("jobbonus", 0);
        this.Look(sys);
        sys.Check(this.Texts(sys, CETiesFeature.Text()) == before && sys.GetJobBonus() == 0 && sys.GetFact("tie_rhino") > 0, "ties: a broken gang says and gives nothing");
    }

    private func TestCatchUp(sys: ref<CrimeEmpireSystem>) -> Void {
        sys.SetFact("lvl_kabuki_bd", 1);
        sys.SetPressure("valentinos", 50);
        for id in ["jotaro", "voodoo_blood", "sasquatch", "rhino", "ofrenda", "hansen"] { this.Do(id); }
        this.Look(sys);
        sys.Check(CEStanding.Get(sys, "voodoo") == -35 && CEStanding.Get(sys, "animals") == -10 && CEStanding.Get(sys, "barghest") == -20, "ties: what was done before counts in one go");
        sys.Check(this.Texts(sys, CETiesFeature.Summary()) == 1 && this.Texts(sys, CETiesFeature.Text()) == 0, "ties: with one text for all of it");
        sys.Check(sys.GetPressure("valentinos") == 50 && sys.GetJobBonus() == 0, "ties: and no favors after the fact");
        let rows = this.Rows(sys, "story");
        sys.Check(ArraySize(rows) == CETiesConfig.Shown(), "ties: the Story page keeps to the latest few");
        this.Look(sys);
        sys.Check(this.Texts(sys, CETiesFeature.Summary()) == 1, "ties: the catch-up comes once");
        this.Do("stadium_win");
        this.Look(sys);
        sys.Check(this.Texts(sys, CETiesFeature.Text()) == 1, "ties: the next thing V does gets its own text");
    }

    private func TestStart(sys: ref<CrimeEmpireSystem>) -> Void {
        this.Look(sys);
        this.Do("ofrenda");
        this.Look(sys);
        this.Do("virus");
        this.Look(sys);
        let list = CEPhone.Messages(sys);
        sys.Check(CEStanding.Get(sys, "valentinos") == 20 && CEStanding.Get(sys, "sixth") == -12, "ties: standing counts before V owns anything");
        sys.Check(ArraySize(list) == 0, "ties: but nobody texts a stranger");
        sys.Buy("kabuki_bd");
        this.Look(sys);
        this.Look(sys);
        sys.Check(this.Texts(sys, CETiesFeature.Summary()) == 1 && this.Texts(sys, CETiesFeature.Text()) == 0, "ties: one text once V is in business");
    }

    private func TestReplies(sys: ref<CrimeEmpireSystem>) -> Void {
        sys.SetFact("lvl_kabuki_bd", 1);
        this.Look(sys);
        this.Do("succession");
        this.Look(sys);
        let m = CEPhone.Find(sys, CETiesFeature.Text(), this.IndexOf("succession"));
        let money = sys.GetMoney();
        sys.Check(IsDefined(m) && m.IsWaiting() && Equals(CEPhone.Answer(sys, m.slot, 0), "") && sys.GetMoney() == money + 5000, "ties: a gift is paid when V says yes");
        sys.Check(StrLen(CEPhone.Answer(sys, m.slot, 0)) > 0 && sys.GetMoney() == money + 5000, "ties: and only once");
        this.Do("sasquatch");
        this.Look(sys);
        m = CEPhone.Find(sys, CETiesFeature.Text(), this.IndexOf("sasquatch"));
        money = sys.GetMoney();
        sys.Check(IsDefined(m) && Equals(CEPhone.Answer(sys, m.slot, 0), "") && sys.GetMoney() == money - 6000 && CEStanding.Get(sys, "animals") == -10, "ties: an apology costs, and mends some of it");
        m = CEPhone.Read(sys, m.slot);
        sys.Check(IsDefined(m) && m.answered == 1 && Equals(m.replies[0], "Make it right"), "ties: the answer stays in the thread");
        this.Do("stadium_fight");
        this.Look(sys);
        m = CEPhone.Find(sys, CETiesFeature.Text(), this.IndexOf("stadium_fight"));
        money = sys.GetMoney();
        sys.Check(IsDefined(m) && Equals(CEPhone.Answer(sys, m.slot, 1), "") && sys.GetMoney() == money && CEStanding.Get(sys, "sixth") == -20, "ties: saying no costs nothing and mends nothing");
    }

    private func TestOff(sys: ref<CrimeEmpireSystem>) -> Void {
        let s = sys.GetSettings();
        sys.SetFact("lvl_kabuki_bd", 1);
        this.Look(sys);
        s.storyTies = false;
        this.Do("ofrenda");
        this.Look(sys);
        let list = CEPhone.Messages(sys);
        let rows = this.Rows(sys, "story");
        sys.Check(CEStanding.Get(sys, "valentinos") == 0 && ArraySize(list) == 0 && ArraySize(rows) == 0, "ties: turned off, nothing counts and nothing shows");
        s.storyTies = true;
        this.Look(sys);
        sys.Check(CEStanding.Get(sys, "valentinos") == 20 && this.Texts(sys, CETiesFeature.Summary()) == 1 && this.Texts(sys, CETiesFeature.Text()) == 0, "ties: turned on again, it catches up quietly");
    }

    // ---- automated test ---------------------------------------------------------

    // Reads every source from the loaded save and changes nothing.
    @if(ModuleExists("Codeware"))
    public func AutoTest(t: ref<CrimeEmpireTest>, name: String, player: ref<PlayerPuppet>) -> Bool {
        if !Equals(name, "ties.sources.world") { return false; }
        let sys = t.Empire();
        let table = this.Table();
        let seen: array<String>;
        let missing = 0;
        let paths = 0;
        for tie in table {
            let sources = tie.Sources();
            for s in sources {
                if !ArrayContains(seen, s) {
                    ArrayPush(seen, s);
                    let there = true;
                    if CETies.IsJournal(s) {
                        there = IsDefined(CETies.Entry(sys, s));
                        paths += 1;
                        if !there { missing += 1; }
                    }
                    t.Say("INFO  tie source " + s + ": " + (there ? IntToString(CETies.State(sys, s)) : "no such entry"));
                }
            }
        }
        t.Expect(paths > 0 && missing == 0, "ties: " + IntToString(paths - missing) + " of " + IntToString(paths) + " journal paths exist");
        // The Rescue comes before anything the mod can be tested on, so its entry shows that states can be read.
        t.Expect(CETies.IsSet(sys, "quests/main_quest/prologue/q001_intro"), "ties: a finished quest reads as finished");
        t.Next();
        return true;
    }
}
