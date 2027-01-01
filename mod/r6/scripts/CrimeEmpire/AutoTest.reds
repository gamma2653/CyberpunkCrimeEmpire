// Crime Empire: the automated in-game test. Off unless modules/autotest.lua finds
// autotest.json beside it, which only the "Crime Empire Test" MO2 profile has
// (see tools/autotest.ps1). It plays through each kind of fight by itself on a
// throwaway save: V is moved around, cannot be hurt, and nothing can be saved.
//
// Tick() returns lines for the Lua side: "PASS  ...", "FAIL  ...", "INFO  ...",
// "SHOT <name>" (hold still for a screenshot), "ABORT ..." and "DONE".

module CrimeEmpire

@if(ModuleExists("Codeware"))
public class CrimeEmpireTest extends ScriptableSystem {
    private let m_ready: Bool;
    private let m_tests: array<String>;
    private let m_index: Int32;
    private let m_phase: Int32;
    private let m_time: Float;        // seconds in this phase
    private let m_wait: Float;        // hold everything this long
    private let m_total: Float;
    private let m_out: array<String>;
    private let m_goal: Vector4;      // where V is being put
    private let m_moving: Bool;
    private let m_expected: Int32;
    private let m_fallenA: Int32;
    private let m_fallenB: Int32;
    private let m_racket: String;
    private let m_carShown: String;
    private let m_carLeft: array<EntityID>;
    private let m_settle: Float;            // when someone was first found off the ground
    private let m_note: Float;        // when to log the next observation
    private let m_brief: array<EntityID>;
    private let m_computers: array<wref<ComputerInkGameController>>;   // screens in the world
    private let m_browsers: array<wref<BrowserGameController>>;
    private let m_popups: wref<PopupsManager>;
    private let m_subject: EntityID;  // who V faces in the next picture
    private let m_shot: String;       // a picture still to take

    public func Empire() -> ref<CrimeEmpireSystem> { return CrimeEmpireSystem.GetInstance(this.GetGameInstance()); }
    public func World() -> ref<CrimeEmpireWorld> {
        return GameInstance.GetScriptableSystemsContainer(this.GetGameInstance()).Get(n"CrimeEmpire.CrimeEmpireWorld") as CrimeEmpireWorld;
    }

    public func AddComputer(screen: ref<ComputerInkGameController>) -> Void { ArrayPush(this.m_computers, screen); }
    public func AddBrowser(browser: ref<BrowserGameController>) -> Void { ArrayPush(this.m_browsers, browser); }
    public func Browser(owner: ref<Entity>) -> ref<BrowserGameController> {
        let found: ref<BrowserGameController>;
        for one in this.m_browsers {
            let browser: ref<BrowserGameController> = one;
            if IsDefined(browser) && IsDefined(owner) && browser.GetOwnerEntity() == owner { found = browser; }
        }
        return found;
    }

    // The computer screen nearest to V, if any is this near, but for these.
    public func Computer(range: Float, but: array<EntityID>) -> ref<ComputerInkGameController> {
        let here = GetPlayer(this.GetGameInstance()).GetWorldPosition();
        let best: ref<ComputerInkGameController>;
        for one in this.m_computers {
            let screen: ref<ComputerInkGameController> = one;
            if IsDefined(screen) && IsDefined(screen.GetOwnerEntity()) && !ArrayContains(but, screen.GetOwnerEntity().GetEntityID()) {
                let far = Vector4.Distance(screen.GetOwnerEntity().GetWorldPosition(), here);
                if far < range {
                    range = far;
                    best = screen;
                }
            }
        }
        return best;
    }

    // The game's own popups (tutorials, codex, what's new) pause the game and wait
    // for a key. A save further into the story has plenty of them.
    public func SetPopups(manager: ref<PopupsManager>) -> Void { this.m_popups = manager; }
    public func IsRunning() -> Bool { return ArraySize(this.m_tests) > 0; }
    private func ClosePopups() -> Void {
        let manager: ref<PopupsManager> = this.m_popups;
        if !IsDefined(manager) { return; }
        let closed = manager.CrimeEmpireClosePopups();
        if StrLen(closed) > 0 { this.Say("INFO  closed a popup: " + closed); }
    }

    public func Phase() -> Int32 { return this.m_phase; }
    public func Time() -> Float { return this.m_time; }       // seconds in this phase
    public func Racket() -> String { return this.m_racket; }  // the one the tests play at

    // tests: full names from CrimeEmpireSystem.Tests(), separated by commas.
    // Picking them by feature or tag is up to tools/autotest.ps1.
    public func Start(tests: String) -> Void {
        this.m_tests = StrSplit(tests, ",");
        this.m_index = 0;
        this.m_racket = "kabuki_bd";
        this.Enter(0);
        // Before anything else: nothing done from here on may reach a save.
        SaveLocksManager.RequestSaveLockAdd(this.GetGameInstance(), n"CrimeEmpireTest");
    }

    // One step of a feature's own scenario. False when no feature knows it.
    private func RunFeatureTest(test: String, player: ref<PlayerPuppet>) -> Bool {
        let empire = this.Empire();
        let features = empire.Features();
        for f in features {
            if f.AutoTest(this, test, player) { return true; }
        }
        return false;
    }

    public func Tick(dt: Float) -> array<String> {
        ArrayClear(this.m_out);
        this.Step(dt);
        return this.m_out;
    }

