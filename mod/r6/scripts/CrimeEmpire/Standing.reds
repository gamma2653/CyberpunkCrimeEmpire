// Crime Empire: how each gang stands with V. Moved by what V does, for the
// empire and in the game's own story; an alliance is a deal on top of it.
// Ground.reds decides from it how a gang's guards treat V.

module CrimeEmpire

public abstract class CEStandingConfig {
    public static func Limit() -> Int32 { return 100; }        // it runs from -100 to 100
    public static func FriendlyAt() -> Int32 { return 40; }
    public static func EnemyAt() -> Int32 { return -40; }
    public static func EnemyPressure() -> Int32 { return 75; } // where a gang comes in force

    // What lowers it. Their enemies like it: each gains a quarter of the loss.
    public static func BeatenInPerson() -> Int32 { return 8; }
    public static func BeatenByGuards() -> Int32 { return 3; }
    public static func Retaken() -> Int32 { return 8; }
    public static func Struck() -> Int32 { return 10; }
    public static func StruckFailed() -> Int32 { return 5; }
    public static func StashByV() -> Int32 { return 10; }
    public static func StashByCrew() -> Int32 { return 6; }
    public static func PleasedPart() -> Int32 { return 4; }
    // And without pleasing anybody.
    public static func RefusedTruce() -> Int32 { return 8; }
    public static func BrokeTruce() -> Int32 { return 15; }
    public static func BackedEnemy() -> Int32 { return 10; }
    public static func WonAgainstV() -> Int32 { return 10; }

    // What raises it.
    public static func Tribute() -> Int32 { return 6; }
    public static func DemandPaid() -> Int32 { return 3; }
    public static func BoughtBack() -> Int32 { return 3; }
    public static func TruceMade() -> Int32 { return 10; }
    public static func BloodMoney() -> Int32 { return 10; }
    public static func Backed() -> Int32 { return 10; }
    public static func WonWithV() -> Int32 { return 15; }

    public static func DailyDrift() -> Int32 { return 1; }     // towards 0

    // Friendly.
    public static func FriendlyGain() -> Int32 { return 50; }    // percent of the pressure it would gain
    public static func FriendlyTribute() -> Int32 { return 75; } // percent of the price
}

// Tuning for alliances.
public abstract class CEAllyConfig {
    public static func Most() -> Int32 { return 2; }           // allies at once
    public static func MaxGrudge() -> Int32 { return 20; }     // offered below this
    public static func Cost() -> Int32 { return 20000; }
    public static func Share() -> Int32 { return 8; }          // percent of a day's racket income
    public static func ShareMin() -> Int32 { return 500; }
    public static func Income() -> Int32 { return 10; }        // percent more from rackets on their ground
    public static func Threshold() -> Int32 { return 1000; }   // no pressure reaches it
    public static func EnemiesMind() -> Int32 { return 10; }   // standing lost with each of their enemies on signing
    public static func Fighters() -> Int32 { return 2; }

    public static func OfferDays() -> Int32 { return 3; }      // friendly this long before the boss asks
    public static func OfferChance() -> Float { return 0.25; } // a day, from then on
    public static func OfferGap() -> Int32 { return 10; }      // days between offers from one boss
    public static func OfferWait() -> Int32 { return 3; }      // days V has to answer

    public static func LeftDrop() -> Int32 { return 20; }      // V ended it politely
    public static func MissedDrop() -> Int32 { return 25; }    // a daily share was not paid
    public static func EndWait() -> Int32 { return 10; }       // days before that gang signs again
    public static func BetrayedTo() -> Int32 { return -60; }   // standing after V turned on them
    public static func BetrayedMind() -> Int32 { return 5; }   // and lost with each of their enemies
    public static func BetrayedWait() -> Int32 { return 30; }

    // What a boss says: 0 the offer, 1 V left politely, 2 a share was missed, 3 V betrayed them.
    public static func Line(gang: String, n: Int32) -> String {
        let lines = CEAllyConfig.Lines(gang);
        return lines[n];
    }

    private static func Lines(gang: String) -> array<String> {
        if Equals(gang, "tyger") {
            return [
                "You have been a considerate neighbour. I would like to call you a friend, and friends share their tea, their turf and their enemies.",
                "You are leaving, and you said so to my face. Few in this city have such manners. I shall miss our arrangement.",
                "My envelope was empty this morning. Giri is not a subscription one forgets to renew. Let us not pretend any longer.",
                "I called you a friend, and you answered with a blade at my own table. You will have it back, or rather, in your back."
            ];
        }
        if Equals(gang, "valentinos") {
            return [
                "Mi madre asks why you are not familia yet. I had no answer. Sit with us, and my sons are your sons.",
                "You leave by the front door, hat in hand. Vaya con Dios. Your chair stays where it is, for a while.",
                "Familia pays its share, even in a bad week. Not one eddie, not one call. The chair is gone.",
                "I called you hermano in front of the saints. Now I have to explain to them what I am about to do."
            ];
        }
        if Equals(gang, "sixth") {
            return [
                "You've proven reliable, merc. I'm authorizing a joint op: my rifles beside yours, your eddies on time. Confirm.",
                "Withdrawal acknowledged. Orderly, by the book. Alliance stood down. Watch your six out there.",
                "Supply failure on your end. An outfit that can't pay can't hold a block. Alliance terminated.",
                "Fire from our own side. There's a word for that, and there's a bullet for it. You'll get both."
            ];
        }
        if Equals(gang, "animals") {
            return [
                "You're solid, choom. We should lift together. You buy the juice, we stand next to you. Simple.",
                "Quitting the gym? Fine. You said it straight. No hard feelings. Some.",
                "No eddies, no gym. You're out, gonk.",
                "I was spotting you. You dropped the bar on me. Now I drop everything on you."
            ];
        }
        if Equals(gang, "voodoo") {
            return [
                "I have listened to you for some time, and I like what I hear. Let us share a subnet. You were going to say yes.",
                "I knew you would delta before you wrote it. Go quietly. I will close the port behind you.",
                "The eddies did not come. I watched you not send them. Our line is closed.",
                "I heard everything except this. That will not happen twice. Every door you own just lost its ICE."
            ];
        }
        if Equals(gang, "maelstrom") {
            return [
                "You run clean, for meat. Link up with us: our borgs beside you, your eddies on the hour. Say yes.",
                "You unplugged properly, and said so first. No fault logged. The port stays open a while.",
                "No eddies came. A part that stops working gets pulled. The link is cut.",
                "You were on our grid and you burned it from inside. No machine does that. Only meat. We are coming for the meat."
            ];
        }
        if Equals(gang, "mox") {
            return [
                "You have been decent to my people, and that is rare. Let us make it official: we watch your doors, you chip in for the house.",
                "Leaving, and you told me to my face. That is more than most. Door is open if you change your mind.",
                "The eddies stopped, sweetheart. The house does not run on promises. We are done.",
                "I let you in the back room. You know what that means to us, and you did it anyway. Run."
            ];
        }
        if Equals(gang, "scavengers") {
            return [
                "You are good for business, friend. Let us be partners: my boys at your doors, your eddies every day. Yes?",
                "You leave, and you say so first. Clean cut. No hard feelings. The scalpel stays in the drawer.",
                "No payment today. A partner who does not pay is only stock. We are finished.",
                "You were at my table, and you put a knife in it. Good. Now I know where to start on you."
            ];
        }
        if Equals(gang, "wraiths") {
            return [
                "You're tougher than you look, city rat. Ride with us: our guns on your road, your eddies in our tank. Deal?",
                "You're peeling off, and you said it to my face. Fair. No bad blood. Keep your tank full.",
                "Tank's empty and so's your word. We don't carry dead weight. You're cut loose.",
                "We shared a fire and you shot across it. Out here that's the one thing nobody walks away from."
            ];
        }
        if Equals(gang, "aldecaldos") {
            return [
                "You've dealt straight with us, and the clan noticed. Ride as a friend of the family: our rifles with you, your share in the pot.",
                "You're moving on, and you said so like family would. Go well. There's a place at the fire if you come back.",
                "The pot came up short, and everybody in the camp pays in. You didn't. You're out.",
                "You ate at our fire and then you shot at it. The clan has one answer for that, and it's on its way."
            ];
        }
        if Equals(gang, "scrappers") {
            return [
                "You know what things are worth. Let us work the ruins together: my crew at your doors, your eddies on the scale each day.",
                "You are pulling out, and you gave notice. Tidy. No grudge. I will keep a shelf for you.",
                "The scale came up light today. A partner who does not pay is dead weight. We are done.",
                "You were inside the yard and you set fire to it. I am going to take you apart and sell every piece."
            ];
        }
        return [
            "Your conduct meets our standard for partners, merc. Attached: one contract of alliance. The fee is not negotiable.",
            "Termination by notice received and accepted. You read the contract. Few mercs do.",
            "Payment missed. The contract ends today under clause four. Do not come to Dogtown to discuss it.",
            "Breach of alliance. There is no clause for this, because no gonk has ever tried it. I am writing one now."
        ];
    }
}

