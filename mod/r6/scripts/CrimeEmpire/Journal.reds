// What V has to see to in person, as entries in the game's own journal: the defence of a
// racket, taking one back, a job V took, trouble and an errand. Each is there while it is
// on, and ends as succeeded or failed.
//
// The game shows only entries that ship in a journal file, so they are all made beforehand
// by tools/journal.py (one for each racket and kind) and added to the game's journal by
// ArchiveXL. Without ArchiveXL there are none, and this does nothing: the pins say it all
// as before. The entry has no marker of its own (a journal's marker is a fixed place in the
// file), so the pin stays the thing to drive to.
//
//   defence   on while the racket is V's and under attack. Still V's afterwards, and not trashed: succeeded.
//   retake    on while a gang holds it and it can be taken back. V's afterwards: succeeded.
//   job       succeeded when done (even with the witness dead), failed when blown or dropped.
//   trouble   on until it is settled, also when V leaves it to others. Failed when it is lost, succeeded when
//             it is not; gone without a word when it just ends (the racket lost or off, the setting at 0).
//   errand    succeeded when V went and gave an answer, or got them out of a kidnapping meanwhile,
//             which counts as much. Failed when V never came.
//
// An entry is never tracked for V: what V follows is V's own choice.

module CrimeEmpire

public abstract class CEJournal {
    public static func Folder() -> String { return "quests/minor_quest/"; }

    public static func Path(key: String) -> String { return CEJournal.Folder() + "ce_" + key; }

    // 0 undefined, 1 inactive, 2 active, 3 succeeded, 4 failed; -1 when the entry is not in the game.
    public static func State(sys: ref<CrimeEmpireSystem>, key: String) -> Int32 {
        let journal = GameInstance.GetJournalManager(sys.GetGameInstance());
        let entry = journal.GetEntryByString(CEJournal.Path(key), "gameJournalQuest");
        return IsDefined(entry) ? EnumInt(journal.GetEntryState(entry)) : -1;
    }

    // ArchiveXL has put our entries in the journal.
    public static func IsThere(sys: ref<CrimeEmpireSystem>) -> Bool { return CEJournal.State(sys, "errand") >= 0; }

    private static func Set(sys: ref<CrimeEmpireSystem>, key: String, state: gameJournalEntryState, tell: Bool) -> Void {
        let journal = GameInstance.GetJournalManager(sys.GetGameInstance());
        let path = CEJournal.Path(key);
        let quiet = JournalNotifyOption.DoNotNotify;
        if Equals(state, gameJournalEntryState.Active) {
            journal.ChangeEntryState(path, "gameJournalQuest", state, tell ? JournalNotifyOption.Notify : quiet);
            journal.ChangeEntryState(path + "/description", "gameJournalQuestDescription", state, quiet);
            journal.ChangeEntryState(path + "/main", "gameJournalQuestPhase", state, quiet);
            journal.ChangeEntryState(path + "/main/go", "gameJournalQuestObjective", state, quiet);
        } else {
            journal.ChangeEntryState(path + "/main/go", "gameJournalQuestObjective", state, quiet);
            journal.ChangeEntryState(path + "/main", "gameJournalQuestPhase", state, quiet);
            journal.ChangeEntryState(path + "/description", "gameJournalQuestDescription", Equals(state, gameJournalEntryState.Inactive) ? state : gameJournalEntryState.Active, quiet);
            journal.ChangeEntryState(path, "gameJournalQuest", state, tell ? JournalNotifyOption.Notify : quiet);
        }
    }

    // The same entry serves every time it happens: one that has ended is put back first.
    public static func Open(sys: ref<CrimeEmpireSystem>, key: String) -> Void {
        let state = CEJournal.State(sys, key);
        if state < 0 || state == 2 { return; }
        if state > 2 { CEJournal.Set(sys, key, gameJournalEntryState.Inactive, false); }
        CEJournal.Set(sys, key, gameJournalEntryState.Active, true);
        sys.Debug("journal: " + key + " is on");
    }

    public static func Close(sys: ref<CrimeEmpireSystem>, key: String, won: Bool) -> Void {
        if CEJournal.State(sys, key) != 2 { return; }
        CEJournal.Set(sys, key, won ? gameJournalEntryState.Succeeded : gameJournalEntryState.Failed, !sys.IsSomebodyElse());
        sys.Debug("journal: " + key + (won ? " succeeded" : " failed"));
    }

