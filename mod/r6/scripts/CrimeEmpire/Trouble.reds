// Crime Empire: more kinds of trouble. One at a time: a drive-by at a racket,
// sabotage, a kidnapped lieutenant or a raid on the uncollected takings. Each
// arrives as a text, can be settled in person (World.reds, fight kind 9), and
// otherwise runs out. None of them can take a racket or touch clean money.
// See "More trouble" in docs/GUIDE.md.

module CrimeEmpire

// Tuning. See docs/BALANCE.md.
public abstract class CETroubleConfig {
    public static func BaseChance() -> Int32 { return 12; }        // percent a day, before the setting
    public static func QuietDays() -> Int32 { return 3; }          // after any trouble
    public static func MinRackets() -> Int32 { return 2; }
    public static func WinPressure() -> Int32 { return 10; }       // the gang's pressure falls by this when V wins in person

    public static func DriveByPressure() -> Int32 { return 30; }   // the gang must be at least this angry
    public static func DriveByDays() -> Int32 { return 1; }
    public static func DriveBySize() -> Int32 { return 4; }
    public static func DriveByCloseDays() -> Int32 { return 1; }
    public static func DriveByLoyalty() -> Int32 { return 8; }     // lost by each guard who is hurt
    public static func ToughGang() -> Int32 { return 45; }         // from this strength they send more

    public static func SabotageRackets() -> Int32 { return 4; }
    public static func SabotageDays() -> Int32 { return 1; }
    public static func SabotageSize() -> Int32 { return 3; }
    public static func SabotageSeconds() -> Float { return 120.0; }
    public static func SabotageNear() -> Float { return 40.0; }    // metres: V this close is in it, reply or not
    public static func SabotageCloseDays() -> Int32 { return 2; }  // with no security left to lose
    public static func SabotageCut() -> Int32 { return 30; }       // percent off that racket's income
    public static func SabotageCutDays() -> Int32 { return 3; }
    public static func SendReach() -> Int32 { return 2; }          // hired crew before V can send one by text
    public static func SendBase() -> Int32 { return 50; }          // percent, plus their skill
    public static func SendDays() -> Int32 { return 1; }
    public static func SendLoyalty() -> Int32 { return 8; }        // lost when they fail

    public static func KidnapRank() -> Int32 { return 2; }
    public static func KidnapDays() -> Int32 { return 2; }
    public static func RansomBase() -> Int32 { return 5000; }
    public static func RansomWages() -> Int32 { return 10; }       // plus this many days' wage
    public static func PaidLoyalty() -> Int32 { return 5; }
    public static func RescueLoyalty() -> Int32 { return 15; }
    public static func RescueSize() -> Int32 { return 6; }
    public static func RescueSizeTough() -> Int32 { return 8; }
    public static func RescueGap() -> Float { return 150.0; }      // metres from V's rackets
    public static func RefusedDays() -> Int32 { return 5; }
    public static func RefusedLoyalty() -> Int32 { return 40; }
    public static func SlipChance() -> Int32 { return 25; }        // percent; only when there is nowhere to go and get them

    public static func StashMin() -> Int32 { return 20000; }
    public static func StashDays() -> Int32 { return 1; }
    public static func StashShare() -> Int32 { return 35; }        // percent of the takings; half with a vault
    public static func StashSize() -> Int32 { return 5; }
    public static func StashSizeMax() -> Int32 { return 8; }
}

// The trouble under way, as facts: "trouble" its kind (1 drive-by, 2 sabotage,
// 3 kidnap, 4 stash raid), and trouble_at (racket + 1), _gang (+ 1), _end (last
// day + 1), _who (crew + 1), _amt (ransom), _go (1 V is coming, 2 V is not),
// _set and _x _y _z (where they hold someone), _next (first day new trouble
// may come). Left behind by one: _cut (racket + 1) and _cutend (last day of
// lost income), and trouble_sour_<crew> until someone V gave up on is home.
public abstract class CETrouble {
    public static func Kind(sys: ref<CrimeEmpireSystem>) -> Int32 { return Clamp(sys.GetFact("trouble"), 0, 4); }

    public static func Gang(sys: ref<CrimeEmpireSystem>) -> String {
        let list = sys.GetGangs();
        let i = sys.GetFact("trouble_gang") - 1;
        return i >= 0 && i < ArraySize(list) ? list[i].id : "";
    }

    // The racket it is about; "" for a kidnapping.
    public static func Racket(sys: ref<CrimeEmpireSystem>) -> String { return CETrouble.RacketFrom(sys, "trouble_at"); }

    private static func RacketFrom(sys: ref<CrimeEmpireSystem>, fact: String) -> String {
        let list = sys.AllBusinesses();
        let i = sys.GetFact(fact) - 1;
        return i >= 0 && i < ArraySize(list) ? list[i].id : "";
    }

    // Who is held, or null.
    public static func Who(sys: ref<CrimeEmpireSystem>) -> ref<CECrew> {
        let list = sys.GetCrew();
        let i = sys.GetFact("trouble_who") - 1;
        return i >= 0 && i < ArraySize(list) ? list[i] : null;
    }

    // In a gang's hands: while the ransom is open, and after V gave up on them until they are home.
    public static func IsHeld(sys: ref<CrimeEmpireSystem>, id: String) -> Bool {
        if sys.GetFact("trouble_sour_" + id) > 0 && sys.CrewDaysLeft(id) > 0 { return true; }
        let who = CETrouble.Who(sys);
        return CETrouble.Kind(sys) == 3 && IsDefined(who) && Equals(who.id, id);
    }

    public static func DaysLeft(sys: ref<CrimeEmpireSystem>) -> Int32 { return Max(sys.GetFact("trouble_end") - 1 - sys.GetDay(), 1); }

    // It no longer makes sense: the racket or the lieutenant is not V's, or the gang is finished.
    public static func IsMoot(sys: ref<CrimeEmpireSystem>) -> Bool {
        if CETrouble.Kind(sys) == 0 || sys.IsBroken(CETrouble.Gang(sys)) { return true; }
        if CETrouble.Kind(sys) == 3 {
            let who = CETrouble.Who(sys);
            return !IsDefined(who) || !sys.IsHired(who.id);
        }
        return !sys.IsOwned(CETrouble.Racket(sys));
    }

    // There is somewhere in the world to settle it.
    public static func HasSpot(sys: ref<CrimeEmpireSystem>) -> Bool {
        if CETrouble.Kind(sys) == 3 { return sys.GetFact("trouble_set") > 0; }
        return CETrouble.Kind(sys) > 0 && sys.HasLocation(CETrouble.Racket(sys));
    }

    // It is to be fought in person, and there is a place for it. At a racket V
    // can simply turn up, unless V left it to others; a rescue starts with a reply.
    public static func HasPlace(sys: ref<CrimeEmpireSystem>) -> Bool {
        if CETrouble.IsMoot(sys) || !CETrouble.HasSpot(sys) { return false; }
        let go = sys.GetFact("trouble_go");
        return CETrouble.Kind(sys) == 3 ? go == 1 : go != 2;
    }

    // Whether V has taken it on: said so, or walked right up to it. Until then the
    // charges wait, and driving past a sabotaged racket costs nothing.
    public static func IsTakenOn(sys: ref<CrimeEmpireSystem>) -> Bool { return sys.GetFact("trouble_go") == 1; }
    public static func Approach(sys: ref<CrimeEmpireSystem>, distance: Float) -> Void {
        if CETrouble.Kind(sys) == 2 && sys.GetFact("trouble_go") == 0 && distance < CETroubleConfig.SabotageNear() { sys.SetFact("trouble_go", 1); }
    }

    public static func Where(sys: ref<CrimeEmpireSystem>) -> Vector4 {
        if CETrouble.Kind(sys) == 3 { return sys.PosFrom("trouble_x", "trouble_y", "trouble_z"); }
        return sys.GetLocation(CETrouble.Racket(sys));
    }

    public static func Name(sys: ref<CrimeEmpireSystem>) -> String {
        if CETrouble.Kind(sys) == 3 { return CETrouble.GangName(sys) + " hideout"; }
        let b = sys.FindBusiness(CETrouble.Racket(sys));
        return IsDefined(b) ? b.name : "";
    }

    private static func GangName(sys: ref<CrimeEmpireSystem>) -> String {
        let g = sys.FindGang(CETrouble.Gang(sys));
        return IsDefined(g) ? g.name : "gang";
    }

    // How many of them come.
    public static func Count(sys: ref<CrimeEmpireSystem>) -> Int32 {
        let g = sys.FindGang(CETrouble.Gang(sys));
        if !IsDefined(g) { return 0; }
        let tough = g.strength >= CETroubleConfig.ToughGang();
        switch CETrouble.Kind(sys) {
            case 1: return CETroubleConfig.DriveBySize() + (tough ? 1 : 0);
            case 2: return CETroubleConfig.SabotageSize();
            case 3: return tough ? CETroubleConfig.RescueSizeTough() : CETroubleConfig.RescueSize();
            case 4: return Min(CETroubleConfig.StashSize() + Max(g.strength - 30, 0) / 8, CETroubleConfig.StashSizeMax());
        }
        return 0;
    }

