// Crime Empire: the Relic, as V's own people see it. The further the main story gets,
// the worse the bad days are and the sooner somebody asks. V can tell them, dodge or
// lie; who knows and is loyal covers for V, who knows and isn't may talk, or decide
// that V is no longer fit to run things. No countdown anywhere, on purpose.
// Reads the game's quest facts and journal, and never writes them.
// See "The Relic" in docs/GUIDE.md.

module CrimeEmpire

enum CERelicMode {
    Off = 0,
    Flavor = 1,
    Full = 2
}

// Tuning.
public abstract class CERelicConfig {
    public static func LookSeconds() -> Float { return 10.0; }
    public static func Stages() -> Int32 { return 4; }
    public static func BadDay() -> Int32 { return 6; }          // percent a day, per stage
    public static func BadIncome() -> Int32 { return 5; }       // percent less, per stage
    public static func NoticeAt() -> Int32 { return 20; }       // awareness for a word, per stage up to 3
    public static func AwareToTalk() -> Int32 { return 50; }    // enough to tell a rival something
    public static func AwareToDispute() -> Int32 { return 60; }
    public static func Confided() -> Int32 { return 10; }       // loyalty
    public static func Deflected() -> Int32 { return -2; }
    public static func DeflectDelay() -> Int32 { return 25; }   // awareness
    public static func LieDelay() -> Int32 { return 15; }
    public static func Caught() -> Int32 { return -14; }
    public static func ConcealDays() -> Int32 { return 3; }     // kept in the dark, a point of loyalty goes this often
    public static func ConcealFloor() -> Int32 { return 25; }
    public static func AnswerDays() -> Int32 { return 3; }
    public static func CareWait() -> Int32 { return 6; }
    public static func MedsPrice() -> Int32 { return 1500; }    // per stage
    public static func MedsDays() -> Int32 { return 5; }
    public static func MedsLoyalty() -> Int32 { return 5; }
    public static func RefusedCare() -> Int32 { return -4; }
    public static func CoverCut() -> Int32 { return 10; }       // percent off tribute and demands
    public static func CoverDefense() -> Int32 { return 10; }
    public static func BadDefense() -> Int32 { return 5; }
    public static func LeakChance() -> Int32 { return 4; }      // percent a day, per stage
    public static func LeakDays() -> Int32 { return 10; }
    public static func LeakPressure() -> Int32 { return 2; }
    public static func SealedAt() -> Int32 { return 70; }       // average loyalty at which nothing gets out
    public static func DisputeBelow() -> Int32 { return 35; }
    public static func DisputeChance() -> Int32 { return 10; }
    public static func DisputeDays() -> Int32 { return 6; }
    public static func HeirLoyalty() -> Int32 { return 15; }
    public static func JealousLoyalty() -> Int32 { return -6; }
    public static func RefusedLoyalty() -> Int32 { return -6; }
    public static func PromiseDays() -> Int32 { return 10; }
    public static func PromiseSkill() -> Int32 { return 8; }
}

// Facts. relic_stage: 0 to 4, as last seen; relic_ready 1 once looked; relic_bad 1 on a
// bad day; relic_show 1 while an episode waits to be seen; relic_meds the last treated
// day + 1; relic_care the next day somebody may offer; relic_leak the last day of a
// rumour + 1; relic_force the overlay's own stage + 1. Per lieutenant: aware_ 0 to 100,
// relic_know_ 1 once told, relic_lie_ 1 after a lie, relic_said_ the stage of their last
// word. disp_who, disp_at, disp_end: the open dispute (index + 1, racket + 1, day + 1).
// succ_how 1 named, 2 refused, 3 promised; succ_who the heir's index + 1; succ_asked;
// succ_until the last good day of a promise + 1. relic_end 1 once the last report went
// out, relic_epi 1 once an ending was seen.
public abstract class CERelic {
    public static func Mode(sys: ref<CrimeEmpireSystem>) -> Int32 {
        let s = sys.GetSettings();
        return EnumInt(s.relicMode);
    }

    private static func Done(sys: ref<CrimeEmpireSystem>, fact: String) -> Bool {
        return GameInstance.GetQuestsSystem(sys.GetGameInstance()).GetFactStr(fact) > 0;
    }

    // How far the story has brought it: 0 before V knows, 1 Viktor's verdict, 2 one of the
    // three roads to a cure walked to its end, 3 two of them, 4 nothing left but Embers.
    public static func StoryStage(sys: ref<CrimeEmpireSystem>) -> Int32 {
        if !CERelic.Done(sys, "q101_done") { return 0; }
        let roads = 0;
        if CERelic.Done(sys, "q104_done") { roads += 1; }   // Panam and Hellman
        if CERelic.Done(sys, "q110_done") { roads += 1; }   // the Voodoo Boys and Alt
        if CERelic.Done(sys, "q112_done") { roads += 1; }   // Takemura and Hanako
        return CERelic.IsPastEmbers(sys) ? 4 : 1 + roads;
    }

    public static func IsPastEmbers(sys: ref<CrimeEmpireSystem>) -> Bool { return CERelic.Done(sys, "q115_point_of_no_return"); }

    public static func Stage(sys: ref<CrimeEmpireSystem>) -> Int32 { return CERelic.Mode(sys) == 0 ? 0 : sys.GetFact("relic_stage"); }
    public static func Aware(sys: ref<CrimeEmpireSystem>, id: String) -> Int32 { return sys.GetFact("aware_" + id); }
    public static func Knows(sys: ref<CrimeEmpireSystem>, id: String) -> Bool { return sys.GetFact("relic_know_" + id) > 0; }
    public static func IsTreated(sys: ref<CrimeEmpireSystem>) -> Bool { return sys.GetFact("relic_meds") - 1 >= sys.GetDay(); }
    public static func IsLeaked(sys: ref<CrimeEmpireSystem>) -> Bool { return CERelic.Mode(sys) == 2 && sys.GetFact("relic_leak") - 1 >= sys.GetDay(); }
    public static func IsBad(sys: ref<CrimeEmpireSystem>) -> Bool { return CERelic.Mode(sys) == 2 && sys.GetFact("relic_bad") > 0; }

    // Who covers for V: told, loyal, seen through something of their own, and with a
    // headquarters to cover from.
    public static func Covers(sys: ref<CrimeEmpireSystem>, id: String) -> Bool {
        return CERelic.Mode(sys) == 2 && CERelic.Stage(sys) > 0 && sys.IsLoyal(id) && CERelic.Knows(sys, id) && CEErrands.IsDone(sys, id)
            && sys.GetBaseSteps() > 0 && !Equals(CERelic.Disputing(sys), id);
    }

    public static func Coverer(sys: ref<CrimeEmpireSystem>) -> ref<CECrew> {
        let best: ref<CECrew>;
        let crew = sys.GetCrew();
        for c in crew {
            if CERelic.Covers(sys, c.id) && CECrewRules.IsAround(sys, c.id) && (!IsDefined(best) || sys.GetLoyalty(c.id) > sys.GetLoyalty(best.id)) { best = c; }
        }
        return best;
    }

    // The lieutenant who says V isn't fit; "" for none.
    public static func Disputing(sys: ref<CrimeEmpireSystem>) -> String {
        let crew = sys.GetCrew();
        let i = sys.GetFact("disp_who") - 1;
        return CERelic.Mode(sys) == 2 && i >= 0 && i < ArraySize(crew) && sys.IsHired(crew[i].id) ? crew[i].id : "";
    }

    public static func DisputedRacket(sys: ref<CrimeEmpireSystem>) -> String {
        let list = sys.GetBusinesses();
        let i = sys.GetFact("disp_at") - 1;
        return StrLen(CERelic.Disputing(sys)) > 0 && i >= 0 && i < ArraySize(list) ? list[i].id : "";
    }

    public static func Heir(sys: ref<CrimeEmpireSystem>) -> ref<CECrew> {
        let crew = sys.GetCrew();
        let i = sys.GetFact("succ_who") - 1;
        return sys.GetFact("succ_how") == 1 && i >= 0 && i < ArraySize(crew) && sys.IsHired(crew[i].id) ? crew[i] : null;
    }

    // What Endersité says about V's health: nothing, politely.
    public static func StatusLine(sys: ref<CrimeEmpireSystem>) -> String {
        if sys.GetFact("relic_bad") > 0 { return CERelic.Stage(sys) >= 3 ? "Boss is resting. Meetings moved to text." : "Boss is taking the day. Leave a message."; }
        switch CERelic.Stage(sys) {
            case 1: return "Boss is in. Mornings are better.";
            case 2: return "Boss is in, by appointment.";
            case 3: return "Boss sees people one at a time now. Keep it short.";
            case 4: return "Boss is putting things in order.";
        }
        return "";
    }

    // Their first word is a joke, the second a question, the third is neither.
    public static func Notice(id: String, level: Int32) -> String {
        if Equals(id, "brick") {
            if level == 1 { return "Missed a step on those stairs, boss. Your chrome glitching, or was that a dance?"; }
            if level == 2 { return "You were holding up the wall yesterday. Seen fighters stand like that, right before they flatline. What hit you?"; }
            return "Boss, we gotta talk. I've carried enough chooms to a ripper to know the look.";
        }
        if Equals(id, "kenji") {
            if level == 1 { return "You nodded off at a hundred and ninety. Nobody's ever called my driving relaxing, choom."; }
            if level == 2 { return "Three times now you told me to turn where there's no street. Whose Night City were you driving in, V?"; }
            return "Boss, we gotta talk. I'm not starting the engine till you tell me who I've been driving.";
        }
        if Equals(id, "static") {
            if level == 1 { return "Your handshake's got two signatures lately. Roommate in there, or is that new ICE?"; }
            if level == 2 { return "That wasn't a glitch in the feed, V. That was you. What the hell are you running on that chrome?"; }
            return "V, we gotta talk. I ran a trace on that second signal. It's getting louder, and you're getting quieter.";
        }
        if level == 1 { return "You answered a question today nobody had asked. Charming. Not in front of clients, though. Bad for biz."; }
        if level == 2 { return "Clients ask me if you're about to flatline, and I'm out of nice ways to laugh it off. Are you?"; }
        return "Boss, we have to talk. Trust is my whole biz, and I can't move what I haven't been told.";
    }

