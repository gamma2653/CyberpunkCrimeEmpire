// Crime Empire: the rules. One ScriptableSystem owns all game logic; the browser
// site, the CET overlay and the standing terminal only call into it.
//
// State lives in quest facts (crimeempire_*), which are written into the save,
// so each playthrough has its own empire. Time is counted in "empire days"
// (fact eday), advanced once per in-game day, so crew trips, closures and the
// jobs board work the same when days are simulated from the console.

module CrimeEmpire

public class CEBusiness extends IScriptable {
    public let id: String;
    public let name: String;
    public let district: String;
    public let gang: String;
    public let cost: Int32;
    public let income: Int32;
    public let heat: Int32;
    public let cred: Int32;

    public static func Make(id: String, name: String, district: String, gang: String, cost: Int32, income: Int32, heat: Int32, cred: Int32) -> ref<CEBusiness> {
        let b = new CEBusiness();
        b.id = id;
        b.name = name;
        b.district = district;
        b.gang = gang;
        b.cost = cost;
        b.income = income;
        b.heat = heat;
        b.cred = cred;
        return b;
    }
}

public class CEGang extends IScriptable {
    public let id: String;
    public let name: String;

    public static func Make(id: String, name: String) -> ref<CEGang> {
        let g = new CEGang();
        g.id = id;
        g.name = name;
        return g;
    }
}

public class CECrew extends IScriptable {
    public let id: String;
    public let name: String;
    public let role: String;
    public let perk: String;
    public let hire: Int32;
    public let wage: Int32;
    public let cred: Int32;
    public let skill: Int32;

    public static func Make(id: String, name: String, role: String, perk: String, hire: Int32, wage: Int32, cred: Int32, skill: Int32) -> ref<CECrew> {
        let c = new CECrew();
        c.id = id;
        c.name = name;
        c.role = role;
        c.perk = perk;
        c.hire = hire;
        c.wage = wage;
        c.cred = cred;
        c.skill = skill;
        return c;
    }
}

// A contract on the jobs board. Generated from the day and slot, so the board
// needs no storage: only which slots were taken.
public class CEJob extends IScriptable {
    public let day: Int32;
    public let slot: Int32;
    public let kind: Int32;  // 0 stash hit, 1 shipment, 2 witness, 3 car
    public let title: String;
    public let gang: String; // set for stash hits
    public let payout: Int32;
    public let heat: Int32;  // heat change on success (negative cools)
    public let risk: Int32;  // base failure chance, percent
    public let days: Int32;
}

// Tuning. Ids are stable keys used in fact names; never rename them once saves use them.
public abstract class CEConfig {
    public static func Businesses() -> array<ref<CEBusiness>> {
        let list: array<ref<CEBusiness>>;
        ArrayPush(list, CEBusiness.Make("kabuki_bd", "Kabuki BD den", "Watson", "tyger", 12000, 700, 3, 5));
        ArrayPush(list, CEBusiness.Make("heywood_chop", "Heywood chop shop", "Heywood", "valentinos", 25000, 1400, 5, 10));
        ArrayPush(list, CEBusiness.Make("jpt_pachinko", "Japantown pachinko parlour", "Westbrook", "tyger", 40000, 2000, 4, 15));
        ArrayPush(list, CEBusiness.Make("arroyo_clinic", "Arroyo back-alley clinic", "Santo Domingo", "sixth", 55000, 2700, 5, 20));
        ArrayPush(list, CEBusiness.Make("pacifica_arms", "Pacifica arms cache", "Pacifica", "animals", 80000, 3800, 8, 30));
        ArrayPush(list, CEBusiness.Make("cc_databroker", "City Center data broker", "City Center", "voodoo", 120000, 5200, 6, 40));
        ArrayPush(list, CEBusiness.Make("dogtown_market", "Dogtown black market", "Dogtown", "barghest", 150000, 6500, 9, 45));
        return list;
    }