    // Percent chance it goes well without V.
    public static func Odds(sys: ref<CrimeEmpireSystem>) -> Int32 {
        return CETrouble.Kind(sys) == 3 ? CETroubleConfig.SlipChance() : sys.HoldChance(CETrouble.Racket(sys));
    }

    // One line about it, for the alerts and the Turf page.
    public static func Line(sys: ref<CrimeEmpireSystem>) -> String {
        let gang = "The " + CETrouble.GangName(sys);
        let place = CETrouble.Name(sys);
        let left = CEFormat.Days(CETrouble.DaysLeft(sys)) + " left.";
        let guards = " Without you: " + IntToString(CETrouble.Odds(sys)) + "% to hold. ";
        switch CETrouble.Kind(sys) {
            case 1: return gang + " are planning a drive-by at the " + place + "." + guards + left;
            case 2: return gang + " are setting charges at the " + place + ". " + left;
            case 3:
                let who = CETrouble.Who(sys);
                return gang + " are holding " + (IsDefined(who) ? who.name : "one of yours") + (sys.GetFact("trouble_go") == 1 ? ". Get them out; it's on your map. " : ". Ransom: E$" + CEFormat.Eddies(sys.GetFact("trouble_amt")) + ". ") + left;
            case 4: return gang + " are coming for the takings at the " + place + "." + guards + left;
        }
        return "";
    }

    // ---- when it comes ------------------------------------------------------

    // Gangs with their hands free.
    private static func CanCome(sys: ref<CrimeEmpireSystem>, gang: String) -> Bool {
        return !sys.IsBroken(gang) && !sys.IsAtWar(gang) && !sys.GangIsAttacking(gang) && !CEStanding.IsAlly(sys, gang);
    }

    // The kinds that could happen today.
    public static func Possible(sys: ref<CrimeEmpireSystem>) -> array<Int32> {
        let out: array<Int32>;
        let owned = sys.OwnedAll();
        if ArraySize(owned) < CETroubleConfig.MinRackets() { return out; }
        let kind = 1;
        while kind <= 4 {
            if StrLen(CETrouble.Target(sys, kind)) > 0 { ArrayPush(out, kind); }
            kind += 1;
        }
        return out;
    }

    // Who a kind would strike today: a racket, or the gang for a kidnapping. "" when it cannot happen.
    public static func Target(sys: ref<CrimeEmpireSystem>, kind: Int32) -> String {
        if kind == 3 {
            if sys.GetRank() < CETroubleConfig.KidnapRank() || !IsDefined(CETrouble.Victim(sys)) { return ""; }
            return CETrouble.Kidnapper(sys);
        }
        if kind == 4 {
            let room = sys.FindBusiness(CETrouble.CountRoom(sys));
            return IsDefined(room) && sys.GetTakings() >= sys.Grow(CETroubleConfig.StashMin()) && CETrouble.CanCome(sys, room.gang) ? room.id : "";
        }
        let owned = sys.OwnedAll();
        if kind == 2 && ArraySize(owned) < CETroubleConfig.SabotageRackets() { return ""; }
        let fit: array<String>;
        let open = sys.OwnedOpen();
        for b in open {
            let ripe = kind == 1 ? sys.GetPressure(b.gang) >= CETroubleConfig.DriveByPressure() : sys.GetFact("upg_" + b.id) > 0;
            if ripe && CETrouble.CanCome(sys, b.gang) { ArrayPush(fit, b.id); }
        }
        let n = ArraySize(fit);
        return n > 0 ? fit[RandRange(0, n)] : "";
    }

    // The angriest gang with its hands free, of those whose turf V works.
    private static func Kidnapper(sys: ref<CrimeEmpireSystem>) -> String {
        let best = "";
        let gangs = sys.GetGangs();
        for g in gangs {
            if sys.GetTurfCount(g.id) > 0 && CETrouble.CanCome(sys, g.id) && (StrLen(best) == 0 || sys.GetPressure(g.id) > sys.GetPressure(best)) { best = g.id; }
        }
        return best;
    }

    // Someone hired who is not away, nor at V's side.
    private static func Victim(sys: ref<CrimeEmpireSystem>) -> ref<CECrew> {
        let fit: array<ref<CECrew>>;
        let crew = sys.GetCrew();
        for c in crew {
            if sys.IsHired(c.id) && sys.CrewDaysLeft(c.id) == 0 && !Equals(CECrewRules.With(sys), c.id) { ArrayPush(fit, c); }
        }
        let n = ArraySize(fit);
        return n > 0 ? fit[RandRange(0, n)] : null;
    }

    // Where the takings are kept: the headquarters, else the best earner with a spot, else the best earner.
    public static func CountRoom(sys: ref<CrimeEmpireSystem>) -> String {
        let base = sys.GetBase();
        if StrLen(base) > 0 && sys.IsOwned(base) { return base; }
        let best: ref<CEBusiness>;
        let owned = sys.OwnedAll();
        for b in owned {
            let placed = sys.HasLocation(b.id);
            if !IsDefined(best) || (placed && !sys.HasLocation(best.id)) || (Equals(placed, sys.HasLocation(best.id)) && sys.DayIncome(b) > sys.DayIncome(best)) { best = b; }
        }
        return IsDefined(best) ? best.id : "";
    }

    // target: as Target() gives it.
    public static func Start(sys: ref<CrimeEmpireSystem>, kind: Int32, target: String) -> Void {
        let day = sys.GetDay();
        let gang = target;
        let days = CETroubleConfig.DriveByDays();
        if kind == 3 {
            let who = CETrouble.Victim(sys);
            if !IsDefined(who) { return; }
            days = CETroubleConfig.KidnapDays();
            sys.SetFact("trouble_who", CETrouble.CrewIndex(sys, who.id) + 1);
            sys.SetFact("trouble_amt", sys.Grow(CETroubleConfig.RansomBase()) + CETroubleConfig.RansomWages() * sys.WageOf(who));
            CETrouble.FindHideout(sys, gang);
            sys.SetFact("crewpost_" + who.id, 0);
            // Past the deadline: only the end of this sets them free.
            CETrouble.SendAway(sys, who.id, days + CETroubleConfig.RefusedDays());
        } else {
            let b = sys.FindBusiness(target);
            gang = b.gang;
            if kind == 2 { days = CETroubleConfig.SabotageDays(); } else if kind == 4 { days = CETroubleConfig.StashDays(); }
            sys.SetFact("trouble_at", sys.BusinessIndex(target) + 1);
        }
        sys.SetFact("trouble_gang", sys.GangIndex(gang) + 1);
        sys.SetFact("trouble_end", day + days + 1);
        sys.SetFact("trouble_go", 0);
        sys.SetFact("trouble", kind);
        CEPhone.Send(sys, CETrouble.Text(kind), CETrouble.About(sys), 0);
    }

    public static func FindHideoutAgain(sys: ref<CrimeEmpireSystem>) -> Void {
        let g = sys.FindGang(CETrouble.Gang(sys));
        if IsDefined(g) { CETrouble.FindHideout(sys, g.id); }
    }

    // A fast-travel point in any of the gang's districts, away from V's rackets
    // and not where the last one was.
    private static func FindHideout(sys: ref<CrimeEmpireSystem>, gang: String) -> Void {
        sys.SetFact("trouble_set", 0);
        let fit: array<ref<CESpot>>;
        let zones: array<String>;   // the district of each
        let tried: array<String>;
        let list = sys.GetBusinesses();
        let owned = sys.OwnedAll();
        for b in list {
            // Dogtown only if V has a way in.
            let open = !Equals(b.district, "Dogtown") || sys.DistrictOwned(b.district) > 0;
            if open && Equals(b.gang, gang) && !ArrayContains(tried, b.district) {
                ArrayPush(tried, b.district);
                let there = sys.SpotsIn(CETerritory.EnumOf(b.district));
                for spot in there {
                    let clear = true;
                    for mine in owned {
                        if sys.HasLocation(mine.id) && Vector4.Distance(sys.GetLocation(mine.id), spot.pos) < CETroubleConfig.RescueGap() { clear = false; }
                    }
                    if clear {
                        ArrayPush(fit, spot);
                        ArrayPush(zones, b.district);
                    }
                }
            }
        }
        let spot = CETrouble.PickHideout(fit, zones, sys.PosFrom("trouble_lx", "trouble_ly", "trouble_lz"), RandRange(0, 1000), RandRange(0, 1000));
        if !IsDefined(spot) { return; }
        sys.PosTo("trouble_x", "trouble_y", "trouble_z", spot.pos);
        sys.PosTo("trouble_lx", "trouble_ly", "trouble_lz", spot.pos);
        sys.SetFact("trouble_set", 1);
    }

