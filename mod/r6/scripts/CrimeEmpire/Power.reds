// Crime Empire: power over the city, bought with clean money. NCPD looks away in
// districts V controls, a crew comes when called, and shops there charge less.
// See "City power" in docs/GUIDE.md.

module CrimeEmpire

// Tuning. See docs/BALANCE.md.
public abstract class CEPowerConfig {
    public static func Rank() -> Int32 { return 3; }      // District kingpin
    public static func Control() -> Int32 { return 2; }   // a district that is V's

    public static func PrecinctPrice() -> Int32 { return 150000; }
    public static func PrecinctDaily() -> Int32 { return 4000; }
    public static func PrecinctHeatCut() -> Int32 { return 20; }    // percent, in districts V controls

    public static func CrewPrice() -> Int32 { return 120000; }
    public static func CrewDaily() -> Int32 { return 2500; }
    public static func CrewSize() -> Int32 { return 3; }
    public static func CrewSeconds() -> Float { return 300.0; }     // how long a called crew stays
    public static func CrewRange() -> Float { return 150.0; }       // V this far: they go home
    public static func CrewJoinRange() -> Float { return 60.0; }    // already out and this close: they join a fight

    public static func ShopPrice() -> Int32 { return 80000; }
    public static func ShopDaily() -> Int32 { return 1200; }
    public static func ShopDiscount() -> Int32 { return 15; }       // percent, in a district that is V's
    public static func ShopDiscountLocked() -> Int32 { return 25; } // and in one V has locked down

    public static func Precinct() -> Int32 { return 1; }
    public static func Crew() -> Int32 { return 2; }
    public static func Shops() -> Int32 { return 3; }

    // upkeep: the daily cost.
    public static func Powers() -> array<ref<CEUpgrade>> {
        let list: array<ref<CEUpgrade>>;
        ArrayPush(list, CEUpgrade.Make(1, "Friends at the precinct", "NCPD ignores what V does in districts V controls, and rackets there draw " + IntToString(CEPowerConfig.PrecinctHeatCut()) + "% less heat. A chase already on goes on.", CEPowerConfig.PrecinctPrice(), 0, CEPowerConfig.PrecinctDaily()));
        if CEPower.HasWorld() {
            ArrayPush(list, CEUpgrade.Make(2, "A crew on call", "Three hired guns at every fight of yours, and anywhere in the city once a day when you call (Overview, or Home in the overlay).", CEPowerConfig.CrewPrice(), 0, CEPowerConfig.CrewDaily()));
        }
        ArrayPush(list, CEUpgrade.Make(3, "The neighbourhood discount", "Shops charge you " + IntToString(CEPowerConfig.ShopDiscount()) + "% less in districts you control, " + IntToString(CEPowerConfig.ShopDiscountLocked()) + "% where you have locked one down.", CEPowerConfig.ShopPrice(), 0, CEPowerConfig.ShopDaily()));
        return list;
    }
}

// What V holds and where it works. The engine hooks below ask here too.
public abstract class CEPower {
    // The crew has to be spawned, which takes Codeware.
    @if(ModuleExists("Codeware"))
    public static func HasWorld() -> Bool { return true; }

    @if(!ModuleExists("Codeware"))
    public static func HasWorld() -> Bool { return false; }

    public static func Has(sys: ref<CrimeEmpireSystem>, bit: Int32) -> Bool {
        if bit == CEPowerConfig.Crew() && !CEPower.HasWorld() { return false; }
        return (sys.GetFact("power_own") & CEConfig.Bit(bit)) != 0;
    }

    // V's best control over the districts a chain of names holds.
    public static func ControlIn(sys: ref<CrimeEmpireSystem>, chain: String) -> Int32 {
        let best = 0;
        let districts = sys.GetDistricts();
        for district in districts {
            if StrContains(chain, CETerritory.EnumOf(district)) { best = Max(best, sys.GetControl(district)); }
        }
        return best;
    }

    // NCPD looks away here.
    public static func BlindIn(sys: ref<CrimeEmpireSystem>, chain: String) -> Bool {
        return CEPower.Has(sys, CEPowerConfig.Precinct()) && sys.GetSettings().policeLookAway && CEPower.ControlIn(sys, chain) >= CEPowerConfig.Control();
    }

