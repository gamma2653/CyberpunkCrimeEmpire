// Crime Empire: the rules. One ScriptableSystem owns all game logic; the browser
// site, the CET overlay and the standing terminal only call into it.
//
// State lives in quest facts (crimeempire_*), which are written into the save,
// so each playthrough has its own empire. Time is counted in "empire days"
// (fact eday), advanced once per in-game day, so crew trips, closures, offers
// and the jobs board work the same when days are simulated from the console.

module CrimeEmpire

import CrimeEmpire.Events.*
import CrimeEmpire.Fights.*
import CrimeEmpire.Rackets.*
import CrimeEmpire.Api.*

public class CEBusiness extends IScriptable {
    public let id: String;
    public let name: String;
    public let district: String;
    public let gang: String;
    public let cost: Int32;       // the table's number; what V pays is sys.PriceOf(b)
    public let income: Int32;     // likewise: sys.IncomeFor(b, level)
    public let grow: Float;       // what the table's prices are multiplied by for this racket (CEScale)
    public let earn: Float;       // and its takings, and what it pays by the day
    public let heat: Int32;
    public let cred: Int32;
    public let zone: String;      // district record name the game reports, e.g. "Kabuki"
    public let hackRetake: Bool;  // won back with a hack under fire instead of clearing it out

    public static func Make(id: String, name: String, district: String, gang: String, cost: Int32, income: Int32, heat: Int32, cred: Int32, zone: String, hackRetake: Bool) -> ref<CEBusiness> {
        let b = new CEBusiness();
        b.id = id;
        b.name = name;
        b.district = district;
        b.gang = gang;
        b.cost = cost;
        b.income = income;
        b.heat = heat;
        b.cred = cred;
        b.zone = zone;
        b.hackRetake = hackRetake;
        b.grow = CEScale.Of(cost);
        b.earn = CEScale.Earns(cost);
        return b;
    }
}

public class CEGang extends IScriptable {
    public let id: String;
    public let name: String;
    public let strength: Int32;   // base attack strength in a takeover

    public static func Make(id: String, name: String, strength: Int32) -> ref<CEGang> {
        let g = new CEGang();
        g.id = id;
        g.name = name;
        g.strength = strength;
        return g;
    }
}

// Something to buy: for one racket (stored as a bit in upg_<racket>) or for the
// whole empire (a bit in hq).
public class CEUpgrade extends IScriptable {
    public let bit: Int32;
    public let name: String;
    public let desc: String;
    public let price: Int32;
    public let defense: Int32;
    public let upkeep: Int32;

    public static func Make(bit: Int32, name: String, desc: String, price: Int32, defense: Int32, upkeep: Int32) -> ref<CEUpgrade> {
        let u = new CEUpgrade();
        u.bit = bit;
        u.name = name;
        u.desc = desc;
        u.price = price;
        u.defense = defense;
        u.upkeep = upkeep;
        return u;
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
    public let district: String; // where it happens
    public let turf: String;     // the gang on whose turf that is
    public let payout: Int32;
    public let heat: Int32;  // heat change on success (negative cools)
    public let risk: Int32;  // base failure chance, percent
    public let days: Int32;
}

// An offer in the Endersité inbox: accept (often for a price) or decline.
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
    // Every racket is at a place where the game itself puts that gang's people (docs/GANG-GROUND.md).
    // Append only: crew posts and inbox demands store the index. The table of 0.2 had 24; five of
    // those stood on ground their gang is not on, and the first 24 here keep their places in the list
    // with another racket in each of those five (Renamed, below).
    public static func Businesses() -> array<ref<CEBusiness>> {
        let list: array<ref<CEBusiness>>;
        ArrayPush(list, CEBusiness.Make("kabuki_bd", "Kabuki BD den", "Watson", "tyger", 12000, 700, 3, 5, "Kabuki", false));
        ArrayPush(list, CEBusiness.Make("heywood_chop", "Heywood chop shop", "Heywood", "valentinos", 25000, 1400, 5, 10, "Glen", false));
        ArrayPush(list, CEBusiness.Make("jpt_pachinko", "Japantown pachinko parlour", "Westbrook", "tyger", 40000, 2000, 4, 15, "JapanTown", false));
        ArrayPush(list, CEBusiness.Make("arroyo_clinic", "Arroyo back-alley clinic", "Santo Domingo", "sixth", 55000, 2700, 5, 20, "Arroyo", true));
        ArrayPush(list, CEBusiness.Make("pacifica_arms", "Pacifica arms cache", "Pacifica", "animals", 80000, 3800, 8, 30, "Coastview", false));
        ArrayPush(list, CEBusiness.Make("cvi_relay", "Coastview net relay", "Pacifica", "voodoo", 92000, 4250, 6, 34, "Coastview", true));
        ArrayPush(list, CEBusiness.Make("dogtown_market", "Dogtown black market", "Dogtown", "barghest", 150000, 6500, 9, 45, "Dogtown", true));
        ArrayPush(list, CEBusiness.Make("lc_clinic", "Little China chrome clinic", "Watson", "tyger", 18000, 950, 4, 8, "LittleChina", false));
        ArrayPush(list, CEBusiness.Make("nid_foundry", "Northside chrome foundry", "Watson", "maelstrom", 22000, 1150, 5, 10, "Northside", false));
        ArrayPush(list, CEBusiness.Make("glen_garage", "Glen lowrider garage", "Heywood", "valentinos", 28000, 1500, 4, 12, "Glen", false));
        ArrayPush(list, CEBusiness.Make("wells_cards", "Wellsprings card room", "Heywood", "valentinos", 32000, 1700, 5, 14, "Wellsprings", false));
        ArrayPush(list, CEBusiness.Make("jpt_karaoke", "Japantown karaoke lounge", "Westbrook", "tyger", 45000, 2200, 4, 18, "JapanTown", false));
        ArrayPush(list, CEBusiness.Make("nok_casino", "North Oak private casino", "Westbrook", "tyger", 70000, 3300, 5, 26, "NorthOaks", false));
        ArrayPush(list, CEBusiness.Make("arroyo_scrap", "Arroyo scrapyard", "Santo Domingo", "sixth", 48000, 2350, 4, 18, "Arroyo", false));
        ArrayPush(list, CEBusiness.Make("rancho_guns", "Rancho Coronado gun table", "Santo Domingo", "sixth", 62000, 3000, 6, 24, "RanchoCoronado", false));
        ArrayPush(list, CEBusiness.Make("wells_gym", "Wellsprings fight gym", "Heywood", "animals", 34000, 1800, 5, 15, "Wellsprings", false));
        ArrayPush(list, CEBusiness.Make("westwind_lab", "West Wind stim lab", "Pacifica", "voodoo", 95000, 4300, 8, 34, "WestWindEstate", false));
        ArrayPush(list, CEBusiness.Make("downtown_club", "Downtown members' club", "City Center", "animals", 110000, 5000, 6, 38, "Downtown", false));
        ArrayPush(list, CEBusiness.Make("dtn_loans", "Downtown loan book", "City Center", "tyger", 115000, 5100, 5, 39, "Downtown", false));
        ArrayPush(list, CEBusiness.Make("dogtown_salvage", "Dogtown airdrop salvage", "Dogtown", "scrappers", 140000, 6200, 8, 44, "Dogtown", false));
        ArrayPush(list, CEBusiness.Make("dogtown_arena", "Dogtown fight arena", "Dogtown", "barghest", 160000, 6900, 9, 48, "Dogtown", false));
        ArrayPush(list, CEBusiness.Make("bad_toll", "Badlands highway toll", "Badlands", "wraiths", 36000, 1800, 6, 13, "Badlands", false));
        ArrayPush(list, CEBusiness.Make("bad_run", "Border smuggling run", "Badlands", "aldecaldos", 50000, 2450, 5, 19, "Badlands", false));
        ArrayPush(list, CEBusiness.Make("bad_wrecks", "Badlands wreck yard", "Badlands", "wraiths", 58000, 2800, 6, 22, "Badlands", false));
        // Added with the table of real places.
        ArrayPush(list, CEBusiness.Make("nid_clinic", "Northside chop clinic", "Watson", "maelstrom", 26000, 1350, 6, 11, "Northside", false));
        ArrayPush(list, CEBusiness.Make("nid_press", "Northside scrap press", "Watson", "maelstrom", 30000, 1550, 5, 12, "Northside", false));
        ArrayPush(list, CEBusiness.Make("kab_coop", "Kabuki joytoy co-op", "Watson", "mox", 16000, 850, 3, 7, "Kabuki", false));
        ArrayPush(list, CEBusiness.Make("nid_harvest", "Northside harvest den", "Watson", "scavengers", 20000, 1050, 6, 9, "Northside", false));
        ArrayPush(list, CEBusiness.Make("lc_mahjong", "Little China mahjong house", "Watson", "tyger", 24000, 1250, 4, 11, "LittleChina", false));
        ArrayPush(list, CEBusiness.Make("rey_bookie", "Vista del Rey bookmaker", "Heywood", "valentinos", 26000, 1400, 4, 11, "VistaDelRey", false));
        ArrayPush(list, CEBusiness.Make("rey_bodyshop", "Vista del Rey body shop", "Heywood", "valentinos", 30000, 1600, 5, 13, "VistaDelRey", false));
        ArrayPush(list, CEBusiness.Make("rancho_still", "Rancho Coronado still", "Santo Domingo", "sixth", 52000, 2550, 5, 20, "RanchoCoronado", false));
        ArrayPush(list, CEBusiness.Make("cvi_freezer", "Coastview cold storage", "Pacifica", "scavengers", 82000, 3900, 8, 31, "Coastview", false));
        ArrayPush(list, CEBusiness.Make("cvi_harvest", "Coastview harvest den", "Pacifica", "scavengers", 88000, 4100, 8, 33, "Coastview", false));
        ArrayPush(list, CEBusiness.Make("wwd_strip", "West Wind strip-out crew", "Pacifica", "scavengers", 90000, 4200, 7, 33, "WestWindEstate", false));
        ArrayPush(list, CEBusiness.Make("dogtown_parts", "Dogtown parts freezer", "Dogtown", "scavengers", 145000, 6350, 8, 45, "Dogtown", false));
        ArrayPush(list, CEBusiness.Make("dogtown_breakers", "Dogtown breakers' yard", "Dogtown", "scrappers", 150000, 6500, 8, 46, "Dogtown", false));
        ArrayPush(list, CEBusiness.Make("bad_camp", "Badlands raider camp", "Badlands", "wraiths", 44000, 2150, 6, 17, "Badlands", false));
        ArrayPush(list, CEBusiness.Make("cpz_drop", "Corpo Plaza chrome drop", "City Center", "maelstrom", 125000, 5400, 6, 41, "CorpoPlaza", false));
        return list;
    }

    // Rackets of 0.2 that are gone, each with the one that has its place in the list: what V had
    // at the first is carried over to the second when an older save is loaded.
    public static func Renamed() -> array<String> {
        return ["cc_databroker", "cvi_relay", "waterfront_skim", "nid_foundry", "charter_escort", "nok_casino", "coast_pit", "wells_gym", "corpo_skim", "dtn_loans"];
    }

    // Where a gang lives when none of its rackets is in the game.
    public static func HomeOf(gang: String) -> String {
        if Equals(gang, "scrappers") { return "Dogtown"; }
        if Equals(gang, "wraiths") || Equals(gang, "aldecaldos") { return "Badlands"; }
        return "Watson";
    }

    public static func Gangs() -> array<ref<CEGang>> {
        let list: array<ref<CEGang>>;
        ArrayPush(list, CEGang.Make("tyger", "Tyger Claws", 30));
        ArrayPush(list, CEGang.Make("valentinos", "Valentinos", 30));
        ArrayPush(list, CEGang.Make("sixth", "6th Street", 35));
        ArrayPush(list, CEGang.Make("animals", "Animals", 45));
        ArrayPush(list, CEGang.Make("voodoo", "Voodoo Boys", 40));
        ArrayPush(list, CEGang.Make("barghest", "Barghest", 55));
        // Append only: wars and texts store the index.
        ArrayPush(list, CEGang.Make("maelstrom", "Maelstrom", 40));
        ArrayPush(list, CEGang.Make("mox", "Mox", 25));
        ArrayPush(list, CEGang.Make("scavengers", "Scavengers", 30));
        ArrayPush(list, CEGang.Make("wraiths", "Wraiths", 40));
        ArrayPush(list, CEGang.Make("aldecaldos", "Aldecaldos", 45));
        ArrayPush(list, CEGang.Make("scrappers", "Scrappers", 35));
        return list;
    }

    // Per-racket upgrades. Bits 0-5 are security, which a gang tears out when it takes the place.
    public static func RacketUpgrades() -> array<ref<CEUpgrade>> {
        let list: array<ref<CEUpgrade>>;
        ArrayPush(list, CEUpgrade.Make(0, "Security cameras", "Defense +10. Gangs need 5 more pressure before they make demands here.", 3000, 10, 0));
        ArrayPush(list, CEUpgrade.Make(1, "Reinforced doors", "Defense +15.", 6000, 15, 0));
        ArrayPush(list, CEUpgrade.Make(2, "Lookouts", "Defense +5. A day's extra warning before an attack.", 4000, 5, 0));
        ArrayPush(list, CEUpgrade.Make(3, "Hired guns", "Defense +20, and two more guards fight beside you. Paid by the day.", 8000, 20, 250));
        ArrayPush(list, CEUpgrade.Make(4, "Auto-turret", "Defense +25. Paid by the day.", 15000, 25, 100));
        ArrayPush(list, CEUpgrade.Make(5, "Back-room vault", "Gang hits and NCPD raids here take half as much.", 7000, 0, 0));
        ArrayPush(list, CEUpgrade.Make(6, "Laundering front", "This racket draws 40% less heat.", 10000, 0, 0));
        ArrayPush(list, CEUpgrade.Make(7, "Better stock", "Income +15%.", 3800, 0, 0));
        ArrayPush(list, CEUpgrade.Make(8, "Neon and a fresh fit-out", "Income +10%. It looks like yours now.", 2000, 0, 0));
        ArrayPush(list, CEUpgrade.Make(9, "Bolt-hole", "Closures here end a day sooner.", 6000, 0, 0));
        return list;
    }

    public static func EmpireUpgrades() -> array<ref<CEUpgrade>> {
        let list: array<ref<CEUpgrade>>;
        ArrayPush(list, CEUpgrade.Make(0, "Safehouse", "NCPD raids seize half as much.", 20000, 0, 0));
        ArrayPush(list, CEUpgrade.Make(1, "Police scanner", "Raids are 30% less likely.", 25000, 0, 0));
        ArrayPush(list, CEUpgrade.Make(2, "Armory", "Every guard +10 defense. Strike-backs +10% odds.", 30000, 10, 0));
        ArrayPush(list, CEUpgrade.Make(3, "Ripperdoc on call", "Injured crew are back a day sooner.", 20000, 0, 0));
        ArrayPush(list, CEUpgrade.Make(4, "Getaway fleet", "Shipment and car jobs pay 25% more.", 35000, 0, 0));
        ArrayPush(list, CEUpgrade.Make(5, "Netrunner den", "Heat falls 1 a day faster. Hack retakes need a shorter upload.", 40000, 0, 0));
        ArrayPush(list, CEUpgrade.Make(6, "War chest", "Paying off a gang's demand costs 30% less.", 15000, 0, 0));
        ArrayPush(list, CEUpgrade.Make(7, "Informants", "A day's extra warning before every attack.", 18000, 0, 0));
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

    // Lifetime earnings needed for each rank, in the table's numbers; sys.RankAt() is what it takes.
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

    public static func UpgradeCostFactor() -> Float { return 0.45; }

    public static func HeatMax() -> Int32 { return 100; }
    public static func HeatDecayPerDay() -> Float { return 4.0; }
    public static func HeatCollectBump() -> Int32 { return 2; }
    public static func RaidThreshold() -> Int32 { return 40; }
    public static func RaidBase() -> Int32 { return 30; }
    public static func RaidMaxChance() -> Float { return 0.3; }
    public static func RaidHeatDrop() -> Int32 { return 25; }
    public static func RaidSeizeShare() -> Float { return 0.25; }

    public static func BribeBase() -> Int32 { return 2000; }
    public static func BribePerHeat() -> Int32 { return 100; }
    public static func BribeHeatDrop() -> Int32 { return 25; }

    // Gangs: pressure builds while you run rackets on their turf.
    public static func PressureMax() -> Int32 { return 100; }
    public static func PressurePerLevel() -> Int32 { return 3; }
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
    public static func MyJobDays() -> Int32 { return 2; }

    public static func WashDays() -> Int32 { return 2; }
    public static func WashMin() -> Int32 { return 2000; }
    public static func WashCut() -> Int32 { return 25; }
    public static func WashCutMin() -> Int32 { return 10; }
    public static func WashCap() -> Int32 { return 40000; }
    public static func WashCapPerFront() -> Int32 { return 30000; }
    public static func OfficialUnpaidHeat() -> Int32 { return 15; }
    public static func BaseCost() -> Int32 { return 75000; }

    // price is the first envelope, upkeep the daily one; both in clean money.
    public static func Officials() -> array<ref<CEUpgrade>> {
        let list: array<ref<CEUpgrade>>;
        ArrayPush(list, CEUpgrade.Make(0, "Desk sergeant", "Files go missing: heat falls 3 a day faster.", 10000, 0, 1500));
        ArrayPush(list, CEUpgrade.Make(1, "Judge", "Warrants come back narrow: raids seize half as much.", 25000, 0, 2500));
        ArrayPush(list, CEUpgrade.Make(2, "Councilwoman", "Raids are 40% less likely, and districts you control earn 5% more.", 60000, 0, 5000));
        return list;
    }

    public static func BaseStep(step: Int32) -> String {
        switch step {
            case 1: return "The back office. Every racket earns 5% more, and the place has 15 more defense and two more people outside.";
            case 2: return "The clubhouse. Another 5% and 15 defense. Steady pay alone brings the crew's loyalty to 80.";
            case 3: return "The top floor. Another 5% and 15 defense. Raids seize half as much, everywhere.";
        }
        return "";
    }

    // Crew loyalty, 0 to 100.
    public static func LoyaltyStart() -> Int32 { return 50; }
    public static func LoyaltyPaidCap() -> Int32 { return 60; }    // steady pay alone gets them this far
    public static func LoyaltyUnpaid() -> Int32 { return 30; }
    public static func LoyaltyWalk() -> Int32 { return 20; }       // unpaid and at or below this, they leave
    public static func LoyaltyRestless() -> Int32 { return 30; }   // below this they skim, and may sell V out
    public static func LoyaltyLoyal() -> Int32 { return 80; }
    public static func LoyaltyWin() -> Int32 { return 4; }
    public static func LoyaltyHurt() -> Int32 { return 8; }
    public static func LoyaltyBonus() -> Int32 { return 15; }
    public static func BonusWages() -> Int32 { return 5; }         // a bonus costs this many days' pay
    public static func SkimShare() -> Float { return 0.05; }
    public static func BetrayChance() -> Float { return 0.10; }
    public static func LoyalSkill() -> Int32 { return 10; }
    public static func DeadWitnessHeat() -> Int32 { return 20; }
    public static func FailedJobHeat() -> Int32 { return 5; }

    public static func OfferSlots() -> Int32 { return 3; }
    public static func OfferKinds() -> Int32 { return 8; }
    public static func OfferLifetime() -> Int32 { return 3; }
    // Offer kinds from here up are a gang's demand about one racket (kind - base = its index).
    public static func DemandKindBase() -> Int32 { return 20; }

    // Takeovers.
    public static func TakeoverThreshold() -> Int32 { return 75; }
    public static func CrewThreshold() -> Int32 { return 65; }   // from here a gang sends a crew, not a few hotheads
    public static func DemandDays() -> Int32 { return 2; }       // from demand to attack
    public static func SiegeDays() -> Int32 { return 1; }        // to show up once they attack
    public static func DemandBase() -> Int32 { return 2500; }
    public static func DemandPerPressure() -> Int32 { return 100; }
    public static func DemandPaidDrop() -> Int32 { return 50; }
    public static func DefenseBase() -> Int32 { return 10; }
    public static func DefensePerLevel() -> Int32 { return 10; }
    public static func GuardMuscleBonus() -> Int32 { return 20; }
    public static func WeakDays() -> Int32 { return 3; }
    public static func WeakDefense() -> Int32 { return 25; }
    public static func WeakThresholdDrop() -> Int32 { return 15; }
    public static func HeldPressurePerDay() -> Int32 { return 5; }
    public static func HeldAttackBonus() -> Int32 { return 10; }
    public static func HoldDropOnDefend() -> Int32 { return 30; }
    public static func HoldDropInPerson() -> Int32 { return 50; }
    public static func RetakePressureDrop() -> Int32 { return 40; }
    // Wearing a holding gang down: kills needed = base + strength/2 + per other racket they hold.
    public static func WearBase() -> Int32 { return 30; }
    public static func WearPerHeld() -> Int32 { return 10; }
    public static func WearDecayPerDay() -> Int32 { return 3; }
    public static func StrikeRisk() -> Int32 { return 40; }
    public static func StrikePressureDrop() -> Int32 { return 40; }
    public static func StrikeHeat() -> Int32 { return 12; }
    public static func FreezeHeat() -> Int32 { return 80; }
    public static func SecurityMask() -> Int32 { return 63; }   // racket upgrade bits 0-5

    // 2 to the power n, for upgrade bits (n < 31).
    public static func Bit(n: Int32) -> Int32 {
        let v = 1;
        let i = 0;
        while i < n {
            v *= 2;
            i += 1;
        }
        return v;
    }
}

// What the tables' numbers grow into. The tables hold street-corner numbers, tuned against
// each other (tools/simulate.py). A racket's own price and takings grow with what it is
// worth; what the whole outfit pays and is paid (wages, bribes, jobs) grows with the outfit.
// See "Money" in docs/GUIDE.md.
public abstract class CEScale {
    public static func First() -> Float { return 3.75; }        // the cheapest racket: 12,000 in the table, E$45,000 to buy
    public static func FirstCost() -> Float { return 12000.0; }
    public static func Steepness() -> Float { return 1.85; }    // the dearest, 160,000 in the table, comes to E$72,000,000
    public static func EarnFirst() -> Float { return 8.5; }     // takings grow further than prices: a racket pays for itself in 8 to 10 days
    public static func Earning() -> Float { return 1.85; }      // and what the outfit pays by the day grows with its takings      // takings grow faster than prices: a dearer racket pays for itself sooner
    public static func PocketWorth() -> Float { return 2.5; }   // V's cut: each eddie taken is worth this over the outfit's scale in V's pocket
    public static func Cap() -> Int32 { return 2000000000; }    // the most one fact is given to hold; the bankroll and lifetime earnings go past it (GetBig)

    // Each rank's threshold is multiplied by its own number: 0, E$25,000, E$1,000,000, E$60,000,000, E$1,000,000,000.
    public static func Ranks() -> array<Float> {
        return [1.0, 1.0, 10.0, 200.0, 1333.34];
    }

    public static func Of(cost: Int32) -> Float {
        return CEScale.First() * PowF(Cast<Float>(cost) / CEScale.FirstCost(), CEScale.Steepness());
    }

    public static func Earns(cost: Int32) -> Float {
        return CEScale.EarnFirst() * PowF(Cast<Float>(cost) / CEScale.FirstCost(), CEScale.Earning());
    }

    // A whole number out of a fraction that may be too big for one.
    public static func Whole(value: Float) -> Int32 {
        return value >= Cast<Float>(CEScale.Cap()) ? CEScale.Cap() : Cast<Int32>(value);
    }

    // Two figures and then zeroes: 16,875,000 -> 17,000,000. Under 100 as it is.
    public static func Round(value: Float) -> Int32 {
        if value >= Cast<Float>(CEScale.Cap()) { return CEScale.Cap(); }
        let unit = 1;
        let rest = value;
        while rest >= 100.0 {
            rest /= 10.0;
            unit *= 10;
        }
        return FloorF(rest + 0.5) * unit;   // RoundF goes down from 16.875
    }

    public static func Grow(base: Int32, scale: Float) -> Int32 {
        return CEScale.Round(Cast<Float>(base) * scale);
    }

    // a + b, and no further than Cap().
    public static func Sum(a: Int32, b: Int32) -> Int32 {
        if b > 0 && a > CEScale.Cap() - b { return CEScale.Cap(); }
        return a + b;
    }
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

    // The same for a number too big for an Int32: 12345678901 -> "12,345,678,901"
    public static func Big(n: Int64) -> String {
        let unit = Cast<Int64>(1000000000);
        if n < unit { return CEFormat.Eddies(Cast<Int32>(n)); }
        let high = n / unit;
        let low = Cast<Int32>(n - high * unit);
        let rest = CEFormat.Eddies(low + 1000000000);       // "1,ddd,ddd,ddd": the 1 keeps the zeroes
        return CEFormat.Eddies(Cast<Int32>(high)) + StrMid(rest, 1, StrLen(rest) - 1);
    }

    public static func Days(n: Int32) -> String {
        return n == 1 ? "1 day" : IntToString(n) + " days";
    }
}

// Self-test only: another mod, listening.
public class CETestListener extends CrimeEmpireListener {
    public let taken: Int32;
    public let lost: Int32;
    public let last: String;
    public let gang: String;
    public let leaves: wref<CrimeEmpireSystem>;   // set: it stops listening at the first racket taken
    public func OnRacketTaken(racket: String) -> Void {
        this.taken += 1;
        this.last = racket;
        if IsDefined(this.leaves) { this.leaves.RemoveListener(this); }
    }
    public func OnRacketLost(racket: String, gang: String) -> Void { this.lost += 1; this.last = racket; this.gang = gang; }
}

public class CrimeEmpireSystem extends ScriptableSystem {
    private let m_businesses: array<ref<CEBusiness>>;   // every racket there is
    private let m_inPlay: array<ref<CEBusiness>>;       // those switched on in the settings
    private let m_inPlayKey: String;
    private let m_gangs: array<ref<CEGang>>;
    private let m_crew: array<ref<CECrew>>;
    private let m_settings: ref<CESettings>;
    private let m_log: array<String>;
    private let m_lastMessage: String;
    private let m_quiet: Bool;
    private let m_debug: array<String>;
    private let m_spots: array<ref<CESpot>>;   // fast-travel points, once read
    private let m_spotCount: Int32;
    private let m_placesAt: Int32;      // m_spotCount when FindPlaces last ran
    private let m_spotTicks: Int32;
    private let m_racketUpgrades: array<ref<CEUpgrade>>;
    private let m_empireUpgrades: array<ref<CEUpgrade>>;
    // Self-test only: 0 rolls dice, 1 makes every roll fail, 2 makes every roll succeed.
    private let m_forceRoll: Int32;
    private let m_testElse: Bool;   // self-test only: as if somebody else than V were played
    private let m_testFight: String;   // self-test only: the racket V is defending in person
    private let m_features: array<ref<CEFeature>>;
    private let m_featuresReady: Bool;
    // Other mods that asked to be told (ForMods/Events.reds), and what they were last told of.
    private let m_listeners: array<ref<CrimeEmpireListener>>;
    private let m_toldTo: array<ref<CrimeEmpireListener>>;   // those who were there at the last look
    private let m_toldReady: Bool;
    private let m_toldFight: Bool;
    private let m_toldGang: String;
    private let m_toldWhere: String;
    private let m_toldRackets: array<String>;   // the rackets there were at the last look, by id
    private let m_toldStates: array<Int32>;   // for each of those: 0 not V's, 1 V's and running, 2 held by a gang

    // True with the given chance (0..1), unless the self-test forces the outcome.
    public func Roll(chance: Float) -> Bool {
        if this.m_forceRoll > 0 { return this.m_forceRoll == 2; }
        return RandF() < chance;
    }

    // For what comes at V unasked: when it would happen while somebody else is played, it doesn't.
    public func Happens(chance: Float) -> Bool {
        return this.Roll(chance) && !this.IsSomebodyElse();
    }

    public static func GetInstance(game: GameInstance) -> ref<CrimeEmpireSystem> {
        return GameInstance.GetScriptableSystemsContainer(game).Get(n"CrimeEmpire.CrimeEmpireSystem") as CrimeEmpireSystem;
    }

    private func OnAttach() -> Void {
        this.GetSettings();
    }

    // ---- other mods that listen (ForMods/Events.reds) -----------------------

    public func AddListener(listener: ref<CrimeEmpireListener>) -> Void {
        if !ArrayContains(this.m_listeners, listener) { ArrayPush(this.m_listeners, listener); }
    }

    public func RemoveListener(listener: ref<CrimeEmpireListener>) -> Void {
        ArrayRemove(this.m_listeners, listener);
        ArrayRemove(this.m_toldTo, listener);
    }

    private func ToldState(id: String) -> Int32 {
        if this.IsHeld(id) { return 2; }
        return this.IsOwned(id) ? 1 : 0;
    }

    // By id, because a racket's place in the list moves when another leaves it or comes into it.
    private func NoteRackets(rackets: array<ref<CEBusiness>>) -> Void {
        ArrayClear(this.m_toldRackets);
        ArrayClear(this.m_toldStates);
        for b in rackets {
            ArrayPush(this.m_toldRackets, b.id);
            ArrayPush(this.m_toldStates, this.ToldState(b.id));
        }
    }

    // Looks at what has changed since the last look and tells them. The first look after somebody
    // starts listening only takes note: nobody is told of what was already so. One of them may stop
    // listening while being told, and then hears nothing more, so each is looked up before each call.
    public func TellListeners() -> Void {
        if ArraySize(this.m_listeners) == 0 {
            ArrayClear(this.m_toldTo);
            this.m_toldReady = false;
            return;
        }
        // Whoever came since the last look is told from the next one on, also when others listen already.
        let listeners = this.m_toldTo;
        this.m_toldTo = this.m_listeners;
        let rackets = this.GetBusinesses();
        let world = CrimeEmpireWorld.GetInstance(this.GetGameInstance());
        let fight = IsDefined(world) && world.Kind() != 0;
        if !this.m_toldReady {
            this.NoteRackets(rackets);
            this.m_toldFight = fight;
            this.m_toldGang = fight ? CrimeEmpireFights.Gang(this.GetGameInstance()) : "";
            this.m_toldWhere = fight ? CrimeEmpireFights.Racket(this.GetGameInstance()) : "";
            this.m_toldReady = true;
            return;
        }
        if !Equals(fight, this.m_toldFight) {
            if fight {
                this.m_toldGang = CrimeEmpireFights.Gang(this.GetGameInstance());
                this.m_toldWhere = CrimeEmpireFights.Racket(this.GetGameInstance());
                for l in listeners {
                    if ArrayContains(this.m_listeners, l) { l.OnFightStarted(this.m_toldGang, this.m_toldWhere); }
                }
            } else {
                for l in listeners {
                    if ArrayContains(this.m_listeners, l) { l.OnFightEnded(this.m_toldGang, this.m_toldWhere); }
                }
            }
            this.m_toldFight = fight;
        }
        // A racket that was not in the list at the last look is only noted.
        let knownRackets = this.m_toldRackets;
        let knownStates = this.m_toldStates;
        this.NoteRackets(rackets);
        let states = this.m_toldStates;
        let i = 0;
        for b in rackets {
            let now = states[i];
            let known = ArrayFindFirst(knownRackets, b.id);
            if known >= 0 && now != knownStates[known] {
                if now == 1 {
                    for l in listeners {
                        if ArrayContains(this.m_listeners, l) { l.OnRacketTaken(b.id); }
                    }
                }
                if now == 2 {
                    for l in listeners {
                        if ArrayContains(this.m_listeners, l) { l.OnRacketLost(b.id, this.GangAt(b.id)); }
                    }
                }
            }
            i += 1;
        }
    }