    // A district first, so one full of fast-travel points comes up no more often
    // than the others, then a point in it. The last hideout only if it is all there is.
    // zones: the district of each spot. The rolls are any numbers from 0 up.
    public static func PickHideout(spots: array<ref<CESpot>>, zones: array<String>, last: Vector4, district: Int32, point: Int32) -> ref<CESpot> {
        let fresh: array<ref<CESpot>>;
        let where: array<String>;
        let names: array<String>;
        let i = 0;
        while i < ArraySize(spots) {
            if Vector4.Distance(spots[i].pos, last) > 5.0 {
                ArrayPush(fresh, spots[i]);
                ArrayPush(where, zones[i]);
                if !ArrayContains(names, zones[i]) { ArrayPush(names, zones[i]); }
            }
            i += 1;
        }
        if ArraySize(fresh) == 0 { return ArraySize(spots) > 0 ? spots[0] : null; }
        let zone = names[district % ArraySize(names)];
        let there: array<ref<CESpot>>;
        i = 0;
        while i < ArraySize(fresh) {
            if Equals(where[i], zone) { ArrayPush(there, fresh[i]); }
            i += 1;
        }
        return there[point % ArraySize(there)];
    }

    public static func CrewIndex(sys: ref<CrimeEmpireSystem>, id: String) -> Int32 {
        let crew = sys.GetCrew();
        let i = 0;
        while i < ArraySize(crew) {
            if Equals(crew[i].id, id) { return i; }
            i += 1;
        }
        return -1;
    }

    // ---- by phone -----------------------------------------------------------

    public static func Text(kind: Int32) -> Int32 { return 499 + kind; }

    // What its text is about: the lieutenant for a kidnapping, else the racket.
    public static func About(sys: ref<CrimeEmpireSystem>) -> Int32 {
        return sys.GetFact(CETrouble.Kind(sys) == 3 ? "trouble_who" : "trouble_at") - 1;
    }

    // What V can reply now: 1 on my way, 2 leave it to the guards, 3 send crew, 4 let it happen, 5 pay.
    public static func Acts(sys: ref<CrimeEmpireSystem>) -> array<Int32> {
        let acts: array<Int32>;
        let kind = CETrouble.Kind(sys);
        if kind == 3 { ArrayPush(acts, 5); }
        if CETrouble.HasSpot(sys) { ArrayPush(acts, 1); }
        if kind == 2 && CEPhone.Reach(sys) >= CETroubleConfig.SendReach() && IsDefined(sys.BestFreeCrew()) { ArrayPush(acts, 3); }
        ArrayPush(acts, kind == 1 || kind == 4 ? 2 : 4);
        return acts;
    }

    public static func Label(sys: ref<CrimeEmpireSystem>, act: Int32) -> String {
        let kind = CETrouble.Kind(sys);
        switch act {
            case 1: return kind == 2 ? "I'll handle it" : (kind == 3 ? "I'm coming for them" : "On my way");
            case 2: return kind == 4 ? "Lock it down" : "The guards can handle it";
            case 3:
                let crew = sys.BestFreeCrew();
                return "Send " + (IsDefined(crew) ? crew.name : "somebody");
            case 4: return kind == 3 ? "They knew the risks" : "Leave it";
        }
        return "Pay";   // the phone adds the price
    }

    // What each reply does.
    public static func Hint(sys: ref<CrimeEmpireSystem>, acts: array<Int32>) -> String {
        let kind = CETrouble.Kind(sys);
        let hint = "";
        for act in acts {
            if StrLen(hint) > 0 { hint += " "; }
            switch act {
                case 1: hint += CETrouble.Label(sys, act) + ": it goes on your map, and you fight them there."; break;
                case 2: hint += CETrouble.Label(sys, act) + ": the guards do it without you, " + IntToString(CETrouble.Odds(sys)) + "% to hold."; break;
                case 3: hint += CETrouble.Label(sys, act) + ": they go alone, " + IntToString(CETrouble.SendChance(sys, sys.BestFreeCrew())) + "% to stop it."; break;
                case 4: hint += CETrouble.Label(sys, act) + (kind == 3 ? ": you don't pay and don't go." : ": it blows, and the racket earns less for a while."); break;
                default: hint += "Pay: they are back tomorrow.";
            }
        }
        return hint;
    }

    public static func Act(sys: ref<CrimeEmpireSystem>, act: Int32) -> String {
        if act == 1 || act == 2 {
            sys.SetFact("trouble_go", act);
        } else if act == 3 {
            return CETrouble.SendCrew(sys);
        } else if act == 4 {
            CETrouble.Lose(sys);
        } else {
            let who = CETrouble.Who(sys);
            let gang = CETrouble.GangName(sys);
            CETrouble.Clear(sys);
            CETrouble.SendAway(sys, who.id, 1);
            sys.AddLoyalty(who.id, CETroubleConfig.PaidLoyalty());
            sys.Notify("The " + gang + " have their money. " + who.name + " is back tomorrow.");
        }
        return "";
    }

    // Answers its text, as V would. For the tests.
    public static func Reply(sys: ref<CrimeEmpireSystem>, act: Int32) -> String {
        let m = CEPhone.Find(sys, CETrouble.Text(CETrouble.Kind(sys)), CETrouble.About(sys));
        if !IsDefined(m) { return "No text to answer"; }
        let acts = CETrouble.Acts(sys);
        return CEPhone.Answer(sys, m.slot, ArrayFindFirst(acts, act));
    }

    public static func SendChance(sys: ref<CrimeEmpireSystem>, c: ref<CECrew>) -> Int32 {
        return Clamp(CETroubleConfig.SendBase() + sys.SkillOf(c), 10, 95);
    }

    private static func SendCrew(sys: ref<CrimeEmpireSystem>) -> String {
        let c = sys.BestFreeCrew();
        if !IsDefined(c) { return "No free crew"; }
        let chance = CETrouble.SendChance(sys, c);
        CETrouble.SendAway(sys, c.id, CETroubleConfig.SendDays());
        if sys.Roll(Cast<Float>(chance) / 100.0) {
            let place = CETrouble.Name(sys);
            CETrouble.Clear(sys);
            CEJournal.Say(sys, "trouble", true);
            sys.Notify(c.name + " cut the wires at the " + place + ". Back tomorrow.");
        } else {
            sys.AddLoyalty(c.id, -CETroubleConfig.SendLoyalty());
            CETrouble.Lose(sys);
        }
        return "";
    }

    // Away, not hurt (CrimeEmpireSystem.IsInjured).
    private static func SendAway(sys: ref<CrimeEmpireSystem>, id: String, days: Int32) -> Void {
        sys.SetFact("crewback_" + id, sys.GetDay() + days + 1);
        sys.SetFact("crewout_" + id, sys.GetDay() + days + 1);
        sys.SetFact("crewjob_" + id, 0);
        sys.SetFact("crewbonus_" + id, 0);
        sys.SetFact("strike_" + id, 0);
    }

    // ---- how it ends --------------------------------------------------------

    // Over, with no outcome: whoever is held walks free. Every ending goes through here.
    public static func Clear(sys: ref<CrimeEmpireSystem>) -> Void {
        let kind = CETrouble.Kind(sys);
        if kind == 0 { return; }
        CEPhone.Forget(sys, CETrouble.Text(kind), -1);
        let who = CETrouble.Who(sys);
        if IsDefined(who) {
            sys.SetFact("crewback_" + who.id, 0);
            sys.SetFact("crewout_" + who.id, 0);   // home early: an injury later may end on that same day
        }
        for key in ["trouble", "trouble_at", "trouble_gang", "trouble_end", "trouble_who", "trouble_amt", "trouble_go", "trouble_set", "trouble_x", "trouble_y", "trouble_z"] { sys.SetFact(key, 0); }
        sys.SetFact("trouble_next", sys.GetDay() + CETroubleConfig.QuietDays() + 1);
    }

    // Fought out in person. Lost only comes from sabotage: V left, or the charges blew.
    public static func Report(sys: ref<CrimeEmpireSystem>, won: Bool) -> Void {
        let kind = CETrouble.Kind(sys);
        if kind == 0 { return; }
        if !won {
            CETrouble.Lose(sys);
            return;
        }
        let gang = CETrouble.Gang(sys);
        let name = CETrouble.GangName(sys);
        let place = CETrouble.Name(sys);
        let who = CETrouble.Who(sys);
        CETrouble.Clear(sys);
        CEJournal.Say(sys, "trouble", true);
        if kind != 2 { sys.SetPressure(gang, sys.GetPressure(gang) - CETroubleConfig.WinPressure()); }
        if kind == 1 {
            sys.Notify("Nobody shoots up the " + place + " while you're standing there. The " + name + " got the message.");
        } else if kind == 2 {
            sys.Notify("The charges at the " + place + " never went off.");
        } else if kind == 3 {
            sys.AddLoyalty(who.id, CETroubleConfig.RescueLoyalty());
            sys.Emit("rescued", who.id, 0);
            sys.Notify(who.name + " is out, and won't forget who came.");
        } else {
            sys.Notify("The takings are safe. The " + name + " went home with nothing.");
        }
    }

    // Nobody but the guards, or the captive's own wits.
    public static func Dice(sys: ref<CrimeEmpireSystem>) -> Void {
        let kind = CETrouble.Kind(sys);
        if kind == 0 { return; }
        if !sys.Roll(Cast<Float>(CETrouble.Odds(sys)) / 100.0) {
            CETrouble.Lose(sys);
            return;
        }
        let gang = CETrouble.GangName(sys);
        let place = CETrouble.Name(sys);
        let who = CETrouble.Who(sys);
        CETrouble.Clear(sys);
        if kind == 3 {
            CETrouble.SendAway(sys, who.id, 1);
            CEJournal.Say(sys, "trouble", true);
            sys.Notify(who.name + " slipped away from the " + gang + ". Back tomorrow.");
        } else {
            CEJournal.Say(sys, "trouble", true);
            sys.Notify("Your guards saw the " + gang + " off at the " + place + ".");
        }
    }