    // The empire as V leaves it. For the Story page, and in short for a text.
    public static func Report(sys: ref<CrimeEmpireSystem>) -> String {
        let owned = sys.OwnedAll();
        let out = (CEEndgame.IsKingpin(sys) ? "Kingpin of Night City. " : "") + IntToString(ArraySize(owned)) + (ArraySize(owned) == 1 ? " racket, " : " rackets, ") + CERelic.Peace(sys) + ". ";
        let heir = CERelic.Heir(sys);
        if IsDefined(heir) { out += heir.name + " takes the chair. "; }
        else if sys.GetFact("succ_how") == 3 { out += "The chair stays empty, because you said you'd be back. "; }
        else { out += "Nobody was named, and everybody noticed. "; }
        return out + CERelic.WhoKnew(sys);
    }

    private static func Peace(sys: ref<CrimeEmpireSystem>) -> String {
        let angry = 0;
        let gangs = sys.GetGangs();
        for g in gangs { if !sys.IsBroken(g.id) && sys.GetTurfCount(g.id) > 0 && sys.GetPressure(g.id) >= 65 { angry += 1; } }
        return angry == 0 ? "and a quiet street" : (angry == 1 ? "and one gang waiting for you to blink" : "and " + IntToString(angry) + " gangs waiting for you to blink");
    }

    private static func WhoKnew(sys: ref<CrimeEmpireSystem>) -> String {
        let names = "";
        let n = 0;
        let crew = sys.GetCrew();
        for c in crew {
            if sys.IsHired(c.id) && CERelic.Knows(sys, c.id) {
                names += (n > 0 ? ", " : "") + c.name;
                n += 1;
            }
        }
        return n > 0 ? "They knew, and stayed: " + names + "." : "You never told anybody why.";
    }
}

public class CERelicFeature extends CEFeature {
    private let m_testing: Bool;
    private let m_stage: Int32;       // self-test: where the story is
    private let m_wait: Float;

    public static func Notice() -> Int32 { return 1200; }      // a = crew index, b = level
    public static func Caught() -> Int32 { return 1201; }      // a = crew index
    public static func Meds() -> Int32 { return 1202; }        // a = crew index, b = price
    public static func Escort() -> Int32 { return 1203; }      // a = crew index
    public static func Rumour() -> Int32 { return 1204; }      // a = gang index
    public static func Heir() -> Int32 { return 1205; }        // a = crew index, who asks
    public static func Dispute() -> Int32 { return 1206; }     // a = crew index
    public static func Report() -> Int32 { return 1207; }
    public static func Johnny() -> Int32 { return 1208; }      // a = line
    public static func Epilogue() -> Int32 { return 1209; }    // a = which ending
    public static func Covered() -> Int32 { return 1210; }     // a = crew index, b = takings brought over

    public func Owner() -> Int32 { return 12; }

    public func FactKeys(sys: ref<CrimeEmpireSystem>) -> array<String> {
        let keys: array<String> = ["relic_stage", "relic_ready", "relic_bad", "relic_show", "relic_meds", "relic_care", "relic_leak", "relic_force", "relic_end", "relic_epi",
            "disp_who", "disp_at", "disp_end", "succ_how", "succ_who", "succ_asked", "succ_until"];
        let crew = sys.GetCrew();
        for c in crew {
            for part in ["aware_", "relic_know_", "relic_lie_", "relic_said_"] { ArrayPush(keys, part + c.id); }
        }
        let i = 0;
        while i < 10 {
            ArrayPush(keys, "johnny_" + IntToString(i));
            i += 1;
        }
        return keys;
    }

    private func IsOn(sys: ref<CrimeEmpireSystem>) -> Bool { return CERelic.Mode(sys) > 0 && (!sys.IsQuiet() || this.m_testing); }

    private func IsFull(sys: ref<CrimeEmpireSystem>) -> Bool { return CERelic.Mode(sys) == 2; }

    // The one way to the game's state. The self-test never gets past it.
    private func StageNow(sys: ref<CrimeEmpireSystem>) -> Int32 {
        if sys.IsQuiet() { return this.m_stage; }
        let forced = sys.GetFact("relic_force");
        return forced > 0 ? forced - 1 : CERelic.StoryStage(sys);
    }

    private func CrewAt(sys: ref<CrimeEmpireSystem>, i: Int32) -> ref<CECrew> {
        let crew = sys.GetCrew();
        return i >= 0 && i < ArraySize(crew) ? crew[i] : null;
    }

    // ---- the story moves on -------------------------------------------------------

    public func WorldTick(world: ref<CrimeEmpireWorld>, sys: ref<CrimeEmpireSystem>, player: ref<PlayerPuppet>, dt: Float) -> Void {
        if !this.IsOn(sys) { return; }
        this.m_wait += dt;
        if this.m_wait < CERelicConfig.LookSeconds() { return; }
        this.m_wait = 0.0;
        this.Look(sys);
        this.Endings(sys);
        if sys.GetFact("relic_show") > 0 && this.CanShow(world, player) {
            sys.SetFact("relic_show", 0);
            this.Episode(sys, player);
        }
    }

    // A lie lasts until things get worse. Lieutenants whom V deceived see it then.
    private func Look(sys: ref<CrimeEmpireSystem>) -> Void {
        let now = this.StageNow(sys);
        let before = sys.GetFact("relic_stage");
        if now == before && sys.GetFact("relic_ready") > 0 { return; }
        sys.SetFact("relic_ready", 1);
        sys.SetFact("relic_stage", now);
        if now <= before { return; }
        let crew = sys.GetCrew();
        let i = 0;
        while i < ArraySize(crew) {
            let id = crew[i].id;
            if sys.IsHired(id) && sys.GetFact("relic_lie_" + id) > 0 {
                sys.SetFact("relic_lie_" + id, 0);
                if this.IsFull(sys) { sys.AddLoyalty(id, CERelicConfig.Caught()); }
                sys.SetFact("aware_" + id, Max(CERelic.Aware(sys, id), CERelicConfig.AwareToTalk()));
                CEPhone.Send(sys, CERelicFeature.Caught(), i, 0);
            }
            i += 1;
        }
        if now == 4 { this.Say(sys, 9); }
    }

    // Embers is behind V, or an ending is running: the last word on the empire.
    private func Endings(sys: ref<CrimeEmpireSystem>) -> Void {
        if sys.IsQuiet() || !CEStanding.Started(sys) { return; }
        if sys.GetFact("relic_end") == 0 && CERelic.IsPastEmbers(sys) {
            sys.SetFact("relic_end", 1);
            CEPhone.Send(sys, CERelicFeature.Report(), 0, 0);
        }
        if sys.GetFact("relic_epi") > 0 { return; }
        let ending = this.EndingNow(sys);
        if ending > 0 {
            sys.SetFact("relic_epi", ending);
            CEPhone.Send(sys, CERelicFeature.Epilogue(), ending, 0);
        }
    }

    // 1 Arasaka's, 2 the nomads', 3 the legend's, 4 Johnny kept the body, 5 the surgery in Langley; 0 while none runs.
    private func EndingNow(sys: ref<CrimeEmpireSystem>) -> Int32 {
        let journal = GameInstance.GetJournalManager(sys.GetGameInstance());
        let context: JournalRequestContext;
        context.stateFilter.active = true;
        let quests: array<wref<JournalEntry>>;
        journal.GetQuests(context, quests);
        for q in quests {
            let id = q.GetId();
            if StrBeginsWith(id, "q201") { return 1; }
            if StrBeginsWith(id, "q202") { return 2; }
            if StrBeginsWith(id, "q203") { return 3; }
            if StrBeginsWith(id, "q204") { return 4; }
            if StrBeginsWith(id, "q307") { return 5; }
        }
        return 0;
    }

    // Not in a fight, a car or a conversation.
    private func CanShow(world: ref<CrimeEmpireWorld>, player: ref<PlayerPuppet>) -> Bool {
        return StrLen(world.GetStatus()) == 0 && !player.IsInCombat() && !player.IsDead() && PlayerPuppet.GetSceneTier(player) <= 1
            && !VehicleComponent.IsMountedToVehicle(player.GetGame(), player);
    }

    public static func EffectName(stage: Int32) -> CName {
        if stage >= 4 { return n"johnny_sickness_lvl3"; }
        return stage >= 3 ? n"johnny_sickness_lvl2" : n"johnny_sickness_lvl1";
    }

    // A few seconds of what the game itself shows for it. An effect, not a status, so
    // nothing of it can stay behind in a save.
    private func Episode(sys: ref<CrimeEmpireSystem>, player: ref<PlayerPuppet>) -> Void {
        let effect = CERelicFeature.EffectName(CERelic.Stage(sys));
        GameObjectEffectHelper.StartEffectEvent(player, effect, false);
        let later = new CERelicOver();
        later.player = player;
        later.effect = effect;
        GameInstance.GetDelaySystem(player.GetGame()).DelayCallback(later, 2.0 + Cast<Float>(CERelic.Stage(sys)), false);
        sys.Debug("relic: an episode, " + NameToString(effect));
    }

    // ---- a day --------------------------------------------------------------------------

    public func RunDay(sys: ref<CrimeEmpireSystem>, day: Int32) -> Void {
        if !this.IsOn(sys) { return; }
        this.Look(sys);
        let stage = CERelic.Stage(sys);
        sys.SetFact("relic_bad", 0);
        if stage == 0 || !CEStanding.Started(sys) { return; }
        this.BadDay(sys, stage);
        this.Watch(sys, day, stage);
        this.Speak(sys, stage);
        this.Care(sys, day, stage);
        if this.IsFull(sys) {
            this.Leak(sys, day, stage);
            this.RunDispute(sys, day, stage);
        }
        this.AskForHeir(sys, stage);
        if sys.GetFact("johnny_0") == 0 { this.Say(sys, 0); }
    }

