// Crime Empire: the ground each gang holds, and its guards standing there.
// Who holds what is fixed from the start; V takes it over by controlling the
// district. Until V owns a racket the guards are only more people in the street.

module CrimeEmpire

// A neighbourhood and the gang that holds it.
public class CEHold {
    public let zone: String;       // as in CESpot.chain
    public let name: String;
    public let district: String;   // as CEBusiness.district
    public let gang: String;
    public let strength: Int32;    // 1 a presence, 2 theirs, 3 home

    public static func Make(zone: String, name: String, district: String, gang: String, strength: Int32) -> ref<CEHold> {
        let h = new CEHold();
        h.zone = zone;
        h.name = name;
        h.district = district;
        h.gang = gang;
        h.strength = strength;
        return h;
    }
}

public abstract class CEGroundConfig {
    // The districts' gangs are the ones the game's own district records name
    // (Watson's Maelstrom and Westbrook's Mox are not in this mod, and City Center
    // has none). Inside a district it goes by who is seen there.
    public static func Holds() -> array<ref<CEHold>> {
        let list: array<ref<CEHold>>;
        ArrayPush(list, CEHold.Make("Kabuki", "Kabuki", "Watson", "tyger", 2));
        ArrayPush(list, CEHold.Make("LittleChina", "Little China", "Watson", "tyger", 1));
        ArrayPush(list, CEHold.Make("ArasakaWaterfront", "Arasaka Waterfront", "Watson", "maelstrom", 1));
        ArrayPush(list, CEHold.Make("JapanTown", "Japantown", "Westbrook", "tyger", 3));
        ArrayPush(list, CEHold.Make("CharterHill", "Charter Hill", "Westbrook", "tyger", 1));
        ArrayPush(list, CEHold.Make("VistaDelRey", "Vista del Rey", "Heywood", "valentinos", 3));
        ArrayPush(list, CEHold.Make("Glen", "the Glen", "Heywood", "valentinos", 2));
        ArrayPush(list, CEHold.Make("Wellsprings", "Wellsprings", "Heywood", "valentinos", 1));
        ArrayPush(list, CEHold.Make("RanchoCoronado", "Rancho Coronado", "Santo Domingo", "sixth", 3));
        ArrayPush(list, CEHold.Make("Arroyo", "Arroyo", "Santo Domingo", "sixth", 2));
        ArrayPush(list, CEHold.Make("Coastview", "Coastview", "Pacifica", "voodoo", 3));
        ArrayPush(list, CEHold.Make("WestWindEstate", "West Wind Estate", "Pacifica", "animals", 2));
        ArrayPush(list, CEHold.Make("Dogtown", "Dogtown", "Dogtown", "barghest", 3));
        ArrayPush(list, CEHold.Make("Northside", "Northside", "Watson", "maelstrom", 3));
        ArrayPush(list, CEHold.Make("NorthBadlands", "the northern Badlands", "Badlands", "aldecaldos", 2));
        ArrayPush(list, CEHold.Make("SouthBadlands", "the southern Badlands", "Badlands", "wraiths", 2));
        return list;
    }

    // Gangs that hold no neighbourhood: they live on other gangs' streets.
    public static func NoStreets() -> array<String> { return ["mox", "scavengers", "scrappers"]; }

    public static func Posts(strength: Int32) -> Int32 { return strength + 1; }   // places in the neighbourhood
    public static func Size(strength: Int32) -> Int32 { return strength + 2; }    // people at each; at most 5
    public static func StagedSize() -> Int32 { return 4; }
    public static func PostGap() -> Float { return 80.0; }       // between two posts
    public static func RacketGap() -> Float { return 60.0; }     // from V's rackets
    public static func FightGap() -> Float { return 120.0; }     // from anywhere a fight may start
    public static func FightClear() -> Float { return 150.0; }   // a fight this close sends them home

    public static func KerbStride() -> Float { return 0.4; }     // between two heights
    public static func KerbLeast() -> Float { return 0.07; }     // a smaller step is a slope
    public static func KerbMost() -> Float { return 0.35; }      // a larger one a wall, a bench or a car

    public static func AppearFrom() -> Float { return 30.0; }    // nearer than this V would see them appear
    public static func AppearRange() -> Float { return 80.0; }
    public static func LeaveRange() -> Float { return 120.0; }
    public static func SightRange() -> Float { return 25.0; }    // enemies open fire
    public static func WatchRange() -> Float { return 15.0; }
    public static func HelpRange() -> Float { return 50.0; }     // allies join V's fight

    public static func LingerRange() -> Float { return 6.0; }
    public static func LingerLeave() -> Float { return 10.0; }
    public static func WarnSeconds() -> Float { return 4.0; }
    public static func GraceSeconds() -> Float { return 12.0; }  // after the warning

    public static func KillStanding() -> Int32 { return 3; }
    public static func KillPressure() -> Int32 { return 2; }
    public static func AllyKillStanding() -> Int32 { return 15; }   // and below 0 it is betrayal
}

public abstract class CEGround {
    // ---- who holds what --------------------------------------------------------

    // The hold a chain of district names is in, whoever has it now; or null.
    public static func Find(chain: String) -> ref<CEHold> {
        let holds = CEGroundConfig.Holds();
        for h in holds {
            if StrContains(chain, h.zone) { return h; }
        }
        return null;
    }

    // Every neighbourhood a gang holds from the start, as it is now: gang is ""
    // once nobody (or V) holds it. Ask IsVs(sys, hold.zone) for V's.
    public static func List(sys: ref<CrimeEmpireSystem>) -> array<ref<CEHold>> {
        let holds = CEGroundConfig.Holds();
        for h in holds { h.gang = CEGround.HolderOf(sys, h.zone); }
        return holds;
    }

    // The gang holding the ground, or "": nobody, or V.
    public static func HolderOf(sys: ref<CrimeEmpireSystem>, chain: String) -> String {
        let h = CEGround.Find(chain);
        if !IsDefined(h) || sys.GetControl(h.district) >= 2 || sys.IsBroken(h.gang) { return ""; }
        return h.gang;
    }

    // One of these neighbourhoods, in a district V controls.
    public static func IsVs(sys: ref<CrimeEmpireSystem>, chain: String) -> Bool {
        let h = CEGround.Find(chain);
        return IsDefined(h) && sys.GetControl(h.district) >= 2;
    }

    // "Tyger Claws", "V", or "" for nobody.
    public static func HolderName(sys: ref<CrimeEmpireSystem>, chain: String) -> String {
        if CEGround.IsVs(sys, chain) { return "V"; }
        let g = sys.FindGang(CEGround.HolderOf(sys, chain));
        return IsDefined(g) ? g.name : "";
    }

    // Places its holder guards: none on V's ground, one fewer where V has a foothold.
    public static func Posts(sys: ref<CrimeEmpireSystem>, zone: String) -> Int32 {
        let h = CEGround.Find(zone);
        if !sys.GetSettings().gangGuards || !IsDefined(h) || StrLen(CEGround.HolderOf(sys, zone)) == 0 { return 0; }
        return CEGroundConfig.Posts(h.strength) - (sys.GetControl(h.district) == 1 ? 1 : 0);
    }

    // ---- how they take V ----------------------------------------------------------

    // 0 shoot on sight, 1 watch V, 2 friendly, 3 on V's side, 4 only more people in the street.
    public static func Mode(started: Bool, level: Int32, hostileTurf: Bool) -> Int32 {
        if !started { return 4; }
        if level <= 0 { return hostileTurf ? 0 : 1; }
        return Min(level, 3);
    }

    public static func ModeOf(sys: ref<CrimeEmpireSystem>, gang: String) -> Int32 {
        return CEGround.Mode(CEStanding.Started(sys), CEStanding.Level(sys, gang), sys.GetSettings().hostileTurf);
    }

