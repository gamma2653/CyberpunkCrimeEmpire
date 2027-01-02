// Crime Empire: fixed data and lookups for territory, gang wars and the story.
// The rules that use them live in CrimeEmpireSystem (Empire.reds); the fights
// are staged by CrimeEmpireWorld (World.reds).

module CrimeEmpire

// A public place in Night City: one of the game's fast-travel points.
public class CESpot extends IScriptable {
    public let name: String;
    public let chain: String;   // district names from the smallest up, e.g. "Kabuki Watson "
    public let pos: Vector4;
}

// A shop or service on the game's map.
public class CEPlace extends IScriptable {
    public let kind: gamedataMappinVariant;
    public let chain: String;   // as for CESpot, from the nearest fast-travel point
    public let near: Float;     // metres to that point
    public let pos: Vector4;
}

public abstract class CETerritory {
    // Every fast-travel point the game can place on the map. The position comes
    // from the point's map pin; points without one, and metro stations (often
    // underground), are left out.
    public static func Spots(game: GameInstance) -> array<ref<CESpot>> {
        let list: array<ref<CESpot>>;
        let travel = GameInstance.GetScriptableSystemsContainer(game).Get(n"FastTravelSystem") as FastTravelSystem;
        if !IsDefined(travel) { return list; }
        let mappins = GameInstance.GetMappinSystem(game);
        let points = travel.GetFastTravelPoints();
        for p in points {
            if IsDefined(p) && p.IsValid() && !p.IsSubway() {
                let pin = mappins.GetMappin(p.mappinID);
                let record = TweakDBInterface.GetFastTravelPointRecord(p.pointRecord);
                if IsDefined(pin) && IsDefined(record) {
                    let pos = pin.GetWorldPosition();
                    if !Vector4.IsZero(pos) {
                        let spot = new CESpot();
                        let raw = p.GetPointDisplayName();
                        let shown = GetLocalizedText(raw);
                        spot.name = StrLen(shown) > 0 ? shown : raw;
                        spot.chain = CETerritory.Chain(record.District());
                        spot.pos = pos;
                        ArrayPush(list, spot);
                    }
                }
            }
        }
        return list;
    }

