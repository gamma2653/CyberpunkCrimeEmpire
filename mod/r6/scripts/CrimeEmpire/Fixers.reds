// Crime Empire: the city's fixers and what they make of V's empire. Working for them
// and leaving their district in peace pleases them; war on their streets does not.
// A fixer who has had enough stops paying for gigs, and with the last setting stops
// answering V's calls, which holds up the part of the main story that runs through one.
// Nothing of the game's own is written: the lock is only what this file refuses.
// See "The fixers" in docs/GUIDE.md.

module CrimeEmpire

// What a falling out can cost V. In the order of the setting.
enum CEFixerMode {
    Off = 0,
    Payout = 1,
    Gigs = 2,
    Story = 3
}

// Tuning.
public abstract class CEFixersConfig {
    public static func Limit() -> Int32 { return 100; }
    public static func WarnAt() -> Int32 { return -30; }
    public static func ShutAt() -> Int32 { return -50; }
    public static func OpenAt() -> Int32 { return -20; }      // shut out, V is back in from here
    public static func FriendlyAt() -> Int32 { return 30; }
    public static func PayMin() -> Int32 { return 50; }       // percent of a gig's pay
    public static func PayMax() -> Int32 { return 150; }
    public static func ColleagueShare() -> Int32 { return 10; }   // percent on top, for running half the district
    public static func ColleagueGain() -> Int32 { return 20; }
    public static func Gig() -> Int32 { return 6; }
    public static func FreeGig() -> Int32 { return 15; }      // one done while shut out, so for nothing
    public static func Takeover() -> Int32 { return 6; }      // each racket taken in their district
    public static func AmendsBase() -> Int32 { return 4000; }
    public static func AmendsPerPoint() -> Int32 { return 120; }
    public static func AmendsGain() -> Int32 { return 30; }
    public static func AmendsWait() -> Int32 { return 3; }
    public static func LendDays() -> Int32 { return 2; }
    public static func LendGain() -> Int32 { return 25; }
    public static func EaseDays() -> Int32 { return 5; }
    public static func EaseGain() -> Int32 { return 6; }      // each quiet day
    public static func EaseBroken() -> Int32 { return 10; }
    public static func AnswerDays() -> Int32 { return 3; }
    // Padre, who keeps the peace
    public static func BrokerWait() -> Int32 { return 10; }
    public static func BrokerPressure() -> Int32 { return 40; }
    public static func BrokerCost() -> Int32 { return 5000; }
    public static func BrokerAnger() -> Int32 { return 40; }  // pressure of the gang he offers to talk to
    public static func BalanceDistricts() -> Int32 { return 3; }  // V controls this many: too much for one hand
    public static func BalanceWait() -> Int32 { return 14; }
    public static func BalanceCost() -> Int32 { return 10000; }
    public static func BalanceLoss() -> Int32 { return 25; }
    public static func BalancePressure() -> Int32 { return 12; }
}

public class CEFixer extends IScriptable {
    public let id: String;
    public let name: String;
    public let call: String;                 // the part of their name every objective has
    public let contact: String;              // in the game's phone
    public let area: String;                 // for a sentence
    public let districts: array<String>;     // the mod's names
    public let gangs: array<String>;         // on their streets
    public let gigs: array<String>;          // how the game's reward names start
    public let warn: String;
    public let peer: String;             // once V runs half of their area
    public let shut: String;
    public let back: String;

    public static func Make(id: String, name: String, call: String, contact: String, area: String) -> ref<CEFixer> {
        let f = new CEFixer();
        f.id = id;
        f.name = name;
        f.call = call;
        f.contact = contact;
        f.area = area;
        return f;
    }
    public func In(district: String) -> ref<CEFixer> { ArrayPush(this.districts, district); return this; }
    public func With(gang: String) -> ref<CEFixer> { ArrayPush(this.gangs, gang); return this; }
    public func Pays(prefix: String) -> ref<CEFixer> { ArrayPush(this.gigs, prefix); return this; }
    public func Says(warn: String, shut: String, back: String, peer: String) -> ref<CEFixer> {
        this.warn = warn;
        this.shut = shut;
        this.back = back;
        this.peer = peer;
        return this;
    }
}

// Facts: fx_<id> the standing; fx_shut_<id> 1 warned, 2 shut out; fx_warned_<id> the
// day of the warning + 1; fx_own_<id> rackets V had in their district at the last look
// + 1; fx_col_<id> 1 once treated as a colleague; fx_paid_<id> the day of the last
// payment + 1; fx_ease_<id> the last day V promised to stay quiet + 1.
public abstract class CEFixers {
    // Append only: texts in the inbox store the index.
    public static func Table() -> array<ref<CEFixer>> {
        let list: array<ref<CEFixer>>;
        ArrayPush(list, CEFixer.Make("regina", "Regina Jones", "Regina", "regina_jones", "Watson").In("Watson").With("tyger").With("maelstrom").With("mox").With("scavengers").Pays("sts_wat_")
            .Says("V, my inbox is wall-to-wall flatlines from Watson, and your name's on half of them. Slow down, or I find another merc.",
                "I warned you. I'm not handing gigs to a merc who's burning my district down. Fix it, then we talk.",
                "Watson's sleeping again, more or less. All right, V. You're back on my list. Don't go gonk on me.",
                "Half of Watson answers to you now. I used to file you under 'merc'. I'm moving you to 'colleague'. It pays better."));
        ArrayPush(list, CEFixer.Make("wakako", "Wakako Okada", "Wakako", "wakako_okada", "Westbrook").In("Westbrook").With("tyger").Pays("sts_wbr_")
            .Says("You are becoming bad for biz. My friends among the Claws ask about you, and I am running out of polite answers.",
                "I have run out of polite answers. No gigs and no eddies, until you have mended this.",
                "Patience is a virtue, and an apology is another. You may come to me for gigs again.",
                "Half of Westbrook answers to you now. I have buried husbands who managed less. You will be paid as a colleague."));
        ArrayPush(list, CEFixer.Make("padre", "Padre", "Padre", "sebastian_padre_perez", "Heywood").In("Heywood").With("valentinos").Pays("sts_hey_")
            .Says("I bury people from every side, mijo. A quarrel I can bless. A Heywood that falls apart, I cannot. Think about it.",
                "Heywood needs peace more than it needs you, mijo. I will pray for you, but there will be no gigs. Not like this.",
                "The barrio is quiet, and they tell me I have you to thank. My door is open, mijo.",
                "Half of Heywood answers to you now, mijo. The barrio does not kneel to mercs, so you are something else. My gigs will pay accordingly."));
        ArrayPush(list, CEFixer.Make("capitan", "El Capitan", "Capitan", "muamar_el_capitan_reyes", "Santo Domingo").In("Santo Domingo").With("sixth").Pays("sts_std_")
            .Says("Hey, V. Santo Domingo's a working district. Hard to clock in with you flatlining the scenery. Chill, yeah?",
                "That's it, V. My people can't get to work, so no gigs for you either. Make it right and hit my holo.",
                "Factories are running, nobody's shooting. See? Easy. Swing by, I got gigs, I got eddies.",
                "Half of Santo Domingo clocks in for you now. That makes you management, V. Management rate on my gigs from here on."));
        ArrayPush(list, CEFixer.Make("hands", "Mr. Hands", "Hands", "mr_hands", "Pacifica and Dogtown").In("Pacifica").In("Dogtown").With("voodoo").With("animals").With("barghest").With("scrappers").Pays("sts_pac_").Pays("sts_ep1_")
            .Says("Pacifica runs on a balance most people never see. You are leaning on it. I would like you to stop.",
                "I deal in certainty, and you have stopped providing it. There will be no more gigs. The remedy is in your hands, not mine.",
                "The balance is restored, and I do not hold grudges. They are bad for biz. We may resume.",
                "Half of Pacifica and Dogtown answers to you now. I do not hire my peers, V. I retain them. The rate reflects it."));
        ArrayPush(list, CEFixer.Make("dino", "Dino Dinovic", "Dino", "dino_dinovic", "City Center").In("City Center").Pays("sts_cct_")
            .Says("Love the energy, V, but my corpo clients downtown don't. Turn it down before some suit asks me to pick a side.",
                "They asked. I picked. No gigs downtown for you till the corpos quit blowing up my holo.",
                "Holo stopped ringing. You did that? Preem. Then we're good, choom. Let's make some noise, the paid kind.",
                "Half of City Center answers to you now. You're a headliner, V. Headliners get the bigger cut."));
        ArrayPush(list, CEFixer.Make("dakota", "Dakota Smith", "Dakota", "dakota_smith", "the Badlands").In("Badlands").With("wraiths").With("aldecaldos").Pays("sts_bls_")
            .Says("City wars drift out here with the dust, V. My people breathe it too. Mind which way you kick it.",
                "I look after clans out here. Right now you're a danger to them. No gigs until that has changed.",
                "The wind has turned, and so have you. The Badlands have work for you again.",
                "Half the Badlands rides on your word now. Out here that makes you family or a problem. I'm paying you like family."));
        return list;
    }