    private func BadDay(sys: ref<CrimeEmpireSystem>, stage: Int32) -> Void {
        let chance = CERelicConfig.BadDay() * stage;
        if CEEndgame.Has(sys, "cure") { chance /= 2; }
        if CERelic.IsTreated(sys) || !sys.Happens(Cast<Float>(chance) / 100.0) { return; }
        sys.SetFact("relic_bad", 1);
        sys.SetFact("relic_show", 1);
        let who = CERelic.Coverer(sys);
        let takings = sys.GetTakings();
        if !IsDefined(who) {
            sys.Notify("You lost most of the day. Static, and somebody else's memories.");
            return;
        }
        // They mind the shop: the takings come over, and nobody hears why V didn't.
        if takings > 0 && sys.GiveMoney(takings) { sys.SetTakings(0); } else { takings = 0; }
        CEPhone.Send(sys, CERelicFeature.Covered(), CECrewRules.IndexOf(sys, who.id), takings);
    }

    // What they see for themselves. Mara reads the signal and Brick the body; Kenji only
    // sees V in the car. Whoever is at V's side sees more.
    private func Watch(sys: ref<CrimeEmpireSystem>, day: Int32, stage: Int32) -> Void {
        let crew = sys.GetCrew();
        for c in crew {
            if CECrewRules.IsAround(sys, c.id) && !CERelic.Knows(sys, c.id) {
                let gain = stage + (Equals(c.id, "static") ? 3 : (Equals(c.id, "kenji") ? 1 : 2));
                if Equals(CECrewRules.With(sys), c.id) { gain += Equals(c.id, "kenji") ? 6 : 3; }
                if sys.GetFact("checkin_" + c.id) >= day { gain += 2; }
                sys.SetFact("aware_" + c.id, Clamp(CERelic.Aware(sys, c.id) + gain, 0, 100));
                if this.IsFull(sys) && day % CERelicConfig.ConcealDays() == 0 && CERelic.Aware(sys, c.id) >= CERelicConfig.AwareToTalk() && sys.GetLoyalty(c.id) > CERelicConfig.ConcealFloor() {
                    sys.AddLoyalty(c.id, -1);
                }
            }
        }
    }

    // One word per stage from each, and one of them a day.
    private func Speak(sys: ref<CrimeEmpireSystem>, stage: Int32) -> Void {
        let level = Min(stage, 3);
        let crew = sys.GetCrew();
        let i = 0;
        while i < ArraySize(crew) {
            let id = crew[i].id;
            if CECrewRules.IsAround(sys, id) && !CERelic.Knows(sys, id) && sys.GetFact("relic_said_" + id) < stage && sys.GetFact("relic_lie_" + id) == 0
                && CERelic.Aware(sys, id) >= CERelicConfig.NoticeAt() * level {
                sys.SetFact("relic_said_" + id, stage);
                CEPhone.Drop(sys, CERelicFeature.Notice(), i);
                CEPhone.Send(sys, CERelicFeature.Notice(), i, level);
                return;
            }
            i += 1;
        }
    }

    // Those who know look after V: something for the static, or their company.
    private func Care(sys: ref<CrimeEmpireSystem>, day: Int32, stage: Int32) -> Void {
        if stage < 2 || day < sys.GetFact("relic_care") || CERelic.IsTreated(sys) { return; }
        let list: array<Int32>;
        let crew = sys.GetCrew();
        let i = 0;
        while i < ArraySize(crew) {
            if CECrewRules.IsAround(sys, crew[i].id) && CERelic.Knows(sys, crew[i].id) && sys.GetLoyalty(crew[i].id) >= CEConfig.LoyaltyStart() { ArrayPush(list, i); }
            i += 1;
        }
        let n = ArraySize(list);
        if n == 0 { return; }
        let who = list[(day / CERelicConfig.CareWait()) % n];
        sys.SetFact("relic_care", day + CERelicConfig.CareWait());
        let ride = (day / CERelicConfig.CareWait()) % 2 == 1 && StrLen(CECrewRules.WhyNotCome(sys, crew[who].id, true)) == 0;
        if ride {
            CEPhone.Send(sys, CERelicFeature.Escort(), who, 0);
        } else {
            CEPhone.Send(sys, CERelicFeature.Meds(), who, sys.Price(CERelicConfig.MedsPrice() * stage));
        }
    }

    // ---- it gets out --------------------------------------------------------------------

    private func Average(sys: ref<CrimeEmpireSystem>) -> Int32 {
        let sum = 0;
        let n = 0;
        let crew = sys.GetCrew();
        for c in crew {
            if sys.IsHired(c.id) {
                sum += sys.GetLoyalty(c.id);
                n += 1;
            }
        }
        return n > 0 ? sum / n : 0;
    }

    private func Leak(sys: ref<CrimeEmpireSystem>, day: Int32, stage: Int32) -> Void {
        if CERelic.IsLeaked(sys) || this.Average(sys) >= CERelicConfig.SealedAt() { return; }
        let crew = sys.GetCrew();
        for c in crew {
            if sys.IsRestless(c.id) && CERelic.Aware(sys, c.id) >= CERelicConfig.AwareToTalk() && sys.Happens(Cast<Float>(CERelicConfig.LeakChance() * stage) / 100.0) {
                this.StartLeak(sys, day);
                return;
            }
        }
    }

    private func StartLeak(sys: ref<CrimeEmpireSystem>, day: Int32) -> Void {
        sys.SetFact("relic_leak", day + CERelicConfig.LeakDays() + 1);
        let g = sys.HottestGang();
        if IsDefined(g) && !sys.IsBroken(g.id) { CEPhone.Send(sys, CERelicFeature.Rumour(), sys.GangIndex(g.id), 0); }
        sys.Notify("Somebody talked. The gangs have heard you're not well.");
    }

    // ---- who is fit to run things -----------------------------------------------------------

    private func EndDispute(sys: ref<CrimeEmpireSystem>) -> Void {
        CEPhone.Drop(sys, CERelicFeature.Dispute(), sys.GetFact("disp_who") - 1);
        for key in ["disp_who", "disp_at", "disp_end"] { sys.SetFact(key, 0); }
    }

    private func RunDispute(sys: ref<CrimeEmpireSystem>, day: Int32, stage: Int32) -> Void {
        if sys.GetFact("disp_who") > 0 {
            let id = CERelic.Disputing(sys);
            if StrLen(id) == 0 || !sys.IsOwned(CERelic.DisputedRacket(sys)) {
                this.EndDispute(sys);
            } else if day >= sys.GetFact("disp_end") - 1 {
                this.Decide(sys, day, id);
            }
            return;
        }
        if stage < 2 { return; }
        let crew = sys.GetCrew();
        let i = 0;
        while i < ArraySize(crew) {
            let id = crew[i].id;
            if CECrewRules.IsAround(sys, id) && sys.GetLoyalty(id) < CERelicConfig.DisputeBelow() && (CERelic.Knows(sys, id) || CERelic.Aware(sys, id) >= CERelicConfig.AwareToDispute())
                && sys.Happens(Cast<Float>(CERelicConfig.DisputeChance()) / 100.0) {
                this.StartDispute(sys, day, i);
                return;
            }
            i += 1;
        }
    }

    // They want V's best earner, and take half of it meanwhile.
    private func StartDispute(sys: ref<CrimeEmpireSystem>, day: Int32, who: Int32) -> Bool {
        let best: ref<CEBusiness>;
        let open = sys.OwnedOpen();
        for b in open { if !IsDefined(best) || sys.IncomeFor(b, sys.GetLevel(b.id)) > sys.IncomeFor(best, sys.GetLevel(best.id)) { best = b; } }
        if !IsDefined(best) { return false; }
        sys.SetFact("disp_who", who + 1);
        sys.SetFact("disp_at", sys.BusinessIndex(best.id) + 1);
        sys.SetFact("disp_end", day + CERelicConfig.DisputeDays() + 1);
        CEPhone.Send(sys, CERelicFeature.Dispute(), who, 0);
        this.Say(sys, 5);
        return true;
    }

    // Nobody settled it. A coup is when they succeed; one loyal lieutenant is enough that they don't.
    private func Decide(sys: ref<CrimeEmpireSystem>, day: Int32, id: String) -> Void {
        let c = sys.FindCrew(id);
        let b = sys.FindBusiness(CERelic.DisputedRacket(sys));
        let other: ref<CECrew>;
        let crew = sys.GetCrew();
        for one in crew { if !Equals(one.id, id) && sys.IsLoyal(one.id) { other = one; } }
        this.EndDispute(sys);
        if sys.GetLoyalty(id) >= CERelicConfig.DisputeBelow() {
            sys.Notify(c.name + " let it go. You run this, and they said so.");
        } else if IsDefined(other) {
            sys.AddLoyalty(id, 10);
            sys.Notify(c.name + " looked around the table for votes. " + other.name + " looked back. It's over.");
        } else {
            sys.CloseFor(b.id, day, 3);
            sys.SetFact("weak_" + b.id, day + CEConfig.WeakDays() + 1);
            sys.Emit("crew_gone", id, 1);
            sys.Dismiss(id);
            sys.Notify("They call it a coup when it works. " + c.name + " left, and the " + b.name + " was stripped to the walls.");
        }
    }

    // 1 the truth, 2 eddies, 3 face them down
    private func Settle(sys: ref<CrimeEmpireSystem>, how: Int32) -> String {
        let id = CERelic.Disputing(sys);
        let c = sys.FindCrew(id);
        if !IsDefined(c) { return "That's settled"; }
        if how == 1 {
            this.Tell(sys, id);
            sys.AddLoyalty(id, 15);
            this.EndDispute(sys);
            sys.Notify(c.name + " heard you out. No more talk about who is fit.");
        } else if how == 2 {
            sys.AddLoyalty(id, 20);
            this.EndDispute(sys);
            sys.Notify(c.name + " took the money and dropped the subject.");
        } else if sys.Roll(0.4 + 0.1 * Cast<Float>(sys.GetRank())) {
            sys.AddLoyalty(id, 10);
            this.EndDispute(sys);
            sys.Notify("You stood up, and " + c.name + " sat down.");
        } else {
            sys.AddLoyalty(id, -8);
            sys.Notify("Your hand shook, and " + c.name + " saw it. This isn't over.");
        }
        return "";
    }