    // Time ran out. Sabotage and a rescue V could have gone to are lost; the rest is up to the dice.
    public static func RunOut(sys: ref<CrimeEmpireSystem>) -> Void {
        let kind = CETrouble.Kind(sys);
        if (kind == 2 || kind == 3) && CETrouble.HasSpot(sys) { CETrouble.Lose(sys); } else { CETrouble.Dice(sys); }
    }

    private static func Lose(sys: ref<CrimeEmpireSystem>) -> Void {
        CEJournal.Say(sys, "trouble", false);
        let kind = CETrouble.Kind(sys);
        let day = sys.GetDay();
        let gang = CETrouble.GangName(sys);
        let place = CETrouble.Name(sys);
        let id = CETrouble.Racket(sys);
        let who = CETrouble.Who(sys);
        CETrouble.Clear(sys);
        if kind == 1 {
            let guards = sys.GetGuards(id);
            for c in guards {
                CETrouble.SendAway(sys, c.id, sys.InjuryDays());
                sys.SetFact("crewout_" + c.id, 0);   // these are hurt
                sys.AddLoyalty(c.id, -CETroubleConfig.DriveByLoyalty());
            }
            sys.CloseFor(id, day, CETroubleConfig.DriveByCloseDays());
            // A bolt-hole can save it the day.
            let shut = sys.ClosedDays(id) > 0 ? " It's shut." : " It stays open.";
            sys.Notify("The " + gang + " shot up the " + place + "." + shut + (ArraySize(guards) > 0 ? " Your guards are hurt." : ""));
        } else if kind == 2 {
            let lost = CETrouble.LoseSecurity(sys, id);
            if StrLen(lost) == 0 { sys.CloseFor(id, day, CETroubleConfig.SabotageCloseDays()); }
            sys.SetFact("trouble_cut", sys.BusinessIndex(id) + 1);
            sys.SetFact("trouble_cutend", day + CETroubleConfig.SabotageCutDays());
            sys.Notify("The charges went off at the " + place + ". " + (StrLen(lost) > 0 ? lost + ": gone." : "It's shut.") + " It earns " + IntToString(CETroubleConfig.SabotageCut()) + "% less for " + CEFormat.Days(CETroubleConfig.SabotageCutDays()) + ".");
        } else if kind == 3 {
            CETrouble.SendAway(sys, who.id, CETroubleConfig.RefusedDays());
            sys.SetFact("trouble_sour_" + who.id, 1);
            sys.Notify("Nobody came for " + who.name + ". The " + gang + " will let go when they're bored.");
        } else if kind == 4 {
            let takings = sys.GetTakings();
            let stolen = sys.Percent(takings, CETroubleConfig.StashShare());
            if sys.HasUpgrade(id, 5) { stolen /= 2; }
            sys.SetTakings(takings - stolen);
            sys.Notify("The " + gang + " cleaned out the count room at the " + place + ": E$" + CEFormat.Eddies(stolen) + " gone.");
        }
    }

    // Wrecks one of a racket's security upgrades. Returns its name, "" when it has none.
    private static func LoseSecurity(sys: ref<CrimeEmpireSystem>, id: String) -> String {
        let there: array<ref<CEUpgrade>>;
        let all = sys.GetRacketUpgrades();
        for u in all {
            if (CEConfig.Bit(u.bit) & CEConfig.SecurityMask()) != 0 && sys.HasUpgrade(id, u.bit) { ArrayPush(there, u); }
        }
        let n = ArraySize(there);
        if n == 0 { return ""; }
        let gone = there[RandRange(0, n)];
        sys.SetFact("upg_" + id, sys.GetFact("upg_" + id) & ~CEConfig.Bit(gone.bit));
        return gone.name;
    }

    // ---- testing ------------------------------------------------------------

    // V's racket nearest to V, "" when none has a spot.
    public static func Nearest(sys: ref<CrimeEmpireSystem>) -> String {
        let best = "";
        let owned = sys.OwnedAll();
        for b in owned {
            let d = sys.SpotDistance(b.id);
            if d >= 0 && (StrLen(best) == 0 || d < sys.SpotDistance(best)) { best = b.id; }
        }
        return best;
    }

    // Starts one now, whatever the odds and most of the requirements. racketId: where,
    // or on whose turf for a kidnapping; "" for the count room or the angriest gang.
    public static func Stage(sys: ref<CrimeEmpireSystem>, kind: Int32, racketId: String) -> String {
        if CETrouble.Kind(sys) > 0 { return "One trouble at a time"; }
        if kind < 1 || kind > 4 { return "Unknown trouble"; }
        if StrLen(racketId) == 0 && kind == 4 { racketId = CETrouble.CountRoom(sys); }
        let target = racketId;
        let gang = "";
        if kind == 3 {
            if !IsDefined(CETrouble.Victim(sys)) { return "Nobody on the crew to take"; }
            let b = sys.FindBusiness(racketId);
            gang = IsDefined(b) ? b.gang : CETrouble.Kidnapper(sys);
            target = gang;
            if StrLen(gang) == 0 { return "No gang with its hands free"; }
        } else {
            let b = sys.FindBusiness(racketId);
            if !IsDefined(b) || !sys.IsOwned(racketId) { return "You run no racket with a spot on the map"; }
            gang = b.gang;
        }
        if sys.IsBroken(gang) { return "That gang is finished"; }
        CETrouble.Start(sys, kind, target);
        return "";
    }
}

public class CETroubleFeature extends CEFeature {
    private let m_testing: Bool;
    private let m_fighting: Bool;   // V is in the middle of it
    private let m_expected: Int32;
    private let m_spotsTried: Int32;   // how many points there were at the last look

    public func Owner() -> Int32 { return 5; }

    // A kidnapping right after loading finds no hideout, because the fast-travel
    // points are not there yet. Look again once they are.
    public func WorldTick(world: ref<CrimeEmpireWorld>, sys: ref<CrimeEmpireSystem>, player: ref<PlayerPuppet>, dt: Float) -> Void {
        if CETrouble.Kind(sys) != 3 || CETrouble.HasSpot(sys) { return; }
        let count = sys.CountSpots();
        if count == this.m_spotsTried { return; }
        this.m_spotsTried = count;
        CETrouble.FindHideoutAgain(sys);
        sys.Debug("looked for a hideout again, " + (CETrouble.HasSpot(sys) ? "found one" : "none"));
    }

    public func FactKeys(sys: ref<CrimeEmpireSystem>) -> array<String> {
        let keys: array<String> = ["trouble", "trouble_at", "trouble_gang", "trouble_end", "trouble_who", "trouble_amt", "trouble_go", "trouble_set", "trouble_x", "trouble_y", "trouble_z", "trouble_lx", "trouble_ly", "trouble_lz", "trouble_next", "trouble_cut", "trouble_cutend"];
        let crew = sys.GetCrew();
        for c in crew { ArrayPush(keys, "trouble_sour_" + c.id); }
        return keys;
    }

    public func RunDay(sys: ref<CrimeEmpireSystem>, day: Int32) -> Void {
        let percent = sys.GetSettings().troublePercent;
        this.Homecoming(sys, percent > 0);
        if CETrouble.Kind(sys) > 0 {
            if percent <= 0 || CETrouble.IsMoot(sys) {
                CETrouble.Clear(sys);
            } else if day >= sys.GetFact("trouble_end") - 1 && !this.m_fighting {
                CETrouble.RunOut(sys);
            }
            return;
        }
        // Not in the middle of the other rules' self-tests, which force their rolls.
        if percent <= 0 || day < sys.GetFact("trouble_next") || (sys.IsQuiet() && !this.m_testing) { return; }
        let kinds = CETrouble.Possible(sys);
        let n = ArraySize(kinds);
        if n == 0 || !sys.Happens(Cast<Float>(CETroubleConfig.BaseChance() * percent) / 10000.0) { return; }
        let kind = kinds[RandRange(0, n)];
        CETrouble.Start(sys, kind, CETrouble.Target(sys, kind));
    }

    // Someone V gave up on is back, and remembers it.
    private func Homecoming(sys: ref<CrimeEmpireSystem>, sour: Bool) -> Void {
        let crew = sys.GetCrew();
        for c in crew {
            if sys.GetFact("trouble_sour_" + c.id) > 0 && sys.CrewDaysLeft(c.id) == 0 {
                sys.SetFact("trouble_sour_" + c.id, 0);
                if sour && sys.IsHired(c.id) {
                    sys.AddLoyalty(c.id, -CETroubleConfig.RefusedLoyalty());
                    sys.Notify(c.name + " is back, and knows nobody came.");
                }
            }
        }
    }

    public func Heard(sys: ref<CrimeEmpireSystem>, event: String, id: String, amount: Int32) -> Void {
        if !Equals(event, "crew_gone") { return; }
        sys.SetFact("trouble_sour_" + id, 0);
        let who = CETrouble.Who(sys);
        if IsDefined(who) && Equals(who.id, id) { CETrouble.Clear(sys); }
    }