    public static func ModeText(mode: Int32) -> String {
        if mode == 0 { return "Their guards shoot on sight."; }
        if mode == 1 { return "Their guards watch you. Don't hang around them."; }
        if mode == 2 { return "Their guards let you be."; }
        if mode == 3 { return "Their guards fight on your side."; }
        return "Their people leave you alone if you leave them alone.";
    }

    // The gang's other people keep the peace with a friend on their own ground.
    public static func KeepsPeace(sys: ref<CrimeEmpireSystem>, gang: String, chain: String) -> Bool {
        return sys.GetSettings().gangGuards && Equals(CEGround.HolderOf(sys, chain), gang) && CEStanding.Level(sys, gang) >= 2;
    }

    // Seconds V has hung around, after dt more at this distance. Walking off resets it.
    public static func Linger(seconds: Float, distance: Float, dt: Float) -> Float {
        if distance <= CEGroundConfig.LingerRange() { return seconds + dt; }
        return distance > CEGroundConfig.LingerLeave() ? 0.0 : seconds;
    }

    // 0 nothing yet, 1 warned, 2 they've had enough.
    public static func LingerStage(seconds: Float) -> Int32 {
        if seconds < CEGroundConfig.WarnSeconds() { return 0; }
        return seconds < CEGroundConfig.WarnSeconds() + CEGroundConfig.GraceSeconds() ? 1 : 2;
    }

    // ---- the posts --------------------------------------------------------------------

    // Up to count of these points, the same ones whatever order they come in.
    public static func PickPosts(spots: array<ref<CESpot>>, count: Int32) -> array<ref<CESpot>> {
        let picked: array<ref<CESpot>>;
        let left = spots;
        while ArraySize(picked) < count && ArraySize(left) > 0 {
            let best = 0;
            let i = 1;
            while i < ArraySize(left) {
                if CEGround.Draw(left[i].pos) < CEGround.Draw(left[best].pos) { best = i; }
                i += 1;
            }
            let clear = true;
            for other in picked {
                if Vector4.Distance(other.pos, left[best].pos) < CEGroundConfig.PostGap() { clear = false; }
            }
            if clear { ArrayPush(picked, left[best]); }
            ArrayErase(left, best);
        }
        return picked;
    }

    // Kerbs stepped up less those stepped down, along heights taken a stride apart.
    // Things that stand in the way go up and down again by more than a kerb.
    public static func Kerbs(heights: array<Float>) -> Int32 {
        let n = 0;
        let i = 1;
        while i < ArraySize(heights) {
            let step = heights[i] - heights[i - 1];
            if AbsF(step) >= CEGroundConfig.KerbLeast() && AbsF(step) <= CEGroundConfig.KerbMost() { n += step > 0.0 ? 1 : -1; }
            i += 1;
        }
        return n;
    }

    // A place's number in the draw: scattered, and always the same.
    public static func Draw(pos: Vector4) -> Int32 {
        return Abs(RoundF(pos.X) * 73 + RoundF(pos.Y) * 151) % 10007;
    }

    // Too close to V's rackets, or to anywhere another fight is or may start.
    public static func IsBusy(sys: ref<CrimeEmpireSystem>, pos: Vector4) -> Bool {
        let list = sys.GetBusinesses();
        for b in list {
            if sys.GetLevel(b.id) > 0 && sys.HasLocation(b.id) && Vector4.Distance(sys.GetLocation(b.id), pos) < CEGroundConfig.RacketGap() { return true; }
        }
        let places = sys.GetSieges();
        let retakes = sys.GetRetakes();
        for id in retakes { ArrayPush(places, id); }
        ArrayPush(places, "stronghold");
        ArrayPush(places, "job");
        ArrayPush(places, "trouble");
        ArrayPush(places, sys.GetLieutenantAt());
        ArrayPush(places, sys.GetWarSite());
        for id in places {
            if StrLen(id) > 0 && sys.HasFightLocation(id) && Vector4.Distance(sys.GetFightLocation(id), pos) < CEGroundConfig.FightGap() { return true; }
        }
        return false;
    }

    // How many of a post fell today. One fact per neighbourhood, a digit (base 6) per post.
    public static func Down(sys: ref<CrimeEmpireSystem>, zone: String, post: Int32) -> Int32 {
        if sys.GetFact("ground_day_" + zone) != sys.GetDay() + 1 { return 0; }
        return (sys.GetFact("ground_down_" + zone) / CEGround.Place(post)) % 6;
    }

    private static func Place(post: Int32) -> Int32 {
        let n = 1;
        while post > 0 {
            n *= 6;
            post -= 1;
        }
        return n;
    }

    // A guard is down, and stays down until tomorrow. V pays for it only when V did it.
    public static func Fallen(sys: ref<CrimeEmpireSystem>, zone: String, post: Int32, gang: String, byV: Bool) -> Void {
        if sys.GetFact("ground_day_" + zone) != sys.GetDay() + 1 {
            sys.SetFact("ground_day_" + zone, sys.GetDay() + 1);
            sys.SetFact("ground_down_" + zone, 0);
        }
        if CEGround.Down(sys, zone, post) < 5 { sys.AddFact("ground_down_" + zone, CEGround.Place(post)); }
        if !byV { return; }
        if CEStanding.IsAlly(sys, gang) {
            CEStanding.Move(sys, gang, -CEGroundConfig.AllyKillStanding());
            if CEStanding.Get(sys, gang) < 0 { CEAlliance.Betray(sys, gang); }
            return;
        }
        CEStanding.Move(sys, gang, -CEGroundConfig.KillStanding());
        if CEStanding.Started(sys) { sys.SetPressure(gang, sys.GetPressure(gang) + CEGroundConfig.KillPressure()); }
    }
}

// One guard at the post that is out.
public class CEGuard {
    public let npc: EntityID;
    public let mode: Int32;      // as CEGround.Mode, once told; -1 before that
    public let group: CName;     // whose side they were on to begin with
    public let down: Bool;
    public let charged: Bool;    // sent at V
    public let staring: Bool;
}

public class CEGroundFeature extends CEFeature {
    // The post that is out; only one at a time.
    private let m_guards: array<ref<CEGuard>>;
    private let m_out: Bool;
    private let m_zone: String;
    private let m_post: Int32;
    private let m_gang: String;
    private let m_center: Vector4;
    private let m_age: Float;
    private let m_provoked: Bool;   // V started it, or outstayed the warning
    private let m_alarm: Bool;      // they know V is there, and fight
    private let m_theyBegan: Bool;  // shot on sight: V only defends
    private let m_linger: Float;
    private let m_warned: Bool;
    private let m_staged: Int32;    // mode + 1 when put there by hand, 0 otherwise

    private let m_skip: Vector4;    // a post to leave alone until V has been away
    private let m_skipping: Bool;
    private let m_bad: array<Int32>;   // Draw() of points with no ground beside them
    private let m_posts: array<ref<CESpot>>;   // of m_postsKey
    private let m_postsKey: String;
    private let m_postsAge: Float;

    // automated test
    private let m_testNear: Bool;   // V may already be there when they appear
    private let m_testLevels: array<Int32>;
    private let m_testStanding: Int32;
    private let m_testShot: Bool;
    private let m_testFoe: EntityID;

    public func Owner() -> Int32 { return 7; }

    public func FactKeys(sys: ref<CrimeEmpireSystem>) -> array<String> {
        let keys: array<String>;
        let holds = CEGroundConfig.Holds();
        for h in holds {
            ArrayPush(keys, "ground_day_" + h.zone);
            ArrayPush(keys, "ground_down_" + h.zone);
        }
        return keys;
    }

    // ---- pages ------------------------------------------------------------------------

