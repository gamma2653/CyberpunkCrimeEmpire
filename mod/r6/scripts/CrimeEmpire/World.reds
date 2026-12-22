// Crime Empire: the world layer. What happens on the street, as opposed to on
// the Endersité site:
//  - gang members turn on V in districts where their gang holds, or is
//    attacking, one of V's rackets (any NPC of that gang that spawns there);
//  - fights at a racket's marked location: defending it during an attack, with
//    V's posted crew fighting beside V, and taking a lost racket back (clear
//    everyone out, or for some places hold an upload point under fire).
// Spawning uses Codeware's DynamicEntitySystem. CET calls Update() on its tick.

module CrimeEmpire

// ---- hostile turf --------------------------------------------------------

public abstract class CEWorldUtil {
    // Our gang id for a puppet, or "" for anyone else.
    public static func GangOf(npc: ref<ScriptedPuppet>) -> String {
        if !IsDefined(npc) { return ""; }
        let record = TweakDBInterface.GetCharacterRecord(npc.GetRecordID());
        if !IsDefined(record) { return ""; }
        let affiliation = record.Affiliation();
        if !IsDefined(affiliation) { return ""; }
        let t = affiliation.Type();
        if Equals(t, gamedataAffiliation.TygerClaws) { return "tyger"; }
        if Equals(t, gamedataAffiliation.Valentinos) { return "valentinos"; }
        if Equals(t, gamedataAffiliation.SixthStreet) || Equals(t, gamedataAffiliation.SixthStreetAndroid) { return "sixth"; }
        if Equals(t, gamedataAffiliation.Animals) { return "animals"; }
        if Equals(t, gamedataAffiliation.VoodooBoys) { return "voodoo"; }
        if Equals(t, gamedataAffiliation.Barghest) { return "barghest"; }
        return "";
    }

    public static func MakeHostile(npc: ref<ScriptedPuppet>, target: ref<GameObject>, fight: Bool) -> Void {
        if !IsDefined(npc) || !IsDefined(target) { return; }
        let agent = npc.GetAttitudeAgent();
        let other = target.GetAttitudeAgent();
        if IsDefined(agent) && IsDefined(other) {
            agent.SetAttitudeTowards(other, EAIAttitude.AIA_Hostile);
        }
        if fight && target.IsPlayer() {
            let command = new AIInjectCombatThreatCommand();
            let names: array<CName>;
            command.targetPuppetRef = CreateEntityReference("#player", names);
            command.duration = 120.0;
            AIComponent.SendCommand(npc, command);
        }
    }
}

// Checks a gang member a moment after it appears, once its record is ready.
public class CEHostileTurfCheck extends DelayCallback {
    public let npc: wref<NPCPuppet>;

    public func Call() -> Void {
        let npc = this.npc;
        if !IsDefined(npc) || npc.IsDead() || ScriptedPuppet.IsDefeated(npc) { return; }
        if npc.IsQuest() || npc.IsPlayerCompanion() || npc.IsPrevention() || npc.IsVendor() || npc.IsCrowd() || npc.IsCharacterCivilian() { return; }
        if npc.HasTag(n"CrimeEmpire.Spawned") { return; }
        let gang = CEWorldUtil.GangOf(npc);
        if StrLen(gang) == 0 { return; }
        let game = npc.GetGame();
        let system = CrimeEmpireSystem.GetInstance(game);
        let player = GetPlayer(game);
        if !IsDefined(system) || !IsDefined(player) { return; }
        if system.IsGangHostileIn(gang, system.GetPlayerDistrictChain()) {
            CEWorldUtil.MakeHostile(npc, player, false);
        }
    }
}

@wrapMethod(NPCPuppet)
protected cb func OnGameAttached() -> Bool {
    let result = wrappedMethod();
    let handler = GameInstance.GetSystemRequestsHandler();
    if IsDefined(handler) && handler.IsPreGame() { return result; }
    let check = new CEHostileTurfCheck();
    check.npc = this;
    GameInstance.GetDelaySystem(this.GetGame()).DelayCallback(check, 1.5, false);
    return result;
}

// ---- fights at a racket ----------------------------------------------------