    public static func Gangs() -> array<ref<CEGang>> {
        let list: array<ref<CEGang>>;
        ArrayPush(list, CEGang.Make("tyger", "Tyger Claws"));
        ArrayPush(list, CEGang.Make("valentinos", "Valentinos"));
        ArrayPush(list, CEGang.Make("sixth", "6th Street"));
        ArrayPush(list, CEGang.Make("animals", "Animals"));
        ArrayPush(list, CEGang.Make("voodoo", "Voodoo Boys"));
        ArrayPush(list, CEGang.Make("barghest", "Barghest"));
        return list;
    }

    // Invented characters, not the game's NPCs.
    public static func Crew() -> array<ref<CECrew>> {
        let list: array<ref<CECrew>>;
        ArrayPush(list, CECrew.Make("brick", "Dex \"Brick\" Alvarez", "Muscle", "Gangs ease off faster; may fight off gang hits", 15000, 300, 10, 25));
        ArrayPush(list, CECrew.Make("kenji", "Kenji Mori", "Wheelman", "NCPD raids seize 10% instead of 25%", 20000, 350, 15, 30));
        ArrayPush(list, CECrew.Make("static", "Mara \"Static\" Okafor", "Netrunner", "Heat falls 2 a day faster", 25000, 450, 20, 20));
        ArrayPush(list, CECrew.Make("june", "Juniper Hale", "Fixer", "Rackets earn 15% more", 35000, 600, 30, 15));
        return list;
    }

    public static func FactPrefix() -> String { return "crimeempire_"; }
    public static func SecondsPerDay() -> Float { return 86400.0; }
    public static func MaxCatchUpDays() -> Int32 { return 14; }
    public static func MaxLevel() -> Int32 { return 3; }

    public static func IncomeMult(level: Int32) -> Float {
        if level >= 3 { return 2.3; }
        if level == 2 { return 1.6; }
        return 1.0;
    }

    public static func HeatMult(level: Int32) -> Float {
        if level >= 3 { return 1.6; }
        if level == 2 { return 1.3; }
        return 1.0;
    }

    public static func UpgradeCostFactor() -> Float { return 0.75; }

    public static func HeatMax() -> Int32 { return 100; }
    public static func HeatDecayPerDay() -> Float { return 4.0; }
    public static func HeatCollectBump() -> Int32 { return 2; }
    public static func RaidThreshold() -> Int32 { return 40; }
    public static func RaidBase() -> Int32 { return 30; }
    public static func RaidMaxChance() -> Float { return 0.6; }
    public static func RaidHeatDrop() -> Int32 { return 25; }
    public static func RaidSeizeShare() -> Float { return 0.25; }

    public static func BribeBase() -> Int32 { return 2000; }
    public static func BribePerHeat() -> Int32 { return 100; }
    public static func BribeHeatDrop() -> Int32 { return 25; }

    // Gangs: pressure builds while you run rackets on their turf.
    public static func PressureMax() -> Int32 { return 100; }
    public static func PressurePerLevel() -> Int32 { return 4; }
    public static func PressureDecay() -> Int32 { return 3; }
    public static func GangHitThreshold() -> Int32 { return 50; }
    public static func GangHitBase() -> Int32 { return 40; }
    public static func GangHitMaxChance() -> Float { return 0.5; }
    public static func GangHitStealShare() -> Float { return 0.2; }
    public static func GangHitCloseDays() -> Int32 { return 2; }
    public static func GangHitPressureDrop() -> Int32 { return 20; }
    public static func TributeBase() -> Int32 { return 1500; }
    public static func TributePerPressure() -> Int32 { return 80; }
    public static func TributeDrop() -> Int32 { return 30; }
    public static func StashHitPressureDrop() -> Int32 { return 30; }

    // Crew perks.
    public static func MusclePressureDecay() -> Int32 { return 3; }
    public static func MuscleRepelChance() -> Float { return 0.5; }
    public static func WheelmanSeizeShare() -> Float { return 0.10; }
    public static func NetrunnerHeatDecay() -> Float { return 2.0; }
    public static func FixerIncomeBonus() -> Float { return 0.15; }

    public static func JobsPerDay() -> Int32 { return 3; }
    public static func InjuryDays() -> Int32 { return 2; }
}