    public func Modify(sys: ref<CrimeEmpireSystem>, what: String, id: String, value: Int32) -> Int32 {
        if !Equals(what, "income") || !this.IsCut(sys, id) { return value; }
        return value - sys.Percent(value, CETroubleConfig.SabotageCut());
    }

    private func IsCut(sys: ref<CrimeEmpireSystem>, id: String) -> Bool {
        let cut = sys.GetFact("trouble_cut");
        return cut > 0 && sys.GetDay() <= sys.GetFact("trouble_cutend") && cut == sys.BusinessIndex(id) + 1 && sys.GetSettings().troublePercent > 0;
    }

    // While V fights it out the deadline waits.
    public func FightBegan(world: ref<CrimeEmpireWorld>, sys: ref<CrimeEmpireSystem>, kind: Int32, id: String, center: Vector4) -> Void {
        if kind == 9 { this.m_fighting = true; }
    }
    public func FightEnded(world: ref<CrimeEmpireWorld>, sys: ref<CrimeEmpireSystem>, kind: Int32, id: String, won: Bool) -> Void {
        if kind == 9 { this.m_fighting = false; }
    }

    // ---- the texts ----------------------------------------------------------

    public func Write(sys: ref<CrimeEmpireSystem>, m: ref<CEMessage>) -> Bool {
        let kind = CETrouble.Kind(sys);
        if CETrouble.IsMoot(sys) || m.kind != CETrouble.Text(kind) || m.a != CETrouble.About(sys) { return false; }
        let gang = CETrouble.GangName(sys);
        let place = CETrouble.Name(sys);
        m.sender = kind == 3 ? "gang:" + CETrouble.Gang(sys) : "lookout";
        m.days = Max(sys.GetFact("trouble_end") - 1 - m.day, 1);
        if kind == 1 {
            m.text = "Car full of " + gang + " asking the way to the " + place + ". Drive-by, tonight. Windows down, irons out.";
        } else if kind == 2 {
            m.text = "Some gonk's inside the " + place + " with a bag of charges. " + gang + ", by the ink. Get here before it all goes boom.";
        } else if kind == 3 {
            let who = CETrouble.Who(sys);
            m.text = CEBossConfig.Ransom(CETrouble.Gang(sys), who.name, CEFormat.Eddies(sys.GetFact("trouble_amt")), CEFormat.Days(CETroubleConfig.KidnapDays()));
        } else {
            m.text = "The " + gang + " know where we count our scratch. They're hitting the " + place + " for the takings, all E$" + CEFormat.Eddies(sys.GetTakings()) + ".";
        }
        if !CETrouble.HasSpot(sys) {
            m.text += kind == 3 ? " (Nobody knows where they're held. Pay, or hope they slip away.)" : " (No spot on the map to meet them at: it comes down to the guards.)";
        }
        if m.answered > 0 {
            m.Chosen(CETrouble.Label(sys, sys.GetFact("trouble_go")));
            return true;
        }
        let acts = CETrouble.Acts(sys);
        for act in acts { m.Reply(CETrouble.Label(sys, act), act == 5 ? sys.GetFact("trouble_amt") : 0); }
        m.hint = CETrouble.Hint(sys, acts);
        return true;
    }

    // An unanswered one just runs out, in RunDay.
    public func Answered(sys: ref<CrimeEmpireSystem>, m: ref<CEMessage>, choice: Int32) -> String {
        let acts = CETrouble.Acts(sys);
        return CETrouble.Act(sys, acts[choice]);
    }

    // ---- pages --------------------------------------------------------------

    public func Alerts(sys: ref<CrimeEmpireSystem>) -> array<String> {
        let out: array<String>;
        if !CETrouble.IsMoot(sys) { ArrayPush(out, CETrouble.Line(sys)); }
        return out;
    }

    public func Rows(sys: ref<CrimeEmpireSystem>, page: String) -> array<ref<CERow>> {
        let rows: array<ref<CERow>>;
        if Equals(page, "turf") {
            if !CETrouble.IsMoot(sys) { ArrayPush(rows, CERow.Make(CETrouble.Line(sys), "", 3)); }
            let list = sys.GetBusinesses();
            let left = sys.GetFact("trouble_cutend") - sys.GetDay();
            for b in list {
                if left > 0 && this.IsCut(sys, b.id) { ArrayPush(rows, CERow.Make("The " + b.name + " earns " + IntToString(CETroubleConfig.SabotageCut()) + "% less for " + CEFormat.Days(left) + ".", "Sabotage", 2)); }
            }
        } else if Equals(page, "testing") {
            let free = CETrouble.Kind(sys) == 0;
            ArrayPush(rows, CERow.Make("Trouble", free ? "" : CETrouble.Line(sys), 0)
                .Button("Drive-by at the nearest racket", "stage:1", free)
                .Button("Sabotage at the nearest racket", "stage:2", free)
                .Button("Kidnap a lieutenant", "stage:3", free)
                .Button("Raid the stash", "stage:4", free)
                .Button("Settle the open trouble by the dice", "dice", !free));
        }
        return rows;
    }

    public func Command(sys: ref<CrimeEmpireSystem>, command: String) -> String {
        if Equals(command, "dice") {
            if CETrouble.Kind(sys) == 0 { return "No trouble right now"; }
            CETrouble.Dice(sys);
            return "";
        }
        if !StrBeginsWith(command, "stage:") { return "Unknown command"; }
        let kind = StringToInt(StrAfterFirst(command, ":"));
        return CETrouble.Stage(sys, kind, kind == 1 || kind == 2 ? CETrouble.Nearest(sys) : "");
    }

    public func CallOff(sys: ref<CrimeEmpireSystem>) -> Void { CETrouble.Clear(sys); }

    // ---- self-test ----------------------------------------------------------

    public func Tests() -> array<ref<CETest>> {
        return [
            CETest.Of("trouble.coming.rules", ""),
            CETest.Of("trouble.kinds.rules", ""),
            CETest.Of("trouble.driveby.rules", "phone"),
            CETest.Of("trouble.sabotage.rules", "phone"),
            CETest.Of("trouble.kidnap.rules", "phone crew"),
            CETest.Of("trouble.stash.rules", "phone money"),
            CETest.Of("trouble.blank.rules", ""),
            CETest.Of("trouble.driveby.world", "fight crew"),
            CETest.Of("trouble.sabotage.world", "fight"),
            CETest.Of("trouble.kidnap.world", "fight crew"),
            CETest.Of("trouble.stash.world", "fight")
        ];
    }

    public func SelfTest(sys: ref<CrimeEmpireSystem>, name: String) -> Void {
        let s = sys.GetSettings();
        let percent = s.troublePercent;
        let fighting = this.m_fighting;
        s.troublePercent = 100;
        this.m_testing = true;
        this.m_fighting = false;
        if Equals(name, "trouble.coming.rules") { this.TestComing(sys); }
        else if Equals(name, "trouble.kinds.rules") { this.TestKinds(sys); }
        else if Equals(name, "trouble.driveby.rules") { this.TestDriveBy(sys); }
        else if Equals(name, "trouble.sabotage.rules") { this.TestSabotage(sys); }
        else if Equals(name, "trouble.kidnap.rules") { this.TestKidnap(sys); }
        else if Equals(name, "trouble.stash.rules") { this.TestStash(sys); }
        else if Equals(name, "trouble.blank.rules") { this.CheckBlank(sys, "trouble"); }
        this.m_testing = false;
        this.m_fighting = fighting;
        s.troublePercent = percent;
    }

    // A blank empire with this many rackets, the first of them on the map, and every roll false.
    private func Setup(sys: ref<CrimeEmpireSystem>, rackets: Int32) -> Void {
        sys.TestBlank();
        sys.TestForce(1);
        let ids = ["kabuki_bd", "heywood_chop", "jpt_pachinko", "arroyo_clinic"];
        let i = 0;
        while i < rackets {
            sys.SetFact("lvl_" + ids[i], 1);
            i += 1;
        }
        sys.PosTo("posx_kabuki_bd", "posy_kabuki_bd", "posz_kabuki_bd", new Vector4(100.0, 200.0, 10.0, 1.0));
        sys.SetFact("posset_kabuki_bd", 1);
        sys.SetPressure("tyger", 40);
    }

    private func Can(sys: ref<CrimeEmpireSystem>, kind: Int32) -> Bool {
        let kinds = CETrouble.Possible(sys);
        return ArrayContains(kinds, kind);
    }

    // The open trouble's text, or null.
    private func Open(sys: ref<CrimeEmpireSystem>) -> ref<CEMessage> {
        return CEPhone.Find(sys, CETrouble.Text(CETrouble.Kind(sys)), CETrouble.About(sys));
    }

    private func NoTexts(sys: ref<CrimeEmpireSystem>) -> Bool {
        let list = CEPhone.Messages(sys);
        for m in list {
            if m.kind / 100 == this.Owner() { return false; }
        }
        return true;
    }