public abstract class CEWorldConfig {
    public static func StartRange() -> Float { return 120.0; }   // V this close: the fight starts
    public static func AbortRange() -> Float { return 300.0; }   // V this far: it is called off
    public static func WearRange() -> Float { return 60.0; }
    public static func NavmeshRadius() -> Float { return 20.0; }
    public static func StuckRange() -> Float { return 30.0; }
    public static func StuckSeconds() -> Float { return 60.0; }
    public static func WearLeaveRange() -> Float { return 150.0; }
    public static func CleanupRange() -> Float { return 150.0; }
    public static func UploadRange() -> Float { return 6.0; }
    public static func UploadSeconds() -> Float { return 90.0; }
    public static func WaveSeconds() -> Float { return 25.0; }

    // Ordinary armed members of each gang (records from the game's TweakDB).
    public static func GangRecords(gang: String) -> array<String> {
        if Equals(gang, "tyger") {
            return ["Character.tyger_claws_gangster1_melee1_knife_ma", "Character.tyger_claws_gangster1_ranged1_nue_ma", "Character.tyger_claws_biker1_melee1_baseball_ma", "Character.tyger_claws_gangster2_ranged2_shingen_ma"];
        }
        if Equals(gang, "valentinos") {
            return ["Character.valentinos_grunt1_melee1_baseball_ma", "Character.valentinos_grunt1_ranged1_nova_ma", "Character.valentinos_grunt2_melee2_machete_ma", "Character.valentinos_grunt2_ranged2_ajax_ma"];
        }
        if Equals(gang, "sixth") {
            return ["Character.sixthstreet_hooligan_melee1_ironpipe_ma", "Character.sixthstreet_hooligan_ranged1_nova_ma", "Character.sixthstreet_hooligan_ranged1_saratoga_wa", "Character.sixthstreet_patrol2_ranged2_ajax_wa"];
        }
        if Equals(gang, "animals") {
            return ["Character.animals_grunt1_melee1_baseball_mb", "Character.animals_grunt1_ranged1_nova_mb", "Character.animals_grunt2_melee2_hammer_mb", "Character.animals_grunt2_ranged2_overture_mb"];
        }
        if Equals(gang, "voodoo") {
            return ["Character.voodooboys_grunt1_ranged2_saratoga_ma", "Character.voodooboys_grunt1_ranged2_sidewinder_wa", "Character.voodooboys_grunt1_fmelee2rare_baseball_ma_rare", "Character.voodooboys_grunt1coat_shotgun2_palica_ma"];
        }
        return ["Character.bou_kurtz_grunt1_ranged1_handgun_ma", "Character.bou_kurtz_grunt1_ranged1_saratoga_ma", "Character.high_kurtz_grunt1_ranged1_saratoga_wa"];
    }

    public static func GuardRecords() -> array<String> {
        return ["Character.afterlife_merc_generic_medium_range_friendly", "Character.afterlife_merc_generic_medium_range_m_medium", "Character.afterlife_merc_fast_melee_m_medium"];
    }
}

@if(ModuleExists("Codeware"))
public class CrimeEmpireWorld extends ScriptableSystem {
    private let m_kind: Int32;          // 0 none, 1 defending an attack, 2 retake (clear out), 3 retake (upload)
    private let m_racket: String;
    private let m_gang: String;
    private let m_enemies: array<EntityID>;
    private let m_guards: array<EntityID>;
    private let m_spawnedAny: Bool;
    private let m_seen: Int32;          // enemies that actually appeared in the world
    private let m_elapsed: Float;
    private let m_retried: Bool;
    private let m_skip: String;         // racket whose fight could not be staged; left to the dice
    private let m_upload: Float;
    private let m_waveTimer: Float;
    private let m_lastNotice: String;
    private let m_pins: array<NewMappinID>;
    private let m_pinKey: String;
    private let m_announced: Bool;
    private let m_wired: array<EntityID>;   // spawned entities whose attitudes are set
    private let m_corpses: array<EntityID>; // counted kills in a wear-down, oldest first
    private let m_cleanup: Bool;            // bodies left at m_cleanupAt after a win
    private let m_cleanupAt: Vector4;
    private let m_watch: array<EntityID>;   // enemies that have not yet come near V
    private let m_watchSince: array<Float>; // m_elapsed when each was first seen
    private let m_centerNav: Vector4;       // the mark snapped to walkable ground
    private let m_waitLogged: Bool;
    private let m_doomed: array<EntityID>;  // to delete once they finish spawning

    private let m_log: array<String>;

    // Lines for CET's log; the Lua tick prints and clears them (TakeLog).
    private func Log(text: String) -> Void {
        if ArraySize(this.m_log) < 200 { ArrayPush(this.m_log, "world: " + text); }
    }

