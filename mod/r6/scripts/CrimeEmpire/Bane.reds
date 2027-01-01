// Crime Empire: living beside CyberBane (Underworld Overhaul), which keeps its own
// score with the gangs, its own crew and its own streets. Everything here goes
// through its extension API (CyberbaneAPI, README "For mod authors") and compiles
// to nothing without it. Nothing of CyberBane's is in this mod.
//
// Its API level 6 (CyberBane 2.9.0) is asked for throughout; level 9 (3.1.1) only
// for the fights V took a side in.
//
// What is shared:
//   a fight of ours     CyberBane sends none of that gang's crews while it lasts
//   a fight of theirs   no fight of ours begins while V is in one V took a side in
//   deals               tribute, truces, alliances and what the crew does without V
//                       move CyberBane's standing too. What V does with a gun it
//                       sees for itself, so that is not told twice.
//   their grudge        a gang's posture there changes how fast its pressure grows here
//   wars                with the Shifting Wars add-on beside it, two gangs at war here are
//                       rivals over there for as long as it lasts. Its own rivalries stay.
//   streets             a district V has locked down here is held by V's rackets there
//   people              a lieutenant can run with V's crew there, and keeps the job here
//   word                the big things are filed in its History, and sent as signals

module CrimeEmpire

@if(ModuleExists("ShiftingWars"))
import ShiftingWars.*

public abstract class CEBaneConfig {
    public static func Vendetta() -> Int32 { return 150; }   // percent of the pressure a gang would gain
    public static func Hostile() -> Int32 { return 125; }
    public static func Friendly() -> Int32 { return 75; }
    public static func Allied() -> Int32 { return 50; }
    public static func Loyalty() -> Int32 { return 70; }     // of a lieutenant who joins V's crew there
    public static func TurfTicks() -> Int32 { return 15; }   // world ticks between two looks at the streets
    // CyberBane forgets its holders while a save loads, a little after our first look. So
    // the first looks come close together and then thin out: ticks 1, 2, 3, 6 and 10 (a tick
    // is about two seconds), and every TurfTicks from there.
    public static func EarlyLook(tick: Int32) -> Bool { return tick >= 1 && tick <= 3 || tick == 6 || tick == 10; }
    public static func Signed() -> Int32 { return 20; }      // an alliance, in their standing
    public static func Betrayed() -> Int32 { return 40; }
    public static func Left() -> Int32 { return 10; }
}

// The names CyberBane knows the gangs and districts by.
public abstract class CEBane {
    public static func Us() -> CName { return n"CrimeEmpire"; }

    public static func Faction(gang: String) -> CName {
        switch gang {
            case "tyger": return n"TygerClaws";
            case "valentinos": return n"Valentinos";
            case "sixth": return n"SixthStreet";
            case "animals": return n"Animals";
            case "voodoo": return n"VoodooBoys";
            case "barghest": return n"Barghest";
            case "maelstrom": return n"Maelstrom";
            case "mox": return n"Mox";
            case "scavengers": return n"Scavengers";
            case "wraiths": return n"Wraiths";
            case "aldecaldos": return n"Aldecaldos";
            case "scrappers": return n"Scrappers";
        }
        return n"";
    }

    public static func District(district: String) -> CName {
        switch district {
            case "Watson": return n"Watson";
            case "Westbrook": return n"Westbrook";
            case "Heywood": return n"Heywood";
            case "Santo Domingo": return n"SantoDomingo";
            case "Pacifica": return n"Pacifica";
            case "City Center": return n"CityCenter";
            case "Dogtown": return n"Dogtown";
            case "Badlands": return n"Badlands";
        }
        return n"";
    }

    // What a gang's posture there does to its pressure here, in percent.
    public static func Gain(posture: Int32) -> Int32 {
        switch posture {
            case 0: return CEBaneConfig.Allied();
            case 1: return CEBaneConfig.Friendly();
            case 3: return CEBaneConfig.Hostile();
            case 4: return CEBaneConfig.Vendetta();
        }
        return 100;
    }

    public static func PostureName(posture: Int32) -> String {
        switch posture {
            case 0: return "allied with you";
            case 1: return "friendly";
            case 3: return "hostile";
            case 4: return "at vendetta with you";
        }
        return "neutral";
    }

    // Installed, switched on there and wanted here.
    public static func IsOn(sys: ref<CrimeEmpireSystem>) -> Bool {
        return sys.GetSettings().baneLink && CEBane.IsThere();
    }

