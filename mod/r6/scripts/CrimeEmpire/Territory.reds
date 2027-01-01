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

    // Places whose position is known for sure: marked at the door, in a walk round the city
    // on 2027-01-01. Dogtown's three are still found by themselves.
    public static func KnownPlace(id: String) -> Vector4 {
        if Equals(id, "kabuki_bd") { return new Vector4(-1177.9, 2034.3, 20.0, 1.0); }
        if Equals(id, "heywood_chop") { return new Vector4(-1848.3, -591.0, 7.6, 1.0); }
        if Equals(id, "jpt_pachinko") { return new Vector4(-645.5, 853.0, 18.8, 1.0); }
        if Equals(id, "arroyo_clinic") { return new Vector4(-1071.2, -1264.4, 11.3, 1.0); }
        if Equals(id, "pacifica_arms") { return new Vector4(-1747.1, -1943.6, 61.4, 1.0); }
        if Equals(id, "cc_databroker") { return new Vector4(-1508.0, 16.3, 16.3, 1.0); }
        if Equals(id, "lc_clinic") { return new Vector4(-1541.6, 1210.0, 15.5, 1.0); }
        if Equals(id, "waterfront_skim") { return new Vector4(-2158.6, 1993.1, 18.1, 1.0); }
        if Equals(id, "glen_garage") { return new Vector4(-1348.1, -949.2, 12.3, 1.0); }
        if Equals(id, "wells_cards") { return new Vector4(-2086.1, -1131.6, 36.9, 1.0); }
        if Equals(id, "jpt_karaoke") { return new Vector4(-654.6, 924.9, 9.4, 1.0); }
        if Equals(id, "charter_escort") { return new Vector4(-249.8, -55.6, 0.9, 1.0); }
        if Equals(id, "arroyo_scrap") { return new Vector4(237.6, -1467.8, 9.5, 1.0); }
        if Equals(id, "rancho_guns") { return new Vector4(569.0, -2196.7, 35.3, 1.0); }
        if Equals(id, "coast_pit") { return new Vector4(-1276.7, -1700.1, 44.2, 1.0); }
        if Equals(id, "westwind_lab") { return new Vector4(-1383.5, -1697.4, 44.1, 1.0); }
        if Equals(id, "downtown_club") { return new Vector4(-1497.1, 633.6, 8.8, 1.0); }
        if Equals(id, "corpo_skim") { return new Vector4(-1142.6, 139.6, 5.2, 1.0); }
        return Vector4.EmptyVector();
    }

    // Where the people who stand at a racket stand, marked by hand with the place itself.
    public static func KnownPosts(id: String) -> array<Vector4> {
        let posts: array<Vector4>;
        if Equals(id, "kabuki_bd") {
            ArrayPush(posts, new Vector4(-1177.1, 2036.2, 20.0, 1.0));
            ArrayPush(posts, new Vector4(-1180.2, 2035.2, 20.0, 1.0));
            ArrayPush(posts, new Vector4(-1184.2, 2034.9, 20.0, 1.0));
            ArrayPush(posts, new Vector4(-1186.0, 2035.4, 20.0, 1.0));
            ArrayPush(posts, new Vector4(-1203.0, 2050.4, 20.0, 1.0));
            ArrayPush(posts, new Vector4(-1163.3, 2052.8, 20.0, 1.0));
        }
        if Equals(id, "heywood_chop") {
            ArrayPush(posts, new Vector4(-1852.6, -591.5, 7.9, 1.0));
            ArrayPush(posts, new Vector4(-1853.1, -589.8, 7.9, 1.0));
            ArrayPush(posts, new Vector4(-1849.9, -600.6, 7.9, 1.0));
            ArrayPush(posts, new Vector4(-1852.6, -600.6, 7.9, 1.0));
            ArrayPush(posts, new Vector4(-1851.1, -598.8, 7.9, 1.0));
            ArrayPush(posts, new Vector4(-1852.8, -582.8, 7.9, 1.0));
        }
        if Equals(id, "jpt_pachinko") {
            ArrayPush(posts, new Vector4(-643.5, 851.9, 18.9, 1.0));
            ArrayPush(posts, new Vector4(-642.9, 848.7, 18.9, 1.0));
            ArrayPush(posts, new Vector4(-642.4, 851.4, 18.9, 1.0));
            ArrayPush(posts, new Vector4(-643.6, 862.8, 18.9, 1.0));
            ArrayPush(posts, new Vector4(-630.6, 868.0, 19.9, 1.0));
            ArrayPush(posts, new Vector4(-645.9, 874.7, 19.9, 1.0));
        }
        if Equals(id, "arroyo_clinic") {
            ArrayPush(posts, new Vector4(-1073.1, -1263.6, 11.3, 1.0));
            ArrayPush(posts, new Vector4(-1069.6, -1266.0, 11.3, 1.0));
            ArrayPush(posts, new Vector4(-1068.2, -1267.0, 11.3, 1.0));
            ArrayPush(posts, new Vector4(-1066.7, -1268.1, 11.3, 1.0));
            ArrayPush(posts, new Vector4(-1060.6, -1264.3, 11.2, 1.0));
            ArrayPush(posts, new Vector4(-1068.1, -1256.8, 12.2, 1.0));
        }
        if Equals(id, "pacifica_arms") {
            ArrayPush(posts, new Vector4(-1746.6, -1952.9, 61.4, 1.0));
            ArrayPush(posts, new Vector4(-1743.2, -1954.6, 61.4, 1.0));
            ArrayPush(posts, new Vector4(-1741.1, -1955.6, 61.5, 1.0));
            ArrayPush(posts, new Vector4(-1736.8, -1935.8, 61.5, 1.0));
            ArrayPush(posts, new Vector4(-1727.5, -1936.6, 62.1, 1.0));
            ArrayPush(posts, new Vector4(-1769.6, -1941.0, 56.4, 1.0));
        }
        if Equals(id, "cc_databroker") {
            ArrayPush(posts, new Vector4(-1496.0, 13.9, 16.1, 1.0));
            ArrayPush(posts, new Vector4(-1494.9, 11.9, 16.1, 1.0));
            ArrayPush(posts, new Vector4(-1499.6, 6.1, 16.1, 1.0));
            ArrayPush(posts, new Vector4(-1494.0, 14.4, 24.1, 1.0));
            ArrayPush(posts, new Vector4(-1484.0, 20.6, 24.1, 1.0));
            ArrayPush(posts, new Vector4(-1479.8, 0.8, 30.1, 1.0));
        }
        if Equals(id, "lc_clinic") {
            ArrayPush(posts, new Vector4(-1551.1, 1193.4, 16.0, 1.0));
            ArrayPush(posts, new Vector4(-1552.4, 1195.1, 16.1, 1.0));
            ArrayPush(posts, new Vector4(-1552.8, 1178.8, 16.3, 1.0));
            ArrayPush(posts, new Vector4(-1553.4, 1180.6, 16.3, 1.0));
            ArrayPush(posts, new Vector4(-1533.6, 1190.9, 16.0, 1.0));
            ArrayPush(posts, new Vector4(-1542.6, 1217.5, 16.4, 1.0));
        }
        if Equals(id, "waterfront_skim") {
            ArrayPush(posts, new Vector4(-2185.3, 1969.8, 18.2, 1.0));
            ArrayPush(posts, new Vector4(-2187.2, 1973.3, 18.2, 1.0));
            ArrayPush(posts, new Vector4(-2189.3, 1977.4, 18.2, 1.0));
            ArrayPush(posts, new Vector4(-2192.3, 1982.1, 18.2, 1.0));
            ArrayPush(posts, new Vector4(-2195.4, 1987.3, 18.2, 1.0));
            ArrayPush(posts, new Vector4(-2197.4, 1990.6, 18.2, 1.0));
        }
        if Equals(id, "glen_garage") {
            ArrayPush(posts, new Vector4(-1351.1, -958.3, 12.3, 1.0));
            ArrayPush(posts, new Vector4(-1359.8, -962.0, 12.3, 1.0));
            ArrayPush(posts, new Vector4(-1348.2, -947.8, 12.3, 1.0));
            ArrayPush(posts, new Vector4(-1361.5, -930.2, 16.3, 1.0));
            ArrayPush(posts, new Vector4(-1354.8, -930.2, 16.3, 1.0));
            ArrayPush(posts, new Vector4(-1374.2, -972.3, 12.2, 1.0));
        }
        if Equals(id, "wells_cards") {
            ArrayPush(posts, new Vector4(-2094.4, -1131.8, 36.9, 1.0));
            ArrayPush(posts, new Vector4(-2089.6, -1129.0, 36.9, 1.0));
            ArrayPush(posts, new Vector4(-2087.2, -1143.5, 36.9, 1.0));
            ArrayPush(posts, new Vector4(-2104.7, -1137.7, 36.9, 1.0));
            ArrayPush(posts, new Vector4(-2116.1, -1116.5, 33.2, 1.0));
            ArrayPush(posts, new Vector4(-2122.1, -1126.6, 33.8, 1.0));
        }
        if Equals(id, "jpt_karaoke") {
            ArrayPush(posts, new Vector4(-660.8, 917.6, 10.7, 1.0));
            ArrayPush(posts, new Vector4(-663.6, 917.7, 10.8, 1.0));
            ArrayPush(posts, new Vector4(-659.7, 927.7, 10.7, 1.0));
            ArrayPush(posts, new Vector4(-677.1, 919.6, 11.4, 1.0));
            ArrayPush(posts, new Vector4(-672.7, 925.7, 11.4, 1.0));
            ArrayPush(posts, new Vector4(-665.5, 918.2, 11.4, 1.0));
        }
        if Equals(id, "charter_escort") {
            ArrayPush(posts, new Vector4(-241.3, -46.4, 0.7, 1.0));
            ArrayPush(posts, new Vector4(-240.0, -43.9, 0.7, 1.0));
            ArrayPush(posts, new Vector4(-252.1, -61.4, 0.7, 1.0));
            ArrayPush(posts, new Vector4(-254.8, -75.6, 0.7, 1.0));
            ArrayPush(posts, new Vector4(-245.1, -82.7, 0.7, 1.0));
            ArrayPush(posts, new Vector4(-250.9, -56.8, 7.2, 1.0));
        }
        if Equals(id, "arroyo_scrap") {
            ArrayPush(posts, new Vector4(247.4, -1471.8, 9.5, 1.0));
            ArrayPush(posts, new Vector4(242.9, -1466.2, 9.5, 1.0));
            ArrayPush(posts, new Vector4(244.1, -1464.3, 9.5, 1.0));
            ArrayPush(posts, new Vector4(253.3, -1465.1, 9.5, 1.0));
            ArrayPush(posts, new Vector4(255.0, -1465.7, 9.5, 1.0));
            ArrayPush(posts, new Vector4(233.4, -1463.6, 9.5, 1.0));
        }
        if Equals(id, "rancho_guns") {
            ArrayPush(posts, new Vector4(568.9, -2194.1, 35.1, 1.0));
            ArrayPush(posts, new Vector4(564.8, -2188.4, 35.1, 1.0));
            ArrayPush(posts, new Vector4(564.2, -2175.1, 38.0, 1.0));
            ArrayPush(posts, new Vector4(558.7, -2200.6, 36.4, 1.0));
            ArrayPush(posts, new Vector4(554.1, -2191.8, 29.2, 1.0));
            ArrayPush(posts, new Vector4(579.3, -2185.1, 35.1, 1.0));
        }
        if Equals(id, "coast_pit") {
            ArrayPush(posts, new Vector4(-1275.7, -1693.2, 44.2, 1.0));
            ArrayPush(posts, new Vector4(-1280.0, -1683.4, 44.2, 1.0));
            ArrayPush(posts, new Vector4(-1274.0, -1683.2, 44.2, 1.0));
            ArrayPush(posts, new Vector4(-1282.9, -1704.2, 44.2, 1.0));
            ArrayPush(posts, new Vector4(-1287.3, -1690.4, 44.2, 1.0));
            ArrayPush(posts, new Vector4(-1279.3, -1673.7, 44.3, 1.0));
        }
        if Equals(id, "westwind_lab") {
            ArrayPush(posts, new Vector4(-1382.4, -1695.1, 44.1, 1.0));
            ArrayPush(posts, new Vector4(-1381.9, -1691.9, 44.1, 1.0));
            ArrayPush(posts, new Vector4(-1381.3, -1686.0, 44.1, 1.0));
            ArrayPush(posts, new Vector4(-1377.3, -1711.3, 44.1, 1.0));
            ArrayPush(posts, new Vector4(-1363.6, -1720.4, 44.2, 1.0));
            ArrayPush(posts, new Vector4(-1363.8, -1703.0, 44.1, 1.0));
        }
        if Equals(id, "downtown_club") {
            ArrayPush(posts, new Vector4(-1497.3, 636.1, 8.8, 1.0));
            ArrayPush(posts, new Vector4(-1497.3, 632.5, 8.8, 1.0));
            ArrayPush(posts, new Vector4(-1497.4, 624.9, 8.8, 1.0));
            ArrayPush(posts, new Vector4(-1499.5, 624.9, 8.8, 1.0));
            ArrayPush(posts, new Vector4(-1497.4, 627.3, 8.8, 1.0));
            ArrayPush(posts, new Vector4(-1501.6, 643.5, 8.9, 1.0));
        }
        if Equals(id, "corpo_skim") {
            ArrayPush(posts, new Vector4(-1146.5, 135.3, 5.2, 1.0));
            ArrayPush(posts, new Vector4(-1146.2, 139.8, 5.2, 1.0));
            ArrayPush(posts, new Vector4(-1140.9, 139.9, 5.2, 1.0));
            ArrayPush(posts, new Vector4(-1150.4, 150.5, 5.2, 1.0));
            ArrayPush(posts, new Vector4(-1151.9, 152.9, 5.2, 1.0));
            ArrayPush(posts, new Vector4(-1120.7, 142.8, 5.2, 1.0));
        }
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
        } else if Equals(id, "cc_databroker") {
            ArrayPush(kinds, gamedataMappinVariant.ServicePointNetTrainerVariant);
            ArrayPush(kinds, gamedataMappinVariant.ServicePointTechVariant);
        } else if Equals(id, "wells_cards") || Equals(id, "jpt_karaoke") || Equals(id, "jpt_pachinko") || Equals(id, "downtown_club") {
            ArrayPush(kinds, gamedataMappinVariant.ServicePointBarVariant);
            ArrayPush(kinds, gamedataMappinVariant.ServicePointFoodVariant);
        } else if Equals(id, "charter_escort") {
            ArrayPush(kinds, gamedataMappinVariant.ServicePointProstituteVariant);
            ArrayPush(kinds, gamedataMappinVariant.ServicePointBarVariant);
        } else if Equals(id, "coast_pit") || Equals(id, "dogtown_arena") {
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