public abstract class CEStanding {
    // V is in the business: owns a racket, or a gang holds one of V's. Until then
    // no gang treats V as anything but a stranger, whatever the number says.
    public static func Started(sys: ref<CrimeEmpireSystem>) -> Bool {
        let list = sys.GetBusinesses();
        for b in list {
            if sys.GetLevel(b.id) > 0 { return true; }
        }
        return false;
    }

    public static func Get(sys: ref<CrimeEmpireSystem>, gang: String) -> Int32 { return sys.GetFact("standing_" + gang); }

    // Counts before V has started, too: the gangs remember.
    public static func Move(sys: ref<CrimeEmpireSystem>, gang: String, delta: Int32) -> Void {
        if !IsDefined(sys.FindGang(gang)) || sys.IsBroken(gang) { return; }
        sys.SetFact("standing_" + gang, Clamp(CEStanding.Get(sys, gang) + delta, -CEStandingConfig.Limit(), CEStandingConfig.Limit()));
    }

    // Never while alliances are turned off, or the bosses who speak for them.
    public static func IsAlly(sys: ref<CrimeEmpireSystem>, gang: String) -> Bool {
        return sys.GetFact("ally_" + gang) > 0 && CEAlliance.IsOn(sys) && !sys.IsBroken(gang);
    }

    // The gangs whose turf meets this one's.
    public static func Enemies(gang: String) -> array<String> {
        let out: array<String>;
        let pairs = CETerritory.Borders();
        for pair in pairs {
            let a = StrBeforeFirst(pair, ":");
            let b = StrAfterFirst(pair, ":");
            if Equals(a, gang) { ArrayPush(out, b); }
            if Equals(b, gang) { ArrayPush(out, a); }
        }
        return out;
    }

    public static func MoveEnemies(sys: ref<CrimeEmpireSystem>, gang: String, delta: Int32) -> Void {
        let enemies = CEStanding.Enemies(gang);
        for enemy in enemies { CEStanding.Move(sys, enemy, delta); }
    }

    // V hurt them, and their enemies like that a little.
    public static func Hurt(sys: ref<CrimeEmpireSystem>, gang: String, amount: Int32) -> Void {
        if !IsDefined(sys.FindGang(gang)) { return; }
        CEStanding.Move(sys, gang, -amount);
        CEStanding.MoveEnemies(sys, gang, amount / CEStandingConfig.PleasedPart());
    }

    // Whether the gang is after V now: holds or storms a racket, is about to, or can't stand V.
    public static func IsAngry(sys: ref<CrimeEmpireSystem>, gang: String) -> Bool {
        if sys.HeldCount(gang) > 0 || sys.GetPressure(gang) >= CEStandingConfig.EnemyPressure() { return true; }
        let list = sys.GetBusinesses();
        for b in list {
            if Equals(b.gang, gang) && sys.IsOwned(b.id) && sys.GetForce(b.id) >= 3 { return true; }
        }
        let bosses = sys.FindFeature(3) as CEBossFeature;
        if sys.GetSettings().rivalBosses && IsDefined(bosses) && bosses.GetGrudge(sys, gang) >= CEBossConfig.AngryGrudge() { return true; }
        return CEStanding.Get(sys, gang) <= CEStandingConfig.EnemyAt();
    }

    // 0 enemy, 1 neutral, 2 friendly, 3 ally.
    public static func Level(sys: ref<CrimeEmpireSystem>, gang: String) -> Int32 {
        if !CEStanding.Started(sys) || sys.IsBroken(gang) { return 1; }
        if CEStanding.IsAlly(sys, gang) { return 3; }
        if CEStanding.IsAngry(sys, gang) { return 0; }
        return CEStanding.Get(sys, gang) >= CEStandingConfig.FriendlyAt() ? 2 : 1;
    }

    public static func Name(level: Int32) -> String {
        if level <= 0 { return "ENEMY"; }
        if level == 1 { return "NEUTRAL"; }
        return level == 2 ? "FRIENDLY" : "ALLY";
    }
}

// The deal on top of standing. ally_<gang> holds the day it was signed + 1, and
// is kept while alliances are turned off: they are on hold, not over.
public abstract class CEAlliance {
    // An alliance is made with a boss, so it needs them too.
    public static func IsOn(sys: ref<CrimeEmpireSystem>) -> Bool {
        let s = sys.GetSettings();
        return s.alliances && s.rivalBosses;
    }

    public static func Count(sys: ref<CrimeEmpireSystem>) -> Int32 {
        let n = 0;
        let gangs = sys.GetGangs();
        for g in gangs { if CEStanding.IsAlly(sys, g.id) { n += 1; } }
        return n;
    }

    public static func Cost(sys: ref<CrimeEmpireSystem>) -> Int32 { return sys.Price(CEAllyConfig.Cost()); }

    // What each ally takes a day.
    public static func Share(sys: ref<CrimeEmpireSystem>) -> Int32 { return Max(sys.Percent(sys.GetPerDay(), CEAllyConfig.Share()), sys.Grow(CEAllyConfig.ShareMin())); }

    private static func Boss(sys: ref<CrimeEmpireSystem>) -> ref<CEBossFeature> { return sys.FindFeature(3) as CEBossFeature; }

    // "" when that gang would sign now, or why not.
    public static func WhyNot(sys: ref<CrimeEmpireSystem>, gang: String) -> String {
        if !CEAlliance.IsOn(sys) { return "Alliances are turned off"; }
        if !IsDefined(sys.FindGang(gang)) || sys.IsBroken(gang) { return "Nobody speaks for that gang"; }
        if CEStanding.IsAlly(sys, gang) { return "You are already allies"; }
        if CEStanding.Level(sys, gang) != 2 { return "They don't like you enough"; }
        let boss = CEAlliance.Boss(sys);
        if boss.GetGrudge(sys, gang) >= CEAllyConfig.MaxGrudge() { return "Their boss still holds a grudge"; }
        let wait = sys.GetFact("allywait_" + gang) - sys.GetDay();
        if wait > 0 { return "They want " + CEFormat.Days(wait) + " to think about you"; }
        if CEAlliance.Count(sys) >= CEAllyConfig.Most() { return "Two allies are the most you can keep"; }
        let enemies = CEStanding.Enemies(gang);
        for enemy in enemies {
            if CEStanding.IsAlly(sys, enemy) { return "You are allied with their enemies, the " + sys.FindGang(enemy).name; }
        }
        if sys.GangIsAttacking(gang) || sys.IsAtWar(gang) { return "Not while they are fighting"; }
        if boss.IsCrewComing(sys, gang) { return "Your crew is already on the way to hit them"; }
        return "";
    }

    // The price has been paid. Not in the middle of the day loop: it changes pressure.
    public static func Sign(sys: ref<CrimeEmpireSystem>, gang: String) -> Void {
        let index = sys.GangIndex(gang);
        sys.SetFact("ally_" + gang, sys.GetDay() + 1);
        sys.SetFact("allyfriend_" + gang, 0);
        sys.SetPressure(gang, 0);
        if CETrouble.Kind(sys) > 0 && Equals(CETrouble.Gang(sys), gang) { CETrouble.Clear(sys); }
        CEPhone.Drop(sys, CEStandingFeature.Offer(), index);
        CEPhone.Drop(sys, CEBossFeature.Truce(), index);
        CEStanding.MoveEnemies(sys, gang, -CEAllyConfig.EnemiesMind());
        sys.Notify("You and the " + sys.FindGang(gang).name + " are allies now.");
        sys.Emit("ally_signed", gang, 0);
    }