    // Where each racket is: a place where the game itself stands that gang's people, read from
    // the game's files (docs/GANG-GROUND.md), outside every zone where no weapon can be drawn and
    // clear of a gig's own people. The door is still to be marked in a walk round.
    public static func KnownPlace(id: String) -> Vector4 {
        if Equals(id, "kabuki_bd") { return new Vector4(-1124.0, 1848.2, 24.3, 1.0); }
        if Equals(id, "heywood_chop") { return new Vector4(-1616.9, -1210.5, 24.8, 1.0); }
        if Equals(id, "jpt_pachinko") { return new Vector4(-793.4, 1294.8, 39.7, 1.0); }
        if Equals(id, "arroyo_clinic") { return new Vector4(-607.7, -1523.1, 9.0, 1.0); }
        if Equals(id, "pacifica_arms") { return new Vector4(-1125.6, -1790.2, 44.8, 1.0); }
        if Equals(id, "cvi_relay") { return new Vector4(-2416.9, -1800.4, 11.6, 1.0); }
        if Equals(id, "dogtown_market") { return new Vector4(-2081.0, -2505.8, 25.7, 1.0); }
        if Equals(id, "lc_clinic") { return new Vector4(-1578.2, 1525.6, 18.1, 1.0); }
        if Equals(id, "nid_foundry") { return new Vector4(-1847.8, 2521.8, 18.2, 1.0); }
        if Equals(id, "glen_garage") { return new Vector4(-1195.8, -1026.7, 12.9, 1.0); }
        if Equals(id, "wells_cards") { return new Vector4(-2104.6, -1113.5, 8.5, 1.0); }
        if Equals(id, "jpt_karaoke") { return new Vector4(-568.2, 510.9, 18.3, 1.0); }
        if Equals(id, "nok_casino") { return new Vector4(-94.9, 1973.3, 100.9, 1.0); }
        if Equals(id, "arroyo_scrap") { return new Vector4(4.0, -1061.3, 7.3, 1.0); }
        if Equals(id, "rancho_guns") { return new Vector4(450.1, -724.8, 15.3, 1.0); }
        if Equals(id, "wells_gym") { return new Vector4(-2046.9, -1312.5, 7.4, 1.0); }
        if Equals(id, "westwind_lab") { return new Vector4(-2577.1, -2484.8, 23.0, 1.0); }
        if Equals(id, "downtown_club") { return new Vector4(-1726.5, 504.5, 7.5, 1.0); }
        if Equals(id, "dtn_loans") { return new Vector4(-2000.9, 501.3, 14.6, 1.0); }
        if Equals(id, "dogtown_salvage") { return new Vector4(-1600.9, -2622.7, 78.5, 1.0); }
        if Equals(id, "dogtown_arena") { return new Vector4(-1515.0, -2172.6, 61.8, 1.0); }
        if Equals(id, "bad_toll") { return new Vector4(-268.3, -4896.2, 77.4, 1.0); }
        if Equals(id, "bad_run") { return new Vector4(3355.5, -440.7, 128.8, 1.0); }
        if Equals(id, "bad_wrecks") { return new Vector4(2877.8, -1023.5, 68.4, 1.0); }
        if Equals(id, "nid_clinic") { return new Vector4(-1250.0, 2195.9, 10.4, 1.0); }
        if Equals(id, "nid_press") { return new Vector4(-708.6, 1973.8, 40.3, 1.0); }
        if Equals(id, "kab_coop") { return new Vector4(-1216.9, 1592.8, 23.0, 1.0); }
        if Equals(id, "nid_harvest") { return new Vector4(-1113.8, 3331.7, 8.5, 1.0); }
        if Equals(id, "lc_mahjong") { return new Vector4(-1353.0, 1139.0, 17.1, 1.0); }
        if Equals(id, "rey_bookie") { return new Vector4(-828.8, -266.7, 7.5, 1.0); }
        if Equals(id, "rey_bodyshop") { return new Vector4(-1076.0, -185.1, 7.5, 1.0); }
        if Equals(id, "rancho_still") { return new Vector4(1099.8, -998.0, 29.6, 1.0); }
        if Equals(id, "cvi_freezer") { return new Vector4(-2348.7, -2269.1, 11.4, 1.0); }
        if Equals(id, "cvi_harvest") { return new Vector4(-2108.2, -1899.5, 7.6, 1.0); }
        if Equals(id, "wwd_strip") { return new Vector4(-2749.6, -2718.1, 22.6, 1.0); }
        if Equals(id, "dogtown_parts") { return new Vector4(-2266.7, -2928.0, 111.5, 1.0); }
        if Equals(id, "dogtown_breakers") { return new Vector4(-2108.7, -2966.6, 108.0, 1.0); }
        if Equals(id, "bad_camp") { return new Vector4(-1495.0, -4688.2, 68.6, 1.0); }
        if Equals(id, "cpz_drop") { return new Vector4(-1651.4, 42.1, 7.5, 1.0); }
        return Vector4.EmptyVector();
    }

    // Where the people who stand at a racket stand, marked by hand with the place itself.
    // None yet for the table of real places: they stand around the spot until they are marked.
    public static func KnownPosts(id: String) -> array<Vector4> {
        let posts: array<Vector4>;
        return posts;
    }