    private func Step(dt: Float) -> Void {
        let game = this.GetGameInstance();
        let player = GetPlayer(game);
        if !IsDefined(player) || !IsDefined(this.Empire()) || !IsDefined(this.World()) { return; }
        this.m_total += dt;
        // Above 1, the game has V in a scene: a conversation, or a place that is part of one.
        let tier = PlayerPuppet.GetSceneTier(player);
        if tier != this.m_tier {
            let at = player.GetWorldPosition();
            this.Say("INFO  scene tier " + IntToString(this.m_tier) + " to " + IntToString(tier) + " at " + IntToString(RoundF(at.X)) + ", " + IntToString(RoundF(at.Y)) + ", " + IntToString(RoundF(at.Z)));
            this.m_tier = tier;
        }
        this.ClosePopups();
        if !this.m_ready {
            let s = this.Empire().GetSettings();
            s.storyTies = false;   // what the test save's V did would move the standings,
            s.fixerMode = CEFixerMode.Off;   // and write to V in the middle of a test
            s.relicMode = CERelicMode.Off;
            s.crewErrands = false;
            s.friendsOfV = false;
            s.lifepathStart = false;
            let locks: array<gameSaveLock>;
            if !GameInstance.IsSavingLocked(game, locks) {
                if this.m_total > 5.0 { this.Say("ABORT saving could not be blocked"); }
                return;
            }
            // Give the world and the other mods time to settle.
            if this.m_total < 20.0 { return; }
            // The loading screen waits for a key while the world already runs behind it.
            let fixers = this.Empire().FindFeature(11) as CEFixersFeature;
            if !fixers.HasPhone() {
                if this.m_total > 150.0 { this.Say("ABORT the loading screen never went away"); }
                return;
            }
            GameInstance.GetGodModeSystem(game).AddGodMode(player.GetEntityID(), gameGodModeType.Invulnerable, n"CrimeEmpireTest");
            this.Empire().GetSettings().ignoreStreetCred = true;
            this.Empire().GetSettings().markOwnPeople = true;      // the tests look for the outline
            // Nobody extra in the other tests; Ground.reds turns it on for its own.
            this.Empire().GetSettings().gangGuards = false;
            this.Say("INFO  saving is blocked, V cannot be hurt");
            this.m_ready = true;
        }
        if this.m_wait > 0.0 {
            this.m_wait -= dt;
            this.Aim();
            if this.m_wait < 1.5 && StrLen(this.m_shot) > 0 {
                this.Say("SHOT " + this.m_shot);
                this.m_shot = "";
            }
            if this.m_wait <= 0.0 {
                let nobody: EntityID;
                this.m_subject = nobody;
            }
            return;
        }
        this.m_time += dt;
        if this.m_moving && !this.Arrive(player) { return; }
        if this.m_index >= ArraySize(this.m_tests) {
            this.Say("DONE");
            this.m_wait = 1000.0;
            return;
        }
        let test = this.m_tests[this.m_index];
        // Once: a test may stay in its first phase for a while.
        if this.m_said <= this.m_index {
            this.m_said = this.m_index + 1;
            this.Say("INFO  test: " + test);
        }
        if StrEndsWith(test, ".rules") {
            this.RunRules(test);
            return;
        }
        if Equals(test, "core.despawn.world") { this.RunDespawn(player); }
        else if Equals(test, "rackets.guards.world") { this.RunGuards(player); }
        else if Equals(test, "ground.spared.world") {
            // Beside Night City Remembers: an attack by a gang it has wiped out, with its culling
            // on. It would delete every one of them as they appear; they all come all the same.
            if this.m_phase == 0 {
                let tier = CERemembers.TestBleed(this.Empire(), "tyger", true);
                this.Say("INFO  spared: " + (tier < 0 ? "Night City Remembers is not installed, an attack as ever" : "Night City Remembers has the Tyger Claws at " + IntToString(tier) + " of 7, and culls"));
            }
            this.RunAttack(player, 1);
        }
        else if Equals(test, "rackets.spots.world") { this.RunSpots(); }
        else if Equals(test, "rackets.pins.world") { this.RunPins(); }
        else if Equals(test, "takeover.attack1.world") { this.RunAttack(player, 1); }
        else if Equals(test, "takeover.attack2.world") { this.RunAttack(player, 2); }
        else if Equals(test, "takeover.attack3.world") { this.RunAttack(player, 3); }
        else if Equals(test, "takeover.calloff.world") { this.RunCallOff(); }
        else if Equals(test, "takeover.standdown.world") { this.RunStandDown(player); }
        else if Equals(test, "jobs.stash.world") { this.RunJobTest(player, 0); }
        else if Equals(test, "jobs.shipment.world") { this.RunJobTest(player, 1); }
        else if Equals(test, "jobs.witness.world") { this.RunJobTest(player, 2); }
        else if Equals(test, "jobs.car.world") { this.RunJobTest(player, 3); }
        else if Equals(test, "war.street.world") { this.RunWarTest(player); }
        else if !this.RunFeatureTest(test, player) {
            this.Expect(false, "unknown test " + test);
            this.Next();
        }
    }

    // ---- helpers -----------------------------------------------------------

    public func Say(line: String) -> Void { ArrayPush(this.m_out, line); }
    public func Expect(ok: Bool, label: String) -> Void { this.Say((ok ? "PASS  " : "FAIL  ") + label); }

    private let m_said: Int32;   // tests announced
    private let m_tier: Int32;

    public func Enter(phase: Int32) -> Void {
        this.m_phase = phase;
        this.m_time = 0.0;
    }