    @if(ModuleExists("Cyberbane.Api6"))
    public static func IsThere() -> Bool { return CyberbaneAPI.IsEnabled(); }
    @if(!ModuleExists("Cyberbane.Api6"))
    public static func IsThere() -> Bool { return false; }

    // CyberBane broke this one's nerve: they ran, or gave up. Its own flags on the person, not part
    // of its add-on API; both are there in the version that has Api8.
    @if(ModuleExists("Cyberbane.Api8"))
    public static func Broke(npc: ref<ScriptedPuppet>) -> Bool { return IsDefined(npc) && (npc.cbMoraleBroken || npc.cbSurrendered); }
    @if(!ModuleExists("Cyberbane.Api8"))
    public static func Broke(npc: ref<ScriptedPuppet>) -> Bool { return false; }

    // V is in a fight V took a side in over there, or was a moment ago.
    @if(ModuleExists("Cyberbane.Api9"))
    public static func InTheirFight(game: GameInstance) -> Bool { return CyberbaneAPI.InSidedFight(game); }
    @if(!ModuleExists("Cyberbane.Api9"))
    public static func InTheirFight(game: GameInstance) -> Bool { return false; }

    // No fight of ours begins now.
    public static func Holds(sys: ref<CrimeEmpireSystem>) -> Bool {
        return CEBane.IsOn(sys) && CEBane.InTheirFight(sys.GetGameInstance());
    }

    // 0 allied, 1 friendly, 2 neutral, 3 hostile, 4 vendetta.
    @if(ModuleExists("Cyberbane.Api6"))
    public static func Posture(game: GameInstance, faction: CName) -> Int32 {
        return IsNameValid(faction) && CyberbaneAPI.FactionOn(faction) ? CyberbaneAPI.PostureOf(game, faction) : 2;
    }
    @if(!ModuleExists("Cyberbane.Api6"))
    public static func Posture(game: GameInstance, faction: CName) -> Int32 { return 2; }

    @if(ModuleExists("Cyberbane.Api6"))
    public static func Claim(game: GameInstance, faction: CName) -> Bool { return CyberbaneAPI.ClaimFaction(game, faction); }
    @if(!ModuleExists("Cyberbane.Api6"))
    public static func Claim(game: GameInstance, faction: CName) -> Bool { return false; }

    @if(ModuleExists("Cyberbane.Api6"))
    public static func Release(game: GameInstance, faction: CName) -> Void { CyberbaneAPI.ReleaseFaction(game, faction); }
    @if(!ModuleExists("Cyberbane.Api6"))
    public static func Release(game: GameInstance, faction: CName) -> Void {}

    // Their standing moves, with a line in the History; delta 0 is the line alone.
    @if(ModuleExists("Cyberbane.Api6"))
    public static func Tell(game: GameInstance, faction: CName, delta: Int32, key: CName) -> Void {
        if !IsNameValid(faction) { return; }
        if delta == 0 { CyberbaneAPI.FileHistoryFor(game, faction, key); }
        else { CyberbaneAPI.AdjustStanding(game, faction, Cast<Float>(delta), key); }
    }
    @if(!ModuleExists("Cyberbane.Api6"))
    public static func Tell(game: GameInstance, faction: CName, delta: Int32, key: CName) -> Void {}

    // For whoever else listens there: "CrimeEmpire/<event>", as docs/DEVELOPMENT.md lists them.
    @if(ModuleExists("Cyberbane.Api6"))
    public static func Signal(game: GameInstance, event: String, faction: CName, value: Int32) -> Void {
        CyberbaneAPI.Emit(game, StringToName("CrimeEmpire/" + event), faction, value);
    }
    @if(!ModuleExists("Cyberbane.Api6"))
    public static func Signal(game: GameInstance, event: String, faction: CName, value: Int32) -> Void {}

    // Once a session: we listen, and V's rackets can hold a street.
    @if(ModuleExists("Cyberbane.Api6"))
    public static func Start(game: GameInstance) -> Void {
        CyberbaneAPI.RegisterListener(game, new CEBaneListener());
        if !CyberbaneAPI.FactionRegistered(CEBane.Us()) {
            CyberbaneAPI.RegisterFaction(CyberbaneAPI.MakeFactionProfile(CEBane.Us(), "CrimeEmpire-Name", false, true));
        }
        // Not a gang to have a standing with: it is V.
        CyberbaneAPI.SetFactionListed(game, CEBane.Us(), false);
    }
    @if(!ModuleExists("Cyberbane.Api6"))
    public static func Start(game: GameInstance) -> Void {}