public abstract class CEFormat {
    // 1234567 -> "1,234,567"
    public static func Eddies(n: Int32) -> String {
        let negative = n < 0;
        let s = IntToString(negative ? -n : n);
        let len = StrLen(s);
        let out = "";
        let i = 0;
        while i < len {
            if i > 0 && (len - i) % 3 == 0 {
                out += ",";
            }
            out += StrMid(s, i, 1);
            i += 1;
        }
        return negative ? "-" + out : out;
    }

    public static func Days(n: Int32) -> String {
        return n == 1 ? "1 day" : IntToString(n) + " days";
    }
}

public class CrimeEmpireSystem extends ScriptableSystem {
    private let m_businesses: array<ref<CEBusiness>>;
    private let m_gangs: array<ref<CEGang>>;
    private let m_crew: array<ref<CECrew>>;
    private let m_log: array<String>;
    private let m_lastMessage: String;

    public static func GetInstance(game: GameInstance) -> ref<CrimeEmpireSystem> {
        return GameInstance.GetScriptableSystemsContainer(game).Get(n"CrimeEmpire.CrimeEmpireSystem") as CrimeEmpireSystem;
    }

    // ---- game access -------------------------------------------------------

    private func Player() -> ref<PlayerPuppet> {
        return GetPlayer(this.GetGameInstance());
    }

    public func InSession() -> Bool {
        return IsDefined(this.Player());
    }

    private func GetFact(key: String) -> Int32 {
        return GameInstance.GetQuestsSystem(this.GetGameInstance()).GetFactStr(CEConfig.FactPrefix() + key);
    }

    private func SetFact(key: String, value: Int32) -> Void {
        GameInstance.GetQuestsSystem(this.GetGameInstance()).SetFactStr(CEConfig.FactPrefix() + key, value);
    }

    private func GameDay() -> Int32 {
        let ts = GameInstance.GetTimeSystem(this.GetGameInstance()).GetGameTimeStamp();
        return FloorF(ts / CEConfig.SecondsPerDay());
    }

    public func GetMoney() -> Int32 {
        let player = this.Player();
        if !IsDefined(player) { return 0; }
        return GameInstance.GetTransactionSystem(this.GetGameInstance()).GetItemQuantity(player, MarketSystem.Money());
    }

    private func GiveMoney(amount: Int32) -> Bool {
        if amount <= 0 { return true; }
        return GameInstance.GetTransactionSystem(this.GetGameInstance()).GiveItem(this.Player(), MarketSystem.Money(), amount);
    }

    private func TakeMoney(amount: Int32) -> Bool {
        if amount <= 0 { return true; }
        if this.GetMoney() < amount { return false; }
        return GameInstance.GetTransactionSystem(this.GetGameInstance()).RemoveItem(this.Player(), MarketSystem.Money(), amount);
    }

    public func GetStreetCred() -> Int32 {
        let player = this.Player();
        if !IsDefined(player) { return 0; }
        let value = GameInstance.GetStatsSystem(this.GetGameInstance()).GetStatValue(Cast<StatsObjectID>(player.GetEntityID()), gamedataStatType.StreetCred);
        return Cast<Int32>(value);
    }

    public func Notify(message: String) -> Void {
        this.m_lastMessage = message;
        ArrayInsert(this.m_log, 0, message);
        while ArraySize(this.m_log) > 8 {
            ArrayPop(this.m_log);
        }
        let player = this.Player();
        if IsDefined(player) {
            player.SetWarningMessage(message);
        }
    }

    // A failed action: shown on the page, not logged.
    private func Fail(reason: String) -> String {
        this.m_lastMessage = reason;
        return reason;
    }

    // ---- lists -------------------------------------------------------------

    public func GetBusinesses() -> array<ref<CEBusiness>> {
        if ArraySize(this.m_businesses) == 0 {
            this.m_businesses = CEConfig.Businesses();
        }
        return this.m_businesses;
    }

    public func GetGangs() -> array<ref<CEGang>> {
        if ArraySize(this.m_gangs) == 0 {
            this.m_gangs = CEConfig.Gangs();
        }
        return this.m_gangs;
    }

    public func GetCrew() -> array<ref<CECrew>> {
        if ArraySize(this.m_crew) == 0 {
            this.m_crew = CEConfig.Crew();
        }
        return this.m_crew;
    }