    // The kind of place on the game's own map a racket could be run from.
    public static func PlaceKinds(id: String) -> array<gamedataMappinVariant> {
        let kinds: array<gamedataMappinVariant>;
        if Equals(id, "lc_clinic") || Equals(id, "arroyo_clinic") {
            ArrayPush(kinds, gamedataMappinVariant.ServicePointRipperdocVariant);
        } else if Equals(id, "pacifica_arms") || Equals(id, "rancho_guns") {
            ArrayPush(kinds, gamedataMappinVariant.ServicePointGunsVariant);
        } else if Equals(id, "heywood_chop") || Equals(id, "glen_garage") || Equals(id, "arroyo_scrap") || Equals(id, "dogtown_salvage") {
            ArrayPush(kinds, gamedataMappinVariant.ServicePointJunkVariant);
            ArrayPush(kinds, gamedataMappinVariant.ServicePointTechVariant);
        } else if Equals(id, "cvi_relay") {
            ArrayPush(kinds, gamedataMappinVariant.ServicePointNetTrainerVariant);
            ArrayPush(kinds, gamedataMappinVariant.ServicePointTechVariant);
        } else if Equals(id, "wells_cards") || Equals(id, "jpt_karaoke") || Equals(id, "jpt_pachinko") || Equals(id, "downtown_club") {
            ArrayPush(kinds, gamedataMappinVariant.ServicePointBarVariant);
            ArrayPush(kinds, gamedataMappinVariant.ServicePointFoodVariant);
        } else if Equals(id, "kab_coop") {
            ArrayPush(kinds, gamedataMappinVariant.ServicePointProstituteVariant);
            ArrayPush(kinds, gamedataMappinVariant.ServicePointBarVariant);
        } else if Equals(id, "wells_gym") || Equals(id, "dogtown_arena") {
            ArrayPush(kinds, gamedataMappinVariant.ServicePointMeleeTrainerVariant);
        } else if Equals(id, "westwind_lab") {
            ArrayPush(kinds, gamedataMappinVariant.ServicePointMedsVariant);
            ArrayPush(kinds, gamedataMappinVariant.ServicePointRipperdocVariant);
        } else if Equals(id, "dogtown_market") {
            ArrayPush(kinds, gamedataMappinVariant.ServicePointClothesVariant);
            ArrayPush(kinds, gamedataMappinVariant.ServicePointGunsVariant);
        }
        return kinds;
    }

    // Shops and services among the pins the game has registered. A pin has no
    // district, so it takes that of the nearest fast-travel point within 500 m.
    @if(ModuleExists("Codeware"))
    public static func Places(game: GameInstance, spots: array<ref<CESpot>>) -> array<ref<CEPlace>> {
        let list: array<ref<CEPlace>>;
        let pins = GameInstance.GetMappinSystem(game).GetAllMappins();
        for pin in pins {
            if IsDefined(pin) {
                let kind = pin.GetVariant();
                if CETerritory.IsPlaceKind(kind) {
                    let place = new CEPlace();
                    place.kind = kind;
                    place.pos = pin.GetWorldPosition();
                    place.near = 500.0;
                    for spot in spots {
                        let d = Vector4.Distance(spot.pos, place.pos);
                        if d < place.near {
                            place.near = d;
                            place.chain = spot.chain;
                        }
                    }
                    if StrLen(place.chain) > 0 && !Vector4.IsZero(place.pos) { ArrayPush(list, place); }
                }
            }
        }
        return list;
    }

    @if(!ModuleExists("Codeware"))
    public static func Places(game: GameInstance, spots: array<ref<CESpot>>) -> array<ref<CEPlace>> {
        let none: array<ref<CEPlace>>;
        return none;
    }

    private static func IsPlaceKind(kind: gamedataMappinVariant) -> Bool {
        return Equals(kind, gamedataMappinVariant.ServicePointRipperdocVariant) || Equals(kind, gamedataMappinVariant.ServicePointGunsVariant)
            || Equals(kind, gamedataMappinVariant.ServicePointJunkVariant) || Equals(kind, gamedataMappinVariant.ServicePointTechVariant)
            || Equals(kind, gamedataMappinVariant.ServicePointNetTrainerVariant) || Equals(kind, gamedataMappinVariant.ServicePointBarVariant)
            || Equals(kind, gamedataMappinVariant.ServicePointFoodVariant) || Equals(kind, gamedataMappinVariant.ServicePointProstituteVariant)
            || Equals(kind, gamedataMappinVariant.ServicePointMeleeTrainerVariant) || Equals(kind, gamedataMappinVariant.ServicePointMedsVariant)
            || Equals(kind, gamedataMappinVariant.ServicePointClothesVariant);
    }