    public func TakeLog() -> array<String> {
        let lines = this.m_log;
        ArrayClear(this.m_log);
        return lines;
    }

    public static func GetInstance(game: GameInstance) -> ref<CrimeEmpireWorld> {
        return GameInstance.GetScriptableSystemsContainer(game).Get(n"CrimeEmpire.CrimeEmpireWorld") as CrimeEmpireWorld;
    }

    // No Codeware event listeners: RegisterListener silently does nothing until
    // Codeware's system is ready, which is after scriptable systems attach, and
    // listeners are dropped on every world detach. The fight polls instead (Wire).

    private func Empire() -> ref<CrimeEmpireSystem> {
        return CrimeEmpireSystem.GetInstance(this.GetGameInstance());
    }

    public func GetStatus() -> String {
        if this.m_kind == 0 { return ""; }
        let b = this.Empire().FindBusiness(this.m_racket);
        if this.m_kind == 4 {
            return "Wearing down the " + this.Empire().FindGang(this.m_gang).name + " at the " + b.name + ": " + IntToString(this.Empire().GetWear(this.m_racket)) + "/" + IntToString(this.Empire().WearTarget(this.m_racket)) + " taken out";
        }
        let what = this.m_kind == 1 ? "Defending" : "Taking back";
        let status = what + " the " + b.name + ": " + IntToString(this.EnemiesLeft()) + " " + this.Empire().FindGang(this.m_gang).name + " left";
        if this.m_kind == 3 {
            status += ", upload " + IntToString(RoundF(100.0 * this.m_upload / this.UploadNeeded())) + "%";
        }
        return status;
    }

    // Called from CET every couple of seconds with the time since the last call.
    public func Update(dt: Float) -> Void {
        let empire = this.Empire();
        let player = GetPlayer(this.GetGameInstance());
        if !IsDefined(empire) || !IsDefined(player) { return; }
        this.FinishDespawns();
        if !this.m_announced {
            this.m_announced = true;
            this.Log("running");
        }
        this.UpdatePins(empire);
        if this.m_kind == 0 {
            // No new fight while V is down (the old one just ended on V's death).
            if player.IsDead() || ScriptedPuppet.IsDefeated(player) { return; }
            this.LookForFight(empire, player);
        } else {
            this.RunFight(empire, player, dt);
        }
    }

    // ---- map pins on contested rackets ----------------------------------

    private func UpdatePins(empire: ref<CrimeEmpireSystem>) -> Void {
        let wanted: array<String>;
        let sieges = empire.GetSieges();
        let retakes = empire.GetRetakes();
        for id in sieges {
            if empire.HasLocation(id) { ArrayPush(wanted, id); }
        }
        for id in retakes {
            if empire.HasLocation(id) { ArrayPush(wanted, id); }
        }
        let key = "";
        for id in wanted { key += id + ";"; }
        if Equals(key, this.m_pinKey) { return; }
        this.m_pinKey = key;
        let mappins = GameInstance.GetMappinSystem(this.GetGameInstance());
        for pin in this.m_pins { mappins.UnregisterMappin(pin); }
        ArrayClear(this.m_pins);
        for id in wanted {
            let data: MappinData;
            data.mappinType = t"Mappins.QuestDynamicMappinDefinition";
            data.variant = gamedataMappinVariant.CustomPositionVariant;
            data.active = true;
            data.visibleThroughWalls = true;
            ArrayPush(this.m_pins, mappins.RegisterMappin(data, empire.GetLocation(id)));
        }
    }

    // ---- starting and running a fight -------------------------------------