    public func FindBusiness(id: String) -> ref<CEBusiness> {
        for b in this.GetBusinesses() {
            if Equals(b.id, id) { return b; }
        }
        return null;
    }

    public func FindGang(id: String) -> ref<CEGang> {
        for g in this.GetGangs() {
            if Equals(g.id, id) { return g; }
        }
        return null;
    }

    public func FindCrew(id: String) -> ref<CECrew> {
        for c in this.GetCrew() {
            if Equals(c.id, id) { return c; }
        }
        return null;
    }

    // ---- read-only view ----------------------------------------------------

    public func GetDay() -> Int32 { return this.GetFact("eday"); }
    public func GetLevel(id: String) -> Int32 { return this.GetFact("lvl_" + id); }
    public func GetHeat() -> Int32 { return this.GetFact("heat"); }
    public func GetTakings() -> Int32 { return this.GetFact("takings"); }
    public func GetRaids() -> Int32 { return this.GetFact("raids"); }
    public func GetHeatMax() -> Int32 { return CEConfig.HeatMax(); }
    public func GetRaidThreshold() -> Int32 { return CEConfig.RaidThreshold(); }
    public func GetBribeHeatDrop() -> Int32 { return CEConfig.BribeHeatDrop(); }
    public func GetMaxLevel() -> Int32 { return CEConfig.MaxLevel(); }
    public func GetLog() -> array<String> { return this.m_log; }
    public func GetLastMessage() -> String { return this.m_lastMessage; }

    // Days a business stays closed after a gang hit; 0 when open.
    public func ClosedDays(id: String) -> Int32 {
        let until = this.GetFact("closed_" + id) - 1;
        return Max(until - this.GetDay(), 0);
    }

    public func IncomeFor(b: ref<CEBusiness>, level: Int32) -> Int32 {
        if level <= 0 { return 0; }
        return Cast<Int32>(Cast<Float>(b.income) * CEConfig.IncomeMult(level));
    }

    public func HeatFor(b: ref<CEBusiness>, level: Int32) -> Float {
        if level <= 0 { return 0.0; }
        return Cast<Float>(b.heat) * CEConfig.HeatMult(level);
    }

    // -1 when the business is not owned or is fully expanded.
    public func UpgradeCost(b: ref<CEBusiness>, level: Int32) -> Int32 {
        if level <= 0 || level >= CEConfig.MaxLevel() { return -1; }
        return Cast<Int32>(Cast<Float>(b.cost) * CEConfig.UpgradeCostFactor() * Cast<Float>(level));
    }

    // Income per day from open rackets, after the fixer's cut.
    public func GetPerDay() -> Int32 {
        let total = 0;
        for b in this.GetBusinesses() {
            if this.ClosedDays(b.id) == 0 {
                total += this.IncomeFor(b, this.GetLevel(b.id));
            }
        }
        if this.IsHired("june") {
            total = Cast<Int32>(Cast<Float>(total) * (1.0 + CEConfig.FixerIncomeBonus()));
        }
        return total;
    }

    public func GetWages() -> Int32 {
        let total = 0;
        for c in this.GetCrew() {
            if this.IsHired(c.id) { total += c.wage; }
        }
        return total;
    }

    public func GetBribeCost() -> Int32 {
        return CEConfig.BribeBase() + CEConfig.BribePerHeat() * this.GetHeat();
    }

    // Gangs

    public func GetPressure(gang: String) -> Int32 { return this.GetFact("press_" + gang); }
    public func GetPressureMax() -> Int32 { return CEConfig.PressureMax(); }
    public func GetGangHitThreshold() -> Int32 { return CEConfig.GangHitThreshold(); }
    public func GetTributeDrop() -> Int32 { return CEConfig.TributeDrop(); }

    public func GetTributeCost(gang: String) -> Int32 {
        return CEConfig.TributeBase() + CEConfig.TributePerPressure() * this.GetPressure(gang);
    }

