// Crime Empire: what clean money can do about the end of V's own story, and what V's
// life before Night City's top is worth in the business. Preparations are bought before
// the meeting at Embers; none of them changes a quest.
// See "Before Embers" and "Where V comes from" in docs/GUIDE.md.

module CrimeEmpire

public abstract class CEEndgameConfig {
    public static func From() -> Int32 { return 3; }     // the Relic's stage
    public static func Packs() -> Int32 { return 8; }    // of each, left for V at the tower
    public static func HeatCut() -> Int32 { return 50; } // percent, City Center
    public static func CorpoCut() -> Int32 { return 3; }      // points off laundering
    public static func NomadWage() -> Int32 { return 8; }     // percent off wages
    public static func StreetPrice() -> Int32 { return 8; }   // percent off demands and tribute
}

// Facts: end_<id> 1 once bought; end_given 1 once the tower's packs were handed over.
public abstract class CEEndgame {
    public static func Ids() -> array<String> { return ["cure", "hanako", "tower"]; }
    public static func Has(sys: ref<CrimeEmpireSystem>, id: String) -> Bool { return sys.GetFact("end_" + id) > 0; }

    public static func Name(id: String) -> String {
        if Equals(id, "cure") { return "A lead on a cure"; }
        return Equals(id, "hanako") ? "Pressure on Hanako" : "A way into Arasaka Tower";
    }

    public static func What(id: String) -> String {
        if Equals(id, "cure") { return "A biotech who left Arasaka in a hurry. Not a cure, but half as many bad days."; }
        if Equals(id, "hanako") { return "The right people downtown ask her for patience with you. Rackets in City Center draw half the heat."; }
        return "Kenji knows a loading dock, Static its cameras. Supplies wait there for you when it starts.";
    }

    public static func Cost(sys: ref<CrimeEmpireSystem>, id: String) -> Int32 {
        return sys.Price(Equals(id, "cure") ? 120000 : (Equals(id, "hanako") ? 160000 : 140000));
    }

    // "" when V can have it, money aside.
    public static func WhyNot(sys: ref<CrimeEmpireSystem>, id: String) -> String {
        if CEEndgame.Has(sys, id) { return "Done already"; }
        if CERelic.Stage(sys) < CEEndgameConfig.From() { return "Not yet"; }
        if Equals(id, "hanako") && !(sys.HasOfficial(0) && sys.HasOfficial(1)) { return "Needs two friends in office: " + CEEndgame.OfficialName(sys, 0) + " and " + CEEndgame.OfficialName(sys, 1); }
        if Equals(id, "tower") && !(sys.IsHired("kenji") && sys.IsHired("static")) { return "Needs Kenji and Static on the crew"; }
        return "";
    }

    private static func OfficialName(sys: ref<CrimeEmpireSystem>, bit: Int32) -> String {
        let list = sys.GetOfficials();
        for o in list { if o.bit == bit { return o.name; } }
        return "";
    }

    public static func IsKingpin(sys: ref<CrimeEmpireSystem>) -> Bool {
        return CEEndgame.Has(sys, "cure") && CEEndgame.Has(sys, "hanako") && CEEndgame.Has(sys, "tower") && sys.GetRank() >= 4;
    }
}

public class CEEndgameFeature extends CEFeature {
    private let m_testing: Bool;
    private let m_wait: Float;
    private let m_path: Int32;       // self-test: 1 corpo, 2 nomad, 3 streetkid

    public static func Packs() -> Int32 { return 1500; }

    public func Owner() -> Int32 { return 15; }

    public func FactKeys(sys: ref<CrimeEmpireSystem>) -> array<String> { return ["end_cure", "end_hanako", "end_tower", "end_given"]; }

    // 0 unknown, 1 corpo, 2 nomad, 3 streetkid. The self-test never asks the game.
    private func Path(sys: ref<CrimeEmpireSystem>) -> Int32 {
        if sys.IsQuiet() { return this.m_path; }
        let player = sys.Player();
        if !IsDefined(player) { return 0; }
        let data = PlayerDevelopmentSystem.GetData(player);
        if !IsDefined(data) { return 0; }
        let path = data.GetLifePath();
        if Equals(path, gamedataLifePath.Corporate) { return 1; }
        if Equals(path, gamedataLifePath.Nomad) { return 2; }
        return Equals(path, gamedataLifePath.StreetKid) ? 3 : 0;
    }

    public func Modify(sys: ref<CrimeEmpireSystem>, what: String, id: String, value: Int32) -> Int32 {
        if Equals(what, "heat") {
            let b = CEEndgame.Has(sys, "hanako") ? sys.FindBusiness(id) : null;
            return IsDefined(b) && Equals(b.district, "City Center") ? value - sys.Percent(value, CEEndgameConfig.HeatCut()) : value;
        }
        let pathOnly = Equals(what, "wash_cut") || Equals(what, "wage") || Equals(what, "demand_cost") || Equals(what, "tribute_cost");
        if !pathOnly || !sys.GetSettings().lifepathStart { return value; }
        let path = this.Path(sys);
        if path == 1 && Equals(what, "wash_cut") { return value - CEEndgameConfig.CorpoCut(); }
        if path == 2 && Equals(what, "wage") { return value - sys.Percent(value, CEEndgameConfig.NomadWage()); }
        if path == 3 && (Equals(what, "demand_cost") || Equals(what, "tribute_cost")) { return value - sys.Percent(value, CEEndgameConfig.StreetPrice()); }
        return value;
    }