    private func TestComing(sys: ref<CrimeEmpireSystem>) -> Void {
        let s = sys.GetSettings();
        this.Setup(sys, 2);
        sys.TestForce(2);
        s.troublePercent = 0;
        sys.RunDays(3);
        sys.Check(CETrouble.Kind(sys) == 0 && this.NoTexts(sys), "trouble: none with the setting at 0");
        s.troublePercent = 100;
        this.Setup(sys, 1);
        sys.TestForce(2);
        sys.RunDays(3);
        sys.Check(CETrouble.Kind(sys) == 0, "trouble: none with one racket");
        this.Setup(sys, 2);
        sys.RunDays(3);
        sys.Check(CETrouble.Kind(sys) == 0, "trouble: none when the roll fails");
        this.Setup(sys, 2);
        sys.TestForce(2);
        sys.SetFact("trouble_next", 3);
        sys.RunDays(2);
        sys.Check(CETrouble.Kind(sys) == 0, "trouble: none inside the quiet days");
        sys.RunDays(1);
        sys.Check(CETrouble.Kind(sys) == 1 && IsDefined(this.Open(sys)), "trouble: then it comes, of a kind that is possible, with a text");
        let why = CETrouble.Stage(sys, 4, "");
        sys.Check(!Equals(why, "") && CETrouble.Kind(sys) == 1, "trouble: only one at a time");
        sys.RunDays(1);
        sys.Check(CETrouble.Kind(sys) == 0 && sys.GetFact("trouble_next") == sys.GetDay() + CETroubleConfig.QuietDays() + 1, "trouble: after it, quiet days");
        this.Setup(sys, 2);
        CETrouble.Stage(sys, 1, "kabuki_bd");
        s.troublePercent = 0;
        sys.RunDays(1);
        sys.Check(CETrouble.Kind(sys) == 0 && sys.ClosedDays("kabuki_bd") == 0 && this.NoTexts(sys), "trouble: turned off, an open one goes away without harm");
        s.troublePercent = 100;
    }

    private func TestKinds(sys: ref<CrimeEmpireSystem>) -> Void {
        this.Setup(sys, 2);
        sys.Check(this.Can(sys, 1) && !this.Can(sys, 2) && !this.Can(sys, 3) && !this.Can(sys, 4), "trouble: a small empire only sees drive-bys");
        sys.SetPressure("tyger", CETroubleConfig.DriveByPressure() - 1);
        sys.Check(!this.Can(sys, 1), "trouble: and only from a gang that is angry enough");
        sys.SetPressure("tyger", 40);
        sys.SetFact("closed_kabuki_bd", 5);
        sys.Check(!this.Can(sys, 1), "trouble: and not at a closed racket");
        sys.SetFact("closed_kabuki_bd", 0);
        sys.SetFact("threat_kabuki_bd", 5);
        sys.Check(!this.Can(sys, 1), "trouble: not from a gang already attacking");
        sys.SetFact("threat_kabuki_bd", 0);
        sys.SetFact("war_a", sys.GangIndex("tyger") + 1);
        sys.SetFact("war_b", sys.GangIndex("animals") + 1);
        sys.Check(!this.Can(sys, 1), "trouble: nor one at war");
        sys.SetFact("war_a", 0);
        sys.SetFact("war_b", 0);
        sys.SetFact("broken_tyger", 1);
        sys.Check(!this.Can(sys, 1), "trouble: nor a broken one");

        this.Setup(sys, 3);
        sys.SetFact("upg_kabuki_bd", 1);
        let three = this.Can(sys, 2);
        this.Setup(sys, 4);
        let bare = this.Can(sys, 2);
        sys.SetFact("upg_kabuki_bd", 1);
        sys.Check(!three && !bare && this.Can(sys, 2), "trouble: sabotage takes four rackets and an upgrade");

        this.Setup(sys, 2);
        sys.SetFact("crew_brick", 1);
        let low = this.Can(sys, 3);
        let ranks = CEConfig.RankThresholds();
        sys.SetFact("stat_earned", ranks[CETroubleConfig.KidnapRank()]);
        let ripe = this.Can(sys, 3);
        sys.SetFact("crewback_brick", 5);
        sys.Check(!low && ripe && !this.Can(sys, 3), "trouble: a kidnapping takes rank and a lieutenant who is around");

        sys.SetTakings(CETroubleConfig.StashMin() - 1);
        low = this.Can(sys, 4);
        sys.SetTakings(CETroubleConfig.StashMin());
        sys.Check(!low && this.Can(sys, 4) && Equals(CETrouble.CountRoom(sys), "kabuki_bd"), "trouble: a stash raid takes a full count room, at a racket with a spot");
        sys.SetFact("base_id", sys.BusinessIndex("heywood_chop") + 1);
        sys.SetFact("base_lvl", 1);
        sys.Check(Equals(CETrouble.CountRoom(sys), "heywood_chop"), "trouble: or at the headquarters");
    }

    private func TestDriveBy(sys: ref<CrimeEmpireSystem>) -> Void {
        this.Setup(sys, 1);
        let why = CETrouble.Stage(sys, 1, "kabuki_bd");
        let m = this.Open(sys);
        sys.Check(Equals(why, "") && IsDefined(m) && Equals(m.sender, "lookout") && ArraySize(m.replies) == 2, "trouble: the lookout texts about a drive-by, with two replies");
        let alerts = this.Alerts(sys);
        sys.Check(ArraySize(alerts) == 1 && CETrouble.DaysLeft(sys) == 1 && CETrouble.Count(sys) == CETroubleConfig.DriveBySize(), "trouble: it is listed, and four are coming");
        sys.Check(Equals(CETrouble.Reply(sys, 1), "") && sys.HasFightLocation("trouble") && Equals(sys.GangAt("trouble"), "tyger") && Vector4.Distance(sys.GetFightLocation("trouble"), sys.GetLocation("kabuki_bd")) < 1.0, "trouble: 'On my way' puts the fight at the racket");
        CETrouble.Report(sys, true);
        sys.Check(CETrouble.Kind(sys) == 0 && sys.GetPressure("tyger") == 40 - CETroubleConfig.WinPressure() && sys.ClosedDays("kabuki_bd") == 0, "trouble: drive-by won in person");
        sys.Check(this.NoTexts(sys) && !sys.HasFightLocation("trouble"), "trouble: once it is over the text and the place are gone");

        this.Setup(sys, 1);
        CETrouble.Stage(sys, 1, "kabuki_bd");
        CETrouble.Reply(sys, 2);
        sys.Check(CETrouble.Kind(sys) == 1 && !sys.HasFightLocation("trouble"), "trouble: left to the guards, there is no fight for V");
        sys.TestForce(2);
        sys.RunDays(1);
        sys.Check(CETrouble.Kind(sys) == 0 && sys.ClosedDays("kabuki_bd") == 0, "trouble: and the guards can hold");

        this.Setup(sys, 1);
        sys.SetFact("crew_kenji", 1);
        sys.PostGuard("kenji", "kabuki_bd");
        CETrouble.Stage(sys, 1, "kabuki_bd");
        let loyalty = sys.GetLoyalty("kenji");
        CETrouble.Dice(sys);
        sys.Check(sys.ClosedDays("kabuki_bd") == CETroubleConfig.DriveByCloseDays() && sys.IsOwned("kabuki_bd"), "trouble: or fail: the place is shut, but still V's");
        sys.Check(sys.IsInjured("kenji") && sys.CrewDaysLeft("kenji") == sys.InjuryDays() && sys.GetLoyalty("kenji") == loyalty - CETroubleConfig.DriveByLoyalty(), "trouble: and whoever was posted there is hurt");

        this.Setup(sys, 1);
        sys.SetFact("posset_kabuki_bd", 0);
        CETrouble.Stage(sys, 1, "kabuki_bd");
        m = this.Open(sys);
        sys.Check(!sys.HasFightLocation("trouble") && IsDefined(m) && ArraySize(m.replies) == 1, "trouble: without a spot on the map V cannot go");
        this.m_fighting = true;
        sys.RunDays(1);
        sys.Check(CETrouble.Kind(sys) == 1, "trouble: the deadline waits for a fight under way");
        this.m_fighting = false;
        sys.RunDays(1);
        sys.Check(CETrouble.Kind(sys) == 0, "trouble: and otherwise the dice settle it");
        CETrouble.Stage(sys, 1, "kabuki_bd");
        sys.SetFact("held_kabuki_bd", 1);
        sys.Check(this.NoTexts(sys) && !sys.HasFightLocation("trouble"), "trouble: moot once the racket is lost");
    }