    // Owned rackets on a gang's turf.
    public func GetTurfCount(gang: String) -> Int32 {
        let n = 0;
        for b in this.GetBusinesses() {
            if Equals(b.gang, gang) && this.GetLevel(b.id) > 0 { n += 1; }
        }
        return n;
    }

    // Crew

    public func IsHired(id: String) -> Bool { return this.GetFact("crew_" + id) > 0; }

    // Days until a crew member is back; 0 when free.
    public func CrewDaysLeft(id: String) -> Int32 {
        let back = this.GetFact("crewback_" + id);
        if back <= 0 { return 0; }
        return Max(back - 1 - this.GetDay(), 1);
    }

    // True while recovering from a failed job rather than out on one.
    public func IsInjured(id: String) -> Bool {
        return this.GetFact("crewback_" + id) > 0 && this.GetFact("crewjob_" + id) == 0;
    }

    private func IsFree(id: String) -> Bool {
        return this.IsHired(id) && this.GetFact("crewback_" + id) <= 0;
    }

    // Jobs

    private func Hash(day: Int32, slot: Int32) -> Int32 {
        let h = (day * 7919 + slot * 6271 + 13) % 100003;
        return h < 0 ? -h : h;
    }

    public func MakeJob(day: Int32, slot: Int32) -> ref<CEJob> {
        let h = this.Hash(day, slot);
        let gangs = this.GetGangs();
        let businesses = this.GetBusinesses();
        let gang = gangs[(h / 7) % ArraySize(gangs)];
        let place = businesses[(h / 13) % ArraySize(businesses)];
        let scale = (h / 31) % 6;

        let j = new CEJob();
        j.day = day;
        j.slot = slot;
        j.kind = h % 4;
        if j.kind == 0 {
            j.title = "Hit a " + gang.name + " stash";
            j.gang = gang.id;
            j.payout = 3000 + scale * 1000;
            j.heat = 6;
            j.risk = 45;
            j.days = 1;
        } else if j.kind == 1 {
            j.title = "Run a shipment through " + place.district;
            j.payout = 4000 + scale * 1200;
            j.heat = 8;
            j.risk = 35;
            j.days = 2;
        } else if j.kind == 2 {
            j.title = "Lean on an NCPD witness";
            j.payout = 0;
            j.heat = -15;
            j.risk = 30;
            j.days = 1;
        } else {
            j.title = "Boost a corpo car in " + place.district;
            j.payout = 5000 + scale * 1400;
            j.heat = 10;
            j.risk = 50;
            j.days = 1;
        }
        return j;
    }

    public func GetJobs() -> array<ref<CEJob>> {
        let list: array<ref<CEJob>>;
        let day = this.GetDay();
        let slot = 0;
        while slot < CEConfig.JobsPerDay() {
            ArrayPush(list, this.MakeJob(day, slot));
            slot += 1;
        }
        return list;
    }

    public func IsJobTaken(slot: Int32) -> Bool {
        return this.GetFact("jobtaken_" + IntToString(slot)) == this.GetDay() + 1;
    }

    public func SuccessChance(job: ref<CEJob>, crew: ref<CECrew>) -> Int32 {
        return Clamp(100 - job.risk + crew.skill, 10, 95);
    }

    // The free crew member with the best odds, or null.
    public func BestFreeCrew() -> ref<CECrew> {
        let best: ref<CECrew>;
        for c in this.GetCrew() {
            if this.IsFree(c.id) && (!IsDefined(best) || c.skill > best.skill) {
                best = c;
            }
        }
        return best;
    }

    // ---- simulation --------------------------------------------------------

    // Called every few seconds (from CET). The last processed game day is stored as day + 1, so 0 means never.
    public func Tick() -> Void {
        if !this.InSession() { return; }
        let today = this.GameDay();
        let stored = this.GetFact("lastday");
        if stored == 0 {
            this.SetFact("lastday", today + 1);
            return;
        }
        let last = stored - 1;
        if today <= last {
            if today < last { this.SetFact("lastday", today + 1); }
            return;
        }
        let days = Min(today - last, CEConfig.MaxCatchUpDays());
        this.SetFact("lastday", today + 1);
        this.RunDays(days);
    }