    private func LookForFight(empire: ref<CrimeEmpireSystem>, player: ref<PlayerPuppet>) -> Void {
        let here = player.GetWorldPosition();
        if this.m_cleanup && Vector4.Distance(here, this.m_cleanupAt) > CEWorldConfig.CleanupRange() {
            this.m_cleanup = false;
            this.DespawnTagged(n"CrimeEmpire.Enemy");
            this.Log("bodies cleared");
        }
        let sieges = empire.GetSieges();
        let retakes = empire.GetRetakes();
        let wearable = empire.GetWearable();
        // A skipped racket (fight could not be staged, or called off) stays
        // skipped until it is no longer contested or V has walked away from it.
        if StrLen(this.m_skip) > 0 {
            let contested = ArrayContains(sieges, this.m_skip) || ArrayContains(retakes, this.m_skip) || ArrayContains(wearable, this.m_skip);
            if !contested || (empire.HasLocation(this.m_skip) && Vector4.Distance(here, empire.GetLocation(this.m_skip)) > CEWorldConfig.WearLeaveRange()) {
                this.m_skip = "";
            }
        }
        for id in sieges {
            if !Equals(id, this.m_skip) && empire.HasLocation(id) && Vector4.Distance(here, empire.GetLocation(id)) < CEWorldConfig.StartRange() {
                this.Begin(empire, id, 1);
                return;
            }
        }
        for id in retakes {
            if !Equals(id, this.m_skip) && empire.HasLocation(id) && Vector4.Distance(here, empire.GetLocation(id)) < CEWorldConfig.StartRange() {
                let b = empire.FindBusiness(id);
                this.Begin(empire, id, b.hackRetake ? 3 : 2);
                return;
            }
        }
        for id in wearable {
            if !Equals(id, this.m_skip) && Vector4.Distance(here, empire.GetLocation(id)) < CEWorldConfig.WearRange() {
                this.Begin(empire, id, 4);
                return;
            }
        }
    }

    private func Begin(empire: ref<CrimeEmpireSystem>, id: String, kind: Int32) -> Void {
        let b = empire.FindBusiness(id);
        this.m_kind = kind;
        this.m_racket = id;
        this.m_gang = b.gang;
        this.m_spawnedAny = false;
        this.m_seen = 0;
        this.m_elapsed = 0.0;
        this.m_retried = false;
        this.m_upload = 0.0;
        this.m_waveTimer = 0.0;
        ArrayClear(this.m_enemies);
        ArrayClear(this.m_guards);
        ArrayClear(this.m_wired);
        ArrayClear(this.m_corpses);
        if this.m_cleanup {
            this.m_cleanup = false;
            this.DespawnTagged(n"CrimeEmpire.Enemy");
        }
        if !GameInstance.GetDynamicEntitySystem().IsReady() {
            this.Log("Codeware entity system not ready; waiting");
            this.m_kind = 0;
            return;
        }

        let center = empire.GetLocation(id);
        let nav = GameInstance.GetNavigationSystem(this.GetGameInstance());
        if !nav.IsNavmeshStreamedInLocation(center, CEWorldConfig.NavmeshRadius()) {
            if !this.m_waitLogged {
                this.m_waitLogged = true;
                this.Log("walkable ground around " + id + " not loaded yet; waiting");
            }
            this.m_kind = 0;
            return;
        }
        this.m_waitLogged = false;
        let snappedCenter = nav.GetNearestNavmeshPointBelowOnlyHumanNavmesh(new Vector4(center.X, center.Y, center.Z + 0.5, 1.0), 1.0, 5);
        this.m_centerNav = Vector4.IsZero(snappedCenter) ? center : snappedCenter;
        ArrayClear(this.m_watch);
        ArrayClear(this.m_watchSince);
        let g = empire.FindGang(b.gang);
        let enemies: Int32;
        this.Log("begin kind " + IntToString(kind) + " at " + id + " (" + FloatToString(center.X) + ", " + FloatToString(center.Y) + ", " + FloatToString(center.Z) + "), Codeware ready " + ToString(GameInstance.GetDynamicEntitySystem().IsReady()));
        if kind == 1 {
            enemies = 3 + empire.GetAttack(b.gang) / 20;
            let posted = empire.GetGuards(id);
            let guards = ArraySize(posted);
            if empire.HasUpgrade(id, 3) { guards += 2; }
            let i = 0;
            while i < guards {
                this.SpawnGuard(center, i, guards);
                i += 1;
            }
            this.Say("The " + g.name + " are at the " + b.name + ". Drive them off!");
        } else if kind == 4 {
            enemies = this.WearCap(empire);
            this.Say("The " + g.name + " hold the " + b.name + ". Take out enough of them and they'll give it up (" + IntToString(empire.GetWear(id)) + "/" + IntToString(empire.WearTarget(id)) + ").");
        } else {
            enemies = 6 + g.strength / 10 + 2 * empire.HeldCount(b.gang);
            this.Say(kind == 3 ? "Get to the access point at the " + b.name + " and hold it until the upload finishes." : "The " + g.name + " are dug in at the " + b.name + ". Clear them all out.");
        }
        let n = 0;
        while n < Min(enemies, 12) {
            this.SpawnEnemy(center, n, enemies, kind == 1 || kind == 4 ? 12.0 : 10.0);
            n += 1;
        }
    }