    private func TestSabotage(sys: ref<CrimeEmpireSystem>) -> Void {
        let b = sys.FindBusiness("kabuki_bd");
        this.Setup(sys, 1);
        sys.SetFact("upg_kabuki_bd", 1);
        CETrouble.Stage(sys, 2, "kabuki_bd");
        let m = this.Open(sys);
        sys.Check(IsDefined(m) && Equals(m.sender, "lookout") && ArraySize(m.replies) == 2 && CETrouble.Count(sys) == CETroubleConfig.SabotageSize(), "trouble: sabotage, with nobody to send");
        CETrouble.Reply(sys, 1);
        let there = sys.HasFightLocation("trouble");
        CETrouble.Report(sys, true);
        sys.Check(there && CETrouble.Kind(sys) == 0 && sys.HasUpgrade("kabuki_bd", 0) && sys.GetFact("trouble_cut") == 0, "trouble: stopped in person, nothing is lost");

        this.Setup(sys, 1);
        CETrouble.Stage(sys, 2, "kabuki_bd");
        CETrouble.Approach(sys, CETroubleConfig.SabotageNear() + 1.0);
        let passing = sys.HasFightLocation("trouble") && !CETrouble.IsTakenOn(sys);
        CETrouble.Approach(sys, CETroubleConfig.SabotageNear() - 1.0);
        sys.Check(passing && CETrouble.IsTakenOn(sys), "trouble: passing by commits V to nothing, walking up does");

        let mode = 2;
        while mode > 0 {
            this.Setup(sys, 1);
            sys.SetFact("upg_kabuki_bd", 1);
            sys.SetFact("crew_brick", 1);
            sys.SetFact("crew_kenji", 1);
            CETrouble.Stage(sys, 2, "kabuki_bd");
            m = this.Open(sys);
            let best = sys.BestFreeCrew();
            let loyalty = sys.GetLoyalty(best.id);
            sys.TestForce(mode);
            let why = CETrouble.Reply(sys, 3);
            let gone = IsDefined(m) && ArraySize(m.replies) == 3 && Equals(why, "") && CETrouble.Kind(sys) == 0 && sys.CrewDaysLeft(best.id) == CETroubleConfig.SendDays() && !sys.IsInjured(best.id);
            if mode == 2 {
                sys.Check(gone && sys.HasUpgrade("kabuki_bd", 0) && sys.GetLoyalty(best.id) == loyalty, "trouble: crew sent by text can stop it, and are away a day");
            } else {
                sys.Check(gone && !sys.HasUpgrade("kabuki_bd", 0) && sys.GetLoyalty(best.id) == loyalty - CETroubleConfig.SendLoyalty(), "trouble: or fail, and take it badly");
            }
            mode -= 1;
        }

        this.Setup(sys, 1);
        let full = sys.DayIncome(b);
        sys.SetFact("upg_kabuki_bd", 1);
        CETrouble.Stage(sys, 2, "kabuki_bd");
        CETrouble.Report(sys, false);
        sys.Check(!sys.HasUpgrade("kabuki_bd", 0) && sys.ClosedDays("kabuki_bd") == 0, "trouble: sabotage lost costs a security upgrade");
        let days = CETroubleConfig.SabotageCutDays();
        let less = full - sys.Percent(full, CETroubleConfig.SabotageCut());
        sys.RunDays(days);
        let cut = sys.GetTakings();
        sys.RunDays(1);
        sys.Check(less < full && cut == days * less && sys.GetTakings() == cut + full, "trouble: and a cut in income for exactly three days");
        this.Setup(sys, 1);
        CETrouble.Stage(sys, 2, "kabuki_bd");
        CETrouble.Reply(sys, 4);
        sys.Check(CETrouble.Kind(sys) == 0 && sys.ClosedDays("kabuki_bd") == CETroubleConfig.SabotageCloseDays(), "trouble: with none to lose the place is shut");
        this.Setup(sys, 1);
        sys.SetFact("upg_kabuki_bd", 1);
        CETrouble.Stage(sys, 2, "kabuki_bd");
        sys.TestForce(2);
        sys.RunDays(1);
        sys.Check(CETrouble.Kind(sys) == 0 && !sys.HasUpgrade("kabuki_bd", 0), "trouble: sabotage nobody goes to is lost, whatever the dice");
    }

    // Brick, posted at the den, is taken and held at a made-up spot.
    private func StageKidnap(sys: ref<CrimeEmpireSystem>) -> String {
        this.Setup(sys, 1);
        sys.SetFact("crew_brick", 1);
        sys.PostGuard("brick", "kabuki_bd");
        let why = CETrouble.Stage(sys, 3, "");
        sys.PosTo("trouble_x", "trouble_y", "trouble_z", new Vector4(900.0, 900.0, 10.0, 1.0));
        sys.SetFact("trouble_set", 1);
        return why;
    }

    // Three made-up points: two in one district, one in another.
    private func TestHideouts(sys: ref<CrimeEmpireSystem>) -> Void {
        let spots: array<ref<CESpot>>;
        let zones: array<String> = ["Watson", "Watson", "Westbrook"];
        let i = 0;
        while i < 3 {
            let spot = new CESpot();
            spot.pos = new Vector4(100.0 * Cast<Float>(i + 1), 0.0, 0.0, 1.0);
            ArrayPush(spots, spot);
            i += 1;
        }
        let nowhere = new Vector4(0.0, 0.0, 0.0, 1.0);
        let a = CETrouble.PickHideout(spots, zones, nowhere, 0, 0);
        let b = CETrouble.PickHideout(spots, zones, nowhere, 0, 1);
        let c = CETrouble.PickHideout(spots, zones, nowhere, 1, 5);
        sys.Check(a == spots[0] && b == spots[1] && c == spots[2], "trouble: a hideout can be in any of the gang's districts, at any point there");
        let again = false;
        i = 0;
        while i < 12 {
            if CETrouble.PickHideout(spots, zones, spots[0].pos, i / 3, i) == spots[0] { again = true; }
            i += 1;
        }
        sys.Check(!again, "trouble: never the same hideout twice running");
        ArrayResize(spots, 1);
        ArrayResize(zones, 1);
        let only = CETrouble.PickHideout(spots, zones, spots[0].pos, 4, 4);
        ArrayClear(spots);
        ArrayClear(zones);
        sys.Check(IsDefined(only) && !IsDefined(CETrouble.PickHideout(spots, zones, nowhere, 0, 0)), "trouble: unless it is the only one, and none is none");
    }

    private func TestKidnap(sys: ref<CrimeEmpireSystem>) -> Void {
        this.TestHideouts(sys);
        let why = this.StageKidnap(sys);
        let ransom = CETroubleConfig.RansomBase() + CETroubleConfig.RansomWages() * sys.WageOf(sys.FindCrew("brick"));
        let m = this.Open(sys);
        sys.Check(Equals(why, "") && IsDefined(m) && Equals(m.sender, "gang:tyger") && ArraySize(m.replies) == 3 && m.costs[0] == ransom && m.days == CETroubleConfig.KidnapDays(), "trouble: the gang texts its ransom, with three replies");
        sys.Check(!sys.IsFree("brick") && sys.CrewDaysLeft("brick") > CETroubleConfig.KidnapDays() && Equals(sys.GetCrewPost("brick"), ""), "trouble: whoever is held is away and off their post");
        sys.Check(CETrouble.IsHeld(sys, "brick") && !sys.IsInjured("brick") && !CETrouble.IsHeld(sys, "kenji"), "trouble: held, and not laid up");
        sys.Check(!sys.HasFightLocation("trouble"), "trouble: no rescue until V says so");
        let money = sys.GetMoney();
        let loyalty = sys.GetLoyalty("brick");
        why = CETrouble.Reply(sys, 5);
        sys.Check(Equals(why, "") && sys.GetMoney() == money - ransom && CETrouble.Kind(sys) == 0 && sys.CrewDaysLeft("brick") == 1 && sys.GetLoyalty("brick") == loyalty + CETroubleConfig.PaidLoyalty(), "trouble: paid, they are back the next day");
        sys.Check(!CETrouble.IsHeld(sys, "brick") && !sys.IsInjured("brick"), "trouble: on the way home, neither held nor laid up");

        this.StageKidnap(sys);
        loyalty = sys.GetLoyalty("brick");
        CETrouble.Reply(sys, 1);
        sys.Check(sys.HasFightLocation("trouble") && Vector4.Distance(sys.GetFightLocation("trouble"), new Vector4(900.0, 900.0, 10.0, 1.0)) < 1.0 && CETrouble.Count(sys) == CETroubleConfig.RescueSize(), "trouble: 'I'm coming' opens the rescue");
        let due = sys.GetFact("crewback_brick");
        CETrouble.Report(sys, true);
        sys.Check(CETrouble.Kind(sys) == 0 && sys.IsFree("brick") && sys.GetLoyalty("brick") == loyalty + CETroubleConfig.RescueLoyalty() && sys.GetPressure("tyger") == 40 - CETroubleConfig.WinPressure() && this.NoTexts(sys), "trouble: rescued, they are back at once");
        sys.SetFact("crewback_brick", due);
        sys.Check(due > 0 && sys.IsInjured("brick"), "trouble: hurt later, they are laid up, also until the day the gang would have let go");

        this.StageKidnap(sys);
        CETrouble.Reply(sys, 4);
        sys.RunDays(CETroubleConfig.RefusedDays() - 1);
        loyalty = sys.GetLoyalty("brick");
        sys.Check(CETrouble.Kind(sys) == 0 && sys.CrewDaysLeft("brick") == 1, "trouble: refused, they stay gone");
        sys.Check(CETrouble.IsHeld(sys, "brick") && !sys.IsInjured("brick"), "trouble: still in the gang's hands");
        sys.RunDays(1);
        sys.Check(!CETrouble.IsHeld(sys, "brick"), "trouble: until the gang lets go");
        // The day's pay is worth one.
        sys.Check(sys.IsFree("brick") && sys.GetLoyalty("brick") == loyalty + 1 - CETroubleConfig.RefusedLoyalty(), "trouble: and come back after five days, bitter");

        this.StageKidnap(sys);
        sys.TestForce(2);
        sys.RunDays(1);
        let still = CETrouble.Kind(sys) == 3;
        sys.RunDays(1);
        sys.Check(still && CETrouble.Kind(sys) == 0 && sys.CrewDaysLeft("brick") == CETroubleConfig.RefusedDays(), "trouble: no answer in two days counts as a refusal");

        this.StageKidnap(sys);
        sys.SetFact("trouble_set", 0);
        m = this.Open(sys);
        CETrouble.Reply(sys, 1);
        sys.Check(IsDefined(m) && ArraySize(m.replies) == 2 && !sys.HasFightLocation("trouble"), "trouble: no rescue without a place");
        sys.TestForce(2);
        CETrouble.Dice(sys);
        sys.Check(CETrouble.Kind(sys) == 0 && sys.CrewDaysLeft("brick") == 1, "trouble: but they may slip away");

        this.Setup(sys, 1);
        sys.SetFact("crew_brick", 1);
        let person = sys.GetSettings().crewInPerson;
        sys.GetSettings().crewInPerson = true;
        CECrewRules.Join(sys, "brick");
        sys.Check(!Equals(CETrouble.Stage(sys, 3, ""), "") && CETrouble.Kind(sys) == 0, "trouble: nobody is taken from V's side");
        sys.GetSettings().crewInPerson = person;

        this.StageKidnap(sys);
        this.CallOff(sys);
        sys.Check(CETrouble.Kind(sys) == 0 && sys.IsFree("brick") && this.NoTexts(sys), "trouble: called off, they walk free");
        this.StageKidnap(sys);
        sys.Emit("crew_gone", "brick", 1);
        sys.Check(CETrouble.Kind(sys) == 0, "trouble: over if they leave the crew");
    }