    public func RunDays(days: Int32) -> Void {
        if !this.InSession() || days <= 0 { return; }

        let takings = this.GetTakings();
        let heat = Cast<Float>(this.GetHeat());
        let earned = 0;

        let d = 0;
        while d < days {
            let day = this.GetDay() + 1;
            this.SetFact("eday", day);

            // Income and heat from open rackets.
            let income = 0;
            let heatGain = 0.0;
            for b in this.GetBusinesses() {
                let level = this.GetLevel(b.id);
                if level > 0 && this.ClosedDays(b.id) == 0 {
                    income += this.IncomeFor(b, level);
                    heatGain += this.HeatFor(b, level);
                }
            }
            if this.IsHired("june") {
                income = Cast<Int32>(Cast<Float>(income) * (1.0 + CEConfig.FixerIncomeBonus()));
            }
            takings += income;
            earned += income;

            // Wages come out of the takings, then V's own eddies; crew who go unpaid walk.
            for c in this.GetCrew() {
                if this.IsHired(c.id) {
                    if takings >= c.wage {
                        takings -= c.wage;
                    } else if this.TakeMoney(c.wage - takings) {
                        takings = 0;
                    } else {
                        this.Dismiss(c.id);
                        this.Notify(c.name + " walked: nobody paid them");
                    }
                }
            }

            let decay = CEConfig.HeatDecayPerDay();
            if this.IsHired("static") { decay += CEConfig.NetrunnerHeatDecay(); }
            heat = ClampF(heat + heatGain - decay, 0.0, Cast<Float>(CEConfig.HeatMax()));

            takings = this.RunGangs(day, takings);

            // NCPD raid.
            if heat >= Cast<Float>(CEConfig.RaidThreshold()) {
                let owned: array<ref<CEBusiness>>;
                for b in this.GetBusinesses() {
                    if this.GetLevel(b.id) > 0 { ArrayPush(owned, b); }
                }
                let chance = MinF(CEConfig.RaidMaxChance(), (heat - Cast<Float>(CEConfig.RaidBase())) / 100.0);
                if ArraySize(owned) > 0 && RandF() < chance {
                    let target = owned[RandRange(0, ArraySize(owned))];
                    let share = this.IsHired("kenji") ? CEConfig.WheelmanSeizeShare() : CEConfig.RaidSeizeShare();
                    let seized = Cast<Int32>(Cast<Float>(takings) * share);
                    takings -= seized;
                    heat = ClampF(heat - Cast<Float>(CEConfig.RaidHeatDrop()), 0.0, Cast<Float>(CEConfig.HeatMax()));
                    this.SetFact("raids", this.GetRaids() + 1);
                    this.Notify("NCPD raided your " + target.name + " and seized E$" + CEFormat.Eddies(seized));
                }
            }

            // Crew coming back from jobs.
            for c in this.GetCrew() {
                let back = this.GetFact("crewback_" + c.id);
                if back > 0 && back - 1 <= day {
                    let code = this.GetFact("crewjob_" + c.id);
                    this.SetFact("crewback_" + c.id, 0);
                    this.SetFact("crewjob_" + c.id, 0);
                    if code == 0 {
                        this.Notify(c.name + " is back on their feet");
                    } else {
                        let job = this.MakeJob((code - 1) / 10, (code - 1) % 10);
                        if RandF() * 100.0 < Cast<Float>(this.SuccessChance(job, c)) {
                            takings += job.payout;
                            heat = ClampF(heat + Cast<Float>(job.heat), 0.0, Cast<Float>(CEConfig.HeatMax()));
                            if StrLen(job.gang) > 0 {
                                this.SetFact("press_" + job.gang, Max(this.GetPressure(job.gang) - CEConfig.StashHitPressureDrop(), 0));
                            }
                            let paid = job.payout > 0 ? ", E$" + CEFormat.Eddies(job.payout) + " to the takings" : "";
                            this.Notify(c.name + " pulled it off: " + job.title + paid);
                        } else {
                            heat = ClampF(heat + Cast<Float>(Max(job.heat, 5)), 0.0, Cast<Float>(CEConfig.HeatMax()));
                            this.SetFact("crewback_" + c.id, day + CEConfig.InjuryDays() + 1);
                            this.Notify(c.name + " botched it (" + job.title + ") and is laid up for " + CEFormat.Days(CEConfig.InjuryDays()));
                        }
                    }
                }
            }
            d += 1;
        }

        this.SetFact("takings", takings);
        this.SetFact("heat", RoundF(heat));

        if earned > 0 {
            this.Notify("Your rackets brought in E$" + CEFormat.Eddies(earned) + " (" + CEFormat.Days(days) + ")");
        }
    }