    // Past the point of no return, the packs are V's.
    public func WorldTick(world: ref<CrimeEmpireWorld>, sys: ref<CrimeEmpireSystem>, player: ref<PlayerPuppet>, dt: Float) -> Void {
        this.m_wait += dt;
        if this.m_wait < 10.0 { return; }
        this.m_wait = 0.0;
        if CEEndgame.Has(sys, "tower") && sys.GetFact("end_given") == 0 && CERelic.IsPastEmbers(sys) { this.Give(sys, player); }
    }

    private func Give(sys: ref<CrimeEmpireSystem>, player: ref<PlayerPuppet>) -> Void {
        sys.SetFact("end_given", 1);
        let bag = GameInstance.GetTransactionSystem(sys.GetGameInstance());
        bag.GiveItem(player, ItemID.FromTDBID(t"Items.FirstAidWhiffV2"), CEEndgameConfig.Packs());
        bag.GiveItem(player, ItemID.FromTDBID(t"Items.BonesMcCoy70V2"), CEEndgameConfig.Packs());
        CEPhone.Send(sys, CEEndgameFeature.Packs(), 0, 0);
    }

    public static func PacksText() -> String { return "Left you a bag at the drop. MaxDocs and Bounce Backs, the good ones, no scav trash. Come back and bitch about the brand."; }

    public func Write(sys: ref<CrimeEmpireSystem>, m: ref<CEMessage>) -> Bool {
        if m.kind != CEEndgameFeature.Packs() || !CEEndgame.Has(sys, "tower") { return false; }
        m.sender = sys.IsHired("kenji") ? "crew:kenji" : "lookout";
        m.text = CEEndgameFeature.PacksText();
        return true;
    }

    public func Rows(sys: ref<CrimeEmpireSystem>, page: String) -> array<ref<CERow>> {
        let rows: array<ref<CERow>>;
        if Equals(page, "ledger") && sys.GetSettings().lifepathStart {
            let path = this.Path(sys);
            if path == 1 { ArrayPush(rows, CERow.Make("You came from a corporation", "You know how books are cooked: laundering costs " + IntToString(CEEndgameConfig.CorpoCut()) + " points less.", 0)); }
            if path == 2 { ArrayPush(rows, CERow.Make("You came from the road", "People work for family rates: wages are " + IntToString(CEEndgameConfig.NomadWage()) + "% lower.", 0)); }
            if path == 3 { ArrayPush(rows, CERow.Make("You came from these streets", "The gangs know your name: demands and tribute cost " + IntToString(CEEndgameConfig.StreetPrice()) + "% less.", 0)); }
            return rows;
        }
        if !Equals(page, "money") || CERelic.Stage(sys) < CEEndgameConfig.From() || !CEStanding.Started(sys) { return rows; }
        let ids = CEEndgame.Ids();
        for id in ids {
            let has = CEEndgame.Has(sys, id);
            let why = CEEndgame.WhyNot(sys, id);
            let row = CERow.Make(CEEndgame.Name(id) + (has ? ": arranged" : ""), CEEndgame.What(id) + (has || Equals(why, "") ? "" : " " + why + "."), has ? 1 : 0);
            if !has { row.Button("Arrange it (E$" + CEFormat.Eddies(CEEndgame.Cost(sys, id)) + " clean)", "buy:" + id, Equals(why, "") && sys.GetClean() >= CEEndgame.Cost(sys, id)); }
            ArrayPush(rows, row);
        }
        if CEEndgame.IsKingpin(sys) { ArrayPush(rows, CERow.Make("Kingpin of Night City", "Whatever happens at Embers, that is what they will call you.", 1)); }
        return rows;
    }

    public func Command(sys: ref<CrimeEmpireSystem>, command: String) -> String {
        let id = StrAfterFirst(command, ":");
        let ids = CEEndgame.Ids();
        if !StrBeginsWith(command, "buy:") || !ArrayContains(ids, id) { return "Unknown command"; }
        let why = CEEndgame.WhyNot(sys, id);
        if StrLen(why) > 0 { return why; }
        if !sys.TakeClean(CEEndgame.Cost(sys, id)) { return CrimeEmpireSystem.NeedClean(); }
        sys.SetFact("end_" + id, 1);
        sys.Notify(CEEndgame.Name(id) + ": arranged.");
        return "";
    }

    public func TestStage(sys: ref<CrimeEmpireSystem>, state: Int32) -> Void {
        for id in ["cure", "hanako", "tower"] { sys.SetFact("end_" + id, state == 2 ? 1 : 0); }
    }