    public func Rows(sys: ref<CrimeEmpireSystem>, page: String) -> array<ref<CERow>> {
        let rows: array<ref<CERow>>;
        if Equals(page, "turf") {
            let row = this.Here(sys, sys.GetPlayerDistrictChain());
            if IsDefined(row) { ArrayPush(rows, row); }
        } else if Equals(page, "testing") {
            ArrayPush(rows, CERow.Make("Gang guards where V stands", "", 0)
                .Button("Passers-by", "stage:4", true)
                .Button("Enemies", "stage:0", true)
                .Button("Neutral", "stage:1", true)
                .Button("Friends", "stage:2", true)
                .Button("Allies", "stage:3", true)
                .Button("Send them away", "away", true));
        }
        return rows;
    }

    // Whose ground V is on, or null for nobody's.
    private func Here(sys: ref<CrimeEmpireSystem>, chain: String) -> ref<CERow> {
        let h = CEGround.Find(chain);
        let holder = CEGround.HolderName(sys, chain);
        if !IsDefined(h) || StrLen(holder) == 0 { return null; }
        if CEGround.IsVs(sys, chain) { return CERow.Make("You're in " + h.name + ". It's your ground.", "", 1); }
        let mode = CEGround.ModeOf(sys, h.gang);
        let tone = mode == 0 ? 3 : (mode == 2 || mode == 3 ? 1 : 0);
        return CERow.Make("You're in " + h.name + ", " + holder + " ground.", sys.GetSettings().gangGuards ? CEGround.ModeText(mode) : "They see you as: " + CEStanding.Name(CEStanding.Level(sys, h.gang)), tone);
    }

    public func Command(sys: ref<CrimeEmpireSystem>, command: String) -> String {
        if Equals(command, "away") {
            this.CallOff(sys);
            return "";
        }
        if !StrBeginsWith(command, "stage:") { return "Unknown command"; }
        return this.Stage(sys, StringToInt(StrAfterFirst(command, ":")));
    }

    @if(!ModuleExists("Codeware"))
    private func Stage(sys: ref<CrimeEmpireSystem>, mode: Int32) -> String { return "Nobody can come without Codeware"; }

    // Puts a post beside V, whoever's ground it is. Costs V nothing with the gang.
    @if(ModuleExists("Codeware"))
    private func Stage(sys: ref<CrimeEmpireSystem>, mode: Int32) -> String {
        let player = sys.Player();
        if mode < 0 || mode > 4 { return "Unknown command"; }
        if !IsDefined(player) { return "No save loaded"; }
        let world = CrimeEmpireWorld.GetInstance(player.GetGame());
        if !IsDefined(world) || !GameInstance.GetDynamicEntitySystem().IsReady() { return "They can't come right now"; }
        if world.Kind() != 0 { return "Not during a fight"; }
        this.Remove(world);
        let gang = CEGround.HolderOf(sys, sys.GetPlayerDistrictChain());
        if StrLen(gang) == 0 { gang = "tyger"; }
        let center: Vector4;
        if !this.FindCenter(world, player.GetWorldPosition(), center) { return "No room for them here"; }
        this.Post(world, gang, center, CEGroundConfig.StagedSize());
        this.m_staged = mode + 1;
        return "";
    }

    @if(ModuleExists("Codeware"))
    public func CallOff(sys: ref<CrimeEmpireSystem>) -> Void {
        let player = sys.Player();
        if sys.IsQuiet() || !IsDefined(player) { return; }
        let world = CrimeEmpireWorld.GetInstance(player.GetGame());
        if IsDefined(world) { this.StandDown(world); }
    }

    // ---- in the street ------------------------------------------------------------------

    @if(ModuleExists("Codeware"))
    public func WorldTick(world: ref<CrimeEmpireWorld>, sys: ref<CrimeEmpireSystem>, player: ref<PlayerPuppet>, dt: Float) -> Void {
        if !GameInstance.GetDynamicEntitySystem().IsReady() { return; }
        if this.m_out {
            this.UpdatePost(world, sys, player, dt);
            return;
        }
        let here = player.GetWorldPosition();
        if this.m_skipping && Vector4.Distance(here, this.m_skip) > CEGroundConfig.LeaveRange() { this.m_skipping = false; }
        if !sys.GetSettings().gangGuards || world.Kind() != 0 || player.IsDead() || player.IsReplacer() { return; }
        this.LookForPost(world, sys, here, dt);
    }

    // The posts of the neighbourhood V is in. Asked every tick, and rarely different.
    private func PostsOf(sys: ref<CrimeEmpireSystem>, zone: String, dt: Float) -> array<ref<CESpot>> {
        // None for about 20 s after a load: the key changes when they are there.
        let key = zone + IntToString(sys.CountSpots()) + ":" + IntToString(CEGround.Posts(sys, zone));
        this.m_postsAge += dt;
        if !Equals(key, this.m_postsKey) || this.m_postsAge > 60.0 {
            this.m_postsKey = key;
            this.m_postsAge = 0.0;
            this.m_posts = CEGround.PickPosts(sys.SpotsIn(zone), CEGround.Posts(sys, zone));
        }
        return this.m_posts;
    }

    @if(ModuleExists("Codeware"))
    private func LookForPost(world: ref<CrimeEmpireWorld>, sys: ref<CrimeEmpireSystem>, here: Vector4, dt: Float) -> Void {
        let h = CEGround.Find(sys.GetPlayerDistrictChain());
        if !IsDefined(h) { return; }
        let posts = this.PostsOf(sys, h.zone, dt);
        let best = CEGroundConfig.AppearRange();
        let post = -1;
        let i = 0;
        while i < ArraySize(posts) {
            let d = Vector4.Distance(posts[i].pos, here);
            let wait = this.m_skipping && Vector4.Distance(posts[i].pos, this.m_skip) < 1.0;
            if d < best && (d > CEGroundConfig.AppearFrom() || this.m_testNear) && !wait && !ArrayContains(this.m_bad, CEGround.Draw(posts[i].pos)) {
                best = d;
                post = i;
            }
            i += 1;
        }
        if post < 0 { return; }
        let at = posts[post].pos;
        let count = CEGroundConfig.Size(h.strength) - CEGround.Down(sys, h.zone, post);
        if count <= 0 || CEGround.IsBusy(sys, at) { return; }
        let nav = GameInstance.GetNavigationSystem(sys.GetGameInstance());
        if !nav.IsNavmeshStreamedInLocation(at, CEWorldConfig.NavmeshRadius()) { return; }
        let center: Vector4;
        if !this.FindCenter(world, at, center) {
            ArrayPush(this.m_bad, CEGround.Draw(at));
            world.Log("ground: no room for a post by " + posts[post].name);
            return;
        }
        world.Log("ground: " + IntToString(count) + " " + h.gang + " by " + posts[post].name + " in " + h.zone);
        this.Post(world, h.gang, center, count);
        this.m_zone = h.zone;
        this.m_post = post;
        this.m_skip = at;
    }

    // Walkable ground this far from a point, with a way to walk between the two.
    // Not world.Around(): that measures the way to wherever the last fight was.
    @if(ModuleExists("Codeware"))
    private func Beside(nav: ref<NavigationSystem>, from: Vector4, angle: Float, radius: Float, out spot: Vector4) -> Bool {
        let probe = new Vector4(from.X + CosF(angle) * radius, from.Y + SinF(angle) * radius, from.Z + 1.0, 1.0);
        let ground = nav.GetNearestNavmeshPointBelowOnlyHumanNavmesh(probe, 1.0, 5);
        if Vector4.IsZero(ground) || AbsF(ground.Z - from.Z) > 3.0 { return false; }
        let route = nav.CalculatePathOnlyHumanNavmesh(ground, from, NavGenAgentSize.Human, 1.0);
        if !IsDefined(route) { return false; }
        let points = route.path;
        let n = ArraySize(points);
        if n == 0 || Vector4.Distance(points[n - 1], from) > 1.5 { return false; }
        spot = ground;
        return true;
    }