    // Percent off in shops here.
    public static func DiscountIn(sys: ref<CrimeEmpireSystem>, chain: String) -> Int32 {
        if !CEPower.Has(sys, CEPowerConfig.Shops()) || !sys.GetSettings().shopDiscounts { return 0; }
        let control = CEPower.ControlIn(sys, chain);
        if control >= 3 { return CEPowerConfig.ShopDiscountLocked(); }
        return control >= CEPowerConfig.Control() ? CEPowerConfig.ShopDiscount() : 0;
    }
}

public class CEPowerFeature extends CEFeature {
    private let m_out: array<EntityID>;      // the crew V called
    private let m_greeted: array<EntityID>;  // of those, the ones told V is a friend
    private let m_lit: array<EntityID>;      // and the ones outlined
    private let m_left: Float;               // seconds until they go home
    private let m_at: Vector4;               // where V called them
    private let m_own: Int32;                // automated test: the racket's own guards before the attack

    public func Owner() -> Int32 { return 4; }

    // power_own: the powers held, as bits. power_call: the day of the last call, plus one.
    public func FactKeys(sys: ref<CrimeEmpireSystem>) -> array<String> { return ["power_own", "power_call"]; }

    // ---- buying and paying -------------------------------------------------

    private func Find(bit: Int32) -> ref<CEUpgrade> {
        let powers = CEPowerConfig.Powers();
        for p in powers { if p.bit == bit { return p; } }
        return null;
    }

    private func Cost(sys: ref<CrimeEmpireSystem>, p: ref<CEUpgrade>) -> Int32 { return sys.Price(p.price); }

    // Scaled like the officials' pay.
    private func Daily(sys: ref<CrimeEmpireSystem>, p: ref<CEUpgrade>) -> Int32 { return sys.Waged(sys.Grow(p.upkeep)); }

    // Why V cannot buy it now; "" when V can.
    private func Missing(sys: ref<CrimeEmpireSystem>, p: ref<CEUpgrade>) -> String {
        if sys.GetRank() < CEPowerConfig.Rank() {
            let ranks = CEConfig.RankNames();
            return "Takes the rank of " + ranks[CEPowerConfig.Rank()];
        }
        if sys.BestControl() < CEPowerConfig.Control() { return "Takes a district you control"; }
        if sys.GetClean() < this.Cost(sys, p) { return CrimeEmpireSystem.NeedClean(); }
        return "";
    }

    private func Buy(sys: ref<CrimeEmpireSystem>, bit: Int32) -> String {
        let p = this.Find(bit);
        if !IsDefined(p) { return "Not for sale"; }
        if CEPower.Has(sys, bit) { return "You have that already"; }
        let why = this.Missing(sys, p);
        if StrLen(why) > 0 { return why; }
        if !sys.TakeClean(this.Cost(sys, p)) { return CrimeEmpireSystem.NeedClean(); }
        sys.SetFact("power_own", sys.GetFact("power_own") | CEConfig.Bit(bit));
        sys.Notify("Yours: " + p.name);
        return "";
    }

    private func Drop(sys: ref<CrimeEmpireSystem>, bit: Int32) -> String {
        let p = this.Find(bit);
        if !IsDefined(p) || !CEPower.Has(sys, bit) { return "You don't have that"; }
        sys.SetFact("power_own", sys.GetFact("power_own") & ~CEConfig.Bit(bit));
        sys.Notify("Given up: " + p.name);
        return "";
    }

    public func RunDay(sys: ref<CrimeEmpireSystem>, day: Int32) -> Void {
        let powers = CEPowerConfig.Powers();
        for p in powers {
            if CEPower.Has(sys, p.bit) && !sys.TakeClean(this.Daily(sys, p)) {
                sys.SetFact("power_own", sys.GetFact("power_own") & ~CEConfig.Bit(p.bit));
                sys.Notify(p.name + ": no clean money to pay for it today, so it's gone. You can buy it again.");
            }
        }
    }