    public func Next() -> Void {
        this.World().Abort();
        CERemembers.TestBleed(this.Empire(), "tyger", false);
        this.m_moving = false;
        // Back to the gang: V's rackets keep their posts away, and later tests need those.
        if !Equals(this.m_racket, "kabuki_bd") { this.Empire().SetFact("lvl_" + this.m_racket, 0); }
        this.m_racket = "kabuki_bd";
        this.m_settle = 0.0;
        this.m_index += 1;
        this.Enter(0);
        this.m_wait = 3.0;   // the world looks every 2 seconds
    }

    // Whoever of these is nearest is in the next picture.
    public func Face(ids: array<EntityID>) -> Void {
        let here = GetPlayer(this.GetGameInstance()).GetWorldPosition();
        let best = 9999.0;
        for id in ids {
            let npc = this.Npc(id);
            if this.Up(npc) && Vector4.Distance(npc.GetWorldPosition(), here) < best {
                best = Vector4.Distance(npc.GetWorldPosition(), here);
                this.m_subject = id;
            }
        }
        if best < 9999.0 { this.Say("INFO  facing someone " + IntToString(RoundF(best)) + " m away"); }
    }

    // Keeps V turned to them, since they move.
    private func Aim() -> Void {
        let npc = EntityID.IsDefined(this.m_subject) ? this.World().Body(this.m_subject) : null;
        if !IsDefined(npc) { return; }
        let game = this.GetGameInstance();
        let player = GetPlayer(game);
        let here = player.GetWorldPosition();
        GameInstance.GetTeleportationFacility(game).Teleport(player, here, Vector4.ToRotation(npc.GetWorldPosition() - here));
    }

    // A picture of the attackers' first car as it comes up, once.
    private func WatchCar(name: String) -> Void {
        let id = this.World().TestCar();
        if !EntityID.IsDefined(id) { return; }
        let car = this.World().Body(id);
        if !IsDefined(car) || Vector4.Distance(car.GetWorldPosition(), GetPlayer(this.GetGameInstance()).GetWorldPosition()) > 80.0 { return; }
        let shot = name + (Vector4.Distance(car.GetWorldPosition(), GetPlayer(this.GetGameInstance()).GetWorldPosition()) < 35.0 ? "-near" : "-far");  // the car, and then who gets out
        if Equals(this.m_carShown, shot) { return; }
        this.m_carShown = shot;
        this.m_subject = id;
        this.Shot(shot);
    }

    // Half a second to turn, then the picture, then time for the script to take it.
    public func Shot(name: String) -> Void {
        this.m_shot = name;
        this.m_wait = 2.0;
    }

    // The same without anyone to turn to.
    public func ShotNow(name: String) -> Void {
        this.m_shot = name;
        this.m_wait = 1.4;
    }

    public func MoveTo(pos: Vector4) -> Void {
        this.m_goal = pos;
        this.m_moving = true;
        this.m_time = 0.0;
        this.Put();
    }

    private func Put() -> Void {
        let turn: EulerAngles;
        let game = this.GetGameInstance();
        GameInstance.GetTeleportationFacility(game).Teleport(GetPlayer(game), this.m_goal, turn);
    }

    // The ground may not be there yet: keep V at the spot until it is.
    private func Arrive(player: ref<PlayerPuppet>) -> Bool {
        let nav = GameInstance.GetNavigationSystem(this.GetGameInstance());
        if nav.IsNavmeshStreamedInLocation(this.m_goal, 20.0) && this.m_time > 3.0 {
            let ground = nav.GetNearestNavmeshPointBelowOnlyHumanNavmesh(this.m_goal + new Vector4(0.0, 0.0, 1.0, 0.0), 2.0, 5);
            if !Vector4.IsZero(ground) { this.m_goal = ground; }
            this.Put();
            this.m_moving = false;
            this.m_time = 0.0;
            return true;
        }
        if this.m_time > 60.0 {
            this.Expect(false, "the ground at the test spot never loaded");
            this.Next();
            return false;
        }
        this.Put();
        return false;
    }

    public func Npc(id: EntityID) -> ref<NPCPuppet> {
        if !EntityID.IsDefined(id) { return null; }
        return this.World().Body(id) as NPCPuppet;
    }

    public func Up(npc: ref<NPCPuppet>) -> Bool { return IsDefined(npc) && !npc.IsDead() && !ScriptedPuppet.IsDefeated(npc); }

    public func CountUp(ids: array<EntityID>) -> Int32 {
        let n = 0;
        for id in ids { if this.Up(this.Npc(id)) { n += 1; } }
        return n;
    }

    // Kills all but this many.
    // Nobody gets the credit: as V's kills they cost V humanity in Wannabe Edgerunner
    // and set off True Cyberpsychosis, which then plays its episodes over the tests.
    // The mod itself only looks at who is down, not at who did it.
    public func KillDownTo(ids: array<EntityID>, keep: Int32) -> Void {
        let up = this.CountUp(ids);
        for id in ids {
            let npc = this.Npc(id);
            if this.Up(npc) && up > keep {
                npc.Kill(null, false, false);
                up -= 1;
            }
        }
    }

    public func Tagged(ids: array<EntityID>) -> Int32 {
        let world = this.World();
        let n = 0;
        for id in ids { if world.TestIsTagged(id) && this.Up(this.Npc(id)) { n += 1; } }
        return n;
    }