    // One day of gang pressure and gang hits. Returns the takings left.
    private func RunGangs(day: Int32, takings: Int32) -> Int32 {
        let brickFree = this.IsFree("brick");
        for g in this.GetGangs() {
            let turf: array<ref<CEBusiness>>;
            let gain = 0;
            for b in this.GetBusinesses() {
                let level = this.GetLevel(b.id);
                if Equals(b.gang, g.id) && level > 0 {
                    gain += level * CEConfig.PressurePerLevel();
                    if this.ClosedDays(b.id) == 0 { ArrayPush(turf, b); }
                }
            }
            let decay = CEConfig.PressureDecay();
            if this.IsHired("brick") { decay += CEConfig.MusclePressureDecay(); }
            let pressure = Clamp(this.GetPressure(g.id) + gain - decay, 0, CEConfig.PressureMax());

            if pressure >= CEConfig.GangHitThreshold() && ArraySize(turf) > 0 {
                let chance = MinF(CEConfig.GangHitMaxChance(), Cast<Float>(pressure - CEConfig.GangHitBase()) / 100.0);
                if RandF() < chance {
                    let target = turf[RandRange(0, ArraySize(turf))];
                    pressure = Max(pressure - CEConfig.GangHitPressureDrop(), 0);
                    if brickFree && RandF() < CEConfig.MuscleRepelChance() {
                        this.Notify("The " + g.name + " hit your " + target.name + ". Brick ran them off.");
                    } else {
                        let stolen = Cast<Int32>(Cast<Float>(takings) * CEConfig.GangHitStealShare());
                        takings -= stolen;
                        this.SetFact("closed_" + target.id, day + CEConfig.GangHitCloseDays() + 1);
                        this.Notify("The " + g.name + " trashed your " + target.name + ", took E$" + CEFormat.Eddies(stolen) + ". Closed " + CEFormat.Days(CEConfig.GangHitCloseDays()) + ".");
                    }
                }
            }
            this.SetFact("press_" + g.id, pressure);
        }
        return takings;
    }

    private func Dismiss(id: String) -> Void {
        this.SetFact("crew_" + id, 0);
        this.SetFact("crewback_" + id, 0);
        this.SetFact("crewjob_" + id, 0);
    }

    // ---- actions: return "" on success, otherwise the reason ---------------

    public func Buy(id: String) -> String {
        let b = this.FindBusiness(id);
        if !IsDefined(b) { return this.Fail("Unknown business"); }
        if this.GetLevel(id) > 0 { return this.Fail("Already yours"); }
        if this.GetStreetCred() < b.cred { return this.Fail("Needs Street Cred " + IntToString(b.cred)); }
        if !this.TakeMoney(b.cost) { return this.Fail("Not enough eddies"); }
        this.SetFact("lvl_" + id, 1);
        this.Notify("You now run the " + b.name);
        return "";
    }

    public func Upgrade(id: String) -> String {
        let b = this.FindBusiness(id);
        if !IsDefined(b) { return this.Fail("Unknown business"); }
        let level = this.GetLevel(id);
        if level <= 0 { return this.Fail("Not yours"); }
        if level >= CEConfig.MaxLevel() { return this.Fail("Fully expanded"); }
        if !this.TakeMoney(this.UpgradeCost(b, level)) { return this.Fail("Not enough eddies"); }
        this.SetFact("lvl_" + id, level + 1);
        this.Notify("Expanded the " + b.name + " to level " + IntToString(level + 1));
        return "";
    }