    // reason: the boss's line about it (CEAllyConfig.Line).
    public static func End(sys: ref<CrimeEmpireSystem>, gang: String, wait: Int32, reason: Int32) -> Void {
        let index = sys.GangIndex(gang);
        sys.SetFact("ally_" + gang, 0);
        sys.SetFact("allyfriend_" + gang, 0);
        sys.SetFact("allywait_" + gang, sys.GetDay() + wait);
        CEPhone.Forget(sys, CEStandingFeature.News(), index);
        CEPhone.Send(sys, CEStandingFeature.News(), index, reason);
        sys.Emit(reason == 3 ? "ally_betrayed" : "ally_left", gang, reason);
    }

    // V turned on an ally. Can be the middle of the day loop: only our own facts and the grudge.
    public static func Betray(sys: ref<CrimeEmpireSystem>, gang: String) -> Void {
        CEAlliance.End(sys, gang, CEAllyConfig.BetrayedWait(), 3);
        CEStanding.Move(sys, gang, Min(CEAllyConfig.BetrayedTo() - CEStanding.Get(sys, gang), 0));
        CEStanding.MoveEnemies(sys, gang, -CEAllyConfig.BetrayedMind());
        let boss = CEAlliance.Boss(sys);
        boss.Betrayed(sys, gang);
        sys.Notify("You turned on the " + sys.FindGang(gang).name + ". The alliance is over.");
    }

    // Whether an ally sends people to a fight against foe at V's place: always against
    // its own enemies, and against anyone in a district where it has ground.
    public static func Comes(sys: ref<CrimeEmpireSystem>, ally: String, foe: String, chain: String) -> Bool {
        if Equals(ally, foe) || !CEStanding.IsAlly(sys, ally) { return false; }
        let enemies = CEStanding.Enemies(ally);
        if ArrayContains(enemies, foe) { return true; }
        let list = sys.GetBusinesses();
        for b in list {
            if Equals(b.gang, ally) && StrContains(chain, CETerritory.EnumOf(b.district)) { return true; }
        }
        return false;
    }

    // Standing and the alliance's buttons, on the gang's row on the Turf page.
    public static func AddTo(sys: ref<CrimeEmpireSystem>, gang: String, row: ref<CERow>) -> Void {
        let level = CEStanding.Level(sys, gang);
        let text = CEStanding.Name(level) + " (standing " + IntToString(CEStanding.Get(sys, gang)) + ").";
        if CEStanding.IsAlly(sys, gang) {
            text += " Their share: E$" + CEFormat.Eddies(CEAlliance.Share(sys)) + " a day. Moving against them ends it badly.";
            row.Button("End the alliance", "unally:" + gang, true);
        } else if level == 2 && CEAlliance.IsOn(sys) {
            let why = CEAlliance.WhyNot(sys, gang);
            if StrLen(why) == 0 {
                text += " Allies would take E$" + CEFormat.Eddies(CEAlliance.Share(sys)) + " a day.";
                row.Button("Propose an alliance  E$" + CEFormat.Eddies(CEAlliance.Cost(sys)), "propose:" + gang, true);
            } else {
                text += " No alliance yet: " + why + ".";
            }
        }
        row.note = StrLen(row.note) > 0 ? text + " " + row.note : text;
        if row.tone == 0 && level >= 2 { row.tone = 1; }
    }
}

public class CEStandingFeature extends CEFeature {
    private let m_testing: Bool;
    private let m_fighters: array<EntityID>;  // the ally's people in this fight
    private let m_seen: array<EntityID>;      // automated test: the same, kept until they are gone
    private let m_wasAllied: Bool;            // automated test: V's settings
    private let m_wasBosses: Bool;

    public static func Offer() -> Int32 { return 600; }  // a: the gang, b: the price
    public static func News() -> Int32 { return 601; }   // a: the gang, b: which line

    public func Owner() -> Int32 { return 6; }

    public func FactKeys(sys: ref<CrimeEmpireSystem>) -> array<String> {
        let keys: array<String>;
        let gangs = sys.GetGangs();
        for g in gangs {
            // allyoffer: the day of the last offer + 1. allywait: the first day they would sign again.
            // allyfriend: days in a row they have been friendly.
            for prefix in ["standing_", "ally_", "allyoffer_", "allywait_", "allyfriend_"] { ArrayPush(keys, prefix + g.id); }
        }
        return keys;
    }

    // The rest of the self-test checks the plain rules, so standing sits it out.
    private func IsOn(sys: ref<CrimeEmpireSystem>) -> Bool { return this.m_testing || !sys.IsQuiet(); }

    private func GangAt(sys: ref<CrimeEmpireSystem>, index: Int32) -> String {
        let gangs = sys.GetGangs();
        return index >= 0 && index < ArraySize(gangs) ? gangs[index].id : "";
    }

    private func GangOf(sys: ref<CrimeEmpireSystem>, racket: String) -> String {
        let b = sys.FindBusiness(racket);
        return IsDefined(b) ? b.gang : "";
    }

    // ---- what V does -----------------------------------------------------------

    // Pressure is never touched here: this can be the middle of the day loop.
    public func Heard(sys: ref<CrimeEmpireSystem>, event: String, id: String, amount: Int32) -> Void {
        if !this.IsOn(sys) { return; }
        if Equals(event, "defended") {
            CEStanding.Hurt(sys, this.GangOf(sys, id), amount == 1 ? CEStandingConfig.BeatenInPerson() : CEStandingConfig.BeatenByGuards());
        } else if Equals(event, "retaken") {
            CEStanding.Hurt(sys, this.GangOf(sys, id), CEStandingConfig.Retaken());
        } else if Equals(event, "strike") {
            if CEStanding.IsAlly(sys, id) { CEAlliance.Betray(sys, id); }
            else { CEStanding.Hurt(sys, id, amount == 1 ? CEStandingConfig.Struck() : CEStandingConfig.StruckFailed()); }
        } else if Equals(event, "stash_hit") {
            if CEStanding.IsAlly(sys, id) { CEAlliance.Betray(sys, id); }
            else { CEStanding.Hurt(sys, id, amount == 1 ? CEStandingConfig.StashByV() : CEStandingConfig.StashByCrew()); }
        } else if Equals(event, "storm") {
            if CEStanding.IsAlly(sys, id) { CEAlliance.Betray(sys, id); }
        } else if Equals(event, "tribute") {
            CEStanding.Move(sys, id, CEStandingConfig.Tribute());
        } else if Equals(event, "demand_paid") {
            CEStanding.Move(sys, this.GangOf(sys, id), CEStandingConfig.DemandPaid());
        } else if Equals(event, "bought_back") {
            CEStanding.Move(sys, this.GangOf(sys, id), CEStandingConfig.BoughtBack());
        } else if Equals(event, "truce") || Equals(event, "boss_truce") {
            CEStanding.Move(sys, id, amount == 1 ? CEStandingConfig.TruceMade() : -CEStandingConfig.RefusedTruce());
        } else if Equals(event, "truce_broken") {
            CEStanding.Move(sys, id, -CEStandingConfig.BrokeTruce());
        } else if Equals(event, "blood_money") {
            CEStanding.Move(sys, id, CEStandingConfig.BloodMoney());
        } else if Equals(event, "war_backed") {
            if !sys.IsAtWar(id) { return; }
            let enemy = sys.BackedAgainst(id, amount);
            CEStanding.Move(sys, id, CEStandingConfig.Backed());
            if CEStanding.IsAlly(sys, enemy) { CEAlliance.Betray(sys, enemy); }
            else { CEStanding.Move(sys, enemy, -CEStandingConfig.BackedEnemy()); }
        } else if Equals(event, "war_end") && amount != 0 {
            CEStanding.Move(sys, id, amount > 0 ? CEStandingConfig.WonWithV() : -CEStandingConfig.WonAgainstV());
        } else if Equals(event, "broken") {
            for prefix in ["standing_", "ally_", "allyoffer_", "allywait_", "allyfriend_"] { sys.SetFact(prefix + id, 0); }
            CEPhone.Forget(sys, CEStandingFeature.Offer(), sys.GangIndex(id));
            CEPhone.Forget(sys, CEStandingFeature.News(), sys.GangIndex(id));
        }
    }