    private func OnDetach() -> Void {
        // Whoever listened did so for this save.
        ArrayClear(this.m_listeners);
        ArrayClear(this.m_toldTo);
        this.m_toldReady = false;
        CECalls.Feature(this).Leave(this);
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

    public func Player() -> ref<PlayerPuppet> {
        return GetPlayer(this.GetGameInstance());
    }

    public func InSession() -> Bool {
        return IsDefined(this.Player());
    }

    // Somebody else than V is being played, as in Johnny's flashbacks. The empire goes on, but nothing of it is shown.
    public func IsSomebodyElse() -> Bool {
        let player = this.Player();
        return this.m_testElse || (IsDefined(player) && player.IsReplacer());
    }

    public func GetFact(key: String) -> Int32 {
        return GameInstance.GetQuestsSystem(this.GetGameInstance()).GetFactStr(CEConfig.FactPrefix() + key);
    }

    public func SetFact(key: String, value: Int32) -> Void {
        GameInstance.GetQuestsSystem(this.GetGameInstance()).SetFactStr(CEConfig.FactPrefix() + key, value);
    }

    public func AddFact(key: String, delta: Int32) -> Void {
        this.SetFact(key, CEScale.Sum(this.GetFact(key), delta));
    }

    // A number with no ceiling worth the name: a fact holds 2,147,483,647 at most, so the big
    // counters (the bankroll, lifetime earnings) are kept in two, "<key>" below a billion and
    // "<key>_hi" in billions. A fact written before this, or by SetFact, reads the same.
    public func GetBig(key: String) -> Int64 {
        return Cast<Int64>(this.GetFact(key)) + Cast<Int64>(this.GetFact(key + "_hi")) * Cast<Int64>(1000000000);
    }

    public func SetBig(key: String, value: Int64) -> Void {
        let unit = Cast<Int64>(1000000000);
        if value < Cast<Int64>(0) { value = Cast<Int64>(0); }
        let high = value / unit;
        this.SetFact(key + "_hi", Cast<Int32>(high));
        this.SetFact(key, Cast<Int32>(value - high * unit));
    }

    public func AddBig(key: String, delta: Int32) -> Void {
        this.SetBig(key, this.GetBig(key) + Cast<Int64>(delta));
    }

    // For the code that compares it with a price: none of those comes near Cap().
    public static func Small(value: Int64) -> Int32 {
        return value >= Cast<Int64>(CEScale.Cap()) ? CEScale.Cap() : Cast<Int32>(value);
    }

    private func GameDay() -> Int32 {
        let ts = GameInstance.GetTimeSystem(this.GetGameInstance()).GetGameTimeStamp();
        return FloorF(ts / CEConfig.SecondsPerDay());
    }

    // ---- money ---------------------------------------------------------------

    // The outfit's street money is the bankroll: what the rackets and the jobs bring in lands
    // there, and what the outfit buys comes out of it. V's pocket is the game's own eddies.
    // Money goes from the pocket to the bankroll whenever V pays for something the bankroll
    // cannot cover; it comes the other way only as V's cut (Cut.reds).

    public func GetPocket() -> Int32 {
        let player = this.Player();
        if !IsDefined(player) { return 0; }
        return GameInstance.GetTransactionSystem(this.GetGameInstance()).GetItemQuantity(player, MarketSystem.Money());
    }

    public func GivePocket(amount: Int32) -> Bool {
        if amount <= 0 { return true; }
        return GameInstance.GetTransactionSystem(this.GetGameInstance()).GiveItem(this.Player(), MarketSystem.Money(), amount);
    }

    public func TakePocket(amount: Int32) -> Bool {
        if amount <= 0 { return true; }
        if this.GetPocket() < amount { return false; }
        return GameInstance.GetTransactionSystem(this.GetGameInstance()).RemoveItem(this.Player(), MarketSystem.Money(), amount);
    }

    public func GetBankBig() -> Int64 { return this.GetBig("bank"); }
    public func GetBank() -> Int32 { return CrimeEmpireSystem.Small(this.GetBankBig()); }
    public func GetEarnedBig() -> Int64 { return this.GetBig("stat_earned"); }
    public func BankText() -> String { return CEFormat.Big(this.GetBankBig()); }
    public func EarnedText() -> String { return CEFormat.Big(this.GetEarnedBig()); }

    // What V can put on the table: the bankroll and V's own pocket.
    public func GetMoney() -> Int32 { return CEScale.Sum(this.GetBank(), this.GetPocket()); }

    // Into the bankroll.
    public func GiveMoney(amount: Int32) -> Bool {
        if amount > 0 { this.AddBig("bank", amount); }
        return true;
    }

    // Something V chose to pay for: out of the bankroll, and what that cannot cover out of V's pocket.
    public func TakeMoney(amount: Int32) -> Bool {
        if amount <= 0 { return true; }
        let bank = this.GetBank();
        if bank >= amount {
            this.AddBig("bank", -amount);
            return true;
        }
        if !this.TakePocket(amount - bank) { return false; }
        this.SetBig("bank", Cast<Int64>(0));
        this.Notify("E$" + CEFormat.Eddies(amount - bank) + " of it out of your own pocket");
        return true;
    }

    // What the outfit owes without V deciding it (wages, upkeep): never V's pocket.
    public func TakeBank(amount: Int32) -> Bool {
        if amount <= 0 { return true; }
        if this.GetBank() < amount { return false; }
        this.AddBig("bank", -amount);
        return true;
    }

    // Money comes in and is split on the way: the outfit's part to the bankroll, V's `cut`
    // percent set aside on the ledger. Returns what was set aside.
    public func BankWithCut(amount: Int32, cut: Int32) -> Int32 {
        if amount <= 0 { return 0; }
        let taken = this.Percent(amount, Clamp(cut, 0, 100));
        let pocket = this.WalkOut(taken);
        this.GiveMoney(amount - taken);
        this.AddBig("due", pocket);         // on the ledger, until it is paid out (Cut.reds)
        this.AddFact("stat_cut", pocket);
        return pocket;
    }

    // V's cut of everything that came in since it was last paid out.
    public func GetDue() -> Int32 { return CrimeEmpireSystem.Small(this.GetBig("due")); }
    public func DueText() -> String { return CEFormat.Big(this.GetBig("due")); }

    // The day of V's cut (Cut.reds): what waits on the ledger reaches the pocket.
    public func PayOut() -> Void {
        let due = this.GetDue();
        if due <= 0 { return; }
        this.GivePocket(due);
        this.AddBig("due", -due);
        this.Notify("Your cut is paid out: E$" + CEFormat.Eddies(due) + " to your pocket");
    }

    // What an eddie taken out of the outfit is worth in V's pocket: less, the bigger the outfit.
    public func WalkOut(amount: Int32) -> Int32 {
        if this.IsFlat() { return amount; }
        return Min(amount, Cast<Int32>(Cast<Float>(amount) * CEScale.PocketWorth() / this.EmpireScale()));
    }

    // ---- what the tables' numbers grow into (CEScale) ----------------------------

    // The self-test plays with the tables' own numbers.
    public func IsFlat() -> Bool { return this.GetFact("flat") > 0; }

    public func ScaleOf(b: ref<CEBusiness>) -> Float { return this.IsFlat() ? 1.0 : b.grow; }

    // The outfit's: what V's rackets take in against what the table says. With none, the first racket's.
    public func EmpireScale() -> Float { return this.ScaleWhere(""); }

    // The same over V's rackets on one gang's turf; the outfit's when there are none.
    public func TurfScale(gang: String) -> Float { return this.ScaleWhere(gang); }

    private func ScaleWhere(gang: String) -> Float {
        if this.IsFlat() { return 1.0; }
        let table = 0.0;
        let grown = 0.0;
        for b in this.GetBusinesses() {
            if this.GetLevel(b.id) > 0 && (StrLen(gang) == 0 || Equals(b.gang, gang)) {
                table += Cast<Float>(b.income);
                grown += Cast<Float>(b.income) * b.earn;
            }
        }
        if table > 0.0 { return grown / table; }
        return StrLen(gang) == 0 ? CEScale.EarnFirst() : this.ScaleWhere("");
    }

    // A number from a table, at the outfit's size, at one racket's, or at V's rackets' on a gang's turf.
    public func Grow(base: Int32) -> Int32 { return this.IsFlat() ? base : CEScale.Grow(base, this.EmpireScale()); }
    public func GrowAt(b: ref<CEBusiness>, base: Int32) -> Int32 { return this.IsFlat() ? base : CEScale.Grow(base, b.grow); }
    public func EarnAt(b: ref<CEBusiness>, base: Int32) -> Int32 { return this.IsFlat() ? base : CEScale.Grow(base, b.earn); }
    public func GrowOn(gang: String, base: Int32) -> Int32 { return this.IsFlat() ? base : CEScale.Grow(base, this.TurfScale(gang)); }

    // Lifetime earnings a rank takes.
    public func RankAt(rank: Int32) -> Int32 {
        let thresholds = CEConfig.RankThresholds();
        let grow = CEScale.Ranks();
        if rank < 0 || rank >= ArraySize(thresholds) { return -1; }
        return this.IsFlat() ? thresholds[rank] : CEScale.Grow(thresholds[rank], grow[rank]);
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
        if IsDefined(player) && this.GetSettings().notices && !this.IsSomebodyElse() {
            player.SetWarningMessage(message);
        }
    }

    // A failed action: shown on the page, not logged.
    public func Fail(reason: String) -> String {
        if !this.m_quiet {
            this.m_lastMessage = reason;
        }
        return reason;
    }

    // ---- settings scaling --------------------------------------------------

    public func Percent(value: Int32, percent: Int32) -> Int32 {
        if percent == 100 { return value; }
        return CEScale.Whole(Cast<Float>(value) * Cast<Float>(percent) / 100.0);
    }

    // A price from a table. Never hand these an amount that has grown already: that one takes Priced().
    public func Price(base: Int32) -> Int32 { return this.Priced(this.Grow(base)); }
    public func PriceAt(b: ref<CEBusiness>, base: Int32) -> Int32 { return this.Priced(this.GrowAt(b, base)); }
    public func PriceOn(gang: String, base: Int32) -> Int32 { return this.Priced(this.GrowOn(gang, base)); }
    public func Priced(amount: Int32) -> Int32 { return this.Percent(amount, this.GetSettings().pricePercent); }
    public func Waged(amount: Int32) -> Int32 { return this.Percent(amount, this.GetSettings().wagePercent); }
    public func WageOf(c: ref<CECrew>) -> Int32 { return this.Modify("wage", c.id, this.Waged(this.Grow(c.wage))); }
    public func HireCost(c: ref<CECrew>) -> Int32 { return this.Price(c.hire); }
    public func HeatScale() -> Float { return Cast<Float>(this.GetSettings().heatPercent) / 100.0; }

    // ---- features (Features.reds) -------------------------------------------

    // Each feature lives in its own file and plugs in here. Ordered by Owner().
    public func Features() -> array<ref<CEFeature>> {
        if !this.m_featuresReady {
            this.m_featuresReady = true;
            // One line per feature slice: ArrayPush(this.m_features, new CE...Feature()); order does not matter.
            ArrayPush(this.m_features, new CEPhoneFeature());
            ArrayPush(this.m_features, new CEPowerFeature());
            ArrayPush(this.m_features, new CECrewFeature());
            ArrayPush(this.m_features, new CEBossFeature());
            ArrayPush(this.m_features, new CETroubleFeature());
            ArrayPush(this.m_features, new CESiteFeature());
            ArrayPush(this.m_features, new CEStandingFeature());
            ArrayPush(this.m_features, new CEGroundFeature());
            ArrayPush(this.m_features, new CETiesFeature());
            ArrayPush(this.m_features, new CEFixersFeature());
            ArrayPush(this.m_features, new CERelicFeature());
            ArrayPush(this.m_features, new CEErrandsFeature());
            ArrayPush(this.m_features, new CEFriendsFeature());
            ArrayPush(this.m_features, new CECutFeature());
            ArrayPush(this.m_features, new CEEndgameFeature());
            ArrayPush(this.m_features, new CEJournalFeature());
            ArrayPush(this.m_features, new CEDialogueFeature());
            ArrayPush(this.m_features, new CECallsFeature());
            ArrayPush(this.m_features, new CEBaneFeature());
            this.SortFeatures();
        }
        return this.m_features;
    }

    private func SortFeatures() -> Void {
        let left = this.m_features;
        let sorted: array<ref<CEFeature>>;
        while ArraySize(left) > 0 {
            let first = 0;
            let i = 1;
            while i < ArraySize(left) {
                if left[i].Owner() < left[first].Owner() { first = i; }
                i += 1;
            }
            ArrayPush(sorted, left[first]);
            ArrayErase(left, first);
        }
        this.m_features = sorted;
    }

    // Null when that feature is not there.
    public func FindFeature(owner: Int32) -> ref<CEFeature> {
        let features = this.Features();
        for f in features {
            if f.Owner() == owner { return f; }
        }
        return null;
    }

    // Tells every feature that something happened. Also during the self-test.
    public func Emit(event: String, id: String, amount: Int32) -> Void {
        let features = this.Features();
        for f in features { f.Heard(this, event, id, amount); }
    }

    // Lets every feature change a number.
    public func Modify(what: String, id: String, value: Int32) -> Int32 {
        let features = this.Features();
        for f in features { value = f.Modify(this, what, id, value); }
        return value;
    }

    // The same for a fraction, handed over in hundredths. Left exactly as it was
    // unless a feature changes it, so rounding alone never moves a number.
    private func ModifyFraction(what: String, id: String, value: Float) -> Float {
        let before = RoundF(value * 100.0);
        let after = this.Modify(what, id, before);
        return after == before ? value : Cast<Float>(after) / 100.0;
    }

    // Every feature's rows for a page, for the site, the overlay and the terminal.
    public func GetRows(page: String) -> array<ref<CERow>> {
        let out: array<ref<CERow>>;
        let features = this.Features();
        for f in features {
            let rows = f.Rows(this, page);
            for row in rows {
                if IsDefined(row) {
                    row.owner = f.Owner();
                    ArrayPush(out, row);
                }
            }
        }
        return out;
    }

    // What needs V now, from every feature.
    public func GetAlerts() -> array<String> {
        let out: array<String>;
        let features = this.Features();
        for f in features {
            let alerts = f.Alerts(this);
            for alert in alerts { ArrayPush(out, alert); }
        }
        return out;
    }

    // A row's button was pressed. Returns "" or why not.
    public func RunCommand(owner: Int32, command: String) -> String {
        let f = this.FindFeature(owner);
        if !IsDefined(f) { return this.Fail("Nobody is there to do that"); }
        let why = f.Command(this, command);
        return StrLen(why) > 0 ? this.Fail(why) : "";
    }

    // True while the self-test runs: nothing may be shown or staged.
    public func IsQuiet() -> Bool { return this.m_quiet; }

    // ---- a save from an older table of rackets -----------------------------------

    // Once for a save: what V had at a racket that is gone is carried over to the one in its
    // place, and whatever was marked by hand for the old addresses is let go, so that every
    // racket goes to its real place. Fact "table": 0 is the table of 0.2, 2 the one of real places.
    private func UpgradeTable() -> Void {
        if this.GetFact("table") >= 2 { return; }
        this.SetFact("table", 2);
        let renamed = CEConfig.Renamed();
        let i = 0;
        while i + 1 < ArraySize(renamed) {
            for prefix in ["lvl_", "closed_", "boost_", "upg_", "held_", "retake_", "threat_", "siege_", "force_", "weak_", "worn_"] {
                let was = this.GetFact(prefix + renamed[i]);
                if was != 0 {
                    if this.GetFact(prefix + renamed[i + 1]) == 0 { this.SetFact(prefix + renamed[i + 1], was); }
                    this.SetFact(prefix + renamed[i], 0);
                }
            }
            i += 2;
        }
        for b in this.AllBusinesses() {
            if this.GetFact("posset_" + b.id) == 1 { this.SetFact("posset_" + b.id, 0); }
            this.SetFact("gpn_" + b.id, 0);
        }
    }

    // ---- lists -------------------------------------------------------------

    // Every racket there is, in the order saves count on: a number kept in a save is a place
    // in this list. For looking one up; whatever goes through the rackets uses GetBusinesses.
    public func AllBusinesses() -> array<ref<CEBusiness>> {
        if ArraySize(this.m_businesses) == 0 {
            this.m_businesses = CEConfig.Businesses();
        }
        return this.m_businesses;
    }

    // The rackets in the game: those not switched off in the settings. One that is off is
    // listed nowhere, earns nothing, is not fought over and does not count in its district;
    // what V had there stays in the save for when it is switched on again.
    public func GetBusinesses() -> array<ref<CEBusiness>> {
        let all = this.AllBusinesses();
        let settings = this.GetSettings();
        let key = "";
        for b in all { key += settings.RacketOn(b.id) ? "1" : "0"; }
        if !Equals(key, this.m_inPlayKey) {
            this.m_inPlayKey = key;
            ArrayClear(this.m_inPlay);
            for b in all { if settings.RacketOn(b.id) { ArrayPush(this.m_inPlay, b); } }
        }
        return this.m_inPlay;
    }

    public func IsInPlay(id: String) -> Bool { return this.GetSettings().RacketOn(id); }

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

    // A racket in the game; one switched off is unknown to whoever asks.
    public func FindBusiness(id: String) -> ref<CEBusiness> {
        let b = this.FindAnyBusiness(id);
        return IsDefined(b) && this.IsInPlay(id) ? b : null;
    }

    public func FindAnyBusiness(id: String) -> ref<CEBusiness> {
        for b in this.AllBusinesses() {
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

    public func GetRacketUpgrades() -> array<ref<CEUpgrade>> {
        if ArraySize(this.m_racketUpgrades) == 0 {
            this.m_racketUpgrades = CEConfig.RacketUpgrades();
        }
        return this.m_racketUpgrades;
    }

    public func GetEmpireUpgrades() -> array<ref<CEUpgrade>> {
        if ArraySize(this.m_empireUpgrades) == 0 {
            this.m_empireUpgrades = CEConfig.EmpireUpgrades();
        }
        return this.m_empireUpgrades;
    }

    public func BusinessIndex(id: String) -> Int32 {
        let list = this.AllBusinesses();
        let i = 0;
        while i < ArraySize(list) {
            if Equals(list[i].id, id) { return i; }
            i += 1;
        }
        return -1;
    }

    public func GangIndex(id: String) -> Int32 {
        let list = this.GetGangs();
        let i = 0;
        while i < ArraySize(list) {
            if Equals(list[i].id, id) { return i; }
            i += 1;
        }
        return -1;
    }

    // Rackets V runs: owned and not held by a gang.
    public func IsOwned(id: String) -> Bool {
        return this.GetLevel(id) > 0 && !this.IsHeld(id);
    }

    public func OwnedOpen() -> array<ref<CEBusiness>> {
        let list: array<ref<CEBusiness>>;
        for b in this.GetBusinesses() {
            if this.IsOwned(b.id) && this.ClosedDays(b.id) == 0 { ArrayPush(list, b); }
        }
        return list;
    }

    public func OwnedAll() -> array<ref<CEBusiness>> {
        let list: array<ref<CEBusiness>>;
        for b in this.GetBusinesses() {
            if this.IsOwned(b.id) { ArrayPush(list, b); }
        }
        return list;
    }

    // ---- read-only view ----------------------------------------------------

    public func GetDay() -> Int32 { return this.GetFact("eday"); }
    // 0 for one switched off: it is nobody's while it is out of the game.
    public func GetLevel(id: String) -> Int32 { return this.IsInPlay(id) ? this.GetFact("lvl_" + id) : 0; }
    public func GetHeat() -> Int32 { return this.GetFact("heat"); }
    public func GetTakings() -> Int32 { return CrimeEmpireSystem.Small(this.GetBig("takings")); }
    public func TakingsText() -> String { return CEFormat.Big(this.GetBig("takings")); }
    public func CleanText() -> String { return CEFormat.Big(this.GetBig("clean")); }
    public func StatText(name: String) -> String { return CEFormat.Big(this.GetBig("stat_" + name)); }

    // The takings as the code sees them, changed to `value`: what is past two billion stays.
    public func SetTakings(value: Int32) -> Void { this.AddBig("takings", value - this.GetTakings()); }
    public func SetClean(value: Int32) -> Void { this.AddBig("clean", value - this.GetClean()); }

    // Takings in the day's hand, and `more` on top: what the hand cannot hold goes straight in.
    private func Bring(takings: Int32, more: Int32) -> Int32 {
        let room = CEScale.Cap() - takings;
        if more <= room { return takings + more; }
        this.AddBig("takings", more - room);
        return CEScale.Cap();
    }
    public func GetRaids() -> Int32 { return this.GetFact("raids"); }
    public func GetHeatMax() -> Int32 { return CEConfig.HeatMax(); }
    public func GetRaidThreshold() -> Int32 { return CEConfig.RaidThreshold(); }
    public func GetBribeHeatDrop() -> Int32 { return CEConfig.BribeHeatDrop(); }
    public func GetMaxLevel() -> Int32 { return CEConfig.MaxLevel(); }
    public func GetLog() -> array<String> { return this.m_log; }
    public func GetLastMessage() -> String { return this.m_lastMessage; }
    public func GetStat(name: String) -> Int32 {
        return CrimeEmpireSystem.Small(this.GetBig("stat_" + name));      // "_hi" is only ever written for the money ones
    }

    // Days a business stays closed after a gang hit; 0 when open.
    public func ClosedDays(id: String) -> Int32 {
        return Max(this.GetFact("closed_" + id) - 1 - this.GetDay(), 0);
    }

    // Days of boosted income left from a cheap-product offer; 0 when none.
    public func BoostDays(id: String) -> Int32 {
        return Max(this.GetFact("boost_" + id) - 1 - this.GetDay(), 0);
    }

    public func PriceOf(b: ref<CEBusiness>) -> Int32 { return this.PriceAt(b, b.cost); }

    public func IncomeFor(b: ref<CEBusiness>, level: Int32) -> Int32 {
        if level <= 0 { return 0; }
        let base = Cast<Float>(b.income) * CEConfig.IncomeMult(level);
        return this.Percent(this.EarnAt(b, Cast<Int32>(base)), this.GetSettings().incomePercent);
    }

    public func HeatFor(b: ref<CEBusiness>, level: Int32) -> Float {
        if level <= 0 { return 0.0; }
        return Cast<Float>(b.heat) * CEConfig.HeatMult(level) * this.HeatScale();
    }

    // -1 when the business is not owned or is fully expanded.
    public func UpgradeCost(b: ref<CEBusiness>, level: Int32) -> Int32 {
        if level <= 0 || level >= CEConfig.MaxLevel() { return -1; }
        return this.PriceAt(b, Cast<Int32>(Cast<Float>(b.cost) * CEConfig.UpgradeCostFactor() * Cast<Float>(level)));
    }

    // What one open racket brings in on the next payday, with boosts and fit-outs.
    public func DayIncome(b: ref<CEBusiness>) -> Int32 { return this.IncomeOn(b, this.GetDay() + 1); }

    // The same for a given payday: the day loop has already turned the calendar when it pays.
    private func IncomeOn(b: ref<CEBusiness>, payday: Int32) -> Int32 {
        let base = this.IncomeFor(b, this.GetLevel(b.id));
        let income = base;
        if this.GetFact("boost_" + b.id) - 1 >= payday { income += base / 2; }
        if this.HasUpgrade(b.id, 7) { income += base * 15 / 100; }
        if this.HasUpgrade(b.id, 8) { income += base / 10; }
        // The locals pay up where V runs the district.
        let control = this.GetControl(b.district);
        if control >= 3 { income += base / 5; } else if control == 2 { income += base / 10; }
        if control >= 2 && this.HasOfficial(2) { income += base / 20; }
        income += base * 5 * this.BaseLevel() / 100;
        return this.Modify("income", b.id, income);
    }

    // Heat one open racket draws today.
    private func HeatToday(b: ref<CEBusiness>) -> Float {
        let heat = this.HeatFor(b, this.GetLevel(b.id));
        if this.HasUpgrade(b.id, 6) { heat *= 0.6; }
        return this.ModifyFraction("heat", b.id, heat);
    }

    // Closes a racket for some days; a bolt-hole shortens it.
    public func CloseFor(id: String, day: Int32, days: Int32) -> Void {
        if this.HasUpgrade(id, 9) { days -= 1; }
        if days > 0 {
            this.SetFact("closed_" + id, Max(this.GetFact("closed_" + id), day + days + 1));
        }
    }

    // ---- upgrades ----------------------------------------------------------

    public func HasUpgrade(id: String, bit: Int32) -> Bool {
        return (this.GetFact("upg_" + id) & CEConfig.Bit(bit)) != 0;
    }

    public func HasEmpireUpgrade(bit: Int32) -> Bool {
        return (this.GetFact("hq") & CEConfig.Bit(bit)) != 0;
    }

    public func RacketUpgradePrice(b: ref<CEBusiness>, u: ref<CEUpgrade>) -> Int32 {
        return this.PriceAt(b, u.price + b.cost / 10);
    }

    public func EmpireUpgradePrice(u: ref<CEUpgrade>) -> Int32 {
        return this.Price(u.price);
    }

    public func UpkeepOf(b: ref<CEBusiness>, u: ref<CEUpgrade>) -> Int32 { return this.Waged(this.EarnAt(b, u.upkeep)); }

    // Daily running costs of upgrades on rackets V holds.
    public func GetUpkeep() -> Int32 {
        let total = 0;
        for b in this.OwnedAll() {
            for u in this.GetRacketUpgrades() {
                if u.upkeep > 0 && this.HasUpgrade(b.id, u.bit) { total += this.UpkeepOf(b, u); }
            }
        }
        return total;
    }

    // ---- takeovers: read-only ---------------------------------------------

    public func IsHeld(id: String) -> Bool { return this.GetFact("held_" + id) > 0 && this.IsInPlay(id); }
    public func IsRetaking(id: String) -> Bool { return this.GetFact("retake_" + id) > 0 && this.IsInPlay(id); }

    // Days until a demanded attack comes (at least 1); 0 when none is pending.
    public func ThreatDays(id: String) -> Int32 {
        let code = this.GetFact("threat_" + id);
        if code <= 0 { return 0; }
        return Max(code - 1 - this.GetDay(), 1);
    }

    public func IsThreatened(id: String) -> Bool { return this.GetFact("threat_" + id) > 0; }

    // Under attack now: V can still get there and fight.
    public func IsUnderSiege(id: String) -> Bool { return this.GetFact("siege_" + id) > 0 && this.IsInPlay(id); }

    public func IsWeak(id: String) -> Bool { return this.GetFact("weak_" + id) - 1 > this.GetDay(); }

    public func GetCrewPost(crewId: String) -> String {
        let index = this.GetFact("crewpost_" + crewId) - 1;
        let list = this.AllBusinesses();
        return index >= 0 && index < ArraySize(list) ? list[index].id : "";
    }

    public func GetGuards(id: String) -> array<ref<CECrew>> {
        let list: array<ref<CECrew>>;
        for c in this.GetCrew() {
            if this.IsHired(c.id) && Equals(this.GetCrewPost(c.id), id) && this.GetFact("crewback_" + c.id) <= 0 {
                ArrayPush(list, c);
            }
        }
        return list;
    }

    // People standing at a racket for V to see: a lookout, posted crew, hired guns.
    public func StreetGuards(id: String) -> Int32 {
        if !this.IsOwned(id) { return 0; }
        let posted = this.GetGuards(id);
        let extra = Equals(id, this.GetBase()) ? 2 : 0;
        return this.Modify("street_guards", id, Min(1 + ArraySize(posted) + (this.HasUpgrade(id, 3) ? 2 : 0) + extra, 6));
    }

    public func GetDefense(id: String) -> Int32 {
        let defense = CEConfig.DefenseBase() + CEConfig.DefensePerLevel() * this.GetLevel(id);
        for u in this.GetRacketUpgrades() {
            if this.HasUpgrade(id, u.bit) { defense += u.defense; }
        }
        let guards = this.GetGuards(id);
        for c in guards {
            defense += this.GuardWorth(c);
        }
        if Equals(id, this.GetBase()) { defense += 15 * this.BaseLevel(); }
        if this.IsWeak(id) { defense -= CEConfig.WeakDefense(); }
        return this.Modify("defense", id, Max(defense, 0));
    }

    // ---- wearing a holding gang down ---------------------------------------

    public func GetWear(id: String) -> Int32 { return this.GetFact("worn_" + id); }

    // Kills V needs at a held racket before its gang gives it up.
    public func WearTarget(id: String) -> Int32 {
        let b = this.FindBusiness(id);
        if !IsDefined(b) { return 0; }
        let g = this.FindGang(b.gang);
        return CEConfig.WearBase() + g.strength / 2 + CEConfig.WearPerHeld() * Max(this.HeldCount(b.gang) - 1, 0);
    }

    // Held rackets where the gang keeps sending soldiers at V: marked, no retake
    // mission open, and the setting on.
    public func GetWearable() -> array<String> {
        let out: array<String>;
        if !this.GetSettings().heldFightBack { return out; }
        for b in this.GetBusinesses() {
            if this.IsHeld(b.id) && !this.IsRetaking(b.id) && this.HasLocation(b.id) { ArrayPush(out, b.id); }
        }
        return out;
    }

    // Kills V made at a held racket. Returns true when the gang gives it up.
    public func AddWear(id: String, kills: Int32) -> Bool {
        let b = this.FindBusiness(id);
        if !IsDefined(b) || !this.IsHeld(id) || kills <= 0 { return false; }
        let worn = this.GetWear(id) + kills;
        if worn < this.WearTarget(id) {
            this.SetFact("worn_" + id, worn);
            return false;
        }
        this.GiveBack(b, 10, "The " + this.FindGang(b.gang).name + " have had enough and walk away from the " + b.name + ". Cleaning up takes a day.");
        return true;
    }

    // A held racket comes back to V (won back in person or worn down).
    private func GiveBack(b: ref<CEBusiness>, heat: Int32, message: String) -> Void {
        this.SetFact("held_" + b.id, 0);
        this.SetFact("retake_" + b.id, 0);
        this.SetFact("worn_" + b.id, 0);
        this.CloseFor(b.id, this.GetDay(), 1);
        this.SetPressure(b.gang, this.GetPressure(b.gang) - CEConfig.RetakePressureDrop());
        this.SetFact("heat", Min(this.GetHeat() + Cast<Int32>(Cast<Float>(heat) * this.HeatScale()), CEConfig.HeatMax()));
        this.AddFact("stat_retaken", 1);
        this.Emit("retaken", b.id, 0);
        this.Notify(message);
    }

    private func DropDemand(id: String) -> Void {
        let slot = this.DemandSlot(id);
        if slot >= 0 { this.ClearOffer(slot); }
    }

    public func HeldCount(gang: String) -> Int32 {
        let n = 0;
        for b in this.GetBusinesses() {
            if Equals(b.gang, gang) && this.IsHeld(b.id) { n += 1; }
        }
        return n;
    }

    public func GetAttack(gang: String) -> Int32 {
        let g = this.FindGang(gang);
        if !IsDefined(g) { return 0; }
        let attack = g.strength + this.GetPressure(gang) / 2 + CEConfig.HeldAttackBonus() * this.HeldCount(gang);
        if this.IsWeakGang(gang) { attack -= CETerritory.WarWeakAttack(); }
        return this.Modify("attack", gang, Max(attack, 5));
    }

    // How hard a gang would come at a racket, by its pressure (how angry it is):
    // 0 not worth the trip, 1 a few hotheads, 2 a crew, 3 in force, to take it.
    public func AngerAt(id: String) -> Int32 {
        let b = this.FindBusiness(id);
        if !IsDefined(b) { return 0; }
        let pressure = this.GetPressure(b.gang);
        if pressure >= this.TakeoverThresholdFor(id) { return 3; }
        if pressure >= CEConfig.CrewThreshold() { return 2; }
        return pressure >= CEConfig.GangHitThreshold() ? 1 : 0;
    }

    // The size of the attack under way (set when it starts); 0 when there is none.
    public func GetForce(id: String) -> Int32 {
        if !this.IsUnderSiege(id) { return 0; }
        let force = this.GetFact("force_" + id);
        return force <= 0 ? 3 : Min(force, 3);
    }

    // Attack strength against one racket: lighter attacks are easier on its guards.
    public func GetAttackOn(id: String) -> Int32 {
        let b = this.FindBusiness(id);
        if !IsDefined(b) { return 0; }
        let attack = this.GetAttack(b.gang);
        let force = this.GetForce(id);
        if force == 1 { return Max(attack * 2 / 5, 5); }
        if force == 2 { return Max(attack * 7 / 10, 5); }
        return attack;
    }

    // Attackers on the street: 2-3 hotheads, a crew of 3-4, or 4 and up in force.
    public func AttackerCount(id: String) -> Int32 {
        let b = this.FindBusiness(id);
        if !IsDefined(b) { return 0; }
        let g = this.FindGang(b.gang);
        let tough = Max(g.strength - 30, 0);
        let force = this.GetForce(id);
        if force == 1 { return this.Modify("attackers", id, 2 + tough / 25); }
        if force == 2 { return this.Modify("attackers", id, 3 + tough / 25); }
        let n = 4 + tough / 12 + Max(this.GetPressure(b.gang) - CEConfig.TakeoverThreshold(), 0) / 12 + this.HeldCount(b.gang);
        return this.Modify("attackers", id, Min(this.IsWeakGang(b.gang) ? Max(n - 1, 3) : n, 10));
    }

    public func StartSiege(b: ref<CEBusiness>, day: Int32, force: Int32) -> Void {
        this.SetFact("threat_" + b.id, 0);
        this.SetFact("siege_" + b.id, day + CEConfig.SiegeDays() + 1);
        this.SetFact("force_" + b.id, force);
        this.SetFact("turf_" + b.id, 0);
        if force >= 3 {
            this.StageSiege(b);
        } else {
            this.DropDemand(b.id);   // nothing to negotiate: they only came to hurt you
        }
        this.Emit("attack", b.id, force);
    }

    // Percent chance the racket holds if nobody shows up.
    public func HoldChance(id: String) -> Int32 {
        let b = this.FindBusiness(id);
        if !IsDefined(b) { return 0; }
        let defense = this.GetDefense(id);
        let attack = this.GetAttackOn(id);
        return Clamp(100 * defense / Max(defense + attack, 1), 5, 95);
    }

    // What a lieutenant adds to a racket's defense.
    public func GuardWorth(c: ref<CECrew>) -> Int32 {
        return this.SkillOf(c) + (Equals(c.id, "brick") ? CEConfig.GuardMuscleBonus() : 0) + (this.HasEmpireUpgrade(2) ? 10 : 0);
    }

    // The odds with one more guard.
    public func HoldChanceWith(id: String, c: ref<CECrew>) -> Int32 {
        let b = this.FindBusiness(id);
        if !IsDefined(b) { return 0; }
        let defense = this.GetDefense(id) + this.GuardWorth(c);
        return Clamp(100 * defense / Max(defense + this.GetAttackOn(id), 1), 5, 95);
    }

    // Pressure at which the gang makes a demand on this racket.
    public func TakeoverThresholdFor(id: String) -> Int32 {
        let t = CEConfig.TakeoverThreshold();
        if this.HasUpgrade(id, 0) { t += 5; }
        if this.IsWeak(id) { t -= CEConfig.WeakThresholdDrop(); }
        return this.Modify("threshold", id, t);
    }

    public func GetDemandCost(gang: String) -> Int32 {
        let cost = this.PriceOn(gang, CEConfig.DemandBase() + CEConfig.DemandPerPressure() * this.GetPressure(gang));
        if this.HasEmpireUpgrade(6) { cost = cost * 7 / 10; }
        return this.Modify("demand_cost", gang, cost);
    }

    public func BuyBackCost(b: ref<CEBusiness>) -> Int32 {
        return this.PriceOf(b) * (2 + this.GetLevel(b.id)) / 2;
    }

    public func StrikeChance(crew: ref<CECrew>, gang: String) -> Int32 {
        let g = this.FindGang(gang);
        let risk = CEConfig.StrikeRisk() + (IsDefined(g) ? g.strength / 2 : 0);
        let bonus = this.HasEmpireUpgrade(2) ? 10 : 0;
        return Clamp(100 - risk + this.SkillOf(crew) + bonus, 10, 90);
    }

    // Rackets under attack or being won back, for the world layer.
    public func GetSieges() -> array<String> {
        let list: array<String>;
        for b in this.GetBusinesses() {
            if this.IsUnderSiege(b.id) && this.IsOwned(b.id) { ArrayPush(list, b.id); }
        }
        return list;
    }

    public func GetRetakes() -> array<String> {
        let list: array<String>;
        for b in this.GetBusinesses() {
            if this.IsRetaking(b.id) && this.IsHeld(b.id) { ArrayPush(list, b.id); }
        }
        return list;
    }

    // Gangs turn on V in a district where they hold or are attacking one of V's
    // rackets. chain: the district record names from the player's district up.
    public func IsGangHostileIn(gang: String, chain: String) -> Bool {
        if !this.GetSettings().hostileTurf { return false; }
        for b in this.GetBusinesses() {
            if Equals(b.gang, gang) && StrContains(chain, b.zone) && this.GetLevel(b.id) > 0 {
                if this.IsHeld(b.id) || this.GetForce(b.id) >= 3 { return true; }
            }
        }
        return false;
    }

    // ---- racket locations (where fights happen) ---------------------------

    // Not one switched off. "stronghold", "job" and the like are no rackets and have no switch.
    public func HasLocation(id: String) -> Bool { return this.GetFact("posset_" + id) > 0 && this.IsInPlay(id); }

    public func GetLocation(id: String) -> Vector4 {
        return new Vector4(Cast<Float>(this.GetFact("posx_" + id)) / 10.0, Cast<Float>(this.GetFact("posy_" + id)) / 10.0, Cast<Float>(this.GetFact("posz_" + id)) / 10.0, 1.0);
    }

    // The district names from the player's current district up to the top, e.g. "Kabuki Watson ".
    public func GetPlayerDistrictChain() -> String {
        let player = this.Player();
        if !IsDefined(player) { return ""; }
        let prevention = player.GetPreventionSystem();
        if !IsDefined(prevention) { return ""; }
        let district = prevention.GetCurrentDistrict();
        if !IsDefined(district) { return ""; }
        let record = district.GetDistrictRecord();
        let chain = "";
        let depth = 0;
        while IsDefined(record) && depth < 5 {
            chain += record.EnumName() + " ";
            record = record.ParentDistrict();
            depth += 1;
        }
        return chain;
    }

    // ---- territory ---------------------------------------------------------

    // Diagnostics for CET's log; the Lua tick prints and clears them.
    public func Debug(text: String) -> Void {
        if ArraySize(this.m_debug) < 100 { ArrayPush(this.m_debug, "rules: " + text); }
    }

    public func TakeDebug() -> array<String> {
        let lines = this.m_debug;
        ArrayClear(this.m_debug);
        return lines;
    }

    private func LoadSpots() -> Void {
        this.m_spots = CETerritory.Spots(this.GetGameInstance());
        let count = ArraySize(this.m_spots);
        if count != this.m_spotCount {
            this.m_spotCount = count;
            this.Debug(IntToString(count) + " fast-travel points with a position");
        }
    }

    // How many fast-travel points are known. For a while after loading a save
    // the game has not placed them yet, and there are none.
    public func CountSpots() -> Int32 {
        if ArraySize(this.m_spots) == 0 { this.LoadSpots(); }
        return ArraySize(this.m_spots);
    }

    // Gives every racket without a marked spot a fast-travel point in its own
    // neighbourhood. posset_: 1 marked by V, 2 found here, 3 found, but only in
    // the wider district (replaced once a closer point turns up), 4 a real place
    // of the right kind (replaces 2 and 3).
    public func AutoLocate() -> Void {
        if !this.GetSettings().autoSpots { return; }
        this.LoadSpots();
        // Going through every map pin is slow: only when V has found more of the city.
        if this.m_spotCount != this.m_placesAt { this.FindPlaces(); }
        let missing = false;
        for b in this.GetBusinesses() {
            let set = this.GetFact("posset_" + b.id);
            if set == 0 || set == 3 { missing = true; }
        }
        if !missing { return; }
        for b in this.GetBusinesses() {
            let set = this.GetFact("posset_" + b.id);
            if (set == 0 || set == 3) && !this.IsUnderSiege(b.id) && !this.IsHeld(b.id) {
                let near = this.PickSpot(b, b.zone);
                if IsDefined(near) {
                    this.PlaceRacket(b, near.pos, 2);
                    this.Debug(b.id + " is at " + near.name + " (" + near.chain + ")");
                } else if set == 0 {
                    let wide = this.PickSpot(b, CETerritory.EnumOf(b.district));
                    if IsDefined(wide) {
                        this.PlaceRacket(b, wide.pos, 3);
                        this.Debug(b.id + " is at " + wide.name + " for now (" + wide.chain + ")");
                    }
                }
            }
        }
    }

    // Puts rackets at a real place that fits them: a clinic at a ripperdoc's, a
    // gun table at a gun shop, and so on, in the racket's own neighbourhood.
    private func FindPlaces() -> Void {
        this.m_placesAt = this.m_spotCount;
        let places = CETerritory.Places(this.GetGameInstance(), this.m_spots);
        this.Debug(IntToString(ArraySize(places)) + " shops and services near known fast-travel points");
        for b in this.GetBusinesses() {
            let set = this.GetFact("posset_" + b.id);
            let known = CETerritory.KnownPlace(b.id);
            let astray = set == 4 && !Vector4.IsZero(known) && Vector4.Distance(known, this.GetLocation(b.id)) > 3.0;
            if set != 1 && (set != 4 || astray) && !this.IsUnderSiege(b.id) && !this.IsHeld(b.id) {
                if !Vector4.IsZero(known) {
                    this.PlaceRacket(b, known, 4);
                    this.Debug(b.id + " is at its own address");
                } else {
                    let place = this.PickPlace(b, places);
                    if IsDefined(place) {
                        this.PlaceRacket(b, place.pos, 4);
                        this.Debug(b.id + " is at a " + EnumValueToString("gamedataMappinVariant", Cast<Int64>(EnumInt(place.kind))) + " (" + FloatToString(place.pos.X) + ", " + FloatToString(place.pos.Y) + ", " + FloatToString(place.pos.Z) + "), " + place.chain);
                    }
                }
            }
        }
    }

    // The best kind that turns up in the racket's zone, nearest a fast-travel point.
    private func PickPlace(b: ref<CEBusiness>, places: array<ref<CEPlace>>) -> ref<CEPlace> {
        let kinds = CETerritory.PlaceKinds(b.id);
        for kind in kinds {
            let best: ref<CEPlace> = null;
            for place in places {
                if Equals(place.kind, kind) && StrContains(place.chain, b.zone) && (!IsDefined(best) || place.near < best.near) && !this.SpotTaken(b.id, place.pos) { best = place; }
            }
            if IsDefined(best) { return best; }
        }
        return null;
    }

    // Moves a racket's spot, and tells V when it is one of theirs.
    private func PlaceRacket(b: ref<CEBusiness>, pos: Vector4, how: Int32) -> Void {
        let moved = !this.HasLocation(b.id) || Vector4.Distance(this.GetLocation(b.id), pos) > 5.0;
        this.SetSpot(b.id, pos, how);
        if moved && this.IsOwned(b.id) {
            let near = this.SpotName(b.id);
            this.Notify("Your " + b.name + " is now " + (StrLen(near) > 0 ? "by " + near : "at a new address") + ", " + IntToString(this.SpotDistance(b.id)) + " m from you.");
        }
    }

    // Metres from V to a racket's spot; -1 when it has none.
    public func SpotDistance(id: String) -> Int32 {
        let player = this.Player();
        if !IsDefined(player) || !this.HasLocation(id) { return -1; }
        return RoundF(Vector4.Distance(player.GetWorldPosition(), this.GetLocation(id)));
    }

    public func IsRealPlace(id: String) -> Bool { return this.GetFact("posset_" + id) == 4; }

    // The first point in a zone that no other racket is using.
    private func PickSpot(b: ref<CEBusiness>, zone: String) -> ref<CESpot> {
        for spot in this.m_spots {
            if StrContains(spot.chain, zone) && !this.SpotTaken(b.id, spot.pos) { return spot; }
        }
        return null;
    }

    private func SpotTaken(id: String, pos: Vector4) -> Bool {
        for other in this.GetBusinesses() {
            if !Equals(other.id, id) && this.HasLocation(other.id) && Vector4.Distance(this.GetLocation(other.id), pos) < 40.0 { return true; }
        }
        return false;
    }

    private func SetSpot(id: String, pos: Vector4, how: Int32) -> Void {
        this.SetFact("posx_" + id, RoundF(pos.X * 10.0));
        this.SetFact("posy_" + id, RoundF(pos.Y * 10.0));
        this.SetFact("posz_" + id, RoundF(pos.Z * 10.0));
        this.SetFact("posset_" + id, how);
    }

    public func IsMarkedByHand(id: String) -> Bool { return this.GetFact("posset_" + id) == 1; }

    // ---- where its people stand ---------------------------------------------

    public static func MaxGuardPosts() -> Int32 { return 6; }

    public func GuardPostCount(id: String) -> Int32 {
        let posts = this.GuardPosts(id);
        return ArraySize(posts);
    }

    // Places marked for the people who stand at a racket: V's own marks, or at a racket
    // that is at its known address the ones that came with it. None: they stand around the spot.
    public func GuardPosts(id: String) -> array<Vector4> {
        let out: array<Vector4>;
        let n = Min(this.GetFact("gpn_" + id), CrimeEmpireSystem.MaxGuardPosts());
        let i = 0;
        while i < n {
            let k = IntToString(i);
            ArrayPush(out, new Vector4(Cast<Float>(this.GetFact("gp" + k + "x_" + id)) / 10.0, Cast<Float>(this.GetFact("gp" + k + "y_" + id)) / 10.0, Cast<Float>(this.GetFact("gp" + k + "z_" + id)) / 10.0, 1.0));
            i += 1;
        }
        if n == 0 && this.HasLocation(id) {
            let known = CETerritory.KnownPlace(id);
            if !Vector4.IsZero(known) && Vector4.Distance(known, this.GetLocation(id)) < 3.0 { out = CETerritory.KnownPosts(id); }
        }
        return out;
    }

    // Where the one on post n looks: the way V faced when the post was marked, or failing
    // that away from the door. A point to look at, a few steps off.
    public func GuardLook(id: String, n: Int32, pos: Vector4, center: Vector4) -> Vector4 {
        let count = Min(this.GetFact("gpn_" + id), CrimeEmpireSystem.MaxGuardPosts());
        if count > 0 {
            let k = IntToString(n % count);
            let fx = this.GetFact("gp" + k + "fx_" + id);
            let fy = this.GetFact("gp" + k + "fy_" + id);
            if fx != 0 || fy != 0 {
                return new Vector4(pos.X + Cast<Float>(fx) / 20.0, pos.Y + Cast<Float>(fy) / 20.0, pos.Z, 1.0);
            }
        }
        return new Vector4(2.0 * pos.X - center.X, 2.0 * pos.Y - center.Y, pos.Z, 1.0);
    }

    // The way V faces, flat on the ground, in hundredths. Never nothing: that means "not marked".
    private func FacingOf(player: ref<PlayerPuppet>) -> Vector4 {
        let f = player.GetWorldForward();
        let fx = RoundF(f.X * 100.0);
        let fy = RoundF(f.Y * 100.0);
        if fx == 0 && fy == 0 { fy = 1; }
        return new Vector4(Cast<Float>(fx), Cast<Float>(fy), 0.0, 0.0);
    }

    // Testing: the post nearest V faces the way V faces. Posts that came with the address
    // become V's own marks first, so that one of them can be turned.
    public func DebugTurnPost(id: String) -> String {
        let b = this.FindBusiness(id);
        let player = this.Player();
        if !IsDefined(b) || !IsDefined(player) { return this.Fail("Unknown business"); }
        let posts = this.GuardPosts(id);
        let count = ArraySize(posts);
        if count == 0 { return this.Fail("No guard posts here yet"); }
        if this.GetFact("gpn_" + id) == 0 {
            let c = 0;
            while c < count {
                let ck = IntToString(c);
                this.SetFact("gp" + ck + "x_" + id, RoundF(posts[c].X * 10.0));
                this.SetFact("gp" + ck + "y_" + id, RoundF(posts[c].Y * 10.0));
                this.SetFact("gp" + ck + "z_" + id, RoundF(posts[c].Z * 10.0));
                this.SetFact("gp" + ck + "fx_" + id, 0);
                this.SetFact("gp" + ck + "fy_" + id, 0);
                c += 1;
            }
            this.SetFact("gpn_" + id, count);
        }
        let here = player.GetWorldPosition();
        let best = 0;
        let i = 1;
        while i < count {
            if Vector4.Distance(here, posts[i]) < Vector4.Distance(here, posts[best]) { best = i; }
            i += 1;
        }
        if Vector4.Distance(here, posts[best]) > 15.0 { return this.Fail("Stand nearer the post you mean"); }
        let way = this.FacingOf(player);
        let k = IntToString(best);
        this.SetFact("gp" + k + "fx_" + id, RoundF(way.X));
        this.SetFact("gp" + k + "fy_" + id, RoundF(way.Y));
        this.Notify("Post " + IntToString(best + 1) + " of the " + b.name + " faces this way now");
        return "";
    }

    // Testing: the racket is where V stands, wherever that is.
    public func DebugAnchor(id: String) -> String {
        let b = this.FindBusiness(id);
        let player = this.Player();
        if !IsDefined(b) || !IsDefined(player) { return this.Fail("Unknown business"); }
        this.SetSpot(id, player.GetWorldPosition(), 1);
        this.SetFact("gpn_" + id, 0);
        this.Notify("The " + b.name + " is here now. Its guard posts are cleared");
        return "";
    }

    // Testing: one of its people stands where V stands.
    public func DebugAddPost(id: String) -> String {
        let b = this.FindBusiness(id);
        let player = this.Player();
        if !IsDefined(b) || !IsDefined(player) { return this.Fail("Unknown business"); }
        if !this.HasLocation(id) { return this.Fail("Anchor the racket first"); }
        let n = this.GetFact("gpn_" + id);
        if n >= CrimeEmpireSystem.MaxGuardPosts() { return this.Fail("That is all the posts a racket has"); }
        let pos = player.GetWorldPosition();
        if Vector4.Distance(pos, this.GetLocation(id)) > 40.0 { return this.Fail("Too far from the racket's spot"); }
        let k = IntToString(n);
        this.SetFact("gp" + k + "x_" + id, RoundF(pos.X * 10.0));
        this.SetFact("gp" + k + "y_" + id, RoundF(pos.Y * 10.0));
        this.SetFact("gp" + k + "z_" + id, RoundF(pos.Z * 10.0));
        let way = this.FacingOf(player);
        this.SetFact("gp" + k + "fx_" + id, RoundF(way.X));
        this.SetFact("gp" + k + "fy_" + id, RoundF(way.Y));
        this.SetFact("gpn_" + id, n + 1);
        this.Notify("Guard post " + IntToString(n + 1) + " of the " + b.name + ", facing the way V does");
        return "";
    }

    public func DebugClearPosts(id: String) -> String {
        this.SetFact("gpn_" + id, 0);
        return "";
    }

    // Testing: a racket's spot and posts on one line, "id|how|x,y,z|x,y,z,fx,fy;x,y,z,fx,fy", for the
    // marking pass. fx,fy: the way the one on that post faces, in hundredths; 0,0 is away from the door.
    public func DebugSpotLine(id: String) -> String {
        if !this.HasLocation(id) { return id + "|0||"; }
        let at = this.GetLocation(id);
        let text = id + "|" + IntToString(this.GetFact("posset_" + id)) + "|" + this.DebugPoint(at) + "|";
        let n = Min(this.GetFact("gpn_" + id), CrimeEmpireSystem.MaxGuardPosts());
        let i = 0;
        while i < n {
            let k = IntToString(i);
            text += (i > 0 ? ";" : "") + IntToString(this.GetFact("gp" + k + "x_" + id)) + "," + IntToString(this.GetFact("gp" + k + "y_" + id)) + "," + IntToString(this.GetFact("gp" + k + "z_" + id)) + "," + IntToString(this.GetFact("gp" + k + "fx_" + id)) + "," + IntToString(this.GetFact("gp" + k + "fy_" + id));
            i += 1;
        }
        return text;
    }

    // In tenths of a metre, as the facts hold it.
    private func DebugPoint(at: Vector4) -> String {
        return IntToString(RoundF(at.X * 10.0)) + "," + IntToString(RoundF(at.Y * 10.0)) + "," + IntToString(RoundF(at.Z * 10.0));
    }

    // Drops V's own mark and goes back to a fast-travel point.
    public func UseAutoSpot(id: String) -> String {
        if !IsDefined(this.FindBusiness(id)) { return this.Fail("Unknown business"); }
        if this.IsHeld(id) || this.IsUnderSiege(id) { return this.Fail("Not while it is being fought over"); }
        this.ClearLocation(id);
        this.LoadSpots();
        this.FindPlaces();
        this.AutoLocate();
        if !this.HasLocation(id) { return this.Fail("No fast-travel point known there yet"); }
        return "";
    }

    // The fast-travel point a racket is by, or "" when it is not near one.
    public func SpotName(id: String) -> String {
        if !this.HasLocation(id) { return ""; }
        if ArraySize(this.m_spots) == 0 { this.LoadSpots(); }
        let at = this.GetLocation(id);
        let best = 60.0;
        let name = "";
        for spot in this.m_spots {
            let d = Vector4.Distance(spot.pos, at);
            if d < best {
                best = d;
                name = spot.name;
            }
        }
        return name;
    }

    public func GetDistricts() -> array<String> {
        let list: array<String>;
        for b in this.GetBusinesses() {
            if !ArrayContains(list, b.district) { ArrayPush(list, b.district); }
        }
        return list;
    }

    public func DistrictTotal(district: String) -> Int32 {
        let n = 0;
        for b in this.GetBusinesses() {
            if Equals(b.district, district) { n += 1; }
        }
        return n;
    }

    public func DistrictOwned(district: String) -> Int32 {
        let n = 0;
        for b in this.GetBusinesses() {
            if Equals(b.district, district) && this.IsOwned(b.id) { n += 1; }
        }
        return n;
    }

    // 0 none, 1 foothold, 2 yours (two thirds of its rackets), 3 locked down (all of them).
    public func GetControl(district: String) -> Int32 {
        let total = this.DistrictTotal(district);
        let owned = this.DistrictOwned(district);
        if owned == 0 { return 0; }
        if owned == total { return 3; }
        return owned * 3 >= total * 2 ? 2 : 1;
    }

    // For the tests: V takes rackets of a district, from the top of the list, until it is
    // V's to this degree (2 yours, 3 locked down).
    public func TestControlOf(district: String, control: Int32) -> Void {
        for b in this.GetBusinesses() {
            if Equals(b.district, district) && this.GetControl(district) < control && this.GetFact("lvl_" + b.id) == 0 { this.SetFact("lvl_" + b.id, 1); }
        }
    }

    public func BestControl() -> Int32 {
        let best = 0;
        for district in this.GetDistricts() {
            best = Max(best, this.GetControl(district));
        }
        return best;
    }

    // V's hold on a gang's turf: 0 none, 1 the district is V's, 2 locked down. From 1 its people on the
    // street are neutral to V (CEHostileTurfCheck); never friendly, or V could not raise a hand against them.
    public func GangRespectIn(gang: String, chain: String) -> Int32 {
        if !this.GetSettings().hostileTurf || this.IsGangHostileIn(gang, chain) { return 0; }
        let respect = this.IsBroken(gang) ? 1 : 0;
        for b in this.GetBusinesses() {
            if Equals(b.gang, gang) && StrContains(chain, CETerritory.EnumOf(b.district)) {
                respect = Max(respect, this.GetControl(b.district) - 1);
            }
        }
        return respect;
    }

    // In a district V controls, an attack is a turf war: it breaks out at the
    // fast-travel point nearest V there instead of at the racket.
    private func StageSiege(b: ref<CEBusiness>) -> Void {
        this.SetFact("turf_" + b.id, 0);
        let player = this.Player();
        if this.GetControl(b.district) < 2 || !IsDefined(player) { return; }
        let zone = CETerritory.EnumOf(b.district);
        if !StrContains(this.GetPlayerDistrictChain(), zone) { return; }
        if ArraySize(this.m_spots) == 0 { this.LoadSpots(); }
        let here = player.GetWorldPosition();
        let best: ref<CESpot> = null;
        for spot in this.m_spots {
            if StrContains(spot.chain, zone) && (!IsDefined(best) || Vector4.Distance(spot.pos, here) < Vector4.Distance(best.pos, here)) { best = spot; }
        }
        if !IsDefined(best) { return; }
        this.SetFact("turfx_" + b.id, RoundF(best.pos.X * 10.0));
        this.SetFact("turfy_" + b.id, RoundF(best.pos.Y * 10.0));
        this.SetFact("turfz_" + b.id, RoundF(best.pos.Z * 10.0));
        this.SetFact("turf_" + b.id, 1);
    }

    public func IsTurfWar(id: String) -> Bool { return this.IsUnderSiege(id) && this.GetFact("turf_" + id) > 0; }

    // Where a fight takes place: the racket, a turf war's street, or a stronghold.
    public func HasFightLocation(id: String) -> Bool {
        if Equals(id, "stronghold") { return this.IsStrongholdOpen(); }
        if Equals(id, "job") { return this.HasMyJob(); }
        if Equals(id, "trouble") { return CETrouble.HasPlace(this); }
        if Equals(id, "errand") { return CEErrands.HasPlace(this); }
        return this.IsTurfWar(id) || this.HasLocation(id);
    }

    public func GetFightLocation(id: String) -> Vector4 {
        if Equals(id, "stronghold") { return this.PosFrom("holdx", "holdy", "holdz"); }
        if Equals(id, "job") { return this.PosFrom("myax", "myay", "myaz"); }
        if Equals(id, "trouble") { return CETrouble.Where(this); }
        if Equals(id, "errand") { return CEErrands.Where(this); }
        if this.IsTurfWar(id) { return this.PosFrom("turfx_" + id, "turfy_" + id, "turfz_" + id); }
        return this.GetLocation(id);
    }

    public func PosFrom(x: String, y: String, z: String) -> Vector4 {
        return new Vector4(Cast<Float>(this.GetFact(x)) / 10.0, Cast<Float>(this.GetFact(y)) / 10.0, Cast<Float>(this.GetFact(z)) / 10.0, 1.0);
    }

    // Stores a place, in tenths of a metre, for PosFrom to read back.
    public func PosTo(x: String, y: String, z: String, pos: Vector4) -> Void {
        this.SetFact(x, RoundF(pos.X * 10.0));
        this.SetFact(y, RoundF(pos.Y * 10.0));
        this.SetFact(z, RoundF(pos.Z * 10.0));
    }

    public func PlaceName(id: String) -> String {
        if Equals(id, "stronghold") { return this.FindGang(this.GetStrongholdGang()).name + " stronghold"; }
        if Equals(id, "job") { return "job"; }
        if Equals(id, "trouble") { return CETrouble.Name(this); }
        if Equals(id, "errand") { return "Somebody is waiting for you"; }
        let b = this.FindAnyBusiness(id);
        return IsDefined(b) ? b.name : id;
    }

    // The racket a fight is about, by the name the world has for it: "" when it is not about one.
    // Trouble goes by a name of its own, and all but a rescue is at a racket.
    public func RacketOf(id: String) -> String {
        if Equals(id, "trouble") { return CETrouble.Racket(this); }
        return IsDefined(this.FindBusiness(id)) ? id : "";
    }

    public func GangAt(id: String) -> String {
        if Equals(id, "stronghold") { return this.GetStrongholdGang(); }
        if Equals(id, "job") {
            // Witnesses and corpo cars have hired security, not a gang.
            let job = this.GetMyJob();
            return IsDefined(job) && job.kind < 2 ? job.turf : "corpo";
        }
        if Equals(id, "trouble") { return CETrouble.Gang(this); }
        let b = this.FindBusiness(id);
        return IsDefined(b) ? b.gang : "";
    }

    // ---- strongholds -------------------------------------------------------

    // A broken gang never bothers V again.
    public func IsBroken(gang: String) -> Bool { return this.GetFact("broken_" + gang) > 0; }

    private func GangFrom(fact: String) -> String {
        let list = this.GetGangs();
        let index = this.GetFact(fact) - 1;
        return index >= 0 && index < ArraySize(list) ? list[index].id : "";
    }

    public func IsStrongholdOpen() -> Bool { return this.GetFact("hold_g") > 0; }
    public func GetStrongholdGang() -> String { return this.GangFrom("hold_g"); }

    // The gang V could finish off in a district: locked down, and not broken yet.
    public func StrongholdTarget(district: String) -> String {
        if this.GetControl(district) < 3 { return ""; }
        if this.GetSettings().storyEnabled && (this.GetChapter() < 5 || (this.GetChapter() == 5 && !this.IsChapterOpen())) { return ""; }
        for b in this.GetBusinesses() {
            if Equals(b.district, district) && !this.IsBroken(b.gang) { return b.gang; }
        }
        return "";
    }

    public func StartStronghold(district: String) -> String {
        if this.IsStrongholdOpen() { return this.Fail("One house at a time"); }
        let gang = this.StrongholdTarget(district);
        if StrLen(gang) == 0 { return this.Fail("Lock " + district + " down first"); }
        return this.OpenStronghold(gang, district);
    }

    // The house is the point in the district farthest from V's rackets there.
    private func OpenStronghold(gang: String, district: String) -> String {
        this.LoadSpots();
        let zone = CETerritory.EnumOf(district);
        let best: ref<CESpot> = null;
        let bestGap = -1.0;
        for spot in this.m_spots {
            if StrContains(spot.chain, zone) {
                let gap = 100000.0;
                for b in this.GetBusinesses() {
                    if this.HasLocation(b.id) { gap = MinF(gap, Vector4.Distance(this.GetLocation(b.id), spot.pos)); }
                }
                if gap > bestGap {
                    bestGap = gap;
                    best = spot;
                }
            }
        }
        if !IsDefined(best) { return this.Fail("No fast-travel point known in " + district + " yet"); }
        this.SetFact("holdx", RoundF(best.pos.X * 10.0));
        this.SetFact("holdy", RoundF(best.pos.Y * 10.0));
        this.SetFact("holdz", RoundF(best.pos.Z * 10.0));
        this.SetFact("hold_g", this.GangIndex(gang) + 1);
        this.Emit("storm", gang, 0);
        this.Notify("The " + this.FindGang(gang).name + " stronghold is by " + best.name + ". It's on your map. Bring everything.");
        return "";
    }

    public func CancelStronghold() -> String {
        if !this.IsStrongholdOpen() { return this.Fail("No assault under way"); }
        this.SetFact("hold_g", 0);
        return "";
    }

    // Reported by the world layer when the last of them falls.
    public func ReportStronghold() -> Void {
        let gang = this.GetStrongholdGang();
        if StrLen(gang) == 0 { return; }
        this.SetFact("hold_g", 0);
        this.BreakGang(gang);
    }

    private func BreakGang(gang: String) -> Void {
        this.SetFact("broken_" + gang, 1);
        this.SetPressure(gang, 0);
        for b in this.GetBusinesses() {
            if Equals(b.gang, gang) {
                this.SetFact("threat_" + b.id, 0);
                this.SetFact("siege_" + b.id, 0);
                this.SetFact("held_" + b.id, 0);
                this.SetFact("retake_" + b.id, 0);
                this.SetFact("worn_" + b.id, 0);
                this.DropDemand(b.id);
            }
        }
        for slot in this.WarsOf(gang) { this.StopWar(slot); }
        this.AddFact("stat_broken", 1);
        this.Emit("broken", gang, 0);
        this.Notify("The " + this.FindGang(gang).name + " are finished. They will never come for your rackets again.");
    }

    // ---- gang wars ---------------------------------------------------------

    // Several wars at once, each in a slot of its own; a gang is in two at most. A slot's
    // score leans toward its gang A when positive. Slot 0 keeps the fact names from the days
    // of one war at a time, so a save from then goes on.
    private func WarKey(name: String, slot: Int32) -> String {
        return slot == 0 ? "war_" + name : "war_" + name + "_" + IntToString(slot);
    }

    public func IsWarSlot(slot: Int32) -> Bool {
        return slot >= 0 && slot < CETerritory.MaxWars() && this.GetFact(this.WarKey("a", slot)) > 0;
    }

    // The slots with a war in them.
    public func GetWars() -> array<Int32> {
        let slots: array<Int32>;
        let slot = 0;
        while slot < CETerritory.MaxWars() {
            if this.IsWarSlot(slot) { ArrayPush(slots, slot); }
            slot += 1;
        }
        return slots;
    }

    // An array is counted or searched through a local, never straight off the call that
    // made it: redscript gets that wrong when it runs.
    public func WarCount() -> Int32 {
        let wars = this.GetWars();
        return ArraySize(wars);
    }

    public func WarCountOf(gang: String) -> Int32 {
        let wars = this.WarsOf(gang);
        return ArraySize(wars);
    }

    public func IsWarOn() -> Bool { return this.WarCount() > 0; }
    public func GetWarA(slot: Int32) -> String { return this.GangFrom(this.WarKey("a", slot)); }
    public func GetWarB(slot: Int32) -> String { return this.GangFrom(this.WarKey("b", slot)); }
    public func GetWarScore(slot: Int32) -> Int32 { return this.GetFact(this.WarKey("score", slot)); }
    public func GetWarDays(slot: Int32) -> Int32 { return Max(this.GetFact(this.WarKey("end", slot)) - 1 - this.GetDay(), 0); }

    // Who V is with in that war: 0 nobody, 1 gang A, 2 gang B, 3 arming both.
    public func GetWarSide(slot: Int32) -> Int32 { return this.GetFact(this.WarKey("side", slot)); }

    // V has a side, or sells to both, in some war.
    public func HasWarSide() -> Bool {
        for slot in this.GetWars() {
            if this.GetWarSide(slot) != 0 { return true; }
        }
        return false;
    }

    // The wars a gang is in.
    public func WarsOf(gang: String) -> array<Int32> {
        let slots: array<Int32>;
        for slot in this.GetWars() {
            if Equals(this.GetWarA(slot), gang) || Equals(this.GetWarB(slot), gang) { ArrayPush(slots, slot); }
        }
        return slots;
    }

    public func IsAtWar(gang: String) -> Bool { return this.WarCountOf(gang) > 0; }

    // The war between these two, -1 when there is none.
    public func WarBetween(a: String, b: String) -> Int32 {
        for slot in this.WarsOf(a) {
            if Equals(this.GetWarA(slot), b) || Equals(this.GetWarB(slot), b) { return slot; }
        }
        return -1;
    }

    // Who a gang fights in that war.
    public func WarEnemy(slot: Int32, gang: String) -> String {
        return Equals(this.GetWarA(slot), gang) ? this.GetWarB(slot) : this.GetWarA(slot);
    }

    // The war of this gang's in which V has no side yet, -1 when there is none.
    public func OpenWarOf(gang: String) -> Int32 {
        for slot in this.WarsOf(gang) {
            if this.GetWarSide(slot) == 0 { return slot; }
        }
        return -1;
    }

    // Old enemies: their wars come easily and run long.
    public func AreRivals(a: String, b: String) -> Bool {
        let rivals = CETerritory.Rivals();
        return ArrayContains(rivals, a + ":" + b) || ArrayContains(rivals, b + ":" + a);
    }

    public func IsWeakGang(gang: String) -> Bool { return this.GetFact("gweak_" + gang) - 1 > this.GetDay(); }

    // Starts a war between two neighbours, one of which must be mustInvolve when given. Old
    // enemies are the likeliest, and a gang that just lost a war draws its neighbours.
    private func StartWar(mustInvolve: String) -> Bool {
        let free = 0;
        while free < CETerritory.MaxWars() && this.IsWarSlot(free) { free += 1; }
        if free >= CETerritory.MaxWars() { return false; }
        let borders = CETerritory.Borders();
        let pairs: array<String>;
        let index = 0;
        while index < ArraySize(borders) {
            let a = StrBeforeFirst(borders[index], ":");
            let b = StrAfterFirst(borders[index], ":");
            let involved = StrLen(mustInvolve) == 0 || Equals(a, mustInvolve) || Equals(b, mustInvolve);
            let room = this.WarCountOf(a) < CETerritory.WarsPerGang() && this.WarCountOf(b) < CETerritory.WarsPerGang();
            // The two who just stopped do not start again the day after.
            let fresh = !this.IsPairResting(index);
            if involved && room && fresh && !this.IsBroken(a) && !this.IsBroken(b) && this.WarBetween(a, b) < 0 {
                let weight = 1;
                if this.AreRivals(a, b) { weight += CETerritory.WarRivalWeight(); }
                if this.IsWeakGang(a) || this.IsWeakGang(b) { weight += CETerritory.WarWeakWeight(); }
                while weight > 0 {
                    ArrayPush(pairs, borders[index]);
                    weight -= 1;
                }
            }
            index += 1;
        }
        if ArraySize(pairs) == 0 { return false; }
        let chosen = pairs[RandRange(0, ArraySize(pairs))];
        let first = StrBeforeFirst(chosen, ":");
        let second = StrAfterFirst(chosen, ":");
        let old = this.AreRivals(first, second);
        this.SetFact(this.WarKey("a", free), this.GangIndex(first) + 1);
        this.SetFact(this.WarKey("b", free), this.GangIndex(second) + 1);
        this.SetFact(this.WarKey("end", free), this.GetDay() + CETerritory.WarDays() + (old ? CETerritory.WarRivalDays() : 0) + 1);
        this.SetFact(this.WarKey("score", free), 0);
        this.SetFact(this.WarKey("side", free), 0);
        // The next one does not break out the same day.
        this.SetFact("war_cool", Max(this.GetFact("war_cool"), this.GetDay() + CETerritory.WarGap() + 1));
        this.Emit("war_start", first, this.GangIndex(second));
        this.Notify("WAR: the " + this.FindGang(first).name + " and the " + this.FindGang(second).name + (old ? " are at it again." : " are at each other's throats.") + " Pick a side on Endersité, or arm both.");
        return true;
    }

    // Whether two neighbours (their place in Borders) stopped fighting only days ago.
    private func IsPairResting(pair: Int32) -> Bool { return this.GetDay() < this.GetFact("war_rest_" + IntToString(pair)) - 1; }

    private func StopWar(slot: Int32) -> Void {
        if !this.IsWarSlot(slot) { return; }
        let borders = CETerritory.Borders();
        let pair = ArrayFindFirst(borders, this.GetWarA(slot) + ":" + this.GetWarB(slot));
        for name in ["a", "b", "end", "score", "side"] { this.SetFact(this.WarKey(name, slot), 0); }
        if pair >= 0 { this.SetFact("war_rest_" + IntToString(pair), this.GetDay() + CETerritory.WarCooldown() + 1); }
        if !this.IsWarOn() { this.SetFact("war_skirm", 0); }
    }

    private func StopWars() -> Void {
        for slot in this.GetWars() { this.StopWar(slot); }
    }

    public func AddWarScore(slot: Int32, delta: Int32) -> Void {
        if this.IsWarSlot(slot) { this.AddFact(this.WarKey("score", slot), delta); }
    }

    // One day of every war, and maybe a new one. Returns what V earned arming both sides.
    private func RunWar(day: Int32) -> Int32 {
        let income = 0;
        let wars = this.GetWars();
        for slot in wars {
            this.AddWarScore(slot, this.Roll(0.5) ? CETerritory.WarDrift() : -CETerritory.WarDrift());
            if this.GetWarSide(slot) == 3 { income += this.Grow(CETerritory.WarArmsPerDay()); }
            if this.GetFact(this.WarKey("end", slot)) - 1 <= day { this.ResolveWar(slot, day); }
        }
        // The more of them there are, the less likely one more.
        let chance = CETerritory.WarChance() / Cast<Float>(1 + ArraySize(wars));
        if this.GetSettings().gangWars && day >= this.GetFact("war_cool") - 1 && this.Happens(chance) {
            this.StartWar("");
        }
        return income;
    }

    private func ResolveWar(slot: Int32, day: Int32) -> Void {
        let score = this.GetWarScore(slot);
        let aWins = score > 0 || (score == 0 && this.Roll(0.5));
        let winner = aWins ? this.GetWarA(slot) : this.GetWarB(slot);
        let loser = aWins ? this.GetWarB(slot) : this.GetWarA(slot);
        let side = this.GetWarSide(slot);
        let won = this.FindGang(winner).name;
        let lost = this.FindGang(loser).name;
        this.StopWar(slot);
        this.SetPressure(loser, 0);
        this.SetFact("gweak_" + loser, day + CETerritory.WarWeakDays() + 1);
        let backed = 0;   // 1 V stood with the winner, -1 with the loser
        let news = "The " + won + " beat the " + lost + ". The " + lost + " are weak for " + CEFormat.Days(CETerritory.WarWeakDays()) + ".";
        if side == 3 {
            if this.Roll(CETerritory.WarCaughtChance()) {
                this.SetPressure(winner, this.GetPressure(winner) + 30);
                this.SetPressure(loser, 30);
                news += " Both found out who armed the other side.";
            }
        } else if side > 0 && ((side == 1 && aWins) || (side == 2 && !aWins)) {
            this.SetPressure(winner, this.GetPressure(winner) - 40);
            this.GiveMoney(this.Grow(CETerritory.WarReward()));
            this.AddFact("stat_warswon", 1);
            backed = 1;
            news += " They remember who stood with them: E$" + CEFormat.Eddies(this.Grow(CETerritory.WarReward())) + ".";
        } else if side > 0 {
            this.SetPressure(winner, this.GetPressure(winner) + 30);
            news += " You backed the wrong side, and the " + won + " know it.";
            backed = -1;
        }
        this.Emit("war_end", winner, backed);
        this.Notify(news);
    }

    public func GetWarBackCost() -> Int32 { return this.Price(CETerritory.WarBackCost()); }

    // Backs a gang in the war of theirs V has no side in yet.
    public func BackGang(gang: String) -> String {
        if !this.IsAtWar(gang) { return this.Fail("They are not at war"); }
        let slot = this.OpenWarOf(gang);
        if slot < 0 { return this.Fail("You already picked your side"); }
        return this.BackGangIn(slot, gang);
    }

    public func BackGangAgainst(gang: String, enemy: String) -> String {
        let slot = this.WarBetween(gang, enemy);
        if slot < 0 { return this.Fail("They are not at war"); }
        return this.BackGangIn(slot, gang);
    }

    public func BackGangIn(slot: Int32, gang: String) -> String {
        if !this.IsWarSlot(slot) || !Equals(this.GetWarA(slot), gang) && !Equals(this.GetWarB(slot), gang) { return this.Fail("They are not at war"); }
        if this.GetWarSide(slot) != 0 { return this.Fail("You already picked your side"); }
        if !this.TakeMoney(this.GetWarBackCost()) { return this.Fail("Not enough eddies"); }
        let isA = Equals(this.GetWarA(slot), gang);
        let enemy = this.WarEnemy(slot, gang);
        this.SetFact(this.WarKey("side", slot), isA ? 1 : 2);
        this.AddWarScore(slot, isA ? CETerritory.WarBackScore() : -CETerritory.WarBackScore());
        this.SetPressure(gang, this.GetPressure(gang) - 20);
        this.SetPressure(enemy, this.GetPressure(enemy) + 15);
        // The amount says against whom: a gang can be in two wars.
        this.Emit("war_backed", gang, this.GangIndex(enemy) + 1);
        this.Notify("You are with the " + this.FindGang(gang).name + ". Their fights are on your map: every " + this.FindGang(enemy).name + " who drops helps.");
        return "";
    }

    // Who a "war_backed" event says the gang was backed against: its amount is that gang's
    // number, and without one it is whoever they fight.
    public func BackedAgainst(gang: String, amount: Int32) -> String {
        let list = this.GetGangs();
        if amount > 0 && amount <= ArraySize(list) { return list[amount - 1].id; }
        let wars = this.WarsOf(gang);
        return ArraySize(wars) > 0 ? this.WarEnemy(wars[0], gang) : "";
    }

    // Sells to both sides of the first war V has no side in.
    public func ArmBothSides() -> String {
        for slot in this.GetWars() {
            if this.GetWarSide(slot) == 0 { return this.ArmBoth(slot); }
        }
        return this.Fail(this.IsWarOn() ? "You already picked your side" : "Nobody is at war");
    }

    public func ArmBoth(slot: Int32) -> String {
        if !this.IsWarSlot(slot) { return this.Fail("Nobody is at war"); }
        if this.GetWarSide(slot) != 0 { return this.Fail("You already picked your side"); }
        this.SetFact(this.WarKey("side", slot), 3);
        this.Notify("Both sides are buying from you: E$" + CEFormat.Eddies(this.Grow(CETerritory.WarArmsPerDay())) + " a day while it lasts. Pray they never compare notes.");
        return "";
    }

    // Today's street fight: a racket spot on the turf of a gang at war, "" when there is none.
    public func GetWarSite() -> String {
        if !this.IsWarOn() || this.GetFact("war_skirm") - 1 >= this.GetDay() { return ""; }
        let list: array<String>;
        for b in this.GetBusinesses() {
            if this.IsAtWar(b.gang) && this.HasLocation(b.id) && !this.IsHeld(b.id) && !this.IsUnderSiege(b.id) && !Equals(this.GetLieutenantAt(), b.id) { ArrayPush(list, b.id); }
        }
        let n = ArraySize(list);
        if n == 0 { return ""; }
        return list[this.GetDay() % n];
    }

    // Which war a street fight at that racket belongs to: one of the wars of the gang whose
    // turf it is, -1 when they have none.
    public func WarAt(racket: String) -> Int32 {
        let b = this.FindBusiness(racket);
        if !IsDefined(b) { return -1; }
        let wars = this.WarsOf(b.gang);
        let n = ArraySize(wars);
        return n == 0 ? -1 : wars[this.GetDay() % n];
    }

    // The day's street fight has been staged.
    public func MarkSkirmish() -> Void { this.SetFact("war_skirm", this.GetDay() + 1); }

    // ---- the story ---------------------------------------------------------

    // 0 before it starts, 1-5 the current chapter, 6 when it is over.
    public func GetChapter() -> Int32 { return this.GetFact("story"); }
    // False while the chapter waits for V to reach its rank.
    public func IsChapterOpen() -> Bool { return this.GetFact("story_step") > 0; }

    // The Heist, or the quest after it, is finished in this save.
    public func IsHeistDone() -> Bool {
        let quests = GameInstance.GetQuestsSystem(this.GetGameInstance());
        return quests.GetFactStr("q005_done") > 0 || quests.GetFactStr("q101_done") > 0;
    }

    public func GetStoryGang() -> String { return this.GangFrom("story_g"); }

    // ---- the account on Endersité ----------------------------------------------

    // Somebody has vouched for V, or V was running rackets before accounts were a thing.
    public func HasAccount() -> Bool {
        return this.GetFact("acct") > 0 || CEStanding.Started(this) || this.GetBig("stat_earned") > Cast<Int64>(0);
    }

    // The key V was sent: the same in every text and on every page of one save.
    public func AccountKey() -> String {
        let h = this.Hash(7, 733);
        return IntToString(1000 + h % 9000) + "-" + IntToString(1000 + (h / 13) % 9000);
    }

    // After Konpeki the fixer vouches for V, and says so over a secure line. An empire from before
    // this was built keeps its account, without the text.
    public func AccountTick() -> Void {
        if this.GetFact("acct") > 0 { return; }
        let old = this.HasAccount();
        if !old && !this.GetSettings().storyAnytime && !this.IsHeistDone() { return; }
        this.SetFact("acct", 1);
        if !old { CEPhone.Send(this, CEPhoneFeature.Welcome(), 0, 0); }
    }

    public func StoryTick() -> Void {
        if !this.GetSettings().storyEnabled { return; }
        let chapter = this.GetChapter();
        if chapter == 0 {
            if this.GetSettings().storyAnytime || this.IsHeistDone() { this.SetFact("story", 1); }
            return;
        }
        if chapter > CEStory.Chapters() { return; }
        if !this.IsChapterOpen() {
            if this.GetRank() >= chapter - 1 { this.OpenChapter(chapter); }
            return;
        }
        if chapter == 3 && !this.IsWarOn() && this.GetStat("warswon") <= this.GetFact("story_mark") && this.GetDay() >= this.GetFact("war_cool") - 1 {
            this.StartWar(this.TopGang());
        }
        if this.IsChapterDone(chapter) { this.FinishChapter(chapter); }
    }

    // The gang with the most pressure on V, among those whose turf V works.
    private func TopGang() -> String {
        let best = "";
        let most = -1;
        for g in this.GetGangs() {
            if this.GetTurfCount(g.id) > 0 && !this.IsBroken(g.id) && this.GetPressure(g.id) > most {
                most = this.GetPressure(g.id);
                best = g.id;
            }
        }
        return best;
    }

    private func OpenChapter(chapter: Int32) -> Void {
        if chapter == 2 {
            let gang = this.TopGang();
            if StrLen(gang) == 0 { return; }   // no racket right now: wait for one
            this.SetFact("story_g", this.GangIndex(gang) + 1);
            this.SetFact("story_hits", 0);
            this.SetFact("story_wait", 0);
        } else if chapter == 3 {
            this.SetFact("story_mark", this.GetStat("warswon"));
            this.SetFact("war_cool", 0);
        } else if chapter == 4 {
            this.SetFact("heat", Min(this.GetHeat() + CEStory.CrackdownHeat(), CEConfig.HeatMax()));
            this.SetFact("crackdown", this.GetDay() + CEStory.CrackdownDays() + 1);
        } else if chapter == 5 {
            this.SetFact("story_mark", this.GetStat("broken"));
        }
        this.SetFact("story_step", 1);
        this.Notify(CEStory.Fixer() + ": chapter " + IntToString(chapter) + ", \"" + CEStory.Title(chapter) + "\". Read it on Endersité.");
    }

    public func IsChapterDone(chapter: Int32) -> Bool {
        switch chapter {
            case 1: return this.GetEmpireSize() > 0;
            case 2: return this.GetFact("story_hits") >= CEStory.LieutenantVisits();
            case 3: return this.GetStat("warswon") > this.GetFact("story_mark");
            case 4: return this.GetHeat() < CEStory.CoolHeat() && this.BestControl() >= 2;
            case 5: return this.GetStat("broken") > this.GetFact("story_mark");
        }
        return false;
    }

    private func FinishChapter(chapter: Int32) -> Void {
        this.GiveMoney(this.Grow(CEStory.Reward(chapter)));
        if chapter == 2 { this.SetPressure(this.GetStoryGang(), this.GetPressure(this.GetStoryGang()) - 50); }
        if chapter == 4 { this.SetFact("crackdown", 0); }
        this.SetFact("story", chapter + 1);
        this.SetFact("story_step", 0);
        this.Notify("\"" + CEStory.Title(chapter) + "\" is done. " + CEStory.Fixer() + " wired you E$" + CEFormat.Eddies(this.Grow(CEStory.Reward(chapter))) + "." + (chapter == CEStory.Chapters() ? " Night City is yours." : ""));
    }

    public func GetEmpireSize() -> Int32 {
        let owned = this.OwnedAll();
        return ArraySize(owned);
    }

    // What the current chapter asks for, in one line.
    public func GetStoryGoal() -> String {
        let chapter = this.GetChapter();
        if chapter == 0 { return "The story starts after The Heist."; }
        if chapter > CEStory.Chapters() { return "The story is over. The city is yours."; }
        if !this.IsChapterOpen() {
            let names = CEConfig.RankNames();
            let need = names[chapter - 1];
            return this.GetRank() >= chapter - 1 ? "Run a racket to hear more." : "Reach the rank of " + need + " to hear more.";
        }
        switch chapter {
            case 1: return "Take over any racket.";
            case 2:
                let at = this.GetLieutenantAt();
                let who = CEStory.Lieutenant(this.GetStoryGang());
                let tally = " (" + IntToString(this.GetFact("story_hits")) + "/" + IntToString(CEStory.LieutenantVisits()) + ")";
                if StrLen(at) > 0 { return "Beat " + who + " and crew at the " + this.PlaceName(at) + tally + ". It's on your map."; }
                if this.GetFact("story_wait") - 1 > this.GetDay() { return who + " is licking their wounds" + tally + ". They'll be back in " + CEFormat.Days(this.GetFact("story_wait") - 1 - this.GetDay()) + "."; }
                return who + " is looking for one of your rackets that has a spot on the map" + tally + ".";
            case 3:
                if !this.IsWarOn() { return "Wait for the next gang war, back a side and win it."; }
                return !this.HasWarSide() ? "Pick a side in a war (City, War)." : "See your side through the war. Their fights are on your map.";
            case 4: return "Get heat under " + IntToString(CEStory.CoolHeat()) + " (now " + IntToString(this.GetHeat()) + ") while running most of a district.";
        }
        if this.IsStrongholdOpen() { return "Storm the " + this.PlaceName("stronghold") + "."; }
        return this.BestControl() >= 3 ? "Open the assault on the stronghold (City, War)." : "Run every racket in one district, then storm the gang's stronghold there.";
    }

    // The racket where chapter 2's lieutenant is waiting for V, "" when nowhere.
    public func GetLieutenantAt() -> String {
        if !this.GetSettings().storyEnabled || this.GetChapter() != 2 || !this.IsChapterOpen() { return ""; }
        if this.GetFact("story_hits") >= CEStory.LieutenantVisits() || this.GetFact("story_wait") - 1 > this.GetDay() { return ""; }
        let any = "";
        for b in this.OwnedAll() {
            if this.HasLocation(b.id) && !this.IsUnderSiege(b.id) {
                if Equals(b.gang, this.GetStoryGang()) { return b.id; }
                if StrLen(any) == 0 { any = b.id; }
            }
        }
        return any;
    }

    // Reported by the world layer when the lieutenant and crew are down.
    public func ReportLieutenant() -> Void {
        if this.GetChapter() != 2 || !this.IsChapterOpen() { return; }
        this.AddFact("story_hits", 1);
        if this.GetFact("story_hits") < CEStory.LieutenantVisits() {
            this.SetFact("story_wait", this.GetDay() + CEStory.LieutenantRestDays() + 1);
            this.Notify("A ripperdoc owes " + CEStory.Lieutenant(this.GetStoryGang()) + " a favour. They'll be back.");
        } else {
            this.Notify(CEStory.Lieutenant(this.GetStoryGang()) + " won't be coming back.");
        }
        this.StoryTick();
    }

    public func IsCrackdown() -> Bool { return this.GetFact("crackdown") - 1 > this.GetDay(); }

    // Hired crew who could come along to an assault.
    public func GetReadyCrew() -> Int32 {
        let n = 0;
        for c in this.GetCrew() {
            if this.IsHired(c.id) && this.GetFact("crewback_" + c.id) <= 0 { n += 1; }
        }
        return n;
    }

    // Testing: start a war now, or end the one under way today.
    public func DebugWar() -> String {
        if this.IsWarOn() {
            for slot in this.GetWars() { this.ResolveWar(slot, this.GetDay()); }
            return "";
        }
        return this.StartWar("") ? "" : this.Fail("No two gangs left to fight");
    }

    // Testing: one more war beside those there are.
    public func DebugAnotherWar() -> String {
        return this.StartWar("") ? "" : this.Fail("No room for another war");
    }

    // Testing: complete the current chapter, whatever its goal or rank.
    public func DebugStory() -> String {
        let chapter = this.GetChapter();
        if chapter > CEStory.Chapters() { return this.Fail("The story is over"); }
        if chapter == 0 {
            this.SetFact("story", 1);
        } else if !this.IsChapterOpen() {
            this.OpenChapter(chapter);
            if !this.IsChapterOpen() { return this.Fail("Run a racket first"); }
        } else {
            this.FinishChapter(chapter);
        }
        return "";
    }

    // Testing: open a stronghold in the district V is in.
    public func DebugStronghold() -> String {
        let chain = this.GetPlayerDistrictChain();
        for b in this.GetBusinesses() {
            if StrContains(chain, CETerritory.EnumOf(b.district)) && !this.IsBroken(b.gang) { return this.OpenStronghold(b.gang, b.district); }
        }
        return this.Fail("No gang to storm here");
    }

    // Income per day from open rackets, after boosts and the fixer's cut.
    public func GetPerDay() -> Int32 {
        let total = 0;
        for b in this.OwnedOpen() {
            total = CEScale.Sum(total, this.DayIncome(b));
        }
        if this.IsHired("june") {
            total = CEScale.Whole(Cast<Float>(total) * (1.0 + CEConfig.FixerIncomeBonus() + (this.IsLoyal("june") ? 0.05 : 0.0)));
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
            if earned >= this.RankAt(i) { rank = i; }
            i += 1;
        }
        return rank;
    }

    public func GetRankName() -> String {
        let names = CEConfig.RankNames();
        return names[this.GetRank()];
    }

    // Lifetime earnings needed for the next rank; -1 at the top.
    public func GetNextRankAt() -> Int32 {
        return this.RankAt(this.GetRank() + 1);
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
        return this.Modify("tribute_cost", gang, this.PriceOn(gang, CEConfig.TributeBase() + CEConfig.TributePerPressure() * this.GetPressure(gang)));
    }

    // Owned rackets on a gang's turf.
    public func GetTurfCount(gang: String) -> Int32 {
        let n = 0;
        for b in this.GetBusinesses() {
            if Equals(b.gang, gang) && this.IsOwned(b.id) { n += 1; }
        }
        return n;
    }

    public func SetPressure(gang: String, value: Int32) -> Void {
        if this.IsBroken(gang) { value = 0; }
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

    // True while recovering from a failed job rather than out on one. Whoever is away for
    // another reason (lent, sent, held) has the same day in crewout_ as in crewback_; a later
    // absence has a later day, so an old crewout_ means nothing. Whoever is freed early
    // has to have it cleared (CETrouble.Clear).
    public func IsInjured(id: String) -> Bool {
        let back = this.GetFact("crewback_" + id);
        return back > 0 && this.GetFact("crewjob_" + id) == 0 && this.GetFact("crewout_" + id) != back;
    }

    // Free for jobs: hired, at home and not posted as a guard.
    public func IsFree(id: String) -> Bool {
        return this.IsHired(id) && this.GetFact("crewback_" + id) <= 0 && this.GetFact("crewpost_" + id) <= 0;
    }

    // True while out on a strike against a gang rather than a board job.
    public func IsStriking(id: String) -> Bool {
        return this.GetFact("strike_" + id) > 0 && this.GetFact("crewback_" + id) > 0;
    }

    public func InjuryDays() -> Int32 {
        return CEConfig.InjuryDays() - (this.HasEmpireUpgrade(3) ? 1 : 0);
    }

    public func HiredCount() -> Int32 {
        let n = 0;
        for c in this.GetCrew() {
            if this.IsHired(c.id) { n += 1; }
        }
        return n;
    }

    // ---- clean money --------------------------------------------------------

    // Takings can go through the books instead of into the bankroll: a cut is
    // lost, the rest comes back clean after two days. Officials and the
    // headquarters are paid for in clean money only.
    public static func NeedClean() -> String { return "Not enough clean money. Launder takings first (Empire > Books on Endersité)"; }
    public func GetClean() -> Int32 { return CrimeEmpireSystem.Small(this.GetBig("clean")); }
    public func GetWashing() -> Int32 { return this.GetFact("wash_amt"); }
    public func WashDaysLeft() -> Int32 { return Max(this.GetFact("wash_end") - this.GetDay(), 0); }

    private func WashFronts() -> Int32 {
        let n = 0;
        for b in this.OwnedAll() {
            if this.HasUpgrade(b.id, 6) { n += 1; }
        }
        return n;
    }

    // Percent lost, and the most one batch can hold: more fronts, better terms.
    public func WashCut() -> Int32 { return Max(this.Modify("wash_cut", "", Max(CEConfig.WashCut() - 5 * this.WashFronts(), CEConfig.WashCutMin())), 2); }
    public func WashCap() -> Int32 { return this.Grow(CEConfig.WashCap() + CEConfig.WashCapPerFront() * this.WashFronts()); }
    public func WashMin() -> Int32 { return this.Grow(CEConfig.WashMin()); }

    public func Wash() -> String {
        if this.GetWashing() > 0 { return this.Fail("The books are busy with the last batch"); }
        let amount = Min(this.GetTakings(), this.WashCap());
        if amount < this.WashMin() { return this.Fail("Not worth it for less than E$" + CEFormat.Eddies(this.WashMin())); }
        let back = amount - this.Percent(amount, this.WashCut());
        this.SetTakings(this.GetTakings() - amount);
        this.SetFact("wash_amt", back);
        this.SetFact("wash_end", this.GetDay() + CEConfig.WashDays());
        this.Notify("E$" + CEFormat.Eddies(amount) + " went into the books. E$" + CEFormat.Eddies(back) + " comes out clean in " + CEFormat.Days(CEConfig.WashDays()) + ".");
        return "";
    }

    public func WithdrawClean() -> String {
        let clean = this.GetClean();
        if clean <= 0 { return this.Fail("Nothing clean to draw"); }
        if !this.GiveMoney(clean) { return this.Fail("Could not hand over the eddies"); }
        this.SetClean(0);
        this.Notify("Drew E$" + CEFormat.Eddies(clean) + ", clean as rain");
        return "";
    }

    public func TakeClean(amount: Int32) -> Bool {
        if this.GetClean() < amount { return false; }
        this.AddBig("clean", -amount);
        return true;
    }

    public func GetOfficials() -> array<ref<CEUpgrade>> { return CEConfig.Officials(); }
    public func HasOfficial(bit: Int32) -> Bool { return (this.GetFact("officials") & CEConfig.Bit(bit)) != 0; }
    public func OfficialWage(o: ref<CEUpgrade>) -> Int32 { return this.Waged(this.Grow(o.upkeep)); }
    public func OfficialPrice(o: ref<CEUpgrade>) -> Int32 { return this.Price(o.price); }

    public func BuyOfficial(bit: Int32) -> String {
        for o in this.GetOfficials() {
            if o.bit == bit {
                if this.HasOfficial(bit) { return this.Fail("Already on the payroll"); }
                if !this.TakeClean(this.OfficialPrice(o)) { return this.Fail(CrimeEmpireSystem.NeedClean()); }
                this.SetFact("officials", this.GetFact("officials") | CEConfig.Bit(bit));
                this.Notify("On the payroll: " + o.name);
                return "";
            }
        }
        return this.Fail("Unknown official");
    }

    public func DropOfficial(bit: Int32) -> String {
        if !this.HasOfficial(bit) { return this.Fail("Not on the payroll"); }
        this.SetFact("officials", this.GetFact("officials") & ~CEConfig.Bit(bit));
        this.Notify("Off the payroll. They'll remember you kindly.");
        return "";
    }

    // One day of the books. Returns the heat it adds.
    private func RunMoney(day: Int32) -> Int32 {
        let washing = this.GetWashing();
        if washing > 0 && day >= this.GetFact("wash_end") {
            this.SetFact("wash_amt", 0);
            this.AddBig("clean", washing);
            this.AddBig("stat_washed", washing);
            this.Notify("E$" + CEFormat.Eddies(washing) + " came out clean");
        }
        let heat = 0;
        for o in this.GetOfficials() {
            if this.HasOfficial(o.bit) && !this.TakeClean(this.OfficialWage(o)) {
                this.SetFact("officials", this.GetFact("officials") & ~CEConfig.Bit(o.bit));
                heat += CEConfig.OfficialUnpaidHeat();
                this.Notify(o.name + ": the envelope was empty. They talked. Heat +" + IntToString(CEConfig.OfficialUnpaidHeat()));
            }
        }
        return heat;
    }

    // ---- headquarters -------------------------------------------------------

    // One racket, in a district V controls, built up in three steps. Its
    // benefits stop while a gang holds it, and losing it costs a step.
    public func GetBase() -> String {
        let index = this.GetFact("base_id") - 1;
        let list = this.AllBusinesses();
        return index >= 0 && index < ArraySize(list) && this.GetLevel(list[index].id) > 0 ? list[index].id : "";
    }

    // Steps built, whoever holds the place.
    public func GetBaseSteps() -> Int32 { return StrLen(this.GetBase()) > 0 ? this.GetFact("base_lvl") : 0; }

    // Steps V gets the benefit of.
    public func BaseLevel() -> Int32 {
        let id = this.GetBase();
        return StrLen(id) > 0 && this.IsOwned(id) ? this.GetFact("base_lvl") : 0;
    }

    public func BaseCost() -> Int32 {
        let steps = this.GetBaseSteps();
        return steps >= 3 ? -1 : this.Price(CEConfig.BaseCost() * (steps == 0 ? 1 : 2 * steps));
    }

    public func CanBeBase(id: String) -> Bool {
        let b = this.FindBusiness(id);
        return IsDefined(b) && this.IsOwned(id) && this.GetControl(b.district) >= 2;
    }

    public func FoundBase(id: String) -> String {
        if StrLen(this.GetBase()) > 0 { return this.Fail("You already have a headquarters"); }
        if !this.CanBeBase(id) { return this.Fail("It has to be yours, in a district you control"); }
        this.SetFact("base_lvl", 0);
        if !this.TakeClean(this.Price(CEConfig.BaseCost())) { return this.Fail(CrimeEmpireSystem.NeedClean()); }
        this.SetFact("base_id", this.BusinessIndex(id) + 1);
        this.SetFact("base_lvl", 1);
        this.Notify("The " + this.FindBusiness(id).name + " is your headquarters now");
        return "";
    }

    public func BuildBase() -> String {
        let cost = this.BaseCost();
        if this.BaseLevel() == 0 { return this.Fail("You have no headquarters to build on"); }
        if cost < 0 { return this.Fail("There is nothing left to build"); }
        if !this.TakeClean(cost) { return this.Fail(CrimeEmpireSystem.NeedClean()); }
        this.AddFact("base_lvl", 1);
        this.Notify("Headquarters: " + CEConfig.BaseStep(this.BaseLevel()));
        return "";
    }

    // ---- loyalty -----------------------------------------------------------

    // loyal_ holds loyalty + 1, so 0 means never set.
    public func GetLoyalty(id: String) -> Int32 {
        let stored = this.GetFact("loyal_" + id);
        return stored > 0 ? stored - 1 : CEConfig.LoyaltyStart();
    }

    public func AddLoyalty(id: String, delta: Int32) -> Void {
        this.SetFact("loyal_" + id, Clamp(this.GetLoyalty(id) + delta, 0, 100) + 1);
    }

    public func IsLoyal(id: String) -> Bool { return this.IsHired(id) && this.GetLoyalty(id) >= CEConfig.LoyaltyLoyal(); }
    public func IsRestless(id: String) -> Bool { return this.IsHired(id) && this.GetLoyalty(id) < CEConfig.LoyaltyRestless(); }

    // What a crew member brings to a job, a strike or a guard post today.
    public func SkillOf(c: ref<CECrew>) -> Int32 {
        let skill = c.skill;
        if this.IsLoyal(c.id) {
            skill += CEConfig.LoyalSkill();
        } else if this.IsRestless(c.id) {
            skill = Max(skill - CEConfig.LoyalSkill(), 0);
        }
        return this.Modify("skill", c.id, skill);
    }

    public func BonusCost(c: ref<CECrew>) -> Int32 { return this.WageOf(c) * CEConfig.BonusWages(); }
    public func CanBonus(id: String) -> Bool { return this.IsHired(id) && this.GetLoyalty(id) < 100 && this.GetFact("bonus_" + id) != this.GetDay() + 1; }

    public func PayBonus(id: String) -> String {
        let c = this.FindCrew(id);
        if !IsDefined(c) || !this.IsHired(id) { return this.Fail("Not on the crew"); }
        if !this.CanBonus(id) { return this.Fail("One bonus a day is plenty"); }
        if !this.TakeMoney(this.BonusCost(c)) { return this.Fail("Not enough eddies"); }
        this.SetFact("bonus_" + id, this.GetDay() + 1);
        this.AddLoyalty(id, CEConfig.LoyaltyBonus());
        this.Notify(c.name + " won't forget that");
        return "";
    }

    // A restless crew member's day: they skim, and now and then sell V out.
    // Returns the takings left.
    private func RunRestless(c: ref<CECrew>, day: Int32, takings: Int32) -> Int32 {
        if !this.IsRestless(c.id) { return takings; }
        let skim = Cast<Int32>(Cast<Float>(takings) * CEConfig.SkimShare());
        if this.GetFact("crewback_" + c.id) <= 0 && this.Happens(CEConfig.BetrayChance()) {
            let worst: ref<CEGang> = null;
            for g in this.GetGangs() {
                if !this.IsBroken(g.id) && (!IsDefined(worst) || this.GetPressure(g.id) > this.GetPressure(worst.id)) { worst = g; }
            }
            if IsDefined(worst) {
                for b in this.OwnedAll() {
                    if Equals(b.gang, worst.id) { this.SetFact("weak_" + b.id, day + CEConfig.WeakDays() + 1); }
                }
                this.SetPressure(worst.id, this.GetPressure(worst.id) + 25);
                this.Emit("crew_gone", c.id, 2);
                this.Dismiss(c.id);
                this.Notify(c.name + " sold you out to the " + worst.name + ". They know every lock you have.");
                return takings - skim;
            }
        }
        if skim > 0 { this.Notify("The count is E$" + CEFormat.Eddies(skim) + " short. " + c.name + " won't look at you."); }
        return takings - skim;
    }

    // Jobs

    public func Hash(day: Int32, salt: Int32) -> Int32 {
        let h = (day * 7919 + salt * 6271 + 13) % 100003;
        return h < 0 ? -h : h;
    }

    public func MakeJob(day: Int32, slot: Int32) -> ref<CEJob> {
        let h = this.Hash(day, slot);
        let gangs = this.GetGangs();
        let businesses = this.GetBusinesses();
        if ArraySize(businesses) == 0 { businesses = this.AllBusinesses(); }
        let gang = gangs[(h / 7) % ArraySize(gangs)];
        let place = businesses[(h / 13) % ArraySize(businesses)];
        let scale = (h / 31) % 6;

        let j = new CEJob();
        j.day = day;
        j.slot = slot;
        j.kind = h % 4;
        if j.kind != 0 {
            j.district = place.district;
            j.turf = place.gang;
        }
        if j.kind == 0 {
            j.title = (Equals(gang.id, "animals") || Equals(gang.id, "aldecaldos") ? "Hit an " : "Hit a ") + gang.name + " stash";
            j.turf = gang.id;
            for b in businesses {
                if StrLen(j.district) == 0 && Equals(b.gang, gang.id) { j.district = b.district; }
            }
            // A gang without a racket of its own keeps its stashes where it lives.
            if StrLen(j.district) == 0 { j.district = CEConfig.HomeOf(gang.id); }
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
        j.payout = this.Grow(j.payout);
        if (j.kind == 1 || j.kind == 3) && this.HasEmpireUpgrade(4) {
            j.payout += j.payout / 4;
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
        return Clamp(100 - job.risk + this.SkillOf(crew) + bonus, 10, 95);
    }

    // The free crew member with the best odds, or null.
    public func BestFreeCrew() -> ref<CECrew> {
        let best: ref<CECrew>;
        for c in this.GetCrew() {
            if this.IsFree(c.id) && (!IsDefined(best) || this.SkillOf(c) > this.SkillOf(best)) {
                best = c;
            }
        }
        return best;
    }

    // The best at guarding, which is not the most skilled: Brick, if free.
    public func BestFreeGuard() -> ref<CECrew> {
        let best: ref<CECrew>;
        for c in this.GetCrew() {
            if this.IsFree(c.id) && (!IsDefined(best) || this.GuardWorth(c) > this.GuardWorth(best)) { best = c; }
        }
        return best;
    }

    // ---- jobs V does in person ----------------------------------------------

    // One at a time: a contract from the board that V does on the street. It
    // pays half again as much as sending crew.
    // my_job is the job's day * 10 + slot + 1; my_end the day it runs out.
    public func MyJobCode() -> Int32 { return this.GetFact("my_job"); }
    public func HasMyJob() -> Bool { return this.GetFact("my_job") > 0; }

    public func GetMyJob() -> ref<CEJob> {
        let code = this.GetFact("my_job") - 1;
        return code < 0 ? null : this.MakeJob(code / 10, code % 10);
    }

    public func MyJobPay(job: ref<CEJob>) -> Int32 { return job.payout + job.payout / 2; }
    public func MyJobDaysLeft() -> Int32 { return Max(this.GetFact("my_end") - this.GetDay(), 0); }
    public func GetMyJobDrop() -> Vector4 { return this.PosFrom("mybx", "myby", "mybz"); }

    // Where the job's car or shipment goes, for messages.
    public func MyJobDropName() -> String {
        let index = this.GetFact("my_drop") - 1;
        let list = this.AllBusinesses();
        return index >= 0 && index < ArraySize(list) ? "your " + list[index].name : "the drop";
    }

    // V can only be sent into Dogtown once V can get in and out of it.
    private func KnowsDogtown() -> Bool {
        return this.DistrictOwned("Dogtown") > 0 || StrContains(this.GetPlayerDistrictChain(), "Dogtown");
    }

    // Every fast-travel point in the zone ("" for anywhere outside Dogtown) that
    // is not at a racket.
    public func SpotsIn(zone: String) -> array<ref<CESpot>> {
        let fit: array<ref<CESpot>>;
        if ArraySize(this.m_spots) == 0 { this.LoadSpots(); }
        for spot in this.m_spots {
            let there = StrLen(zone) == 0 ? !StrContains(spot.chain, "Dogtown") : StrContains(spot.chain, zone);
            if there && !this.SpotTaken("", spot.pos) { ArrayPush(fit, spot); }
        }
        return fit;
    }

    // A fast-travel point for a job: in the zone ("" for anywhere outside
    // Dogtown), away from V's rackets and at least minDistance from a point.
    public func JobSpot(zone: String, away: Vector4, minDistance: Float, pick: Int32) -> ref<CESpot> {
        let fit: array<ref<CESpot>>;
        let there = this.SpotsIn(zone);
        for spot in there {
            if Vector4.Distance(spot.pos, away) >= minDistance { ArrayPush(fit, spot); }
        }
        if ArraySize(fit) == 0 { return null; }
        return fit[pick % ArraySize(fit)];
    }

    public func TakeJobMyself(slot: Int32) -> String {
        if slot < 0 || slot >= this.JobsPerDay() { return this.Fail("Unknown job"); }
        if this.IsJobTaken(slot) { return this.Fail("Already taken"); }
        if this.HasMyJob() { return this.Fail("Finish the job you have first"); }
        let player = this.Player();
        if !IsDefined(player) { return this.Fail("Not now"); }
        let day = this.GetDay();
        let job = this.MakeJob(day, slot);
        if Equals(job.district, "Dogtown") && job.kind != 2 && !this.KnowsDogtown() { return this.Fail("You'd need a way into Dogtown first"); }
        this.LoadSpots();
        let pick = this.Hash(day, slot + 50);
        let here = player.GetWorldPosition();
        let zone = job.kind == 2 ? "" : CETerritory.EnumOf(job.district);
        let start = this.JobSpot(zone, here, 150.0, pick);
        if !IsDefined(start) { start = this.JobSpot(zone, here, 0.0, pick); }
        if !IsDefined(start) { return this.Fail("Nobody knows a good place for that yet"); }
        let drop = start.pos;
        let dropAt = 0;
        if job.kind == 3 {
            // A boosted car goes to the nearest racket of V's in the district.
            let best = 100000.0;
            let index = 0;
            for b in this.GetBusinesses() {
                index += 1;
                if this.IsOwned(b.id) && this.HasLocation(b.id) && Equals(b.district, job.district) {
                    let d = Vector4.Distance(this.GetLocation(b.id), start.pos);
                    if d > 150.0 && d < best {
                        best = d;
                        drop = this.GetLocation(b.id);
                        dropAt = index;
                    }
                }
            }
        }
        if (job.kind == 1 || job.kind == 3) && dropAt == 0 {
            let other = this.JobSpot(zone, start.pos, 250.0, pick / 7);
            if !IsDefined(other) { return this.Fail("Nowhere to take it in " + job.district); }
            drop = other.pos;
        }
        this.StartMyJob(slot, start.pos, drop, dropAt);
        this.Notify("You're on it: " + job.title + ". Go to " + start.name + ".");
        return "";
    }

    private func StartMyJob(slot: Int32, start: Vector4, drop: Vector4, dropAt: Int32) -> Void {
        let day = this.GetDay();
        this.SetFact("jobtaken_" + IntToString(slot), day + 1);
        this.SetFact("my_job", day * 10 + slot + 1);
        this.SetFact("mycut", CECut.ForJob(this, slot) + 1);       // the cut this job had on the board goes with it
        this.SetFact("my_end", day + CEConfig.MyJobDays());
        this.SetFact("my_drop", dropAt);
        this.SetFact("myax", RoundF(start.X * 10.0));
        this.SetFact("myay", RoundF(start.Y * 10.0));
        this.SetFact("myaz", RoundF(start.Z * 10.0));
        this.SetFact("mybx", RoundF(drop.X * 10.0));
        this.SetFact("myby", RoundF(drop.Y * 10.0));
        this.SetFact("mybz", RoundF(drop.Z * 10.0));
    }

    // clean: nobody died who shouldn't have (only matters for a witness).
    public func FinishMyJob(clean: Bool) -> Void {
        let job = this.GetMyJob();
        if !IsDefined(job) { return; }
        this.SetFact("my_job", 0);
        CEJournal.Say(this, "job", true);
        let pay = this.MyJobPay(job);
        let pocket = this.BankWithCut(pay, CECut.OfMine(this));
        this.SetFact("mycut", 0);
        this.AddBig("stat_earned", pay);
        this.AddFact("stat_jobsok", 1);
        this.AddHeat(clean ? job.heat : CEConfig.DeadWitnessHeat());
        if StrLen(job.gang) > 0 {
            this.SetPressure(job.gang, this.GetPressure(job.gang) - CEConfig.StashHitPressureDrop());
            this.Emit("stash_hit", job.gang, 1);
        }
        if !clean {
            this.Notify("The witness is dead, and now there's a murder to look into. Heat +" + IntToString(CEConfig.DeadWitnessHeat()));
        } else {
            this.Notify("Done: " + job.title + (pay > 0 ? ", E$" + CEFormat.Eddies(pay) + " to the bankroll" + CECut.Kept(pocket) : ", heat " + IntToString(job.heat)));
        }
        this.CheckRank();
    }

    public func FailMyJob(why: String) -> Void {
        let job = this.GetMyJob();
        if !IsDefined(job) { return; }
        this.SetFact("my_job", 0);
        this.AddFact("stat_jobsbad", 1);
        this.AddHeat(CEConfig.FailedJobHeat());
        this.Notify("Job blown (" + job.title + "). " + why);
    }

    public func DropMyJob() -> String {
        let job = this.GetMyJob();
        if !IsDefined(job) { return this.Fail("You have no job on"); }
        this.SetFact("my_job", 0);
        this.Notify("You walked away from it: " + job.title);
        return "";
    }

    public func AddHeat(delta: Int32) -> Void {
        this.SetFact("heat", Clamp(this.GetHeat() + delta, 0, CEConfig.HeatMax()));
    }

    // ---- offers ------------------------------------------------------------

    public func GetOffers() -> array<ref<CEOffer>> {
        let list: array<ref<CEOffer>>;
        let slot = 0;
        while slot < CEConfig.OfferSlots() {
            let offer = this.MakeOffer(slot);
            // A demand is a text; it is listed here only once that text is gone.
            if IsDefined(offer) && (offer.kind < CEConfig.DemandKindBase() || !CEPhoneFeature.HasDemand(this, offer.target)) { ArrayPush(list, offer); }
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

    public func HottestGang() -> ref<CEGang> {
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

        if kind >= CEConfig.DemandKindBase() {
            let list = this.AllBusinesses();
            let index = kind - CEConfig.DemandKindBase();
            if index >= ArraySize(list) { return null; }
            let b = list[index];
            if !this.IsOwned(b.id) || (!this.IsThreatened(b.id) && !this.IsUnderSiege(b.id)) { return null; }
            let g = this.FindGang(b.gang);
            o.from = "The " + g.name;
            o.title = "The " + g.name + " want the " + b.name;
            if this.IsUnderSiege(b.id) {
                o.body = "They are storming it now. Pay and they pull out; or get there and fight with your guards. Your guards alone: " + IntToString(this.HoldChance(b.id)) + "% to hold.";
            } else {
                o.body = "Pay and they back off (pressure -" + IntToString(CEConfig.DemandPaidDrop()) + "). Otherwise they attack in " + CEFormat.Days(this.ThreatDays(b.id)) + ". Post guards, strike first, or be there when they come.";
            }
            o.cost = this.GetDemandCost(b.gang);
            o.target = b.id;
            o.accept = "Pay them off";
            o.decline = "Let them come";
            return o;
        }

        if kind == 0 {
            let g = this.HottestGang();
            let pressure = this.GetPressure(g.id);
            if pressure < 20 { return null; }
            o.from = "A " + g.name + " lieutenant";
            o.title = "Truce with the " + g.name;
            o.body = "Pay up and they call off their soldiers: pressure drops to 0. Refuse and they take it personally (+10).";
            o.cost = this.PriceOn(g.id, 4000 + pressure * 100);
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
            o.cost = this.Priced(this.IncomeFor(b, this.GetLevel(b.id)) * 2);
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
            o.amount = this.Grow(6000 + (h % 6) * 1000);
            o.body = "A truck of stolen gear needs moving tonight: E$" + CEFormat.Eddies(o.amount) + " to the takings, heat +15.";
            o.accept = "Move it";
        }
        return o;
    }

    private func NewOffer(day: Int32) -> Void {
        if !CESite.IsMember(this) { return; }   // nobody has V's address yet: the site shows a guest no offers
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
                this.Notify("New offer on Endersité: " + o.title);
                return;
            }
            i += 1;
        }
    }

    // A gang's demand always reaches the inbox: it takes a free slot, or the oldest ordinary offer's.
    private func PushDemand(b: ref<CEBusiness>, day: Int32) -> Void {
        let kind = CEConfig.DemandKindBase() + this.BusinessIndex(b.id);
        if this.HasOfferKind(kind) { return; }
        let target = -1;
        let oldest = 2147483647;
        let slot = 0;
        while slot < CEConfig.OfferSlots() {
            let code = this.GetFact("offer_" + IntToString(slot));
            if code <= 0 {
                if target < 0 || oldest >= 0 { target = slot; oldest = -1; }
            } else if (code - 1) % 100 < CEConfig.DemandKindBase() && oldest >= 0 && (code - 1) / 100 < oldest {
                target = slot;
                oldest = (code - 1) / 100;
            }
            slot += 1;
        }
        if target >= 0 {
            this.PutOffer(target, kind, day);
        }
    }

    // The inbox slot holding a gang's demand about a racket, or -1.
    public func DemandSlot(id: String) -> Int32 {
        let kind = CEConfig.DemandKindBase() + this.BusinessIndex(id);
        let slot = 0;
        while slot < CEConfig.OfferSlots() {
            let code = this.GetFact("offer_" + IntToString(slot));
            if code > 0 && (code - 1) % 100 == kind { return slot; }
            slot += 1;
        }
        return -1;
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
                let demand = (code - 1) % 100 >= CEConfig.DemandKindBase();
                if (!demand && day - arrived > CEConfig.OfferLifetime()) || !IsDefined(this.MakeOffer(slot)) {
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

        if o.kind >= CEConfig.DemandKindBase() {
            let b = this.FindBusiness(o.target);
            let g = this.FindGang(b.gang);
            this.SetFact("threat_" + b.id, 0);
            this.SetFact("siege_" + b.id, 0);
            this.SetPressure(b.gang, this.GetPressure(b.gang) - CEConfig.DemandPaidDrop());
            this.AddBig("stat_tribute", o.cost);
            this.Emit("demand_paid", b.id, o.cost);
            this.Notify("Paid off the " + g.name + ". The " + b.name + " stays yours.");
        } else if o.kind == 0 {
            this.CallOffMoves(o.target);
            this.SetPressure(o.target, 0);
            this.Emit("truce", o.target, 1);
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
            this.ClearRacket(b.id);
            this.Notify("Sold the " + b.name + " for E$" + CEFormat.Eddies(o.amount));
        } else if o.kind == 6 {
            for g in this.GetGangs() {
                this.SetPressure(g.id, this.GetPressure(g.id) - 15);
            }
            this.SetFact("heat", Max(this.GetHeat() - 5, 0));
            this.Notify("The street remembers your donation");
        } else {
            this.SetTakings(this.GetTakings() + o.amount);
            this.AddBig("stat_earned", o.amount);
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
            this.Emit("truce", o.target, 0);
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
        this.TellListeners();
        this.UpgradeTable();
        // Rackets without a spot get one soon after loading, then every half minute.
        if this.m_spotTicks % 15 == 2 { this.AutoLocate(); }
        this.m_spotTicks += 1;
        this.AccountTick();
        this.StoryTick();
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
        let had = takings;                      // what was read: the day's change is written, not the sum
        let heat = Cast<Float>(this.GetHeat());
        let earned = 0;

        let d = 0;
        while d < days {
            let day = this.GetDay() + 1;
            this.SetFact("eday", day);

            if this.HasMyJob() && day >= this.GetFact("my_end") {
                let late = this.GetMyJob();
                this.SetFact("my_job", 0);
                this.AddFact("stat_jobsbad", 1);
                this.Notify("Too late: " + late.title + ". Somebody else did it.");
            }

            // Income and heat from open rackets.
            let income = 0;
            let heatGain = 0.0;
            for b in this.OwnedOpen() {
                income = CEScale.Sum(income, this.IncomeOn(b, day));
                heatGain += this.HeatToday(b);
            }
            if this.IsHired("june") {
                income = CEScale.Whole(Cast<Float>(income) * (1.0 + CEConfig.FixerIncomeBonus() + (this.IsLoyal("june") ? 0.05 : 0.0)));
            }
            takings = this.Bring(takings, income);
            earned = CEScale.Sum(earned, income);

            // Wages come out of the takings, then the bankroll; crew who go unpaid walk.
            for c in this.GetCrew() {
                if this.IsHired(c.id) {
                    let wage = this.WageOf(c);
                    let paid = true;
                    if takings >= wage {
                        takings -= wage;
                    } else if this.TakeBank(wage - takings) {
                        takings = 0;
                    } else {
                        paid = false;
                        this.AddLoyalty(c.id, -CEConfig.LoyaltyUnpaid());
                        if this.GetLoyalty(c.id) <= CEConfig.LoyaltyWalk() {
                            this.Emit("crew_gone", c.id, 1);
                            this.Dismiss(c.id);
                            this.Notify(c.name + " walked: nobody paid them");
                        } else {
                            this.Notify(c.name + " worked for nothing today, and won't many times more");
                        }
                    }
                    if paid && this.GetLoyalty(c.id) < (this.BaseLevel() >= 2 ? CEConfig.LoyaltyLoyal() : CEConfig.LoyaltyPaidCap()) { this.AddLoyalty(c.id, 1); }
                    takings = this.RunRestless(c, day, takings);
                }
            }

            // Upkeep on guns and turrets; unpaid, they are taken out.
            let upkeep = this.GetUpkeep();
            if upkeep > 0 {
                if takings >= upkeep {
                    takings -= upkeep;
                } else if this.TakeBank(upkeep - takings) {
                    takings = 0;
                } else {
                    for b in this.OwnedAll() {
                        this.SetFact("upg_" + b.id, this.GetFact("upg_" + b.id) & ~(CEConfig.Bit(3) | CEConfig.Bit(4)));
                    }
                    this.Notify("Your hired guns and turrets went unpaid. They are gone.");
                }
            }

            heatGain += Cast<Float>(this.RunMoney(day));
            let decay = CEConfig.HeatDecayPerDay();
            if this.HasOfficial(0) { decay += 3.0; }
            if this.IsHired("static") { decay += CEConfig.NetrunnerHeatDecay() + (this.IsLoyal("static") ? 1.0 : 0.0); }
            if this.HasEmpireUpgrade(5) { decay += 1.0; }
            heat = ClampF(heat + heatGain - decay, 0.0, Cast<Float>(CEConfig.HeatMax()));

            takings = this.RunGangs(day, takings);
            let arms = this.RunWar(day);
            takings = this.Bring(takings, arms);
            earned = CEScale.Sum(earned, arms);
            if settings.takeoversEnabled {
                // A lost fight can cost takings, so hand them over and read them back.
                this.AddBig("takings", takings - had);
                this.RunTakeovers(day);
                takings = this.GetTakings();
                had = takings;
            } else {
                this.CallOffTakeovers();
            }

            // NCPD raid. A raided racket is weak for a few days, and rivals notice.
            let owned = this.OwnedOpen();
            if settings.raidsEnabled && heat >= Cast<Float>(CEConfig.RaidThreshold()) && ArraySize(owned) > 0 {
                let chance = MinF(CEConfig.RaidMaxChance(), (heat - Cast<Float>(CEConfig.RaidBase())) / 100.0);
                if this.HasEmpireUpgrade(1) { chance *= 0.7; }
                if this.HasOfficial(2) { chance *= 0.6; }
                if this.IsCrackdown() { chance *= 1.5; }
                if this.GetChapter() > 4 { chance *= 0.8; }   // friends on the force after chapter 4
                chance = this.ModifyFraction("raid_chance", "", chance);
                if this.Happens(chance) {
                    let target = owned[RandRange(0, ArraySize(owned))];
                    let share = this.IsHired("kenji") ? CEConfig.WheelmanSeizeShare() * (this.IsLoyal("kenji") ? 0.5 : 1.0) : CEConfig.RaidSeizeShare();
                    if this.HasEmpireUpgrade(0) { share /= 2.0; }
                    if this.HasOfficial(1) { share /= 2.0; }
                    if this.BaseLevel() >= 3 { share /= 2.0; }
                    if this.HasUpgrade(target.id, 5) { share /= 2.0; }
                    let maxtac = this.IsCrackdown() && heat >= Cast<Float>(CEStory.MaxTacHeat());
                    if maxtac { share = MinF(share * 2.0, 1.0); }
                    share = this.ModifyFraction("raid_share", target.id, share);
                    let seized = Cast<Int32>(Cast<Float>(takings) * share);
                    takings -= seized;
                    let frozen = heat >= Cast<Float>(CEConfig.FreezeHeat());
                    heat = ClampF(heat - Cast<Float>(CEConfig.RaidHeatDrop()), 0.0, Cast<Float>(CEConfig.HeatMax()));
                    this.AddFact("raids", 1);
                    this.SetFact("weak_" + target.id, day + CEConfig.WeakDays() + 1);
                    this.Emit("raid", target.id, seized);
                    if maxtac {
                        this.CloseFor(target.id, day, 4);
                        this.Notify("MaxTac went through your " + target.name + ". E$" + CEFormat.Eddies(seized) + " gone, and nobody is opening that door for days.");
                    } else if frozen {
                        this.CloseFor(target.id, day, 2);
                        this.Notify("NCPD taped off your " + target.name + " and seized E$" + CEFormat.Eddies(seized) + ". Closed while they dig.");
                    } else {
                        this.Notify("NCPD raided your " + target.name + " and seized E$" + CEFormat.Eddies(seized));
                    }
                }
            }

            // Crew coming back from jobs.
            for c in this.GetCrew() {
                let back = this.GetFact("crewback_" + c.id);
                if back > 0 && back - 1 <= day && this.GetFact("strike_" + c.id) > 0 {
                    heat = ClampF(heat + Cast<Float>(this.ResolveStrike(c, day)), 0.0, Cast<Float>(CEConfig.HeatMax()));
                } else if back > 0 && back - 1 <= day {
                    let code = this.GetFact("crewjob_" + c.id);
                    let job: ref<CEJob>;
                    if code > 0 {
                        job = this.MakeJob((code - 1) / 10, (code - 1) % 10);
                    }
                    let chance = IsDefined(job) ? this.SuccessChance(job, c) : 0;
                    let cut = CECut.OfJob(this, c.id);
                    this.SetFact("crewback_" + c.id, 0);
                    this.SetFact("crewjob_" + c.id, 0);
                    this.SetFact("crewbonus_" + c.id, 0);
                    this.SetFact("crewcut_" + c.id, 0);
                    if !IsDefined(job) {
                        this.Notify(c.name + " is back");
                    } else if this.Roll(Cast<Float>(chance) / 100.0) {
                        let pocket = this.BankWithCut(job.payout, cut);
                        earned = CEScale.Sum(earned, job.payout);
                        heat = ClampF(heat + Cast<Float>(job.heat), 0.0, Cast<Float>(CEConfig.HeatMax()));
                        if StrLen(job.gang) > 0 {
                            this.SetPressure(job.gang, this.GetPressure(job.gang) - CEConfig.StashHitPressureDrop());
                            this.Emit("stash_hit", job.gang, 0);
                        }
                        this.AddFact("stat_jobsok", 1);
                        this.AddLoyalty(c.id, CEConfig.LoyaltyWin());
                        this.Emit("job_done", c.id, job.payout);
                        if pocket > 0 { CECut.Seen(this, c.id, cut, job.payout, pocket, job.slot); }
                        let paid = job.payout > 0 ? ", E$" + CEFormat.Eddies(job.payout) + " to the bankroll" + CECut.Kept(pocket) : "";
                        this.Notify(c.name + " pulled it off: " + job.title + paid);
                    } else {
                        heat = ClampF(heat + Cast<Float>(Max(job.heat, CEConfig.FailedJobHeat())), 0.0, Cast<Float>(CEConfig.HeatMax()));
                        this.SetFact("crewback_" + c.id, day + this.InjuryDays() + 1);
                        this.AddFact("stat_jobsbad", 1);
                        this.AddLoyalty(c.id, -CEConfig.LoyaltyHurt());
                        this.Emit("job_failed", c.id, 0);
                        this.Notify(c.name + " botched it (" + job.title + ") and is laid up for " + CEFormat.Days(this.InjuryDays()));
                    }
                }
            }

            // Each feature's day. Takings and heat are handed over and read back;
            // heat keeps its fraction unless a feature changed it.
            this.AddBig("takings", takings - had);
            let handed = RoundF(heat);
            this.SetFact("heat", handed);
            let features = this.Features();
            for f in features { f.RunDay(this, day); }
            takings = this.GetTakings();
            had = takings;
            if this.GetHeat() != handed { heat = Cast<Float>(this.GetHeat()); }

            // Inbox.
            this.SetFact("heat", RoundF(heat));
            this.ExpireOffers(day);
            if RandF() * 100.0 < Cast<Float>(settings.offerChance) && !this.IsSomebodyElse() {
                this.NewOffer(day);
            }
            d += 1;
        }

        this.AddBig("takings", takings - had);
        this.SetFact("heat", RoundF(heat));
        this.AddBig("stat_earned", earned);

        if earned > 0 {
            this.Emit("payday", "", earned);
            this.Notify("Your rackets brought in E$" + CEFormat.Eddies(earned) + " (" + CEFormat.Days(days) + ")");
        }
        this.CheckRank();
        this.StoryTick();
    }

    // One day of gang pressure and gang hits. Returns the takings left.
    private func RunGangs(day: Int32, takings: Int32) -> Int32 {
        let settings = this.GetSettings();
        let brickFree = this.IsFree("brick");
        for g in this.GetGangs() {
            let turf: array<ref<CEBusiness>>;
            let gain = 0;
            let calm = true;   // every open racket on their turf is in a district V controls
            ArrayClear(turf);
            for b in this.GetBusinesses() {
                let level = this.GetLevel(b.id);
                if Equals(b.gang, g.id) && level > 0 {
                    if this.IsHeld(b.id) {
                        // Holding one of V's old rackets makes them bolder.
                        gain += CEConfig.HeldPressurePerDay();
                    } else {
                        let push = level * CEConfig.PressurePerLevel();
                        gain += this.GetControl(b.district) >= 2 ? push / 2 : push;
                        if this.ClosedDays(b.id) == 0 {
                            ArrayPush(turf, b);
                            if this.GetControl(b.district) < 2 { calm = false; }
                        }
                    }
                }
            }
            gain = this.Percent(gain, settings.gangPercent);
            if this.IsAtWar(g.id) { gain /= 2; }   // busy with each other
            gain = this.Modify("pressure_gain", g.id, gain);
            let decay = CEConfig.PressureDecay();
            if this.IsHired("brick") { decay += CEConfig.MusclePressureDecay() + (this.IsLoyal("brick") ? 2 : 0); }
            let pressure = Clamp(this.GetPressure(g.id) + gain - decay, 0, CEConfig.PressureMax());
            if this.IsBroken(g.id) { pressure = 0; }

            if settings.gangHitsEnabled && pressure >= CEConfig.GangHitThreshold() && ArraySize(turf) > 0 {
                let chance = MinF(CEConfig.GangHitMaxChance(), Cast<Float>(pressure - CEConfig.GangHitBase()) / 100.0);
                if calm { chance /= 2.0; }
                chance = this.ModifyFraction("hit_chance", g.id, chance);
                if this.Happens(chance) {
                    let target = turf[RandRange(0, ArraySize(turf))];
                    this.SetFact("press_" + g.id, pressure);
                    let anger = this.AngerAt(target.id);
                    if settings.takeoversEnabled && (anger >= 3 || this.GangIsAttacking(g.id)) {
                        // They are coming for a racket anyway; no side trips.
                    } else if brickFree && this.Roll(CEConfig.MuscleRepelChance()) {
                        pressure = Max(pressure - CEConfig.GangHitPressureDrop(), 0);
                        this.Notify("The " + g.name + " hit your " + target.name + ". Brick ran them off.");
                    } else if settings.takeoversEnabled {
                        // V and the guards get a day to stop them.
                        this.StartSiege(target, day, Max(anger, 1));
                        this.Notify((anger >= 2 ? "A " + g.name + " crew is" : "A few " + g.name + " hotheads are") + " making trouble at your " + target.name + ". Run them off within a day, or they trash it.");
                    } else {
                        pressure = Max(pressure - CEConfig.GangHitPressureDrop(), 0);
                        takings -= this.Trash(target, day, takings);
                    }
                }
            }
            this.SetFact("press_" + g.id, pressure);
        }
        return takings;
    }

    // A gang wrecks a racket and grabs some of the takings. Returns what it got.
    private func Trash(b: ref<CEBusiness>, day: Int32, takings: Int32) -> Int32 {
        let share = CEConfig.GangHitStealShare();
        if this.HasUpgrade(b.id, 5) { share /= 2.0; }
        let stolen = Cast<Int32>(Cast<Float>(takings) * share);
        this.CloseFor(b.id, day, CEConfig.GangHitCloseDays());
        this.AddFact("stat_hits", 1);
        this.Emit("trashed", b.id, stolen);
        this.Notify("The " + this.FindGang(b.gang).name + " trashed your " + b.name + ", took E$" + CEFormat.Eddies(stolen) + ". Closed " + CEFormat.Days(this.ClosedDays(b.id)) + ".");
        return stolen;
    }

    // A gang drops whatever demand or attack it has going.
    private func CallOffMoves(gang: String) -> Void {
        for b in this.GetBusinesses() {
            if Equals(b.gang, gang) {
                this.SetFact("threat_" + b.id, 0);
                this.SetFact("siege_" + b.id, 0);
                this.DropDemand(b.id);
            }
        }
    }

    // Takeovers are turned off: nobody would settle what is still open, so it goes away without harm.
    private func CallOffTakeovers() -> Void {
        this.FadeWear();
        for g in this.GetGangs() { this.CallOffMoves(g.id); }
    }

    // What V wore down at a held racket recovers a little every day.
    private func FadeWear() -> Void {
        for b in this.GetBusinesses() {
            let worn = this.GetWear(b.id);
            if worn > 0 {
                this.SetFact("worn_" + b.id, this.IsHeld(b.id) ? Max(worn - CEConfig.WearDecayPerDay(), 0) : 0);
            }
        }
    }

    // One day of takeovers: attacks that ran out of time are settled by the dice,
    // demands that ran out turn into attacks, and gangs past the line make new demands.
    private func RunTakeovers(day: Int32) -> Void {
        this.FadeWear();
        for b in this.GetBusinesses() {
            if !this.IsOwned(b.id) {
                this.SetFact("threat_" + b.id, 0);
                this.SetFact("siege_" + b.id, 0);
            } else if this.IsUnderSiege(b.id) {
                // While V fights it out the deadline waits.
                if this.GetFact("siege_" + b.id) - 1 <= day && !this.IsFoughtInPerson(b.id) {
                    let hold = Cast<Float>(this.HoldChance(b.id)) / 100.0;
                    this.SettleSiege(b, this.Roll(hold), false);
                }
            } else if this.IsThreatened(b.id) && this.GetFact("threat_" + b.id) - 1 <= day && !this.IsSomebodyElse() {
                // They come as angry as they are now, not as they were when they asked.
                let g = this.FindGang(b.gang);
                let force = this.AngerAt(b.id);
                if force == 0 {
                    this.SetFact("threat_" + b.id, 0);
                    this.DropDemand(b.id);
                    this.Notify("The " + g.name + " have cooled off. They never showed up at the " + b.name + ".");
                } else {
                    this.StartSiege(b, day, force);
                    if this.IsTurfWar(b.id) {
                        this.Notify("Turf war! The " + g.name + " are in the street near you, and the " + b.name + " is the prize. Settle it within a day.");
                    } else if force >= 3 {
                        this.Notify("The " + g.name + " are hitting your " + b.name + "! Get there within a day, or it comes down to your guards.");
                    } else {
                        this.Notify("The " + g.name + " have cooled off some: only " + (force == 2 ? "a crew" : "a few hotheads") + " at your " + b.name + ". They can trash it, not take it.");
                    }
                }
            }
        }

        for g in this.GetGangs() {
            if !this.GangIsAttacking(g.id) && !this.IsAtWar(g.id) {
                let target: ref<CEBusiness> = null;
                for b in this.OwnedAll() {
                    if Equals(b.gang, g.id) && this.GetPressure(g.id) >= this.TakeoverThresholdFor(b.id) {
                        if !IsDefined(target) || this.GetDefense(b.id) < this.GetDefense(target.id) { target = b; }
                    }
                }
                if IsDefined(target) && !this.IsSomebodyElse() {
                    let days = CEConfig.DemandDays();
                    if this.HasUpgrade(target.id, 2) { days += 1; }
                    if this.HasEmpireUpgrade(7) { days += 1; }
                    this.SetFact("threat_" + target.id, day + days + 1);
                    this.PushDemand(target, day);
                    this.Emit("demand", target.id, days);
                    this.Notify("The " + g.name + " want the " + target.name + ". Pay, fight, or lose it in " + CEFormat.Days(days) + ".");
                }
            }
        }
    }

    // V is at that racket right now, fighting off the attack on it.
    private func IsFoughtInPerson(id: String) -> Bool {
        if this.m_quiet { return Equals(this.m_testFight, id); }
        let world = CrimeEmpireWorld.GetInstance(this.GetGameInstance());
        return IsDefined(world) && world.Kind() == 1 && Equals(world.FightId(), id);
    }

    // A gang with a demand out or an attack under way makes no other demand.
    public func GangIsAttacking(gang: String) -> Bool {
        for b in this.GetBusinesses() {
            if Equals(b.gang, gang) && (this.IsThreatened(b.id) || this.IsUnderSiege(b.id)) { return true; }
        }
        return false;
    }

    // The attack is over: held, or lost to the gang.
    private func SettleSiege(b: ref<CEBusiness>, held: Bool, inPerson: Bool) -> Void {
        let g = this.FindGang(b.gang);
        let force = this.GetForce(b.id);
        this.SetFact("siege_" + b.id, 0);
        this.SetFact("threat_" + b.id, 0);
        this.DropDemand(b.id);
        if held {
            let drop = inPerson ? CEConfig.HoldDropInPerson() : CEConfig.HoldDropOnDefend();
            // A light attack beaten off settles less.
            if force == 1 { drop = drop * 2 / 5; } else if force == 2 { drop = drop * 7 / 10; }
            this.SetPressure(b.gang, this.GetPressure(b.gang) - drop);
            this.AddFact("stat_defended", 1);
            this.Emit("defended", b.id, inPerson ? 1 : 0);
            let guards = this.GetGuards(b.id);
            for c in guards { this.AddLoyalty(c.id, inPerson ? 2 * CEConfig.LoyaltyWin() : CEConfig.LoyaltyWin()); }
            this.Notify(inPerson ? "You and your crew broke the " + g.name + " at the " + b.name + "." : "Your guards held the " + b.name + " against the " + g.name + ".");
        } else if force < 3 {
            let takings = this.GetTakings();
            this.SetTakings(takings - this.Trash(b, this.GetDay(), takings));
            this.SetPressure(b.gang, this.GetPressure(b.gang) - CEConfig.GangHitPressureDrop());
        } else {
            this.LoseRacket(b);
        }
    }

    private func LoseRacket(b: ref<CEBusiness>) -> Void {
        let g = this.FindGang(b.gang);
        let day = this.GetDay();
        if Equals(b.id, this.GetBase()) {
            // They wreck the headquarters: a step is lost, and with the last one the whole thing.
            let steps = this.GetFact("base_lvl") - 1;
            this.SetFact("base_lvl", steps);
            if steps <= 0 { this.SetFact("base_id", 0); }
        }
        this.SetFact("held_" + b.id, 1);
        this.SetFact("retake_" + b.id, 0);
        this.SetFact("closed_" + b.id, 0);
        this.SetFact("boost_" + b.id, 0);
        this.SetFact("weak_" + b.id, 0);
        this.SetFact("worn_" + b.id, 0);
        this.DropDemand(b.id);
        this.SetFact("upg_" + b.id, this.GetFact("upg_" + b.id) & ~CEConfig.SecurityMask());
        for c in this.GetGuards(b.id) {
            this.AddLoyalty(c.id, -CEConfig.LoyaltyHurt());
            this.SetFact("crewpost_" + c.id, 0);
            this.SetFact("crewback_" + c.id, day + this.InjuryDays() + 1);
            this.SetFact("crewjob_" + c.id, 0);
        }
        // Posted crew who were already away just lose the post.
        for c in this.GetCrew() {
            if Equals(this.GetCrewPost(c.id), b.id) { this.SetFact("crewpost_" + c.id, 0); }
        }
        this.AddFact("stat_lost", 1);
        this.Emit("lost", b.id, 0);
        this.Notify("The " + g.name + " took the " + b.name + ". Their soldiers will shoot on sight in " + b.district + ".");
    }

    // A crew member back from striking a gang. Returns the heat it drew.
    private func ResolveStrike(c: ref<CECrew>, day: Int32) -> Int32 {
        let gangs = this.GetGangs();
        let index = this.GetFact("strike_" + c.id) - 1;
        this.SetFact("strike_" + c.id, 0);
        this.SetFact("crewback_" + c.id, 0);
        this.SetFact("crewjob_" + c.id, 0);
        this.SetFact("crewbonus_" + c.id, 0);
        if index < 0 || index >= ArraySize(gangs) { return 0; }
        let g = gangs[index];
        let heat = Cast<Int32>(Cast<Float>(CEConfig.StrikeHeat()) * this.HeatScale());
        this.AddFact("stat_strikes", 1);
        if this.Roll(Cast<Float>(this.StrikeChance(c, g.id)) / 100.0) {
            this.SetPressure(g.id, this.GetPressure(g.id) - CEConfig.StrikePressureDrop());
            this.CallOffMoves(g.id);
            this.AddLoyalty(c.id, CEConfig.LoyaltyWin());
            this.Emit("strike", g.id, 1);
            this.Notify(c.name + " hit the " + g.name + " where it hurts. They called off their move.");
            return heat;
        }
        this.SetPressure(g.id, this.GetPressure(g.id) + 10);
        this.SetFact("crewback_" + c.id, day + this.InjuryDays() + 1);
        this.AddLoyalty(c.id, -CEConfig.LoyaltyHurt());
        this.Emit("strike", g.id, 0);
        this.Notify(c.name + " got caught striking the " + g.name + " and is laid up for " + CEFormat.Days(this.InjuryDays()) + ".");
        return heat / 2;
    }

    private func CheckRank() -> Void {
        let rank = this.GetRank();
        if rank > this.GetFact("rank") {
            this.SetFact("rank", rank);
            this.Emit("rank", "", rank);
            let extra = rank == 2 || rank == 4 ? " One more job on the board each day." : "";
            this.Notify("Word on the street: you are now " + this.GetRankName() + "." + extra);
        }
    }

    public func Dismiss(id: String) -> Void {
        this.SetFact("crew_" + id, 0);
        this.SetFact("crewpost_" + id, 0);
        this.SetFact("strike_" + id, 0);
        this.SetFact("crewback_" + id, 0);
        this.SetFact("crewout_" + id, 0);
        this.SetFact("crewjob_" + id, 0);
        this.SetFact("crewbonus_" + id, 0);
        this.SetFact("loyal_" + id, 0);
        this.SetFact("bonus_" + id, 0);
    }

    // ---- actions: return "" on success, otherwise the reason ---------------

    public func Buy(id: String) -> String {
        let b = this.FindBusiness(id);
        if !IsDefined(b) { return this.Fail("Unknown business"); }
        if this.IsHeld(id) { return this.Fail("The " + this.FindGang(b.gang).name + " hold it. Buy it back or take it back."); }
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
        if !this.IsOwned(id) { return this.Fail("Not yours"); }
        if level >= CEConfig.MaxLevel() { return this.Fail("Fully expanded"); }
        if !this.TakeMoney(this.UpgradeCost(b, level)) { return this.Fail("Not enough eddies"); }
        this.SetFact("lvl_" + id, level + 1);
        this.Notify("Expanded the " + b.name + " to level " + IntToString(level + 1));
        return "";
    }

    public func Collect() -> String {
        let takings = this.GetTakings();
        if takings <= 0 { return this.Fail("Nothing to collect"); }
        let cut = CECut.Dial(this);
        let pocket = this.BankWithCut(takings, CECut.Percent(cut));
        this.AddBig("takings", -takings);       // two billion at a time, if there is more
        this.SetFact("heat", Min(this.GetHeat() + CEConfig.HeatCollectBump(), CEConfig.HeatMax()));
        this.Notify("Collected E$" + CEFormat.Eddies(takings) + " for the bankroll" + CECut.Kept(pocket));
        if pocket > 0 { CECut.SeenAtRackets(this, CECut.Percent(cut), takings, pocket); }
        return "";
    }

    public func Bribe() -> String {
        let heat = this.GetHeat();
        if heat <= 0 { return this.Fail("No heat to cool"); }
        let cost = this.GetBribeCost();
        if !this.TakeMoney(cost) { return this.Fail("Not enough eddies"); }
        this.SetFact("heat", Max(heat - CEConfig.BribeHeatDrop(), 0));
        this.AddBig("stat_bribes", cost);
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
        this.AddBig("stat_tribute", cost);
        this.Emit("tribute", gang, cost);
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
        this.Emit("crew_gone", id, 0);
        this.Dismiss(id);
        this.Notify("Let " + c.name + " go");
        return "";
    }

    // ---- actions: takeovers and upgrades ----------------------------------

    // Wipes a racket V no longer has any claim to.
    private func ClearRacket(id: String) -> Void {
        // A headquarters goes with the racket it was built in.
        if this.GetFact("base_id") - 1 == this.BusinessIndex(id) {
            this.SetFact("base_id", 0);
            this.SetFact("base_lvl", 0);
        }
        for key in ["lvl_", "closed_", "boost_", "upg_", "held_", "retake_", "threat_", "siege_", "weak_"] {
            this.SetFact(key + id, 0);
        }
        for c in this.GetCrew() {
            if Equals(this.GetCrewPost(c.id), id) { this.SetFact("crewpost_" + c.id, 0); }
        }
    }

    public func BuyRacketUpgrade(id: String, bit: Int32) -> String {
        let b = this.FindBusiness(id);
        if !IsDefined(b) || !this.IsOwned(id) { return this.Fail("Not yours"); }
        let upgrades = this.GetRacketUpgrades();
        if bit < 0 || bit >= ArraySize(upgrades) { return this.Fail("Unknown upgrade"); }
        if this.HasUpgrade(id, bit) { return this.Fail("Already installed"); }
        let u = upgrades[bit];
        if !this.TakeMoney(this.RacketUpgradePrice(b, u)) { return this.Fail("Not enough eddies"); }
        this.SetFact("upg_" + id, this.GetFact("upg_" + id) | CEConfig.Bit(bit));
        this.Notify(u.name + " installed at the " + b.name);
        return "";
    }

    public func BuyEmpireUpgrade(bit: Int32) -> String {
        let upgrades = this.GetEmpireUpgrades();
        if bit < 0 || bit >= ArraySize(upgrades) { return this.Fail("Unknown upgrade"); }
        if this.HasEmpireUpgrade(bit) { return this.Fail("Already yours"); }
        let u = upgrades[bit];
        if !this.TakeMoney(this.EmpireUpgradePrice(u)) { return this.Fail("Not enough eddies"); }
        this.SetFact("hq", this.GetFact("hq") | CEConfig.Bit(bit));
        this.Notify("The empire now has a " + StrLower(u.name));
        return "";
    }

    // Posts a crew member at a racket. They guard it until recalled, and do no jobs meanwhile.
    public func PostGuard(crewId: String, id: String) -> String {
        let c = this.FindCrew(crewId);
        let b = this.FindBusiness(id);
        if !IsDefined(c) || !this.IsHired(crewId) { return this.Fail("Not on the crew"); }
        if !IsDefined(b) || !this.IsOwned(id) { return this.Fail("Not yours"); }
        if this.GetFact("crewback_" + crewId) > 0 { return this.Fail(c.name + " is away"); }
        this.SetFact("crewpost_" + crewId, this.BusinessIndex(id) + 1);
        this.Notify(c.name + " is guarding the " + b.name);
        return "";
    }

    public func Recall(crewId: String) -> String {
        let c = this.FindCrew(crewId);
        if !IsDefined(c) || this.GetFact("crewpost_" + crewId) <= 0 { return this.Fail("Not on guard duty"); }
        this.SetFact("crewpost_" + crewId, 0);
        this.Notify(c.name + " is back from guard duty");
        return "";
    }

    // Sends the best free crew member to hit a gang first. Back the next day.
    public func StrikeBack(gang: String) -> String {
        let g = this.FindGang(gang);
        if !IsDefined(g) { return this.Fail("Unknown gang"); }
        if this.GetPressure(gang) <= 0 && !this.GangIsAttacking(gang) { return this.Fail("The " + g.name + " have no quarrel with you"); }
        let crew = this.BestFreeCrew();
        if !IsDefined(crew) { return this.Fail("No free crew"); }
        let day = this.GetDay();
        this.SetFact("strike_" + crew.id, this.GangIndex(gang) + 1);
        this.SetFact("crewback_" + crew.id, day + 1 + 1);
        this.SetFact("crewjob_" + crew.id, 0);
        this.Notify(crew.name + " is going after the " + g.name + " (" + IntToString(this.StrikeChance(crew, gang)) + "%). Back tomorrow.");
        return "";
    }

    public func BuyBack(id: String) -> String {
        let b = this.FindBusiness(id);
        if !IsDefined(b) || !this.IsHeld(id) { return this.Fail("Nobody is holding it"); }
        let cost = this.BuyBackCost(b);
        if !this.TakeMoney(cost) { return this.Fail("Not enough eddies"); }
        this.SetFact("held_" + id, 0);
        this.SetFact("retake_" + id, 0);
        this.SetPressure(b.gang, this.GetPressure(b.gang) - 20);
        this.AddBig("stat_tribute", cost);
        this.Emit("bought_back", id, cost);
        this.Notify("The " + this.FindGang(b.gang).name + " sold the " + b.name + " back to you for E$" + CEFormat.Eddies(cost));
        return "";
    }

    // Opens the mission to take a held racket back in person.
    public func StartRetake(id: String) -> String {
        let b = this.FindBusiness(id);
        if !IsDefined(b) || !this.IsHeld(id) { return this.Fail("Nobody is holding it"); }
        if !this.HasLocation(id) { return this.Fail("Mark where the " + b.name + " is first (overlay or console)"); }
        this.SetFact("retake_" + id, 1);
        this.Notify(b.district + ": the " + this.FindGang(b.gang).name + " are dug in at the " + b.name + ". " + (b.hackRetake ? "Get to the access point and hold it while the upload runs." : "Clear them all out."));
        return "";
    }

    public func CancelRetake(id: String) -> String {
        if !this.IsRetaking(id) { return this.Fail("No retake under way"); }
        this.SetFact("retake_" + id, 0);
        return "";
    }

    // Reported by the world layer when V clears out the attackers in person.
    public func ReportDefense(id: String, won: Bool) -> Void {
        let b = this.FindBusiness(id);
        if !IsDefined(b) || !this.IsUnderSiege(id) { return; }
        if won {
            this.SetFact("heat", Min(this.GetHeat() + Cast<Int32>(5.0 * this.HeatScale()), CEConfig.HeatMax()));
            this.SettleSiege(b, true, true);
        }
    }

    // Reported by the world layer when V wins a racket back.
    public func ReportRetake(id: String) -> Void {
        let b = this.FindBusiness(id);
        if !IsDefined(b) || !this.IsHeld(id) { return; }
        this.GiveBack(b, 8, "The " + b.name + " is yours again. Cleaning up takes a day.");
    }

    // Marks where a racket is, from V's position. V must be in its district.
    public func MarkLocation(id: String) -> String {
        let b = this.FindBusiness(id);
        let player = this.Player();
        if !IsDefined(b) || !IsDefined(player) { return this.Fail("Unknown business"); }
        let chain = this.GetPlayerDistrictChain();
        if !StrContains(chain, b.zone) && !this.GetSettings().ignoreStreetCred {
            return this.Fail("You need to be in " + b.zone + " (you are in: " + chain + ")");
        }
        let pos = player.GetWorldPosition();
        this.SetSpot(id, pos, 1);
        this.Notify("The " + b.name + " is here now");
        return "";
    }

    public func ClearLocation(id: String) -> Void {
        this.SetFact("posset_" + id, 0);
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
        this.SetFact("crewcut_" + crew.id, CECut.ForJob(this, slot) + 1);
        this.SetFact("crewbonus_" + crew.id, this.GetJobBonus());
        this.SetFact("jobbonus", 0);
        this.Notify(crew.name + " is on it: " + job.title + " (back in " + CEFormat.Days(job.days) + ")");
        return "";
    }

    // ---- maintenance -------------------------------------------------------

    // Every fact the mod uses, without the prefix.
    public func AllFactKeys() -> array<String> {
        let keys: array<String> = ["eday", "lastday", "takings", "bank", "bank_hi", "stat_earned_hi", "takings_hi", "clean_hi", "stat_washed_hi", "stat_tribute_hi", "stat_bribes_hi", "flat", "stat_cut", "heat", "raids", "rank", "jobbonus",
            "stat_earned", "stat_jobsok", "stat_jobsbad", "stat_hits", "stat_tribute", "stat_bribes",
            "hq", "stat_defended", "stat_lost", "stat_retaken", "stat_strikes",
            "stat_warswon", "stat_broken", "war_skirm", "war_cool", "war_last", "war_rest",
            "acct", "story", "story_step", "story_g", "story_hits", "story_wait", "story_mark", "crackdown",
            "hold_g", "holdx", "holdy", "holdz",
            "clean", "wash_amt", "wash_end", "stat_washed", "officials", "base_id", "base_lvl",
            "my_job", "my_end", "my_drop", "myax", "myay", "myaz", "mybx", "myby", "mybz"];
        // war_last and war_rest are from before every pair of neighbours had a rest of its own.
        let borders = CETerritory.Borders();
        let pair = 0;
        while pair < ArraySize(borders) {
            ArrayPush(keys, "war_rest_" + IntToString(pair));
            pair += 1;
        }
        let warSlot = 0;
        while warSlot < CETerritory.MaxWars() {
            for name in ["a", "b", "end", "score", "side"] { ArrayPush(keys, this.WarKey(name, warSlot)); }
            warSlot += 1;
        }
        for b in this.GetBusinesses() {
            for prefix in ["lvl_", "closed_", "boost_", "upg_", "held_", "retake_", "threat_", "siege_", "force_", "weak_", "worn_", "posx_", "posy_", "posz_", "posset_", "turf_", "turfx_", "turfy_", "turfz_", "gpn_", "gp0x_", "gp0y_", "gp0z_", "gp1x_", "gp1y_", "gp1z_", "gp2x_", "gp2y_", "gp2z_", "gp3x_", "gp3y_", "gp3z_", "gp4x_", "gp4y_", "gp4z_", "gp5x_", "gp5y_", "gp5z_", "gp0fx_", "gp0fy_", "gp1fx_", "gp1fy_", "gp2fx_", "gp2fy_", "gp3fx_", "gp3fy_", "gp4fx_", "gp4fy_", "gp5fx_", "gp5fy_"] {
                ArrayPush(keys, prefix + b.id);
            }
        }
        for g in this.GetGangs() {
            ArrayPush(keys, "press_" + g.id);
            ArrayPush(keys, "gweak_" + g.id);
            ArrayPush(keys, "broken_" + g.id);
        }
        for c in this.GetCrew() {
            ArrayPush(keys, "crew_" + c.id);
            ArrayPush(keys, "crewback_" + c.id);
            ArrayPush(keys, "crewout_" + c.id);
            ArrayPush(keys, "crewjob_" + c.id);
            ArrayPush(keys, "crewbonus_" + c.id);
            ArrayPush(keys, "crewpost_" + c.id);
            ArrayPush(keys, "strike_" + c.id);
            ArrayPush(keys, "loyal_" + c.id);
            ArrayPush(keys, "bonus_" + c.id);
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
        let features = this.Features();
        for f in features {
            let own = f.FactKeys(this);
            for key in own { ArrayPush(keys, key); }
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

    // Testing: change one number. id: a racket, gang or crew member, where it takes one.
    public func DebugSet(what: String, id: String, value: Int32) -> String {
        if Equals(what, "heat") { this.AddHeat(value); return ""; }
        // A racket's switch, as the settings would: for this session, the settings page does not show it.
        if Equals(what, "switch") {
            let b = this.FindAnyBusiness(id);
            if !IsDefined(b) { return this.Fail("No such racket"); }
            this.GetSettings().SetRacketOn(id, value > 0);
            this.Notify("The " + b.name + " is switched " + (value > 0 ? "on" : "off") + " (test, until the game is closed)");
            return "";
        }
        // A job of this kind (0 stash hit, 1 shipment, 2 witness, 3 car), taken by V.
        if Equals(what, "job") {
            let why = this.TestJob(value);
            return Equals(why, "") ? "" : this.Fail(why);
        }
        if Equals(what, "takings") { this.AddBig("takings", value); return ""; }
        if Equals(what, "clean") { this.AddBig("clean", value); return ""; }
        if Equals(what, "washed") {
            if this.GetWashing() <= 0 { return this.Fail("Nothing is being laundered"); }
            this.SetFact("wash_end", this.GetDay());
            this.Notify("The books close on the next day (test)");
            return "";
        }
        if Equals(what, "pressure") {
            if !IsDefined(this.FindGang(id)) { return this.Fail("No such gang"); }
            this.SetPressure(id, this.GetPressure(id) + value);
            return "";
        }
        if Equals(what, "loyalty") {
            if !this.IsHired(id) { return this.Fail("Not on the crew"); }
            this.AddLoyalty(id, value);
            return "";
        }
        if Equals(what, "own") {
            if !IsDefined(this.FindBusiness(id)) { return this.Fail("No such racket"); }
            this.TestOwn(id);
            return "";
        }
        if Equals(what, "ownall") {
            let list = this.GetBusinesses();
            for b in list { this.TestOwn(b.id); }
            this.Notify("Every racket is yours (test)");
            return "";
        }
        if Equals(what, "level") {
            if !this.IsOwned(id) { return this.Fail("Not yours"); }
            this.SetFact("lvl_" + id, Clamp(this.GetLevel(id) + value, 1, 3));
            return "";
        }
        if Equals(what, "drop") {
            if this.GetLevel(id) <= 0 { return this.Fail("Not yours"); }
            if Equals(this.GetBase(), id) { return this.Fail("That's your headquarters"); }
            for key in ["lvl_", "upg_", "held_", "retake_", "closed_", "boost_", "threat_", "siege_", "force_", "worn_"] { this.SetFact(key + id, 0); }
            let crew = this.GetCrew();
            for c in crew {
                if Equals(this.GetCrewPost(c.id), id) { this.SetFact("crewpost_" + c.id, 0); }
            }
            return "";
        }
        return this.Fail("Unknown test: " + what);
    }

    // Testing: puts V at a racket's spot. The overlay repeats it until the ground is there.
    public func DebugGo(id: String) -> String {
        let player = this.Player();
        if !IsDefined(player) { return this.Fail("Load a save first"); }
        if !this.HasLocation(id) { return this.Fail("No spot on the map yet"); }
        if VehicleComponent.IsMountedToVehicle(this.GetGameInstance(), player) { return this.Fail("Get out of the car first"); }
        let turn: EulerAngles;
        GameInstance.GetTeleportationFacility(this.GetGameInstance()).Teleport(player, this.GetLocation(id), turn);
        return "";
    }

    // Testing: every fact this save holds, a few to a line, for the console.
    public func DebugFacts() -> array<String> {
        let out: array<String>;
        let line = "";
        let n = 0;
        let keys = this.AllFactKeys();
        for key in keys {
            let value = this.GetFact(key);
            if value != 0 {
                line += (StrLen(line) > 0 ? "  " : "") + key + "=" + IntToString(value);
                n += 1;
                if n % 8 == 0 {
                    ArrayPush(out, line);
                    line = "";
                }
            }
        }
        if StrLen(line) > 0 { ArrayPush(out, line); }
        ArrayPush(out, IntToString(n) + " of " + IntToString(ArraySize(keys)) + " facts set");
        return out;
    }

    // Testing: the racket's gang attacks it right now. force: 1 to 3, or 0 for
    // as hard as it would at its present pressure.
    public func DebugAttack(id: String, force: Int32) -> String {
        let b = this.FindBusiness(id);
        if !IsDefined(b) || !this.IsOwned(id) { return this.Fail("Not yours"); }
        let size = force > 0 ? Min(force, 3) : Max(this.AngerAt(id), 1);
        this.StartSiege(b, this.GetDay(), size);
        if size >= 3 { this.PushDemand(b, this.GetDay()); }
        this.Notify("The " + this.FindGang(b.gang).name + " are hitting your " + b.name + " with " + IntToString(this.AttackerCount(id)) + " people! (test)");
        return "";
    }

    // For the automated test: V owns this racket, open and at peace.
    public func TestOwn(id: String) -> Void {
        this.SetFact("lvl_" + id, Max(this.GetLevel(id), 1));
        for key in ["held_", "retake_", "closed_", "threat_", "siege_", "worn_"] { this.SetFact(key + id, 0); }
        if !this.HasLocation(id) { this.UseAutoSpot(id); }
    }

    // For the automated test: moves the calendar to the next day with a job of
    // this kind that can be staged, and takes it. "" when it worked.
    public func TestJob(kind: Int32) -> String {
        this.SetFact("my_job", 0);
        let from = this.GetDay();
        let why = "no job of that kind in 60 days";
        let day = from;
        while day < from + 60 {
            this.SetFact("eday", day);
            let slot = 0;
            while slot < this.JobsPerDay() {
                let job = this.MakeJob(day, slot);
                if job.kind == kind {
                    why = this.TakeJobMyself(slot);
                    if StrLen(why) == 0 { return ""; }
                }
                slot += 1;
            }
            day += 1;
        }
        return why;
    }

    // Testing: cancel every demand, attack and retake.
    public func DebugCallOff() -> Void {
        for b in this.GetBusinesses() {
            this.SetFact("threat_" + b.id, 0);
            this.SetFact("siege_" + b.id, 0);
            this.SetFact("retake_" + b.id, 0);
            this.DropDemand(b.id);
        }
        this.SetFact("hold_g", 0);
        this.SetFact("my_job", 0);
        let features = this.Features();
        for f in features { f.CallOff(this); }
        this.Notify("Every fight called off (test)");
    }

    // Testing: the gang hands a held racket straight back.
    public func DebugRestore(id: String) -> String {
        let b = this.FindBusiness(id);
        if !IsDefined(b) || !this.IsHeld(id) { return this.Fail("Nobody is holding it"); }
        this.SetFact("held_" + id, 0);
        this.SetFact("retake_" + id, 0);
        this.SetFact("worn_" + id, 0);
        this.Notify("The " + b.name + " is yours again (test)");
        return "";
    }

    // Testing: the racket's gang takes it right now.
    public func DebugLose(id: String) -> String {
        let b = this.FindBusiness(id);
        if !IsDefined(b) || !this.IsOwned(id) { return this.Fail("Not yours"); }
        this.LoseRacket(b);
        return "";
    }

    // ---- self-test ---------------------------------------------------------

    private let m_testOut: array<String>;

    public func Check(ok: Bool, label: String) -> Void {
        ArrayPush(this.m_testOut, (ok ? "PASS  " : "FAIL  ") + label);
    }

    // Self-test only: 0 rolls dice, 1 makes every roll fail, 2 makes every roll succeed.
    public func TestForce(mode: Int32) -> Void { this.m_forceRoll = mode; }

    // Self-test only: a blank, predictable empire and another E$1,000,000 for V.
    // SelfTest() puts everything back afterwards; never call this outside it.
    public func TestBlank() -> Void {
        let s = this.GetSettings();
        let keys = this.AllFactKeys();
        s.incomePercent = 100;
        s.pricePercent = 100;
        s.wagePercent = 100;
        s.heatPercent = 100;
        s.gangPercent = 100;
        s.offerChance = 0;
        s.raidsEnabled = false;
        s.gangHitsEnabled = false;
        s.takeoversEnabled = false;
        s.hostileTurf = false;
        s.gangWars = false;
        s.storyEnabled = false;
        s.ignoreStreetCred = true;
        for key in keys {
            this.SetFact(key, 0);
        }
        this.m_forceRoll = 0;
        this.m_testElse = false;
        this.m_testFight = "";
        // The rules are tested with the tables' own numbers; what they grow into has its own test.
        this.SetFact("flat", 1);
        this.GiveMoney(1000000);
    }

    // The overlay's Debug tab.
    private func TestDebug() -> Void {
        this.Check(Equals(this.DebugSet("own", "kabuki_bd", 0), "") && this.IsOwned("kabuki_bd") && this.GetLevel("kabuki_bd") == 1, "debug: a racket for nothing");
        this.Check(Equals(this.DebugSet("level", "kabuki_bd", 5), "") && this.GetLevel("kabuki_bd") == 3, "debug: and expanded, no further than it goes");
        this.DebugSet("heat", "", 500);
        this.DebugSet("takings", "", 900);
        this.DebugSet("clean", "", 700);
        this.Check(this.GetHeat() == this.GetHeatMax() && this.GetTakings() == 900 && this.GetClean() == 700, "debug: heat, takings and clean money");
        this.SetFact("wash_amt", 300);
        this.SetFact("wash_end", 50);
        this.Check(Equals(this.DebugSet("washed", "", 0), "") && this.WashDaysLeft() == 0, "debug: the books done early");
        let gang = this.FindBusiness("kabuki_bd").gang;
        this.DebugSet("pressure", gang, 30);
        this.SetFact("crew_brick", 1);
        let loyalty = this.GetLoyalty("brick");
        this.DebugSet("loyalty", "brick", 5);
        this.Check(this.GetPressure(gang) == 30 && this.GetLoyalty("brick") == loyalty + 5, "debug: pressure and loyalty");
        let facts = this.DebugFacts();
        this.Check(ArraySize(facts) > 1 && StrContains(facts[0], "="), "debug: the save's empire can be printed");
        this.Check(Equals(this.DebugSet("drop", "kabuki_bd", 0), "") && this.GetLevel("kabuki_bd") == 0 && !Equals(this.DebugSet("drop", "kabuki_bd", 0), "") && !Equals(this.DebugSet("nonsense", "", 0), ""), "debug: given up again, and nonsense is refused");
        let groups = this.TestGroups();
        this.Check(ArrayContains(groups, "money") && ArrayContains(groups, "site") && ArraySize(this.m_testOut) > 0, "debug: the tests can be run a group at a time");
    }

    // The plug-in points, tried with a feature that exists only in here.
    private func TestPlugIns() -> Void {
        this.m_forceRoll = 1;
        this.SetFact("lvl_kabuki_bd", 1);
        this.SetFact("crew_brick", 1);
        let b = this.FindBusiness("kabuki_bd");
        let brick = this.FindCrew("brick");
        let plain = this.DayIncome(b);
        let others = this.TestNumbers(b, brick);

        this.Features();   // filled before the double goes in
        let double = new CETestFeature();
        ArrayPush(this.m_features, double);
        let keys = this.AllFactKeys();
        this.SetFact(CETestFeature.Key(), 5);
        this.TestBlank();
        this.Check(ArrayContains(keys, CETestFeature.Key()) && this.GetFact(CETestFeature.Key()) == 0, "plug-in: its facts are listed and wiped with the rest");

        this.m_forceRoll = 1;
        this.SetFact("lvl_kabuki_bd", 1);
        this.Check(this.DayIncome(b) == plain + CETestFeature.Income(), "plug-in: it changes a racket's income");
        this.SetFact("crew_brick", 1);
        this.Check(Equals(this.TestNumbers(b, brick), others), "plug-in: and no other number");
        this.SetFact("crew_brick", 0);
        this.RunDays(2);
        let income = 2 * (plain + CETestFeature.Income());
        this.Check(this.GetFact(CETestFeature.Key()) == 2, "plug-in: its day runs once a day");
        this.Check(this.GetTakings() == income + 2 * CETestFeature.Extra(), "plug-in: what it does to the takings survives the day");
        this.Check(double.m_paydays == 1 && double.m_paid == income, "plug-in: it hears about payday");

        let rows = this.GetRows("testing");
        let found = 0;
        for row in rows { if row.owner == CETestFeature.Id() { found += 1; } }
        this.Check(found == 1, "plug-in: its rows carry its number");
        this.Check(Equals(this.RunCommand(CETestFeature.Id(), "a:b"), "") && Equals(double.m_command, "a:b") && !Equals(this.RunCommand(CETestFeature.Id(), "no"), ""), "plug-in: its buttons reach it, and it can refuse");

        this.SetFact(CETestFeature.Key(), 0);
        ArrayRemove(this.m_features, double);
        this.Check(!IsDefined(this.FindFeature(CETestFeature.Id())) && this.DayIncome(b) == plain, "plug-in: taken out, everything is as it was");
    }

    // Every other number a feature can change outside the day loop, in one line.
    private func TestNumbers(b: ref<CEBusiness>, c: ref<CECrew>) -> String {
        return FloatToString(this.HeatToday(b)) + " " + IntToString(this.GetDefense(b.id)) + " " + IntToString(this.GetAttack(b.gang)) + " " + IntToString(this.AttackerCount(b.id))
            + " " + IntToString(this.TakeoverThresholdFor(b.id)) + " " + IntToString(this.GetDemandCost(b.gang)) + " " + IntToString(this.WageOf(c)) + " " + IntToString(this.SkillOf(c)) + " " + IntToString(this.StreetGuards(b.id));
    }

    // Every test there is, the features' included. tools/autotest.ps1 reads these
    // lines from the source, so keep the name and the tags of each plain text.
    // Name: feature.thing.rules (numbers, no fight, at once) or feature.thing.world (played out).
    public func Tests() -> array<ref<CETest>> {
        let list: array<ref<CETest>> = [
            CETest.Of("core.format.rules", ""),
            CETest.Of("rackets.buy.rules", "money"),
            CETest.Of("rackets.income.rules", "money"),
            CETest.Of("rackets.collect.rules", "money heat"),
            CETest.Of("crew.hire.rules", "money"),
            CETest.Of("jobs.board.rules", ""),
            CETest.Of("jobs.send.rules", "crew"),
            CETest.Of("crew.unpaid.rules", "money"),
            CETest.Of("gangs.tribute.rules", "money"),
            CETest.Of("rackets.closed.rules", ""),
            CETest.Of("offers.accept.rules", "money"),
            CETest.Of("offers.buyout.rules", "money rackets"),
            CETest.Of("offers.expire.rules", ""),
            CETest.Of("takeover.demand.rules", "money"),
            CETest.Of("takeover.siege.rules", ""),
            CETest.Of("takeover.cars.rules", ""),
            CETest.Of("takeover.strength.rules", ""),
            CETest.Of("takeover.calm.rules", ""),
            CETest.Of("takeover.off.rules", ""),
            CETest.Of("takeover.guard.rules", "crew"),
            CETest.Of("takeover.held.rules", "crew"),
            CETest.Of("takeover.retake.rules", ""),
            CETest.Of("takeover.buyback.rules", "money"),
            CETest.Of("takeover.weardown.rules", ""),
            CETest.Of("takeover.strike.rules", "crew"),
            CETest.Of("rackets.upgrades.rules", "money"),
            CETest.Of("rackets.rank.rules", ""),
            CETest.Of("rackets.list.rules", ""),
            CETest.Of("turf.control.rules", "money"),
            CETest.Of("turf.street.rules", "takeover"),
            CETest.Of("war.back.rules", "money"),
            CETest.Of("war.win.rules", "money"),
            CETest.Of("war.arms.rules", "money"),
            CETest.Of("story.racket.rules", ""),
            CETest.Of("story.lieutenant.rules", ""),
            CETest.Of("story.war.rules", "war"),
            CETest.Of("story.crackdown.rules", "heat"),
            CETest.Of("story.stronghold.rules", "gangs"),
            CETest.Of("crew.loyalty.rules", "money"),
            CETest.Of("crew.restless.rules", "gangs"),
            CETest.Of("rackets.spots.rules", ""),
            CETest.Of("rackets.pins.rules", ""),
            CETest.Of("rackets.switches.rules", ""),
            CETest.Of("rackets.table.rules", ""),
            CETest.Of("mods.listen.rules", ""),
            CETest.Of("money.wash.rules", ""),
            CETest.Of("money.officials.rules", "heat"),
            CETest.Of("money.base.rules", "rackets"),
            CETest.Of("jobs.stash.rules", "money gangs"),
            CETest.Of("jobs.witness.rules", "heat"),
            CETest.Of("jobs.late.rules", ""),
            CETest.Of("core.plugins.rules", ""),
            CETest.Of("core.debug.rules", ""),
            CETest.Of("core.despawn.world", ""),
            CETest.Of("rackets.guards.world", ""),
            CETest.Of("rackets.spots.world", ""),
            CETest.Of("rackets.pins.world", ""),
            CETest.Of("takeover.attack1.world", "fight"),
            CETest.Of("takeover.attack2.world", "fight"),
            CETest.Of("takeover.attack3.world", "fight"),
            CETest.Of("takeover.calloff.world", "fight car"),
            CETest.Of("takeover.standdown.world", "fight car"),
            CETest.Of("jobs.stash.world", "fight"),
            CETest.Of("jobs.shipment.world", "fight car"),
            CETest.Of("jobs.witness.world", "fight"),
            CETest.Of("jobs.car.world", "fight car"),
            CETest.Of("war.street.world", "fight")
        ];
        let features = this.Features();
        for f in features {
            let own = f.Tests();
            for test in own { ArrayPush(list, test); }
        }
        return list;
    }

    // Every rules test. Returns one line per check, with a summary first. Needs a loaded save.
    public func SelfTest() -> array<String> {
        let names: array<String>;
        let list = this.Tests();
        for test in list {
            if StrEndsWith(test.name, ".rules") { ArrayPush(names, test.name); }
        }
        return this.RunRules(names);
    }

    // What the rules tests are about: the first part of their names, each once.
    public func TestGroups() -> array<String> {
        let out: array<String>;
        let list = this.Tests();
        for test in list {
            let group = StrBeforeFirst(test.name, ".");
            if StrEndsWith(test.name, ".rules") && !ArrayContains(out, group) { ArrayPush(out, group); }
        }
        return out;
    }

    // The rules tests of one group.
    public func SelfTestGroup(group: String) -> array<String> {
        let names: array<String>;
        let list = this.Tests();
        for test in list {
            if StrEndsWith(test.name, ".rules") && StrBeginsWith(test.name, group + ".") { ArrayPush(names, test.name); }
        }
        return this.RunRules(names);
    }

    // One of them, by its full name.
    public func SelfTestOf(name: String) -> array<String> { return this.RunRules([name]); }

    // Runs each on its own blank empire, then puts every fact, V's eddies and
    // the settings back as they were.
    private func RunRules(names: array<String>) -> array<String> {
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
        let moneyBefore = this.GetPocket();
        let s = this.GetSettings();
        let savedPercents: array<Int32> = [s.incomePercent, s.pricePercent, s.wagePercent, s.heatPercent, s.gangPercent, s.offerChance];
        let savedFlags: array<Bool> = [s.raidsEnabled, s.gangHitsEnabled, s.ignoreStreetCred, s.takeoversEnabled, s.hostileTurf, s.heldFightBack, s.gangWars, s.storyEnabled, s.storyAnytime];

        // Other mods that listen hear nothing of what the tests do.
        let listeners = this.m_listeners;
        let toldReady = this.m_toldReady;
        let toldFight = this.m_toldFight;
        let toldGang = this.m_toldGang;
        let toldWhere = this.m_toldWhere;
        let toldRackets = this.m_toldRackets;
        let toldStates = this.m_toldStates;
        let toldTo = this.m_toldTo;
        ArrayClear(this.m_listeners);
        ArrayClear(this.m_toldTo);
        this.m_toldReady = false;

        this.m_quiet = true;
        for name in names {
            this.TestBlank();
            let before = ArraySize(this.m_testOut);
            if !this.RunRule(name) {
                let features = this.Features();
                for f in features {
                    if ArraySize(this.m_testOut) == before { f.SelfTest(this, name); }
                }
            }
            if ArraySize(this.m_testOut) == before { this.Check(false, name + " checked nothing"); }
        }

        // Put everything back.
        let i = 0;
        while i < ArraySize(keys) {
            this.SetFact(keys[i], saved[i]);
            i += 1;
        }
        this.m_listeners = listeners;
        this.m_toldReady = toldReady;
        this.m_toldFight = toldFight;
        this.m_toldGang = toldGang;
        this.m_toldWhere = toldWhere;
        this.m_toldRackets = toldRackets;
        this.m_toldStates = toldStates;
        this.m_toldTo = toldTo;
        let moneyNow = this.GetPocket();
        if moneyNow > moneyBefore {
            this.TakePocket(moneyNow - moneyBefore);
        } else if moneyNow < moneyBefore {
            this.GivePocket(moneyBefore - moneyNow);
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
        s.takeoversEnabled = savedFlags[3];
        s.hostileTurf = savedFlags[4];
        s.heldFightBack = savedFlags[5];
        s.gangWars = savedFlags[6];
        s.storyEnabled = savedFlags[7];
        s.storyAnytime = savedFlags[8];
        this.m_forceRoll = 0;
        this.m_testElse = false;
        this.m_quiet = false;
        this.m_testFight = "";
        this.Check(this.GetPocket() == moneyBefore, "V's eddies restored");

        let out = this.m_testOut;
        let failed = 0;
        for line in out {
            if StrBeginsWith(line, "FAIL") { failed += 1; }
        }
        ArrayInsert(out, 0, failed == 0 ? "Self-test passed: " + IntToString(ArraySize(out)) + " checks" : "Self-test FAILED: " + IntToString(failed) + " of " + IntToString(ArraySize(out)) + " checks");
        return out;
    }
    // One of the rules' own tests; false when it belongs to a feature.
    private func RunRule(name: String) -> Bool {
        if Equals(name, "core.format.rules") { this.TestFormat(); return true; }
        if Equals(name, "rackets.buy.rules") { this.TestBuying(); return true; }
        if Equals(name, "rackets.income.rules") { this.TestIncome(); return true; }
        if Equals(name, "rackets.collect.rules") { this.TestCollecting(); return true; }
        if Equals(name, "crew.hire.rules") { this.TestHiring(); return true; }
        if Equals(name, "jobs.board.rules") { this.TestBoard(); return true; }
        if Equals(name, "jobs.send.rules") { this.TestSending(); return true; }
        if Equals(name, "crew.unpaid.rules") { this.TestUnpaid(); return true; }
        if Equals(name, "gangs.tribute.rules") { this.TestTribute(); return true; }
        if Equals(name, "rackets.closed.rules") { this.TestClosed(); return true; }
        if Equals(name, "offers.accept.rules") { this.TestOffers(); return true; }
        if Equals(name, "offers.buyout.rules") { this.TestBuyout(); return true; }
        if Equals(name, "offers.expire.rules") { this.TestExpiry(); return true; }
        if Equals(name, "takeover.demand.rules") { this.TestDemand(); return true; }
        if Equals(name, "takeover.siege.rules") { this.TestSiege(); return true; }
        if Equals(name, "takeover.cars.rules") { this.TestCars(); return true; }
        if Equals(name, "takeover.strength.rules") { this.TestStrength(); return true; }
        if Equals(name, "takeover.calm.rules") { this.TestCalm(); return true; }
        if Equals(name, "takeover.off.rules") { this.TestOff(); return true; }
        if Equals(name, "takeover.guard.rules") { this.TestGuarding(); return true; }
        if Equals(name, "takeover.held.rules") { this.TestHeld(); return true; }
        if Equals(name, "takeover.retake.rules") { this.TestRetake(); return true; }
        if Equals(name, "takeover.buyback.rules") { this.TestBuyBack(); return true; }
        if Equals(name, "takeover.weardown.rules") { this.TestWearDown(); return true; }
        if Equals(name, "takeover.strike.rules") { this.TestStrike(); return true; }
        if Equals(name, "rackets.upgrades.rules") { this.TestUpgrades(); return true; }
        if Equals(name, "rackets.rank.rules") { this.TestRank(); return true; }
        if Equals(name, "rackets.list.rules") { this.TestList(); return true; }
        if Equals(name, "turf.control.rules") { this.TestControl(); return true; }
        if Equals(name, "turf.street.rules") { this.TestStreet(); return true; }
        if Equals(name, "war.back.rules") { this.TestBacking(); return true; }
        if Equals(name, "war.win.rules") { this.TestWarWon(); return true; }
        if Equals(name, "war.arms.rules") { this.TestArms(); return true; }
        if Equals(name, "story.racket.rules") { this.TestStoryRacket(); return true; }
        if Equals(name, "story.lieutenant.rules") { this.TestStoryLieutenant(); return true; }
        if Equals(name, "story.war.rules") { this.TestStoryWar(); return true; }
        if Equals(name, "story.crackdown.rules") { this.TestStoryCrackdown(); return true; }
        if Equals(name, "story.stronghold.rules") { this.TestStoryStronghold(); return true; }
        if Equals(name, "crew.loyalty.rules") { this.TestLoyalty(); return true; }
        if Equals(name, "crew.restless.rules") { this.TestRestless(); return true; }
        if Equals(name, "rackets.spots.rules") { this.TestSpots(); return true; }
        if Equals(name, "rackets.pins.rules") { this.TestPins(); return true; }
        if Equals(name, "rackets.switches.rules") { this.TestSwitches(); return true; }
        if Equals(name, "rackets.table.rules") { this.TestTable(); return true; }
        if Equals(name, "mods.listen.rules") { this.TestListeners(); return true; }
        if Equals(name, "money.wash.rules") { this.TestWashing(); return true; }
        if Equals(name, "money.officials.rules") { this.TestOfficials(); return true; }
        if Equals(name, "money.base.rules") { this.TestBase(); return true; }
        if Equals(name, "jobs.stash.rules") { this.TestStashJob(); return true; }
        if Equals(name, "jobs.witness.rules") { this.TestWitnessJob(); return true; }
        if Equals(name, "jobs.late.rules") { this.TestLateJob(); return true; }
        if Equals(name, "core.plugins.rules") { this.TestPlugIns(); return true; }
        if Equals(name, "core.debug.rules") { this.TestDebug(); return true; }
        return false;
    }

    // Two rackets on Tyger Claws turf, the second behind cameras. Rolls fail, so the dice save nothing.
    private func StageTakeovers() -> Void {
        this.m_forceRoll = 1;
        this.GetSettings().takeoversEnabled = true;
        this.GetSettings().hostileTurf = true;
        this.SetFact("eday", 10);
        this.SetFact("lvl_kabuki_bd", 2);
        this.SetFact("lvl_jpt_pachinko", 3);
        this.SetFact("upg_jpt_pachinko", 1);   // cameras: stronger, and needs 80 pressure
    }

    // The story, waiting for this chapter to open.
    private func StageStory(chapter: Int32) -> Void {
        this.GetSettings().storyEnabled = true;
        this.GetSettings().storyAnytime = true;
        this.m_forceRoll = 1;
        this.SetFact("story", chapter);
    }

    // The first day whose first job is of this kind, or -1.
    private func DayOfJob(kind: Int32) -> Int32 {
        let day = 0;
        while day < 60 {
            let job = this.MakeJob(day, 0);
            if job.kind == kind { return day; }
            day += 1;
        }
        return -1;
    }

    private func TestFormat() -> Void {
        this.Check(Equals(CEFormat.Eddies(1234567), "1,234,567"), "format 1,234,567");
        this.Check(Equals(CEFormat.Eddies(-1000), "-1,000"), "format -1,000");
        this.Check(Equals(CEFormat.Eddies(0), "0"), "format 0");
    }

    private func TestBuying() -> Void {
        let kabuki = this.FindBusiness("kabuki_bd");
        let m0 = this.GetMoney();
        this.Check(Equals(this.Buy("kabuki_bd"), "") && this.GetLevel("kabuki_bd") == 1, "buy the Kabuki BD den");
        this.Check(this.GetMoney() == m0 - kabuki.cost, "takeover price taken");
        this.Check(!Equals(this.Buy("kabuki_bd"), ""), "cannot buy it twice");
        this.Check(Equals(this.Upgrade("kabuki_bd"), "") && this.GetLevel("kabuki_bd") == 2, "expand to level 2");
        this.Check(!Equals(this.Buy("no_such_place"), ""), "unknown business refused");
    }

    private func TestIncome() -> Void {
        let kabuki = this.FindBusiness("kabuki_bd");
        this.SetFact("lvl_kabuki_bd", 2);
        this.RunDays(1);
        let lvl2 = this.IncomeFor(kabuki, 2);
        let push = 2 * CEConfig.PressurePerLevel();
        this.Check(this.GetDay() == 1, "day counter advances");
        this.Check(this.GetTakings() == lvl2, "takings = level 2 income (" + IntToString(this.GetTakings()) + " vs " + IntToString(lvl2) + ")");
        this.Check(this.GetStat("earned") == lvl2, "lifetime earnings recorded");
        this.Check(this.GetPressure("tyger") == push - CEConfig.PressureDecay(), "Tyger Claws pressure builds on their turf");
        this.Check(this.GetPressure("valentinos") == 0, "no pressure from gangs you avoid");
    }

    private func TestCollecting() -> Void {
        let lvl2 = 3000;
        this.SetTakings(lvl2);
        let m1 = this.GetMoney() + this.GetDue();
        let heatBefore = this.GetHeat();
        this.Check(Equals(this.Collect(), "") && this.GetTakings() == 0, "collect empties the takings");
        this.Check(this.GetMoney() + this.GetDue() == m1 + lvl2, "collected eddies reach the outfit and V's ledger");
        this.Check(this.GetHeat() == heatBefore + CEConfig.HeatCollectBump(), "collecting adds heat");
        this.Check(!Equals(this.Collect(), ""), "nothing left to collect");
        this.Check(Equals(this.Bribe(), "") && this.GetHeat() == 0, "bribe cools heat");
        this.Check(!Equals(this.Bribe(), ""), "no bribe at zero heat");
    }

    private func TestHiring() -> Void {
        let kabuki = this.FindBusiness("kabuki_bd");
        let lvl2 = this.IncomeFor(kabuki, 2);
        let push = 2 * CEConfig.PressurePerLevel();
        this.SetFact("lvl_kabuki_bd", 2);
        this.RunDays(1);
        this.SetTakings(0);
        let brick = this.FindCrew("brick");
        this.Check(Equals(this.Hire("brick"), "") && this.IsHired("brick"), "hire Brick");
        this.Check(!Equals(this.Hire("brick"), ""), "cannot hire twice");
        this.RunDays(1);
        this.Check(this.GetTakings() == lvl2 - brick.wage, "wage paid from the takings");
        this.Check(this.GetPressure("tyger") == 2 * (push - CEConfig.PressureDecay()) - CEConfig.MusclePressureDecay(), "Brick slows gang pressure");
    }

    private func TestBoard() -> Void {
        this.SetFact("eday", 2);
        let board = this.GetJobs();
        this.Check(ArraySize(board) == CEConfig.BaseJobsPerDay(), "three jobs on the board (" + IntToString(ArraySize(board)) + ", rank " + IntToString(this.GetRank()) + ")");
        let at = 0;
        while at < 60 {
            let probe = this.MakeJob(at, 0);
            this.Check(StrLen(probe.district) > 0 && IsDefined(this.FindGang(probe.turf)), "job on day " + IntToString(at) + " has a place");
            at += 7;
        }
        this.Check(this.DayOfJob(0) >= 0 && this.DayOfJob(2) >= 0, "the board offers stash hits and witnesses");
    }

    private func TestSending() -> Void {
        let brick = this.FindCrew("brick");
        this.SetFact("lvl_kabuki_bd", 2);
        this.SetFact("crew_brick", 1);
        this.SetFact("eday", 2);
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
    }

    private func TestUnpaid() -> Void {
        this.SetFact("lvl_kabuki_bd", 2);
        this.Check(Equals(this.Hire("kenji"), ""), "hire Kenji");
        this.SetTakings(0);
        let wallet = this.GetMoney();
        this.TakeMoney(wallet);
        this.SetFact("lvl_kabuki_bd", 0);
        this.RunDays(1);
        this.Check(!this.IsHired("kenji"), "unpaid crew walk");
    }

    private func TestTribute() -> Void {
        this.SetFact("press_tyger", 60);
        this.Check(Equals(this.Tribute("tyger"), "") && this.GetPressure("tyger") == 60 - CEConfig.TributeDrop(), "tribute cuts pressure");
        this.SetFact("press_animals", 0);
        this.Check(!Equals(this.Tribute("animals"), ""), "no tribute without pressure");
    }

    private func TestClosed() -> Void {
        this.SetFact("lvl_kabuki_bd", 2);
        this.SetFact("closed_kabuki_bd", this.GetDay() + 2 + 1);
        this.Check(this.ClosedDays("kabuki_bd") == 2 && this.GetPerDay() == 0, "a closed racket earns nothing");
    }

    private func TestOffers() -> Void {
        let kabuki = this.FindBusiness("kabuki_bd");
        let lvl2 = this.IncomeFor(kabuki, 2);
        this.SetFact("lvl_kabuki_bd", 2);
        this.SetFact("eday", 2);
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
        this.SetTakings(0);
        this.m_forceRoll = 1;
        this.RunDays(4);
        this.Check(this.GetTakings() == 3 * (lvl2 + lvl2 / 2) + lvl2, "and is paid on three days, not on the fourth");
    }

    private func TestBuyout() -> Void {
        this.SetFact("lvl_kabuki_bd", 2);
        this.SetFact("eday", 2);
        this.PutOffer(0, 5, this.GetDay());
        this.SetFact("base_id", this.BusinessIndex("kabuki_bd") + 1);
        this.SetFact("base_lvl", 2);
        let buyout = this.MakeOffer(0);
        let m2 = this.GetMoney();
        this.Check(IsDefined(buyout) && Equals(this.AcceptOffer(0), "") && this.GetLevel("kabuki_bd") == 0, "sell the racket to the corpo");
        this.Check(this.GetMoney() == m2 + buyout.amount, "sale price paid to V");
        this.SetFact("lvl_kabuki_bd", 1);
        this.Check(Equals(this.GetBase(), "") && this.BaseLevel() == 0, "a headquarters sold with its racket does not come back with it");
    }

    private func TestExpiry() -> Void {
        this.PutOffer(0, 0, 0);
        this.SetFact("eday", CEConfig.OfferLifetime() + 1);
        this.SetFact("press_tyger", 40);
        this.ExpireOffers(this.GetDay());
        this.Check(this.GetFact("offer_0") == 0, "old offers expire");
    }

    private func TestDemand() -> Void {
        this.StageTakeovers();
        this.SetFact("press_tyger", 90);
        this.m_testElse = true;
        this.RunTakeovers(this.GetDay());
        this.Check(!this.IsThreatened("kabuki_bd"), "no demand while somebody else than V is played");
        this.m_forceRoll = 2;
        let unasked = this.Happens(1.0);
        this.m_testElse = false;
        this.Check(!unasked && this.Happens(1.0), "what comes unasked only comes to V");
        this.m_forceRoll = 0;
        this.RunTakeovers(this.GetDay());
        this.Check(this.IsThreatened("kabuki_bd") && this.ThreatDays("kabuki_bd") == CEConfig.DemandDays(), "Tyger Claws demand their weakest racket at 90 pressure");
        this.Check(!this.IsThreatened("jpt_pachinko"), "one demand at a time per gang");
        let slot = this.DemandSlot("kabuki_bd");
        this.Check(slot >= 0, "the demand lands in the inbox");
        let demandCost = this.GetDemandCost("tyger");
        let m3 = this.GetMoney();
        this.Check(Equals(this.AcceptOffer(slot), "") && !this.IsThreatened("kabuki_bd") && this.GetPressure("tyger") == 90 - CEConfig.DemandPaidDrop() && this.GetMoney() == m3 - demandCost, "paying them off ends the threat");
    }

    // Attackers on the road: who rides, whose car it is, and where it lets them out.
    private func TestCars() -> Void {
        let ok = true;
        let n = 0;
        while n <= 28 {
            let seats = n % 2 == 0 ? 4 : 2;
            let sizes = CEArrivalConfig.Split(n / 2, seats);
            let sum = 0;
            for size in sizes {
                sum += size;
                if size < 1 || size > seats { ok = false; }
            }
            if sum != Min(n / 2, seats * CEArrivalConfig.MostCars()) || ArraySize(sizes) > CEArrivalConfig.MostCars() { ok = false; }
            n += 1;
        }
        this.Check(ok, "cars: up to twelve attackers fit in as many cars as they need");
        let missing = "";
        let gangs = this.GetGangs();
        for g in gangs {
            let cars = CEArrivalConfig.Cars(g.id);
            for car in cars { if CEArrivalConfig.SeatsIn(car) == 0 { missing += " " + car; } }
            if StrLen(CEArrivalConfig.Pick(g.id, CEArrivalConfig.Seats())) == 0 { missing += " " + g.id + " without " + IntToString(CEArrivalConfig.Seats()) + " seats"; }
        }
        this.Check(StrLen(missing) == 0, "cars: every gang's cars are in the game" + missing);
        this.Check(CEArrivalConfig.Stop(90.0, 0.0, 10.0, false) == 0 && CEArrivalConfig.Stop(20.0, 0.0, 10.0, false) == 1, "cars: they drive until they are near, and get out there");
        this.Check(CEArrivalConfig.Stop(50.0, 5.0, 10.0, false) == 1 && CEArrivalConfig.Stop(50.0, 0.0, 10.0, true) == 1, "cars: held up or shot at on the way they get out");
        this.Check(!CEArrivalConfig.Asks(110.0, 5.0) && CEArrivalConfig.Asks(70.0, 0.0) && CEArrivalConfig.Asks(110.0, 31.0), "cars: they set out once V is near, or has kept them waiting long enough");
        this.Check(CEArrivalConfig.Stop(90.0, CEArrivalConfig.Stood(90.0, 0.0, 10.0), 20.0, false) == 0 && CEArrivalConfig.Stop(90.0, CEArrivalConfig.Stood(90.0, 0.0, 16.0), 20.0, false) == 1 && CEArrivalConfig.Stop(150.0, CEArrivalConfig.Stood(150.0, 0.0, 16.0), 20.0, false) == 2, "cars: one that drives on without getting nearer is given up long before its time is out");
        this.Check(CEArrivalConfig.Stop(50.0, CEArrivalConfig.Stood(50.0, 0.0, 9.0), 20.0, false) == 1, "cars: close by, sooner still");
        let from = new Vector4(0.0, 0.0, 0.0, 1.0);
        let north = new Vector4(0.0, 1.0, 0.0, 0.0);
        this.Check(CEWorldUtil.IsAhead(from, north, new Vector4(3.0, 20.0, 0.0, 1.0)) && !CEWorldUtil.IsAhead(from, north, new Vector4(3.0, -20.0, 0.0, 1.0)) && CEWorldUtil.IsAhead(from, north, new Vector4(3.0, -5.0, 0.0, 1.0)), "on foot: they start behind V, but not right behind");
        this.Check(CEArrivalConfig.Stop(100.0, 5.0, 20.0, false) == 0 && CEArrivalConfig.Stop(100.0, 13.0, 20.0, false) == 2 && CEArrivalConfig.Stop(100.0, 0.0, 60.0, false) == 2, "cars: a car that never gets near is given up");
    }

    private func TestSiege() -> Void {
        this.StageTakeovers();
        this.SetFact("press_tyger", 90);
        this.RunTakeovers(this.GetDay());
        this.SetFact("eday", this.GetDay() + CEConfig.DemandDays());
        this.m_testElse = true;
        this.RunTakeovers(this.GetDay());
        this.Check(this.IsThreatened("kabuki_bd") && !this.IsUnderSiege("kabuki_bd"), "the attack waits until V is back");
        this.m_testElse = false;
        this.RunTakeovers(this.GetDay());
        let sieges = this.GetSieges();
        this.Check(this.IsUnderSiege("kabuki_bd") && ArraySize(sieges) == 1, "they attack when time runs out");
        this.Check(this.IsGangHostileIn("tyger", "Kabuki Watson ") && !this.IsGangHostileIn("valentinos", "Kabuki Watson ") && !this.IsGangHostileIn("tyger", "Heywood "), "Tyger Claws turn hostile in Kabuki only");
        this.ReportDefense("kabuki_bd", true);
        this.Check(!this.IsUnderSiege("kabuki_bd") && this.IsOwned("kabuki_bd") && this.GetPressure("tyger") == 90 - CEConfig.HoldDropInPerson(), "fighting them off in person keeps the racket");
    }

    private func TestStrength() -> Void {
        this.StageTakeovers();
        // How angry they are decides how hard they come.
        let kab = this.FindBusiness("kabuki_bd");
        this.SetFact("press_tyger", 49);
        let calm = this.AngerAt("kabuki_bd");
        this.SetFact("press_tyger", 50);
        let cross = this.AngerAt("kabuki_bd");
        this.SetFact("press_tyger", 65);
        let angry = this.AngerAt("kabuki_bd");
        this.SetFact("press_tyger", 75);
        this.Check(calm == 0 && cross == 1 && angry == 2 && this.AngerAt("kabuki_bd") == 3, "below 50 pressure they don't bother; past it they come harder and harder");
        this.StartSiege(kab, this.GetDay(), 1);
        let few = this.AttackerCount("kabuki_bd");
        let light = this.GetAttackOn("kabuki_bd");
        this.Check(!this.IsGangHostileIn("tyger", "Kabuki Watson "), "a few hotheads don't turn the whole neighbourhood");
        this.StartSiege(kab, this.GetDay(), 2);
        let some = this.AttackerCount("kabuki_bd");
        let medium = this.GetAttackOn("kabuki_bd");
        this.StartSiege(kab, this.GetDay(), 3);
        this.Check(few == 2 && some == 3 && this.AttackerCount("kabuki_bd") == 4, "2 hotheads, a crew of 3, 4 in force");
        this.Check(light < medium && medium < this.GetAttackOn("kabuki_bd"), "lighter attacks are easier on the guards");
        this.SetFact("press_tyger", 60);
        this.SetTakings(1000);
        this.StartSiege(kab, this.GetDay(), 1);
        this.SettleSiege(kab, false, false);
        this.Check(this.IsOwned("kabuki_bd") && this.ClosedDays("kabuki_bd") == CEConfig.GangHitCloseDays() && this.GetTakings() == 800 && this.GetPressure("tyger") == 40, "losing a light attack costs takings and two days, not the racket");
    }

    private func TestCalm() -> Void {
        this.StageTakeovers();
        this.SetFact("press_tyger", 90);
        this.RunTakeovers(this.GetDay());
        this.SetFact("press_tyger", 30);
        this.SetFact("eday", this.GetDay() + CEConfig.DemandDays());
        this.RunTakeovers(this.GetDay());
        this.Check(!this.IsThreatened("kabuki_bd") && !this.IsUnderSiege("kabuki_bd") && this.DemandSlot("kabuki_bd") < 0, "calm them down before they come and they stay home");
        this.SetFact("press_tyger", 90);
        this.StartSiege(this.FindBusiness("kabuki_bd"), this.GetDay(), 3);
        this.PutOffer(0, 0, this.GetDay());
        this.Check(Equals(this.AcceptOffer(0), "") && !this.GangIsAttacking("tyger") && this.GetPressure("tyger") == 0 && this.IsOwned("kabuki_bd"), "a truce calls off an attack under way");
    }

    // A demand and an attack are open when the setting is turned off.
    private func TestOff() -> Void {
        this.StageTakeovers();
        this.SetFact("press_tyger", 90);
        this.RunTakeovers(this.GetDay());
        this.StartSiege(this.FindBusiness("jpt_pachinko"), this.GetDay(), 3);
        this.Check(this.IsThreatened("kabuki_bd") && this.IsUnderSiege("jpt_pachinko"), "a demand and an attack are open");
        this.GetSettings().takeoversEnabled = false;
        this.RunDays(1);
        this.Check(!this.GangIsAttacking("tyger") && this.DemandSlot("kabuki_bd") < 0, "takeovers turned off, both are called off");
        this.Check(this.IsOwned("kabuki_bd") && this.IsOwned("jpt_pachinko"), "and nothing is lost");
    }

    private func TestGuarding() -> Void {
        this.StageTakeovers();
        let brick = this.FindCrew("brick");
        this.Check(Equals(this.Hire("brick"), ""), "hire Brick");
        let d1 = this.GetDefense("kabuki_bd");
        this.Check(Equals(this.PostGuard("brick", "kabuki_bd"), "") && this.GetDefense("kabuki_bd") == d1 + brick.skill + CEConfig.GuardMuscleBonus(), "Brick on guard adds his skill and muscle");
        this.Check(this.StreetGuards("kabuki_bd") == 2 + (this.HasUpgrade("kabuki_bd", 3) ? 2 : 0) && this.StreetGuards("heywood_chop") == (this.IsOwned("heywood_chop") ? 1 : 0), "a lookout and Brick stand outside");
        this.Check(!this.IsFree("brick") && !IsDefined(this.BestFreeCrew()), "a guard takes no jobs");
    }

    private func TestHeld() -> Void {
        this.StageTakeovers();
        this.SetFact("crew_brick", 1);
        this.PostGuard("brick", "kabuki_bd");
        this.SetFact("press_tyger", 78);   // past the Kabuki line, short of the guarded-by-cameras parlour
        this.RunTakeovers(this.GetDay());
        this.SetFact("eday", this.GetDay() + CEConfig.DemandDays());
        this.RunTakeovers(this.GetDay());
        this.SetFact("eday", this.GetDay() + CEConfig.SiegeDays());
        this.m_testFight = "kabuki_bd";
        this.RunTakeovers(this.GetDay());
        this.Check(this.IsUnderSiege("kabuki_bd") && this.IsOwned("kabuki_bd"), "the deadline waits while V is fighting them there");
        this.m_testFight = "";
        this.RunTakeovers(this.GetDay());
        this.Check(this.IsHeld("kabuki_bd") && !this.IsOwned("kabuki_bd") && this.GetPerDay() == this.IncomeFor(this.FindBusiness("jpt_pachinko"), 3), "nobody came and the dice failed: the gang takes it");
        this.Check(Equals(this.GetCrewPost("brick"), "") && this.CrewDaysLeft("brick") > 0, "the guard is hurt and loses his post");
        this.Check(this.IsGangHostileIn("tyger", "Kabuki Watson "), "their turf stays hostile while they hold it");
        this.Check(!Equals(this.Buy("kabuki_bd"), ""), "a held racket cannot be bought outright");
    }

    private func TestRetake() -> Void {
        this.StageTakeovers();
        this.SetFact("press_tyger", 78);
        this.LoseRacket(this.FindBusiness("kabuki_bd"));
        this.Check(!Equals(this.StartRetake("kabuki_bd"), ""), "a retake needs the racket's location");
        this.SetFact("posset_kabuki_bd", 1);
        let started = this.StartRetake("kabuki_bd");
        let retakes = this.GetRetakes();
        this.Check(Equals(started, "") && ArraySize(retakes) == 1, "the retake mission opens");
        this.ReportRetake("kabuki_bd");
        this.Check(this.IsOwned("kabuki_bd") && this.ClosedDays("kabuki_bd") == 1 && !this.IsGangHostileIn("tyger", "Kabuki Watson "), "winning it back returns it, closed a day");
    }

    private func TestBuyBack() -> Void {
        this.StageTakeovers();
        this.LoseRacket(this.FindBusiness("kabuki_bd"));
        let buyBack = this.BuyBackCost(this.FindBusiness("kabuki_bd"));
        let m4 = this.GetMoney();
        this.Check(Equals(this.BuyBack("kabuki_bd"), "") && this.IsOwned("kabuki_bd") && this.GetMoney() == m4 - buyBack, "or buy it back at a markup");
    }

    private func TestWearDown() -> Void {
        let s = this.GetSettings();
        this.StageTakeovers();
        this.SetFact("posset_kabuki_bd", 1);
        // Wearing them down: kills at the held racket add up, fade a little each
        // day, and enough of them win it back.
        s.heldFightBack = true;
        this.LoseRacket(this.FindBusiness("kabuki_bd"));
        let target = this.WearTarget("kabuki_bd");
        let wearable = this.GetWearable();
        this.Check(ArraySize(wearable) == 1 && target == CEConfig.WearBase() + this.FindGang("tyger").strength / 2, "a marked held racket keeps sending soldiers (" + IntToString(target) + " to wear down)");
        this.Check(!this.AddWear("kabuki_bd", 10) && this.GetWear("kabuki_bd") == 10, "kills count toward wearing them down");
        this.RunTakeovers(this.GetDay());
        this.Check(this.GetWear("kabuki_bd") == 10 - CEConfig.WearDecayPerDay(), "the tally fades a little each day");
        this.Check(this.AddWear("kabuki_bd", target) && this.IsOwned("kabuki_bd") && this.GetWear("kabuki_bd") == 0, "enough of them and they give it up");
        s.heldFightBack = false;
        let noFight = this.GetWearable();
        this.LoseRacket(this.FindBusiness("kabuki_bd"));
        let noFightHeld = this.GetWearable();
        this.Check(ArraySize(noFight) == 0 && ArraySize(noFightHeld) == 0, "the setting turns it off");
        this.Check(Equals(this.DebugRestore("kabuki_bd"), "") && this.IsOwned("kabuki_bd"), "test button hands it back");
    }

    private func TestStrike() -> Void {
        this.StageTakeovers();
        this.SetFact("crew_brick", 1);
        this.SetFact("press_tyger", 90);
        this.RunTakeovers(this.GetDay());
        this.m_forceRoll = 2;
        this.Check(Equals(this.StrikeBack("tyger"), "") && this.IsStriking("brick"), "send Brick to strike the Tyger Claws");
        this.RunDays(1);
        this.Check(!this.IsThreatened("kabuki_bd") && this.GetPressure("tyger") <= CEConfig.PressureMax() - CEConfig.StrikePressureDrop() && this.IsFree("brick"), "a successful strike calls off their move");
        this.m_forceRoll = 1;
    }

    private func TestUpgrades() -> Void {
        this.m_forceRoll = 1;
        let kabuki = this.FindBusiness("kabuki_bd");
        this.SetFact("lvl_kabuki_bd", 2);
        let catalog = this.GetRacketUpgrades();
        let cams = catalog[0];
        let m5 = this.GetMoney();
        this.Check(Equals(this.BuyRacketUpgrade("kabuki_bd", 0), "") && this.HasUpgrade("kabuki_bd", 0) && this.GetMoney() == m5 - this.RacketUpgradePrice(kabuki, cams), "install security cameras");
        this.Check(!Equals(this.BuyRacketUpgrade("kabuki_bd", 0), ""), "cannot install them twice");
        this.Check(this.TakeoverThresholdFor("kabuki_bd") == CEConfig.TakeoverThreshold() + 5, "cameras raise the line for demands");
        let before = this.DayIncome(kabuki);
        this.Check(Equals(this.BuyRacketUpgrade("kabuki_bd", 7), "") && this.DayIncome(kabuki) == before + this.IncomeFor(kabuki, 2) * 15 / 100, "better stock adds 15% income");
        this.Check(Equals(this.BuyRacketUpgrade("kabuki_bd", 3), "") && this.GetUpkeep() == 250, "hired guns cost E$250 a day");
        let fullCost = this.GetDemandCost("tyger");
        this.Check(Equals(this.BuyEmpireUpgrade(6), "") && this.GetDemandCost("tyger") == fullCost * 7 / 10, "a war chest cuts demands by 30%");
        this.LoseRacket(kabuki);
        this.Check(!this.HasUpgrade("kabuki_bd", 0) && !this.HasUpgrade("kabuki_bd", 3) && this.HasUpgrade("kabuki_bd", 7), "losing a racket strips its security, not its stock");
    }

    private func TestRank() -> Void {
        this.SetFact("stat_earned", 100000);
        this.Check(this.GetRank() == 2 && this.JobsPerDay() == 4, "rank 2 adds a job slot");
    }

    private func TestList() -> Void {
        let ids: array<String>;
        for b in this.GetBusinesses() {
            this.Check(!ArrayContains(ids, b.id) && IsDefined(this.FindGang(b.gang)), "racket " + b.id + " is sound");
            ArrayPush(ids, b.id);
        }
        let districts = this.GetDistricts();
        let thin = "";
        for d in districts { if this.DistrictTotal(d) < 3 { thin += " " + d; } }
        this.Check(ArraySize(districts) == 8 && Equals(thin, ""), "eight districts, at least three rackets in each" + thin);
    }

    private func TestControl() -> Void {
        this.GetSettings().takeoversEnabled = true;
        this.GetSettings().hostileTurf = true;
        let kabuki = this.FindBusiness("kabuki_bd");
        this.SetFact("lvl_kabuki_bd", 1);
        let alone = this.DayIncome(kabuki);
        this.Check(this.GetControl("Watson") == 1 && this.GangRespectIn("tyger", "Kabuki Watson ") == 0, "one racket is a foothold");
        this.TestControlOf("Watson", 2);
        this.Check(this.GetControl("Watson") == 2 && this.DistrictOwned("Watson") * 3 >= this.DistrictTotal("Watson") * 2 && (this.DistrictOwned("Watson") - 1) * 3 < this.DistrictTotal("Watson") * 2 && this.DayIncome(kabuki) == alone + alone / 10, "two thirds of them make it yours, +10% income");
        this.Check(this.GangRespectIn("tyger", "Kabuki Watson ") == 1 && this.GangRespectIn("tyger", "Heywood ") == 0, "the local gang turns neutral there only");
        this.TestControlOf("Watson", 3);
        this.Check(this.GetControl("Watson") == 3 && this.DayIncome(kabuki) == alone + alone / 5 && this.GangRespectIn("tyger", "Kabuki Watson ") == 2, "all of them lock it down");
    }

    private func TestStreet() -> Void {
        this.GetSettings().takeoversEnabled = true;
        this.GetSettings().hostileTurf = true;
        this.TestControlOf("Watson", 3);
        this.SetFact("siege_kabuki_bd", 5);
        this.Check(this.GangRespectIn("tyger", "Kabuki Watson ") == 0, "respect ends while they attack");
        this.SetFact("turf_kabuki_bd", 1);
        this.SetFact("turfx_kabuki_bd", -1250);
        let street = this.GetFightLocation("kabuki_bd");
        this.Check(this.IsTurfWar("kabuki_bd") && AbsF(street.X + 125.0) < 0.01, "an attack on controlled turf is fought in the street");
        this.SetFact("siege_kabuki_bd", 0);
        this.Check(!this.IsTurfWar("kabuki_bd"), "the turf war ends with the attack");
    }

    private func TestBacking() -> Void {
        this.m_forceRoll = 1;   // the drift goes against gang A
        this.SetFact("press_tyger", 50);
        this.Check(this.StartWar("tyger") && this.IsAtWar("tyger") && this.IsWarOn(), "a war breaks out");
        let ally = this.GetWarA(0);
        let enemy = this.GetWarB(0);
        let m6 = this.GetMoney();
        this.Check(Equals(this.BackGang(ally), "") && this.GetWarScore(0) == CETerritory.WarBackScore() && this.GetMoney() == m6 - this.GetWarBackCost(), "back the " + ally);
        this.Check(!Equals(this.BackGang(enemy), "") && !Equals(this.ArmBothSides(), ""), "no switching sides");
        this.SetFact("posset_kabuki_bd", 1);
        this.Check(Equals(this.GetWarSite(), "kabuki_bd"), "today's street fight has a place");
        this.Check(this.WarAt("kabuki_bd") == 0, "and a war it belongs to");
        this.MarkSkirmish();
        this.Check(Equals(this.GetWarSite(), ""), "one street fight a day");
        this.TestManyWars(ally, enemy);
    }

    // Every pair of neighbours may fight again.
    private func TestRested() -> Void {
        let borders = CETerritory.Borders();
        let pair = 0;
        while pair < ArraySize(borders) {
            this.SetFact("war_rest_" + IntToString(pair), 0);
            pair += 1;
        }
    }

    // Wars beside the first: each has its own score and side, and a gang is in two at most.
    private func TestManyWars(ally: String, enemy: String) -> Void {
        let started = 1;
        while this.StartWar("") { started += 1; }
        this.Check(started == CETerritory.MaxWars() && this.WarCount() == started, "wars go on side by side, " + IntToString(started) + " at most");
        let crowded = false;
        let twice = false;
        for g in this.GetGangs() {
            if this.WarCountOf(g.id) > CETerritory.WarsPerGang() { crowded = true; }
        }
        for slot in this.GetWars() {
            if slot > 0 && this.WarBetween(this.GetWarA(slot), this.GetWarB(slot)) != slot { twice = true; }
        }
        this.Check(!crowded && !twice, "no gang is in more than " + IntToString(CETerritory.WarsPerGang()) + ", and no two fight twice");
        this.Check(this.GetWarSide(1) == 0 && this.GetWarScore(1) == 0 && this.GetWarSide(0) == 1, "V's side in one war is no side in the next");
        let other = this.GetWarB(1);
        let money = this.GetMoney();
        this.Check(Equals(this.BackGangIn(1, other), "") && this.GetWarSide(1) == 2 && this.GetWarScore(1) == -CETerritory.WarBackScore() && this.GetMoney() == money - this.GetWarBackCost(), "and V can pick one there too");
        this.Check(Equals(this.BackedAgainst(other, this.GangIndex(this.GetWarA(1)) + 1), this.GetWarA(1)) && !Equals(this.BackGangIn(1, this.GetWarA(1)), ""), "against the gang it fights there, and only once");
        this.Check(Equals(this.ArmBoth(2), "") && this.GetWarSide(2) == 3 && this.RunWar(1) == CETerritory.WarArmsPerDay(), "arming both sides of a third pays for that one");
        let borders = CETerritory.Borders();
        let pairA = ArrayFindFirst(borders, this.GetWarA(0) + ":" + this.GetWarB(0));
        let pairB = ArrayFindFirst(borders, this.GetWarA(2) + ":" + this.GetWarB(2));
        this.StopWar(1);
        this.Check(this.IsWarSlot(0) && !this.IsWarSlot(1) && this.IsWarSlot(2) && this.GetWarSide(0) == 1, "one ends and the others go on");
        this.SetFact("gweak_" + enemy, 0);
        this.StopWars();
        this.Check(!this.IsWarOn() && !this.IsAtWar(ally), "until none is left");
        this.Check(pairA != pairB && this.IsPairResting(pairA) && this.IsPairResting(pairB), "and every pair that stopped rests, not only the last");
        // Old enemies find each other far more often than strangers do.
        let old = 0;
        let n = 0;
        while n < 60 {
            this.TestRested();
            if this.StartWar("") && this.AreRivals(this.GetWarA(0), this.GetWarB(0)) { old += 1; }
            this.StopWars();
            n += 1;
        }
        this.TestRested();
        this.SetFact("war_cool", 0);
        this.Check(old > 36, "old enemies go to war most often (" + IntToString(old) + " of 60)");
    }

    private func TestWarWon() -> Void {
        this.m_forceRoll = 1;   // the drift goes against gang A
        this.StartWar("tyger");
        let ally = this.GetWarA(0);
        let enemy = this.GetWarB(0);
        this.BackGang(ally);
        this.AddWarScore(0, 50);
        this.SetFact("war_cool", 9999);   // no second war while this one is counted
        let m7 = this.GetMoney();
        let warDay = 1;
        while warDay <= CETerritory.WarDays() + CETerritory.WarRivalDays() {
            this.RunWar(warDay);
            warDay += 1;
        }
        this.Check(!this.IsWarOn() && this.GetStat("warswon") == 1 && this.GetMoney() == m7 + CETerritory.WarReward(), "V's side wins and pays");
        this.Check(this.IsWeakGang(enemy) && this.GetPressure(enemy) == 0 && !this.IsWeakGang(ally), "the losers are weak for a while");
    }

    private func TestArms() -> Void {
        this.m_forceRoll = 1;   // the drift goes against gang A
        this.SetFact("war_cool", 9999);
        this.Check(this.StartWar("tyger") && Equals(this.ArmBothSides(), "") && this.RunWar(1) == CETerritory.WarArmsPerDay(), "arming both sides pays daily");
    }

    private func TestStoryRacket() -> Void {
        this.StageStory(0);
        this.StoryTick();
        this.StoryTick();
        this.Check(this.GetChapter() == 1 && this.IsChapterOpen(), "chapter 1 opens");
        this.SetFact("lvl_kabuki_bd", 1);
        this.SetFact("posset_kabuki_bd", 1);
        let m8 = this.GetMoney();
        this.StoryTick();
        this.Check(this.GetChapter() == 2 && this.GetMoney() == m8 + CEStory.Reward(1), "a racket finishes it and the fixer pays");
        this.StoryTick();
        this.Check(!this.IsChapterOpen() && Equals(this.GetLieutenantAt(), ""), "chapter 2 waits for Corner boss");
    }

    private func TestStoryLieutenant() -> Void {
        this.StageStory(2);
        this.SetFact("lvl_kabuki_bd", 1);
        this.SetFact("posset_kabuki_bd", 1);
        this.SetFact("stat_earned", 25000);
        this.StoryTick();
        this.Check(Equals(this.GetStoryGang(), "tyger") && Equals(this.GetLieutenantAt(), "kabuki_bd"), "the lieutenant turns up at your racket");
        this.ReportLieutenant();
        this.Check(this.GetChapter() == 2 && Equals(this.GetLieutenantAt(), ""), "beaten once, they rest");
        this.SetFact("eday", CEStory.LieutenantRestDays() + 1);
        this.Check(Equals(this.GetLieutenantAt(), "kabuki_bd"), "and come back");
        this.ReportLieutenant();
        this.Check(this.GetChapter() == 3, "beaten twice, chapter 2 is done");
    }

    private func TestStoryWar() -> Void {
        this.StageStory(3);
        this.SetFact("lvl_kabuki_bd", 1);
        this.SetFact("posset_kabuki_bd", 1);
        this.SetFact("stat_earned", 100000);
        this.StoryTick();
        this.StoryTick();
        this.Check(this.IsAtWar("tyger"), "chapter 3 brings a war");
        this.SetFact("stat_warswon", 1);
        this.StoryTick();
        this.StopWars();
        this.Check(this.GetChapter() == 4, "winning it finishes chapter 3");
    }

    private func TestStoryCrackdown() -> Void {
        this.StageStory(4);
        this.SetFact("lvl_kabuki_bd", 1);
        this.SetFact("posset_kabuki_bd", 1);
        this.SetFact("stat_earned", 300000);
        this.StoryTick();
        this.Check(this.IsCrackdown() && this.GetHeat() == CEStory.CrackdownHeat(), "chapter 4 is a crackdown");
        this.SetFact("heat", 0);
        this.StoryTick();
        this.Check(this.GetChapter() == 4, "low heat alone is not enough");
        this.TestControlOf("Watson", 2);
        this.StoryTick();
        this.Check(this.GetChapter() == 5 && !this.IsCrackdown(), "with a district in hand it ends");
    }

    private func TestStoryStronghold() -> Void {
        this.StageStory(5);
        this.SetFact("lvl_kabuki_bd", 1);
        this.SetFact("posset_kabuki_bd", 1);
        this.SetFact("stat_earned", 750000);
        this.TestControlOf("Watson", 3);
        this.Check(Equals(this.StrongholdTarget("Watson"), ""), "no assault before chapter 5 opens");
        this.StoryTick();
        this.Check(Equals(this.StrongholdTarget("Watson"), "tyger") && Equals(this.StrongholdTarget("Heywood"), ""), "a locked-down district exposes its gang");
        this.SetFact("hold_g", this.GangIndex("tyger") + 1);
        this.SetFact("held_jpt_pachinko", 1);
        this.ReportStronghold();
        this.StoryTick();
        this.Check(this.IsBroken("tyger") && !this.IsStrongholdOpen() && !this.IsHeld("jpt_pachinko") && this.GetChapter() == 6, "taking the house breaks the gang and ends the story");
        this.RunGangs(this.GetDay(), 0);
        this.SetPressure("tyger", 90);
        this.Check(this.GetPressure("tyger") == 0, "a broken gang builds no pressure");
    }

    private func TestLoyalty() -> Void {
        this.Check(Equals(this.Hire("static"), "") && this.GetLoyalty("static") == CEConfig.LoyaltyStart(), "new crew start halfway");
        let mara = this.FindCrew("static");
        this.Check(Equals(this.PayBonus("static"), "") && this.GetLoyalty("static") == 65 && !Equals(this.PayBonus("static"), ""), "a bonus buys loyalty, once a day");
        this.AddLoyalty("static", 20);
        this.Check(this.IsLoyal("static") && this.SkillOf(mara) == mara.skill + CEConfig.LoyalSkill(), "loyal crew are better at everything");
        let purse = this.GetMoney();
        this.TakeMoney(purse);
        this.m_forceRoll = 1;
        this.RunDays(1);
        this.Check(this.IsHired("static") && this.GetLoyalty("static") == 85 - CEConfig.LoyaltyUnpaid(), "loyal crew stay through a missed payday");
    }

    private func TestRestless() -> Void {
        let mara = this.FindCrew("static");
        this.m_forceRoll = 1;
        this.SetFact("crew_static", 1);
        this.SetFact("loyal_static", 11);
        this.Check(this.RunRestless(mara, this.GetDay(), 1000) == 950 && this.IsHired("static"), "restless crew skim");
        this.SetFact("lvl_kabuki_bd", 1);
        this.SetPressure("tyger", 40);
        this.m_forceRoll = 2;
        this.RunRestless(mara, this.GetDay(), 0);
        this.Check(!this.IsHired("static") && this.GetPressure("tyger") == 65 && this.IsWeak("kabuki_bd"), "or sell you out to the gang leaning hardest");
    }

    // What another mod is told (ForMods/Events.reds), and what it can ask (ForMods/).
    private func TestListeners() -> Void {
        this.StageTakeovers();
        let game = this.GetGameInstance();
        let ear = new CETestListener();
        this.Check(CrimeEmpireEvents.Listen(game, ear) && CrimeEmpireEvents.Listen(game, ear) && ArraySize(this.m_listeners) == 1, "another mod can listen, once");
        this.TellListeners();
        this.Check(ear.taken == 0 && ear.lost == 0, "it is not told of what was already so");
        this.LoseRacket(this.FindBusiness("kabuki_bd"));
        this.TellListeners();
        this.TellListeners();
        this.Check(ear.lost == 1 && Equals(ear.last, "kabuki_bd") && Equals(ear.gang, this.GangAt("kabuki_bd")) && ear.taken == 0, "it hears of a racket lost, once, and to whom");
        this.Check(Equals(this.BuyBack("kabuki_bd"), ""), "listen: bought back");
        this.TellListeners();
        this.Check(ear.taken == 1 && ear.lost == 1, "and of one that is V's again");
        // A second mod begins to listen just after a racket is lost.
        this.LoseRacket(this.FindBusiness("kabuki_bd"));
        let late = new CETestListener();
        CrimeEmpireEvents.Listen(game, late);
        this.TellListeners();
        this.Check(ear.lost == 2 && late.lost == 0, "a second one is not told of what came before it, and the first still is");
        this.BuyBack("kabuki_bd");
        this.TellListeners();
        this.Check(ear.taken == 2 && late.taken == 1, "from then on both are told");
        // As if the list had changed since the last look: one racket is gone from it, the pachinko
        // parlour (V's) was not in it, and the BD den stood elsewhere and was still a gang's.
        let knownRackets: array<String> = ["nowhere", "kabuki_bd"];
        let knownStates: array<Int32> = [1, 2];
        this.m_toldRackets = knownRackets;
        this.m_toldStates = knownStates;
        this.TellListeners();
        this.Check(ear.taken == 3 && late.taken == 2 && Equals(ear.last, "kabuki_bd") && ear.lost == 2 && late.lost == 0, "a racket that comes into the list or leaves it is not told, and one that moves in it still is");
        this.TellListeners();
        this.Check(ear.taken == 3 && ear.lost == 2 && ArrayContains(this.m_toldRackets, "jpt_pachinko") && !ArrayContains(this.m_toldRackets, "nowhere"), "it is noted instead, and nothing is told twice");
        CrimeEmpireEvents.Forget(game, late);
        CrimeEmpireEvents.Forget(game, ear);
        this.LoseRacket(this.FindBusiness("kabuki_bd"));
        this.TellListeners();
        this.Check(ear.lost == 2 && late.lost == 0 && ArraySize(this.m_listeners) == 0, "one that stopped listening hears no more");
        let once = new CETestListener();
        once.leaves = this;
        CrimeEmpireEvents.Listen(game, once);
        this.TellListeners();
        this.SetFact("lvl_heywood_chop", 1);
        this.SetFact("lvl_glen_garage", 1);
        this.TellListeners();
        this.Check(once.taken == 1 && ArraySize(this.m_listeners) == 0, "nor one that stops while it is being told");

        // V may be in a fight while this runs: then there can be a gang.
        this.Check(CrimeEmpireAPI.IsRunning(game) && (CrimeEmpireAPI.FightOn(game) || Equals(CrimeEmpireAPI.FightGang(game), "")) && CrimeEmpireAPI.Standing(game, "nobody") == 0, "what mods asked in 0.2.1 is still answered");

        // The BD den is a gang's by now, and the pachinko parlour is V's.
        this.SetFact("siege_jpt_pachinko", 1);
        this.SetFact("siege_kabuki_bd", 1);
        this.Check(CrimeEmpireRackets.IsUnderAttack(game, "jpt_pachinko") && !CrimeEmpireRackets.IsUnderAttack(game, "kabuki_bd") && CrimeEmpireRackets.IsHeld(game, "kabuki_bd"), "a racket is under attack only while it is V's");
        this.Check(!CrimeEmpireRackets.IsOwned(game, "nowhere") && !CrimeEmpireRackets.IsUnderAttack(game, "nowhere") && !CrimeEmpireRackets.HasPlace(game, "nowhere") && Equals(CrimeEmpireRackets.Gang(game, "nowhere"), ""), "a racket nobody knows gets no for an answer");
        this.SetFact("trouble", 1);
        this.SetFact("trouble_at", this.BusinessIndex("jpt_pachinko") + 1);
        this.Check(Equals(this.RacketOf("trouble"), "jpt_pachinko") && Equals(this.RacketOf("kabuki_bd"), "kabuki_bd"), "a fight over trouble at a racket is at that racket");
        this.SetFact("trouble", 3);
        this.SetFact("trouble_at", 0);
        this.Check(Equals(this.RacketOf("trouble"), "") && Equals(this.RacketOf("stronghold"), "") && Equals(this.RacketOf("job"), ""), "a rescue, a stronghold and a job are not at one");
    }

    private func TestSpots() -> Void {
        this.FindPlaces();
        this.Check(this.IsRealPlace("kabuki_bd") && Vector4.Distance(this.GetLocation("kabuki_bd"), CETerritory.KnownPlace("kabuki_bd")) < 1.0, "the BD den is at its own address");
        let stood = this.GuardPosts("kabuki_bd");
        this.Check(ArraySize(stood) == 0, "with no places marked there yet, its people stand around it");
        this.SetFact("gpn_kabuki_bd", 1);
        this.SetFact("gp0x_kabuki_bd", 10);
        stood = this.GuardPosts("kabuki_bd");
        this.Check(ArraySize(stood) == 1, "places V marks count before those it came with");
        let door = new Vector4(0.0, 0.0, 0.0, 1.0);
        let post = new Vector4(2.0, 0.0, 0.0, 1.0);
        let look = this.GuardLook("kabuki_bd", 0, post, door);
        this.Check(look.X > 3.9 && AbsF(look.Y) < 0.1, "one on a post with no facing marked looks away from the door");
        this.SetFact("gp0fy_kabuki_bd", 100);
        look = this.GuardLook("kabuki_bd", 0, post, door);
        this.Check(AbsF(look.X - 2.0) < 0.1 && look.Y > 4.9, "with one marked, that way");
        look = this.GuardLook("kabuki_bd", 1, post, door);
        this.Check(look.Y > 4.9, "as does whoever stands beside them, past the last mark");
        this.SetFact("gp0fy_kabuki_bd", 0);
        this.SetFact("gpn_kabuki_bd", 0);
        this.SetSpot("kabuki_bd", new Vector4(10.0, 10.0, 10.0, 1.0), 1);
        this.FindPlaces();
        this.Check(this.IsMarkedByHand("kabuki_bd") && this.GetFact("posx_kabuki_bd") == 100, "V's own mark is never moved");
    }

    private func TestPins() -> Void {
        this.Check(CEPins.Shown(true, 0) && CEPins.Shown(false, 0) && CEPins.Shown(true, 1) && !CEPins.Shown(false, 1), "pins: all of them, or only V's");
        this.Check(!CEPins.Shown(true, 2) && CEPins.Shown(false, 2) && !CEPins.Shown(true, 3) && !CEPins.Shown(false, 3), "pins: or only the gangs', or none");
        this.FindPlaces();
        this.TestOwn("kabuki_bd");
        let busy: array<String>;
        let placed = 0;
        for b in this.GetBusinesses() { if this.HasLocation(b.id) { placed += 1; } }
        let all = CEPins.Quiet(this, busy);
        this.Check(placed > 1 && ArraySize(all) == placed, "pins: every racket with a place has one (" + IntToString(ArraySize(all)) + " of " + IntToString(placed) + ")");
        this.Check(CEPins.NextFilter(this) == 1, "pins: the map's row goes on to V's own");
        let mine = CEPins.Quiet(this, busy);
        this.Check(ArraySize(mine) == 1 && Equals(mine[0], "kabuki_bd"), "pins: which is the one V has");
        this.Check(StrBeginsWith(CEPins.QuietNote(this, "kabuki_bd"), "Yours"), "pins: and says so");
        CEPins.NextFilter(this);
        let theirs = CEPins.Quiet(this, busy);
        this.Check(ArraySize(theirs) == placed - 1 && !ArrayContains(theirs, "kabuki_bd"), "pins: then the gangs'");
        this.Check(StrBeginsWith(CEPins.QuietNote(this, theirs[0]), this.FindGang(this.FindBusiness(theirs[0]).gang).name), "pins: under their gang's name");
        CEPins.NextFilter(this);
        let none = CEPins.Quiet(this, busy);
        this.Check(ArraySize(none) == 0, "pins: then none");
        this.Check(CEPins.NextFilter(this) == 0, "pins: and round to all again");
        ArrayPush(busy, "kabuki_bd");
        let rest = CEPins.Quiet(this, busy);
        this.Check(ArraySize(rest) == placed - 1 && !ArrayContains(rest, "kabuki_bd"), "pins: one where something is going on has that pin, not a second");
        this.GetSettings().racketPins = false;
        let off = CEPins.Quiet(this, busy);
        this.Check(ArraySize(off) == 0, "pins: and with the setting off there are none");
        this.GetSettings().racketPins = true;
    }

    // What the rackets V runs earn tomorrow.
    private func TestEarnings() -> Int32 {
        let sum = 0;
        for b in this.GetBusinesses() { if this.IsOwned(b.id) { sum += this.DayIncome(b); } }
        return sum;
    }

    private func TestTable() -> Void {
        let all = this.AllBusinesses();
        let nowhere = "";
        let twice = "";
        let i = 0;
        while i < ArraySize(all) {
            if Vector4.IsZero(CETerritory.KnownPlace(all[i].id)) { nowhere += " " + all[i].id; }
            let j = i + 1;
            while j < ArraySize(all) {
                if Equals(all[i].id, all[j].id) || Vector4.Distance(CETerritory.KnownPlace(all[i].id), CETerritory.KnownPlace(all[j].id)) < 100.0 { twice += " " + all[i].id + "/" + all[j].id; }
                j += 1;
            }
            i += 1;
        }
        this.Check(Equals(nowhere, ""), "table: every racket has a place of its own" + nowhere);
        this.Check(Equals(twice, ""), "table: and no two of them are the same or on top of each other" + twice);
        for g in this.GetGangs() {
            let has = false;
            for b in all { if Equals(b.gang, g.id) { has = true; } }
            this.Check(has, "table: the " + g.name + " have a racket");
        }
        this.Check(this.BusinessIndex("nid_foundry") == 8 && this.BusinessIndex("cvi_relay") == 5 && this.BusinessIndex("kabuki_bd") == 0, "table: the ones in a gone racket's place have its number");
        // A save of 0.2: V had the Waterfront skim at level 3, a hand-marked BD den with posts.
        this.SetFact("table", 0);
        this.SetFact("lvl_waterfront_skim", 3);
        this.SetFact("upg_waterfront_skim", 5);
        this.SetFact("posset_kabuki_bd", 1);
        this.SetFact("gpn_kabuki_bd", 4);
        this.SetFact("lvl_kabuki_bd", 2);
        this.UpgradeTable();
        this.Check(this.GetFact("lvl_nid_foundry") == 3 && this.GetFact("upg_nid_foundry") == 5 && this.GetFact("lvl_waterfront_skim") == 0, "table: what V had at a racket that is gone is at the one in its place");
        this.Check(this.GetFact("posset_kabuki_bd") == 0 && this.GetFact("gpn_kabuki_bd") == 0 && this.GetFact("lvl_kabuki_bd") == 2, "table: marks for the old addresses are let go, what V built is not");
        this.SetFact("lvl_nid_foundry", 1);
        this.SetFact("lvl_waterfront_skim", 4);
        this.UpgradeTable();
        this.Check(this.GetFact("lvl_nid_foundry") == 1 && this.GetFact("lvl_waterfront_skim") == 4, "table: and it happens once");
        this.SetFact("lvl_waterfront_skim", 0);
        this.SetFact("lvl_nid_foundry", 0);
        this.SetFact("upg_nid_foundry", 0);
        this.SetFact("lvl_kabuki_bd", 0);
    }

    private func TestSwitches() -> Void {
        let settings = this.GetSettings();
        let all = this.AllBusinesses();
        let without = "";
        for b in all { if !settings.HasRacketSwitch(b.id) { without += " " + b.id; } }
        this.Check(Equals(without, ""), "switches: every racket has one in the settings" + without);
        let before = this.GetBusinesses();
        this.Check(ArraySize(before) == ArraySize(all), "switches: and as it comes they are all on");
        this.TestOwn("kabuki_bd");
        this.TestOwn("lc_clinic");
        this.SetFact("lvl_kabuki_bd", 2);
        let index = this.BusinessIndex("heywood_chop");
        let total = this.DistrictTotal("Watson");
        let owned = this.DistrictOwned("Watson");
        let income = this.TestEarnings();
        settings.SetRacketOn("kabuki_bd", false);
        let list = this.GetBusinesses();
        let there = false;
        for b in list { if Equals(b.id, "kabuki_bd") { there = true; } }
        this.Check(!there && ArraySize(list) == ArraySize(all) - 1, "switches: one switched off is not among the rackets");
        this.Check(!IsDefined(this.FindBusiness("kabuki_bd")) && !this.IsOwned("kabuki_bd") && this.GetLevel("kabuki_bd") == 0 && !this.HasLocation("kabuki_bd"), "switches: nobody's, nowhere, unknown to whoever asks");
        this.Check(this.BusinessIndex("heywood_chop") == index, "switches: the others keep the number saves know them by");
        this.Check(this.DistrictTotal("Watson") == total - 1 && this.DistrictOwned("Watson") == owned - 1, "switches: its district counts one fewer");
        this.Check(this.TestEarnings() < income && this.TestEarnings() > 0, "switches: it earns nothing, the others still do");
        let busy: array<String>;
        let pins = CEPins.Quiet(this, busy);
        this.Check(!ArrayContains(pins, "kabuki_bd") && ArrayContains(pins, "lc_clinic"), "switches: and it has no pin");
        this.Check(!Equals(this.DebugSet("level", "kabuki_bd", 3), ""), "switches: nor can anything be done with it");
        this.SetFact("siege_kabuki_bd", 1);
        this.Check(!this.IsUnderSiege("kabuki_bd"), "switches: or to it");
        this.SetFact("siege_kabuki_bd", 0);
        settings.SetRacketOn("kabuki_bd", true);
        this.Check(this.IsOwned("kabuki_bd") && this.GetLevel("kabuki_bd") == 2 && this.TestEarnings() == income, "switches: switched on again it is V's as it was");
        for b in all { settings.SetRacketOn(b.id, false); }
        let none = this.GetBusinesses();
        this.RunDays(2);
        this.Check(ArraySize(none) == 0 && this.TestEarnings() == 0 && this.GetControl("Watson") == 0, "switches: with all of them off the days still go by");
        for b in all { settings.SetRacketOn(b.id, true); }
        let after = this.GetBusinesses();
        this.Check(ArraySize(after) == ArraySize(all), "switches: and they all come back");
    }

    private func TestWashing() -> Void {
        this.m_forceRoll = 1;
        this.SetTakings(50000);
        this.Check(Equals(this.Wash(), "") && this.GetTakings() == 50000 - CEConfig.WashCap() && this.GetWashing() == CEConfig.WashCap() * 3 / 4, "laundering takes its cut, up to the cap");
        this.Check(!Equals(this.Wash(), "") && this.GetClean() == 0, "one batch at a time");
        this.RunDays(CEConfig.WashDays());
        this.Check(this.GetClean() == CEConfig.WashCap() * 3 / 4 && this.GetWashing() == 0, "it comes out clean two days later");
    }

    private func TestOfficials() -> Void {
        this.m_forceRoll = 1;
        this.SetClean(12000);
        this.Check(Equals(this.BuyOfficial(0), "") && this.HasOfficial(0) && this.GetClean() == 2000, "the sergeant takes clean money");
        this.Check(!Equals(this.BuyOfficial(1), "") && !this.HasOfficial(1), "the judge won't come cheap");
        this.SetFact("heat", 50);
        this.RunDays(1);
        this.Check(this.HasOfficial(0) && this.GetClean() == 500 && this.GetHeat() == 50 - 3 - RoundF(CEConfig.HeatDecayPerDay()), "he is paid daily and heat falls faster");
        this.RunDays(1);
        this.Check(!this.HasOfficial(0) && this.GetHeat() > 50, "miss a payment and he talks");
    }

    private func TestBase() -> Void {
        this.m_forceRoll = 1;
        this.SetClean(3 * CEConfig.BaseCost());
        this.SetFact("lvl_kabuki_bd", 1);
        this.Check(!Equals(this.FoundBase("kabuki_bd"), ""), "no headquarters without a district");
        this.TestControlOf("Watson", 2);
        let before = this.GetDefense("kabuki_bd");
        this.Check(Equals(this.FoundBase("kabuki_bd"), "") && this.BaseLevel() == 1 && this.GetClean() == 2 * CEConfig.BaseCost() && this.GetDefense("kabuki_bd") == before + 15, "found a headquarters");
        this.Check(Equals(this.BuildBase(), "") && this.BaseLevel() == 2 && this.GetClean() == 0, "and build it up");
        this.LoseRacket(this.FindBusiness("kabuki_bd"));
        this.Check(this.BaseLevel() == 0 && this.GetBaseSteps() == 1, "a gang in it stops the benefits and costs a step");
        this.SetFact("held_kabuki_bd", 0);
        this.Check(this.BaseLevel() == 1, "taking it back restores the rest");
    }

    private func TestStashJob() -> Void {
        let spotA = new Vector4(100.0, 200.0, 10.0, 1.0);
        let spotB = new Vector4(500.0, 200.0, 10.0, 1.0);
        this.SetFact("eday", this.DayOfJob(0));
        this.StartMyJob(0, spotA, spotB, 0);
        let mine = this.GetMyJob();
        this.Check(this.HasMyJob() && this.IsJobTaken(0) && mine.kind == 0, "V takes a job off the board");
        this.Check(Vector4.Distance(this.GetFightLocation("job"), spotA) < 0.2 && Vector4.Distance(this.GetMyJobDrop(), spotB) < 0.2, "its places are remembered");
        this.SetPressure(mine.gang, 50);
        let m9 = this.GetMoney() + this.GetDue();
        this.FinishMyJob(true);
        this.Check(this.GetMoney() + this.GetDue() == m9 + mine.payout + mine.payout / 2, "doing it in person pays half again");
        this.Check(this.GetPressure(mine.gang) == 50 - CEConfig.StashHitPressureDrop() && !this.HasMyJob(), "and still sets the gang back");
    }

    private func TestWitnessJob() -> Void {
        let spotA = new Vector4(100.0, 200.0, 10.0, 1.0);
        let spotB = new Vector4(500.0, 200.0, 10.0, 1.0);
        this.SetFact("eday", this.DayOfJob(2));
        this.SetFact("heat", 30);
        this.StartMyJob(0, spotA, spotB, 0);
        this.FinishMyJob(true);
        this.Check(this.GetHeat() == 15, "a quiet witness cools things down");
        this.StartMyJob(0, spotA, spotB, 0);
        this.FinishMyJob(false);
        this.Check(this.GetHeat() == 15 + CEConfig.DeadWitnessHeat(), "a dead one does not");
    }

    private func TestLateJob() -> Void {
        let spotA = new Vector4(100.0, 200.0, 10.0, 1.0);
        let spotB = new Vector4(500.0, 200.0, 10.0, 1.0);
        this.StartMyJob(0, spotA, spotB, 0);
        this.m_forceRoll = 1;
        this.RunDays(CEConfig.MyJobDays());
        this.Check(!this.HasMyJob(), "a job left too long is gone");
    }
}