    // Shifting Wars, an add-on of ours for CyberBane: two gangs are rivals over there while
    // they are at war here. True when that changed something.
    @if(ModuleExists("ShiftingWars"))
    public static func Feud(a: CName, b: CName, on: Bool) -> Bool {
        return on ? ShiftingWarsAPI.Declare(a, b) : ShiftingWarsAPI.End(a, b);
    }
    @if(!ModuleExists("ShiftingWars"))
    public static func Feud(a: CName, b: CName, on: Bool) -> Bool { return false; }

    @if(ModuleExists("ShiftingWars"))
    public static func CanFeud() -> Bool { return ShiftingWarsAPI.IsReady(); }
    @if(!ModuleExists("ShiftingWars"))
    public static func CanFeud() -> Bool { return false; }

    @if(ModuleExists("Cyberbane.Api6"))
    public static func Hold(game: GameInstance, district: CName) -> Bool {
        return CyberbaneAPI.SetDistrictHolder(game, district, CEBane.Us(), n"CrimeEmpire-Holder");
    }
    @if(!ModuleExists("Cyberbane.Api6"))
    public static func Hold(game: GameInstance, district: CName) -> Bool { return false; }

    // Who holds a district over there, as its Streets page has it.
    @if(ModuleExists("Cyberbane.Api6"))
    public static func Holder(game: GameInstance, district: CName) -> CName { return CyberbaneAPI.TurfHolder(game, district); }
    @if(!ModuleExists("Cyberbane.Api6"))
    public static func Holder(game: GameInstance, district: CName) -> CName { return n""; }

    @if(ModuleExists("Cyberbane.Api6"))
    public static func LetGo(game: GameInstance, district: CName) -> Void { CyberbaneAPI.ClearDistrictHolder(game, district); }
    @if(!ModuleExists("Cyberbane.Api6"))
    public static func LetGo(game: GameInstance, district: CName) -> Void {}

    // Why somebody cannot join V's crew there now; "" when they can.
    @if(ModuleExists("Cyberbane.Api6"))
    public static func JoinBlocked(game: GameInstance, record: TweakDBID) -> String {
        return CyberbaneAPI.CrewOn() ? CyberbaneAPI.CrewJoinBlocked(game, record) : "Your crew is switched off in CyberBane";
    }
    @if(!ModuleExists("Cyberbane.Api6"))
    public static func JoinBlocked(game: GameInstance, record: TweakDBID) -> String { return "CyberBane is not installed"; }

    // Their number in that crew, or 0.
    @if(ModuleExists("Cyberbane.Api6"))
    public static func Join(game: GameInstance, record: TweakDBID, look: CName, name: String) -> Int32 {
        return CyberbaneAPI.JoinCrew(game, record, look, name, CEBane.Us(), CEBaneConfig.Loyalty());
    }
    @if(!ModuleExists("Cyberbane.Api6"))
    public static func Join(game: GameInstance, record: TweakDBID, look: CName, name: String) -> Int32 { return 0; }

    @if(ModuleExists("Cyberbane.Api6"))
    public static func Members(game: GameInstance) -> array<Int32> { return CyberbaneAPI.CrewMemberIds(game); }
    @if(!ModuleExists("Cyberbane.Api6"))
    public static func Members(game: GameInstance) -> array<Int32> { let none: array<Int32>; return none; }
}

// What CyberBane tells us, on its own tick.
@if(ModuleExists("Cyberbane.Api6"))
public class CEBaneListener extends CBListener {
    public func OnSignal(game: GameInstance, name: CName, faction: CName, value: Int32) -> Void {
        let sys = CrimeEmpireSystem.GetInstance(game);
        if !IsDefined(sys) || !CEBane.IsOn(sys) { return; }
        CEBaneFeature.Signalled(sys, NameToString(name), faction, value);
    }
}

public class CEBaneFeature extends CEFeature {
    private let m_started: Bool;
    private let m_claimed: CName;       // the gang whose crews CyberBane holds back for our fight
    private let m_held: array<CName>;   // districts we named V's rackets the holder of, this session
    private let m_ticks: Int32;
    private let m_refused: Bool;        // said once in the log, not every look
    private let m_feudsEnded: Bool;     // with the link off, the wars we declared were taken back