    public func Modify(sys: ref<CrimeEmpireSystem>, what: String, id: String, value: Int32) -> Int32 {
        if !Equals(what, "heat") || !CEPower.Has(sys, CEPowerConfig.Precinct()) { return value; }
        let b = sys.FindBusiness(id);
        if !IsDefined(b) || !CEPower.BlindIn(sys, CETerritory.EnumOf(b.district)) { return value; }
        return value * (100 - CEPowerConfig.PrecinctHeatCut()) / 100;
    }

    // ---- pages ---------------------------------------------------------------

    public func Rows(sys: ref<CrimeEmpireSystem>, page: String) -> array<ref<CERow>> {
        let rows: array<ref<CERow>>;
        if Equals(page, "money") {
            let ranks = CEConfig.RankNames();
            ArrayPush(rows, CERow.Make("City power", "Paid for in clean money, a price and then every day. Takes the rank of " + ranks[CEPowerConfig.Rank()] + " and a district you control.", 0));
            let powers = CEPowerConfig.Powers();
            for p in powers {
                let bit = IntToString(p.bit);
                let daily = "E$" + CEFormat.Eddies(this.Daily(sys, p)) + " a day";
                if CEPower.Has(sys, p.bit) {
                    ArrayPush(rows, CERow.Make(p.name + ": " + p.desc, daily, 1).Button("Owned", "owned", false).Button("Drop", "drop:" + bit, true));
                } else {
                    let why = this.Missing(sys, p);
                    ArrayPush(rows, CERow.Make(p.name + ": " + p.desc, "E$" + CEFormat.Eddies(this.Cost(sys, p)) + ", then " + daily + (StrLen(why) > 0 ? ". " + why + "." : ""), 0).Button("Buy", "buy:" + bit, StrLen(why) == 0));
                }
            }
        }
        if Equals(page, "ops") && CEPower.Has(sys, CEPowerConfig.Crew()) {
            let used = this.CalledToday(sys);
            ArrayPush(rows, CERow.Make("A crew on call", used ? "They've been out today. Call again tomorrow." : "Three hired guns come to where you stand, once a day.", 0).Button("Call the crew", "call", !used));
        }
        if Equals(page, "testing") {
            let row = CERow.Make("City power", "", 0).Button("Grant every city power", "grant", true);
            if CEPower.HasWorld() { row.Button("Call the crew (no limit)", "callfree", true); }
            ArrayPush(rows, row);
        }
        return rows;
    }

    public func Alerts(sys: ref<CrimeEmpireSystem>) -> array<String> {
        let out: array<String>;
        if CEPower.Has(sys, CEPowerConfig.Precinct()) && CEPower.BlindIn(sys, sys.GetPlayerDistrictChain()) { ArrayPush(out, "NCPD is looking away here"); }
        return out;
    }

    public func Command(sys: ref<CrimeEmpireSystem>, command: String) -> String {
        if StrBeginsWith(command, "buy:") { return this.Buy(sys, StringToInt(StrAfterFirst(command, ":"))); }
        if StrBeginsWith(command, "drop:") { return this.Drop(sys, StringToInt(StrAfterFirst(command, ":"))); }
        if Equals(command, "call") { return this.Call(sys); }
        if Equals(command, "callfree") { return this.Summon(sys); }
        if Equals(command, "grant") {
            let powers = CEPowerConfig.Powers();
            for p in powers { sys.SetFact("power_own", sys.GetFact("power_own") | CEConfig.Bit(p.bit)); }
            sys.Notify("Every city power granted (test)");
            return "";
        }
        return "Unknown command";
    }

    // ---- the crew on call ------------------------------------------------------

    private func CalledToday(sys: ref<CrimeEmpireSystem>) -> Bool { return sys.GetFact("power_call") == sys.GetDay() + 1; }

    private func Call(sys: ref<CrimeEmpireSystem>) -> String {
        if !CEPower.Has(sys, CEPowerConfig.Crew()) { return "You have no crew on call"; }
        if this.CalledToday(sys) { return "They've been out today already"; }
        let why = sys.IsQuiet() ? "" : this.Summon(sys);
        if StrLen(why) > 0 { return why; }
        sys.SetFact("power_call", sys.GetDay() + 1);
        return "";
    }