    // Nobody floating or sunk: feet within a metre of the walkable ground.
    // Someone stepping out of a car or off a kerb is given eight seconds.
    public func Settling(ids: array<EntityID>) -> Bool {
        if this.Grounded(ids) { return false; }
        if this.m_settle == 0.0 { this.m_settle = this.m_time; }
        return this.m_time - this.m_settle < 8.0;
    }

    public func Grounded(ids: array<EntityID>) -> Bool {
        let nav = GameInstance.GetNavigationSystem(this.GetGameInstance());
        let ok = true;
        for id in ids {
            let npc = this.Npc(id);
            if this.Up(npc) {
                let pos = npc.GetWorldPosition();
                let ground = nav.GetNearestNavmeshPointBelowOnlyHumanNavmesh(pos + new Vector4(0.0, 0.0, 1.0, 0.0), 1.5, 8);
                if Vector4.IsZero(ground) || AbsF(ground.Z - pos.Z) > 1.0 {
                    ok = false;
                    if this.m_settle == 0.0 || this.m_time - this.m_settle >= 8.0 { this.Say("INFO  off the ground at " + this.Where(pos)); }
                }
            }
        }
        return ok;
    }

    private func Where(pos: Vector4) -> String {
        return "(" + FloatToString(pos.X) + ", " + FloatToString(pos.Y) + ", " + FloatToString(pos.Z) + ")";
    }

    public func Nearest(ids: array<EntityID>, to: Vector4) -> Float {
        let best = 9999.0;
        for id in ids {
            let npc = this.Npc(id);
            if this.Up(npc) { best = MinF(best, Vector4.Distance(npc.GetWorldPosition(), to)); }
        }
        return best;
    }

    // ---- the tests -----------------------------------------------------------

    // Over in one go, so the next one can follow at once.
    private func RunRules(name: String) -> Void {
        let lines = this.Empire().SelfTestOf(name);
        for line in lines {
            if StrBeginsWith(line, "PASS") || StrBeginsWith(line, "FAIL") { this.Say(line); }
        }
        this.m_index += 1;
        this.Enter(0);
    }

    // Sends for people and thinks better of it in the same tick, which used to
    // crash the game (see Despawn in World.reds). One more stays, as a check.
    private func RunDespawn(player: ref<PlayerPuppet>) -> Void {
        let world = this.World();
        let des = GameInstance.GetDynamicEntitySystem();
        if this.m_phase == 0 {
            let records = CEWorldConfig.GuardRecords();
            let here = player.GetWorldPosition();
            ArrayClear(this.m_brief);
            let n = 0;
            while n < 5 {
                ArrayPush(this.m_brief, world.Spawn(records[0], here, here + new Vector4(1.0, 0.0, 0.0, 0.0), n"CrimeEmpire.Enemy"));
                if n < 4 { world.Despawn(this.m_brief[n]); }
                n += 1;
            }
            this.Expect(world.IsComing(this.m_brief[0]) && world.IsComing(this.m_brief[4]), "despawn: just asked for counts as on the way");
            this.Enter(1);
            return;
        }
        if this.m_time < 12.0 { return; }
        let left = 0;
        let i = 0;
        while i < 4 {
            if des.IsSpawned(this.m_brief[i]) { left += 1; }
            i += 1;
        }
        this.Expect(left == 0, "despawn: called back in the same tick, " + IntToString(left) + " of 4 are left");
        this.Expect(des.IsSpawned(this.m_brief[4]), "despawn: the one who was not is there");
        this.Next();
    }

    private func RunSpots() -> Void {
        let empire = this.Empire();
        let placed = 0;
        let real = 0;
        let businesses = empire.GetBusinesses();
        for b in businesses {
            if empire.HasLocation(b.id) {
                placed += 1;
                if empire.IsRealPlace(b.id) { real += 1; }
                this.Say("INFO  spot " + b.id + " " + this.Where(empire.GetLocation(b.id)) + (empire.IsRealPlace(b.id) ? " real place" : " by " + empire.SpotName(b.id)));
            }
        }
        this.Expect(placed > 0, IntToString(placed) + " of " + IntToString(ArraySize(businesses)) + " rackets have a spot, " + IntToString(real) + " at a real place");
        this.Next();
    }

    // The game itself holds a pin for every racket with a place, and the map's row changes which.
    private func RunPins() -> Void {
        let empire = this.Empire();
        let world = this.World();
        empire.TestOwn(this.m_racket);
        let placed = 0;
        let businesses = empire.GetBusinesses();
        for b in businesses { if empire.HasLocation(b.id) { placed += 1; } }
        empire.SetFact("pin_filter", 0);
        world.RefreshPins();
        let mine = world.TestPinsLike(1);
        let theirs = world.TestPinsLike(2);
        this.Expect(mine >= 1 && mine + theirs + world.TestPinsLike(0) >= placed, "pins: the game holds " + IntToString(mine) + " of V's and " + IntToString(theirs) + " of the gangs', for " + IntToString(placed) + " rackets with a place");
        this.Expect(world.TestPinned(empire.PlaceName(this.m_racket)), "pins: V's own under its name");
        CEPins.NextFilter(empire);
        world.RefreshPins();
        this.Expect(world.TestPinsLike(1) == mine && world.TestPinsLike(2) == 0, "pins: the map's row leaves only V's");
        empire.SetFact("pin_filter", 3);
        world.RefreshPins();
        this.Expect(world.TestPinsLike(1) == 0 && world.TestPinsLike(2) == 0, "pins: or none");
        empire.SetFact("pin_filter", 0);
        world.RefreshPins();
        this.Expect(world.TestPinsLike(1) == mine && world.TestPinsLike(2) == theirs, "pins: and all of them again");
        this.Next();
    }