    // The static ground under a place: the collision itself, since the navmesh smooths kerbs away.
    @if(ModuleExists("Codeware"))
    private func Floor(game: GameInstance, x: Float, y: Float, z: Float, out height: Float, out surface: CName) -> Bool {
        let hit: TraceResult;
        if !GameInstance.GetSpatialQueriesSystem(game).SyncRaycastByCollisionGroup(new Vector4(x, y, z + 1.2, 1.0), new Vector4(x, y, z - 2.5, 1.0), n"Static", hit, true, false) { return false; }
        height = hit.position.Z;
        surface = hit.material;
        return true;
    }

    // Whether the way from a fast-travel point, which stands on the pavement, steps
    // down a kerb and doesn't come up again: then the place is in the road.
    @if(ModuleExists("Codeware"))
    private func InRoad(game: GameInstance, from: Vector4, spot: Vector4, out told: String) -> Bool {
        let far = Vector4.Distance2D(from, spot);
        let steps = Max(CeilF(far / CEGroundConfig.KerbStride()), 1);
        let heights: array<Float>;
        let first: CName;
        let last: CName;
        let i = 0;
        while i <= steps {
            let part = Cast<Float>(i) / Cast<Float>(steps);
            let height: Float;
            let surface: CName;
            if this.Floor(game, from.X + (spot.X - from.X) * part, from.Y + (spot.Y - from.Y) * part, from.Z + (spot.Z - from.Z) * part, height, surface) {
                ArrayPush(heights, height);
                if ArraySize(heights) == 1 { first = surface; }
                last = surface;
            }
            i += 1;
        }
        let kerbs = CEGround.Kerbs(heights);
        told = "kerbs " + IntToString(kerbs) + ", " + NameToString(first) + " to " + NameToString(last) + ", " + IntToString(ArraySize(heights)) + " of " + IntToString(steps + 1) + " points";
        return kerbs < 0;
    }

    // The middle of a post: some steps off the point itself, where V would arrive
    // by fast travel. The same place every time.
    @if(ModuleExists("Codeware"))
    private func FindCenter(world: ref<CrimeEmpireWorld>, at: Vector4, out center: Vector4) -> Bool {
        let nav = GameInstance.GetNavigationSystem(world.GetGameInstance());
        let start = world.SnapCenter(nav, at);
        let turn = CEGround.Draw(at) % 8;
        let told: String;
        let roads = 0;
        let try = 0;
        // From 14 m off in to 6 m: the pavement can be narrow.
        while try < 40 {
            if this.Beside(nav, start, 0.7854 * Cast<Float>(turn + try), 14.0 - 2.0 * Cast<Float>(try / 8), center) {
                if !this.InRoad(world.GetGameInstance(), start, center, told) {
                    world.Log("ground: a post " + IntToString(RoundF(Vector4.Distance(start, center))) + " m off, " + told + ", " + IntToString(roads) + " places in the road passed over");
                    return true;
                }
                roads += 1;
            }
            try += 1;
        }
        world.Log("ground: no place off the road, " + IntToString(roads) + " in it; the last: " + told);
        return false;
    }

    // Sends for them, in a ring with their backs to the middle.
    @if(ModuleExists("Codeware"))
    private func Post(world: ref<CrimeEmpireWorld>, gang: String, center: Vector4, count: Int32) -> Void {
        let nav = GameInstance.GetNavigationSystem(world.GetGameInstance());
        let records = CEWorldConfig.GangRecords(gang);
        this.m_out = true;
        this.m_zone = "";
        this.m_post = 0;
        this.m_gang = gang;
        this.m_center = center;
        this.m_age = 0.0;
        this.m_provoked = false;
        this.m_alarm = false;
        this.m_theyBegan = false;
        this.m_linger = 0.0;
        this.m_warned = false;
        this.m_staged = 0;
        let n = 0;
        while n < count {
            let angle = 6.2831 * Cast<Float>(n) / Cast<Float>(count);
            let pos: Vector4;
            let told: String;
            let game = world.GetGameInstance();
            if (!this.Beside(nav, center, angle, 2.2, pos) || this.InRoad(game, center, pos, told))
                && (!this.Beside(nav, center, angle, 1.2, pos) || this.InRoad(game, center, pos, told)) { pos = center; }
            let outward = new Vector4(pos.X + CosF(angle), pos.Y + SinF(angle), pos.Z, 1.0);
            let g = new CEGuard();
            g.mode = -1;
            g.npc = world.Spawn(records[n % ArraySize(records)], pos, outward, n"CrimeEmpire.Ground");
            if EntityID.IsDefined(g.npc) { ArrayPush(this.m_guards, g); }
            n += 1;
        }
    }

    @if(ModuleExists("Codeware"))
    private func Remove(world: ref<CrimeEmpireWorld>) -> Void {
        world.DespawnTagged(n"CrimeEmpire.Ground");
        ArrayClear(this.m_guards);
        this.m_out = false;
    }

    // Removes them, and leaves the place empty until V has been away.
    @if(ModuleExists("Codeware"))
    private func StandDown(world: ref<CrimeEmpireWorld>) -> Void {
        if !this.m_out { return; }
        if this.m_staged == 0 { this.m_skipping = true; }
        this.Remove(world);
    }

    // Someone else's fight: out of its way.
    @if(ModuleExists("Codeware"))
    public func FightBegan(world: ref<CrimeEmpireWorld>, sys: ref<CrimeEmpireSystem>, kind: Int32, id: String, center: Vector4) -> Void {
        if this.m_out && Vector4.Distance(center, this.m_center) < CEGroundConfig.FightClear() { this.StandDown(world); }
    }

    @if(ModuleExists("Codeware"))
    private func UpdatePost(world: ref<CrimeEmpireWorld>, sys: ref<CrimeEmpireSystem>, player: ref<PlayerPuppet>, dt: Float) -> Void {
        let des = GameInstance.GetDynamicEntitySystem();
        let distance = Vector4.Distance(player.GetWorldPosition(), this.m_center);
        this.m_age += dt;
        if distance > CEGroundConfig.LeaveRange() {
            this.Remove(world);
            return;
        }
        let there = false;
        for g in this.m_guards { if des.IsSpawned(g.npc) || world.IsComing(g.npc) { there = true; } }
        // Turned down by the game, or gone with a load.
        if (!there && this.m_age > 20.0) || (this.m_staged == 0 && !sys.GetSettings().gangGuards) {
            this.StandDown(world);
            return;
        }
        if player.IsDead() { return; }

        for g in this.m_guards { this.Look(sys, player, g); }
        let mode = this.m_staged > 0 ? this.m_staged - 1 : CEGround.ModeOf(sys, this.m_gang);
        // Once it has come to blows they don't calm down again.
        if this.m_provoked {
            mode = 0;
            this.m_alarm = true;
        } else if mode == 0 && distance < CEGroundConfig.SightRange() {
            this.m_provoked = true;
            this.m_theyBegan = true;
            this.m_alarm = true;
        } else if mode == 1 {
            this.Watch(world, sys, player, distance, dt);
        }
        let help = mode == 3 && distance < CEGroundConfig.HelpRange() && player.IsInCombat();
        for g in this.m_guards {
            let npc = des.GetEntity(g.npc) as ScriptedPuppet;
            if !g.down && IsDefined(npc) && des.IsSpawned(g.npc) {
                if g.mode != mode { this.Treat(world, player, g, npc, mode); }
                if this.m_alarm && !g.charged {
                    g.charged = true;
                    CEWorldUtil.MakeHostile(npc, player, true);
                }
                this.Stare(player, g, npc, mode == 1 && distance < CEGroundConfig.WatchRange());
            }
        }
        if help { this.Help(player); }
    }