    private func RunFight(empire: ref<CrimeEmpireSystem>, player: ref<PlayerPuppet>, dt: Float) -> Void {
        let center = empire.GetLocation(this.m_racket);
        let distance = Vector4.Distance(player.GetWorldPosition(), center);
        let stillOn: Bool;
        if this.m_kind == 1 {
            stillOn = empire.IsUnderSiege(this.m_racket);
        } else if this.m_kind == 4 {
            let wearable = empire.GetWearable();
            stillOn = ArrayContains(wearable, this.m_racket);
        } else {
            stillOn = empire.IsRetaking(this.m_racket) && empire.IsHeld(this.m_racket);
        }
        let range = this.m_kind == 4 ? CEWorldConfig.WearLeaveRange() : CEWorldConfig.AbortRange();
        if !stillOn || distance > range || player.IsDead() {
            if stillOn { this.Say("You left the fight at the " + empire.FindBusiness(this.m_racket).name + "."); }
            this.End(true);
            return;
        }

        this.Wire(player);
        this.Recycle(player, center);

        // Nobody showed up: try once more right around V, then leave it to the dice.
        this.m_elapsed += dt;
        if this.m_seen == 0 && this.m_elapsed >= 8.0 {
            if !this.m_retried {
                this.m_retried = true;
                this.Log("no enemy appeared after 8 s (" + IntToString(ArraySize(this.m_enemies)) + " requested); retrying around V");
                this.DespawnTagged(n"CrimeEmpire.Enemy");
                ArrayClear(this.m_enemies);
                let here = player.GetWorldPosition();
                let n = 0;
                while n < 4 {
                    this.SpawnEnemy(here, n, 4, 12.0);
                    n += 1;
                }
            } else if this.m_elapsed >= 16.0 {
                this.Log("still nothing after the retry; giving up on " + this.m_racket);
                this.Say("The fight at the " + empire.FindBusiness(this.m_racket).name + " could not be staged. Your guards will have to hold it.");
                this.m_skip = this.m_racket;
                this.End(true);
                return;
            }
        }

        let left = this.EnemiesLeft();
        if this.m_kind == 4 {
            this.RunWear(empire, center, left, dt);
            return;
        }
        if this.m_kind == 3 {
            if distance < CEWorldConfig.UploadRange() {
                this.m_upload += dt;
            }
            this.m_waveTimer += dt;
            if this.m_waveTimer >= CEWorldConfig.WaveSeconds() {
                this.m_waveTimer = 0.0;
                this.SpawnEnemy(center, 0, 2, 14.0);
                this.SpawnEnemy(center, 1, 2, 14.0);
            }
            if this.m_upload >= this.UploadNeeded() {
                empire.ReportRetake(this.m_racket);
                this.End(false);
                return;
            }
            this.Say("Upload " + IntToString(RoundF(100.0 * this.m_upload / this.UploadNeeded())) + "%" + (distance < CEWorldConfig.UploadRange() ? "" : " (stay at the access point)"));
            return;
        }

        if this.m_seen > 0 && left == 0 {
            this.Log("won at " + this.m_racket + " (" + IntToString(this.m_seen) + " enemies)");
            this.m_cleanup = true;
            this.m_cleanupAt = center;
            if this.m_kind == 1 {
                empire.ReportDefense(this.m_racket, true);
            } else {
                empire.ReportRetake(this.m_racket);
            }
            this.End(false);
            return;
        }
        if this.m_seen > 0 {
            this.Say(IntToString(left) + " " + empire.FindGang(this.m_gang).name + " left");
        }
    }

    // An enemy that has not come within StuckRange of V for StuckSeconds is
    // probably shut in somewhere it cannot leave: replace it near the mark.
    private func Recycle(player: ref<PlayerPuppet>, center: Vector4) -> Void {
        let des = GameInstance.GetDynamicEntitySystem();
        let here = player.GetWorldPosition();
        let i = ArraySize(this.m_watch) - 1;
        while i >= 0 {
            let id = this.m_watch[i];
            let npc = des.GetEntity(id) as ScriptedPuppet;
            let drop = false;
            if !IsDefined(npc) || npc.IsDead() || ScriptedPuppet.IsDefeated(npc) {
                drop = true;
            } else if Vector4.Distance(npc.GetWorldPosition(), here) < CEWorldConfig.StuckRange() {
                drop = true;
            } else if this.m_elapsed - this.m_watchSince[i] > CEWorldConfig.StuckSeconds() {
                drop = true;
                this.Log("enemy stuck away from V; replacing it");
                this.Despawn(id);
                ArrayRemove(this.m_enemies, id);
                this.SpawnEnemy(center, RandRange(0, 8), 8, this.m_kind == 2 || this.m_kind == 3 ? 10.0 : 12.0);
            }
            if drop {
                ArrayErase(this.m_watch, i);
                ArrayErase(this.m_watchSince, i);
            }
            i -= 1;
        }
    }

