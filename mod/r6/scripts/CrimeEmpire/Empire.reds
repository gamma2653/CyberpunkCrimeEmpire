// Crime Empire: the rules. One ScriptableSystem owns all game logic; the browser
// site, the CET overlay and the standing terminal only call into it.
//
// State lives in quest facts (crimeempire_*), which are written into the save,
// so each playthrough has its own empire.

module CrimeEmpire

public class CEBusiness extends IScriptable {
    public let id: String;
    public let name: String;
    public let district: String;
    public let cost: Int32;
    public let income: Int32;
    public let heat: Int32;
    public let cred: Int32;

    public static func Make(id: String, name: String, district: String, cost: Int32, income: Int32, heat: Int32, cred: Int32) -> ref<CEBusiness> {
        let b = new CEBusiness();
        b.id = id;
        b.name = name;
        b.district = district;
        b.cost = cost;
        b.income = income;
        b.heat = heat;
        b.cred = cred;
        return b;
    }
}

// Tuning. Ids are stable keys used in fact names; never rename them once saves use them.
public abstract class CEConfig {
    public static func Businesses() -> array<ref<CEBusiness>> {
        let list: array<ref<CEBusiness>>;
        ArrayPush(list, CEBusiness.Make("kabuki_bd", "Kabuki BD den", "Watson", 12000, 700, 3, 5));
        ArrayPush(list, CEBusiness.Make("heywood_chop", "Heywood chop shop", "Heywood", 25000, 1400, 5, 10));
        ArrayPush(list, CEBusiness.Make("jpt_pachinko", "Japantown pachinko parlour", "Westbrook", 40000, 2000, 4, 15));
        ArrayPush(list, CEBusiness.Make("arroyo_clinic", "Arroyo back-alley clinic", "Santo Domingo", 55000, 2700, 5, 20));
        ArrayPush(list, CEBusiness.Make("pacifica_arms", "Pacifica arms cache", "Pacifica", 80000, 3800, 8, 30));
        ArrayPush(list, CEBusiness.Make("cc_databroker", "City Center data broker", "City Center", 120000, 5200, 6, 40));
        ArrayPush(list, CEBusiness.Make("dogtown_market", "Dogtown black market", "Dogtown", 150000, 6500, 9, 45));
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
}

public class CrimeEmpireSystem extends ScriptableSystem {
    private let m_businesses: array<ref<CEBusiness>>;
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

    // ---- read-only view ----------------------------------------------------

    public func GetBusinesses() -> array<ref<CEBusiness>> {
        if ArraySize(this.m_businesses) == 0 {
            this.m_businesses = CEConfig.Businesses();
        }
        return this.m_businesses;
    }

    public func FindBusiness(id: String) -> ref<CEBusiness> {
        for b in this.GetBusinesses() {
            if Equals(b.id, id) { return b; }
        }
        return null;
    }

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

    public func GetPerDay() -> Int32 {
        let total = 0;
        for b in this.GetBusinesses() {
            total += this.IncomeFor(b, this.GetLevel(b.id));
        }
        return total;
    }

    public func GetBribeCost() -> Int32 {
        return CEConfig.BribeBase() + CEConfig.BribePerHeat() * this.GetHeat();
    }

    // ---- simulation --------------------------------------------------------

    // Called every few seconds (from CET). The last processed day is stored as day + 1, so 0 means never.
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

        let owned: array<ref<CEBusiness>>;
        for b in this.GetBusinesses() {
            if this.GetLevel(b.id) > 0 { ArrayPush(owned, b); }
        }
        if ArraySize(owned) == 0 { return; }

        let takings = this.GetTakings();
        let heat = Cast<Float>(this.GetHeat());
        let raids = this.GetRaids();
        let earned = 0;

        let d = 0;
        while d < days {
            let income = 0;
            let heatGain = 0.0;
            for b in owned {
                let level = this.GetLevel(b.id);
                income += this.IncomeFor(b, level);
                heatGain += this.HeatFor(b, level);
            }
            takings += income;
            earned += income;
            heat = ClampF(heat + heatGain - CEConfig.HeatDecayPerDay(), 0.0, Cast<Float>(CEConfig.HeatMax()));

            if heat >= Cast<Float>(CEConfig.RaidThreshold()) {
                let chance = MinF(CEConfig.RaidMaxChance(), (heat - Cast<Float>(CEConfig.RaidBase())) / 100.0);
                if RandF() < chance {
                    let target = owned[RandRange(0, ArraySize(owned))];
                    let seized = Cast<Int32>(Cast<Float>(takings) * CEConfig.RaidSeizeShare());
                    takings -= seized;
                    heat = ClampF(heat - Cast<Float>(CEConfig.RaidHeatDrop()), 0.0, Cast<Float>(CEConfig.HeatMax()));
                    raids += 1;
                    this.Notify("NCPD raided your " + target.name + " and seized E$" + CEFormat.Eddies(seized));
                }
            }
            d += 1;
        }

        this.SetFact("takings", takings);
        this.SetFact("heat", RoundF(heat));
        this.SetFact("raids", raids);

        if earned > 0 {
            let suffix = days == 1 ? " (1 day)" : " (" + IntToString(days) + " days)";
            this.Notify("Your businesses brought in E$" + CEFormat.Eddies(earned) + suffix);
        }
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

    // Debug: wipe this save's empire.
    public func Reset() -> Void {
        for b in this.GetBusinesses() {
            this.SetFact("lvl_" + b.id, 0);
        }
        this.SetFact("takings", 0);
        this.SetFact("heat", 0);
        this.SetFact("raids", 0);
        this.SetFact("lastday", 0);
        ArrayClear(this.m_log);
        this.m_lastMessage = "";
    }
}