    // Is this one down, or has V picked a fight with them?
    @if(ModuleExists("Codeware"))
    private func Look(sys: ref<CrimeEmpireSystem>, player: ref<PlayerPuppet>, g: ref<CEGuard>) -> Void {
        let npc = GameInstance.GetDynamicEntitySystem().GetEntity(g.npc) as NPCPuppet;
        if g.down || !IsDefined(npc) { return; }
        if npc.IsDead() || ScriptedPuppet.IsDefeated(npc) {
            g.down = true;
            let killer: wref<GameObject> = npc.GetMyKiller();
            let byV = IsDefined(killer) && killer.IsPlayer();
            if byV { this.m_provoked = true; }
            // Self-defence costs nothing, or an angry gang could never calm down.
            if this.m_staged == 0 { CEGround.Fallen(sys, this.m_zone, this.m_post, this.m_gang, byV && !this.m_theyBegan); }
            return;
        }
        // The game itself turns someone hostile when V hits, rams or hacks them.
        if g.mode > 0 && Equals(GameObject.GetAttitudeTowards(npc, player), EAIAttitude.AIA_Hostile) { this.m_provoked = true; }
    }

    @if(ModuleExists("Codeware"))
    private func Treat(world: ref<CrimeEmpireWorld>, player: ref<PlayerPuppet>, g: ref<CEGuard>, npc: ref<ScriptedPuppet>, mode: Int32) -> Void {
        let agent = npc.GetAttitudeAgent();
        if !IsDefined(agent) { return; }
        if g.mode < 0 { g.group = agent.GetAttitudeGroup(); }
        if g.mode == 3 { agent.SetAttitudeGroup(g.group); }
        g.mode = mode;
        if mode == 0 {
            CEWorldUtil.MakeHostile(npc, player, false);
        } else if mode == 3 {
            world.Befriend(npc, player);
        } else if mode == 2 {
            CEWorldUtil.SetStance(npc, player, EAIAttitude.AIA_Friendly);
        } else if NotEquals(GameObject.GetAttitudeTowards(npc, player), EAIAttitude.AIA_Neutral) {
            CEWorldUtil.SetStance(npc, player, EAIAttitude.AIA_Neutral);
        }
    }

    // V hangs around right at the post: a warning, some seconds, then trouble.
    @if(ModuleExists("Codeware"))
    private func Watch(world: ref<CrimeEmpireWorld>, sys: ref<CrimeEmpireSystem>, player: ref<PlayerPuppet>, distance: Float, dt: Float) -> Void {
        let des = GameInstance.GetDynamicEntitySystem();
        let up = false;
        for g in this.m_guards { if !g.down && des.IsSpawned(g.npc) { up = true; } }
        if !up { return; }
        this.m_linger = CEGround.Linger(this.m_linger, distance, dt);
        let stage = CEGround.LingerStage(this.m_linger);
        if stage == 0 {
            this.m_warned = false;
        } else if !this.m_warned {
            // One slow tick must not skip the warning.
            this.m_warned = true;
            this.m_linger = CEGroundConfig.WarnSeconds();
            player.SetWarningMessage("The " + sys.FindGang(this.m_gang).name + " want you gone. Walk away.");
        } else if stage == 2 {
            this.m_provoked = true;
            this.m_alarm = true;
            world.Log("ground: V outstayed the warning");
        }
    }

    @if(ModuleExists("Codeware"))
    private func Stare(player: ref<PlayerPuppet>, g: ref<CEGuard>, npc: ref<ScriptedPuppet>, on: Bool) -> Void {
        if Equals(on, g.staring) { return; }
        g.staring = on;
        let eyes = npc.GetStimReactionComponent();
        if !IsDefined(eyes) { return; }
        if on { eyes.ActivateReactionLookAt(player, false, false, 0.0, true); } else { eyes.DeactiveLookAt(false); }
    }

    // Allies go for whoever is after V, except their own.
    @if(ModuleExists("Codeware"))
    private func Help(player: ref<PlayerPuppet>) -> Void {
        let des = GameInstance.GetDynamicEntitySystem();
        let threats: array<TrackedLocation>;
        TargetTrackingExtension.GetHostileThreats(player, false, threats);
        for threat in threats {
            let foe = threat.entity as ScriptedPuppet;
            if IsDefined(foe) && !foe.IsDead() && !ScriptedPuppet.IsDefeated(foe) && !Equals(CEWorldUtil.GangOf(foe), this.m_gang) {
                for g in this.m_guards {
                    let npc = des.GetEntity(g.npc) as ScriptedPuppet;
                    if !g.down && IsDefined(npc) && des.IsSpawned(g.npc) { CEWorldUtil.MakeFight(npc, foe); }
                }
            }
        }
    }

    // ---- self-test ------------------------------------------------------------------------

    public func Tests() -> array<ref<CETest>> {
        return [
            CETest.Of("ground.map.rules", "gangs"),
            CETest.Of("ground.control.rules", "gangs turf"),
            CETest.Of("ground.level.rules", "gangs"),
            CETest.Of("ground.linger.rules", ""),
            CETest.Of("ground.posts.rules", ""),
            CETest.Of("ground.kerb.rules", ""),
            CETest.Of("ground.fallen.rules", "gangs"),
            CETest.Of("ground.betray.rules", "gangs"),
            CETest.Of("ground.off.rules", ""),
            CETest.Of("ground.blank.rules", ""),
            CETest.Of("ground.remembers.rules", "gangs"),
            CETest.Of("ground.spared.world", "gangs"),
            CETest.Of("ground.passive.world", "gangs"),
            CETest.Of("ground.enemy.world", "gangs fight"),
            CETest.Of("ground.linger.world", "gangs fight"),
            CETest.Of("ground.friend.world", "gangs"),
            CETest.Of("ground.ally.world", "gangs fight")
        ];
    }

    // Beside Night City Remembers: whose word counts on the street.
    private func TestRemembers(sys: ref<CrimeEmpireSystem>) -> Void {
        sys.Check(CERemembers.Street(false, 1, false) == 2, "remembers: where V runs the district the local gang is calmed");
        sys.Check(CERemembers.Street(false, 1, true) == 0, "remembers: but not a gang Night City Remembers has hostile");
        sys.Check(CERemembers.Street(true, 1, true) == 1 && CERemembers.Street(true, 0, false) == 1, "remembers: a gang hostile here is hostile either way");
        sys.Check(CERemembers.Street(false, 0, false) == 0 && CERemembers.Street(false, 0, true) == 0, "remembers: and anyone else is left as they are");
        let gangs = sys.GetGangs();
        let seen: array<Int32>;
        let kept = 0;
        let twice = false;
        for g in gangs {
            let faction = CERemembers.Faction(g.id);
            if faction >= 0 {
                kept += 1;
                if ArrayContains(seen, faction) { twice = true; }
                ArrayPush(seen, faction);
            }
        }
        sys.Check(kept == 11 && !twice && CERemembers.Faction("scrappers") < 0 && CERemembers.Faction("") < 0, "remembers: every gang but the Scrappers has a number of its own there");
        sys.Check(!CERemembers.Hostile(sys.GetGameInstance(), "scrappers") && !CERemembers.Hostile(sys.GetGameInstance(), ""), "remembers: a gang it does not keep is never hostile there");
    }

    public func SelfTest(sys: ref<CrimeEmpireSystem>, name: String) -> Void {
        let s = sys.GetSettings();
        let guards = s.gangGuards;
        s.gangGuards = true;
        if Equals(name, "ground.map.rules") { this.TestMap(sys); }
        else if Equals(name, "ground.control.rules") { this.TestControl(sys); }
        else if Equals(name, "ground.level.rules") { this.TestLevels(sys); }
        else if Equals(name, "ground.linger.rules") { this.TestLinger(sys); }
        else if Equals(name, "ground.posts.rules") { this.TestPosts(sys); }
        else if Equals(name, "ground.kerb.rules") { this.TestKerb(sys); }
        else if Equals(name, "ground.fallen.rules") { this.TestFallen(sys); }
        else if Equals(name, "ground.betray.rules") { this.TestBetray(sys); }
        else if Equals(name, "ground.off.rules") { this.TestOff(sys); }
        else if Equals(name, "ground.blank.rules") { this.CheckBlank(sys, "ground"); }
        else if Equals(name, "ground.remembers.rules") { this.TestRemembers(sys); }
        s.gangGuards = guards;
    }