    @if(!ModuleExists("Codeware"))
    private func Summon(sys: ref<CrimeEmpireSystem>) -> String { return "Nobody can come without Codeware"; }

    // Brings them to where V stands. Returns "" or why not.
    @if(ModuleExists("Codeware"))
    private func Summon(sys: ref<CrimeEmpireSystem>) -> String {
        let player = sys.Player();
        if !IsDefined(player) { return "No save loaded"; }
        let game = player.GetGame();
        let world = CrimeEmpireWorld.GetInstance(game);
        if !IsDefined(world) || !GameInstance.GetDynamicEntitySystem().IsReady() { return "They can't come right now"; }
        if world.Standing(this.m_out) > 0 { return "They're already out with you"; }
        let nav = GameInstance.GetNavigationSystem(game);
        let here = player.GetWorldPosition();
        let ground = nav.GetNearestNavmeshPointBelowOnlyHumanNavmesh(here + new Vector4(0.0, 0.0, 1.0, 0.0), 2.0, 5);
        if Vector4.IsZero(ground) || AbsF(ground.Z - here.Z) > 3.0 { return "They can't get to you here"; }
        // In a fight they are its guards. A street fight between gangs has none.
        let fight = world.Kind() != 0 && world.Kind() != 5;
        if !fight { this.SendHome(world); }
        let records = CEWorldConfig.GuardRecords();
        let came = 0;
        let n = 0;
        while n < CEPowerConfig.CrewSize() {
            let id = world.Spawn(records[n % ArraySize(records)], this.Beside(world, nav, ground, n), ground, fight ? n"CrimeEmpire.Guard" : n"CrimeEmpire.OnCall");
            if EntityID.IsDefined(id) {
                came += 1;
                if fight { world.AddGuard(id); } else { ArrayPush(this.m_out, id); }
            }
            n += 1;
        }
        if came == 0 { return "Nobody could come"; }
        if !fight {
            this.m_left = CEPowerConfig.CrewSeconds();
            this.m_at = ground;
        }
        sys.Notify("Your crew is here");
        return "";
    }

    // Walkable ground a few steps from V that V could walk to. Not world.Around():
    // outside a fight that measures the way to wherever the last fight was.
    @if(ModuleExists("Codeware"))
    private func Beside(world: ref<CrimeEmpireWorld>, nav: ref<NavigationSystem>, ground: Vector4, n: Int32) -> Vector4 {
        let attempt = 0;
        while attempt < 8 {
            let angle = 6.2831 * Cast<Float>(n) / Cast<Float>(CEPowerConfig.CrewSize()) + 1.3 * Cast<Float>(attempt);
            let r = 3.0 - 0.25 * Cast<Float>(attempt);
            let spot = world.SnapCenter(nav, new Vector4(ground.X + CosF(angle) * r, ground.Y + SinF(angle) * r, ground.Z, 1.0));
            let path = nav.CalculatePathOnlyHumanNavmesh(spot, ground, NavGenAgentSize.Human, 1.0);
            if IsDefined(path) {
                let points = path.path;
                let count = ArraySize(points);
                if count > 0 && Vector4.Distance(points[count - 1], ground) < 1.5 { return spot; }
            }
            attempt += 1;
        }
        return ground;
    }

    @if(ModuleExists("Codeware"))
    private func SendHome(world: ref<CrimeEmpireWorld>) -> Void {
        world.DespawnTagged(n"CrimeEmpire.OnCall");
        ArrayClear(this.m_out);
        ArrayClear(this.m_greeted);
        ArrayClear(this.m_lit);
        this.m_left = 0.0;
    }

    @if(ModuleExists("Codeware"))
    public func CallOff(sys: ref<CrimeEmpireSystem>) -> Void {
        let player = sys.Player();
        if sys.IsQuiet() || !IsDefined(player) { return; }
        let world = CrimeEmpireWorld.GetInstance(player.GetGame());
        if IsDefined(world) { this.SendHome(world); }
    }

