// Crime Empire: the rules. One ScriptableSystem owns all game logic; the browser
// site, the CET overlay and the standing terminal only call into it.
//
// State lives in quest facts (crimeempire_*), which are written into the save,
// so each playthrough has its own empire. Time is counted in "empire days"
// (fact eday), advanced once per in-game day, so crew trips, closures, offers
// and the jobs board work the same when days are simulated from the console.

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

// An offer in the Undercity inbox: accept (often for a price) or decline.
// Stored as one fact per inbox slot (offer kind and the day it arrived);
// everything else is worked out from the current state when shown.
public class CEOffer extends IScriptable {
    public let slot: Int32;
    public let kind: Int32;
    public let day: Int32;
    public let from: String;
    public let title: String;
    public let body: String;
    public let accept: String;
    public let decline: String;
    public let cost: Int32;      // eddies V pays to accept; 0 for none
    public let target: String;   // business or gang id the offer is about
    public let amount: Int32;    // kind-specific: payout, boost days and so on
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

    public static func RankNames() -> array<String> {
        return ["Street hustler", "Corner boss", "Block boss", "District kingpin", "Kingpin of Night City"];
    }

    // Lifetime earnings needed for each rank.
    public static func RankThresholds() -> array<Int32> {
        return [0, 25000, 100000, 300000, 750000];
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

    public static func BaseJobsPerDay() -> Int32 { return 3; }
    public static func MaxJobsPerDay() -> Int32 { return 5; }
    public static func InjuryDays() -> Int32 { return 2; }

    public static func OfferSlots() -> Int32 { return 3; }
    public static func OfferKinds() -> Int32 { return 8; }
    public static func OfferLifetime() -> Int32 { return 3; }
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
    private let m_settings: ref<CESettings>;
    private let m_log: array<String>;
    private let m_lastMessage: String;
    private let m_quiet: Bool;

    public static func GetInstance(game: GameInstance) -> ref<CrimeEmpireSystem> {
        return GameInstance.GetScriptableSystemsContainer(game).Get(n"CrimeEmpire.CrimeEmpireSystem") as CrimeEmpireSystem;
    }

    private func OnAttach() -> Void {
        this.GetSettings();
    }

    private func OnDetach() -> Void {
        if IsDefined(this.m_settings) {
            this.m_settings.Unregister();
        }
    }

    public func GetSettings() -> ref<CESettings> {
        if !IsDefined(this.m_settings) {
            this.m_settings = new CESettings();
            this.m_settings.Register();
        }
        return this.m_settings;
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

    private func AddFact(key: String, delta: Int32) -> Void {
        this.SetFact(key, this.GetFact(key) + delta);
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

    public func MeetsCred(required: Int32) -> Bool {
        return this.GetSettings().ignoreStreetCred || this.GetStreetCred() >= required;
    }

    public func Notify(message: String) -> Void {
        if this.m_quiet { return; }
        this.m_lastMessage = message;
        ArrayInsert(this.m_log, 0, message);
        while ArraySize(this.m_log) > 8 {
            ArrayPop(this.m_log);
        }
        let player = this.Player();
        if IsDefined(player) && this.GetSettings().notices {
            player.SetWarningMessage(message);
        }
    }

    // A failed action: shown on the page, not logged.
    private func Fail(reason: String) -> String {
        if !this.m_quiet {
            this.m_lastMessage = reason;
        }
        return reason;
    }

    // ---- settings scaling --------------------------------------------------

    private func Percent(value: Int32, percent: Int32) -> Int32 {
        return Cast<Int32>(Cast<Float>(value) * Cast<Float>(percent) / 100.0);
    }

    public func Price(base: Int32) -> Int32 { return this.Percent(base, this.GetSettings().pricePercent); }
    public func WageOf(c: ref<CECrew>) -> Int32 { return this.Percent(c.wage, this.GetSettings().wagePercent); }
    public func HireCost(c: ref<CECrew>) -> Int32 { return this.Price(c.hire); }
    private func HeatScale() -> Float { return Cast<Float>(this.GetSettings().heatPercent) / 100.0; }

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

    private func OwnedOpen() -> array<ref<CEBusiness>> {
        let list: array<ref<CEBusiness>>;
        for b in this.GetBusinesses() {
            if this.GetLevel(b.id) > 0 && this.ClosedDays(b.id) == 0 { ArrayPush(list, b); }
        }
        return list;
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
    public func GetStat(name: String) -> Int32 { return this.GetFact("stat_" + name); }

    // Days a business stays closed after a gang hit; 0 when open.
    public func ClosedDays(id: String) -> Int32 {
        return Max(this.GetFact("closed_" + id) - 1 - this.GetDay(), 0);
    }

    // Days of boosted income left from a cheap-product offer; 0 when none.
    public func BoostDays(id: String) -> Int32 {
        return Max(this.GetFact("boost_" + id) - 1 - this.GetDay(), 0);
    }

    public func PriceOf(b: ref<CEBusiness>) -> Int32 { return this.Price(b.cost); }

    public func IncomeFor(b: ref<CEBusiness>, level: Int32) -> Int32 {
        if level <= 0 { return 0; }
        let base = Cast<Float>(b.income) * CEConfig.IncomeMult(level);
        return this.Percent(Cast<Int32>(base), this.GetSettings().incomePercent);
    }

    public func HeatFor(b: ref<CEBusiness>, level: Int32) -> Float {
        if level <= 0 { return 0.0; }
        return Cast<Float>(b.heat) * CEConfig.HeatMult(level) * this.HeatScale();
    }

    // -1 when the business is not owned or is fully expanded.
    public func UpgradeCost(b: ref<CEBusiness>, level: Int32) -> Int32 {
        if level <= 0 || level >= CEConfig.MaxLevel() { return -1; }
        return this.Price(Cast<Int32>(Cast<Float>(b.cost) * CEConfig.UpgradeCostFactor() * Cast<Float>(level)));
    }

    // What one open racket earns today, with boosts.
    private func DayIncome(b: ref<CEBusiness>) -> Int32 {
        let income = this.IncomeFor(b, this.GetLevel(b.id));
        if this.BoostDays(b.id) > 0 { income += income / 2; }
        return income;
    }

    // Income per day from open rackets, after boosts and the fixer's cut.
    public func GetPerDay() -> Int32 {
        let total = 0;
        for b in this.OwnedOpen() {
            total += this.DayIncome(b);
        }
        if this.IsHired("june") {
            total = Cast<Int32>(Cast<Float>(total) * (1.0 + CEConfig.FixerIncomeBonus()));
        }
        return total;
    }

    public func GetWages() -> Int32 {
        let total = 0;
        for c in this.GetCrew() {
            if this.IsHired(c.id) { total += this.WageOf(c); }
        }
        return total;
    }

    public func GetBribeCost() -> Int32 {
        return this.Price(CEConfig.BribeBase() + CEConfig.BribePerHeat() * this.GetHeat());
    }

    // Rank

    public func GetRank() -> Int32 {
        let earned = this.GetStat("earned");
        let thresholds = CEConfig.RankThresholds();
        let rank = 0;
        let i = 0;
        while i < ArraySize(thresholds) {
            if earned >= thresholds[i] { rank = i; }
            i += 1;
        }
        return rank;
    }

    public func GetRankName() -> String { return CEConfig.RankNames()[this.GetRank()]; }

    // Lifetime earnings needed for the next rank; -1 at the top.
    public func GetNextRankAt() -> Int32 {
        let thresholds = CEConfig.RankThresholds();
        let next = this.GetRank() + 1;
        return next < ArraySize(thresholds) ? thresholds[next] : -1;
    }

    public func JobsPerDay() -> Int32 {
        let rank = this.GetRank();
        let n = CEConfig.BaseJobsPerDay();
        if rank >= 2 { n += 1; }
        if rank >= 4 { n += 1; }
        return Min(n, CEConfig.MaxJobsPerDay());
    }

    // Gangs

    public func GetPressure(gang: String) -> Int32 { return this.GetFact("press_" + gang); }
    public func GetPressureMax() -> Int32 { return CEConfig.PressureMax(); }
    public func GetGangHitThreshold() -> Int32 { return CEConfig.GangHitThreshold(); }
    public func GetTributeDrop() -> Int32 { return CEConfig.TributeDrop(); }

    public func GetTributeCost(gang: String) -> Int32 {
        return this.Price(CEConfig.TributeBase() + CEConfig.TributePerPressure() * this.GetPressure(gang));
    }

    // Owned rackets on a gang's turf.
    public func GetTurfCount(gang: String) -> Int32 {
        let n = 0;
        for b in this.GetBusinesses() {
            if Equals(b.gang, gang) && this.GetLevel(b.id) > 0 { n += 1; }
        }
        return n;
    }

    private func SetPressure(gang: String, value: Int32) -> Void {
        this.SetFact("press_" + gang, Clamp(value, 0, CEConfig.PressureMax()));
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

    private func HiredCount() -> Int32 {
        let n = 0;
        for c in this.GetCrew() {
            if this.IsHired(c.id) { n += 1; }
        }
        return n;
    }

    // Jobs

    private func Hash(day: Int32, salt: Int32) -> Int32 {
        let h = (day * 7919 + salt * 6271 + 13) % 100003;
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
        if j.heat > 0 {
            j.heat = Cast<Int32>(Cast<Float>(j.heat) * this.HeatScale());
        }
        return j;
    }

    public func GetJobs() -> array<ref<CEJob>> {
        let list: array<ref<CEJob>>;
        let day = this.GetDay();
        let slot = 0;
        while slot < this.JobsPerDay() {
            ArrayPush(list, this.MakeJob(day, slot));
            slot += 1;
        }
        return list;
    }

    public func IsJobTaken(slot: Int32) -> Bool {
        return this.GetFact("jobtaken_" + IntToString(slot)) == this.GetDay() + 1;
    }

    // A recruit from an accepted offer, waiting for the next job.
    public func GetJobBonus() -> Int32 { return this.GetFact("jobbonus"); }

    public func SuccessChance(job: ref<CEJob>, crew: ref<CECrew>) -> Int32 {
        let bonus = this.GetFact("crewbonus_" + crew.id);
        if this.GetFact("crewback_" + crew.id) <= 0 {
            bonus = this.GetJobBonus();
        }
        return Clamp(100 - job.risk + crew.skill + bonus, 10, 95);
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

    // ---- offers ------------------------------------------------------------

    public func GetOffers() -> array<ref<CEOffer>> {
        let list: array<ref<CEOffer>>;
        let slot = 0;
        while slot < CEConfig.OfferSlots() {
            let offer = this.MakeOffer(slot);
            if IsDefined(offer) { ArrayPush(list, offer); }
            slot += 1;
        }
        return list;
    }

    public func GetOfferCount() -> Int32 {
        let offers = this.GetOffers();
        return ArraySize(offers);
    }

    // The offer in a slot, worked out from the current state; null when the slot
    // is empty or the offer no longer makes sense (then it is dropped).
    public func MakeOffer(slot: Int32) -> ref<CEOffer> {
        let code = this.GetFact("offer_" + IntToString(slot));
        if code <= 0 { return null; }
        let kind = (code - 1) % 100;
        let day = (code - 1) / 100;
        let o = this.BuildOffer(kind, day);
        if IsDefined(o) {
            o.slot = slot;
        }
        return o;
    }

    private func HottestGang() -> ref<CEGang> {
        let best: ref<CEGang>;
        for g in this.GetGangs() {
            if !IsDefined(best) || this.GetPressure(g.id) > this.GetPressure(best.id) { best = g; }
        }
        return best;
    }

    private func BuildOffer(kind: Int32, day: Int32) -> ref<CEOffer> {
        let h = this.Hash(day, kind + 17);
        let owned = this.OwnedOpen();
        let o = new CEOffer();
        o.kind = kind;
        o.day = day;
        o.decline = "Pass";

        if kind == 0 {
            let g = this.HottestGang();
            let pressure = this.GetPressure(g.id);
            if pressure < 20 { return null; }
            o.from = "A " + g.name + " lieutenant";
            o.title = "Truce with the " + g.name;
            o.body = "Pay up and they call off their soldiers: pressure drops to 0. Refuse and they take it personally (+10).";
            o.cost = this.Price(4000 + pressure * 100);
            o.target = g.id;
            o.accept = "Pay for the truce";
            o.decline = "Refuse";
        } else if kind == 1 {
            let heat = this.GetHeat();
            if heat < 15 { return null; }
            o.from = "An NCPD sergeant";
            o.title = "Your file could go missing";
            o.body = "For a fee your file gets lost in Records: heat -40.";
            o.cost = this.Price(3000 + heat * 60);
            o.accept = "Pay him";
        } else if kind == 2 {
            if ArraySize(owned) == 0 { return null; }
            let b = owned[h % ArraySize(owned)];
            o.from = "A Kabuki supplier";
            o.title = "Cheap product for the " + b.name;
            o.body = "A shipment of cheap stock: the " + b.name + " earns 50% more for 3 days.";
            o.cost = this.Price(this.IncomeFor(b, this.GetLevel(b.id)) * 2);
            o.target = b.id;
            o.amount = 3;
            o.accept = "Buy the shipment";
        } else if kind == 3 {
            if this.HiredCount() == 0 { return null; }
            o.from = "A kid from the block";
            o.title = "A kid wants in";
            o.body = "Pay to bring them along: your next job's odds go up by 20%.";
            o.cost = this.Price(2000);
            o.amount = 20;
            o.accept = "Bring them along";
        } else if kind == 4 {
            if ArraySize(owned) == 0 { return null; }
            o.from = "Your runners";
            o.title = "One of your runners is talking";
            o.body = "Someone has been chatting with NCPD. Pay them to leave town (heat -10), or let it ride (heat +20).";
            o.cost = this.Price(2500);
            o.accept = "Pay them to leave";
            o.decline = "Let it ride";
        } else if kind == 5 {
            if ArraySize(owned) == 0 { return null; }
            let b = owned[h % ArraySize(owned)];
            let level = this.GetLevel(b.id);
            o.from = "A corpo fixer";
            o.title = "Buyout offer for the " + b.name;
            o.body = "Sell the " + b.name + " outright. You lose the racket and what you put into it.";
            o.target = b.id;
            o.amount = this.PriceOf(b) * (2 + level) / 2;
            o.accept = "Sell for E$" + CEFormat.Eddies(o.amount);
            o.decline = "Not for sale";
        } else if kind == 6 {
            o.from = "A street clinic";
            o.title = "The clinic needs a donor";
            o.body = "A public donation buys goodwill on the street: every gang's pressure -15, heat -5.";
            o.cost = this.Price(5000);
            o.accept = "Donate";
        } else {
            if ArraySize(owned) == 0 { return null; }
            o.from = "A trucker with a problem";
            o.title = "Hot Militech cargo";
            o.amount = 6000 + (h % 6) * 1000;
            o.body = "A truck of stolen gear needs moving tonight: E$" + CEFormat.Eddies(o.amount) + " to the takings, heat +15.";
            o.accept = "Move it";
        }
        return o;
    }

    private func NewOffer(day: Int32) -> Void {
        let free = -1;
        let slot = 0;
        while slot < CEConfig.OfferSlots() {
            if this.GetFact("offer_" + IntToString(slot)) <= 0 && free < 0 { free = slot; }
            slot += 1;
        }
        if free < 0 { return; }

        let start = RandRange(0, CEConfig.OfferKinds());
        let i = 0;
        while i < CEConfig.OfferKinds() {
            let kind = (start + i) % CEConfig.OfferKinds();
            if !this.HasOfferKind(kind) && IsDefined(this.BuildOffer(kind, day)) {
                this.PutOffer(free, kind, day);
                let o = this.MakeOffer(free);
                this.Notify("New offer on Undercity: " + o.title);
                return;
            }
            i += 1;
        }
    }

    private func HasOfferKind(kind: Int32) -> Bool {
        let slot = 0;
        while slot < CEConfig.OfferSlots() {
            let code = this.GetFact("offer_" + IntToString(slot));
            if code > 0 && (code - 1) % 100 == kind { return true; }
            slot += 1;
        }
        return false;
    }

    private func PutOffer(slot: Int32, kind: Int32, day: Int32) -> Void {
        this.SetFact("offer_" + IntToString(slot), day * 100 + kind + 1);
    }

    private func ClearOffer(slot: Int32) -> Void {
        this.SetFact("offer_" + IntToString(slot), 0);
    }

    // Drops offers that are too old or no longer make sense.
    private func ExpireOffers(day: Int32) -> Void {
        let slot = 0;
        while slot < CEConfig.OfferSlots() {
            let code = this.GetFact("offer_" + IntToString(slot));
            if code > 0 {
                let arrived = (code - 1) / 100;
                if day - arrived > CEConfig.OfferLifetime() || !IsDefined(this.MakeOffer(slot)) {
                    this.ClearOffer(slot);
                }
            }
            slot += 1;
        }
    }

    public func AcceptOffer(slot: Int32) -> String {
        let o = this.MakeOffer(slot);
        if !IsDefined(o) {
            this.ClearOffer(slot);
            return this.Fail("That offer is gone");
        }
        if !this.TakeMoney(o.cost) { return this.Fail("Not enough eddies"); }
        this.ClearOffer(slot);

        if o.kind == 0 {
            this.SetPressure(o.target, 0);
            this.Notify("Truce with the " + this.FindGang(o.target).name + ": they back off");
        } else if o.kind == 1 {
            this.SetFact("heat", Max(this.GetHeat() - 40, 0));
            this.Notify("Your NCPD file went missing");
        } else if o.kind == 2 {
            this.SetFact("boost_" + o.target, this.GetDay() + o.amount + 1);
            this.Notify("Cheap product is moving through the " + this.FindBusiness(o.target).name);
        } else if o.kind == 3 {
            this.SetFact("jobbonus", o.amount);
            this.Notify("The kid tags along on your next job");
        } else if o.kind == 4 {
            this.SetFact("heat", Max(this.GetHeat() - 10, 0));
            this.Notify("The runner left town");
        } else if o.kind == 5 {
            let b = this.FindBusiness(o.target);
            this.GiveMoney(o.amount);
            this.SetFact("lvl_" + b.id, 0);
            this.SetFact("closed_" + b.id, 0);
            this.SetFact("boost_" + b.id, 0);
            this.Notify("Sold the " + b.name + " for E$" + CEFormat.Eddies(o.amount));
        } else if o.kind == 6 {
            for g in this.GetGangs() {
                this.SetPressure(g.id, this.GetPressure(g.id) - 15);
            }
            this.SetFact("heat", Max(this.GetHeat() - 5, 0));
            this.Notify("The street remembers your donation");
        } else {
            this.SetFact("takings", this.GetTakings() + o.amount);
            this.AddFact("stat_earned", o.amount);
            this.SetFact("heat", Min(this.GetHeat() + Cast<Int32>(15.0 * this.HeatScale()), CEConfig.HeatMax()));
            this.Notify("The cargo moved: E$" + CEFormat.Eddies(o.amount) + " to the takings");
        }
        this.CheckRank();
        return "";
    }

    public func DeclineOffer(slot: Int32) -> String {
        let o = this.MakeOffer(slot);
        this.ClearOffer(slot);
        if !IsDefined(o) { return this.Fail("That offer is gone"); }
        if o.kind == 0 {
            this.SetPressure(o.target, this.GetPressure(o.target) + 10);
            this.Notify("You refused the " + this.FindGang(o.target).name + ". They took it personally.");
        } else if o.kind == 4 {
            this.SetFact("heat", Min(this.GetHeat() + Cast<Int32>(20.0 * this.HeatScale()), CEConfig.HeatMax()));
            this.Notify("The runner kept talking");
        }
        return "";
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
        let settings = this.GetSettings();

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
            for b in this.OwnedOpen() {
                income += this.DayIncome(b);
                heatGain += this.HeatFor(b, this.GetLevel(b.id));
            }
            if this.IsHired("june") {
                income = Cast<Int32>(Cast<Float>(income) * (1.0 + CEConfig.FixerIncomeBonus()));
            }
            takings += income;
            earned += income;

            // Wages come out of the takings, then V's own eddies; crew who go unpaid walk.
            for c in this.GetCrew() {
                if this.IsHired(c.id) {
                    let wage = this.WageOf(c);
                    if takings >= wage {
                        takings -= wage;
                    } else if this.TakeMoney(wage - takings) {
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
            let owned = this.OwnedOpen();
            if settings.raidsEnabled && heat >= Cast<Float>(CEConfig.RaidThreshold()) && ArraySize(owned) > 0 {
                let chance = MinF(CEConfig.RaidMaxChance(), (heat - Cast<Float>(CEConfig.RaidBase())) / 100.0);
                if RandF() < chance {
                    let target = owned[RandRange(0, ArraySize(owned))];
                    let share = this.IsHired("kenji") ? CEConfig.WheelmanSeizeShare() : CEConfig.RaidSeizeShare();
                    let seized = Cast<Int32>(Cast<Float>(takings) * share);
                    takings -= seized;
                    heat = ClampF(heat - Cast<Float>(CEConfig.RaidHeatDrop()), 0.0, Cast<Float>(CEConfig.HeatMax()));
                    this.AddFact("raids", 1);
                    this.Notify("NCPD raided your " + target.name + " and seized E$" + CEFormat.Eddies(seized));
                }
            }

            // Crew coming back from jobs.
            for c in this.GetCrew() {
                let back = this.GetFact("crewback_" + c.id);
                if back > 0 && back - 1 <= day {
                    let code = this.GetFact("crewjob_" + c.id);
                    let job: ref<CEJob>;
                    if code > 0 {
                        job = this.MakeJob((code - 1) / 10, (code - 1) % 10);
                    }
                    let chance = IsDefined(job) ? this.SuccessChance(job, c) : 0;
                    this.SetFact("crewback_" + c.id, 0);
                    this.SetFact("crewjob_" + c.id, 0);
                    this.SetFact("crewbonus_" + c.id, 0);
                    if !IsDefined(job) {
                        this.Notify(c.name + " is back on their feet");
                    } else if RandF() * 100.0 < Cast<Float>(chance) {
                        takings += job.payout;
                        earned += job.payout;
                        heat = ClampF(heat + Cast<Float>(job.heat), 0.0, Cast<Float>(CEConfig.HeatMax()));
                        if StrLen(job.gang) > 0 {
                            this.SetPressure(job.gang, this.GetPressure(job.gang) - CEConfig.StashHitPressureDrop());
                        }
                        this.AddFact("stat_jobsok", 1);
                        let paid = job.payout > 0 ? ", E$" + CEFormat.Eddies(job.payout) + " to the takings" : "";
                        this.Notify(c.name + " pulled it off: " + job.title + paid);
                    } else {
                        heat = ClampF(heat + Cast<Float>(Max(job.heat, 5)), 0.0, Cast<Float>(CEConfig.HeatMax()));
                        this.SetFact("crewback_" + c.id, day + CEConfig.InjuryDays() + 1);
                        this.AddFact("stat_jobsbad", 1);
                        this.Notify(c.name + " botched it (" + job.title + ") and is laid up for " + CEFormat.Days(CEConfig.InjuryDays()));
                    }
                }
            }

            // Inbox.
            this.SetFact("heat", RoundF(heat));
            this.ExpireOffers(day);
            if RandF() * 100.0 < Cast<Float>(settings.offerChance) {
                this.NewOffer(day);
            }
            d += 1;
        }

        this.SetFact("takings", takings);
        this.SetFact("heat", RoundF(heat));
        this.AddFact("stat_earned", earned);

        if earned > 0 {
            this.Notify("Your rackets brought in E$" + CEFormat.Eddies(earned) + " (" + CEFormat.Days(days) + ")");
        }
        this.CheckRank();
    }

    // One day of gang pressure and gang hits. Returns the takings left.
    private func RunGangs(day: Int32, takings: Int32) -> Int32 {
        let settings = this.GetSettings();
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
            gain = this.Percent(gain, settings.gangPercent);
            let decay = CEConfig.PressureDecay();
            if this.IsHired("brick") { decay += CEConfig.MusclePressureDecay(); }
            let pressure = Clamp(this.GetPressure(g.id) + gain - decay, 0, CEConfig.PressureMax());

            if settings.gangHitsEnabled && pressure >= CEConfig.GangHitThreshold() && ArraySize(turf) > 0 {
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
                        this.AddFact("stat_hits", 1);
                        this.Notify("The " + g.name + " trashed your " + target.name + ", took E$" + CEFormat.Eddies(stolen) + ". Closed " + CEFormat.Days(CEConfig.GangHitCloseDays()) + ".");
                    }
                }
            }
            this.SetFact("press_" + g.id, pressure);
        }
        return takings;
    }

    private func CheckRank() -> Void {
        let rank = this.GetRank();
        if rank > this.GetFact("rank") {
            this.SetFact("rank", rank);
            let extra = rank == 2 || rank == 4 ? " One more job on the board each day." : "";
            this.Notify("Word on the street: you are now " + this.GetRankName() + "." + extra);
        }
    }

    private func Dismiss(id: String) -> Void {
        this.SetFact("crew_" + id, 0);
        this.SetFact("crewback_" + id, 0);
        this.SetFact("crewjob_" + id, 0);
        this.SetFact("crewbonus_" + id, 0);
    }

    // ---- actions: return "" on success, otherwise the reason ---------------

    public func Buy(id: String) -> String {
        let b = this.FindBusiness(id);
        if !IsDefined(b) { return this.Fail("Unknown business"); }
        if this.GetLevel(id) > 0 { return this.Fail("Already yours"); }
        if !this.MeetsCred(b.cred) { return this.Fail("Needs Street Cred " + IntToString(b.cred)); }
        if !this.TakeMoney(this.PriceOf(b)) { return this.Fail("Not enough eddies"); }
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
        this.AddFact("stat_bribes", cost);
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
        this.SetPressure(gang, pressure - CEConfig.TributeDrop());
        this.AddFact("stat_tribute", cost);
        this.Notify("Paid the " + g.name + " E$" + CEFormat.Eddies(cost) + " to keep the peace");
        return "";
    }

    public func Hire(id: String) -> String {
        let c = this.FindCrew(id);
        if !IsDefined(c) { return this.Fail("Unknown crew member"); }
        if this.IsHired(id) { return this.Fail("Already on the crew"); }
        if !this.MeetsCred(c.cred) { return this.Fail("Needs Street Cred " + IntToString(c.cred)); }
        if !this.TakeMoney(this.HireCost(c)) { return this.Fail("Not enough eddies"); }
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
        if slot < 0 || slot >= this.JobsPerDay() { return this.Fail("Unknown job"); }
        if this.IsJobTaken(slot) { return this.Fail("Already taken"); }
        let crew = this.BestFreeCrew();
        if !IsDefined(crew) { return this.Fail("No free crew"); }
        let day = this.GetDay();
        let job = this.MakeJob(day, slot);
        this.SetFact("jobtaken_" + IntToString(slot), day + 1);
        this.SetFact("crewback_" + crew.id, day + job.days + 1);
        this.SetFact("crewjob_" + crew.id, day * 10 + slot + 1);
        this.SetFact("crewbonus_" + crew.id, this.GetJobBonus());
        this.SetFact("jobbonus", 0);
        this.Notify(crew.name + " is on it: " + job.title + " (back in " + CEFormat.Days(job.days) + ")");
        return "";
    }

    // ---- maintenance -------------------------------------------------------

    // Every fact the mod uses, without the prefix.
    public func AllFactKeys() -> array<String> {
        let keys: array<String> = ["eday", "lastday", "takings", "heat", "raids", "rank", "jobbonus",
            "stat_earned", "stat_jobsok", "stat_jobsbad", "stat_hits", "stat_tribute", "stat_bribes"];
        for b in this.GetBusinesses() {
            ArrayPush(keys, "lvl_" + b.id);
            ArrayPush(keys, "closed_" + b.id);
            ArrayPush(keys, "boost_" + b.id);
        }
        for g in this.GetGangs() {
            ArrayPush(keys, "press_" + g.id);
        }
        for c in this.GetCrew() {
            ArrayPush(keys, "crew_" + c.id);
            ArrayPush(keys, "crewback_" + c.id);
            ArrayPush(keys, "crewjob_" + c.id);
            ArrayPush(keys, "crewbonus_" + c.id);
        }
        let slot = 0;
        while slot < CEConfig.MaxJobsPerDay() {
            ArrayPush(keys, "jobtaken_" + IntToString(slot));
            slot += 1;
        }
        slot = 0;
        while slot < CEConfig.OfferSlots() {
            ArrayPush(keys, "offer_" + IntToString(slot));
            slot += 1;
        }
        return keys;
    }

    // Debug: wipe this save's empire.
    public func Reset() -> Void {
        for key in this.AllFactKeys() {
            this.SetFact(key, 0);
        }
        ArrayClear(this.m_log);
        this.m_lastMessage = "";
    }

    // Testing: give V eddies.
    public func DebugGiveMoney(amount: Int32) -> Void {
        this.GiveMoney(amount);
    }

    // ---- self-test ---------------------------------------------------------

    private let m_testOut: array<String>;

    private func Check(ok: Bool, label: String) -> Void {
        ArrayPush(this.m_testOut, (ok ? "PASS  " : "FAIL  ") + label);
    }

    // Runs the rules through a fixed script on a blank empire, then puts every
    // fact, V's eddies and the settings back as they were. Returns one line per
    // check, with a summary first. Needs a loaded save.
    public func SelfTest() -> array<String> {
        ArrayClear(this.m_testOut);
        if !this.InSession() {
            let out: array<String>;
            ArrayPush(out, "FAIL  no save loaded");
            return out;
        }

        // Save everything.
        let keys = this.AllFactKeys();
        let saved: array<Int32>;
        for key in keys {
            ArrayPush(saved, this.GetFact(key));
        }
        let moneyBefore = this.GetMoney();
        let s = this.GetSettings();
        let savedPercents: array<Int32> = [s.incomePercent, s.pricePercent, s.wagePercent, s.heatPercent, s.gangPercent, s.offerChance];
        let savedFlags: array<Bool> = [s.raidsEnabled, s.gangHitsEnabled, s.ignoreStreetCred];

        // A blank, predictable empire.
        this.m_quiet = true;
        s.incomePercent = 100;
        s.pricePercent = 100;
        s.wagePercent = 100;
        s.heatPercent = 100;
        s.gangPercent = 100;
        s.offerChance = 0;
        s.raidsEnabled = false;
        s.gangHitsEnabled = false;
        s.ignoreStreetCred = true;
        for key in keys {
            this.SetFact(key, 0);
        }
        this.GiveMoney(1000000);

        // Formatting.
        this.Check(Equals(CEFormat.Eddies(1234567), "1,234,567"), "format 1,234,567");
        this.Check(Equals(CEFormat.Eddies(-1000), "-1,000"), "format -1,000");
        this.Check(Equals(CEFormat.Eddies(0), "0"), "format 0");

        // Buying and expanding.
        let kabuki = this.FindBusiness("kabuki_bd");
        let m0 = this.GetMoney();
        this.Check(Equals(this.Buy("kabuki_bd"), "") && this.GetLevel("kabuki_bd") == 1, "buy the Kabuki BD den");
        this.Check(this.GetMoney() == m0 - kabuki.cost, "takeover price taken");
        this.Check(!Equals(this.Buy("kabuki_bd"), ""), "cannot buy it twice");
        this.Check(Equals(this.Upgrade("kabuki_bd"), "") && this.GetLevel("kabuki_bd") == 2, "expand to level 2");
        this.Check(!Equals(this.Buy("no_such_place"), ""), "unknown business refused");

        // One day of income.
        this.RunDays(1);
        let lvl2 = this.IncomeFor(kabuki, 2);
        this.Check(this.GetDay() == 1, "day counter advances");
        this.Check(this.GetTakings() == lvl2, "takings = level 2 income (" + IntToString(this.GetTakings()) + " vs " + IntToString(lvl2) + ")");
        this.Check(this.GetStat("earned") == lvl2, "lifetime earnings recorded");
        this.Check(this.GetPressure("tyger") == 8 - CEConfig.PressureDecay(), "Tyger Claws pressure builds on their turf");
        this.Check(this.GetPressure("valentinos") == 0, "no pressure from gangs you avoid");

        // Collecting and bribing.
        let m1 = this.GetMoney();
        let heatBefore = this.GetHeat();
        this.Check(Equals(this.Collect(), "") && this.GetTakings() == 0, "collect empties the takings");
        this.Check(this.GetMoney() == m1 + lvl2, "collected eddies reach V");
        this.Check(this.GetHeat() == heatBefore + CEConfig.HeatCollectBump(), "collecting adds heat");
        this.Check(!Equals(this.Collect(), ""), "nothing left to collect");
        this.Check(Equals(this.Bribe(), "") && this.GetHeat() == 0, "bribe cools heat");
        this.Check(!Equals(this.Bribe(), ""), "no bribe at zero heat");

        // Crew and wages.
        let brick = this.FindCrew("brick");
        this.Check(Equals(this.Hire("brick"), "") && this.IsHired("brick"), "hire Brick");
        this.Check(!Equals(this.Hire("brick"), ""), "cannot hire twice");
        this.RunDays(1);
        this.Check(this.GetTakings() == lvl2 - brick.wage, "wage paid from the takings");
        this.Check(this.GetPressure("tyger") == 5 + 8 - CEConfig.PressureDecay() - CEConfig.MusclePressureDecay(), "Brick slows gang pressure");

        // Jobs.
        let board = this.GetJobs();
        this.Check(ArraySize(board) == CEConfig.BaseJobsPerDay(), "three jobs on the board (" + IntToString(ArraySize(board)) + ", rank " + IntToString(this.GetRank()) + ")");
        this.SetFact("jobbonus", 20);
        let job = this.MakeJob(this.GetDay(), 0);
        let odds = this.SuccessChance(job, brick);
        this.Check(Equals(this.TakeJob(0), "") && this.CrewDaysLeft("brick") > 0, "send Brick on job 0");
        this.Check(this.GetJobBonus() == 0 && this.GetFact("crewbonus_brick") == 20, "the recruit goes with him");
        this.Check(this.SuccessChance(job, brick) == odds, "odds keep the recruit's bonus (" + IntToString(odds) + "%)");
        this.Check(this.IsJobTaken(0) && !Equals(this.TakeJob(0), ""), "job 0 cannot be taken twice");
        this.Check(!Equals(this.TakeJob(1), ""), "no free crew for job 1");
        this.Check(!Equals(this.Fire("brick"), ""), "cannot let go crew who are away");
        this.RunDays(job.days);
        this.Check(this.GetStat("jobsok") + this.GetStat("jobsbad") == 1, "job resolved when Brick returns");
        this.SetFact("crewback_brick", 0);
        this.SetFact("crewjob_brick", 0);
        this.Check(Equals(this.Fire("brick"), "") && !this.IsHired("brick"), "let Brick go");

        // Unpaid crew walk.
        this.Check(Equals(this.Hire("kenji"), ""), "hire Kenji");
        this.SetFact("takings", 0);
        let wallet = this.GetMoney();
        this.TakeMoney(wallet);
        this.SetFact("lvl_kabuki_bd", 0);
        this.RunDays(1);
        this.Check(!this.IsHired("kenji"), "unpaid crew walk");
        this.GiveMoney(wallet);
        this.SetFact("lvl_kabuki_bd", 2);

        // Gangs.
        this.SetFact("press_tyger", 60);
        this.Check(Equals(this.Tribute("tyger"), "") && this.GetPressure("tyger") == 60 - CEConfig.TributeDrop(), "tribute cuts pressure");
        this.SetFact("press_animals", 0);
        this.Check(!Equals(this.Tribute("animals"), ""), "no tribute without pressure");
        this.SetFact("closed_kabuki_bd", this.GetDay() + 2 + 1);
        this.Check(this.ClosedDays("kabuki_bd") == 2 && this.GetPerDay() == 0, "a closed racket earns nothing");
        this.SetFact("closed_kabuki_bd", 0);

        // Offers.
        this.PutOffer(0, 7, this.GetDay());
        let cargo = this.MakeOffer(0);
        let t0 = this.GetTakings();
        this.Check(IsDefined(cargo) && Equals(this.AcceptOffer(0), "") && this.GetTakings() == t0 + cargo.amount, "accept hot cargo");
        this.Check(!IsDefined(this.MakeOffer(0)), "accepted offer leaves the inbox");
        this.SetFact("heat", 5);
        this.PutOffer(1, 1, this.GetDay());
        this.Check(!IsDefined(this.MakeOffer(1)), "sergeant only shows up with heat 15+");
        this.SetFact("heat", 30);
        this.Check(IsDefined(this.MakeOffer(1)) && Equals(this.DeclineOffer(1), "") && this.GetHeat() == 30, "decline the sergeant, nothing happens");
        this.PutOffer(2, 2, this.GetDay());
        this.Check(Equals(this.AcceptOffer(2), "") && this.BoostDays("kabuki_bd") == 3, "cheap product boosts the racket for 3 days");
        this.Check(this.GetPerDay() == lvl2 + lvl2 / 2, "boosted income is +50%");
        this.PutOffer(0, 5, this.GetDay());
        let buyout = this.MakeOffer(0);
        let m2 = this.GetMoney();
        this.Check(IsDefined(buyout) && Equals(this.AcceptOffer(0), "") && this.GetLevel("kabuki_bd") == 0, "sell the racket to the corpo");
        this.Check(this.GetMoney() == m2 + buyout.amount, "sale price paid to V");
        this.PutOffer(0, 0, 0);
        this.SetFact("eday", CEConfig.OfferLifetime() + 1);
        this.SetFact("press_tyger", 40);
        this.ExpireOffers(this.GetDay());
        this.Check(this.GetFact("offer_0") == 0, "old offers expire");

        // Rank.
        this.SetFact("stat_earned", 100000);
        this.Check(this.GetRank() == 2 && this.JobsPerDay() == 4, "rank 2 adds a job slot");

        // Put everything back.
        let i = 0;
        while i < ArraySize(keys) {
            this.SetFact(keys[i], saved[i]);
            i += 1;
        }
        let moneyNow = this.GetMoney();
        if moneyNow > moneyBefore {
            this.TakeMoney(moneyNow - moneyBefore);
        } else if moneyNow < moneyBefore {
            this.GiveMoney(moneyBefore - moneyNow);
        }
        s.incomePercent = savedPercents[0];
        s.pricePercent = savedPercents[1];
        s.wagePercent = savedPercents[2];
        s.heatPercent = savedPercents[3];
        s.gangPercent = savedPercents[4];
        s.offerChance = savedPercents[5];
        s.raidsEnabled = savedFlags[0];
        s.gangHitsEnabled = savedFlags[1];
        s.ignoreStreetCred = savedFlags[2];
        this.m_quiet = false;
        this.Check(this.GetMoney() == moneyBefore, "V's eddies restored");

        let out = this.m_testOut;
        let failed = 0;
        for line in out {
            if StrBeginsWith(line, "FAIL") { failed += 1; }
        }
        ArrayInsert(out, 0, failed == 0 ? "Self-test passed: " + IntToString(ArraySize(out)) + " checks" : "Self-test FAILED: " + IntToString(failed) + " of " + IntToString(ArraySize(out)) + " checks");
        return out;
    }
}