    // Off the journal without a word: the setting went off, or the racket did.
    public static func Drop(sys: ref<CrimeEmpireSystem>, key: String) -> Void {
        if CEJournal.State(sys, key) == 2 { CEJournal.Set(sys, key, gameJournalEntryState.Inactive, false); }
    }

    // How one of the three that are not a racket's ended, for the next look: 1 won, 2 lost.
    public static func Say(sys: ref<CrimeEmpireSystem>, what: String, won: Bool) -> Void {
        sys.SetFact("jr_" + what, won ? 1 : 2);
    }

    // The entry for what is on now, "" for nothing.
    public static func JobKey(sys: ref<CrimeEmpireSystem>) -> String {
        let job = sys.GetMyJob();
        return sys.HasMyJob() && IsDefined(job) && job.kind >= 0 && job.kind <= 3 ? "job_" + IntToString(job.kind) : "";
    }

    public static func TroubleKey(sys: ref<CrimeEmpireSystem>) -> String {
        let kind = CETrouble.Kind(sys);
        if kind == 0 || CETrouble.IsMoot(sys) || !CETrouble.HasSpot(sys) { return ""; }
        // A rescue starts with V's reply. The rest is on until it is settled, also by the guards.
        return kind != 3 || CETrouble.IsTakenOn(sys) ? "trouble_" + IntToString(kind) : "";
    }

    public static func ErrandKey(sys: ref<CrimeEmpireSystem>) -> String {
        // Until V has given an answer there, not only until V arrives.
        return IsDefined(CEErrands.Who(sys)) && sys.GetFact("err_step") >= 2 && sys.GetFact("err_set") > 0 ? "errand" : "";
    }
}

public class CEJournalFeature extends CEFeature {
    private let m_wait: Float;
    private let m_job: String;       // the entry that is on for each of the three, as last seen
    private let m_trouble: String;
    private let m_errand: String;
    private let m_seen: Bool;        // looked once since the save was loaded

    public func Owner() -> Int32 { return 20; }

    public func FactKeys(sys: ref<CrimeEmpireSystem>) -> array<String> { return ["jr_job", "jr_trouble", "jr_errand"]; }

    public func WorldTick(world: ref<CrimeEmpireWorld>, sys: ref<CrimeEmpireSystem>, player: ref<PlayerPuppet>, dt: Float) -> Void {
        this.m_wait += dt;
        if this.m_wait < 1.0 { return; }
        this.m_wait = 0.0;
        this.Look(sys);
    }

    // Compares the journal with what is on. Anything the journal has active that is not on
    // any more has ended; that is also how an entry left active in a save is closed.
    public func Look(sys: ref<CrimeEmpireSystem>) -> Void {
        // While somebody else is played it waits until V is back.
        if !sys.IsQuiet() && !sys.IsSomebodyElse() && CEJournal.IsThere(sys) { this.Sync(sys); }
    }

    // A light attack nobody stopped: the racket is still V's, but it was not defended.
    public func Heard(sys: ref<CrimeEmpireSystem>, event: String, id: String, amount: Int32) -> Void {
        if Equals(event, "trashed") && !sys.IsQuiet() { CEJournal.Close(sys, "defend_" + id, false); }
    }

    private func Sync(sys: ref<CrimeEmpireSystem>) -> Void {
        let on = sys.GetSettings().journalEntries;
        for b in sys.AllBusinesses() {
            let mine = sys.IsOwned(b.id);
            this.Keep(sys, "defend_" + b.id, on && mine && sys.IsUnderSiege(b.id), mine, sys.IsInPlay(b.id));
            this.Keep(sys, "retake_" + b.id, on && sys.IsHeld(b.id) && sys.IsRetaking(b.id), mine, sys.IsInPlay(b.id));
        }
        this.m_job = this.One(sys, "job", this.m_job, on ? CEJournal.JobKey(sys) : "", false);
        this.m_trouble = this.One(sys, "trouble", this.m_trouble, on ? CEJournal.TroubleKey(sys) : "", true);
        this.m_errand = this.One(sys, "errand", this.m_errand, on ? CEJournal.ErrandKey(sys) : "", false);
        this.m_seen = true;
    }

    private func Keep(sys: ref<CrimeEmpireSystem>, key: String, going: Bool, won: Bool, real: Bool) -> Void {
        if going { CEJournal.Open(sys, key); }
        else if !real || !sys.GetSettings().journalEntries { CEJournal.Drop(sys, key); }
        else { CEJournal.Close(sys, key, won); }
    }