    public func Tests() -> array<ref<CETest>> {
        return [
            CETest.Of("endgame.buy.rules", "story money"),
            CETest.Of("endgame.paths.rules", "money"),
            CETest.Of("endgame.blank.rules", "story"),
            CETest.Of("endgame.packs.world", "story")
        ];
    }

    public func SelfTest(sys: ref<CrimeEmpireSystem>, name: String) -> Void {
        if !StrBeginsWith(name, "endgame.") { return; }
        let s = sys.GetSettings();
        let on = s.lifepathStart;
        let mode = s.relicMode;
        s.lifepathStart = true;
        s.relicMode = CERelicMode.Full;
        if Equals(name, "endgame.buy.rules") { this.TestBuy(sys); }
        else if Equals(name, "endgame.paths.rules") { this.TestPaths(sys); }
        else if Equals(name, "endgame.blank.rules") { this.CheckBlank(sys, "endgame"); }
        this.m_path = 0;
        s.lifepathStart = on;
        s.relicMode = mode;
    }

    private func TestBuy(sys: ref<CrimeEmpireSystem>) -> Void {
        sys.SetFact("lvl_cc_databroker", 1);
        sys.SetFact("clean", 1000000);
        let rows = this.Rows(sys, "money");
        sys.Check(ArraySize(rows) == 0 && StrLen(this.Command(sys, "buy:cure")) > 0, "endgame: nothing to arrange before it gets serious");
        sys.SetFact("relic_stage", 3);
        sys.Check(Equals(this.Command(sys, "buy:cure"), "") && sys.GetClean() == 1000000 - CEEndgame.Cost(sys, "cure") && StrLen(this.Command(sys, "buy:cure")) > 0, "endgame: clean money, and once");
        sys.Check(StrLen(this.Command(sys, "buy:hanako")) > 0 && StrLen(this.Command(sys, "buy:tower")) > 0, "endgame: the others need friends in office, and the right crew");
        sys.SetFact("officials", 3);
        sys.SetFact("crew_kenji", 1);
        sys.SetFact("crew_static", 1);
        let heat = sys.Modify("heat", "cc_databroker", 1000);
        sys.Check(Equals(this.Command(sys, "buy:hanako"), "") && Equals(this.Command(sys, "buy:tower"), "") && sys.Modify("heat", "cc_databroker", 1000) == heat / 2 && sys.Modify("heat", "kabuki_bd", 1000) == 1000, "endgame: with them, V gets both, and downtown cools");
        let list = sys.GetBusinesses();
        sys.Check(!CEEndgame.IsKingpin(sys), "endgame: that alone makes no kingpin");
        for b in list { sys.SetFact("lvl_" + b.id, 3); }
        sys.SetFact("stat_earned", 100000000);
        sys.Check(sys.GetRank() < 4 || StrContains(CERelic.Report(sys), "Kingpin"), "endgame: at the top it does (rank " + IntToString(sys.GetRank()) + ")");
        sys.SetFact("clean", 0);
        sys.SetFact("end_cure", 0);
        sys.Check(StrLen(this.Command(sys, "buy:cure")) > 0, "endgame: street money won't do");
    }

    private func TestPaths(sys: ref<CrimeEmpireSystem>) -> Void {
        let c = sys.FindCrew("brick");
        let wage = sys.WageOf(c);
        let cut = sys.WashCut();
        let tribute = sys.GetTributeCost("tyger");
        this.m_path = 1;
        sys.Check(sys.WashCut() == cut - CEEndgameConfig.CorpoCut() && sys.WageOf(c) == wage, "endgame: a corpo knows the books");
        this.m_path = 2;
        sys.Check(sys.WageOf(c) == wage - wage * CEEndgameConfig.NomadWage() / 100 && sys.WashCut() == cut, "endgame: a nomad pays less in wages");
        this.m_path = 3;
        sys.Check(sys.GetTributeCost("tyger") == tribute - tribute * CEEndgameConfig.StreetPrice() / 100, "endgame: a streetkid is known to the gangs");
        sys.GetSettings().lifepathStart = false;
        sys.Check(sys.GetTributeCost("tyger") == tribute, "endgame: turned off, everybody starts the same");
        sys.GetSettings().lifepathStart = true;
    }

    @if(ModuleExists("Codeware"))
    public func AutoTest(t: ref<CrimeEmpireTest>, name: String, player: ref<PlayerPuppet>) -> Bool {
        if !Equals(name, "endgame.packs.world") { return false; }
        let sys = t.Empire();
        let bag = GameInstance.GetTransactionSystem(player.GetGame());
        let item = ItemID.FromTDBID(t"Items.FirstAidWhiffV2");
        let before = bag.GetItemQuantity(player, item);
        this.Give(sys, player);
        let got = bag.GetItemQuantity(player, item) - before;
        t.Expect(got == CEEndgameConfig.Packs(), "endgame: the bag has " + IntToString(got) + " in it");
        t.Expect(this.Path(sys) > 0, "endgame: V's lifepath is known (" + IntToString(this.Path(sys)) + ")");
        sys.SetFact("end_given", 0);
        t.Next();
        return true;
    }
}