    private func TestStash(sys: ref<CrimeEmpireSystem>) -> Void {
        this.Setup(sys, 1);
        sys.SetTakings(40000);
        sys.SetClean(5000);
        let why = CETrouble.Stage(sys, 4, "");
        let m = this.Open(sys);
        sys.Check(Equals(why, "") && Equals(CETrouble.Racket(sys), "kabuki_bd") && IsDefined(m) && Equals(m.sender, "lookout") && ArraySize(m.replies) == 2 && CETrouble.Count(sys) == CETroubleConfig.StashSize(), "trouble: a raid on the stash, with two replies");
        CETrouble.Reply(sys, 1);
        let there = sys.HasFightLocation("trouble");
        CETrouble.Report(sys, true);
        sys.Check(there && CETrouble.Kind(sys) == 0 && sys.GetTakings() == 40000 && sys.GetPressure("tyger") == 40 - CETroubleConfig.WinPressure(), "trouble: stash raid won in person");
        CETrouble.Stage(sys, 4, "");
        CETrouble.Reply(sys, 2);
        there = sys.HasFightLocation("trouble");
        sys.TestForce(2);
        CETrouble.Dice(sys);
        sys.Check(!there && CETrouble.Kind(sys) == 0 && sys.GetTakings() == 40000, "trouble: locked down and held");
        let stolen = sys.Percent(40000, CETroubleConfig.StashShare());
        sys.TestForce(1);
        CETrouble.Stage(sys, 4, "");
        CETrouble.Dice(sys);
        sys.Check(stolen > 0 && sys.GetTakings() == 40000 - stolen, "trouble: failed, they take their share");
        sys.SetTakings(40000);
        sys.SetFact("upg_kabuki_bd", CEConfig.Bit(5));
        CETrouble.Stage(sys, 4, "");
        CETrouble.Dice(sys);
        sys.Check(sys.GetTakings() == 40000 - stolen / 2, "trouble: half of it with a vault");
        sys.Check(sys.GetClean() == 5000 && sys.IsOwned("kabuki_bd"), "trouble: clean money and the racket are untouched");
        CETrouble.Stage(sys, 4, "");
        let earns = sys.DayIncome(sys.FindBusiness("kabuki_bd"));
        let before = sys.GetTakings() + earns;
        sys.RunDays(1);
        sys.Check(CETrouble.Kind(sys) == 0 && sys.GetTakings() == before - sys.Percent(before, CETroubleConfig.StashShare()) / 2, "trouble: what they take at the deadline stays taken");
    }

    // ---- automated test -----------------------------------------------------

    @if(ModuleExists("Codeware"))
    public func AutoTest(t: ref<CrimeEmpireTest>, name: String, player: ref<PlayerPuppet>) -> Bool {
        let names = ["trouble.driveby.world", "trouble.sabotage.world", "trouble.kidnap.world", "trouble.stash.world"];
        let kind = ArrayFindFirst(names, name) + 1;
        if kind == 0 { return false; }
        this.RunTrouble(t, kind);
        return true;
    }

    @if(ModuleExists("Codeware"))
    private func RunTrouble(t: ref<CrimeEmpireTest>, kind: Int32) -> Void {
        let sys = t.Empire();
        let world = t.World();
        let titles = ["drive-by", "sabotage", "kidnapping", "stash raid"];
        let name = "trouble, " + titles[Clamp(kind - 1, 0, 3)] + ": ";
        let racket = t.Racket();
        let gang = sys.FindBusiness(racket).gang;
        if t.Phase() == 0 {
            sys.TestOwn(racket);
            sys.SetPressure(gang, 50);
            sys.SetTakings(50000);
            sys.SetFact("upg_" + racket, CEConfig.Bit(0));
            if kind == 1 || kind == 3 {
                CECrewRules.Release(sys);
                sys.Dismiss("brick");
                sys.SetFact("crew_brick", 1);
            }
            if kind == 1 {
                sys.GetSettings().crewInPerson = true;
                sys.PostGuard("brick", racket);
            }
            CETrouble.Clear(sys);
            let why = CETrouble.Stage(sys, kind, racket);
            if StrLen(why) == 0 {
                t.Enter(5);
                return;
            }
            t.Expect(false, name + why);
            t.Next();
            return;
        }
        // Right after loading there is no hideout yet; it has to turn up by itself.
        if t.Phase() == 5 {
            if kind == 3 && !CETrouble.HasSpot(sys) && t.Time() < 90.0 { return; }
            let why = CETrouble.Reply(sys, 1);
            if StrLen(why) == 0 && !sys.HasFightLocation("trouble") { why = "no place to fight it out"; }
            if StrLen(why) > 0 {
                t.Expect(false, name + why);
                t.Next();
                return;
            }
            this.m_expected = CETrouble.Count(sys);
            t.Enter(1);
            t.MoveTo(sys.GetFightLocation("trouble"));
            return;
        }
        let foes = world.TestEnemies();
        if t.Phase() == 1 {
            if world.TestKind() != 9 || world.TestSeen() < this.m_expected {
                if t.Time() > 100.0 {
                    t.Expect(false, name + IntToString(world.TestSeen()) + " of " + IntToString(this.m_expected) + " appeared");
                    t.Next();
                }
                return;
            }
            // The game may take a few seconds to list a new pin.
            let pinned = world.TestPinned(CEPins.Title(sys, "trouble"));
            if (!pinned && t.Time() < 20.0) || t.Settling(foes) { return; }
            t.Expect(world.TestSeen() == this.m_expected, name + IntToString(this.m_expected) + " of them appeared");
            t.Expect(t.Grounded(foes), name + "they are on the ground");
            t.Expect(pinned, name + "it is pinned on the map under its own name (" + IntToString(RoundF(t.Time())) + " s)");
            if kind == 1 {
                let crew = GameInstance.GetDynamicEntitySystem().GetTaggedIDs(n"CrimeEmpire.Crew");
                let guards = world.Guards();
                let joined = false;
                for one in crew { if ArrayContains(guards, one) { joined = true; } }
                t.Expect(joined, name + "Brick, posted there, fights in person");
            }
            t.Enter(2);
            t.Face(foes);
            t.Shot("trouble" + IntToString(kind));
            return;
        }
        if t.Phase() == 2 {
            t.KillDownTo(foes, 2);
            t.Enter(3);
            return;
        }
        if t.Phase() == 3 {
            if t.Time() < 6.0 { return; }
            let up = t.CountUp(foes);
            t.Expect(up <= 2 && t.Tagged(foes) == up, name + "the last " + IntToString(up) + " are marked");
            t.KillDownTo(foes, 0);
            t.Enter(4);
            return;
        }
        if CETrouble.Kind(sys) > 0 && t.Time() < 15.0 { return; }
        t.Expect(CETrouble.Kind(sys) == 0, name + "over");
        let paid = sys.GetPressure(gang) == 50 - CETroubleConfig.WinPressure();
        if kind == 2 { paid = sys.HasUpgrade(racket, 0) && sys.GetFact("trouble_cut") == 0; }
        if kind == 3 { paid = paid && sys.IsFree("brick") && sys.GetLoyalty("brick") == CEConfig.LoyaltyStart() + CETroubleConfig.RescueLoyalty(); }
        if kind == 4 { paid = paid && sys.GetTakings() >= 50000; }
        t.Expect(paid, name + "won, with what that brings");
        t.Next();
    }
}