    // One of the three with a verdict of its own. Without one it has failed, or with `quietly` is taken off without a word.
    private func One(sys: ref<CrimeEmpireSystem>, what: String, was: String, now: String, quietly: Bool) -> String {
        if !this.m_seen && Equals(was, "") {
            // A save loaded with one active: whichever of its entries the journal has on.
            for key in this.Keys(what) { if CEJournal.State(sys, key) == 2 { was = key; } }
        }
        if !Equals(was, now) && StrLen(was) > 0 {
            let said = sys.GetFact("jr_" + what);
            if !sys.GetSettings().journalEntries || (quietly && said == 0) { CEJournal.Drop(sys, was); }
            else { CEJournal.Close(sys, was, said == 1); }
        }
        if !Equals(was, now) { sys.SetFact("jr_" + what, 0); }
        if StrLen(now) > 0 { CEJournal.Open(sys, now); }
        return now;
    }

    private func Keys(what: String) -> array<String> {
        if Equals(what, "job") { return ["job_0", "job_1", "job_2", "job_3"]; }
        if Equals(what, "trouble") { return ["trouble_1", "trouble_2", "trouble_3", "trouble_4"]; }
        return ["errand"];
    }

    public func Tests() -> array<ref<CETest>> {
        return [
            CETest.Of("journal.keys.rules", ""),
            CETest.Of("journal.entries.world", "")
        ];
    }

    // In the game, with ArchiveXL: the entries are there, go on, end both ways and serve again.
    @if(ModuleExists("Codeware"))
    public func AutoTest(t: ref<CrimeEmpireTest>, name: String, player: ref<PlayerPuppet>) -> Bool {
        if !Equals(name, "journal.entries.world") { return false; }
        let sys = t.Empire();
        let id = "heywood_chop";
        let key = "defend_" + id;
        if t.Phase() > 0 && t.Time() < 1.5 { return true; }
        switch t.Phase() {
            case 0:
                if !CEJournal.IsThere(sys) {
                    t.Say("INFO  journal: the entries are not in the game's journal (no ArchiveXL, or not our archive)");
                    t.Expect(false, "journal: its entries are in the game's journal");
                    t.Next();
                    return true;
                }
                let missing = "";
                for b in sys.AllBusinesses() {
                    if CEJournal.State(sys, "defend_" + b.id) < 0 || CEJournal.State(sys, "retake_" + b.id) < 0 { missing += " " + b.id; }
                }
                for other in ["job_0", "job_1", "job_2", "job_3", "trouble_1", "trouble_2", "trouble_3", "trouble_4", "errand"] {
                    if CEJournal.State(sys, other) < 0 { missing += " " + other; }
                }
                t.Expect(Equals(missing, ""), "journal: an entry for every racket and kind" + missing);
                sys.GetSettings().journalEntries = true;
                sys.TestOwn(id);
                sys.SetFact("siege_" + id, 1);
                this.Sync(sys);
                t.Enter(1);
                break;
            case 1:
                t.Expect(CEJournal.State(sys, key) == 2, "journal: an attack on a racket of V's is an active entry (state " + IntToString(CEJournal.State(sys, key)) + ")");
                sys.SetFact("siege_" + id, 0);
                this.Sync(sys);
                t.Enter(2);
                break;
            case 2:
                t.Expect(CEJournal.State(sys, key) == 3, "journal: still V's when it is over, it has succeeded (state " + IntToString(CEJournal.State(sys, key)) + ")");
                sys.SetFact("siege_" + id, 1);
                this.Sync(sys);
                t.Enter(3);
                break;
            case 3:
                t.Expect(CEJournal.State(sys, key) == 2, "journal: attacked again, the same entry is on again (state " + IntToString(CEJournal.State(sys, key)) + ")");
                sys.SetFact("siege_" + id, 0);
                sys.SetFact("held_" + id, 1);
                this.Sync(sys);
                t.Enter(4);
                break;
            case 4:
                t.Expect(CEJournal.State(sys, key) == 4, "journal: lost to them, it has failed (state " + IntToString(CEJournal.State(sys, key)) + ")");
                sys.SetFact("retake_" + id, 1);
                this.Sync(sys);
                t.Enter(5);
                break;
            case 5:
                t.Expect(CEJournal.State(sys, "retake_" + id) == 2, "journal: and taking it back is an entry of its own");
                sys.GetSettings().journalEntries = false;
                this.Sync(sys);
                t.Enter(6);
                break;
            case 6:
                t.Expect(CEJournal.State(sys, "retake_" + id) == 1, "journal: with the setting off it is gone from the journal, neither won nor lost");
                sys.GetSettings().journalEntries = true;
                sys.SetFact("retake_" + id, 0);
                sys.TestOwn(id);
                sys.SetFact("siege_" + id, 1);
                this.Sync(sys);
                t.Enter(7);
                break;
            case 7:
                t.Expect(CEJournal.State(sys, key) == 2, "journal: V's again and attacked again, it is on (state " + IntToString(CEJournal.State(sys, key)) + ")");
                sys.SetFact("siege_" + id, 0);
                this.Heard(sys, "trashed", id, 0);
                t.Enter(8);
                break;
            default:
                t.Expect(CEJournal.State(sys, key) == 4, "journal: trashed by a few hotheads, it has failed though the racket is V's (state " + IntToString(CEJournal.State(sys, key)) + ")");
                sys.TestOwn(id);
                t.Next();
        }
        return true;
    }