    public func RunDay(sys: ref<CrimeEmpireSystem>, day: Int32) -> Void {
        if !this.IsOn(sys) { return; }
        let gangs = sys.GetGangs();
        for g in gangs {
            if CEStanding.IsAlly(sys, g.id) {
                this.PayShare(sys, g.id);
            } else if !sys.IsBroken(g.id) {
                let friendly = CEStanding.Level(sys, g.id) == 2;
                sys.SetFact("allyfriend_" + g.id, friendly ? sys.GetFact("allyfriend_" + g.id) + 1 : 0);
                if this.WantsAlliance(sys, g.id, day) && sys.Happens(CEAllyConfig.OfferChance()) { this.SendOffer(sys, g.id); }
                let now = CEStanding.Get(sys, g.id);
                if now != 0 { CEStanding.Move(sys, g.id, now > 0 ? -CEStandingConfig.DailyDrift() : CEStandingConfig.DailyDrift()); }
            }
        }
    }

    // Out of the takings, then the bankroll, like wages.
    private func PayShare(sys: ref<CrimeEmpireSystem>, gang: String) -> Void {
        let share = CEAlliance.Share(sys);
        let takings = sys.GetTakings();
        if takings >= share {
            sys.SetTakings(takings - share);
        } else if sys.TakeBank(share - Max(takings, 0)) {
            sys.SetTakings(0);
        } else {
            CEAlliance.End(sys, gang, CEAllyConfig.EndWait(), 2);
            CEStanding.Move(sys, gang, -CEAllyConfig.MissedDrop());
            sys.Notify("You couldn't pay the " + sys.FindGang(gang).name + " their share. The alliance is over.");
        }
    }

    private func WantsAlliance(sys: ref<CrimeEmpireSystem>, gang: String, day: Int32) -> Bool {
        let last = sys.GetFact("allyoffer_" + gang);
        return sys.GetFact("allyfriend_" + gang) >= CEAllyConfig.OfferDays()
            && (last == 0 || day + 1 - last >= CEAllyConfig.OfferGap())
            && Equals(CEAlliance.WhyNot(sys, gang), "");
    }

    // The price is set when the offer is made.
    private func SendOffer(sys: ref<CrimeEmpireSystem>, gang: String) -> Int32 {
        let index = sys.GangIndex(gang);
        CEPhone.Forget(sys, CEStandingFeature.Offer(), index);
        sys.SetFact("allyoffer_" + gang, sys.GetDay() + 1);
        return CEPhone.Send(sys, CEStandingFeature.Offer(), index, CEAlliance.Cost(sys));
    }

    // ---- what it does ------------------------------------------------------------

    public func Modify(sys: ref<CrimeEmpireSystem>, what: String, id: String, value: Int32) -> Int32 {
        if !this.IsOn(sys) { return value; }
        if Equals(what, "income") {
            return CEStanding.IsAlly(sys, this.GangOf(sys, id)) ? value + value * CEAllyConfig.Income() / 100 : value;
        }
        if Equals(what, "threshold") { return CEStanding.IsAlly(sys, this.GangOf(sys, id)) ? CEAllyConfig.Threshold() : value; }
        if Equals(what, "hit_chance") { return CEStanding.IsAlly(sys, id) ? 0 : value; }
        if Equals(what, "pressure_gain") {
            if CEStanding.IsAlly(sys, id) { return 0; }
            return CEStanding.Level(sys, id) == 2 ? value * CEStandingConfig.FriendlyGain() / 100 : value;
        }
        if Equals(what, "tribute_cost") { return CEStanding.Level(sys, id) == 2 ? value * CEStandingConfig.FriendlyTribute() / 100 : value; }
        return value;
    }

    // ---- the phone -----------------------------------------------------------------

    public func Write(sys: ref<CrimeEmpireSystem>, m: ref<CEMessage>) -> Bool {
        let gang = this.GangAt(sys, m.a);
        if StrLen(gang) == 0 || !CEAlliance.IsOn(sys) || sys.IsBroken(gang) { return false; }
        m.sender = "gang:" + gang;
        if m.kind == CEStandingFeature.Offer() {
            if m.answered == 0 && CEStanding.IsAlly(sys, gang) { return false; }
            m.text = CEAllyConfig.Line(gang, 0) + " (An alliance: E$" + CEFormat.Eddies(m.b) + " now, then " + IntToString(CEAllyConfig.Share()) + "% of a day's racket income every day, at least E$" + CEFormat.Eddies(sys.Grow(CEAllyConfig.ShareMin())) + ".)";
            m.days = CEAllyConfig.OfferWait();
            m.Reply("Allies", m.b);
            m.Reply("Not now", 0);
            // Their people only come with Codeware (FightBegan).
            m.hint = "Allies: they leave you alone" + (CEHasWorld() ? ", and help in fights against their enemies or where they have ground" : "") + ". Their enemies like you less for it. Not now: it costs you nothing.";
            return true;
        }
        if m.kind == CEStandingFeature.News() {
            m.text = CEAllyConfig.Line(gang, Clamp(m.b, 1, 3));
            return true;
        }
        return false;
    }

    // Turning it down, or not answering, costs nothing.
    public func Answered(sys: ref<CrimeEmpireSystem>, m: ref<CEMessage>, choice: Int32) -> String {
        if m.kind != CEStandingFeature.Offer() || choice != 0 { return ""; }
        let gang = this.GangAt(sys, m.a);
        let why = CEAlliance.WhyNot(sys, gang);
        if StrLen(why) == 0 { CEAlliance.Sign(sys, gang); }
        return why;
    }

    // ---- pages -----------------------------------------------------------------------

    // The bosses' rows on the Turf page carry standing (CEAlliance.AddTo). Without bosses it needs rows of its own.
    public func Rows(sys: ref<CrimeEmpireSystem>, page: String) -> array<ref<CERow>> {
        let rows: array<ref<CERow>>;
        if !this.IsOn(sys) { return rows; }
        let gangs = sys.GetGangs();
        if Equals(page, "turf") && !sys.GetSettings().rivalBosses {
            for g in gangs {
                if !sys.IsBroken(g.id) {
                    let row = CERow.Make("The " + g.name, "", 0);
                    CEAlliance.AddTo(sys, g.id, row);
                    ArrayPush(rows, row);
                }
            }
        } else if Equals(page, "testing") {
            let least = this.Extreme(sys, -1);
            let most = this.Extreme(sys, 1);
            if StrLen(least) > 0 {
                ArrayPush(rows, CERow.Make("Standing: least with the " + sys.FindGang(least).name + " (" + IntToString(CEStanding.Get(sys, least)) + "), most with the " + sys.FindGang(most).name + " (" + IntToString(CEStanding.Get(sys, most)) + ")", "", 0)
                    .Button("Least +40", "like:" + least, true)
                    .Button("Alliance offer from the most", "offer:" + most, CEAlliance.IsOn(sys) && !CEStanding.IsAlly(sys, most)));
            }
        }
        return rows;
    }

    // The gang with the most standing (sign 1) or the least (-1).
    private func Extreme(sys: ref<CrimeEmpireSystem>, sign: Int32) -> String {
        let best = "";
        let top = -1000;
        let gangs = sys.GetGangs();
        for g in gangs {
            let score = CEStanding.Get(sys, g.id) * sign;
            if !sys.IsBroken(g.id) && score > top {
                best = g.id;
                top = score;
            }
        }
        return best;
    }