    public func Owner() -> Int32 { return 18; }

    // bane_in_<crew>: their number in V's crew over there, 0 when they are not in it.
    public func FactKeys(sys: ref<CrimeEmpireSystem>) -> array<String> {
        let keys: array<String>;
        let crew = sys.GetCrew();
        for c in crew { ArrayPush(keys, "bane_in_" + c.id); }
        return keys;
    }

    // The standing a thing of ours is worth over there, and the line it gets in the History.
    // 0 with a key: the line alone. No key: nothing to say.
    private static func Worth(sys: ref<CrimeEmpireSystem>, event: String, amount: Int32, out key: CName) -> Int32 {
        switch event {
            case "tribute": key = n"CrimeEmpire-Tribute"; return CEStandingConfig.Tribute();
            case "demand_paid": key = n"CrimeEmpire-Paid"; return CEStandingConfig.DemandPaid();
            case "bought_back": key = n"CrimeEmpire-Bought"; return CEStandingConfig.BoughtBack();
            case "blood_money": key = n"CrimeEmpire-Blood"; return CEStandingConfig.BloodMoney();
            case "war_backed": key = n"CrimeEmpire-Backed"; return CEStandingConfig.Backed();
            case "truce_broken": key = n"CrimeEmpire-Broke"; return -CEStandingConfig.BrokeTruce();
            case "truce":
            case "boss_truce":
                key = amount > 0 ? n"CrimeEmpire-Truce" : n"CrimeEmpire-NoTruce";
                return amount > 0 ? CEStandingConfig.TruceMade() : -CEStandingConfig.RefusedTruce();
            // The crew did it: nobody over there saw V.
            case "strike": key = n"CrimeEmpire-Strike"; return amount > 0 ? -CEStandingConfig.Struck() : -CEStandingConfig.StruckFailed();
            case "stash_hit":
                if amount > 0 { return 0; }
                key = n"CrimeEmpire-Stash";
                return -CEStandingConfig.StashByCrew();
            case "ally_signed": key = n"CrimeEmpire-Allied"; return CEBaneConfig.Signed();
            case "ally_left": key = n"CrimeEmpire-AllyLeft"; return -CEBaneConfig.Left();
            case "ally_betrayed": key = n"CrimeEmpire-AllyBetrayed"; return -CEBaneConfig.Betrayed();
            // V was there with a gun, and CyberBane counted the bodies itself.
            case "lost": key = n"CrimeEmpire-Lost"; return 0;
            case "retaken": key = n"CrimeEmpire-Retaken"; return 0;
            case "defended": if amount > 0 { key = n"CrimeEmpire-Defended"; } return 0;
            case "broken": key = n"CrimeEmpire-Broken"; return 0;
            case "war_start": key = n"CrimeEmpire-WarBegan"; return 0;
            case "war_end": key = n"CrimeEmpire-WarWon"; return 0;
        }
        return 0;
    }

    // The gang an event is about: its id is a gang's or a racket's.
    private static func GangOf(sys: ref<CrimeEmpireSystem>, id: String) -> String {
        if IsDefined(sys.FindGang(id)) { return id; }
        return IsDefined(sys.FindBusiness(id)) ? sys.GangAt(id) : "";
    }

    public func Heard(sys: ref<CrimeEmpireSystem>, event: String, id: String, amount: Int32) -> Void {
        if sys.IsQuiet() || !CEBane.IsOn(sys) { return; }
        let faction = CEBane.Faction(CEBaneFeature.GangOf(sys, id));
        if !IsNameValid(faction) { return; }
        let game = sys.GetGameInstance();
        let key: CName;
        let delta = CEBaneFeature.Worth(sys, event, amount, key);
        if IsNameValid(key) { CEBane.Tell(game, faction, delta, key); }
        CEBane.Signal(game, event, faction, amount);
    }

    public func Modify(sys: ref<CrimeEmpireSystem>, what: String, id: String, value: Int32) -> Int32 {
        if !Equals(what, "pressure_gain") || value <= 0 || sys.IsQuiet() || !CEBane.IsOn(sys) { return value; }
        return value * CEBane.Gain(CEBane.Posture(sys.GetGameInstance(), CEBane.Faction(id))) / 100;
    }

