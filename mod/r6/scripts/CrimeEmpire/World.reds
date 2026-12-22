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
    private let m_upload: Float;
    private let m_waveTimer: Float;
    private let m_lastNotice: String;
    private let m_pins: array<NewMappinID>;
    private let m_pinKey: String;

    public static func GetInstance(game: GameInstance) -> ref<CrimeEmpireWorld> {
        return GameInstance.GetScriptableSystemsContainer(game).Get(n"CrimeEmpire.CrimeEmpireWorld") as CrimeEmpireWorld;
    }

    private func OnAttach() -> Void {
        let des = GameInstance.GetDynamicEntitySystem();
        des.RegisterListener(n"CrimeEmpire.Enemy", this, n"OnEnemyEvent");
        des.RegisterListener(n"CrimeEmpire.Guard", this, n"OnGuardEvent");
    }

    private func OnDetach() -> Void {
        let des = GameInstance.GetDynamicEntitySystem();
        des.UnregisterListeners(n"CrimeEmpire.Enemy");
        des.UnregisterListeners(n"CrimeEmpire.Guard");
    }

    private func Empire() -> ref<CrimeEmpireSystem> {
        return CrimeEmpireSystem.GetInstance(this.GetGameInstance());
    }

    public func GetStatus() -> String {
        if this.m_kind == 0 { return ""; }
        let b = this.Empire().FindBusiness(this.m_racket);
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
        this.UpdatePins(empire);
        if this.m_kind == 0 {
            this.LookForFight(empire, player);
        } else {
            this.RunFight(empire, player, dt);
        }
    }

    // ---- map pins on contested rackets ----------------------------------

    private func UpdatePins(empire: ref<CrimeEmpireSystem>) -> Void {
        let wanted: array<String>;
        for id in empire.GetSieges() {
            if empire.HasLocation(id) { ArrayPush(wanted, id); }
        }
        for id in empire.GetRetakes() {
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
        for id in empire.GetSieges() {
            if empire.HasLocation(id) && Vector4.Distance(here, empire.GetLocation(id)) < CEWorldConfig.StartRange() {
                this.Begin(empire, id, 1);
                return;
            }
        }
        for id in empire.GetRetakes() {
            if empire.HasLocation(id) && Vector4.Distance(here, empire.GetLocation(id)) < CEWorldConfig.StartRange() {
                let b = empire.FindBusiness(id);
                this.Begin(empire, id, b.hackRetake ? 3 : 2);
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
        this.m_upload = 0.0;
        this.m_waveTimer = 0.0;
        ArrayClear(this.m_enemies);
        ArrayClear(this.m_guards);

        let center = empire.GetLocation(id);
        let g = empire.FindGang(b.gang);
        let enemies: Int32;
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
        } else {
            enemies = 6 + g.strength / 10 + 2 * empire.HeldCount(b.gang);
            this.Say(kind == 3 ? "Get to the access point at the " + b.name + " and hold it until the upload finishes." : "The " + g.name + " are dug in at the " + b.name + ". Clear them all out.");
        }
        let n = 0;
        while n < Min(enemies, 12) {
            this.SpawnEnemy(center, n, enemies, kind == 1 ? 18.0 : 10.0);
            n += 1;
        }
    }

    private func RunFight(empire: ref<CrimeEmpireSystem>, player: ref<PlayerPuppet>, dt: Float) -> Void {
        let center = empire.GetLocation(this.m_racket);
        let distance = Vector4.Distance(player.GetWorldPosition(), center);
        let stillOn = this.m_kind == 1 ? empire.IsUnderSiege(this.m_racket) : (empire.IsRetaking(this.m_racket) && empire.IsHeld(this.m_racket));
        if !stillOn || distance > CEWorldConfig.AbortRange() || player.IsDead() {
            if stillOn { this.Say("You left the fight at the " + empire.FindBusiness(this.m_racket).name + "."); }
            this.End(true);
            return;
        }

        let left = this.EnemiesLeft();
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

        if this.m_spawnedAny && left == 0 {
            if this.m_kind == 1 {
                empire.ReportDefense(this.m_racket, true);
            } else {
                empire.ReportRetake(this.m_racket);
            }
            this.End(false);
            return;
        }
        if this.m_spawnedAny {
            this.Say(IntToString(left) + " " + empire.FindGang(this.m_gang).name + " left");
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
            des.DeleteTagged(n"CrimeEmpire.Enemy");
        }
        des.DeleteTagged(n"CrimeEmpire.Guard");
        ArrayClear(this.m_enemies);
        ArrayClear(this.m_guards);
        this.m_kind = 0;
        this.m_racket = "";
        this.m_lastNotice = "";
    }

    // Debug: call off any fight and remove everyone spawned.
    public func Abort() -> Void {
        GameInstance.GetDynamicEntitySystem().DeleteTagged(n"CrimeEmpire.Enemy");
        this.End(true);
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

    private func Around(center: Vector4, n: Int32, of: Int32, radius: Float) -> Vector4 {
        let angle = 6.2831 * Cast<Float>(n) / Cast<Float>(Max(of, 1)) + RandRangeF(-0.3, 0.3);
        let r = radius * RandRangeF(0.7, 1.2);
        let pos = new Vector4(center.X + CosF(angle) * r, center.Y + SinF(angle) * r, center.Z, 1.0);
        let snapped = GameInstance.GetNavigationSystem(this.GetGameInstance()).GetNearestNavmeshPointBelowOnlyHumanNavmesh(pos, 1.0, 5);
        return Vector4.IsZero(snapped) ? pos : snapped;
    }

    private func Facing(from: Vector4, to: Vector4) -> Quaternion {
        return EulerAngles.ToQuat(Vector4.ToRotation(to - from));
    }

    private func Spawn(record: String, pos: Vector4, center: Vector4, tag: CName) -> EntityID {
        let id = TDBID.Create(record);
        let none: EntityID;
        if !IsDefined(TweakDBInterface.GetCharacterRecord(id)) { return none; }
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
        return GameInstance.GetDynamicEntitySystem().CreateEntity(spec);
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

    private cb func OnEnemyEvent(event: ref<DynamicEntityEvent>) {
        if !Equals(event.GetEventType(), DynamicEntityEventType.Spawned) { return; }
        let des = GameInstance.GetDynamicEntitySystem();
        let npc = des.GetEntity(event.GetEntityID()) as ScriptedPuppet;
        let player = GetPlayer(this.GetGameInstance());
        if !IsDefined(npc) || !IsDefined(player) { return; }
        CEWorldUtil.MakeHostile(npc, player, true);
        for id in this.m_guards {
            let guard = des.GetEntity(id) as ScriptedPuppet;
            if IsDefined(guard) {
                CEWorldUtil.MakeHostile(npc, guard, false);
                CEWorldUtil.MakeHostile(guard, npc, false);
            }
        }
    }

    private cb func OnGuardEvent(event: ref<DynamicEntityEvent>) {
        if !Equals(event.GetEventType(), DynamicEntityEventType.Spawned) { return; }
        let des = GameInstance.GetDynamicEntitySystem();
        let guard = des.GetEntity(event.GetEntityID()) as ScriptedPuppet;
        let player = GetPlayer(this.GetGameInstance());
        if !IsDefined(guard) || !IsDefined(player) { return; }
        let agent = guard.GetAttitudeAgent();
        let mine = player.GetAttitudeAgent();
        if IsDefined(agent) && IsDefined(mine) {
            agent.SetAttitudeGroup(mine.GetAttitudeGroup());
            agent.SetAttitudeTowards(mine, EAIAttitude.AIA_Friendly);
        }
        for id in this.m_enemies {
            let enemy = des.GetEntity(id) as ScriptedPuppet;
            if IsDefined(enemy) {
                CEWorldUtil.MakeHostile(enemy, guard, false);
                CEWorldUtil.MakeHostile(guard, enemy, false);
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
}