    public func Command(sys: ref<CrimeEmpireSystem>, command: String) -> String {
        let act = StrBeforeFirst(command, ":");
        let gang = StrAfterFirst(command, ":");
        if !IsDefined(sys.FindGang(gang)) || sys.IsBroken(gang) { return "Nobody speaks for that gang"; }
        if Equals(act, "propose") {
            let why = CEAlliance.WhyNot(sys, gang);
            if StrLen(why) > 0 { return why; }
            if !sys.TakeMoney(CEAlliance.Cost(sys)) { return "Not enough eddies"; }
            CEAlliance.Sign(sys, gang);
            return "";
        }
        if Equals(act, "unally") {
            if !CEStanding.IsAlly(sys, gang) { return "You are not allies"; }
            CEAlliance.End(sys, gang, CEAllyConfig.EndWait(), 1);
            CEStanding.Move(sys, gang, -CEAllyConfig.LeftDrop());
            sys.Notify("You ended the alliance with the " + sys.FindGang(gang).name + ".");
            return "";
        }
        if Equals(act, "like") {
            CEStanding.Move(sys, gang, 40);
            return "";
        }
        if Equals(act, "offer") { return this.SendOffer(sys, gang) >= 0 ? "" : "It would not send"; }
        return "Unknown command";
    }

    // ---- fights ------------------------------------------------------------------------

    // Two of the ally's people beside V. Two allies who would both come: the first sends them.
    @if(ModuleExists("Codeware"))
    public func FightBegan(world: ref<CrimeEmpireWorld>, sys: ref<CrimeEmpireSystem>, kind: Int32, id: String, center: Vector4) -> Void {
        if kind == 5 { return; }
        ArrayClear(this.m_fighters);
        let foe = world.Gang();
        let chain = sys.GetPlayerDistrictChain();
        let gangs = sys.GetGangs();
        for g in gangs {
            if ArraySize(this.m_fighters) == 0 && CEAlliance.Comes(sys, g.id, foe, chain) {
                let records = CEWorldConfig.GangRecords(g.id);
                let n = 0;
                while n < CEAllyConfig.Fighters() {
                    // Every other record: the ones with guns.
                    let one = world.Spawn(records[(2 * n + 1) % ArraySize(records)], world.Around(center, n, CEAllyConfig.Fighters(), 5.5), center, n"CrimeEmpire.Ally");
                    world.AddGuard(one);
                    ArrayPush(this.m_fighters, one);
                    n += 1;
                }
            }
        }
    }

    @if(ModuleExists("Codeware"))
    public func FightEnded(world: ref<CrimeEmpireWorld>, sys: ref<CrimeEmpireSystem>, kind: Int32, id: String, won: Bool) -> Void {
        world.DespawnTagged(n"CrimeEmpire.Ally");
        ArrayClear(this.m_fighters);
    }

    // ---- self-test -----------------------------------------------------------------------

    public func Tests() -> array<ref<CETest>> {
        return [
            CETest.Of("standing.level.rules", "gangs"),
            CETest.Of("standing.moves.rules", "gangs"),
            CETest.Of("standing.friendly.rules", "gangs money"),
            CETest.Of("standing.blank.rules", ""),
            CETest.Of("ally.sign.rules", "gangs money"),
            CETest.Of("ally.offer.rules", "gangs phone"),
            CETest.Of("ally.peace.rules", "gangs takeover trouble"),
            CETest.Of("ally.end.rules", "gangs phone money"),
            CETest.Of("ally.betray.rules", "gangs phone"),
            CETest.Of("ally.off.rules", "gangs"),
            CETest.Of("ally.fight.world", "fight gangs")
        ];
    }

    public func SelfTest(sys: ref<CrimeEmpireSystem>, name: String) -> Void {
        let s = sys.GetSettings();
        let alliances = s.alliances;
        let bosses = s.rivalBosses;
        s.alliances = true;
        s.rivalBosses = true;
        this.m_testing = true;
        if Equals(name, "standing.level.rules") { this.TestLevel(sys); }
        else if Equals(name, "standing.moves.rules") { this.TestMoves(sys); }
        else if Equals(name, "standing.friendly.rules") { this.TestFriendly(sys); }
        else if Equals(name, "standing.blank.rules") { this.CheckBlank(sys, "standing"); }
        else if Equals(name, "ally.sign.rules") { this.TestSign(sys); }
        else if Equals(name, "ally.offer.rules") { this.TestOffer(sys); }
        else if Equals(name, "ally.peace.rules") { this.TestPeace(sys); }
        else if Equals(name, "ally.end.rules") { this.TestEnd(sys); }
        else if Equals(name, "ally.betray.rules") { this.TestBetray(sys); }
        else if Equals(name, "ally.off.rules") { this.TestOff(sys); }
        this.m_testing = false;
        s.alliances = alliances;
        s.rivalBosses = bosses;
    }

    private func TestLevel(sys: ref<CrimeEmpireSystem>) -> Void {
        CEStanding.Move(sys, "tyger", -500);
        sys.Check(CEStanding.Get(sys, "tyger") == -CEStandingConfig.Limit() && CEStanding.Level(sys, "tyger") == 1, "standing: without a racket V is a stranger to everyone");
        sys.Buy("kabuki_bd");
        sys.Check(CEStanding.Level(sys, "tyger") == 0 && CEStanding.Level(sys, "voodoo") == 1, "standing: with one, a gang that can't stand V is an enemy");
        CEStanding.Move(sys, "tyger", CEStandingConfig.Limit() + CEStandingConfig.FriendlyAt());
        sys.Check(CEStanding.Level(sys, "tyger") == 2, "standing: and one that likes V is friendly");
        sys.SetFact("press_tyger", CEStandingConfig.EnemyPressure());
        sys.Check(CEStanding.Level(sys, "tyger") == 0, "standing: but not while it is coming for a racket");
        sys.SetFact("ally_tyger", 1);
        sys.Check(CEStanding.Level(sys, "tyger") == 3, "standing: an ally is an ally");
        sys.SetFact("broken_tyger", 1);
        CEStanding.Move(sys, "voodoo", 10);
        CEStanding.Move(sys, "nobody", 10);
        sys.Check(CEStanding.Level(sys, "tyger") == 1 && CEStanding.Get(sys, "voodoo") == 10, "standing: a broken gang is nobody's friend or enemy");
    }

    // One event, from a standing of 0 with everyone: what it does to the Tyger Claws and to an enemy of theirs.
    private func Expect(sys: ref<CrimeEmpireSystem>, event: String, id: String, amount: Int32, delta: Int32, enemy: Int32, label: String) -> Void {
        let gangs = sys.GetGangs();
        for g in gangs { sys.SetFact("standing_" + g.id, 0); }
        sys.SetPressure("tyger", 44);
        sys.Emit(event, id, amount);
        sys.Check(CEStanding.Get(sys, "tyger") == delta && CEStanding.Get(sys, "voodoo") == enemy && CEStanding.Get(sys, "barghest") == 0 && sys.GetPressure("tyger") == 44, "standing: " + label);
    }