    public static func Chain(record: wref<District_Record>) -> String {
        let chain = "";
        let depth = 0;
        while IsDefined(record) && depth < 5 {
            chain += record.EnumName() + " ";
            record = record.ParentDistrict();
            depth += 1;
        }
        return chain;
    }

    // "RanchoCoronado" -> "Rancho Coronado": a district record's name as V reads it.
    public static func NameOf(zone: String) -> String {
        switch zone {
            case "LittleChina": return "Little China";
            case "ArasakaWaterfront": return "Arasaka Waterfront";
            case "JapanTown": return "Japantown";
            case "CharterHill": return "Charter Hill";
            case "VistaDelRey": return "Vista del Rey";
            case "Glen": return "the Glen";
            case "SantoDomingo": return "Santo Domingo";
            case "RanchoCoronado": return "Rancho Coronado";
            case "WestWindEstate": return "West Wind Estate";
            case "CityCenter": return "City Center";
            case "CorpoPlaza": return "Corpo Plaza";
            // No racket is there, but V may be.
            case "NorthOaks": return "North Oaks";
            case "MorroRock": return "Morro Rock";
            case "LagunaBend": return "Laguna Bend";
            case "NorthBadlands": return "the northern Badlands";
            case "SouthBadlands": return "the southern Badlands";
            case "Badlands": return "the Badlands";
        }
        return zone;
    }

    // "Arroyo SantoDomingo " -> "Arroyo, Santo Domingo". Without single places ("Glen_Embers"),
    // and without the Badlands once it has said which.
    public static func NamesOf(chain: String) -> String {
        let zones = StrSplit(chain, " ");
        let names = "";
        for zone in zones {
            let said = Equals(zone, "Badlands") && StrContains(names, "Badlands");
            if StrLen(zone) > 0 && !StrContains(zone, "_") && !said { names += (StrLen(names) > 0 ? ", " : "") + CETerritory.NameOf(zone); }
        }
        return names;
    }

    // "Santo Domingo" -> "SantoDomingo", the name the game's records use.
    public static func EnumOf(district: String) -> String {
        return StrReplaceAll(district, " ", "");
    }

    // Gangs whose turf meets: who can go to war with whom.
    public static func Borders() -> array<String> {
        return ["tyger:valentinos", "tyger:voodoo", "valentinos:sixth", "sixth:animals", "animals:voodoo", "voodoo:barghest", "animals:barghest",
            // Append only. Watson's three, the scavengers who work everybody's streets, the Badlands, Dogtown's ruins.
            "tyger:maelstrom", "tyger:mox", "maelstrom:mox", "maelstrom:scavengers", "tyger:scavengers", "scavengers:animals",
            "wraiths:aldecaldos", "sixth:wraiths", "sixth:aldecaldos", "barghest:scrappers", "scavengers:scrappers"];
    }

    // Control of a district: 0 none, 1 foothold, 2 yours, 3 locked down.
    public static func ControlName(control: Int32) -> String {
        if control >= 3 { return "LOCKED DOWN"; }
        if control == 2 { return "YOURS"; }
        if control == 1 { return "FOOTHOLD"; }
        return "NOT YOURS";
    }

    // Old enemies, from before V's time. Each pair is in Borders too.
    public static func Rivals() -> array<String> {
        return ["tyger:valentinos", "valentinos:sixth", "animals:voodoo", "voodoo:barghest", "tyger:mox", "wraiths:aldecaldos", "barghest:scrappers"];
    }