    private func BuyOut(sys: ref<CrimeEmpireSystem>, id: String) -> Int32 {
        let c = sys.FindCrew(id);
        return IsDefined(c) ? sys.BonusCost(c) * 2 : 0;
    }

    // ---- what V says ----------------------------------------------------------------------------

    private func Tell(sys: ref<CrimeEmpireSystem>, id: String) -> Void {
        if CERelic.Knows(sys, id) { return; }
        sys.SetFact("relic_know_" + id, 1);
        sys.SetFact("relic_lie_" + id, 0);
        sys.SetFact("aware_" + id, 100);
        CEPhone.Drop(sys, CERelicFeature.Notice(), CECrewRules.IndexOf(sys, id));
        if this.IsFull(sys) { sys.AddLoyalty(id, CERelicConfig.Confided()); }
        this.Say(sys, 3);
    }

    private func Dodge(sys: ref<CrimeEmpireSystem>, id: String, lie: Bool) -> Void {
        sys.SetFact("aware_" + id, Max(CERelic.Aware(sys, id) - (lie ? CERelicConfig.LieDelay() : CERelicConfig.DeflectDelay()), 0));
        if lie {
            sys.SetFact("relic_lie_" + id, 1);
            this.Say(sys, 4);
        } else if this.IsFull(sys) {
            sys.AddLoyalty(id, CERelicConfig.Deflected());
        }
    }

    // ---- who comes after ----------------------------------------------------------------------------

    private func AskForHeir(sys: ref<CrimeEmpireSystem>, stage: Int32) -> Void {
        if stage < 4 || sys.GetFact("succ_how") > 0 || sys.GetFact("succ_asked") > 0 { return; }
        let best = -1;
        let crew = sys.GetCrew();
        let i = 0;
        while i < ArraySize(crew) {
            let score = sys.GetLoyalty(crew[i].id) + (CERelic.Knows(sys, crew[i].id) ? 100 : 0);
            if sys.IsHired(crew[i].id) && (best < 0 || score > sys.GetLoyalty(crew[best].id) + (CERelic.Knows(sys, crew[best].id) ? 100 : 0)) { best = i; }
            i += 1;
        }
        if best < 0 { return; }
        sys.SetFact("succ_asked", 1);
        CEPhone.Send(sys, CERelicFeature.Heir(), best, 0);
    }

    // how: 1 names lieutenant `who`, 2 nobody, 3 V means to beat it
    private func Name(sys: ref<CrimeEmpireSystem>, how: Int32, who: Int32) -> Void {
        sys.SetFact("succ_how", how);
        sys.SetFact("succ_who", how == 1 ? who + 1 : 0);
        sys.SetFact("succ_until", how == 3 ? sys.GetDay() + CERelicConfig.PromiseDays() + 1 : 0);
        let crew = sys.GetCrew();
        CEPhone.Forget(sys, CERelicFeature.Heir(), -1);
        if this.IsFull(sys) && how < 3 {
            let i = 0;
            while i < ArraySize(crew) {
                if sys.IsHired(crew[i].id) { sys.AddLoyalty(crew[i].id, how == 2 ? CERelicConfig.RefusedLoyalty() : (i == who ? CERelicConfig.HeirLoyalty() : CERelicConfig.JealousLoyalty())); }
                i += 1;
            }
        }
        if how == 1 { sys.Notify("It's " + crew[who].name + ", if it comes to that. Everybody heard you say it."); }
        else if how == 2 { sys.Notify("No name. They'll remember that you wouldn't give one."); }
        else { sys.Notify("You told them you're coming back. For now, they believe it."); }
        this.Say(sys, 6);
    }

    // ---- what they hear ---------------------------------------------------------------------------------

    public func Heard(sys: ref<CrimeEmpireSystem>, event: String, id: String, amount: Int32) -> Void {
        if Equals(event, "crew_gone") {
            // Whoever leaves in anger takes it with them.
            if this.IsOn(sys) && this.IsFull(sys) && amount > 0 && CERelic.Stage(sys) > 0 && CERelic.Aware(sys, id) >= CERelicConfig.AwareToTalk() && !CERelic.IsLeaked(sys) {
                this.StartLeak(sys, sys.GetDay());
            }
            if this.IsOn(sys) && amount == 2 { this.Say(sys, 8); }
            let i = CECrewRules.IndexOf(sys, id);
            if sys.GetFact("disp_who") == i + 1 { this.EndDispute(sys); }
            if sys.GetFact("succ_who") == i + 1 { for key in ["succ_who", "succ_how", "succ_asked"] { sys.SetFact(key, 0); } }
            for part in ["aware_", "relic_know_", "relic_lie_", "relic_said_"] { sys.SetFact(part + id, 0); }
            return;
        }
        if !this.IsOn(sys) { return; }
        if Equals(event, "rank") && amount >= 3 { this.Say(sys, 1); }
        else if Equals(event, "broken") { this.Say(sys, 2); }
        else if Equals(event, "lost") { this.Say(sys, 7); }
    }

    public func Modify(sys: ref<CrimeEmpireSystem>, what: String, id: String, value: Int32) -> Int32 {
        if !this.IsOn(sys) || !this.IsFull(sys) || CERelic.Stage(sys) == 0 { return value; }
        if Equals(what, "income") {
            if Equals(CERelic.DisputedRacket(sys), id) { value /= 2; }
            if CERelic.IsBad(sys) && !IsDefined(CERelic.Coverer(sys)) { value -= sys.Percent(value, CERelicConfig.BadIncome() * CERelic.Stage(sys)); }
        } else if Equals(what, "tribute_cost") || Equals(what, "demand_cost") {
            // Somebody else does the talking, and nobody across the table sees V's hands.
            if CERelic.Covers(sys, "june") || CERelic.Covers(sys, "brick") { value -= sys.Percent(value, CERelicConfig.CoverCut()); }
        } else if Equals(what, "defense") && CERelic.IsBad(sys) {
            let guards = sys.GetGuards(id);
            let loyal = false;
            for c in guards { if sys.IsLoyal(c.id) { loyal = true; } }
            return Max(value + (loyal ? CERelicConfig.CoverDefense() : -CERelicConfig.BadDefense()), 0);
        } else if Equals(what, "pressure_gain") && CERelic.IsLeaked(sys) {
            return value + CERelicConfig.LeakPressure();
        } else if Equals(what, "skill") {
            if Equals(CERelic.Disputing(sys), id) { return value / 2; }
            if sys.GetFact("succ_until") - 1 >= sys.GetDay() { return value + CERelicConfig.PromiseSkill(); }
        }
        return value;
    }

    // ---- Johnny ---------------------------------------------------------------------------------------------

    public static func JohnnyName() -> String { return "Johnny, in your head"; }

    public static func JohnnyLines() -> array<String> {
        return [
            "So that's the plan? Dying, and you go into biz. Corpo to the bone, V. At least klep from somebody who deserves it.",
            "Look at you. A chair, a crew, chooms who stand up when you walk in. I nuked a tower to get rid of a guy with a chair like that.",
            "One gang less. Don't pop the champagne. This city grows them back like mold.",
            "You told one of them. Good. Took me fifty years and a flatline to learn that one.",
            "Smooth. Lied right to their face. Did it to everybody I ever loved. Ask me how that went.",
            "Mutiny! Finally something I know about. Free advice: whichever gonk talks first is the one who's scared.",
            "Picking who gets your stuff. Never did that. Kerry got the band and Rogue got the bill. Do better, samurai.",
            "They klepped a place off you. Take it back or let it go, but quit lying awake over it. There's two of us in here.",
            "Sold out by your own chooms. Welcome to the club, we've got jackets.",
            "Here we are. End of the road, and you built a kingdom on the way. For a gonk with a bullet in the head? Kinda preem. Don't quote me."
        ];
    }

    // Each of them once.
    private func Say(sys: ref<CrimeEmpireSystem>, line: Int32) -> Void {
        if CERelic.Stage(sys) == 0 || sys.GetFact("johnny_" + IntToString(line)) > 0 || !CEStanding.Started(sys) { return; }
        sys.SetFact("johnny_" + IntToString(line), 1);
        CEPhone.Send(sys, CERelicFeature.Johnny(), line, 0);
    }

    // ---- texts ------------------------------------------------------------------------------------------------

    private func Answers(sys: ref<CrimeEmpireSystem>, m: ref<CEMessage>, labels: array<String>, costs: array<Int32>) -> Void {
        if m.answered > 0 {
            if m.answered <= ArraySize(labels) { m.Chosen(labels[m.answered - 1]); }
            return;
        }
        m.days = CERelicConfig.AnswerDays();
        let i = 0;
        while i < ArraySize(labels) {
            m.Reply(labels[i], costs[i]);
            i += 1;
        }
    }