    // Soldiers the holding gang keeps on the street at once.
    private func WearCap(empire: ref<CrimeEmpireSystem>) -> Int32 {
        let g = empire.FindGang(this.m_gang);
        return Min(3 + g.strength / 20 + empire.HeldCount(this.m_gang), 8);
    }

    // Wearing a holding gang down: count the dead, keep the street topped up,
    // and hand the racket back once enough have fallen.
    private func RunWear(empire: ref<CrimeEmpireSystem>, center: Vector4, left: Int32, dt: Float) -> Void {
        let des = GameInstance.GetDynamicEntitySystem();
        let kills = 0;
        let alive: array<EntityID>;
        for id in this.m_enemies {
            let npc = des.GetEntity(id) as ScriptedPuppet;
            if IsDefined(npc) && ArrayContains(this.m_wired, id) && (npc.IsDead() || ScriptedPuppet.IsDefeated(npc)) {
                kills += 1;
                ArrayPush(this.m_corpses, id);
            } else {
                ArrayPush(alive, id);
            }
        }
        this.m_enemies = alive;
        while ArraySize(this.m_corpses) > 6 {
            this.Despawn(this.m_corpses[0]);
            ArrayErase(this.m_corpses, 0);
        }
        if kills > 0 {
            this.Log("wear " + this.m_racket + " +" + IntToString(kills));
            if empire.AddWear(this.m_racket, kills) {
                this.Log("worn down at " + this.m_racket);
                this.m_cleanup = true;
                this.m_cleanupAt = center;
                this.End(false);
                return;
            }
        }
        this.m_waveTimer += dt;
        let cap = this.WearCap(empire);
        if this.m_waveTimer >= CEWorldConfig.WaveSeconds() && left < cap {
            this.m_waveTimer = 0.0;
            let n = 0;
            while n < Min(2, cap - left) {
                this.SpawnEnemy(center, RandRange(0, 8), 8, 14.0);
                n += 1;
            }
        }
        if this.m_seen > 0 {
            this.Say(IntToString(empire.GetWear(this.m_racket)) + "/" + IntToString(empire.WearTarget(this.m_racket)) + " " + empire.FindGang(this.m_gang).name + " taken out");
        }
    }

    private func UploadNeeded() -> Float {
        let empire = this.Empire();
        return CEWorldConfig.UploadSeconds() * (IsDefined(empire) && empire.HasEmpireUpgrade(5) ? 0.6 : 1.0);
    }

    // Ends the fight. Despawns everyone when V walked away; after a win the
    // survivors are left where they are and cleaned up once V is gone.
    private func End(despawn: Bool) -> Void {
        let des = GameInstance.GetDynamicEntitySystem();
        if despawn {
            this.DespawnTagged(n"CrimeEmpire.Enemy");
        }
        this.DespawnTagged(n"CrimeEmpire.Guard");
        ArrayClear(this.m_enemies);
        ArrayClear(this.m_guards);
        ArrayClear(this.m_wired);
        ArrayClear(this.m_corpses);
        if despawn { this.m_cleanup = false; }
        this.m_kind = 0;
        this.m_racket = "";
        this.m_lastNotice = "";
    }

    // Debug: call off any fight, remove everyone spawned and cancel test attacks and retakes.
    public func Abort() -> Void {
        this.Log("called off");
        this.DespawnTagged(n"CrimeEmpire.Enemy");
        let empire = this.Empire();
        if IsDefined(empire) { empire.DebugCallOff(); }
        // Held rackets stay held; do not restart the wear-down until V leaves.
        // A held racket stays held: leave its wear-down off until V walks away.
        // A second call-off (no fight running) must not clear that.
        if this.m_kind == 4 { this.m_skip = this.m_racket; }
        this.End(true);
    }