    @if(ModuleExists("Codeware"))
    public func WorldTick(world: ref<CrimeEmpireWorld>, sys: ref<CrimeEmpireSystem>, player: ref<PlayerPuppet>, dt: Float) -> Void {
        if ArraySize(this.m_out) == 0 { return; }
        let des = GameInstance.GetDynamicEntitySystem();
        let here = player.GetWorldPosition();
        let markers = sys.GetSettings().markOwnPeople;
        let guards = world.Guards();
        let near = Vector4.Distance(here, this.m_at) < CEPowerConfig.CrewRange();
        for id in this.m_out {
            if des.IsSpawned(id) {
                let npc = des.GetEntity(id) as ScriptedPuppet;
                if IsDefined(npc) && !ArrayContains(this.m_greeted, id) {
                    ArrayPush(this.m_greeted, id);
                    world.Befriend(npc, player);
                }
                near = near || world.IsUp(id, here, CEPowerConfig.CrewRange());
                // The world outlines a fight's guards itself.
                let guard = ArrayContains(guards, id);
                let lit = ArrayContains(this.m_lit, id);
                let want = markers && !guard && world.IsUp(id, here, CEWorldConfig.TagRange());
                if want && !lit {
                    world.Outline(npc, false, true);
                    ArrayPush(this.m_lit, id);
                }
                if lit && !want {
                    if !guard || !markers { world.Outline(npc, false, false); }
                    ArrayRemove(this.m_lit, id);
                }
            }
        }
        // They see a fight through before going home, unless V leaves them behind.
        this.m_left -= dt;
        if !near || (this.m_left <= 0.0 && world.Kind() == 0) {
            let left = world.Standing(this.m_out);
            this.SendHome(world);
            if left > 0 { sys.Notify("Your crew went home"); }
        }
    }

    // Three more on V's side: those already out with V first, the rest sent for.
    @if(ModuleExists("Codeware"))
    public func FightBegan(world: ref<CrimeEmpireWorld>, sys: ref<CrimeEmpireSystem>, kind: Int32, id: String, center: Vector4) -> Void {
        if kind == 5 { return; }
        let joined = 0;
        for one in this.m_out {
            if world.IsUp(one, center, CEPowerConfig.CrewJoinRange()) {
                world.AddGuard(one);
                joined += 1;
            }
        }
        if !CEPower.Has(sys, CEPowerConfig.Crew()) { return; }
        let records = CEWorldConfig.GuardRecords();
        while joined < CEPowerConfig.CrewSize() {
            world.AddGuard(world.Spawn(records[joined % ArraySize(records)], world.Around(center, joined, CEPowerConfig.CrewSize(), 4.5), center, n"CrimeEmpire.Guard"));
            joined += 1;
        }
    }

    // ---- self-test ---------------------------------------------------------------

    // V holds this many of a district's rackets.
    private func Hold(sys: ref<CrimeEmpireSystem>, district: String, count: Int32) -> Void {
        // count: 0 nothing there, 1 a foothold, 2 the district is V's, 3 locked down.
        let list = sys.GetBusinesses();
        let first = true;
        for b in list {
            if Equals(b.district, district) {
                sys.SetFact("lvl_" + b.id, count > 0 && first ? 1 : 0);
                first = false;
            }
        }
        if count > 1 { sys.TestControlOf(district, count); }
    }

    public func Tests() -> array<ref<CETest>> {
        return [
            CETest.Of("power.buy.rules", "money"),
            CETest.Of("power.police.rules", "heat"),
            CETest.Of("power.daily.rules", "money"),
            CETest.Of("power.shops.rules", "money"),
            CETest.Of("power.crew.rules", "crew"),
            CETest.Of("power.blank.rules", ""),
            CETest.Of("power.oncall.world", "fight crew")
        ];
    }

    public func SelfTest(sys: ref<CrimeEmpireSystem>, name: String) -> Void {
        let s = sys.GetSettings();
        let lookAway = s.policeLookAway;
        let discounts = s.shopDiscounts;
        s.policeLookAway = true;
        s.shopDiscounts = true;
        if Equals(name, "power.buy.rules") { this.TestBuying(sys); }
        else if Equals(name, "power.police.rules") { this.TestPolice(sys); }
        else if Equals(name, "power.daily.rules") { this.TestDaily(sys); }
        else if Equals(name, "power.shops.rules") { this.TestShops(sys); }
        else if Equals(name, "power.crew.rules") { this.TestCalling(sys); }
        else if Equals(name, "power.blank.rules") { this.CheckBlank(sys, "power"); }
        s.policeLookAway = lookAway;
        s.shopDiscounts = discounts;
    }