    public func Write(sys: ref<CrimeEmpireSystem>, m: ref<CEMessage>) -> Bool {
        if CERelic.Mode(sys) == 0 { return false; }
        if m.kind == CERelicFeature.Johnny() {
            let lines = CERelicFeature.JohnnyLines();
            if m.a < 0 || m.a >= ArraySize(lines) { return false; }
            m.sender = CERelicFeature.JohnnyName();
            m.text = lines[m.a];
            return true;
        }
        if m.kind == CERelicFeature.Rumour() {
            let gangs = sys.GetGangs();
            if m.a < 0 || m.a >= ArraySize(gangs) || sys.IsBroken(gangs[m.a].id) { return false; }
            m.sender = "gang:" + gangs[m.a].id;
            m.text = CEBossConfig.Rumour(gangs[m.a].id);
            return true;
        }
        if m.kind == CERelicFeature.Report() {
            m.sender = "lookout";
            let heir = CERelic.Heir(sys);
            m.text = (IsDefined(heir) ? heir.name + " has the keys. " : "Nobody has the keys but you. ") + "Whatever you're walking into, choom, we'll keep the lights on. The rest is on the Story page.";
            return true;
        }
        if m.kind == CERelicFeature.Epilogue() {
            m.sender = "Endersité";
            m.text = this.EpilogueText(sys, m.a);
            return true;
        }
        let c = this.CrewAt(sys, m.a);
        if !IsDefined(c) || !sys.IsHired(c.id) { return false; }
        m.sender = "crew:" + c.id;
        if m.kind == CERelicFeature.Notice() {
            if m.answered == 0 && CERelic.Knows(sys, c.id) { return false; }
            m.text = CERelic.Notice(c.id, m.b);
            this.Answers(sys, m, ["Tell them the truth", "Change the subject", "Lie: it's the new chrome"], [0, 0, 0]);
            m.hint = "The truth: they know" + (this.IsFull(sys) ? ", and it brings you closer" : "") + ". Change the subject: they let it go for now. Lie: they let it go too, until they find out.";
            return true;
        }
        if m.kind == CERelicFeature.Caught() {
            m.text = Equals(c.id, "brick")
                ? "New chrome, you said. I asked a ripper. No such chrome. Next time tell me if it's none of my biz. That I can respect."
                : "New chrome, you said. I asked a ripper. No such chrome. Next time tell me it's none of my biz. That I can respect.";
            return true;
        }
        if m.kind == CERelicFeature.Covered() {
            m.text = "Told them you're out of town on biz." + (m.b > 0 ? " I picked up the takings, E$" + CEFormat.Eddies(m.b) + "." : "") + (Equals(c.id, "brick") ? " Nobody asked twice. Sleep easy, choom." : " Nobody asked twice. Sleep.");
            return true;
        }
        if m.kind == CERelicFeature.Meds() {
            m.text = Equals(c.id, "brick")
                ? "Found a ripper who doesn't ask names and has something for the static. Won't fix it. Buys you a few clean days, though."
                : "Found a ripper who doesn't ask names and has something for the static. Won't fix it. Buys you a few clean days.";
            this.Answers(sys, m, ["Send it over", "I'm fine"], [m.b, 0]);
            m.hint = "Send it: no bad days for " + CEFormat.Days(CERelicConfig.MedsDays()) + (this.IsFull(sys) ? ". I'm fine, or no answer: they take it a little hard." : ". I'm fine: nothing changes.");
            return true;
        }
        if m.kind == CERelicFeature.Escort() {
            m.text = "I'm on your six for a while. You don't have to talk. You just don't get to flatline alone.";
            this.Answers(sys, m, ["Get in", "I'm fine"], [0, 0]);
            m.hint = "Get in: they come along and fight beside you. I'm fine: they stay where they are.";
            return true;
        }
        if m.kind == CERelicFeature.Heir() {
            if m.answered == 0 && sys.GetFact("succ_how") > 0 { return false; }
            m.text = "Before you delta for Embers: say you don't come back. Who sits in your chair? They're all gonna ask me.";
            this.Answers(sys, m, ["You do", "Nobody. Stop asking", "I'm coming back"], [0, 0, 0]);
            m.hint = "You do: " + c.name + " runs it after you" + (this.IsFull(sys)
                ? "; the others are a little jealous. Nobody: all of them mind. Coming back: they believe you for " + CEFormat.Days(CERelicConfig.PromiseDays()) + "."
                : ". Nobody, or coming back: no name is given.");
            return true;
        }
        if m.kind == CERelicFeature.Dispute() {
            if m.answered == 0 && !Equals(CERelic.Disputing(sys), c.id) { return false; }
            let b = sys.FindBusiness(CERelic.DisputedRacket(sys));
            if Equals(c.id, "brick") && IsDefined(b) {
                m.text = "You're glitching, V. You're not capable of running this op, and I'm done covering for it. The " + b.name + " answers to me until *someone* shows me they can.";
            } else {
                m.text = "You're glitching, V. You can't run this, and I'm done covering for it." + (IsDefined(b) ? " The " + b.name + " answers to me until somebody shows me different." : "");
            }
            this.Answers(sys, m, ["Tell them the truth", "Buy them out", "Face them down"], [0, this.BuyOut(sys, c.id), 0]);
            if m.answered == 0 { m.days = CERelicConfig.DisputeDays(); }
            m.hint = "The truth: they learn about the Relic and back down. Buy them out: they drop it for money. Face them down: free, but it may not work; your rank helps.";
            return true;
        }
        return false;
    }

    private func EpilogueText(sys: ref<CrimeEmpireSystem>, ending: Int32) -> String {
        let heir = CERelic.Heir(sys);
        let who = IsDefined(heir) ? heir.name + " runs it now" : "Nobody runs it now, and everybody tries";
        if CEEndgame.IsKingpin(sys) { who = "Kingpin of Night City, they still say. " + who; }
        if ending == 1 { return who + ". There's a light on in orbit, and we tell people it's you."; }
        if ending == 2 { return who + ". Send a postcard from wherever the road goes."; }
        if ending == 3 { return who + ". Your table at the Afterlife stays free. So does your chair here."; }
        if ending == 4 { return who + ". Somebody with your face got on a bus. They paid the crew a year ahead and didn't say why."; }
        return who + ". You were gone two years. The street has a new name for you, and it's a kind one.";
    }

    public func Answered(sys: ref<CrimeEmpireSystem>, m: ref<CEMessage>, choice: Int32) -> String {
        let c = this.CrewAt(sys, m.a);
        if m.kind == CERelicFeature.Notice() {
            if choice == 0 { this.Tell(sys, c.id); } else { this.Dodge(sys, c.id, choice == 2); }
        } else if m.kind == CERelicFeature.Meds() {
            if choice == 0 {
                sys.SetFact("relic_meds", sys.GetDay() + CERelicConfig.MedsDays() + 1);
                sys.SetFact("relic_bad", 0);
                sys.SetFact("relic_show", 0);
            }
            if this.IsFull(sys) { sys.AddLoyalty(c.id, choice == 0 ? CERelicConfig.MedsLoyalty() : CERelicConfig.RefusedCare()); }
        } else if m.kind == CERelicFeature.Escort() {
            if choice == 0 {
                let why = CECrewRules.WhyNotCome(sys, c.id, true);
                if StrLen(why) > 0 { return why; }
                CECrewRules.Join(sys, c.id);
            }
            if this.IsFull(sys) { sys.AddLoyalty(c.id, choice == 0 ? 3 : -2); }
        } else if m.kind == CERelicFeature.Heir() {
            this.Name(sys, choice + 1, m.a);
        } else if m.kind == CERelicFeature.Dispute() {
            return this.Settle(sys, choice + 1);
        }
        return "";
    }

    // Silence is an answer too.
    public func Ignored(sys: ref<CrimeEmpireSystem>, m: ref<CEMessage>) -> Void {
        let c = this.CrewAt(sys, m.a);
        if !IsDefined(c) || !this.IsFull(sys) { return; }
        if m.kind == CERelicFeature.Notice() || m.kind == CERelicFeature.Meds() { sys.AddLoyalty(c.id, CERelicConfig.RefusedCare()); }
    }

    // ---- pages ----------------------------------------------------------------------------------------------------

    public func Alerts(sys: ref<CrimeEmpireSystem>) -> array<String> {
        let out: array<String>;
        let c = sys.FindCrew(CERelic.Disputing(sys));
        if IsDefined(c) {
            ArrayPush(out, c.name + " says you're not fit to run things. " + CEFormat.Days(Max(sys.GetFact("disp_end") - 1 - sys.GetDay(), 1)) + " to settle it: People > Crew.");
        }
        return out;
    }

    public func Rows(sys: ref<CrimeEmpireSystem>, page: String) -> array<ref<CERow>> {
        let rows: array<ref<CERow>>;
        if Equals(page, "testing") {
            let row = CERow.Make("The Relic", "Stage " + IntToString(sys.GetFact("relic_stage")) + (sys.GetFact("relic_force") > 0 ? ", set here" : ", from the story"), 0)
                .Button("Next stage", "force", sys.GetFact("relic_stage") < CERelicConfig.Stages())
                .Button("Back to the story's own", "unforce", sys.GetFact("relic_force") > 0)
                .Button("An episode", "episode", true)
                .Button("A dispute", "dispute", StrLen(CERelic.Disputing(sys)) == 0 && sys.HiredCount() > 0);
            ArrayPush(rows, row);
            return rows;
        }
        let stage = CERelic.Stage(sys);
        if stage == 0 || !CEStanding.Started(sys) { return rows; }
        if Equals(page, "ops") {
            ArrayPush(rows, CERow.Make(CERelic.StatusLine(sys), CERelic.IsLeaked(sys) ? "People are talking about you. The gangs push harder while they do." : "", CERelic.IsLeaked(sys) ? 2 : 0));
        } else if Equals(page, "crew") {
            this.CrewRows(sys, stage, rows);
        } else if Equals(page, "story") && stage >= 4 {
            ArrayPush(rows, CERow.Make("If this is where it ends", CERelic.Report(sys), 0));
        }
        return rows;
    }