    private func RunGuards(player: ref<PlayerPuppet>) -> Void {
        let empire = this.Empire();
        if this.m_phase == 0 {
            empire.TestOwn(this.m_racket);
            this.Enter(1);
            this.MoveTo(empire.GetLocation(this.m_racket));
            return;
        }
        let guards = this.World().TestStanding();
        let want = empire.StreetGuards(this.m_racket);
        if this.CountUp(guards) < want {
            if this.m_time > 40.0 {
                this.Expect(false, "guards: " + IntToString(this.CountUp(guards)) + " of " + IntToString(want) + " turned up");
                this.Next();
            }
            return;
        }
        if this.m_phase == 1 { this.Enter(2); }
        if this.m_time < 6.0 { return; }
        if this.m_phase == 2 {
            this.Enter(3);
            this.m_time = 6.0;
            this.Face(guards);
            this.Shot("guards");
            return;
        }
        if this.m_phase == 3 {
            // The enemies' red on someone calm, to tell colour from combat.
            this.Enter(4);
            this.m_time = 6.0;
            this.World().TestOutline(guards[0], false, false);
            this.World().TestOutline(guards[0], true, true);
            this.Face(guards);
            this.Shot("guardred");
            return;
        }
        this.World().TestOutline(guards[0], true, false);
        this.Expect(true, "guards: " + IntToString(want) + " of " + IntToString(want) + " turned up");
        this.Expect(this.Grounded(guards), "guards stand on the ground");
        this.Expect(this.Nearest(guards, empire.GetLocation(this.m_racket)) < 10.0, "guards are at the racket");
        let friendly = true;
        for id in guards {
            let npc = this.Npc(id);
            if this.Up(npc) && NotEquals(GameObject.GetAttitudeTowards(npc, player), EAIAttitude.AIA_Friendly) { friendly = false; }
        }
        this.Expect(friendly, "guards are friendly to V");
        this.Expect(this.Tagged(guards) == want, "guards have markers");
        this.Next();
    }

    private func RunAttack(player: ref<PlayerPuppet>, force: Int32) -> Void {
        let empire = this.Empire();
        let world = this.World();
        let name = "attack level " + IntToString(force) + ": ";
        // The den is indoors; the other place is by the road.
        this.m_racket = force == 1 ? "kabuki_bd" : "waterfront_skim";
        if this.m_phase == 0 {
            empire.TestOwn(this.m_racket);
            this.Enter(1);
            this.MoveTo(empire.GetLocation(this.m_racket));
            return;
        }
        if this.m_phase == 1 {
            let why = empire.DebugAttack(this.m_racket, force);
            this.m_expected = empire.AttackerCount(this.m_racket);
            if StrLen(why) > 0 {
                this.Expect(false, name + why);
                this.Next();
                return;
            }
            this.Enter(2);
            return;
        }
        let foes = world.TestEnemies();
        if this.m_phase == 2 {
            // Not before the new fight is on: the last one's count stands until then.
            if world.TestKind() != 1 || world.TestSeen() < this.m_expected {
                this.WatchCar("drive" + IntToString(force));
                if this.m_time > 90.0 {
                    this.Expect(false, name + IntToString(world.TestSeen()) + " of " + IntToString(this.m_expected) + " attackers appeared");
                    this.Next();
                }
                return;
            }
            if this.Settling(foes) { return; }
            this.Expect(world.TestSeen() == this.m_expected, name + IntToString(this.m_expected) + " attackers appeared");
            // The first is indoors in Kabuki, above a road nobody can always walk up
            // from: there some rightly come on foot.
            if force == 1 { this.Say("INFO  " + name + IntToString(world.TestByCar()) + " of them by car"); }
            else { this.Expect(world.TestByCar() > 0, name + IntToString(world.TestByCar()) + " of them by car"); }
            this.Expect(this.Grounded(foes), name + "they are on the ground");
            this.Enter(3);
            this.Face(foes);
            this.Shot("attack" + IntToString(force));
            return;
        }
        if this.m_phase == 3 {
            // Do they come for V?
            let close = this.Nearest(foes, player.GetWorldPosition());
            if close > 12.0 && this.m_time < 60.0 { return; }
            this.Expect(close <= 12.0 || this.CountUp(foes) == 0, name + "they close in (nearest " + IntToString(RoundF(close)) + " m)");
            this.KillDownTo(foes, 2);
            this.Enter(4);
            return;
        }
        if this.m_phase == 4 {
            if this.m_time < 6.0 { return; }
            let up = this.CountUp(foes);
            this.Expect(up <= 2 && this.Tagged(foes) == up, name + "the last " + IntToString(up) + " are marked");
            this.Enter(5);
            this.Face(foes);
            this.Shot("last" + IntToString(force));
            return;
        }
        if this.m_phase == 5 {
            this.KillDownTo(foes, 0);
            this.Enter(6);
            return;
        }
        if empire.IsUnderSiege(this.m_racket) && this.m_time < 15.0 { return; }
        this.Expect(!empire.IsUnderSiege(this.m_racket) && empire.IsOwned(this.m_racket), name + "won, and the racket is still V's");
        this.Next();
    }