    public static func MaxWars() -> Int32 { return 3; }           // at once
    public static func WarsPerGang() -> Int32 { return 2; }
    public static func WarGap() -> Int32 { return 2; }            // days before the next can break out
    public static func WarRivalWeight() -> Int32 { return 3; }    // more lots in the draw for old enemies
    public static func WarRivalDays() -> Int32 { return 2; }      // and their wars last longer
    public static func WarWeakWeight() -> Int32 { return 1; }     // a gang that just lost draws its neighbours
    public static func WarDays() -> Int32 { return 4; }
    public static func WarCooldown() -> Int32 { return 5; }
    public static func WarChance() -> Float { return 0.10; }
    public static func WarBackCost() -> Int32 { return 8000; }
    public static func WarBackScore() -> Int32 { return 6; }
    public static func WarDrift() -> Int32 { return 3; }
    public static func WarReward() -> Int32 { return 15000; }
    public static func WarArmsPerDay() -> Int32 { return 2500; }
    public static func WarCaughtChance() -> Float { return 0.4; }
    public static func WarWeakDays() -> Int32 { return 5; }
    public static func WarWeakAttack() -> Int32 { return 20; }
}

// The story: five chapters, one per rank, told by a fixer. Invented characters.
public abstract class CEStory {
    public static func Chapters() -> Int32 { return 5; }
    public static func Fixer() -> String { return "Ines Varga"; }

    public static func Title(chapter: Int32) -> String {
        switch chapter {
            case 1: return "A foot in the door";
            case 2: return "Somebody noticed";
            case 3: return "Two dogs, one bone";
            case 4: return "Heat wave";
            case 5: return "The house always falls";
        }
        return "Kingpin";
    }

    public static func Message(chapter: Int32, gang: String, boss: String) -> String {
        switch chapter {
            case 1: return "You walked out of Konpeki when nobody else did. I can use someone like that. Get yourself one racket, any racket, and I'll put money behind it.";
            case 2: return "Your name came up at a table it shouldn't have. " + boss + " runs streets for the " + gang + " and wants you made an example of. Expect a visit at one of your places. Expect more than one.";
            case 3: return "Two gangs, one street, and both of them need friends. Pick the one you want still standing and make sure they are.";
            case 4: return "NCPD has a task force with your face on the wall. Keep a district in your pocket and get the heat off you. If it gets bad enough they'll send MaxTac to do the paperwork.";
            case 5: return "You own the streets around them. All that's left is the house. Lock a district down, then go through the front door.";
        }
        return "I've worked with a lot of people who said they'd run this city. You're the first I believed.";
    }

    public static func Reward(chapter: Int32) -> Int32 {
        switch chapter {
            case 1: return 5000;
            case 2: return 10000;
            case 3: return 20000;
            case 4: return 30000;
            case 5: return 100000;
        }
        return 0;
    }

    public static func Lieutenant(gang: String) -> String {
        if Equals(gang, "tyger") { return "Ren \"Razor\" Ishida"; }
        if Equals(gang, "valentinos") { return "Lupe Barrera"; }
        if Equals(gang, "sixth") { return "Sergeant Cole Maddox"; }
        if Equals(gang, "animals") { return "Otto \"Slab\" Brandt"; }
        if Equals(gang, "voodoo") { return "Celie Batiste"; }
        if Equals(gang, "maelstrom") { return "Jax \"Sawtooth\" Varga"; }
        if Equals(gang, "mox") { return "Dee Marlowe"; }
        if Equals(gang, "scavengers") { return "Yuri \"Ledger\" Anatov"; }
        if Equals(gang, "wraiths") { return "Cody \"Dust\" Harlan"; }
        if Equals(gang, "aldecaldos") { return "Mara Sandoval"; }
        if Equals(gang, "scrappers") { return "Piet \"Magpie\" Vos"; }
        return "Captain Sava Reznik";
    }

    public static func LieutenantVisits() -> Int32 { return 2; }
    public static func LieutenantRestDays() -> Int32 { return 2; }
    public static func CrackdownDays() -> Int32 { return 7; }
    public static func CrackdownHeat() -> Int32 { return 30; }
    public static func CoolHeat() -> Int32 { return 20; }
    public static func MaxTacHeat() -> Int32 { return 90; }
}