    private func CrewRows(sys: ref<CrimeEmpireSystem>, stage: Int32, out rows: array<ref<CERow>>) -> Void {
        let who = sys.FindCrew(CERelic.Disputing(sys));
        let crew = sys.GetCrew();
        if IsDefined(who) {
            let b = sys.FindBusiness(CERelic.DisputedRacket(sys));
            let cost = this.BuyOut(sys, who.id);
            ArrayPush(rows, CERow.Make(who.name + " says you're not fit to run things.", "Keeps half of what the " + (IsDefined(b) ? b.name : "racket") + " earns until it's settled.", 3)
                .Button("Tell them the truth", "settle:1", true)
                .Button("Buy them out (E$" + CEFormat.Eddies(cost) + ")", "settle:2", sys.GetMoney() >= cost)
                .Button("Face them down", "settle:3", true));
        }
        if stage >= 4 && sys.HiredCount() > 0 {
            let heir = CERelic.Heir(sys);
            let how = sys.GetFact("succ_how");
            if how == 0 {
                let row = CERow.Make("If you don't come back", this.IsFull(sys) ? "Whoever you name grows closer; the others don't like it." : "", 2);
                let i = 0;
                while i < ArraySize(crew) {
                    if sys.IsHired(crew[i].id) { row.Button(StrBeforeFirst(crew[i].name, " "), "heir:" + IntToString(i), true); }
                    i += 1;
                }
                ArrayPush(rows, row.Button("Nobody", "heir:nobody", true).Button("I'm coming back", "heir:back", true));
            } else {
                ArrayPush(rows, CERow.Make(IsDefined(heir) ? heir.name + " takes the chair if you don't come back." : (how == 3 ? "You told them you're coming back." : "You named nobody."), "", 0));
            }
        }
        for c in crew {
            if sys.IsHired(c.id) {
                if CERelic.Knows(sys, c.id) {
                    ArrayPush(rows, CERow.Make(c.name + " knows about the Relic.", CERelic.Covers(sys, c.id) ? "Covers for you on the bad days." : this.WhyNotCover(sys, c.id), 1));
                } else {
                    let aware = CERelic.Aware(sys, c.id);
                    ArrayPush(rows, CERow.Make(c.name + (aware >= CERelicConfig.AwareToTalk() ? " knows something is wrong." : (aware >= CERelicConfig.NoticeAt() ? " has noticed something." : " hasn't noticed anything.")), "", aware >= CERelicConfig.AwareToTalk() ? 2 : 0)
                        .Button("Tell them", "tell:" + c.id, true));
                }
            }
        }
    }

    // What is missing before this one would cover for V.
    private func WhyNotCover(sys: ref<CrimeEmpireSystem>, id: String) -> String {
        if !this.IsFull(sys) { return ""; }
        if sys.GetBaseSteps() == 0 { return "Would cover for you, with a headquarters to do it from."; }
        if !CEErrands.IsDone(sys, id) { return "Would cover for you, once you've been there for them."; }
        return "Would cover for you, if they were loyal enough (" + IntToString(sys.GetLoyalty(id)) + " of " + IntToString(CEConfig.LoyaltyLoyal()) + ").";
    }

    public func Command(sys: ref<CrimeEmpireSystem>, command: String) -> String {
        if StrBeginsWith(command, "tell:") {
            let c = sys.FindCrew(StrAfterFirst(command, ":"));
            if !IsDefined(c) || !sys.IsHired(c.id) { return "Not on the crew"; }
            this.Tell(sys, c.id);
            sys.Notify(c.name + " listened to all of it, and didn't get up.");
            return "";
        }
        if StrBeginsWith(command, "settle:") {
            let how = StringToInt(StrAfterFirst(command, ":"));
            if how == 2 && !sys.TakeMoney(this.BuyOut(sys, CERelic.Disputing(sys))) { return "Not enough eddies"; }
            return this.Settle(sys, how);
        }
        if StrBeginsWith(command, "heir:") {
            let who = StrAfterFirst(command, ":");
            if sys.GetFact("succ_how") > 0 { return "You've said what you had to say"; }
            if Equals(who, "nobody") { this.Name(sys, 2, 0); }
            else if Equals(who, "back") { this.Name(sys, 3, 0); }
            else {
                let c = this.CrewAt(sys, StringToInt(who));
                if !IsDefined(c) || !sys.IsHired(c.id) { return "Not on the crew"; }
                this.Name(sys, 1, StringToInt(who));
            }
            return "";
        }
        if Equals(command, "force") {
            sys.SetFact("relic_force", Min(sys.GetFact("relic_stage") + 1, CERelicConfig.Stages()) + 1);
            this.Look(sys);
            return "";
        }
        if Equals(command, "unforce") {
            sys.SetFact("relic_force", 0);
            this.Look(sys);
            return "";
        }
        if Equals(command, "episode") {
            let player = sys.Player();
            if IsDefined(player) && !sys.IsQuiet() { this.Episode(sys, player); }
            return "";
        }
        if Equals(command, "dispute") {
            let crew = sys.GetCrew();
            let i = 0;
            while i < ArraySize(crew) {
                if CECrewRules.IsAround(sys, crew[i].id) { return this.StartDispute(sys, sys.GetDay(), i) ? "" : "You run no racket to argue about"; }
                i += 1;
            }
            return "Nobody is around";
        }
        return "Unknown command";
    }

    public func CallOff(sys: ref<CrimeEmpireSystem>) -> Void { this.EndDispute(sys); }

    public func TestStage(sys: ref<CrimeEmpireSystem>, state: Int32) -> Void {
        let crew = sys.GetCrew();
        sys.SetFact("relic_stage", 4);
        sys.SetFact("relic_leak", state == 3 ? sys.GetDay() + 5 : 0);
        for c in crew { sys.SetFact("relic_know_" + c.id, state == 2 ? 1 : 0); }
        if state == 3 {
            sys.SetFact("relic_bad", 1);
            sys.SetFact("disp_who", 3);
            sys.SetFact("disp_at", sys.BusinessIndex("jpt_pachinko") + 1);
            sys.SetFact("disp_end", sys.GetDay() + 5);
        }
    }

    // ---- self-test ----------------------------------------------------------------------------------------------------

    public func Tests() -> array<ref<CETest>> {
        return [
            CETest.Of("relic.texts.rules", "story phone format"),
            CETest.Of("relic.stage.rules", "story phone"),
            CETest.Of("relic.notice.rules", "story phone crew"),
            CETest.Of("relic.lie.rules", "story phone crew"),
            CETest.Of("relic.late.rules", "story phone crew"),
            CETest.Of("relic.cover.rules", "story crew money"),
            CETest.Of("relic.care.rules", "story crew money"),
            CETest.Of("relic.leak.rules", "story crew gangs"),
            CETest.Of("relic.dispute.rules", "story crew"),
            CETest.Of("relic.heir.rules", "story crew"),
            CETest.Of("relic.modes.rules", "story"),
            CETest.Of("relic.blank.rules", "story"),
            CETest.Of("relic.sources.world", "story"),
            CETest.Of("relic.episode.world", "story"),
            CETest.Of("relic.month.world", "story crew phone gigs")
        ];
    }

    public func SelfTest(sys: ref<CrimeEmpireSystem>, name: String) -> Void {
        if !StrBeginsWith(name, "relic.") { return; }
        let s = sys.GetSettings();
        let mode = s.relicMode;
        s.relicMode = CERelicMode.Full;
        this.m_testing = true;
        this.m_stage = 0;
        sys.SetFact("lvl_kabuki_bd", 1);
        if Equals(name, "relic.texts.rules") { this.TestTexts(sys); }
        else if Equals(name, "relic.stage.rules") { this.TestStages(sys); }
        else if Equals(name, "relic.notice.rules") { this.TestNotice(sys); }
        else if Equals(name, "relic.lie.rules") { this.TestLie(sys); }
        else if Equals(name, "relic.late.rules") { this.TestLate(sys); }
        else if Equals(name, "relic.cover.rules") { this.TestCover(sys); }
        else if Equals(name, "relic.care.rules") { this.TestCare(sys); }
        else if Equals(name, "relic.leak.rules") { this.TestLeak(sys); }
        else if Equals(name, "relic.dispute.rules") { this.TestDispute(sys); }
        else if Equals(name, "relic.heir.rules") { this.TestHeir(sys); }
        else if Equals(name, "relic.modes.rules") { this.TestModes(sys); }
        else if Equals(name, "relic.blank.rules") { this.CheckBlank(sys, "relic"); }
        this.m_testing = false;
        this.m_stage = 0;
        s.relicMode = mode;
    }

    private func Texts(sys: ref<CrimeEmpireSystem>, kind: Int32) -> Int32 {
        let n = 0;
        let list = CEPhone.Messages(sys);
        for m in list { if m.kind == kind { n += 1; } }
        return n;
    }

    // Days of this feature alone, with every roll failing.
    private func Days(sys: ref<CrimeEmpireSystem>, n: Int32) -> Void {
        sys.TestForce(1);
        while n > 0 {
            sys.SetFact("eday", sys.GetDay() + 1);
            this.RunDay(sys, sys.GetDay());
            n -= 1;
        }
        sys.TestForce(0);
    }

    private func TestTexts(sys: ref<CrimeEmpireSystem>) -> Void {
        let bad = "";
        let seen: array<String>;
        let crew = sys.GetCrew();
        for c in crew {
            for level in [1, 2, 3] {
                let text = CERelic.Notice(c.id, level);
                if StrLen(text) == 0 || StrLen(text) > 160 || ArrayContains(seen, text) { bad += " " + c.id + IntToString(level); }
                ArrayPush(seen, text);
            }
        }
        let lines = CERelicFeature.JohnnyLines();
        for line in lines { if StrLen(line) > 160 { bad += " Johnny: " + StrLeft(line, 20); } }
        for ending in [1, 2, 3, 4, 5] { if StrLen(this.EpilogueText(sys, ending)) > 200 { bad += " ending " + IntToString(ending); } }
        sys.Check(Equals(bad, "") && ArraySize(lines) == 10, "relic: every lieutenant has their own words, and all of them fit" + bad);
    }

    private func TestStages(sys: ref<CrimeEmpireSystem>) -> Void {
        sys.SetFact("crew_static", 1);
        this.Days(sys, 20);
        let quiet = CEPhone.Messages(sys);
        sys.Check(CERelic.Stage(sys) == 0 && ArraySize(quiet) == 0 && CERelic.Aware(sys, "static") == 0, "relic: before the story gets there, nothing");
        this.m_stage = 1;
        this.Days(sys, 1);
        let first = CERelic.StatusLine(sys);
        sys.Check(CERelic.Stage(sys) == 1 && this.Texts(sys, CERelicFeature.Johnny()) == 1, "relic: then it follows the story, and Johnny has something to say");
        this.m_stage = 3;
        this.Days(sys, 1);
        let rows = this.Rows(sys, "ops");
        sys.Check(ArraySize(rows) == 1 && !Equals(first, rows[0].text), "relic: Endersité words it differently as it gets worse");
        this.Days(sys, 1);
        sys.Check(this.Texts(sys, CERelicFeature.Johnny()) == 1, "relic: Johnny says each thing once");
    }