    public func Collect() -> String {
        let takings = this.GetTakings();
        if takings <= 0 { return this.Fail("Nothing to collect"); }
        if !this.GiveMoney(takings) { return this.Fail("Could not hand over the eddies"); }
        this.SetFact("takings", 0);
        this.SetFact("heat", Min(this.GetHeat() + CEConfig.HeatCollectBump(), CEConfig.HeatMax()));
        this.Notify("Collected E$" + CEFormat.Eddies(takings));
        return "";
    }

    public func Bribe() -> String {
        let heat = this.GetHeat();
        if heat <= 0 { return this.Fail("No heat to cool"); }
        let cost = this.GetBribeCost();
        if !this.TakeMoney(cost) { return this.Fail("Not enough eddies"); }
        this.SetFact("heat", Max(heat - CEConfig.BribeHeatDrop(), 0));
        this.Notify("Paid NCPD E$" + CEFormat.Eddies(cost) + " to look away");
        return "";
    }

    public func Tribute(gang: String) -> String {
        let g = this.FindGang(gang);
        if !IsDefined(g) { return this.Fail("Unknown gang"); }
        let pressure = this.GetPressure(gang);
        if pressure <= 0 { return this.Fail("The " + g.name + " have no quarrel with you"); }
        let cost = this.GetTributeCost(gang);
        if !this.TakeMoney(cost) { return this.Fail("Not enough eddies"); }
        this.SetFact("press_" + gang, Max(pressure - CEConfig.TributeDrop(), 0));
        this.Notify("Paid the " + g.name + " E$" + CEFormat.Eddies(cost) + " to keep the peace");
        return "";
    }

    public func Hire(id: String) -> String {
        let c = this.FindCrew(id);
        if !IsDefined(c) { return this.Fail("Unknown crew member"); }
        if this.IsHired(id) { return this.Fail("Already on the crew"); }
        if this.GetStreetCred() < c.cred { return this.Fail("Needs Street Cred " + IntToString(c.cred)); }
        if !this.TakeMoney(c.hire) { return this.Fail("Not enough eddies"); }
        this.SetFact("crew_" + id, 1);
        this.Notify(c.name + " joined the crew");
        return "";
    }

    public func Fire(id: String) -> String {
        let c = this.FindCrew(id);
        if !IsDefined(c) { return this.Fail("Unknown crew member"); }
        if !this.IsHired(id) { return this.Fail("Not on the crew"); }
        if this.GetFact("crewback_" + id) > 0 { return this.Fail(c.name + " is away; wait until they are back"); }
        this.Dismiss(id);
        this.Notify("Let " + c.name + " go");
        return "";
    }

    public func TakeJob(slot: Int32) -> String {
        if slot < 0 || slot >= CEConfig.JobsPerDay() { return this.Fail("Unknown job"); }
        if this.IsJobTaken(slot) { return this.Fail("Already taken"); }
        let crew = this.BestFreeCrew();
        if !IsDefined(crew) { return this.Fail("No free crew"); }
        let day = this.GetDay();
        let job = this.MakeJob(day, slot);
        this.SetFact("jobtaken_" + IntToString(slot), day + 1);
        this.SetFact("crewback_" + crew.id, day + job.days + 1);
        this.SetFact("crewjob_" + crew.id, day * 10 + slot + 1);
        this.Notify(crew.name + " is on it: " + job.title + " (back in " + CEFormat.Days(job.days) + ")");
        return "";
    }

    // Debug: wipe this save's empire.
    public func Reset() -> Void {
        for b in this.GetBusinesses() {
            this.SetFact("lvl_" + b.id, 0);
            this.SetFact("closed_" + b.id, 0);
        }
        for g in this.GetGangs() {
            this.SetFact("press_" + g.id, 0);
        }
        for c in this.GetCrew() {
            this.Dismiss(c.id);
        }
        let slot = 0;
        while slot < CEConfig.JobsPerDay() {
            this.SetFact("jobtaken_" + IntToString(slot), 0);
            slot += 1;
        }
        this.SetFact("takings", 0);
        this.SetFact("heat", 0);
        this.SetFact("raids", 0);
        this.SetFact("lastday", 0);
        this.SetFact("eday", 0);
        ArrayClear(this.m_log);
        this.m_lastMessage = "";
    }
}