    public func WorldTick(world: ref<CrimeEmpireWorld>, sys: ref<CrimeEmpireSystem>, player: ref<PlayerPuppet>, dt: Float) -> Void {
        let game = sys.GetGameInstance();
        if !CEBane.IsOn(sys) {
            // Switched off in the middle of a session: what we asked of it is given back.
            if this.m_started { this.GiveBack(game); }
            // The wars declared over there outlive a load, and this feature does not.
            if !this.m_feudsEnded {
                this.m_feudsEnded = true;
                this.Feuds(sys, false);
            }
            return;
        }
        if !this.m_started {
            this.m_started = true;
            this.m_ticks = 0;
            CEBane.Start(game);
            sys.Debug("bane: working with CyberBane");
        }
        let often = this.m_ticks % CEBaneConfig.TurfTicks() == 0;
        if often || CEBaneConfig.EarlyLook(this.m_ticks) {
            this.Streets(sys, game);
            this.Feuds(sys, true);
        }
        if often { this.Roll(sys, game); }
        this.m_ticks += 1;
    }

    private func GiveBack(game: GameInstance) -> Void {
        if IsNameValid(this.m_claimed) { CEBane.Release(game, this.m_claimed); }
        this.m_claimed = n"";
        for district in this.m_held { CEBane.LetGo(game, district); }
        ArrayClear(this.m_held);
        this.m_started = false;
    }

    // Gangs at war here are rivals over there while it lasts, and no longer: asked for every
    // pair of neighbours at each look, so it follows whatever save is loaded. Their own
    // rivalries are not ours to end, and the add-on keeps them.
    private func Feuds(sys: ref<CrimeEmpireSystem>, on: Bool) -> Void {
        if !CEBane.CanFeud() { return; }
        for pair in CETerritory.Borders() {
            let a = StrBeforeFirst(pair, ":");
            let b = StrAfterFirst(pair, ":");
            let want = on && sys.WarBetween(a, b) >= 0;
            if CEBane.Feud(CEBane.Faction(a), CEBane.Faction(b), want) {
                sys.Debug("bane: " + a + " and " + b + (want ? " are at war over there too" : " are no longer at war over there"));
            }
        }
        if on { this.m_feudsEnded = false; }
    }

    // A district where every racket is V's is held by V's rackets over there too, and nobody
    // there can take it. One racket lost here and it is open again.
    private func Streets(sys: ref<CrimeEmpireSystem>, game: GameInstance) -> Void {
        let districts = sys.GetDistricts();
        for name in districts {
            let district = CEBane.District(name);
            if IsNameValid(district) {
                let had = ArrayContains(this.m_held, district);
                // Asked of CyberBane each time, not remembered: it forgets every holder when a
                // save is loaded, and this feature lives on through the load.
                let ours = Equals(CEBane.Holder(game, district), CEBane.Us());
                if sys.GetControl(name) == 3 {
                    if !ours {
                        if CEBane.Hold(game, district) {
                            if !had { ArrayPush(this.m_held, district); }
                            sys.Debug("bane: " + name + " is held by V's rackets over there");
                        } else if !this.m_refused {
                            this.m_refused = true;
                            sys.Debug("bane: CyberBane would not name V's rackets the holder of " + name);
                        }
                    }
                } else if had {
                    CEBane.LetGo(game, district);
                    ArrayRemove(this.m_held, district);
                    sys.Debug("bane: " + name + " is open over there again");
                }
            }
        }
    }

    // Somebody who left that crew without a word to us (a Start over there, a trade): no longer counted in it.
    private func Roll(sys: ref<CrimeEmpireSystem>, game: GameInstance) -> Void {
        let members = CEBane.Members(game);
        let crew = sys.GetCrew();
        for c in crew {
            let member = sys.GetFact("bane_in_" + c.id);
            if member > 0 && !ArrayContains(members, member) { sys.SetFact("bane_in_" + c.id, 0); }
        }
    }

    // While we fight a gang at one of V's places, CyberBane sends none of that gang's crews at V.
    public func FightBegan(world: ref<CrimeEmpireWorld>, sys: ref<CrimeEmpireSystem>, kind: Int32, id: String, center: Vector4) -> Void {
        if !CEBane.IsOn(sys) { return; }
        let game = sys.GetGameInstance();
        // The story's lieutenant may be at a racket on another gang's turf. A street fight goes by the turf.
        let faction = CEBane.Faction(kind == 5 ? sys.GangAt(id) : world.Gang());
        if IsNameValid(this.m_claimed) && NotEquals(this.m_claimed, faction) { CEBane.Release(game, this.m_claimed); }
        this.m_claimed = IsNameValid(faction) && CEBane.Claim(game, faction) ? faction : n"";
    }