    public static func Mode(sys: ref<CrimeEmpireSystem>) -> Int32 {
        let s = sys.GetSettings();
        return EnumInt(s.fixerMode);
    }

    public static func Get(sys: ref<CrimeEmpireSystem>, id: String) -> Int32 { return sys.GetFact("fx_" + id); }

    public static func Move(sys: ref<CrimeEmpireSystem>, id: String, delta: Int32) -> Void {
        sys.SetFact("fx_" + id, Clamp(CEFixers.Get(sys, id) + delta, -CEFixersConfig.Limit(), CEFixersConfig.Limit()));
    }

    // Shut out, and the setting makes something of it. Turned down, the door is open at once.
    public static func IsShut(sys: ref<CrimeEmpireSystem>, id: String) -> Bool {
        return CEFixers.Mode(sys) >= 2 && sys.GetFact("fx_shut_" + id) >= 2;
    }

    public static func Owned(sys: ref<CrimeEmpireSystem>, f: ref<CEFixer>) -> Int32 {
        let n = 0;
        for d in f.districts { n += sys.DistrictOwned(d); }
        return n;
    }

    // Half of the rackets in their district or more: one of their own kind.
    public static func RunsHalf(sys: ref<CrimeEmpireSystem>, f: ref<CEFixer>) -> Bool {
        let total = 0;
        for d in f.districts { total += sys.DistrictTotal(d); }
        return total > 0 && CEFixers.Owned(sys, f) * 2 >= total;
    }

    public static func IsColleague(sys: ref<CrimeEmpireSystem>, f: ref<CEFixer>) -> Bool {
        return CEFixers.RunsHalf(sys, f) && CEFixers.Get(sys, f.id) >= 0;
    }

    // Percent of the usual pay for a gig of theirs; 0 when they pay nothing.
    public static func PayOf(sys: ref<CrimeEmpireSystem>, f: ref<CEFixer>) -> Int32 {
        if CEFixers.Mode(sys) == 0 { return 100; }
        if CEFixers.IsShut(sys, f.id) { return 0; }
        let pay = 100 + CEFixers.Get(sys, f.id) / 2;
        if CEFixers.IsColleague(sys, f) { pay += CEFixersConfig.ColleagueShare(); }
        return Clamp(pay, CEFixersConfig.PayMin(), CEFixersConfig.PayMax());
    }

    // Whose gig a reward is for, by its record's name ("sts_wat_kab_07_completion reward").
    public static func OfReward(name: String) -> ref<CEFixer> {
        let low = StrLower(name);
        let list = CEFixers.Table();
        for f in list {
            for prefix in f.gigs {
                if StrBeginsWith(low, prefix) { return f; }
            }
        }
        return null;
    }

    public static func AmendsCost(sys: ref<CrimeEmpireSystem>, id: String) -> Int32 {
        return sys.Price(CEFixersConfig.AmendsBase() + CEFixersConfig.AmendsPerPoint() * Max(-CEFixers.Get(sys, id), 0));
    }

    // The one place a gig's pay changes. multiplier: as the game gave it, 0 for none.
    public static func Pay(sys: ref<CrimeEmpireSystem>, rewardID: TweakDBID, multiplier: Float) -> Float {
        if !IsDefined(sys) || !sys.InSession() || CEFixers.Mode(sys) == 0 { return multiplier; }
        let record = TweakDBInterface.GetRewardBaseRecord(rewardID);
        if !IsDefined(record) { return multiplier; }
        let name = record.Name();
        let f = CEFixers.OfReward(name);
        if !IsDefined(f) || !CEStanding.Started(sys) { return multiplier; }
        let pay = CEFixers.PayOf(sys, f);
        let feature = sys.FindFeature(11) as CEFixersFeature;
        if IsDefined(feature) { feature.GigDone(sys, f, name); }
        if pay == 100 { return multiplier; }
        // 0 would mean "no change" to the game, so nothing at all is a very small part of it.
        return (multiplier > 0.0 ? multiplier : 1.0) * (pay > 0 ? Cast<Float>(pay) / 100.0 : 0.000001);
    }

    // ---- V's calls -----------------------------------------------------------

    // The steps of the main story that begin with V calling a fixer. Nothing has
    // happened yet when they come up, and they wait for as long as V takes.
    public static func StorySteps() -> array<String> {
        return [
            "hands|q110_01_voodooboys/01_fixer/01_call_fixer|the Voodoo Boys' story",
            "wakako|q112_01_old_friend/00_secret_meeting/00d_wait_takemura|Takemura's story",
            "wakako|q112_01_old_friend/00_secret_meeting/00e_call_wakako_back|Takemura's story"
        ];
    }

    // The part of the main story that waits for V to call them now; "" for none.
    public static func Waiting(sys: ref<CrimeEmpireSystem>, id: String) -> String {
        let feature = sys.FindFeature(11) as CEFixersFeature;
        let steps = CEFixers.StorySteps();
        for step in steps {
            let parts = StrSplit(step, "|");
            if Equals(parts[0], id) && feature.IsActive(sys, parts[1]) { return parts[2]; }
        }
        return "";
    }

    // What else V has open that asks for a word with them, "" for nothing. Never refused:
    // whatever has begun can be finished. The step's own name is looked at too, for
    // languages that write the fixers' names another way.
    public static func AskedFor(sys: ref<CrimeEmpireSystem>, f: ref<CEFixer>) -> String {
        let journal = GameInstance.GetJournalManager(sys.GetGameInstance());
        let context: JournalRequestContext;
        context.stateFilter.active = true;
        let quests: array<wref<JournalEntry>>;
        journal.GetQuests(context, quests);
        for q in quests {
            let phases: array<wref<JournalEntry>>;
            journal.GetChildren(q, context.stateFilter, phases);
            for p in phases {
                let steps: array<wref<JournalEntry>>;
                journal.GetChildren(p, context.stateFilter, steps);
                for s in steps {
                    let step = s as JournalQuestObjective;
                    if IsDefined(step) {
                        let id = StrLower(step.GetId());
                        if StrContains(GetLocalizedText(step.GetDescription()), f.call) || StrContains(id, StrLower(f.call)) || StrContains(id, "fixer") { return q.GetId() + "/" + p.GetId() + "/" + step.GetId(); }
                    }
                }
            }
        }
        return "";
    }

    // V is calling this contact: the fixer who won't pick up, or null.
    public static func Refuses(sys: ref<CrimeEmpireSystem>, contact: String) -> ref<CEFixer> {
        if !IsDefined(sys) || !sys.InSession() { return null; }
        let list = CEFixers.Table();
        for f in list {
            if Equals(f.contact, contact) && CEFixers.IsShut(sys, f.id) {
                if StrLen(CEFixers.Waiting(sys, f.id)) > 0 { return CEFixers.Mode(sys) >= 3 ? f : null; }
                return sys.IsQuiet() || StrLen(CEFixers.AskedFor(sys, f)) == 0 ? f : null;
            }
        }
        return null;
    }
}