    // Called off with the attackers still on the road: nobody arrives after all.
    // Called off with the attackers out of their cars and at V: they leave V alone.
    private func RunStandDown(player: ref<PlayerPuppet>) -> Void {
        let empire = this.Empire();
        let world = this.World();
        this.m_racket = "waterfront_skim";
        if this.m_phase == 0 {
            empire.TestOwn(this.m_racket);
            this.Enter(1);
            this.MoveTo(empire.GetLocation(this.m_racket));
            return;
        }
        if this.m_phase == 1 {
            let why = empire.DebugAttack(this.m_racket, 2);
            this.m_expected = empire.AttackerCount(this.m_racket);
            if StrLen(why) > 0 {
                this.Expect(false, "stand down: " + why);
                this.Next();
                return;
            }
            this.Enter(2);
            return;
        }
        if this.m_phase == 2 {
            let here = world.TestKind() == 1 && world.TestSeen() >= this.m_expected;
            if !(here && player.IsInCombat()) && this.m_time < 90.0 && !(here && world.TestByCar() == 0) { return; }
            // On its own this test may be somewhere without a road; after rackets.spots.world it is by one.
            if here && world.TestByCar() == 0 {
                this.Say("INFO  stand down: no road here, nobody came by car");
                this.Next();
                return;
            }
            this.Expect(here && player.IsInCombat(), "stand down: " + IntToString(world.TestByCar()) + " came by car, and fight V");
            this.Enter(3);
            return;
        }
        if this.m_phase == 3 {
            // Into the fight a little, so that all of them know V.
            if this.m_time < 5.0 { return; }
            world.Abort();
            this.Enter(4);
            return;
        }
        if player.IsInCombat() && this.m_time < 25.0 { return; }
        this.Expect(!player.IsInCombat(), "stand down: called off, V is out of the fight after " + IntToString(RoundF(this.m_time)) + " s" + (player.IsInCombat() ? "; " + CECalls.Feature(empire).TestWhyNot(empire) : ""));
        this.Next();
    }

    private func RunCallOff() -> Void {
        let empire = this.Empire();
        let world = this.World();
        this.m_racket = "waterfront_skim";
        if this.m_phase == 0 {
            empire.TestOwn(this.m_racket);
            this.Enter(1);
            this.MoveTo(empire.GetLocation(this.m_racket));
            return;
        }
        if this.m_phase == 1 {
            let why = empire.DebugAttack(this.m_racket, 3);
            if StrLen(why) > 0 {
                this.Expect(false, "called off: " + why);
                this.Next();
                return;
            }
            this.Enter(2);
            return;
        }
        if this.m_phase == 2 {
            let id = world.TestCar();
            if !EntityID.IsDefined(id) {
                if this.m_time > 60.0 {
                    this.Expect(false, "called off: no car set out");
                    this.Next();
                }
                return;
            }
            this.m_carLeft = world.TestRiders();
            this.Expect(ArraySize(this.m_carLeft) > 1, "called off: a car with " + IntToString(ArraySize(this.m_carLeft) - 1) + " in it is on its way");
            world.Abort();
            this.Enter(3);
            return;
        }
        // Long enough for a second car, asked for by then, to turn up too.
        let still = 0;
        let near = 9999.0;
        for id in this.m_carLeft {
            let one = world.Body(id);
            if IsDefined(one) { near = MinF(near, Vector4.Distance(one.GetWorldPosition(), GetPlayer(this.GetGameInstance()).GetWorldPosition())); }
        }
        if this.m_time >= this.m_note {
            this.m_note = this.m_time + 4.0;
            this.Say("INFO  called off: " + IntToString(RoundF(this.m_time)) + " s on, the nearest is " + (near < 9999.0 ? IntToString(RoundF(near)) + " m away" : "gone"));
        }
        if this.m_phase == 3 {
            // It comes past V first if that is the way the road goes.
            if this.m_time < 14.0 || (near < 70.0 && this.m_time < 60.0) { return; }
            // Traffic may hold it up; what counts is that they leave V be.
            this.Say("INFO  called off: the car " + (near >= 70.0 ? "drove off" : "is held up " + IntToString(RoundF(near)) + " m away"));
            let out = 0;
            for id in this.m_carLeft {
                let npc = this.Npc(id);
                if this.Up(npc) && !VehicleComponent.IsMountedToVehicle(this.GetGameInstance(), npc) { out += 1; }
            }
            this.Expect(out == 0, "called off: nobody gets out");
            // The game removes nobody V could see, so V goes elsewhere.
            this.Enter(4);
            this.m_note = 0.0;
            this.MoveTo(empire.GetLocation("kabuki_bd"));
            return;
        }
        for id in this.m_carLeft { if world.IsIn(id) { still += 1; } }
        if still > 0 && this.m_time < 45.0 { return; }
        this.Expect(still == 0, "called off: the car and its people are gone (" + IntToString(still) + " left)");
        let more = world.TestRiders();
        this.Expect(ArraySize(more) == 0 && world.Riding() == 0, "called off: nobody else is coming");
        this.Next();
    }