    // A District kingpin who controls Santo Domingo.
    private func StageKingpin(sys: ref<CrimeEmpireSystem>) -> Void {
        let thresholds = CEConfig.RankThresholds();
        sys.SetFact("stat_earned", thresholds[3]);
        this.Hold(sys, "Santo Domingo", 2);
    }

    private func TestBuying(sys: ref<CrimeEmpireSystem>) -> Void {
        let mine = "SantoDomingo ";
        let thresholds = CEConfig.RankThresholds();
        let precinct = CEPowerConfig.Precinct();
        let buy = "buy:" + IntToString(precinct);
        sys.Check(!CEPower.Has(sys, 1) && !CEPower.Has(sys, 2) && !CEPower.Has(sys, 3), "power: an empty save holds none");
        this.Hold(sys, "Santo Domingo", 2);
        sys.SetClean(1000000);
        sys.SetFact("stat_earned", thresholds[3] - 1);
        sys.Check(!Equals(this.Command(sys, buy), "") && sys.GetClean() == 1000000, "power: not for sale below District kingpin");
        sys.SetFact("stat_earned", thresholds[3]);
        this.Hold(sys, "Santo Domingo", 1);
        sys.Check(!Equals(this.Command(sys, buy), "") && sys.GetClean() == 1000000, "power: not for sale without a controlled district");
        this.Hold(sys, "Santo Domingo", 2);
        sys.SetClean(CEPowerConfig.PrecinctPrice() - 1);
        let cash = sys.GetMoney();
        sys.Check(!Equals(this.Command(sys, buy), "") && !CEPower.Has(sys, precinct) && sys.GetMoney() == cash, "power: V's own eddies don't buy it");
        sys.Check(!CEPower.BlindIn(sys, mine), "power: NCPD sees everything without it");

        sys.SetClean(CEPowerConfig.PrecinctPrice() + CEPowerConfig.PrecinctDaily());
        sys.Check(Equals(this.Command(sys, buy), "") && CEPower.Has(sys, precinct) && sys.GetClean() == CEPowerConfig.PrecinctDaily(), "power: bought, and the price came out of clean money");
        sys.Check(!Equals(this.Command(sys, buy), ""), "power: cannot buy it twice");
    }

    private func TestPolice(sys: ref<CrimeEmpireSystem>) -> Void {
        let s = sys.GetSettings();
        let mine = "SantoDomingo ";
        let other = "Northside Watson ";
        let precinct = CEPowerConfig.Precinct();
        this.StageKingpin(sys);
        sys.SetFact("power_own", CEConfig.Bit(precinct));
        sys.Check(CEPower.BlindIn(sys, mine) && !CEPower.BlindIn(sys, other) && !CEPower.BlindIn(sys, ""), "power: NCPD looks away only in a controlled district");
        sys.Check(sys.Modify("heat", "arroyo_clinic", 1000) == 10 * (100 - CEPowerConfig.PrecinctHeatCut()) && sys.Modify("heat", "kabuki_bd", 1000) == 1000, "power: less heat, only from rackets there");
        s.policeLookAway = false;
        sys.Check(!CEPower.BlindIn(sys, mine) && CEPower.Has(sys, precinct), "power: the setting switches it off, not away");
        s.policeLookAway = true;
    }

    private func TestDaily(sys: ref<CrimeEmpireSystem>) -> Void {
        let precinct = CEPowerConfig.Precinct();
        this.StageKingpin(sys);
        sys.SetFact("power_own", CEConfig.Bit(precinct));
        sys.SetClean(CEPowerConfig.PrecinctDaily());
        this.RunDay(sys, 1);
        sys.Check(sys.GetClean() == 0 && CEPower.Has(sys, precinct), "power: the daily cost is taken");
        this.RunDay(sys, 2);
        sys.Check(!CEPower.Has(sys, precinct) && sys.GetClean() == 0, "power: a day that can't be paid ends it");
    }