    private func TestMoves(sys: ref<CrimeEmpireSystem>) -> Void {
        this.Expect(sys, "defended", "kabuki_bd", 1, -8, 2, "beating their attack in person costs 8, and their enemies like it");
        this.Expect(sys, "defended", "kabuki_bd", 0, -3, 0, "guards doing it cost 3");
        this.Expect(sys, "retaken", "kabuki_bd", 0, -8, 2, "a racket taken back");
        this.Expect(sys, "strike", "tyger", 1, -10, 2, "a strike that worked");
        this.Expect(sys, "strike", "tyger", 0, -5, 1, "one that failed");
        this.Expect(sys, "stash_hit", "tyger", 1, -10, 2, "a stash hit by V");
        this.Expect(sys, "stash_hit", "tyger", 0, -6, 1, "a stash hit by the crew");
        this.Expect(sys, "truce", "tyger", 0, -8, 0, "an Inbox truce refused");
        this.Expect(sys, "boss_truce", "tyger", 0, -8, 0, "a boss's truce refused");
        this.Expect(sys, "truce_broken", "tyger", 0, -15, 0, "a truce broken");
        this.Expect(sys, "truce", "tyger", 1, 10, 0, "an Inbox truce made");
        this.Expect(sys, "boss_truce", "tyger", 1, 10, 0, "a boss's truce made");
        this.Expect(sys, "blood_money", "tyger", 100, 10, 0, "blood money");
        this.Expect(sys, "tribute", "tyger", 100, 6, 0, "tribute");
        this.Expect(sys, "demand_paid", "kabuki_bd", 100, 3, 0, "a demand paid");
        this.Expect(sys, "bought_back", "kabuki_bd", 100, 3, 0, "a racket bought back");
        this.Expect(sys, "war_end", "tyger", 1, 15, 0, "a war won with V");
        this.Expect(sys, "war_end", "tyger", -1, -10, 0, "a war won with V on the other side");
        this.Expect(sys, "war_end", "tyger", 0, 0, 0, "a war V stayed out of changes nothing");
        this.Expect(sys, "war_backed", "tyger", 0, 0, 0, "nor does backing a gang that is not at war");
        this.Expect(sys, "storm", "tyger", 0, 0, 0, "storming the house of a gang that is no ally is not a betrayal");
        sys.SetFact("war_a", sys.GangIndex("tyger") + 1);
        sys.SetFact("war_b", sys.GangIndex("voodoo") + 1);
        this.Expect(sys, "war_backed", "tyger", 0, 10, -10, "backing a side in a war");
        sys.SetFact("war_a", 0);
        sys.SetFact("war_b", 0);

        sys.SetFact("standing_tyger", 3);
        sys.SetFact("standing_voodoo", -3);
        sys.SetFact("standing_sixth", 0);
        this.RunDay(sys, 1);
        sys.Check(CEStanding.Get(sys, "tyger") == 2 && CEStanding.Get(sys, "voodoo") == -2 && CEStanding.Get(sys, "sixth") == 0, "standing: drifts to 0 by 1 a day, from both sides");

        sys.SetFact("standing_tyger", 50);
        for prefix in ["ally_", "allyoffer_", "allywait_", "allyfriend_"] { sys.SetFact(prefix + "tyger", 5); }
        sys.SetFact("broken_tyger", 1);
        sys.Emit("broken", "tyger", 0);
        let left = 0;
        for prefix in ["standing_", "ally_", "allyoffer_", "allywait_", "allyfriend_"] { left += sys.GetFact(prefix + "tyger"); }
        sys.Check(left == 0, "standing: a broken gang is forgotten");
    }

    private func TestFriendly(sys: ref<CrimeEmpireSystem>) -> Void {
        sys.Buy("kabuki_bd");
        sys.SetPressure("tyger", 50);
        let tribute = sys.GetTributeCost("tyger");
        sys.SetFact("standing_tyger", 39);
        sys.Check(sys.Modify("pressure_gain", "tyger", 8) == 8 && sys.GetTributeCost("tyger") == tribute, "friendly: nothing changes at 39");
        sys.SetFact("standing_tyger", 40);
        sys.Check(sys.Modify("pressure_gain", "tyger", 8) == 4 && sys.Modify("pressure_gain", "voodoo", 8) == 8, "friendly: at 40 their pressure grows at half rate, and nobody else's");
        sys.Check(sys.GetTributeCost("tyger") == tribute * 75 / 100, "friendly: tribute costs a quarter less");
        sys.Check(sys.Modify("hit_chance", "tyger", 20) == 20 && sys.Modify("income", "kabuki_bd", 100) == 100 && sys.Modify("threshold", "kabuki_bd", 75) == 75, "friendly: and nothing else changes");
        sys.SetPressure("tyger", CEStandingConfig.EnemyPressure());
        sys.Check(sys.Modify("pressure_gain", "tyger", 8) == 8, "friendly: not once they are angry");
    }

    // V runs a Tyger Claws racket and they like V.
    private func Setup(sys: ref<CrimeEmpireSystem>) -> Void {
        sys.TestBlank();
        sys.TestForce(1);
        sys.SetFact("lvl_kabuki_bd", 1);
        sys.SetFact("standing_tyger", 50);
    }

    // One thing in the way of an alliance.
    private func Refuses(sys: ref<CrimeEmpireSystem>, fact: String, value: Int32, label: String) -> Void {
        this.Setup(sys);
        let before = CEAlliance.WhyNot(sys, "tyger");
        sys.SetFact(fact, value);
        let money = sys.GetMoney();
        let why = this.Command(sys, "propose:tyger");
        sys.Check(Equals(before, "") && StrLen(why) > 0 && sys.GetMoney() == money && sys.GetFact("ally_tyger") == 0, "ally: no alliance " + label);
    }

    private func TestSign(sys: ref<CrimeEmpireSystem>) -> Void {
        this.Refuses(sys, "lvl_kabuki_bd", 0, "before V's first racket");
        this.Refuses(sys, "standing_tyger", 39, "below a standing of 40");
        this.Refuses(sys, "grudge_tyger", CEAllyConfig.MaxGrudge(), "with a grudge of 20");
        this.Refuses(sys, "press_tyger", CEStandingConfig.EnemyPressure(), "while they are angry");
        this.Refuses(sys, "allywait_tyger", 1, "before the wait is over");
        this.Refuses(sys, "threat_kabuki_bd", 5, "while they are coming for a racket");
        this.Refuses(sys, "war_a", sys.GangIndex("tyger") + 1, "while they are at war");
        this.Refuses(sys, "strike_brick", sys.GangIndex("tyger") + 1, "with a strike on the way");
        this.Refuses(sys, "ally_voodoo", 1, "beside one of their enemies");
        this.Refuses(sys, "broken_tyger", 1, "with a broken gang");

        this.Setup(sys);
        sys.SetFact("ally_sixth", 1);
        sys.Check(Equals(CEAlliance.WhyNot(sys, "tyger"), ""), "ally: a second ally is fine");
        sys.SetFact("ally_barghest", 1);
        sys.Check(CEAlliance.Count(sys) == 2 && StrLen(CEAlliance.WhyNot(sys, "tyger")) > 0, "ally: a third is not");

        this.Setup(sys);
        let row = CERow.Make("", "", 0);
        CEAlliance.AddTo(sys, "tyger", row);
        let other = CERow.Make("", "", 0);
        CEAlliance.AddTo(sys, "sixth", other);
        sys.Check(ArraySize(row.commands) == 1 && Equals(row.commands[0], "propose:tyger") && StrContains(row.note, "FRIENDLY (standing 50)") && ArraySize(other.commands) == 0 && StrContains(other.note, "NEUTRAL"), "ally: the gang's row shows standing, and Propose when they would sign");

        sys.SetPressure("tyger", 30);
        sys.SetFact("trouble", 1);
        sys.SetFact("trouble_gang", sys.GangIndex("tyger") + 1);
        let money = sys.GetMoney();
        let why = this.Command(sys, "propose:tyger");
        sys.Check(Equals(why, "") && sys.GetMoney() == money - CEAllyConfig.Cost() && CEStanding.Level(sys, "tyger") == 3, "ally: signing costs E$20,000");
        sys.Check(sys.GetPressure("tyger") == 0 && CETrouble.Kind(sys) == 0, "ally: and ends their pressure and any trouble from them");
        sys.Check(CEStanding.Get(sys, "tyger") == 50 && CEStanding.Get(sys, "valentinos") == -10 && CEStanding.Get(sys, "voodoo") == -10 && CEStanding.Get(sys, "sixth") == 0, "ally: their enemies like V less");
        row = CERow.Make("", "", 0);
        CEAlliance.AddTo(sys, "tyger", row);
        sys.Check(ArraySize(row.commands) == 1 && Equals(row.commands[0], "unally:tyger"), "ally: the row then offers to end it");
        why = this.Command(sys, "propose:tyger");
        sys.Check(StrLen(why) > 0 && sys.GetMoney() == money - CEAllyConfig.Cost(), "ally: nobody signs twice");

        this.Setup(sys);
        sys.TakeMoney(sys.GetMoney());
        why = this.Command(sys, "propose:tyger");
        sys.Check(Equals(why, "Not enough eddies") && !CEStanding.IsAlly(sys, "tyger"), "ally: nor without the eddies");
    }