    private func RunJobTest(player: ref<PlayerPuppet>, kind: Int32) -> Void {
        let empire = this.Empire();
        let world = this.World();
        let des = GameInstance.GetDynamicEntitySystem();
        let titles = ["stash hit", "shipment", "witness", "car"];
        let name = "job, " + titles[Clamp(kind, 0, 3)] + ": ";
        if this.m_phase == 0 {
            let why = empire.TestJob(kind);
            if StrLen(why) > 0 {
                this.Expect(false, name + why);
                this.Next();
                return;
            }
            this.Enter(1);
            this.MoveTo(empire.GetFightLocation("job"));
            return;
        }
        let foes = world.TestEnemies();
        if this.m_phase == 1 {
            if kind == 2 && !empire.HasMyJob() {
                // V landed beside the witness and it was over before we looked.
                this.Expect(true, name + "finished and paid while V stood by the witness");
                this.Next();
                return;
            }
            let there = world.TestKind() == 8;
            if there && kind == 0 { there = world.TestSeen() > 0; }
            if there && kind == 2 { there = IsDefined(this.Npc(world.TestWitness())); }
            if there && (kind == 1 || kind == 3) { there = IsDefined(des.GetEntity(world.TestRide())); }
            // The witness only takes V eight seconds: look sooner.
            if !there || this.m_time < (kind == 2 ? 3.0 : 8.0) {
                if this.m_time > 45.0 {
                    this.Expect(false, name + "nothing was staged at " + this.Where(empire.GetFightLocation("job")));
                    this.Next();
                }
                return;
            }
            this.Expect(true, name + "staged, " + IntToString(world.TestSeen()) + " guards");
            this.Expect(this.Grounded(foes), name + "guards are on the ground");
            if kind == 1 || kind == 3 {
                let car = des.GetEntity(world.TestRide()) as VehicleObject;
                let up = car.GetWorldUp();
                this.Expect(!car.IsDestroyed() && up.Z > 0.9, name + "the vehicle is upright and whole at " + this.Where(car.GetWorldPosition()));
            }
            this.Enter(2);
            if kind == 2 {
                let witness: array<EntityID>;
                ArrayPush(witness, world.TestWitness());
                this.Face(witness);
            }
            this.Shot("job" + IntToString(kind));
            return;
        }
        if this.m_phase == 2 {
            this.KillDownTo(foes, 0);
            if kind == 2 {
                let witness = this.Npc(world.TestWitness());
                // Beside V from the start, they may have been talked round already.
                if empire.HasMyJob() { this.Expect(world.TestIsTagged(world.TestWitness()), name + "the witness is marked"); }
                if IsDefined(witness) { this.Say("INFO  the witness is " + this.Metres(witness, empire) + " m from where they started"); }
                this.m_note = 0.0;
            }
            if kind == 1 || kind == 3 { this.Board(player, world.TestRide(), true); }
            this.Enter(3);
            return;
        }
        if kind == 0 || kind == 2 {
            if kind == 2 && empire.HasMyJob() {
                // Stay with the witness, as a player would.
                let witness = this.Npc(world.TestWitness());
                if IsDefined(witness) {
                    if Vector4.Distance(witness.GetWorldPosition(), player.GetWorldPosition()) > 3.0 {
                        this.m_goal = witness.GetWorldPosition();
                        this.Put();
                    }
                    if this.m_time >= this.m_note {
                        this.m_note += 5.0;
                        this.Say("INFO  the witness is " + this.Metres(witness, empire) + " m from where they started");
                    }
                }
            }
            if empire.HasMyJob() && this.m_time < 30.0 { return; }
            this.Expect(!empire.HasMyJob(), name + "finished and paid");
            this.Next();
            return;
        }
        // Vehicles: in, over to the drop, past any ambush, and out.
        let ride = des.GetEntity(world.TestRide()) as VehicleObject;
        if this.m_phase == 3 {
            if !world.TestDriving() {
                if this.m_time > 15.0 {
                    this.Expect(false, name + "V could not get in");
                    this.Next();
                }
                return;
            }
            this.Expect(true, name + "V is in the vehicle");
            this.Enter(4);
            return;
        }
        if this.m_phase == 4 {
            // The drive itself is skipped: vehicle and V are set down by the drop.
            let turn: EulerAngles;
            let drop = empire.GetMyJobDrop();
            if IsDefined(ride) { GameInstance.GetTeleportationFacility(this.GetGameInstance()).Teleport(ride, drop + new Vector4(0.0, 0.0, 1.0, 0.0), turn); }
            let nav = GameInstance.GetNavigationSystem(this.GetGameInstance());
            if (!nav.IsNavmeshStreamedInLocation(drop, 20.0) || this.m_time < 5.0) && this.m_time < 60.0 { return; }
            this.Enter(5);
            return;
        }
        if this.m_phase == 5 {
            let ambushed = this.CountUp(foes) > 0;
            if kind == 1 && !ambushed && this.m_time < 25.0 { return; }
            if kind == 1 { this.Expect(ambushed, name + "ambushed at the drop"); }
            this.KillDownTo(foes, kind == 1 ? 2 : 0);
            this.Enter(6);
            return;
        }
        if this.m_phase == 6 {
            if this.m_time < 6.0 { return; }
            if kind == 1 {
                let up = this.CountUp(foes);
                this.Expect(up <= 2 && this.Tagged(foes) == up, name + "the last " + IntToString(up) + " of the ambush are marked");
            }
            this.KillDownTo(foes, 0);
            this.Board(player, world.TestRide(), false);
            this.Enter(7);
            return;
        }
        this.KillDownTo(foes, 0);
        if empire.HasMyJob() && this.m_time < 25.0 { return; }
        this.Expect(!empire.HasMyJob(), name + "delivered and paid");
        this.Next();
    }

    private func Metres(npc: ref<NPCPuppet>, empire: ref<CrimeEmpireSystem>) -> String {
        return IntToString(RoundF(Vector4.Distance(npc.GetWorldPosition(), empire.GetFightLocation("job"))));
    }