    private func TestMap(sys: ref<CrimeEmpireSystem>) -> Void {
        let holds = CEGround.List(sys);
        let districts = sys.GetDistricts();
        let sound = ArraySize(holds) > 0;
        let sizes = true;
        let named = true;
        for h in holds {
            if !Equals(h.name, CETerritory.NameOf(h.zone)) { named = false; }
            let again = CEGround.Find(h.zone + " " + CETerritory.EnumOf(h.district) + " ");
            if !IsDefined(sys.FindGang(h.gang)) || !ArrayContains(districts, h.district) || !IsDefined(again) || !Equals(again.zone, h.zone) { sound = false; }
            // A post's fallen are kept as one digit in base 6, four posts at most.
            if h.strength < 1 || CEGroundConfig.Size(h.strength) > 5 || CEGroundConfig.Posts(h.strength) > 4 { sizes = false; }
        }
        sys.Check(sound, "ground: every neighbourhood on the map has a known gang and district");
        sys.Check(sizes, "ground: at most four posts in each, of at most five");
        sys.Check(named, "ground: each has the same name here as in the notices");
        let gangs = sys.GetGangs();
        let homes = 0;
        let without = CEGroundConfig.NoStreets();
        for g in gangs {
            let has = false;
            for h in holds { if Equals(h.gang, g.id) { has = true; } }
            // The Mox, the Scavengers and the Scrappers work other gangs' streets and hold none.
            if NotEquals(has, ArrayContains(without, g.id)) { homes += 1; }
        }
        sys.Check(homes == ArraySize(gangs), "ground: every gang holds somewhere, but the three without streets of their own");
        sys.Check(Equals(CEGround.HolderOf(sys, "Kabuki Watson "), "tyger") && Equals(CEGround.HolderName(sys, "Kabuki Watson "), "Tyger Claws") && Equals(CEGround.HolderOf(sys, "Glen_Embers Glen Heywood "), "valentinos"), "ground: found from the district names");
        sys.Check(Equals(CEGround.HolderOf(sys, "NorthOaks Westbrook "), "") && Equals(CEGround.HolderOf(sys, "CorpoPlaza CityCenter "), "") && Equals(CEGround.HolderOf(sys, "Northside Watson "), "maelstrom") && Equals(CEGround.HolderOf(sys, ""), ""), "ground: and some of the city is nobody's");
    }

    private func TestControl(sys: ref<CrimeEmpireSystem>) -> Void {
        let kabuki = "Kabuki Watson ";
        let full = CEGround.Posts(sys, kabuki);
        sys.SetFact("lvl_kabuki_bd", 1);
        sys.Check(full == CEGroundConfig.Posts(2) && CEGround.Posts(sys, kabuki) == full - 1 && Equals(CEGround.HolderOf(sys, kabuki), "tyger"), "ground: a foothold costs the gang one post");
        sys.SetFact("lvl_lc_clinic", 1);
        sys.Check(CEGround.IsVs(sys, kabuki) && Equals(CEGround.HolderOf(sys, kabuki), "") && Equals(CEGround.HolderName(sys, kabuki), "V") && CEGround.Posts(sys, kabuki) == 0, "ground: a district V controls is V's ground, without their guards");
        sys.Check(!CEGround.IsVs(sys, "JapanTown Westbrook ") && Equals(CEGround.HolderOf(sys, "JapanTown Westbrook "), "tyger"), "ground: the next district is still theirs");
        sys.SetFact("held_lc_clinic", 1);
        sys.Check(!CEGround.IsVs(sys, kabuki) && Equals(CEGround.HolderOf(sys, kabuki), "tyger"), "ground: lose the control and they are back");
        sys.SetFact("broken_tyger", 1);
        sys.Check(Equals(CEGround.HolderOf(sys, kabuki), "") && Equals(CEGround.HolderName(sys, kabuki), "") && CEGround.Posts(sys, "JapanTown") == 0, "ground: a broken gang holds nothing");
    }

    private func TestLevels(sys: ref<CrimeEmpireSystem>) -> Void {
        sys.Check(CEGround.Mode(false, 0, true) == 4 && CEGround.Mode(false, 1, true) == 4, "ground: before the first racket they are only passers-by");
        sys.Check(CEGround.Mode(true, 0, true) == 0 && CEGround.Mode(true, 1, true) == 1 && CEGround.Mode(true, 2, true) == 2 && CEGround.Mode(true, 3, true) == 3, "ground: then enemies shoot, strangers are watched, friends left alone, allies helped");
        sys.Check(CEGround.Mode(true, 0, false) == 1, "ground: with hostile turf off, enemies only watch");
        let japantown = "JapanTown Westbrook ";
        CEStanding.Move(sys, "tyger", CEStandingConfig.FriendlyAt());
        let before = CEGround.ModeOf(sys, "tyger") == 4 && !CEGround.KeepsPeace(sys, "tyger", japantown);
        sys.SetFact("lvl_heywood_chop", 1);
        sys.Check(before && CEGround.ModeOf(sys, "tyger") == 2 && CEGround.KeepsPeace(sys, "tyger", japantown) && !CEGround.KeepsPeace(sys, "tyger", "Glen Heywood ") && !CEGround.KeepsPeace(sys, "valentinos", "Glen Heywood "), "ground: a friend's people keep the peace on their own ground");
        let row = this.Here(sys, japantown);
        sys.Check(IsDefined(row) && row.tone == 1 && !IsDefined(this.Here(sys, "NorthOaks Westbrook ")), "ground: the page says whose ground it is");
    }

    private func TestLinger(sys: ref<CrimeEmpireSystem>) -> Void {
        let near = CEGroundConfig.LingerRange() - 1.0;
        let warn = CEGroundConfig.WarnSeconds();
        let t = CEGround.Linger(0.0, near, warn - 1.0);
        let calm = CEGround.LingerStage(t);
        t = CEGround.Linger(t, near, 1.0);
        let told = CEGround.LingerStage(t);
        sys.Check(calm == 0 && told == 1, "ground: hanging around brings a warning");
        let kept = CEGround.Linger(t, CEGroundConfig.LingerLeave() - 1.0, 5.0);
        let gone = CEGround.Linger(t, CEGroundConfig.LingerLeave() + 1.0, 5.0);
        sys.Check(kept == t && gone == 0.0, "ground: a step back stops the clock, walking off resets it");
        sys.Check(CEGround.LingerStage(CEGround.Linger(t, near, CEGroundConfig.GraceSeconds() - 0.5)) == 1 && CEGround.LingerStage(CEGround.Linger(t, near, CEGroundConfig.GraceSeconds())) == 2, "ground: staying past the grace starts a fight");
    }