@wrapMethod(RPGManager)
public final static func GiveReward(gi: GameInstance, rewardID: TweakDBID, amount: Int32, opt target: StatsObjectID, opt moneyMultiplier: Float) -> Void {
    wrappedMethod(gi, rewardID, amount, target, CEFixers.Pay(CrimeEmpireSystem.GetInstance(gi), rewardID, moneyMultiplier));
}

@wrapMethod(NewHudPhoneGameController)
public final func CallSelectedContact(contactData: wref<ContactData>) -> Void {
    let sys = CrimeEmpireSystem.GetInstance(GetGameInstance());
    let f = IsDefined(contactData) ? CEFixers.Refuses(sys, contactData.contactId) : null;
    if IsDefined(f) {
        sys.Notify(f.name + " won't pick up. Make amends first: Endersité, People > Fixers.");
        return;
    }
    wrappedMethod(contactData);
}

public class CEFixersFeature extends CEFeature {
    private let m_table: array<ref<CEFixer>>;
    private let m_testing: Bool;         // self-test: count what happens although it is quiet
    private let m_active: String;        // self-test: the journal step that is open
    private let m_lastGig: String;
    private let m_lastGigAt: Float;
    private let m_phone: wref<NewHudPhoneGameController>;
    private let m_money: Int32;          // world test

    public static func Warning() -> Int32 { return 1100; }     // a = index in the table
    public static func Shut() -> Int32 { return 1101; }
    public static func Open() -> Int32 { return 1102; }
    public static func Colleague() -> Int32 { return 1103; }
    public static func Broker() -> Int32 { return 1104; }      // a = the gang's index, b = its cost
    public static func Balance() -> Int32 { return 1105; }

    public func Owner() -> Int32 { return 11; }

    public static func WarningOf(id: String) -> String {
        let table = CEFixers.Table();
        for f in table { if Equals(f.id, id) { return f.warn; } }
        return "";
    }

    public func Table() -> array<ref<CEFixer>> {
        if ArraySize(this.m_table) == 0 { this.m_table = CEFixers.Table(); }
        return this.m_table;
    }