    private func Board(player: ref<PlayerPuppet>, car: EntityID, inside: Bool) -> Void {
        let info: MountingInfo;
        let slot: MountingSlotId;
        slot.id = n"seat_front_left";
        info.childId = player.GetEntityID();
        info.parentId = car;
        info.slotId = slot;
        let data = new MountEventData();
        data.isInstant = true;
        data.slotName = n"seat_front_left";
        data.mountParentEntityId = car;
        let facility = GameInstance.GetMountingFacility(this.GetGameInstance());
        if inside {
            let get = new MountingRequest();
            get.lowLevelMountingInfo = info;
            get.mountData = data;
            facility.Mount(get);
        } else {
            let leave = new UnmountingRequest();
            leave.lowLevelMountingInfo = info;
            leave.mountData = data;
            facility.Unmount(leave);
        }
    }

    private func RunWarTest(player: ref<PlayerPuppet>) -> Void {
        let empire = this.Empire();
        let world = this.World();
        if this.m_phase == 0 {
            // Wars pick their gangs at random: try until one can be fought near a known spot.
            let tries = 0;
            while tries < 30 && StrLen(empire.GetWarSite()) == 0 {
                empire.DebugWar();
                tries += 1;
            }
            let site = empire.GetWarSite();
            if StrLen(site) == 0 {
                this.Expect(false, "gang war: no war with a known place to fight");
                this.Next();
                return;
            }
            this.Say("INFO  gang war at " + site);
            this.m_expected = 0;
            this.Enter(1);
            this.MoveTo(empire.GetFightLocation(site));
            return;
        }
        let a = world.TestEnemies();
        let b = world.TestRivals();
        if this.m_phase == 1 {
            if world.TestKind() != 5 || this.CountUp(a) == 0 || this.CountUp(b) == 0 {
                if this.m_time > 45.0 {
                    this.Expect(false, "gang war: the street fight never started");
                    this.Next();
                }
                return;
            }
            // Someone who has only just spawned has no position yet.
            if this.m_expected == 0 {
                this.m_expected = 1;
                this.m_wait = 3.0;
                return;
            }
            this.Expect(true, "gang war: " + IntToString(ArraySize(a)) + " against " + IntToString(ArraySize(b)));
            this.Expect(this.Grounded(a) && this.Grounded(b), "gang war: everyone is on the ground");
            this.m_fallenA = 0;
            this.m_fallenB = 0;
            this.Enter(2);
            return;
        }
        if world.TestKind() == 5 {
            this.m_fallenA = ArraySize(a) - this.CountUp(a);
            this.m_fallenB = ArraySize(b) - this.CountUp(b);
        }
        if this.m_phase == 2 {
            if this.m_time < 10.0 { return; }
            this.Enter(3);
            this.Face(a);
            this.Shot("war");
            return;
        }
        if world.TestKind() == 5 && this.m_time < 60.0 { return; }
        // V has not touched anyone, so every body is the gangs' own work.
        this.Expect(this.m_fallenA + this.m_fallenB > 0, "gang war: they fight each other (" + IntToString(this.m_fallenA) + " and " + IntToString(this.m_fallenB) + " down)");
        this.Next();
    }
}

// So that a test can open the site on a computer in the world.
@if(ModuleExists("Codeware"))
@wrapMethod(ComputerInkGameController)
protected cb func OnMainLayoutSpawned(widget: ref<inkWidget>, userData: ref<IScriptable>) -> Bool {
    let result = wrappedMethod(widget, userData);
    let test = GameInstance.GetScriptableSystemsContainer(GetGameInstance()).Get(n"CrimeEmpire.CrimeEmpireTest") as CrimeEmpireTest;
    if IsDefined(test) { test.AddComputer(this); }
    return result;
}

// So that no popup of the game's stops a test. Closed the way the game does it.
@if(ModuleExists("Codeware"))
@wrapMethod(PopupsManager)
protected cb func OnPlayerAttach(playerPuppet: ref<GameObject>) -> Bool {
    let result = wrappedMethod(playerPuppet);
    let test = GameInstance.GetScriptableSystemsContainer(GetGameInstance()).Get(n"CrimeEmpire.CrimeEmpireTest") as CrimeEmpireTest;
    if IsDefined(test) { test.SetPopups(this); }
    return result;
}

// Which ones were open.
@if(ModuleExists("Codeware"))
@addMethod(PopupsManager)
public func CrimeEmpireClosePopups() -> String {
    let closed = "";
    if IsDefined(this.m_tutorialToken) {
        closed += "tutorial (" + this.m_tutorialData.title + ") ";
        this.m_tutorialToken.TriggerCallback(null);
    }
    if IsDefined(this.m_codexToken) {
        closed += "codex ";
        this.m_codexToken.TriggerCallback(null);
    }
    if IsDefined(this.m_shardToken) {
        closed += "shard ";
        this.m_shardToken.TriggerCallback(null);
    }
    if IsDefined(this.m_expansionToken) {
        closed += "expansion ";
        this.m_expansionToken.TriggerCallback(null);
    }
    if IsDefined(this.m_patchNotesToken) {
        closed += "patch notes ";
        this.m_patchNotesToken.TriggerCallback(null);
    }
    if IsDefined(this.m_emporiumPopupToken) {
        closed += "features ";
        this.m_emporiumPopupToken.TriggerCallback(null);
    }
    return closed;
}

// What using it does to the camera.
@addMethod(Computer)
public func CrimeEmpireZoom(on: Bool) -> Void { this.ToggleCameraZoom(on, true); }