    private func TestOffer(sys: ref<CrimeEmpireSystem>) -> Void {
        let tyger = sys.GangIndex("tyger");
        let kind = CEStandingFeature.Offer();
        this.Setup(sys);
        sys.TestForce(2);
        this.RunDay(sys, 1);
        this.RunDay(sys, 2);
        let early = IsDefined(CEPhone.Find(sys, kind, tyger));
        this.RunDay(sys, 3);
        let m = CEPhone.Find(sys, kind, tyger);
        sys.Check(!early && IsDefined(m), "ally: after three friendly days the boss offers it");
        if !IsDefined(m) { return; }
        sys.Check(m.costs[0] == CEAllyConfig.Cost() && Equals(m.sender, "gang:tyger"), "ally: at the usual price");
        sys.Check(StrContains(m.text, "at least E$" + CEFormat.Eddies(CEAllyConfig.ShareMin())), "ally: and the offer names the least they take a day");
        sys.Check(Equals(StrContains(m.hint, "help in fights"), CEHasWorld()), "ally: and promises help in fights only where there is any");
        let standing = CEStanding.Get(sys, "tyger");
        let money = sys.GetMoney();
        let why = CEPhone.Answer(sys, m.slot, 1);
        sys.Check(Equals(why, "") && sys.GetMoney() == money && CEStanding.Get(sys, "tyger") == standing && !CEStanding.IsAlly(sys, "tyger"), "ally: turning it down costs nothing");
        // The offer went out on empire day 0.
        sys.SetFact("standing_tyger", 50);
        this.RunDay(sys, 9);
        early = IsDefined(CEPhone.Find(sys, kind, tyger));
        this.RunDay(sys, 10);
        m = CEPhone.Find(sys, kind, tyger);
        sys.Check(!early && IsDefined(m), "ally: they ask again after ten days");
        if !IsDefined(m) { return; }
        sys.SetFact("grudge_tyger", 30);
        money = sys.GetMoney();
        why = CEPhone.Answer(sys, m.slot, 0);
        sys.Check(StrLen(why) > 0 && sys.GetMoney() == money && !CEStanding.IsAlly(sys, "tyger"), "ally: yes is too late once something is in the way, and costs nothing");
        sys.SetFact("grudge_tyger", 0);
        why = CEPhone.Answer(sys, m.slot, 0);
        sys.Check(Equals(why, "") && sys.GetMoney() == money - CEAllyConfig.Cost() && CEStanding.IsAlly(sys, "tyger"), "ally: yes signs it");

        this.Setup(sys);
        let sent = this.Command(sys, "offer:tyger");
        sys.RunDays(CEAllyConfig.OfferWait());
        sys.Check(Equals(sent, "") && !IsDefined(CEPhone.Find(sys, kind, tyger)) && !CEStanding.IsAlly(sys, "tyger") && CEStanding.Get(sys, "tyger") == 50 - CEAllyConfig.OfferWait(), "ally: an offer left alone lapses and costs nothing");

        this.Setup(sys);
        sys.TestForce(2);
        sys.SetFact("standing_tyger", 39);
        this.RunDay(sys, 1);
        sys.Check(sys.GetFact("allyfriend_tyger") == 0, "ally: only friendly days count");
    }

    private func TestPeace(sys: ref<CrimeEmpireSystem>) -> Void {
        this.Setup(sys);
        let b = sys.FindBusiness("kabuki_bd");
        let plain = sys.DayIncome(b);
        let elsewhere = sys.Modify("income", "heywood_chop", 100);
        sys.SetFact("ally_tyger", 1);
        sys.Check(sys.DayIncome(b) == plain + plain * 10 / 100 && sys.Modify("income", "heywood_chop", 100) == elsewhere, "ally: a tenth more from rackets on their ground only");
        sys.Check(sys.Modify("pressure_gain", "tyger", 8) == 0 && sys.Modify("hit_chance", "tyger", 20) == 0 && sys.TakeoverThresholdFor("kabuki_bd") == CEAllyConfig.Threshold() && sys.Modify("hit_chance", "voodoo", 20) == 20, "ally: no pressure, hits or demands from them");

        // Real dice, at full pressure.
        let s = sys.GetSettings();
        s.takeoversEnabled = true;
        s.gangHitsEnabled = true;
        sys.TestForce(0);
        let quiet = true;
        let day = 0;
        while day < 10 {
            sys.SetPressure("tyger", 100);
            sys.RunDays(1);
            if sys.GangIsAttacking("tyger") || sys.GetPressure("tyger") >= 100 { quiet = false; }
            day += 1;
        }
        sys.Check(quiet && CEStanding.IsAlly(sys, "tyger") && CEStanding.Get(sys, "tyger") == 50, "ally: ten days at full pressure without an attack, and standing holds");
        s.takeoversEnabled = false;
        s.gangHitsEnabled = false;

        this.Setup(sys);
        sys.SetFact("lvl_jpt_pachinko", 1);
        sys.SetPressure("tyger", 50);
        let before = CETrouble.Possible(sys);
        sys.SetFact("ally_tyger", 1);
        let after = CETrouble.Possible(sys);
        sys.Check(ArraySize(before) > 0 && ArraySize(after) == 0, "ally: no trouble from them either");

        sys.Check(CEAlliance.Comes(sys, "tyger", "voodoo", "") && CEAlliance.Comes(sys, "tyger", "animals", "Kabuki Watson "), "ally: they fight beside V against their enemies, and on their own ground");
        sys.Check(!CEAlliance.Comes(sys, "tyger", "animals", "Coastview Pacifica ") && !CEAlliance.Comes(sys, "tyger", "tyger", "Kabuki Watson ") && !CEAlliance.Comes(sys, "voodoo", "tyger", ""), "ally: not elsewhere, not against themselves, and nobody else does");
    }

    private func TestEnd(sys: ref<CrimeEmpireSystem>) -> Void {
        let tyger = sys.GangIndex("tyger");
        let kind = CEStandingFeature.News();
        this.Setup(sys);
        sys.SetFact("ally_tyger", 1);
        let share = CEAlliance.Share(sys);
        sys.Check(share == Max(sys.GetPerDay() * 8 / 100, 500), "ally: the share is 8% of a day, at least E$500");
        sys.SetTakings(share + 1000);
        let money = sys.GetMoney();
        this.RunDay(sys, 1);
        sys.Check(sys.GetTakings() == 1000 && sys.GetMoney() == money, "ally: it comes out of the takings");
        sys.SetTakings(100);
        this.RunDay(sys, 2);
        sys.Check(sys.GetTakings() == 0 && sys.GetMoney() == money - (share - 100) && CEStanding.IsAlly(sys, "tyger"), "ally: then out of V's own eddies");
        sys.TakeMoney(sys.GetMoney());
        this.RunDay(sys, 3);
        let m = CEPhone.Find(sys, kind, tyger);
        sys.Check(!CEStanding.IsAlly(sys, "tyger") && CEStanding.Get(sys, "tyger") == 50 - CEAllyConfig.MissedDrop() && sys.GetFact("allywait_tyger") == CEAllyConfig.EndWait() && IsDefined(m) && m.b == 2, "ally: a missed share ends it, standing -25");
        sys.Check(sys.GetFact("grudge_tyger") == 0, "ally: without a grudge");

        this.Setup(sys);
        sys.SetFact("ally_tyger", 1);
        let why = this.Command(sys, "unally:tyger");
        m = CEPhone.Find(sys, kind, tyger);
        sys.Check(Equals(why, "") && !CEStanding.IsAlly(sys, "tyger") && CEStanding.Get(sys, "tyger") == 50 - CEAllyConfig.LeftDrop() && sys.GetFact("grudge_tyger") == 0 && IsDefined(m) && m.b == 1, "ally: ending it politely costs 20 standing");
        sys.SetFact("standing_tyger", 50);
        let soon = CEAlliance.WhyNot(sys, "tyger");
        sys.SetFact("eday", CEAllyConfig.EndWait());
        let later = CEAlliance.WhyNot(sys, "tyger");
        sys.Check(StrLen(soon) > 0 && Equals(later, ""), "ally: and they sign again after ten days");
        why = this.Command(sys, "unally:tyger");
        sys.Check(StrLen(why) > 0, "ally: there is nothing to end twice");
    }