    public func FightEnded(world: ref<CrimeEmpireWorld>, sys: ref<CrimeEmpireSystem>, kind: Int32, id: String, won: Bool) -> Void {
        if IsNameValid(this.m_claimed) { CEBane.Release(sys.GetGameInstance(), this.m_claimed); }
        this.m_claimed = n"";
    }

    // From CyberBane's own tick, never inside the day loop.
    public static func Signalled(sys: ref<CrimeEmpireSystem>, name: String, faction: CName, value: Int32) -> Void {
        if Equals(name, "Cyberbane/CrewFell") || Equals(name, "Cyberbane/CrewLeft") {
            let crew = sys.GetCrew();
            for c in crew {
                if value > 0 && sys.GetFact("bane_in_" + c.id) == value {
                    sys.SetFact("bane_in_" + c.id, 0);
                    sys.Notify(Equals(name, "Cyberbane/CrewFell")
                        ? c.name + " went down with your street crew. They are back at their desk, and done with that crew."
                        : c.name + " is out of your street crew, and still on your payroll.");
                }
            }
        } else if Equals(name, "Cyberbane/Vendetta") {
            let gangs = sys.GetGangs();
            for g in gangs {
                if Equals(CEBane.Faction(g.id), faction) && !sys.IsBroken(g.id) {
                    sys.Notify("The " + g.name + " have sworn a vendetta. Expect them at your rackets sooner.");
                }
            }
        }
    }

    public func Rows(sys: ref<CrimeEmpireSystem>, page: String) -> array<ref<CERow>> {
        let rows: array<ref<CERow>>;
        if !CEBane.IsOn(sys) { return rows; }
        let game = sys.GetGameInstance();
        if Equals(page, "turf") {
            let gangs = sys.GetGangs();
            for g in gangs {
                let posture = CEBane.Posture(game, CEBane.Faction(g.id));
                let gain = CEBane.Gain(posture);
                if gain != 100 && !sys.IsBroken(g.id) {
                    ArrayPush(rows, CERow.Make("On the street the " + g.name + " are " + CEBane.PostureName(posture),
                        "From CyberBane. Their pressure on your rackets grows " + IntToString(Abs(gain - 100)) + "% " + (gain > 100 ? "faster." : "slower."), gain > 100 ? 2 : 1));
                }
            }
            for name in sys.GetDistricts() {
                if sys.GetControl(name) == 3 && IsNameValid(CEBane.District(name)) {
                    ArrayPush(rows, CERow.Make(name + " is yours on the street too", "CyberBane names your rackets as its holder, and no gang's war there can take it while you own every racket.", 1));
                }
            }
        } else if Equals(page, "crew") {
            let crew = sys.GetCrew();
            let i = 0;
            while i < ArraySize(crew) {
                let c = crew[i];
                if sys.IsHired(c.id) {
                    if sys.GetFact("bane_in_" + c.id) > 0 {
                        ArrayPush(rows, CERow.Make(c.name + " runs with your street crew", "In CyberBane. They keep their work here.", 1));
                    } else {
                        let why = CEBane.JoinBlocked(game, TDBID.Create(CECrewConfig.Record(i)));
                        ArrayPush(rows, CERow.Make(c.name + " can run with your street crew",
                            StrLen(why) > 0 ? "Not now: " + why + "." : "In CyberBane: they fight beside you there, and keep their work here. If they fall there, they are only out of that crew.", 0)
                            .Button("Send them", "bane_join:" + c.id, StrLen(why) == 0));
                    }
                }
                i += 1;
            }
        }
        return rows;
    }

    // Testing: how things stand between the two, after one more look at the streets.
    private func Report(sys: ref<CrimeEmpireSystem>) -> String {
        let game = sys.GetGameInstance();
        let out = "there " + (CEBane.IsThere() ? "yes" : "no") + ", link " + (sys.GetSettings().baneLink ? "on" : "off")
            + ", started " + (this.m_started ? "yes" : "no") + ", ticks " + IntToString(this.m_ticks)
            + ", shifting wars " + (CEBane.CanFeud() ? "yes" : "no") + ", wars here " + IntToString(sys.WarCount());
        if CEBane.IsOn(sys) && this.m_started { this.Streets(sys, game); }
        let districts = sys.GetDistricts();
        for name in districts {
            let district = CEBane.District(name);
            out += " | " + name + ": control " + IntToString(sys.GetControl(name)) + ", as " + NameToString(district)
                + ", ours " + (ArrayContains(this.m_held, district) ? "yes" : "no") + ", holder " + NameToString(CEBane.Holder(game, district));
        }
        return out;
    }