    public func SelfTest(sys: ref<CrimeEmpireSystem>, name: String) -> Void {
        if Equals(name, "journal.keys.rules") {
            sys.Check(Equals(CEJournal.Path("defend_kabuki_bd"), "quests/minor_quest/ce_defend_kabuki_bd"), "journal: an entry is found by the name tools/journal.py gave it");
            sys.Check(Equals(CEJournal.JobKey(sys), "") && Equals(CEJournal.TroubleKey(sys), "") && Equals(CEJournal.ErrandKey(sys), ""), "journal: with nothing on there is no entry");
            CEJournal.Say(sys, "job", true);
            sys.Check(sys.GetFact("jr_job") == 1, "journal: a job done is remembered as won");
            CEJournal.Say(sys, "job", false);
            sys.Check(sys.GetFact("jr_job") == 2, "journal: one blown as lost");
            sys.SetFact("jr_job", 0);

            sys.SetFact("lvl_kabuki_bd", 1);
            sys.SetFact("posset_kabuki_bd", 1);
            CETrouble.Stage(sys, 1, "kabuki_bd");
            CETrouble.Reply(sys, 2);
            sys.Check(!sys.HasFightLocation("trouble") && Equals(CEJournal.TroubleKey(sys), "trouble_1"), "journal: trouble left to the guards is on until they have settled it");
            sys.TestForce(1);
            CETrouble.Dice(sys);
            sys.Check(Equals(CEJournal.TroubleKey(sys), "") && sys.GetFact("jr_trouble") == 2, "journal: they failed, and so has the entry");
            sys.TestForce(2);
            CETrouble.Stage(sys, 1, "kabuki_bd");
            CETrouble.Dice(sys);
            sys.Check(sys.GetFact("jr_trouble") == 1, "journal: they held, and it is won");
            sys.SetFact("jr_trouble", 0);
            CETrouble.Stage(sys, 1, "kabuki_bd");
            sys.SetFact("held_kabuki_bd", 1);
            let moot = CEJournal.TroubleKey(sys);
            CETrouble.Clear(sys);
            sys.Check(Equals(moot, "") && sys.GetFact("jr_trouble") == 0, "journal: with the racket lost it is over, neither won nor lost");

            sys.SetFact("crew_brick", 1);
            sys.SetFact("err_who", 1);
            sys.SetFact("err_step", 2);
            sys.SetFact("err_set", 1);
            let going = CEJournal.ErrandKey(sys);
            sys.SetFact("err_step", 3);
            sys.Check(Equals(going, "errand") && Equals(CEJournal.ErrandKey(sys), "errand"), "journal: an errand is on until V has answered there");
            CEErrands.Clear(sys);
            sys.Check(Equals(CEJournal.ErrandKey(sys), ""), "journal: and then it is over");
            sys.SetFact("err_who", 1);
            sys.SetFact("err_step", 2);
            sys.SetFact("err_set", 1);
            sys.SetFact("jr_errand", 0);
            sys.Emit("rescued", "brick", 0);
            sys.Check(Equals(CEJournal.ErrandKey(sys), "") && sys.GetFact("jr_errand") == 1, "journal: getting them out of a gang's hands settles their errand as won");
        }
    }
}