    // Deleting an entity while it is still spawning is suspected of leaving the
    // engine (its audio thread, by the 2026-12-22 crash dump) with a dangling
    // pointer. Such entities are deleted on a later tick, once they are in.
    private func Despawn(id: EntityID) -> Void {
        let des = GameInstance.GetDynamicEntitySystem();
        if des.IsSpawning(id) {
            if !ArrayContains(this.m_doomed, id) { ArrayPush(this.m_doomed, id); }
        } else {
            des.DeleteEntity(id);
        }
    }

    private func DespawnTagged(tag: CName) -> Void {
        let ids = GameInstance.GetDynamicEntitySystem().GetTaggedIDs(tag);
        for id in ids { this.Despawn(id); }
    }

    private func FinishDespawns() -> Void {
        if ArraySize(this.m_doomed) == 0 { return; }
        let des = GameInstance.GetDynamicEntitySystem();
        let waiting: array<EntityID>;
        for id in this.m_doomed {
            if des.IsSpawning(id) { ArrayPush(waiting, id); } else { des.DeleteEntity(id); }
        }
        this.m_doomed = waiting;
    }

    private func EnemiesLeft() -> Int32 {
        let des = GameInstance.GetDynamicEntitySystem();
        let left = 0;
        for id in this.m_enemies {
            if des.IsSpawned(id) || des.IsSpawning(id) {
                let npc = des.GetEntity(id) as ScriptedPuppet;
                if !IsDefined(npc) || (!npc.IsDead() && !ScriptedPuppet.IsDefeated(npc)) { left += 1; }
            }
        }
        return left;
    }

    private func Say(text: String) -> Void {
        if Equals(text, this.m_lastNotice) { return; }
        this.m_lastNotice = text;
        let player = GetPlayer(this.GetGameInstance());
        if IsDefined(player) { player.SetWarningMessage(text); }
    }

    // ---- spawning ---------------------------------------------------------

    // A point on walkable ground about radius from the centre. The navmesh query
    // looks down from a little above the centre's height; a point it cannot place
    // (wall, drop, other floor) is retried at another angle and nearer in. If all
    // fail, the mark itself is used, since V stood there when marking it.
    private func Around(center: Vector4, n: Int32, of: Int32, radius: Float) -> Vector4 {
        let nav = GameInstance.GetNavigationSystem(this.GetGameInstance());
        let attempt = 0;
        while attempt < 8 {
            let angle = 6.2831 * Cast<Float>(n) / Cast<Float>(Max(of, 1)) + RandRangeF(-0.3, 0.3) + 1.3 * Cast<Float>(attempt);
            let r = radius * RandRangeF(0.7, 1.2) * (1.0 - 0.15 * Cast<Float>(attempt));
            let probe = new Vector4(center.X + CosF(angle) * r, center.Y + SinF(angle) * r, center.Z + 1.5, 1.0);
            let snapped = nav.GetNearestNavmeshPointBelowOnlyHumanNavmesh(probe, 1.0, 8);
            if !Vector4.IsZero(snapped) && AbsF(snapped.Z - center.Z) < 4.0 && this.Reachable(nav, snapped) {
                return snapped;
            }
            attempt += 1;
        }
        this.Log("no reachable ground found near the mark; using the mark itself");
        return new Vector4(center.X + RandRangeF(-1.0, 1.0), center.Y + RandRangeF(-1.0, 1.0), center.Z, 1.0);
    }

    // True when a person could walk from the point to the mark: rules out sealed
    // rooms and ledges whose navmesh is not joined to the street.
    private func Reachable(nav: ref<NavigationSystem>, point: Vector4) -> Bool {
        let path = nav.CalculatePathOnlyHumanNavmesh(point, this.m_centerNav, NavGenAgentSize.Human, 1.0);
        if !IsDefined(path) { return false; }
        let points = path.path;
        let n = ArraySize(points);
        // A partial route that stops short of the mark does not count.
        return n > 0 && Vector4.Distance(points[n - 1], this.m_centerNav) < 2.5;
    }

    private func Facing(from: Vector4, to: Vector4) -> Quaternion {
        return EulerAngles.ToQuat(Vector4.ToRotation(to - from));
    }