    private func TestPosts(sys: ref<CrimeEmpireSystem>) -> Void {
        let spots: array<ref<CESpot>>;
        let turned: array<ref<CESpot>>;
        let i = 0;
        while i < 6 {
            let spot = new CESpot();
            // The last is right beside the first.
            spot.pos = new Vector4(i == 5 ? 110.0 : 100.0 + 130.0 * Cast<Float>(i), 40.0 * Cast<Float>(i % 5), 0.0, 1.0);
            ArrayPush(spots, spot);
            ArrayInsert(turned, 0, spot);
            i += 1;
        }
        let a = CEGround.PickPosts(spots, 3);
        let b = CEGround.PickPosts(turned, 3);
        sys.Check(ArraySize(a) == 3 && ArraySize(b) == 3 && a[0] == b[0] && a[1] == b[1] && a[2] == b[2], "ground: the same posts every time");
        let all = CEGround.PickPosts(spots, 6);
        sys.Check(ArraySize(all) == 5, "ground: never two side by side");
        ArrayClear(spots);
        let none = CEGround.PickPosts(spots, 3);
        sys.Check(ArraySize(none) == 0, "ground: and none without a known place");

        let at = new Vector4(500.0, 500.0, 10.0, 1.0);
        sys.PosTo("posx_kabuki_bd", "posy_kabuki_bd", "posz_kabuki_bd", at);
        sys.SetFact("posset_kabuki_bd", 1);
        let theirs = CEGround.IsBusy(sys, at);
        sys.SetFact("lvl_kabuki_bd", 1);
        sys.Check(!theirs && CEGround.IsBusy(sys, at) && !CEGround.IsBusy(sys, at + new Vector4(CEGroundConfig.RacketGap() + 5.0, 0.0, 0.0, 0.0)), "ground: no post by one of V's rackets");
        let far = new Vector4(2000.0, 2000.0, 10.0, 1.0);
        let free = !CEGround.IsBusy(sys, far);
        sys.PosTo("holdx", "holdy", "holdz", far);
        sys.SetFact("hold_g", 1);
        sys.Check(free && CEGround.IsBusy(sys, far), "ground: nor where another fight waits");
    }

    private func TestKerb(sys: ref<CrimeEmpireSystem>) -> Void {
        let flat: array<Float> = [10.0, 10.02, 10.04, 10.06, 10.08];
        let road: array<Float> = [10.0, 10.01, 9.86, 9.85, 9.84];
        let across: array<Float> = [10.0, 9.85, 9.85, 9.86, 10.01, 10.02];
        let bench: array<Float> = [10.0, 10.5, 10.5, 10.0, 10.0];
        sys.Check(CEGround.Kerbs(flat) == 0 && CEGround.Kerbs(bench) == 0, "ground: a slope or a bench is no kerb");
        sys.Check(CEGround.Kerbs(road) == -1 && CEGround.Kerbs(across) == 0, "ground: down a kerb is the road, down and up the other side is not");
    }

    private func TestFallen(sys: ref<CrimeEmpireSystem>) -> Void {
        CEGround.Fallen(sys, "Kabuki", 0, "tyger", false);
        sys.Check(CEGround.Down(sys, "Kabuki", 0) == 1 && CEStanding.Get(sys, "tyger") == 0 && sys.GetPressure("tyger") == 0, "ground: a guard someone else kills is not V's doing");
        CEGround.Fallen(sys, "Kabuki", 0, "tyger", true);
        sys.Check(CEStanding.Get(sys, "tyger") == -CEGroundConfig.KillStanding() && sys.GetPressure("tyger") == 0, "ground: one V kills is remembered, but brings no pressure before the first racket");
        sys.SetFact("lvl_kabuki_bd", 1);
        CEGround.Fallen(sys, "Kabuki", 2, "tyger", true);
        sys.Check(CEStanding.Get(sys, "tyger") == -2 * CEGroundConfig.KillStanding() && sys.GetPressure("tyger") == CEGroundConfig.KillPressure(), "ground: after it, pressure too");
        let i = 0;
        while i < 9 {
            CEGround.Fallen(sys, "Kabuki", 1, "tyger", false);
            i += 1;
        }
        sys.Check(CEGround.Down(sys, "Kabuki", 0) == 2 && CEGround.Down(sys, "Kabuki", 1) == 5 && CEGround.Down(sys, "Kabuki", 2) == 1 && CEGround.Down(sys, "Kabuki", 3) == 0 && CEGround.Down(sys, "Glen", 0) == 0, "ground: each post counts its own");
        sys.SetFact("eday", sys.GetDay() + 1);
        sys.Check(CEGround.Down(sys, "Kabuki", 1) == 0, "ground: a day later there are new ones");
        CEGround.Fallen(sys, "Kabuki", 3, "tyger", false);
        sys.Check(CEGround.Down(sys, "Kabuki", 1) == 0 && CEGround.Down(sys, "Kabuki", 3) == 1, "ground: and the count starts over");
    }

    private func TestBetray(sys: ref<CrimeEmpireSystem>) -> Void {
        let s = sys.GetSettings();
        let alliances = s.alliances;
        let bosses = s.rivalBosses;
        s.alliances = true;
        s.rivalBosses = true;
        sys.SetFact("lvl_heywood_chop", 1);
        CEStanding.Move(sys, "tyger", CEGroundConfig.AllyKillStanding() + 5);
        CEAlliance.Sign(sys, "tyger");
        CEGround.Fallen(sys, "Kabuki", 0, "tyger", true);
        sys.Check(CEStanding.IsAlly(sys, "tyger") && CEStanding.Get(sys, "tyger") == 5 && sys.GetPressure("tyger") == 0, "ground: an ally forgives one guard, at a price");
        CEGround.Fallen(sys, "Kabuki", 0, "tyger", true);
        sys.Check(!CEStanding.IsAlly(sys, "tyger") && CEStanding.Get(sys, "tyger") == CEAllyConfig.BetrayedTo(), "ground: and not the next");
        s.alliances = alliances;
        s.rivalBosses = bosses;
    }

    private func TestOff(sys: ref<CrimeEmpireSystem>) -> Void {
        let s = sys.GetSettings();
        let on = CEGround.Posts(sys, "JapanTown");
        CEStanding.Move(sys, "tyger", CEStandingConfig.FriendlyAt());
        sys.SetFact("lvl_heywood_chop", 1);
        s.gangGuards = false;
        sys.Check(on > 0 && CEGround.Posts(sys, "JapanTown") == 0 && !CEGround.KeepsPeace(sys, "tyger", "JapanTown Westbrook "), "ground: turned off, nobody stands guard");
        sys.Check(Equals(CEGround.HolderOf(sys, "JapanTown Westbrook "), "tyger"), "ground: but the map stays as it is");
    }

    // ---- automated test ---------------------------------------------------------------------

    @if(ModuleExists("Codeware"))
    public func AutoTest(t: ref<CrimeEmpireTest>, name: String, player: ref<PlayerPuppet>) -> Bool {
        let names = ["ground.enemy.world", "ground.linger.world", "ground.friend.world", "ground.ally.world", "ground.passive.world"];
        let mode = ArrayFindFirst(names, name);
        if mode < 0 { return false; }
        this.RunGround(t, player, mode);
        return true;
    }

    // A post of the real map, clear of any fight; or null.
    @if(ModuleExists("Codeware"))
    private func TestPost(sys: ref<CrimeEmpireSystem>) -> ref<CESpot> {
        let holds = CEGround.List(sys);
        for h in holds {
            if !Equals(h.zone, "Dogtown") {
                let posts = CEGround.PickPosts(sys.SpotsIn(h.zone), CEGround.Posts(sys, h.zone));
                let i = 0;
                while i < ArraySize(posts) {
                    if !CEGround.IsBusy(sys, posts[i].pos) && CEGround.Down(sys, h.zone, i) == 0 { return posts[i]; }
                    i += 1;
                }
            }
        }
        return null;
    }

    @if(ModuleExists("Codeware"))
    private func Ids() -> array<EntityID> {
        let ids: array<EntityID>;
        for g in this.m_guards { ArrayPush(ids, g.npc); }
        return ids;
    }

    // How many of them take V this way.
    @if(ModuleExists("Codeware"))
    private func CountStance(t: ref<CrimeEmpireTest>, player: ref<PlayerPuppet>, stance: EAIAttitude) -> Int32 {
        let n = 0;
        for g in this.m_guards {
            let npc = t.Npc(g.npc);
            if t.Up(npc) && Equals(GameObject.GetAttitudeTowards(npc, player), stance) { n += 1; }
        }
        return n;
    }