    private func Betrays(sys: ref<CrimeEmpireSystem>, event: String, id: String, amount: Int32, label: String) -> Void {
        sys.SetPressure("tyger", 10);
        sys.Emit(event, id, amount);
        let m = CEPhone.Find(sys, CEStandingFeature.News(), sys.GangIndex("tyger"));
        sys.Check(sys.GetFact("ally_tyger") == 0 && CEStanding.Get(sys, "tyger") == CEAllyConfig.BetrayedTo() && CEStanding.Level(sys, "tyger") == 0 && sys.GetFact("grudge_tyger") == CEBossConfig.BetrayedAlliance() && sys.GetFact("bosslast_tyger") == 17 && sys.GetPressure("tyger") == 10, "ally: betrayed by " + label);
        sys.Check(CEStanding.Get(sys, "valentinos") == -CEAllyConfig.BetrayedMind() && sys.GetFact("allywait_tyger") == CEAllyConfig.BetrayedWait() && IsDefined(m) && m.b == 3, "ally: their enemies are not impressed, and the boss says so (" + label + ")");
    }

    private func TestBetray(sys: ref<CrimeEmpireSystem>) -> Void {
        this.Allied(sys);
        this.Betrays(sys, "strike", "tyger", 1, "a strike");
        this.Allied(sys);
        this.Betrays(sys, "strike", "tyger", 0, "a strike that failed");
        this.Allied(sys);
        this.Betrays(sys, "stash_hit", "tyger", 1, "a stash hit by V");
        this.Allied(sys);
        this.Betrays(sys, "stash_hit", "tyger", 0, "a stash hit by the crew");
        this.Allied(sys);
        this.Betrays(sys, "storm", "tyger", 0, "storming their house");
        this.Allied(sys);
        sys.SetFact("war_a", sys.GangIndex("voodoo") + 1);
        sys.SetFact("war_b", sys.GangIndex("tyger") + 1);
        this.Betrays(sys, "war_backed", "voodoo", 0, "backing their enemy");
        sys.Check(CEStanding.Get(sys, "voodoo") == CEStandingConfig.Backed() - CEAllyConfig.BetrayedMind(), "ally: though the enemy V backed still thanks V");

        this.Allied(sys);
        sys.SetFact("standing_tyger", -80);
        sys.Emit("strike", "tyger", 1);
        sys.Check(CEStanding.Get(sys, "tyger") == -80, "ally: a betrayal never raises standing");
        this.Allied(sys);
        sys.Emit("strike", "valentinos", 1);
        sys.Check(CEStanding.IsAlly(sys, "tyger") && CEStanding.Get(sys, "tyger") == 52, "ally: hitting their enemies is welcome");
    }

    private func Allied(sys: ref<CrimeEmpireSystem>) -> Void {
        this.Setup(sys);
        sys.SetFact("ally_tyger", 1);
    }

    // Either switch puts an alliance on hold; nothing is lost.
    private func TestOff(sys: ref<CrimeEmpireSystem>) -> Void {
        let s = sys.GetSettings();
        for which in ["Alliances", "Rival bosses"] {
            this.Allied(sys);
            if Equals(which, "Alliances") { s.alliances = false; } else { s.rivalBosses = false; }
            let money = sys.GetMoney();
            this.RunDay(sys, 1);
            sys.Check(!CEStanding.IsAlly(sys, "tyger") && CEStanding.Level(sys, "tyger") == 2 && sys.GetMoney() == money && sys.Modify("income", "kabuki_bd", 100) == 100, "ally: " + which + " off: friendly, but no share and no bonus");
            sys.Check(StrLen(CEAlliance.WhyNot(sys, "tyger")) > 0 && CEPhone.Send(sys, CEStandingFeature.Offer(), sys.GangIndex("tyger"), 100) < 0, "ally: " + which + " off: no offers");
            let rows = this.Rows(sys, "turf");
            let gangs = sys.GetGangs();
            sys.Check(ArraySize(rows) == (Equals(which, "Alliances") ? 0 : ArraySize(gangs)), "ally: " + which + " off: standing is still shown once");
            s.alliances = true;
            s.rivalBosses = true;
            sys.Check(CEStanding.IsAlly(sys, "tyger"), "ally: " + which + " on again: the alliance goes on");
        }
    }

    // ---- automated test --------------------------------------------------------------------

    // Allied with the Valentinos, whose enemies attack the test racket.
    @if(ModuleExists("Codeware"))
    public func AutoTest(t: ref<CrimeEmpireTest>, name: String, player: ref<PlayerPuppet>) -> Bool {
        if !Equals(name, "ally.fight.world") { return false; }
        let sys = t.Empire();
        let world = t.World();
        let racket = t.Racket();
        let size = CEAllyConfig.Fighters();
        if t.Phase() == 0 {
            let s = sys.GetSettings();
            this.m_wasAllied = s.alliances;
            this.m_wasBosses = s.rivalBosses;
            s.alliances = true;
            s.rivalBosses = true;
            ArrayClear(this.m_seen);
            sys.TestOwn(racket);
            sys.SetFact("power_own", 0);
            sys.SetFact("ally_valentinos", 1);
            t.Enter(1);
            t.MoveTo(sys.GetLocation(racket));
            return true;
        }
        if t.Phase() == 1 {
            let why = sys.DebugAttack(racket, 2);
            t.Expect(Equals(why, ""), "ally: the racket is attacked " + why);
            if StrLen(why) > 0 { this.EndTest(t, sys); } else { t.Enter(2); }
            return true;
        }
        if t.Phase() == 2 {
            // Someone who has only just spawned has no position yet.
            if (t.CountUp(this.m_fighters) < size || t.Nearest(this.m_fighters, player.GetWorldPosition()) > 200.0) && t.Time() < 40.0 { return true; }
            this.m_seen = this.m_fighters;
            t.Expect(t.CountUp(this.m_seen) == size, "ally: " + IntToString(t.CountUp(this.m_seen)) + " of " + IntToString(size) + " turned up");
            let guards = world.Guards();
            let beside = world.Kind() == 1 && ArraySize(this.m_seen) == size;
            for id in this.m_seen { if !ArrayContains(guards, id) { beside = false; } }
            t.Expect(beside, "ally: on V's side in the fight");
            t.Face(this.m_seen);
            t.Shot("ally");
            t.Enter(3);
            return true;
        }
        if t.Phase() == 3 {
            // Time to land and be told who V is. They are in a fight, so one may already be down.
            if t.Time() < 4.0 { return true; }
            let right = ArraySize(this.m_seen) == size;
            for id in this.m_seen {
                let npc = t.Npc(id);
                if !IsDefined(npc) || NotEquals(CEWorldUtil.GangOf(npc), "valentinos") { right = false; }
                if t.Up(npc) && NotEquals(GameObject.GetAttitudeTowards(npc, player), EAIAttitude.AIA_Friendly) { right = false; }
            }
            t.Expect(right, "ally: they are Valentinos, and friendly to V");
            t.Expect(t.Grounded(this.m_seen), "ally: they stand on the ground");
            t.Enter(4);
            return true;
        }
        if t.Phase() == 4 {
            // Finish it once the attackers are all in.
            let foes = world.TestEnemies();
            if world.TestSeen() >= sys.AttackerCount(racket) { t.KillDownTo(foes, 0); }
            if sys.IsUnderSiege(racket) && t.Time() < 60.0 { return true; }
            t.Expect(!sys.IsUnderSiege(racket) && sys.IsOwned(racket), "ally: the fight is won");
            t.Enter(5);
            return true;
        }
        let left = 0;
        for id in this.m_seen { if IsDefined(t.Npc(id)) { left += 1; } }
        if left > 0 && t.Time() < 60.0 { return true; }
        t.Expect(left == 0 && ArraySize(this.m_fighters) == 0, "ally: they leave when it is over");
        this.EndTest(t, sys);
        return true;
    }

    // Without the ally and with V's settings back, so the tests after this one count only their own guards.
    @if(ModuleExists("Codeware"))
    private func EndTest(t: ref<CrimeEmpireTest>, sys: ref<CrimeEmpireSystem>) -> Void {
        let s = sys.GetSettings();
        s.alliances = this.m_wasAllied;
        s.rivalBosses = this.m_wasBosses;
        sys.SetFact("ally_valentinos", 0);
        t.Next();
    }
}