    private func TestShops(sys: ref<CrimeEmpireSystem>) -> Void {
        let s = sys.GetSettings();
        let mine = "SantoDomingo ";
        let other = "Northside Watson ";
        let shops = CEPowerConfig.Shops();
        this.StageKingpin(sys);
        sys.Check(CEPower.DiscountIn(sys, mine) == 0, "power: no discount without it");
        sys.SetClean(CEPowerConfig.ShopPrice());
        sys.Check(Equals(this.Command(sys, "buy:" + IntToString(shops)), "") && CEPower.DiscountIn(sys, mine) == CEPowerConfig.ShopDiscount() && CEPower.DiscountIn(sys, other) == 0, "power: 15% off in a controlled district only");
        this.Hold(sys, "Santo Domingo", 3);
        sys.Check(CEPower.DiscountIn(sys, mine) == CEPowerConfig.ShopDiscountLocked(), "power: 25% off in a locked down one");
        s.shopDiscounts = false;
        sys.Check(CEPower.DiscountIn(sys, mine) == 0, "power: the setting switches the discount off");
        s.shopDiscounts = true;
        sys.Check(Equals(this.Command(sys, "drop:" + IntToString(shops)), "") && CEPower.DiscountIn(sys, mine) == 0, "power: dropped, it stops");
    }

    private func TestCalling(sys: ref<CrimeEmpireSystem>) -> Void {
        this.StageKingpin(sys);
        // Nobody is spawned here: the system is quiet during the self-test.
        if CEPower.HasWorld() {
            sys.Check(!Equals(this.Command(sys, "call"), ""), "power: no crew to call without it");
            sys.SetClean(CEPowerConfig.CrewPrice());
            sys.Check(Equals(this.Command(sys, "buy:" + IntToString(CEPowerConfig.Crew())), "") && Equals(this.Command(sys, "call"), ""), "power: the crew comes when called");
            sys.Check(!Equals(this.Command(sys, "call"), ""), "power: once a day");
            sys.AddFact("eday", 1);
            sys.Check(Equals(this.Command(sys, "call"), ""), "power: and again the next day");
        } else {
            sys.SetClean(CEPowerConfig.CrewPrice());
            sys.Check(!Equals(this.Command(sys, "buy:" + IntToString(CEPowerConfig.Crew())), ""), "power: no crew for sale without Codeware");
        }
    }

    // ---- automated test ------------------------------------------------------------

