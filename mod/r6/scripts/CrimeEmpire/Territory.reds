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

    // "Santo Domingo" -> "SantoDomingo", the name the game's records use.
    public static func EnumOf(district: String) -> String {
        return StrReplaceAll(district, " ", "");
    }

    // Gangs whose turf meets: who can go to war with whom.
    public static func Borders() -> array<String> {
        return ["tyger:valentinos", "tyger:voodoo", "valentinos:sixth", "sixth:animals", "animals:voodoo", "voodoo:barghest", "animals:barghest"];
    }

    // Control of a district: 0 none, 1 foothold, 2 yours, 3 locked down.
    public static func ControlName(control: Int32) -> String {
        if control >= 3 { return "LOCKED DOWN"; }
        if control == 2 { return "YOURS"; }
        if control == 1 { return "FOOTHOLD"; }
        return "NOT YOURS";
    }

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
        return "Captain Sava Reznik";
    }

    public static func LieutenantVisits() -> Int32 { return 2; }
    public static func LieutenantRestDays() -> Int32 { return 2; }
    public static func CrackdownDays() -> Int32 { return 7; }
    public static func CrackdownHeat() -> Int32 { return 30; }
    public static func CoolHeat() -> Int32 { return 20; }
    public static func MaxTacHeat() -> Int32 { return 90; }
}