    private func Spawn(record: String, pos: Vector4, center: Vector4, tag: CName) -> EntityID {
        let id = TDBID.Create(record);
        let none: EntityID;
        if !IsDefined(TweakDBInterface.GetCharacterRecord(id)) {
            this.Log("no such character record: " + record);
            return none;
        }
        let spec = new DynamicEntitySpec();
        spec.recordID = id;
        spec.appearanceName = n"random";
        spec.position = pos;
        spec.orientation = this.Facing(pos, center);
        spec.persistState = false;
        spec.persistSpawn = false;
        spec.alwaysSpawned = true;
        spec.spawnInView = true;
        spec.active = true;
        ArrayPush(spec.tags, tag);
        ArrayPush(spec.tags, n"CrimeEmpire.Spawned");
        let entity = GameInstance.GetDynamicEntitySystem().CreateEntity(spec);
        this.Log("spawn " + record + " at (" + FloatToString(pos.X) + ", " + FloatToString(pos.Y) + ", " + FloatToString(pos.Z) + ") -> " + (EntityID.IsDefined(entity) ? "requested" : "refused"));
        return entity;
    }

    private func SpawnEnemy(center: Vector4, n: Int32, of: Int32, radius: Float) -> Void {
        let records = CEWorldConfig.GangRecords(this.m_gang);
        let id = this.Spawn(records[RandRange(0, ArraySize(records))], this.Around(center, n, of, radius), center, n"CrimeEmpire.Enemy");
        if EntityID.IsDefined(id) {
            ArrayPush(this.m_enemies, id);
            this.m_spawnedAny = true;
        }
    }

    private func SpawnGuard(center: Vector4, n: Int32, of: Int32) -> Void {
        let records = CEWorldConfig.GuardRecords();
        let id = this.Spawn(records[n % ArraySize(records)], this.Around(center, n, of, 3.0), center, n"CrimeEmpire.Guard");
        if EntityID.IsDefined(id) {
            ArrayPush(this.m_guards, id);
        }
    }

    // ---- once spawned: who fights whom -------------------------------------

    // Called every tick of a fight: sets attitudes on anyone who has spawned
    // since the last tick.
    private func Wire(player: ref<PlayerPuppet>) -> Void {
        let des = GameInstance.GetDynamicEntitySystem();
        for id in this.m_guards {
            if !ArrayContains(this.m_wired, id) && des.IsSpawned(id) {
                let guard = des.GetEntity(id) as ScriptedPuppet;
                if IsDefined(guard) {
                    ArrayPush(this.m_wired, id);
                    this.Log("guard in the world");
                    let agent = guard.GetAttitudeAgent();
                    let mine = player.GetAttitudeAgent();
                    if IsDefined(agent) && IsDefined(mine) {
                        agent.SetAttitudeGroup(mine.GetAttitudeGroup());
                        agent.SetAttitudeTowards(mine, EAIAttitude.AIA_Friendly);
                    }
                    for other in this.m_enemies {
                        let enemy = des.GetEntity(other) as ScriptedPuppet;
                        if IsDefined(enemy) && ArrayContains(this.m_wired, other) {
                            CEWorldUtil.MakeHostile(enemy, guard, false);
                            CEWorldUtil.MakeHostile(guard, enemy, false);
                        }
                    }
                }
            }
        }
        for id in this.m_enemies {
            if !ArrayContains(this.m_wired, id) && des.IsSpawned(id) {
                let npc = des.GetEntity(id) as ScriptedPuppet;
                if IsDefined(npc) {
                    ArrayPush(this.m_wired, id);
                    ArrayPush(this.m_watch, id);
                    ArrayPush(this.m_watchSince, this.m_elapsed);
                    this.m_seen += 1;
                    this.Log("enemy in the world (" + IntToString(this.m_seen) + ")");
                    CEWorldUtil.MakeHostile(npc, player, true);
                    for other in this.m_guards {
                        let guard = des.GetEntity(other) as ScriptedPuppet;
                        if IsDefined(guard) && ArrayContains(this.m_wired, other) {
                            CEWorldUtil.MakeHostile(npc, guard, false);
                            CEWorldUtil.MakeHostile(guard, npc, false);
                        }
                    }
                }
            }
        }
    }
}

// Without Codeware there are no fights; everything else still works.
@if(!ModuleExists("Codeware"))
public class CrimeEmpireWorld extends ScriptableSystem {
    public static func GetInstance(game: GameInstance) -> ref<CrimeEmpireWorld> {
        return GameInstance.GetScriptableSystemsContainer(game).Get(n"CrimeEmpire.CrimeEmpireWorld") as CrimeEmpireWorld;
    }
    public func GetStatus() -> String { return ""; }
    public func Update(dt: Float) -> Void {}
    public func Abort() -> Void {}
    public func TakeLog() -> array<String> { let none: array<String>; return none; }
}