    private func TestNotice(sys: ref<CrimeEmpireSystem>) -> Void {
        for id in ["brick", "kenji", "static"] { sys.SetFact("crew_" + id, 1); }
        this.m_stage = 1;
        this.Days(sys, 3);
        sys.Check(CERelic.Aware(sys, "static") > CERelic.Aware(sys, "brick") && CERelic.Aware(sys, "brick") > CERelic.Aware(sys, "kenji"), "relic: the netrunner sees it first, the driver last");
        this.Days(sys, 30);
        sys.Check(sys.GetFact("relic_said_static") == 1 && sys.GetFact("relic_said_kenji") == 1 && this.Texts(sys, CERelicFeature.Notice()) == 3, "relic: each has one word to say about it at a stage");
        sys.Check(sys.GetLoyalty("static") < CEConfig.LoyaltyStart(), "relic: and V's silence costs trust");
        let before = sys.GetLoyalty("brick");
        this.Command(sys, "tell:brick");
        sys.Check(CERelic.Knows(sys, "brick") && sys.GetLoyalty("brick") == before + CERelicConfig.Confided(), "relic: the truth earns some");
        this.m_stage = 2;
        this.Days(sys, 1);
        this.Days(sys, 3);
        let m = CEPhone.Find(sys, CERelicFeature.Notice(), 2);
        sys.Check(IsDefined(m) && m.b == 2 && !IsDefined(CEPhone.Find(sys, CERelicFeature.Notice(), 0)), "relic: the next stage brings the question, but not from one who knows");
        let aware = CERelic.Aware(sys, "static");
        sys.Check(Equals(CEPhone.Answer(sys, m.slot, 1), "") && CERelic.Aware(sys, "static") == aware - CERelicConfig.DeflectDelay() && !CERelic.Knows(sys, "static"), "relic: changing the subject buys time");
    }

    private func TestLie(sys: ref<CrimeEmpireSystem>) -> Void {
        sys.SetFact("crew_static", 1);
        this.m_stage = 1;
        this.Days(sys, 6);
        let m = CEPhone.Find(sys, CERelicFeature.Notice(), 2);
        let before = sys.GetLoyalty("static");
        sys.Check(IsDefined(m) && Equals(CEPhone.Answer(sys, m.slot, 2), "") && sys.GetLoyalty("static") == before, "relic: a lie costs nothing today");
        this.Days(sys, 2);
        sys.Check(this.Texts(sys, CERelicFeature.Caught()) == 0, "relic: and holds while nothing changes");
        before = sys.GetLoyalty("static");
        this.m_stage = 2;
        this.Look(sys);
        sys.Check(this.Texts(sys, CERelicFeature.Caught()) == 1 && sys.GetLoyalty("static") == before + CERelicConfig.Caught() && sys.GetFact("relic_lie_static") == 0, "relic: until it gets worse, and then it costs more than the truth");
        this.Look(sys);
        sys.Check(this.Texts(sys, CERelicFeature.Caught()) == 1, "relic: caught once");
    }

    // Installed with the story almost over.
    private func TestLate(sys: ref<CrimeEmpireSystem>) -> Void {
        sys.SetFact("crew_june", 1);
        this.m_stage = 3;
        this.Days(sys, 1);
        sys.Check(this.Texts(sys, CERelicFeature.Notice()) == 0, "relic: installed late, nobody knows at once");
        this.Days(sys, 25);
        let m = CEPhone.Find(sys, CERelicFeature.Notice(), 3);
        sys.Check(this.Texts(sys, CERelicFeature.Notice()) == 1 && sys.GetFact("relic_said_june") == 3, "relic: one word for where things are, and none for what was missed");
    }

    private func TestCover(sys: ref<CrimeEmpireSystem>) -> Void {
        sys.SetFact("crew_june", 1);
        this.m_stage = 2;
        this.Look(sys);
        let tribute = sys.GetTributeCost("tyger");
        sys.SetFact("loyal_june", 96);
        sys.SetFact("relic_know_june", 1);
        sys.Check(!CERelic.Covers(sys, "june"), "relic: loyal and told is not enough to cover for V");
        sys.SetFact("err_done_june", 1);
        sys.Check(!CERelic.Covers(sys, "june"), "relic: nor is being there for them");
        sys.SetFact("base_id", sys.BusinessIndex("kabuki_bd") + 1);
        sys.SetFact("base_lvl", 1);
        sys.Check(CERelic.Covers(sys, "june") && sys.GetTributeCost("tyger") == tribute - tribute * 10 / 100, "relic: with a headquarters it is, and they do V's haggling");
        let b = sys.FindBusiness("kabuki_bd");
        let income = sys.DayIncome(b);
        sys.SetTakings(700);
        let money = sys.GetMoney();
        sys.TestForce(2);
        this.BadDay(sys, 2);
        sys.TestForce(0);
        sys.Check(CERelic.IsBad(sys) && sys.GetTakings() == 0 && sys.GetMoney() == money + 700 && sys.DayIncome(b) == income, "relic: on a bad day they bring the takings over, and nothing is lost");
        sys.SetFact("relic_know_june", 0);
        sys.Check(sys.DayIncome(b) == income - income * 10 / 100, "relic: with nobody to cover, less comes in");
        let guarded = sys.GetDefense("kabuki_bd");
        sys.SetFact("crewpost_june", sys.BusinessIndex("kabuki_bd") + 1);
        sys.Check(sys.GetDefense("kabuki_bd") > guarded + CERelicConfig.CoverDefense(), "relic: a loyal guard makes up for it at the door");
    }

    private func TestCare(sys: ref<CrimeEmpireSystem>) -> Void {
        sys.SetFact("crew_static", 1);
        sys.SetFact("relic_know_static", 1);
        this.m_stage = 2;
        sys.SetFact("eday", 11);
        this.Days(sys, 1);
        let m = CEPhone.Find(sys, CERelicFeature.Meds(), 2);
        let money = sys.GetMoney();
        let loyalty = sys.GetLoyalty("static");
        sys.Check(IsDefined(m) && Equals(CEPhone.Answer(sys, m.slot, 0), "") && sys.GetMoney() == money - 2 * CERelicConfig.MedsPrice() && sys.GetLoyalty("static") == loyalty + CERelicConfig.MedsLoyalty(), "relic: whoever knows finds V something for it");
        sys.TestForce(2);
        this.BadDay(sys, 2);
        sys.TestForce(0);
        sys.Check(CERelic.IsTreated(sys) && !CERelic.IsBad(sys), "relic: and it helps for a while");
        this.Days(sys, CERelicConfig.MedsDays() + 2);
        sys.Check(!CERelic.IsTreated(sys), "relic: not for good");
        CEPhone.Forget(sys, CERelicFeature.Meds(), -1);
        CEPhone.SendSilently(sys, CERelicFeature.Meds(), 2, 3000);
        m = CEPhone.Find(sys, CERelicFeature.Meds(), 2);
        loyalty = sys.GetLoyalty("static");
        CEPhone.Answer(sys, m.slot, 1);
        sys.Check(sys.GetLoyalty("static") == loyalty + CERelicConfig.RefusedCare(), "relic: turning help away hurts");
    }

    private func TestLeak(sys: ref<CrimeEmpireSystem>) -> Void {
        sys.SetFact("crew_kenji", 1);
        sys.SetFact("loyal_kenji", 21);
        sys.SetFact("aware_kenji", 80);
        this.m_stage = 2;
        this.Look(sys);
        let gain = this.Modify(sys, "pressure_gain", "tyger", 3);
        sys.TestForce(2);
        this.Leak(sys, sys.GetDay(), 2);
        sys.Check(gain == 3 && CERelic.IsLeaked(sys) && this.Modify(sys, "pressure_gain", "tyger", 3) == 3 + CERelicConfig.LeakPressure(), "relic: one who knows and doesn't care for V talks, and the gangs push harder");
        sys.SetFact("eday", sys.GetDay() + CERelicConfig.LeakDays() + 1);
        sys.Check(!CERelic.IsLeaked(sys), "relic: talk dies down");
        sys.SetFact("relic_leak", 0);
        for id in ["brick", "static", "june"] {
            sys.SetFact("crew_" + id, 1);
            sys.SetFact("loyal_" + id, 101);
        }
        this.Leak(sys, sys.GetDay(), 2);
        sys.Check(!CERelic.IsLeaked(sys), "relic: among people who care for V it stays in the room");
        sys.Emit("crew_gone", "kenji", 1);
        sys.TestForce(0);
        sys.Check(CERelic.IsLeaked(sys) && CERelic.Aware(sys, "kenji") == 0, "relic: one who walks out takes it along");
    }

    private func TestDispute(sys: ref<CrimeEmpireSystem>) -> Void {
        let b = sys.FindBusiness("kabuki_bd");
        sys.SetFact("crew_brick", 1);
        sys.SetFact("loyal_brick", 26);
        sys.SetFact("aware_brick", 90);
        this.m_stage = 2;
        this.Look(sys);
        let income = sys.DayIncome(b);
        sys.TestForce(2);
        this.RunDispute(sys, sys.GetDay(), 2);
        let alerts = this.Alerts(sys);
        sys.Check(Equals(CERelic.Disputing(sys), "brick") && sys.DayIncome(b) == income / 2 && ArraySize(alerts) == 1, "relic: who thinks V unfit says so, and keeps half of a racket");
        let m = CEPhone.Find(sys, CERelicFeature.Dispute(), 0);
        sys.Check(IsDefined(m) && Equals(CEPhone.Answer(sys, m.slot, 0), "") && Equals(CERelic.Disputing(sys), "") && CERelic.Knows(sys, "brick") && sys.GetLoyalty("brick") == 50 && sys.DayIncome(b) == income, "relic: the truth settles it");
        sys.SetFact("loyal_brick", 26);
        this.RunDispute(sys, sys.GetDay(), 2);
        sys.TestForce(1);
        this.Command(sys, "settle:3");
        sys.Check(Equals(CERelic.Disputing(sys), "brick") && sys.GetLoyalty("brick") == 17, "relic: facing them down can go wrong");
        sys.SetFact("crew_june", 1);
        sys.SetFact("loyal_june", 95);
        this.RunDispute(sys, sys.GetDay() + CERelicConfig.DisputeDays(), 2);
        sys.Check(Equals(CERelic.Disputing(sys), "") && sys.IsHired("brick"), "relic: one loyal lieutenant is enough to stop it");
        sys.SetFact("loyal_june", 51);
        sys.SetFact("loyal_brick", 11);
        sys.TestForce(2);
        this.RunDispute(sys, sys.GetDay(), 2);
        this.RunDispute(sys, sys.GetDay() + CERelicConfig.DisputeDays(), 2);
        sys.TestForce(0);
        sys.Check(!sys.IsHired("brick") && sys.ClosedDays("kabuki_bd") > 0 && sys.IsOwned("kabuki_bd"), "relic: with nobody on V's side it works, and they call it a coup");
    }