    public func Find(id: String) -> ref<CEFixer> {
        let table = this.Table();
        for f in table { if Equals(f.id, id) { return f; } }
        return null;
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

    public func FactKeys(sys: ref<CrimeEmpireSystem>) -> array<String> {
        let keys: array<String> = ["fx_broker", "fx_balance"];
        let table = this.Table();
        for f in table {
            for part in ["fx_", "fx_shut_", "fx_warned_", "fx_own_", "fx_col_", "fx_paid_", "fx_ease_"] { ArrayPush(keys, part + f.id); }
        }
        return keys;
    }

    // The one way to the game's journal. The self-test never gets past it.
    public func IsActive(sys: ref<CrimeEmpireSystem>, path: String) -> Bool {
        if sys.IsQuiet() { return Equals(this.m_active, path); }
        return CETies.NamedState(sys, path) == EnumInt(gameJournalEntryState.Active);
    }

    // Counting: only while V has an empire and the setting is on.
    private func Counts(sys: ref<CrimeEmpireSystem>) -> Bool {
        return (!sys.IsQuiet() || this.m_testing) && CEFixers.Mode(sys) > 0 && CEStanding.Started(sys);
    }

    // ---- what they hear --------------------------------------------------------

    // Something in the open. big: it shakes the district, rather than being one more
    // blow between gangs. Padre minds the first twice as much and the second half.
    private func Upset(sys: ref<CrimeEmpireSystem>, f: ref<CEFixer>, amount: Int32, big: Bool) -> Void {
        if Equals(f.id, "padre") { amount = big ? amount * 2 : amount / 2; }
        CEFixers.Move(sys, f.id, -amount);
        if sys.GetFact("fx_ease_" + f.id) > 0 {
            sys.SetFact("fx_ease_" + f.id, 0);
            CEFixers.Move(sys, f.id, -CEFixersConfig.EaseBroken());
            sys.Notify("So much for keeping it quiet in " + f.area + ". " + f.name + " noticed.");
        }
    }

    private func Gang(sys: ref<CrimeEmpireSystem>, gang: String, amount: Int32, big: Bool) -> Void {
        let table = this.Table();
        for f in table {
            if ArrayContains(f.gangs, gang) {
                if amount > 0 { this.Upset(sys, f, amount, big); } else { CEFixers.Move(sys, f.id, -amount); }
            }
        }
    }

    public func Heard(sys: ref<CrimeEmpireSystem>, event: String, id: String, amount: Int32) -> Void {
        if !this.Counts(sys) { return; }
        if Equals(event, "strike") { this.Gang(sys, id, 4, false); }
        else if Equals(event, "stash_hit") { this.Gang(sys, id, 4, false); }
        else if Equals(event, "truce_broken") { this.Gang(sys, id, 6, true); }
        else if Equals(event, "storm") { this.Gang(sys, id, 10, true); }
        else if Equals(event, "broken") { this.Gang(sys, id, 15, true); }
        else if Equals(event, "tribute") { this.Gang(sys, id, -3, false); }
        else if Equals(event, "blood_money") { this.Gang(sys, id, -4, false); }
        else if (Equals(event, "truce") || Equals(event, "boss_truce")) && amount == 1 { this.Gang(sys, id, -5, false); }
        else if Equals(event, "war_backed") { this.Gang(sys, id, 5, true); }
        else if Equals(event, "raid") || Equals(event, "trashed") || Equals(event, "lost") {
            let b = sys.FindBusiness(id);
            let table = this.Table();
            for f in table {
                // Not V's doing, so it breaks no promise.
                if IsDefined(b) && ArrayContains(f.districts, b.district) { CEFixers.Move(sys, f.id, Equals(f.id, "padre") ? -4 : -2); }
            }
        }
    }

    // A gig of theirs was paid out. Several rewards can belong to one gig.
    public func GigDone(sys: ref<CrimeEmpireSystem>, f: ref<CEFixer>, name: String) -> Void {
        if !this.Counts(sys) || !StrContains(name, "_completion") { return; }
        let now = EngineTime.ToFloat(GameInstance.GetSimTime(sys.GetGameInstance()));
        let gig = StrBeforeFirst(name, "_completion");
        if Equals(gig, this.m_lastGig) && now - this.m_lastGigAt < 60.0 { return; }
        this.m_lastGig = gig;
        this.m_lastGigAt = now;
        let nothing = CEFixers.IsShut(sys, f.id);
        CEFixers.Move(sys, f.id, nothing ? CEFixersConfig.FreeGig() : CEFixersConfig.Gig());
        if nothing { sys.Notify("No pay from " + f.name + ", but work done for nothing does not go unseen."); }
        this.Look(sys, f, sys.GetDay());
    }

    // ---- a day ------------------------------------------------------------------

    public func RunDay(sys: ref<CrimeEmpireSystem>, day: Int32) -> Void {
        if !this.Counts(sys) { return; }
        let table = this.Table();
        for f in table {
            this.Turf(sys, f);
            this.Ease(sys, f, day);
            this.Drift(sys, f, day);
            this.Look(sys, f, day);
        }
        this.Peacekeeper(sys, day);
    }

    // What V took over since yesterday. Past half of the district V is no longer
    // somebody who upsets it, but somebody who runs it.
    private func Turf(sys: ref<CrimeEmpireSystem>, f: ref<CEFixer>) -> Void {
        let owned = CEFixers.Owned(sys, f);
        let before = sys.GetFact("fx_own_" + f.id) - 1;
        sys.SetFact("fx_own_" + f.id, owned + 1);
        if before < 0 { return; }   // the first look: what V had already is no news
        let half = CEFixers.RunsHalf(sys, f);
        if owned > before && !half { this.Upset(sys, f, CEFixersConfig.Takeover() * (owned - before), true); }
        if !half {
            sys.SetFact("fx_col_" + f.id, 0);
        } else if sys.GetFact("fx_col_" + f.id) == 0 && sys.GetFact("fx_shut_" + f.id) == 0 {
            sys.SetFact("fx_col_" + f.id, 1);
            CEFixers.Move(sys, f.id, CEFixersConfig.ColleagueGain());
            if CEFixers.Get(sys, f.id) >= 0 { CEPhone.Send(sys, CEFixersFeature.Colleague(), this.IndexOf(f.id), 0); }
        }
    }

    private func Ease(sys: ref<CrimeEmpireSystem>, f: ref<CEFixer>, day: Int32) -> Void {
        let until = sys.GetFact("fx_ease_" + f.id);
        if until == 0 { return; }
        CEFixers.Move(sys, f.id, CEFixersConfig.EaseGain());
        if day >= until - 1 {
            sys.SetFact("fx_ease_" + f.id, 0);
            sys.Notify(f.name + " noticed the quiet. You kept your word.");
        }
    }

    // It wanes both ways: a grudge a point a day, a friendship a point every other day.
    private func Drift(sys: ref<CrimeEmpireSystem>, f: ref<CEFixer>, day: Int32) -> Void {
        let now = CEFixers.Get(sys, f.id);
        if now < 0 { CEFixers.Move(sys, f.id, 1); }
        if now > 0 && day % 2 == 0 { CEFixers.Move(sys, f.id, -1); }
    }

    // The door: a warning first, and a day at least before it shuts.
    private func Look(sys: ref<CrimeEmpireSystem>, f: ref<CEFixer>, day: Int32) -> Void {
        let now = CEFixers.Get(sys, f.id);
        let door = sys.GetFact("fx_shut_" + f.id);
        let i = this.IndexOf(f.id);
        if door >= 2 {
            if now < CEFixersConfig.OpenAt() { return; }
            sys.SetFact("fx_shut_" + f.id, 0);
            CEPhone.Forget(sys, CEFixersFeature.Shut(), i);
            if CEFixers.Mode(sys) >= 2 { CEPhone.Send(sys, CEFixersFeature.Open(), i, 0); }
            return;
        }
        if door == 1 {
            if now > CEFixersConfig.OpenAt() {
                sys.SetFact("fx_shut_" + f.id, 0);
                CEPhone.Drop(sys, CEFixersFeature.Warning(), i);
            } else if now <= CEFixersConfig.ShutAt() && day > sys.GetFact("fx_warned_" + f.id) - 1 && CEFixers.Mode(sys) >= 2 {
                sys.SetFact("fx_shut_" + f.id, 2);
                CEPhone.Drop(sys, CEFixersFeature.Warning(), i);
                CEPhone.Send(sys, CEFixersFeature.Shut(), i, 0);
            }
            return;
        }
        if now <= CEFixersConfig.WarnAt() {
            sys.SetFact("fx_shut_" + f.id, 1);
            sys.SetFact("fx_warned_" + f.id, day + 1);
            CEPhone.Send(sys, CEFixersFeature.Warning(), i, 0);
        }
    }

    // Padre keeps count of who holds what. A friend gets his help with an angry gang;
    // somebody who holds too much of the city is asked to give, or he turns the others on them.
    private func Peacekeeper(sys: ref<CrimeEmpireSystem>, day: Int32) -> Void {
        if CEFixers.IsShut(sys, "padre") { return; }
        let held = 0;
        let districts = sys.GetDistricts();
        for d in districts { if sys.GetControl(d) >= 2 { held += 1; } }
        if held >= CEFixersConfig.BalanceDistricts() && day >= sys.GetFact("fx_balance") {
            sys.SetFact("fx_balance", day + CEFixersConfig.BalanceWait());
            CEPhone.Send(sys, CEFixersFeature.Balance(), held, 0);
            return;
        }
        if CEFixers.Get(sys, "padre") < CEFixersConfig.FriendlyAt() || day < sys.GetFact("fx_broker") { return; }
        let g = sys.HottestGang();
        if !IsDefined(g) || sys.IsBroken(g.id) || sys.GetPressure(g.id) < CEFixersConfig.BrokerAnger() { return; }
        sys.SetFact("fx_broker", day + CEFixersConfig.BrokerWait());
        CEPhone.Send(sys, CEFixersFeature.Broker(), sys.GangIndex(g.id), 0);
    }

    // ---- making amends -----------------------------------------------------------

    private func WhyNotPay(sys: ref<CrimeEmpireSystem>, f: ref<CEFixer>) -> String {
        let last = sys.GetFact("fx_paid_" + f.id) - 1;
        if last >= 0 && sys.GetDay() < last + CEFixersConfig.AmendsWait() { return "Give it " + CEFormat.Days(last + CEFixersConfig.AmendsWait() - sys.GetDay()) + ". Money every day looks like panic."; }
        return "";
    }

    private func Settle(sys: ref<CrimeEmpireSystem>, f: ref<CEFixer>) -> Void {
        sys.SetFact("fx_paid_" + f.id, sys.GetDay() + 1);
        CEFixers.Move(sys, f.id, CEFixersConfig.AmendsGain());
        this.Look(sys, f, sys.GetDay());
    }

    private func StartEase(sys: ref<CrimeEmpireSystem>, f: ref<CEFixer>) -> Void {
        sys.SetFact("fx_ease_" + f.id, sys.GetDay() + CEFixersConfig.EaseDays() + 1);
    }

    public func Command(sys: ref<CrimeEmpireSystem>, command: String) -> String {
        let act = StrBeforeFirst(command, ":");
        let f = this.Find(StrAfterFirst(command, ":"));
        if !IsDefined(f) { return "Unknown command"; }
        if Equals(act, "pay") {
            let why = this.WhyNotPay(sys, f);
            if StrLen(why) > 0 { return why; }
            if !sys.TakeMoney(CEFixers.AmendsCost(sys, f.id)) { return "Not enough eddies"; }
            this.Settle(sys, f);
            sys.Notify(f.name + " took the envelope.");
            return "";
        }
        if Equals(act, "lend") {
            let c = sys.BestFreeCrew();
            if !IsDefined(c) { return "Nobody on the crew is free"; }
            sys.SetFact("crewpost_" + c.id, 0);
            sys.SetFact("crewjob_" + c.id, 0);
            sys.SetFact("crewback_" + c.id, sys.GetDay() + CEFixersConfig.LendDays() + 1);
            sys.SetFact("crewout_" + c.id, sys.GetFact("crewback_" + c.id));   // away, not hurt
            CEFixers.Move(sys, f.id, CEFixersConfig.LendGain());
            this.Look(sys, f, sys.GetDay());
            sys.Notify(c.name + " is working for " + f.name + " for " + CEFormat.Days(CEFixersConfig.LendDays()) + ".");
            return "";
        }
        if Equals(act, "ease") {
            if sys.GetFact("fx_ease_" + f.id) > 0 { return "You already gave your word"; }
            this.StartEase(sys, f);
            sys.Notify("Your word to " + f.name + ": no trouble in " + f.area + " for " + CEFormat.Days(CEFixersConfig.EaseDays()) + ".");
            return "";
        }
        // Testing
        if Equals(act, "warm") || Equals(act, "cool") {
            CEFixers.Move(sys, f.id, Equals(act, "warm") ? 25 : -25);
            this.Look(sys, f, sys.GetDay());
            return "";
        }
        return "Unknown command";
    }

    // ---- texts ---------------------------------------------------------------------

    public func SenderName(sys: ref<CrimeEmpireSystem>, sender: String) -> String {
        if !StrBeginsWith(sender, "contact:") { return ""; }
        let f = this.Find(StrAfterFirst(sender, ":"));
        return IsDefined(f) ? f.name : "";
    }

    public func Write(sys: ref<CrimeEmpireSystem>, m: ref<CEMessage>) -> Bool {
        if CEFixers.Mode(sys) == 0 { return false; }
        if m.kind == CEFixersFeature.Broker() {
            let gangs = sys.GetGangs();
            if m.a < 0 || m.a >= ArraySize(gangs) || (m.answered == 0 && sys.IsBroken(gangs[m.a].id)) { return false; }
            m.sender = "contact:padre";
            m.text = "The " + gangs[m.a].name + " want you flatlined, mijo, and I have the ear of someone they listen to. Shall I speak for you?";
            if m.answered > 0 {
                m.Chosen(m.answered == 1 ? "Speak for me" : "I'll handle it");
                return true;
            }
            m.days = CEFixersConfig.AnswerDays();
            m.Reply("Speak for me", sys.Price(CEFixersConfig.BrokerCost()));
            m.Reply("I'll handle it", 0);
            m.hint = "Speak for me: their pressure drops by " + IntToString(CEFixersConfig.BrokerPressure()) + ". Handle it: nothing changes.";
            return true;
        }
        if m.kind == CEFixersFeature.Balance() {
            m.sender = "contact:padre";
            m.text = "One hand holds " + IntToString(m.a) + " districts now, mijo, and it is yours. The others are frightened, and frightened men shoot. Give something back.";
            if m.answered > 0 {
                m.Chosen(m.answered == 1 ? "For the parish" : "Let them be frightened");
                return true;
            }
            m.days = CEFixersConfig.AnswerDays();
            m.Reply("For the parish", sys.Price(CEFixersConfig.BalanceCost()));
            m.Reply("Let them be frightened", 0);
            m.hint = "For the parish: Padre stays your friend. Frightened, or no answer: he turns on you, and the pressure of every gang you share streets with goes up by " + IntToString(CEFixersConfig.BalancePressure()) + ".";
            return true;
        }
        let table = this.Table();
        if m.a < 0 || m.a >= ArraySize(table) { return false; }
        let f = table[m.a];
        m.sender = "contact:" + f.id;
        if m.kind == CEFixersFeature.Warning() {
            m.text = f.warn;
            if m.answered > 0 {
                m.Chosen(m.answered == 1 ? "Let me make it right" : (m.answered == 2 ? "I'll keep it quiet" : "Not your business"));
                return true;
            }
            m.days = CEFixersConfig.AnswerDays();
            m.Reply("Let me make it right", CEFixers.AmendsCost(sys, f.id));
            m.Reply("I'll keep it quiet", 0);
            m.Reply("Not your business", 0);
            m.hint = "Make it right: you are on good terms again, or closer to it. Keep it quiet: the same, slowly, if you make no trouble in " + f.area + " for " + CEFormat.Days(CEFixersConfig.EaseDays()) + ". Not your business: they like you less, and " + (CEFixers.Mode(sys) >= 2 ? "may shut you out." : "their gigs pay less.");
            return true;
        }
        if m.kind == CEFixersFeature.Shut() { m.text = f.shut; return true; }
        if m.kind == CEFixersFeature.Open() { m.text = f.back; return true; }
        if m.kind == CEFixersFeature.Colleague() {
            m.text = f.peer;
            return true;
        }
        return false;
    }

    public func Answered(sys: ref<CrimeEmpireSystem>, m: ref<CEMessage>, choice: Int32) -> String {
        if m.kind == CEFixersFeature.Broker() {
            if choice != 0 { return ""; }
            let gangs = sys.GetGangs();
            let g = gangs[m.a];
            sys.SetPressure(g.id, sys.GetPressure(g.id) - CEFixersConfig.BrokerPressure());
            CEStanding.Move(sys, g.id, 5);
            sys.Notify("Padre had a word with the " + g.name + ". They are calmer.");
            return "";
        }
        if m.kind == CEFixersFeature.Balance() {
            if choice == 0 { CEFixers.Move(sys, "padre", 10); } else { this.Turned(sys); }
            return "";
        }
        if m.kind != CEFixersFeature.Warning() { return ""; }
        let table = this.Table();
        let f = table[m.a];
        if choice == 0 { this.Settle(sys, f); }
        else if choice == 1 { this.StartEase(sys, f); }
        else { CEFixers.Move(sys, f.id, -5); }
        return "";
    }

    public func Ignored(sys: ref<CrimeEmpireSystem>, m: ref<CEMessage>) -> Void {
        if m.kind == CEFixersFeature.Balance() { this.Turned(sys); }
    }

    // Padre goes against V: the gangs hear where V is weak.
    private func Turned(sys: ref<CrimeEmpireSystem>) -> Void {
        CEFixers.Move(sys, "padre", -CEFixersConfig.BalanceLoss());
        let gangs = sys.GetGangs();
        for g in gangs {
            if !sys.IsBroken(g.id) && sys.GetTurfCount(g.id) > 0 { sys.SetPressure(g.id, sys.GetPressure(g.id) + CEFixersConfig.BalancePressure()); }
        }
        sys.Notify("Padre has been talking to the gangs, and not on your behalf.");
    }

    // ---- pages -----------------------------------------------------------------------

    public func Alerts(sys: ref<CrimeEmpireSystem>) -> array<String> {
        let out: array<String>;
        let table = this.Table();
        for f in table {
            if CEFixers.IsShut(sys, f.id) {
                let story = CEFixers.Mode(sys) >= 3 ? CEFixers.Waiting(sys, f.id) : "";
                if StrLen(story) > 0 { ArrayPush(out, f.name + " won't take your call, and " + story + " waits for it. Make amends: People > Fixers."); }
            }
        }
        return out;
    }

    // What this fixer's opinion does for V now.
    private func Effect(sys: ref<CrimeEmpireSystem>, f: ref<CEFixer>) -> String {
        if CEFixers.IsShut(sys, f.id) {
            let story = CEFixers.Mode(sys) >= 3 ? CEFixers.Waiting(sys, f.id) : "";
            return "Shut you out: gigs in " + f.area + " pay nothing, and they don't take your calls." + (StrLen(story) > 0 ? " Holding up " + story + "." : "")
                + " They let you back in at " + IntToString(CEFixersConfig.OpenAt()) + ".";
        }
        let out = "Gigs in " + f.area + " pay " + IntToString(CEFixers.PayOf(sys, f)) + "%.";
        if CEFixers.IsColleague(sys, f) { out += " Treats you as a colleague."; }
        if sys.GetFact("fx_shut_" + f.id) == 1 && CEFixers.Mode(sys) >= 2 { out += " Has warned you: at " + IntToString(CEFixersConfig.ShutAt()) + " the door shuts."; }
        return out;
    }

    public func Rows(sys: ref<CrimeEmpireSystem>, page: String) -> array<ref<CERow>> {
        let rows: array<ref<CERow>>;
        let table = this.Table();
        if Equals(page, "testing") {
            let row = CERow.Make("Fixers", "Padre and Mr. Hands, 25 at a time. A warning comes a day before the door shuts.", 0);
            for id in ["padre", "hands"] {
                let f = this.Find(id);
                row.Button(f.name + " likes V less", "cool:" + id, true).Button(f.name + " likes V more", "warm:" + id, true);
            }
            ArrayPush(rows, row);
            return rows;
        }
        if !Equals(page, "fixers") { return rows; }
        if CEFixers.Mode(sys) == 0 {
            ArrayPush(rows, CERow.Make("The fixers keep out of it.", "Turned off in the settings: \"The empire and the fixers\".", 0));
            return rows;
        }
        for f in table {
            let now = CEFixers.Get(sys, f.id);
            let shut = CEFixers.IsShut(sys, f.id);
            let row = CERow.Make(f.name + ", " + f.area + ": " + (now > 0 ? "+" : "") + IntToString(now), this.Effect(sys, f), shut ? 3 : (now <= CEFixersConfig.WarnAt() ? 2 : (now >= CEFixersConfig.FriendlyAt() ? 1 : 0)));
            if now < 0 {
                let easing = sys.GetFact("fx_ease_" + f.id) - 1 - sys.GetDay();
                row.Button("Pay E$" + CEFormat.Eddies(CEFixers.AmendsCost(sys, f.id)), "pay:" + f.id, StrLen(this.WhyNotPay(sys, f)) == 0 && sys.GetMoney() >= CEFixers.AmendsCost(sys, f.id));
                row.Button("Lend a lieutenant", "lend:" + f.id, IsDefined(sys.BestFreeCrew()));
                row.Button(easing > 0 ? "Quiet: " + CEFormat.Days(easing) + " to go" : "Promise quiet", "ease:" + f.id, easing <= 0);
            }
            ArrayPush(rows, row);
        }
        if CEFixers.Get(sys, "padre") >= CEFixersConfig.FriendlyAt() {
            ArrayPush(rows, CERow.Make("Padre's book", this.Book(sys), 0));
        }
        return rows;
    }

    // What Padre thinks of everybody. He shows it to friends.
    private func Book(sys: ref<CrimeEmpireSystem>) -> String {
        let out = "";
        let gangs = sys.GetGangs();
        for g in gangs {
            let word = Equals(g.id, "valentinos") ? "family" : "they talk";
            if sys.IsBroken(g.id) { word = "he said the mass"; }
            else if sys.IsAtWar(g.id) { word = "he prays for both sides"; }
            else if sys.HeldCount(g.id) > 0 || sys.GetPressure(g.id) >= 75 { word = "he worries"; }
            out += (StrLen(out) > 0 ? ". " : "") + g.name + ": " + word;
        }
        return out + ".";
    }

    // For the site's formatting tests: the longest this page gets.
    public func TestStage(sys: ref<CrimeEmpireSystem>, state: Int32) -> Void {
        let table = this.Table();
        for f in table {
            sys.SetFact("fx_" + f.id, state == 2 ? 100 : -100);
            sys.SetFact("fx_shut_" + f.id, state == 2 ? 0 : 2);
            if state == 3 && Equals(f.id, "hands") { sys.SetFact("fx_ease_hands", sys.GetDay() + 4); }
        }
    }

    // ---- self-test ----------------------------------------------------------------------

    public func Tests() -> array<ref<CETest>> {
        return [
            CETest.Of("fixers.table.rules", "gigs"),
            CETest.Of("fixers.pay.rules", "gigs money"),
            CETest.Of("fixers.door.rules", "gigs phone"),
            CETest.Of("fixers.amends.rules", "gigs money crew"),
            CETest.Of("fixers.modes.rules", "gigs story"),
            CETest.Of("fixers.calls.rules", "story phone"),
            CETest.Of("fixers.turf.rules", "gigs territory"),
            CETest.Of("fixers.padre.rules", "phone gangs"),
            CETest.Of("fixers.blank.rules", "gigs"),
            CETest.Of("fixers.reward.world", "gigs money"),
            CETest.Of("fixers.call.world", "story phone")
        ];
    }

    public func SelfTest(sys: ref<CrimeEmpireSystem>, name: String) -> Void {
        if !StrBeginsWith(name, "fixers.") { return; }
        let s = sys.GetSettings();
        let mode = s.fixerMode;
        s.fixerMode = CEFixerMode.Gigs;
        this.m_testing = true;
        this.m_active = "";
        this.m_lastGig = "";
        sys.SetFact("lvl_dogtown_arena", 1);   // V is in business, on Mr. Hands's turf
        if Equals(name, "fixers.table.rules") { this.TestTable(sys); }
        else if Equals(name, "fixers.pay.rules") { this.TestPay(sys); }
        else if Equals(name, "fixers.door.rules") { this.TestDoor(sys); }
        else if Equals(name, "fixers.amends.rules") { this.TestAmends(sys); }
        else if Equals(name, "fixers.modes.rules") { this.TestModes(sys); }
        else if Equals(name, "fixers.calls.rules") { this.TestCalls(sys); }
        else if Equals(name, "fixers.turf.rules") { this.TestTurf(sys); }
        else if Equals(name, "fixers.padre.rules") { this.TestPadre(sys); }
        else if Equals(name, "fixers.blank.rules") { this.CheckBlank(sys, "fixers"); }
        this.m_testing = false;
        this.m_active = "";
        s.fixerMode = mode;
    }

    private func Texts(sys: ref<CrimeEmpireSystem>, kind: Int32) -> Int32 {
        let n = 0;
        let list = CEPhone.Messages(sys);
        for m in list { if m.kind == kind { n += 1; } }
        return n;
    }

    private func TestTable(sys: ref<CrimeEmpireSystem>) -> Void {
        let table = this.Table();
        let districts = sys.GetDistricts();
        let covered: array<String>;
        let bad = "";
        for f in table {
            if StrLen(f.warn) > 160 || StrLen(f.shut) > 160 || StrLen(f.back) > 160 || StrLen(f.peer) == 0 || StrLen(f.peer) > 160 || StrLen(f.contact) == 0 || ArraySize(f.gigs) == 0 { bad += " " + f.id; }
            if !StrContains(f.name, f.call) { bad += " " + f.id; }
            for g in f.gangs { if !IsDefined(sys.FindGang(g)) { bad += " " + g; } }
            for d in f.districts { ArrayPush(covered, d); }
        }
        for d in districts { if !ArrayContains(covered, d) { bad += " " + d; } }
        sys.Check(Equals(bad, ""), "fixers: every one is complete, and every district has one" + bad);
        let a = CEFixers.OfReward("sts_wat_kab_07_completion reward");
        let b = CEFixers.OfReward("sts_ep1_04");
        let c = CEFixers.OfReward("sq026_reward");
        sys.Check(IsDefined(a) && Equals(a.id, "regina") && IsDefined(b) && Equals(b.id, "hands") && !IsDefined(c), "fixers: a gig's reward says whose it was");
    }

    private func TestPay(sys: ref<CrimeEmpireSystem>) -> Void {
        let f = this.Find("regina");
        let id = t"QuestRewards.sts_wat_kab_07_completion";
        sys.Check(CEFixers.PayOf(sys, f) == 100 && CEFixers.Pay(sys, id, 0.0) == 0.0, "fixers: a stranger is paid as always");
        sys.Check(CEFixers.Get(sys, "regina") == CEFixersConfig.Gig(), "fixers: a gig done counts for something");
        CEFixers.Pay(sys, id, 0.0);
        sys.Check(CEFixers.Get(sys, "regina") == CEFixersConfig.Gig(), "fixers: the same one counts once");
        sys.SetFact("fx_regina", 60);
        sys.Check(CEFixers.PayOf(sys, f) == 130 && AbsF(CEFixers.Pay(sys, id, 0.0) - 1.3) < 0.001 && AbsF(CEFixers.Pay(sys, id, 2.0) - 2.6) < 0.001, "fixers: a friend is paid better, on top of what the game does");
        sys.SetFact("fx_regina", -40);
        sys.Check(CEFixers.PayOf(sys, f) == 80, "fixers: a nuisance is paid worse");
        sys.SetFact("fx_shut_regina", 2);
        let nothing = CEFixers.Pay(sys, id, 0.0);
        sys.Check(CEFixers.PayOf(sys, f) == 0 && nothing > 0.0 && nothing < 0.0001, "fixers: shut out, V works for nothing");
        sys.Check(CEFixers.Pay(sys, t"QuestRewards.no_such_thing", 0.0) == 0.0, "fixers: other rewards are left alone");
    }

    private func TestDoor(sys: ref<CrimeEmpireSystem>) -> Void {
        sys.SetFact("eday", 5);
        sys.SetFact("fx_capitan", -90);
        this.RunDay(sys, 6);
        sys.SetFact("eday", 6);
        sys.Check(sys.GetFact("fx_shut_capitan") == 1 && this.Texts(sys, CEFixersFeature.Warning()) == 1 && !CEFixers.IsShut(sys, "capitan"), "fixers: however bad it is, a warning comes first");
        this.Look(sys, this.Find("capitan"), 6);
        sys.Check(!CEFixers.IsShut(sys, "capitan"), "fixers: and a day to do something about it");
        this.RunDay(sys, 7);
        sys.Check(CEFixers.IsShut(sys, "capitan") && this.Texts(sys, CEFixersFeature.Shut()) == 1 && this.Texts(sys, CEFixersFeature.Warning()) == 0, "fixers: then the door shuts, with a text");
        let day = 8;
        while day < 150 && CEFixers.IsShut(sys, "capitan") {
            this.RunDay(sys, day);
            day += 1;
        }
        sys.Check(!CEFixers.IsShut(sys, "capitan") && day > 60 && this.Texts(sys, CEFixersFeature.Open()) == 1, "fixers: time alone opens it again (day " + IntToString(day) + ")");
        sys.SetFact("fx_capitan", 40);
        this.RunDay(sys, 200);
        this.RunDay(sys, 201);
        sys.Check(CEFixers.Get(sys, "capitan") == 39, "fixers: a friendship fades too, more slowly");
    }

    private func TestAmends(sys: ref<CrimeEmpireSystem>) -> Void {
        sys.SetFact("eday", 5);
        sys.SetFact("fx_dino", -50);
        sys.SetFact("fx_shut_dino", 2);
        let money = sys.GetMoney();
        let cost = CEFixers.AmendsCost(sys, "dino");
        sys.Check(cost == 10000 && Equals(this.Command(sys, "pay:dino"), "") && sys.GetMoney() == money - cost && CEFixers.Get(sys, "dino") == -20, "fixers: money mends it, for a price that grows with the grudge");
        sys.Check(!CEFixers.IsShut(sys, "dino") && StrLen(this.Command(sys, "pay:dino")) > 0, "fixers: enough of it opens the door, and not twice in a row");
        sys.SetFact("fx_dakota", -50);
        sys.SetFact("fx_shut_dakota", 2);
        sys.Check(StrLen(this.Command(sys, "lend:dakota")) > 0, "fixers: nobody to lend without a crew");
        sys.SetFact("crew_brick", 1);
        sys.Check(Equals(this.Command(sys, "lend:dakota"), "") && !sys.IsFree("brick") && !sys.IsInjured("brick") && CEFixers.Get(sys, "dakota") == -25, "fixers: a lieutenant on loan is a favour");
        sys.TakeMoney(sys.GetMoney());
        sys.SetFact("broken_valentinos", 1);
        sys.SetFact("fx_padre", -60);
        sys.SetFact("fx_shut_padre", 2);
        sys.Check(Equals(this.Command(sys, "ease:padre"), "") && StrLen(this.Command(sys, "ease:padre")) > 0, "fixers: keeping quiet costs nothing, not even a gang to make up with");
        let day = 6;
        while day <= 10 {
            this.RunDay(sys, day);
            day += 1;
        }
        sys.Check(CEFixers.Get(sys, "padre") == -25 && sys.GetFact("fx_ease_padre") == 0, "fixers: every quiet day counts (" + IntToString(CEFixers.Get(sys, "padre")) + ")");
        this.Command(sys, "ease:capitan");
        this.Heard(sys, "strike", "sixth", 1);
        sys.Check(sys.GetFact("fx_ease_capitan") == 0 && CEFixers.Get(sys, "capitan") == -14, "fixers: a broken word costs more than the blow");
    }

    private func TestModes(sys: ref<CrimeEmpireSystem>) -> Void {
        let s = sys.GetSettings();
        let f = this.Find("wakako");
        s.fixerMode = CEFixerMode.Off;
        this.Heard(sys, "broken", "tyger", 0);
        this.RunDay(sys, 1);
        sys.Check(CEFixers.Get(sys, "wakako") == 0 && CEFixers.PayOf(sys, f) == 100, "fixers: off, nothing counts");
        s.fixerMode = CEFixerMode.Payout;
        sys.SetFact("fx_wakako", -100);
        sys.SetFact("fx_shut_wakako", 1);
        this.RunDay(sys, 3);
        sys.Check(sys.GetFact("fx_shut_wakako") == 1 && CEFixers.PayOf(sys, f) == CEFixersConfig.PayMin() + 1, "fixers: pay only, and nobody shuts a door");
        CEPhone.SendSilently(sys, CEFixersFeature.Warning(), this.IndexOf("wakako"), 0);
        let m = CEPhone.Find(sys, CEFixersFeature.Warning(), this.IndexOf("wakako"));
        sys.Check(IsDefined(m) && StrContains(m.hint, "gigs pay less") && !StrContains(m.hint, "shut you out"), "fixers: nor does the warning threaten to");
        s.fixerMode = CEFixerMode.Gigs;
        this.RunDay(sys, 4);
        sys.Check(CEFixers.IsShut(sys, "wakako"), "fixers: gigs, and one does");
        sys.SetFact("fx_wakako", -100);
        s.fixerMode = CEFixerMode.Payout;
        sys.Check(!CEFixers.IsShut(sys, "wakako") && CEFixers.PayOf(sys, f) == CEFixersConfig.PayMin(), "fixers: turned down again, the door is open at once");
        s.fixerMode = CEFixerMode.Off;
        let rows = this.Rows(sys, "fixers");
        sys.Check(ArraySize(rows) == 1 && CEFixers.PayOf(sys, f) == 100 && this.Texts(sys, CEFixersFeature.Shut()) == 0, "fixers: and off, all of it is gone");
    }

    private func TestCalls(sys: ref<CrimeEmpireSystem>) -> Void {
        let s = sys.GetSettings();
        let steps = CEFixers.StorySteps();
        let step = StrSplit(steps[0], "|");
        sys.Check(!IsDefined(CEFixers.Refuses(sys, "mr_hands")), "fixers: they pick up as a rule");
        sys.SetFact("fx_hands", -80);
        sys.SetFact("fx_shut_hands", 2);
        sys.Check(IsDefined(CEFixers.Refuses(sys, "mr_hands")) && !IsDefined(CEFixers.Refuses(sys, "judy")) && !IsDefined(CEFixers.Refuses(sys, "regina_jones")), "fixers: shut out, that one doesn't, and only that one");
        this.m_active = step[1];
        let alerts = this.Alerts(sys);
        sys.Check(!IsDefined(CEFixers.Refuses(sys, "mr_hands")) && ArraySize(alerts) == 0, "fixers: gigs only: a call the main story waits for goes through");
        s.fixerMode = CEFixerMode.Story;
        alerts = this.Alerts(sys);
        sys.Check(IsDefined(CEFixers.Refuses(sys, "mr_hands")) && ArraySize(alerts) == 1 && StrContains(alerts[0], "Mr. Hands"), "fixers: gigs and story: it doesn't, and V is told why");
        sys.SetFact("fx_hands", -40);
        this.Command(sys, "pay:hands");
        sys.Check(!IsDefined(CEFixers.Refuses(sys, "mr_hands")), "fixers: amends made, the story goes on");
        this.m_active = "";
    }

    private func TestTurf(sys: ref<CrimeEmpireSystem>) -> Void {
        sys.SetFact("lvl_heywood_chop", 1);
        this.RunDay(sys, 1);
        sys.Check(CEFixers.Get(sys, "padre") == 0, "fixers: what V had before is no news");
        this.Heard(sys, "strike", "valentinos", 1);
        this.Heard(sys, "strike", "sixth", 1);
        sys.Check(CEFixers.Get(sys, "padre") == -2 && CEFixers.Get(sys, "capitan") == -4, "fixers: Padre minds a fight with the Valentinos less");
        this.Heard(sys, "storm", "valentinos", 0);
        this.Heard(sys, "storm", "sixth", 0);
        sys.Check(CEFixers.Get(sys, "padre") == -22 && CEFixers.Get(sys, "capitan") == -14, "fixers: and what shakes Heywood more");
        this.Heard(sys, "tribute", "sixth", 100);
        sys.Check(CEFixers.Get(sys, "capitan") == -11, "fixers: peace kept pleases them");
        sys.SetFact("lvl_kabuki_bd", 1);
        this.RunDay(sys, 3);
        sys.Check(CEFixers.Get(sys, "regina") == -5, "fixers: a racket taken over upsets a district (" + IntToString(CEFixers.Get(sys, "regina")) + ")");
        sys.SetFact("lvl_lc_clinic", 1);
        this.RunDay(sys, 5);
        let f = this.Find("regina");
        sys.Check(CEFixers.RunsHalf(sys, f) && CEFixers.Get(sys, "regina") == 15 && this.Texts(sys, CEFixersFeature.Colleague()) >= 1, "fixers: half of it makes V a colleague (" + IntToString(CEFixers.Get(sys, "regina")) + ")");
        sys.Check(CEFixers.PayOf(sys, f) == 100 + 7 + CEFixersConfig.ColleagueShare(), "fixers: at a colleague's rate");
    }

    private func TestPadre(sys: ref<CrimeEmpireSystem>) -> Void {
        sys.SetFact("eday", 1);
        sys.SetFact("fx_padre", 50);
        sys.SetFact("press_barghest", 70);
        this.RunDay(sys, 1);
        let m = CEPhone.Find(sys, CEFixersFeature.Broker(), sys.GangIndex("barghest"));
        sys.Check(IsDefined(m) && Equals(CEPhone.Answer(sys, m.slot, 0), "") && sys.GetPressure("barghest") == 30, "fixers: a friend, Padre talks an angry gang down");
        sys.SetPressure("barghest", 70);
        this.RunDay(sys, 2);
        sys.Check(!IsDefined(CEPhone.Find(sys, CEFixersFeature.Broker(), sys.GangIndex("barghest"))), "fixers: not every day");
        let list = sys.GetBusinesses();
        for b in list { sys.SetFact("lvl_" + b.id, 1); }
        sys.SetFact("press_barghest", 10);
        this.RunDay(sys, 3);
        m = null;
        let all = CEPhone.Messages(sys);
        for one in all { if one.kind == CEFixersFeature.Balance() { m = one; } }
        sys.Check(IsDefined(m) && StrContains(m.hint, "every gang you share streets with"), "fixers: Padre's warning says whose pressure goes up");
        let before = CEFixers.Get(sys, "padre");
        sys.Check(IsDefined(m) && Equals(CEPhone.Answer(sys, m.slot, 1), "") && CEFixers.Get(sys, "padre") == before - CEFixersConfig.BalanceLoss() && sys.GetPressure("barghest") == 10 + CEFixersConfig.BalancePressure(), "fixers: with too much of the city in one hand, he turns the others on V");
        sys.SetFact("fx_padre", 40);
        let rows = this.Rows(sys, "fixers");
        let table = this.Table();
        sys.Check(ArraySize(rows) == ArraySize(table) + 1, "fixers: he shows his book to a friend");
    }

    // ---- automated test --------------------------------------------------------------------

    // The rest of the screen comes with it, once the loading screen is gone.
    public func HasPhone() -> Bool { return IsDefined(this.m_phone); }
    public func SetPhone(phone: ref<NewHudPhoneGameController>) -> Void { this.m_phone = phone; }

    @if(ModuleExists("Codeware"))
    public func AutoTest(t: ref<CrimeEmpireTest>, name: String, player: ref<PlayerPuppet>) -> Bool {
        let sys = t.Empire();
        if Equals(name, "fixers.reward.world") {
            sys.GetSettings().fixerMode = CEFixerMode.Gigs;
            sys.SetFact("lvl_dogtown_arena", 1);
            sys.SetFact("fx_regina", 0);
            sys.SetFact("fx_shut_regina", 0);
            let plain = this.Reward(sys, player);
            sys.SetFact("fx_regina", 60);
            let more = this.Reward(sys, player);
            sys.SetFact("fx_shut_regina", 2);
            sys.SetFact("fx_regina", -80);
            let none = this.Reward(sys, player);
            sys.GetSettings().fixerMode = CEFixerMode.Off;
            let off = this.Reward(sys, player);
            t.Expect(plain > 0 && more == plain * 130 / 100, "fixers: the game pays " + IntToString(plain) + " for a gig, and a friend " + IntToString(more));
            t.Expect(none == 0 && off == plain, "fixers: shut out " + IntToString(none) + ", and with the setting off " + IntToString(off));
            sys.SetFact("fx_shut_regina", 0);
            sys.SetFact("fx_regina", 0);
            sys.SetFact("lvl_dogtown_arena", 0);
            t.Next();
            return true;
        }
        if !Equals(name, "fixers.call.world") { return false; }
        let board = GameInstance.GetBlackboardSystem(player.GetGame()).Get(GetAllBlackboardDefs().UI_ComDevice);
        let call = FromVariant<PhoneCallInformation>(board.GetVariant(GetAllBlackboardDefs().UI_ComDevice.PhoneCallInformation));
        if t.Phase() == 0 {
            // The phone comes with the rest of the screen, some time after loading.
            if !IsDefined(this.m_phone) && t.Time() < 60.0 { return true; }
            sys.GetSettings().fixerMode = CEFixerMode.Gigs;
            sys.SetFact("fx_hands", -80);
            sys.SetFact("fx_shut_hands", 2);
            let steps = CEFixers.StorySteps();
            let there = true;
            for step in steps {
                let parts = StrSplit(step, "|");
                let entry = CETies.Named(sys, parts[1]);
                if !IsDefined(entry) { there = false; }
                t.Say("INFO  step " + parts[1] + ": " + (IsDefined(entry) ? IntToString(CETies.NamedState(sys, parts[1])) : "missing"));
            }
            // The journal lists a quest once V has come across it.
            if IsDefined(CETies.Named(sys, "q110_01_voodooboys")) { t.Expect(there, "fixers: the story's steps are in the game's journal"); }
            else { t.Say("INFO  fixers: this save hasn't got to the story's steps"); }
            t.Expect(IsDefined(this.m_phone), "fixers: V's phone is there");
            t.Say("INFO  before: " + NameToString(call.contactName) + " " + IntToString(EnumInt(call.callPhase)) + "; asked for by: " + CEFixers.AskedFor(sys, this.Find("hands")));
            this.Dial();
            t.Enter(1);
            return true;
        }
        if t.Phase() == 1 {
            if t.Time() < 3.0 { return true; }
            let asked = CEFixers.AskedFor(sys, this.Find("hands"));
            let called = Equals(call.contactName, n"mr_hands");
            if StrLen(asked) == 0 { t.Expect(!called, "fixers: shut out, the call never leaves the phone"); }
            else { t.Expect(called, "fixers: shut out, but " + asked + " has begun and needs him, so the call goes through"); }
            t.ShotNow("fixers-refused");
            sys.SetFact("fx_shut_hands", 0);
            sys.SetFact("fx_hands", 0);
            t.Enter(2);
            return true;
        }
        if t.Phase() == 2 {
            this.Dial();
            t.Enter(3);
            return true;
        }
        if t.Phase() == 4 {
            // One who picks up says goodbye by himself. One V has never met never does.
            if t.Time() < 10.0 { return true; }
            if Equals(call.contactName, n"mr_hands") && Equals(call.callPhase, questPhoneCallPhase.IncomingCall) { this.HangUp(player); }
            t.Next();
            return true;
        }
        if Equals(call.contactName, n"mr_hands") || t.Time() > 10.0 {
            t.Expect(Equals(call.contactName, n"mr_hands"), "fixers: let back in, it does");
            sys.GetSettings().fixerMode = CEFixerMode.Off;
            t.Enter(4);
        }
        return true;
    }

    // Or V stays on the phone for the tests after this one.
    private func HangUp(player: ref<PlayerPuppet>) -> Void {
        let end = new questTriggerCallRequest();
        end.addressee = n"mr_hands";
        end.caller = n"Player";
        end.callPhase = questPhoneCallPhase.EndCall;
        end.callMode = questPhoneCallMode.Video;
        GameInstance.GetScriptableSystemsContainer(player.GetGame()).Get(n"PhoneSystem").QueueRequest(end);
    }

    // Calls Mr. Hands the way the phone's list does.
    private func Dial() -> Void {
        let who = new ContactData();
        who.contactId = "mr_hands";
        who.isCallable = true;
        if IsDefined(this.m_phone) { this.m_phone.CallSelectedContact(who); }
    }

    private func Reward(sys: ref<CrimeEmpireSystem>, player: ref<PlayerPuppet>) -> Int32 {
        let before = sys.GetMoney();
        RPGManager.GiveReward(player.GetGame(), t"QuestRewards.sts_wat_kab_07_completion", Cast<StatsObjectID>(player.GetEntityID()));
        let got = sys.GetMoney() - before;
        if got > 0 { sys.TakeMoney(got); }
        return got;
    }
}

@wrapMethod(NewHudPhoneGameController)
protected cb func OnInitialize() -> Bool {
    let result = wrappedMethod();
    let sys = CrimeEmpireSystem.GetInstance(GetGameInstance());
    if IsDefined(sys) {
        let feature = sys.FindFeature(11) as CEFixersFeature;
        if IsDefined(feature) { feature.SetPhone(this); }
    }
    return result;
}