    // The crew called at V's racket, then that racket attacked.
    @if(ModuleExists("Codeware"))
    public func AutoTest(t: ref<CrimeEmpireTest>, name: String, player: ref<PlayerPuppet>) -> Bool {
        if !Equals(name, "power.oncall.world") { return false; }
        let sys = t.Empire();
        let world = t.World();
        let racket = t.Racket();
        let size = CEPowerConfig.CrewSize();
        if t.Phase() == 0 {
            sys.TestOwn(racket);
            // A lieutenant an earlier test posted here would fight too.
            let crew = sys.GetCrew();
            for c in crew {
                sys.SetFact("crewpost_" + c.id, 0);
                sys.SetFact("crew_" + c.id, 0);   // with no post they stand at a racket all the same
            }
            sys.SetFact("power_own", CEConfig.Bit(CEPowerConfig.Crew()));
            sys.SetFact("power_call", 0);
            t.Enter(1);
            t.MoveTo(sys.GetLocation(racket));
            return true;
        }
        if t.Phase() == 1 {
            let why = sys.RunCommand(this.Owner(), "call");
            t.Expect(Equals(why, ""), "on call: the crew answers " + why);
            if StrLen(why) > 0 { this.EndTest(t, sys); } else { t.Enter(2); }
            return true;
        }
        let standing = world.TestStanding();
        let own = t.CountUp(standing);
        if t.Phase() == 2 {
            // The racket's own guards too, so they can be told apart in the fight.
            if (t.CountUp(this.m_out) < size || own < sys.StreetGuards(racket)) && t.Time() < 40.0 { return true; }
            t.Expect(t.CountUp(this.m_out) == size, "on call: " + IntToString(t.CountUp(this.m_out)) + " of " + IntToString(size) + " turned up");
            t.Enter(3);
            return true;
        }
        if t.Phase() == 3 {
            // Time to land and be told who V is.
            if t.Time() < 6.0 { return true; }
            t.Expect(t.Grounded(this.m_out), "on call: they stand on the ground");
            let friendly = true;
            for id in this.m_out {
                let npc = t.Npc(id);
                if !IsDefined(npc) || NotEquals(GameObject.GetAttitudeTowards(npc, player), EAIAttitude.AIA_Friendly) { friendly = false; }
            }
            t.Expect(friendly, "on call: they are friendly to V");
            t.Enter(4);
            t.Face(this.m_out);
            t.Shot("oncall");
            return true;
        }
        if t.Phase() == 4 {
            this.m_own = own;
            let why = sys.DebugAttack(racket, 1);
            t.Expect(Equals(why, ""), "on call: the racket is attacked " + why);
            if StrLen(why) > 0 { this.EndTest(t, sys); } else { t.Enter(5); }
            return true;
        }
        if t.Phase() == 5 {
            if world.Kind() != 1 && t.Time() < 40.0 { return true; }
            let guards = world.Guards();
            let posted = sys.GetGuards(racket);
            let theirs = Max(this.m_own, ArraySize(posted) + (sys.HasUpgrade(racket, 3) ? 2 : 0));
            t.Expect(world.Kind() == 1 && ArraySize(guards) == theirs + size, "on call: " + IntToString(ArraySize(guards)) + " guards in the fight, " + IntToString(theirs) + " of them the racket's own");
            t.Enter(6);
            return true;
        }
        // Finish it once the attackers are all in.
        let foes = world.TestEnemies();
        if world.TestSeen() >= sys.AttackerCount(racket) { t.KillDownTo(foes, 0); }
        if sys.IsUnderSiege(racket) && t.Time() < 60.0 { return true; }
        t.Expect(!sys.IsUnderSiege(racket) && sys.IsOwned(racket), "on call: the fight is won");
        this.EndTest(t, sys);
        return true;
    }

    // Without the power, so the tests after this one count only their own guards.
    @if(ModuleExists("Codeware"))
    private func EndTest(t: ref<CrimeEmpireTest>, sys: ref<CrimeEmpireSystem>) -> Void {
        sys.SetFact("power_own", 0);
        t.Next();
    }
}

// ---- the game's side -------------------------------------------------------------

// Friends at the precinct. PreventionSystem.CanPreventionReactToInput() -> Bool:
// signature and use read from the game's compiled scripts (2.51), and a compile
// probe. The handlers for damage, a witnessed crime, a fight with police and a
// stolen police car all return at once when it says no, and officers ask it
// before turning on V. It also gates the reinforcements of a chase, so while V
// is wanted it is left alone: this never calls off a chase.
@wrapMethod(PreventionSystem)
public final const func CanPreventionReactToInput() -> Bool {
    let can = wrappedMethod();
    if !can || this.IsChasingPlayer() { return can; }
    let sys = CrimeEmpireSystem.GetInstance(this.GetGame());
    if !IsDefined(sys) || !CEPower.Has(sys, CEPowerConfig.Precinct()) { return can; }
    return !CEPower.BlindIn(sys, sys.GetPlayerDistrictChain());
}

// The neighbourhood discount. MarketSystem.GetBuyPrice(vendor, item) -> Int32:
// signature and use read the same way. The vendor screen shows this number and
// Vendor.BuyItemsFromVendor charges it; selling has a function of its own.
@wrapMethod(MarketSystem)
public final static func GetBuyPrice(vendorObject: wref<GameObject>, itemID: ItemID) -> Int32 {
    let price = wrappedMethod(vendorObject, itemID);
    // V's own things are priced through here too, with V as the vendor.
    if price <= 0 || !IsDefined(vendorObject) || vendorObject.IsPlayer() { return price; }
    let sys = CrimeEmpireSystem.GetInstance(vendorObject.GetGame());
    if !IsDefined(sys) || !CEPower.Has(sys, CEPowerConfig.Shops()) { return price; }
    let off = CEPower.DiscountIn(sys, sys.GetPlayerDistrictChain());
    return off > 0 ? Max(price - price * off / 100, 1) : price;
}