    private func TestHeir(sys: ref<CrimeEmpireSystem>) -> Void {
        sys.SetFact("crew_brick", 1);
        sys.SetFact("crew_june", 1);
        sys.SetFact("loyal_june", 71);
        this.m_stage = 3;
        this.Days(sys, 1);
        sys.Check(this.Texts(sys, CERelicFeature.Heir()) == 0, "relic: nobody asks who comes next before the end");
        this.m_stage = 4;
        this.Days(sys, 2);
        let m = CEPhone.Find(sys, CERelicFeature.Heir(), 3);
        sys.Check(IsDefined(m) && this.Texts(sys, CERelicFeature.Heir()) == 1, "relic: then the closest one asks, once");
        let brick = sys.GetLoyalty("brick");
        let june = sys.GetLoyalty("june");
        this.Command(sys, "heir:0");
        let heir = CERelic.Heir(sys);
        sys.Check(IsDefined(heir) && Equals(heir.id, "brick") && sys.GetLoyalty("brick") == brick + CERelicConfig.HeirLoyalty() && sys.GetLoyalty("june") == june + CERelicConfig.JealousLoyalty(), "relic: a name pleases one of them");
        sys.Check(StrContains(CERelic.Report(sys), heir.name) && StrLen(this.Command(sys, "heir:back")) > 0, "relic: the last report has it, and it's said once");
        sys.Emit("crew_gone", "brick", 0);
        sys.SetFact("crew_brick", 0);
        sys.Check(!IsDefined(CERelic.Heir(sys)) && sys.GetFact("succ_how") == 0, "relic: an heir who leaves is none");
        let c = sys.FindCrew("june");
        let skill = sys.SkillOf(c);
        this.Command(sys, "heir:back");
        sys.Check(sys.SkillOf(c) == skill + CERelicConfig.PromiseSkill(), "relic: a promise lifts everybody");
        sys.SetFact("eday", sys.GetDay() + CERelicConfig.PromiseDays() + 1);
        sys.Check(sys.SkillOf(c) == skill, "relic: for a while");
    }

    private func TestModes(sys: ref<CrimeEmpireSystem>) -> Void {
        let s = sys.GetSettings();
        sys.SetFact("crew_static", 1);
        this.m_stage = 2;
        s.relicMode = CERelicMode.Off;
        this.Days(sys, 30);
        let list = CEPhone.Messages(sys);
        let rows = this.Rows(sys, "crew");
        sys.Check(ArraySize(list) == 0 && ArraySize(rows) == 0 && CERelic.Aware(sys, "static") == 0, "relic: turned off, nobody mentions it");
        s.relicMode = CERelicMode.Flavor;
        this.Days(sys, 30);
        sys.TestForce(2);
        this.BadDay(sys, 2);
        sys.TestForce(0);
        sys.Check(this.Texts(sys, CERelicFeature.Notice()) == 1 && sys.GetLoyalty("static") == CEConfig.LoyaltyStart(), "relic: flavor only, they ask, and it costs nothing");
        sys.Check(!CERelic.IsBad(sys) && this.Modify(sys, "income", "kabuki_bd", 100) == 100, "relic: and no number moves");
        CEPhone.SendSilently(sys, CERelicFeature.Meds(), 2, 3000);
        let m = CEPhone.Find(sys, CERelicFeature.Meds(), 2);
        sys.Check(IsDefined(m) && StrContains(m.hint, "nothing changes"), "relic: nor does a text say that one does");
    }

    // ---- automated test --------------------------------------------------------------------------------------------------

    // A month of the real thing: every feature on, the save's own story, nothing forced.
    @if(ModuleExists("Codeware"))
    private func PlayMonth(t: ref<CrimeEmpireTest>, sys: ref<CrimeEmpireSystem>) -> Void {
        let s = sys.GetSettings();
        let keys = sys.AllFactKeys();
        let before: array<Int32>;
        for key in keys { ArrayPush(before, sys.GetFact(key)); }
        let money = sys.GetMoney();
        s.fixerMode = CEFixerMode.Story;
        s.relicMode = CERelicMode.Full;
        s.crewErrands = true;
        s.friendsOfV = true;
        s.lifepathStart = true;
        for id in ["kabuki_bd", "lc_clinic", "heywood_chop"] { sys.SetFact("lvl_" + id, 2); }
        for id in ["static", "june"] {
            sys.SetFact("crew_" + id, 1);
            sys.SetFact("loyal_" + id, 76);
        }
        let day = 0;
        let seen = 0;
        let kinds = "";
        while day < 30 {
            sys.RunDays(1);
            let list = CEPhone.Messages(sys);
            for m in list {
                if m.kind >= 1100 && !StrContains(kinds, " " + IntToString(m.kind)) {
                    kinds += " " + IntToString(m.kind);
                    seen += 1;
                    t.Say("INFO  day " + IntToString(day) + ", " + m.sender + ": " + m.text);
                }
            }
            day += 1;
        }
        let stage = CERelic.StoryStage(sys);
        t.Expect(CERelic.Stage(sys) == stage, "relic: a month on, at the story's own stage (" + IntToString(stage) + ")");
        t.Expect(stage == 0 || (seen > 0 && CERelic.Aware(sys, "static") > 0), "relic: people noticed and wrote (kinds" + kinds + ")");
        t.Expect(sys.GetDay() >= 30, "relic: 30 days went by");
        let bad = "";
        let table = CEFixers.Table();
        for f in table { if AbsF(Cast<Float>(CEFixers.Get(sys, f.id))) > 100.0 { bad += " " + f.id; } }
        t.Expect(Equals(bad, ""), "relic: the fixers stayed within bounds" + bad);
        s.fixerMode = CEFixerMode.Off;
        s.relicMode = CERelicMode.Off;
        s.crewErrands = false;
        s.friendsOfV = false;
        s.lifepathStart = false;
        let i = 0;
        while i < ArraySize(keys) {
            sys.SetFact(keys[i], before[i]);
            i += 1;
        }
        let now = sys.GetMoney();
        if now > money { sys.TakePocket(now - money); } else if now < money { sys.GivePocket(money - now); }
    }

    @if(ModuleExists("Codeware"))
    public func AutoTest(t: ref<CrimeEmpireTest>, name: String, player: ref<PlayerPuppet>) -> Bool {
        let sys = t.Empire();
        if Equals(name, "relic.sources.world") {
            let facts = "";
            for f in ["q101_done", "q104_done", "q110_done", "q112_done", "q115_point_of_no_return"] { facts += " " + f + " " + IntToString(CETies.State(sys, f)); }
            let stage = CERelic.StoryStage(sys);
            t.Say("INFO  relic:" + facts + ", stage " + IntToString(stage) + ", ending " + IntToString(this.EndingNow(sys)));
            t.Expect(Equals(stage > 0, CETies.State(sys, "q101_done") > 0) && stage <= CERelicConfig.Stages(), "relic: the stage follows the save's own story");
            t.Expect(this.EndingNow(sys) == 0, "relic: no ending is running");
            t.Next();
            return true;
        }
        if Equals(name, "relic.month.world") {
            this.PlayMonth(t, sys);
            t.Next();
            return true;
        }
        if !Equals(name, "relic.episode.world") { return false; }
        if t.Phase() == 0 {
            // Out in the street: the game counts the Kabuki BD shop as part of a scene.
            t.Enter(4);
            t.MoveTo(new Vector4(-1213.0, 1880.0, 23.0, 1.0));
            return true;
        }
        if t.Phase() == 4 {
            // An earlier test may have left V on the phone.
            if t.Time() < 1.0 || (!this.CanShow(t.World(), player) && t.Time() < 60.0) { return true; }
            sys.GetSettings().relicMode = CERelicMode.Full;
            sys.SetFact("relic_force", 5);
            sys.SetFact("relic_stage", 4);
            t.Expect(this.CanShow(t.World(), player), "relic: V is free to have an episode (scene tier " + IntToString(PlayerPuppet.GetSceneTier(player)) + (player.IsInCombat() ? ", in combat" : "") + ")");
            t.ShotNow("relic-before");
            t.Enter(1);
            return true;
        }
        if t.Phase() == 1 {
            this.Episode(sys, player);
            t.Enter(2);
            return true;
        }
        if t.Phase() == 2 {
            if t.Time() < 1.0 { return true; }
            t.ShotNow("relic-during");
            t.Enter(3);
            return true;
        }
        if t.Time() < 9.0 { return true; }
        t.ShotNow("relic-after");
        sys.GetSettings().relicMode = CERelicMode.Off;
        sys.SetFact("relic_force", 0);
        sys.SetFact("relic_stage", 0);
        t.Expect(true, "relic: an episode came and went");
        t.Next();
        return true;
    }
}

public class CERelicOver extends DelayCallback {
    public let player: wref<PlayerPuppet>;
    public let effect: CName;

    public func Call() -> Void {
        if IsDefined(this.player) { GameObjectEffectHelper.StopEffectEvent(this.player, this.effect); }
    }
}