    public func Command(sys: ref<CrimeEmpireSystem>, command: String) -> String {
        if Equals(command, "bane_report") { return this.Report(sys); }
        if StrBeginsWith(command, "bane_anger:") {
            // For a playtest: what shooting twenty of them would do to their standing over there.
            if !CEBane.IsOn(sys) { return "CyberBane is not running"; }
            let gang = sys.FindGang(StrAfterFirst(command, ":"));
            if !IsDefined(gang) { return "No such gang. Try tyger, valentinos, sixth, animals, voodoo or barghest"; }
            let faction = CEBane.Faction(gang.id);
            CEBane.Tell(sys.GetGameInstance(), faction, -25, n"CrimeEmpire-Strike");
            return gang.name + ": standing down 25, posture " + IntToString(CEBane.Posture(sys.GetGameInstance(), faction)) + " (3 is hostile, 4 vendetta). Run it again for more.";
        }
        if !StrBeginsWith(command, "bane_join:") { return "Unknown command"; }
        if !CEBane.IsOn(sys) { return "CyberBane is not running"; }
        let id = StrAfterFirst(command, ":");
        let crew = sys.GetCrew();
        let i = 0;
        while i < ArraySize(crew) {
            let c = crew[i];
            if Equals(c.id, id) {
                if !sys.IsHired(id) { return "They do not work for you"; }
                if sys.GetFact("bane_in_" + id) > 0 { return "They are in that crew already"; }
                let game = sys.GetGameInstance();
                let record = TDBID.Create(CECrewConfig.Record(i));
                let why = CEBane.JoinBlocked(game, record);
                if StrLen(why) > 0 { return why; }
                let member = CEBane.Join(game, record, CECrewConfig.Look(i), c.name);
                if member <= 0 { return "CyberBane would not take them"; }
                sys.SetFact("bane_in_" + id, member);
                sys.Notify(c.name + " runs with your street crew now.");
                return "";
            }
            i += 1;
        }
        return "Nobody by that name";
    }

    public func Tests() -> array<ref<CETest>> {
        return [CETest.Of("bane.names.rules", "cyberbane other mods")];
    }

    public func SelfTest(sys: ref<CrimeEmpireSystem>, name: String) -> Void {
        if !Equals(name, "bane.names.rules") { return; }
        let named = true;
        let gangs = sys.GetGangs();
        for g in gangs { if !IsNameValid(CEBane.Faction(g.id)) { named = false; } }
        sys.Check(named && !IsNameValid(CEBane.Faction("corpo")), "bane: every gang has its name over there, and nobody else");
        let placed = true;
        for district in sys.GetDistricts() { if !IsNameValid(CEBane.District(district)) { placed = false; } }
        sys.Check(placed, "bane: and every district");
        sys.Check(CEBane.Gain(4) > CEBane.Gain(3) && CEBane.Gain(3) > 100 && CEBane.Gain(2) == 100 && CEBane.Gain(1) < 100 && CEBane.Gain(0) < CEBane.Gain(1),
            "bane: the angrier a gang is on the street, the faster its pressure grows");
        // The self-test is quiet: whatever CyberBane thinks, the plain rules are checked.
        sys.Check(this.Modify(sys, "pressure_gain", "tyger", 8) == 8 && this.Modify(sys, "income", "tyger", 8) == 8, "bane: and nothing else changes");
        let key: CName;
        sys.Check(CEBaneFeature.Worth(sys, "tribute", 1, key) > 0 && IsNameValid(key), "bane: tribute is told as goodwill");
        key = n"";
        sys.Check(CEBaneFeature.Worth(sys, "stash_hit", 1, key) == 0 && !IsNameValid(key), "bane: what V did in person is not told twice");
        key = n"";
        sys.Check(CEBaneFeature.Worth(sys, "ally_betrayed", 0, key) < 0 && StrContains(NameToString(key), "-"), "bane: a betrayal is told, with a line for the History");
        this.CheckBlank(sys, "bane");
    }
}