    @if(ModuleExists("Codeware"))
    private func CountFighting(t: ref<CrimeEmpireTest>) -> Int32 {
        let n = 0;
        for g in this.m_guards {
            let npc = t.Npc(g.npc);
            if t.Up(npc) && NPCPuppet.IsInCombat(npc) { n += 1; }
        }
        return n;
    }

    // Every way out of the test: the settings and rackets as they were.
    @if(ModuleExists("Codeware"))
    private func EndTest(t: ref<CrimeEmpireTest>) -> Void {
        let sys = t.Empire();
        let list = sys.GetBusinesses();
        let i = 0;
        while i < ArraySize(this.m_testLevels) {
            sys.SetFact("lvl_" + list[i].id, this.m_testLevels[i]);
            i += 1;
        }
        ArrayClear(this.m_testLevels);
        sys.GetSettings().gangGuards = false;
        this.m_testNear = false;
        this.Remove(t.World());
        t.Next();
    }

    // Passive goes the whole way: V without a racket comes to a post on the map.
    // The others are put beside V, so the test does not have to earn a standing.
    @if(ModuleExists("Codeware"))
    private func RunGround(t: ref<CrimeEmpireTest>, player: ref<PlayerPuppet>, mode: Int32) -> Void {
        let sys = t.Empire();
        let world = t.World();
        let des = GameInstance.GetDynamicEntitySystem();
        let titles = ["enemy", "lingering", "friend", "ally", "passive"];
        let name = "ground, " + titles[mode] + ": ";
        let passive = mode == 4;
        if t.Phase() == 0 {
            // Right after loading there are no fast-travel points yet.
            if sys.CountSpots() == 0 && t.Time() < 90.0 { return; }
            this.Remove(world);
            this.m_skipping = false;
            sys.GetSettings().gangGuards = true;
            if passive {
                let list = sys.GetBusinesses();
                for b in list {
                    ArrayPush(this.m_testLevels, sys.GetLevel(b.id));
                    sys.SetFact("lvl_" + b.id, 0);
                }
            }
            let spot = this.TestPost(sys);
            if !passive { sys.GetSettings().gangGuards = false; }
            if !IsDefined(spot) {
                t.Expect(false, name + "no post on the map");
                this.EndTest(t);
                return;
            }
            this.m_testNear = passive;
            t.Say("INFO  gang ground by " + spot.name + " (" + spot.chain + ")");
            t.Enter(passive ? 2 : 1);
            t.MoveTo(spot.pos);
            return;
        }
        if t.Phase() == 1 {
            let why = this.Stage(sys, mode);
            if StrLen(why) > 0 {
                t.Expect(false, name + why);
                this.EndTest(t);
                return;
            }
            t.Enter(2);
            return;
        }
        let ids = this.Ids();
        let want = CEGroundConfig.StagedSize();
        if passive {
            let h = CEGround.Find(this.m_zone);
            want = IsDefined(h) ? CEGroundConfig.Size(h.strength) : 0;
        }
        if t.Phase() == 2 {
            if want == 0 || t.CountUp(ids) < want {
                if t.Time() > 40.0 {
                    t.Expect(false, name + IntToString(t.CountUp(ids)) + " of " + IntToString(want) + " appeared");
                    this.EndTest(t);
                }
                return;
            }
            this.m_testShot = false;
            t.Enter(3);
            return;
        }
        if t.Phase() == 3 {
            // Someone who has only just spawned has no position yet.
            if t.Time() < 2.0 || (t.Nearest(ids, this.m_center) > 200.0 && t.Time() < 10.0) { return; }
            t.Expect(ArraySize(ids) == want && t.CountUp(ids) == want, name + IntToString(want) + " of them appeared");
            t.Expect(t.Grounded(ids), name + "they are on the ground");
            if mode != 0 { t.Expect(t.Nearest(ids, this.m_center) < 6.0, name + "they are at their post"); }
            this.m_testStanding = CEStanding.Get(sys, this.m_gang);
            t.Enter(4);
            t.Face(ids);
            t.Shot("ground" + IntToString(mode));
            return;
        }
        if t.Phase() == 4 {
            if mode == 3 {
                // Someone comes for V, right past the post.
                let records = CEWorldConfig.GangRecords(Equals(this.m_gang, "animals") ? "tyger" : "animals");
                this.m_testFoe = world.Spawn(records[1], world.SnapCenter(GameInstance.GetNavigationSystem(player.GetGame()), this.m_center), player.GetWorldPosition(), n"CrimeEmpire.Enemy");
            } else if mode != 0 {
                t.Enter(5);
                t.MoveTo(this.m_center);
                return;
            }
            t.Enter(5);
            return;
        }
        if t.Phase() == 5 {
            // From the fast-travel point its terminal is in the way; from among them the ground they stand on shows.
            if !this.m_testShot && mode != 0 && mode != 3 && t.Time() > 6.0 {
                this.m_testShot = true;
                t.Face(ids);
                t.Shot("ground" + IntToString(mode) + "post");
            }
            let hostile = this.CountStance(t, player, EAIAttitude.AIA_Hostile);
            if mode == 0 {
                let on = this.CountFighting(t);
                if (hostile < t.CountUp(ids) || on == 0) && t.Time() < 25.0 { return; }
                t.Expect(hostile == t.CountUp(ids) && on > 0, name + IntToString(hostile) + " hostile, " + IntToString(on) + " fighting");
                t.KillDownTo(ids, 0);
            } else if mode == 1 {
                if !this.m_warned && t.Time() < 15.0 { return; }
                t.Expect(this.m_warned && hostile == 0, name + "a warning first");
                t.Enter(6);
                return;
            } else if mode == 3 {
                let foe = t.Npc(this.m_testFoe);
                if IsDefined(foe) && NotEquals(GameObject.GetAttitudeTowards(foe, player), EAIAttitude.AIA_Hostile) { CEWorldUtil.MakeHostile(foe, player, true); }
                let on = this.CountFighting(t);
                if on == 0 && t.Time() < 30.0 { return; }
                t.Expect(on > 0, name + IntToString(on) + " join in when someone comes for V");
                t.Expect(this.CountStance(t, player, EAIAttitude.AIA_Friendly) == t.CountUp(ids), name + "all of them friendly to V");
                world.Despawn(this.m_testFoe);
            } else {
                // Long past any warning, right in the middle of them.
                if t.Time() < 20.0 { return; }
                let calm = this.CountStance(t, player, mode == 2 ? EAIAttitude.AIA_Friendly : EAIAttitude.AIA_Neutral);
                t.Expect(calm == want, name + IntToString(calm) + " of " + IntToString(want) + (mode == 2 ? " friendly" : " neutral") + " after 20 s among them");
                t.Expect(!this.m_warned && !this.m_provoked, name + "and nobody told V to leave");
            }
            t.Enter(7);
            return;
        }
        if t.Phase() == 6 {
            let hostile = this.CountStance(t, player, EAIAttitude.AIA_Hostile);
            if hostile == 0 && t.Time() < 30.0 { return; }
            t.Expect(hostile > 0 && t.Time() > CEGroundConfig.GraceSeconds() - 8.0, name + "then they turn on V, " + IntToString(RoundF(t.Time())) + " s later");
            t.Enter(7);
            return;
        }
        if t.Phase() == 7 {
            // Long enough for the world to have counted the fallen.
            if t.Time() < 2.5 { return; }
            t.Expect(CEStanding.Get(sys, this.m_gang) == this.m_testStanding, name + "nothing held against V");
            sys.GetSettings().gangGuards = false;
            this.Remove(world);
            t.Enter(8);
            return;
        }
        let left = 0;
        let tagged = des.GetTaggedIDs(n"CrimeEmpire.Ground");
        for id in tagged { if des.IsSpawned(id) { left += 1; } }
        if left > 0 && t.Time() < 8.0 { return; }
        t.Expect(left == 0, name + "sent away, " + IntToString(left) + " are left");
        this.EndTest(t);
    }
}
