// Crime Empire: the world layer. What happens on the street, as opposed to on
// the Endersité site:
//  - gang members turn on V in districts where their gang holds, or is
//    attacking, one of V's rackets (any NPC of that gang that spawns there);
//  - fights at a racket's marked location: defending it during an attack, with
//    V's posted crew fighting beside V, and taking a lost racket back (clear
//    everyone out, or for some places hold an upload point under fire);
//  - street fights between two gangs at war, the story's lieutenant, and
//    storming a gang's stronghold in waves;
//  - jobs V does in person: hit a stash, lean on a witness, or drive a car or
//    truck to a drop;
//  - V's own people standing at V's rackets when V is near.
// Spawning uses Codeware's DynamicEntitySystem. CET calls Update() on its tick.

module CrimeEmpire

// ---- hostile turf --------------------------------------------------------

public abstract class CEWorldUtil {
    // Whether somebody appearing there would do so before the eyes of whoever
    // stands at from, or at their back.
    public static func IsAhead(from: Vector4, forward: Vector4, spot: Vector4) -> Bool {
        let way = new Vector4(spot.X - from.X, spot.Y - from.Y, 0.0, 0.0);
        let far = SqrtF(way.X * way.X + way.Y * way.Y);
        return far < 12.0 || (way.X * forward.X + way.Y * forward.Y) / far > 0.25;
    }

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
        if Equals(t, gamedataAffiliation.Maelstrom) { return "maelstrom"; }
        if Equals(t, gamedataAffiliation.TheMox) { return "mox"; }
        if Equals(t, gamedataAffiliation.Scavengers) { return "scavengers"; }
        if Equals(t, gamedataAffiliation.Wraiths) { return "wraiths"; }
        if Equals(t, gamedataAffiliation.Aldecaldos) { return "aldecaldos"; }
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

    public static func SetStance(npc: ref<ScriptedPuppet>, target: ref<GameObject>, stance: EAIAttitude) -> Void {
        if !IsDefined(npc) || !IsDefined(target) { return; }
        let agent = npc.GetAttitudeAgent();
        let other = target.GetAttitudeAgent();
        if IsDefined(agent) && IsDefined(other) { agent.SetAttitudeTowards(other, stance); }
    }

    // Two NPCs at each other: hostile both ways, and each knows about the other.
    public static func MakeFight(a: ref<ScriptedPuppet>, b: ref<ScriptedPuppet>) -> Void {
        CEWorldUtil.MakeHostile(a, b, false);
        CEWorldUtil.MakeHostile(b, a, false);
        TargetTrackingExtension.InjectThreat(a, b);
        TargetTrackingExtension.InjectThreat(b, a);
    }
}

// Checks a gang member a moment after it appears, once its record is ready.
public class CEHostileTurfCheck extends DelayCallback {
    public let npc: wref<NPCPuppet>;

    public func Call() -> Void {
        let npc = this.npc;
        if !IsDefined(npc) || npc.IsDead() || ScriptedPuppet.IsDefeated(npc) { return; }
        if npc.IsPlayerCompanion() || npc.IsPrevention() || npc.IsVendor() || npc.IsCrowd() || npc.IsCharacterCivilian() { return; }
        if npc.HasTag(n"CrimeEmpire.Spawned") { return; }
        let gang = CEWorldUtil.GangOf(npc);
        if StrLen(gang) == 0 { return; }
        let game = npc.GetGame();
        let system = CrimeEmpireSystem.GetInstance(game);
        let player = GetPlayer(game);
        if !IsDefined(system) || !IsDefined(player) { return; }
        let chain = system.GetPlayerDistrictChain();
        let hostile = system.IsGangHostileIn(gang, chain);
        // Where V runs the district, the local gang keeps its head down.
        let respect = system.GangRespectIn(gang, chain);
        if respect == 0 && CEGround.KeepsPeace(system, gang, chain) { respect = 1; }
        if !hostile && respect == 0 { return; }
        // Somebody a quest or a gig put there, or who guards a place with its own security
        // (a gig's building, a gang's compound), is as the game made them: V may be there to rob them.
        let quest = npc.IsQuest();
        let secured = npc.IsConnectedToSecuritySystem();
        let who = TDBID.ToStringDEBUG(npc.GetRecordID()) + " (" + gang + ", " + (quest ? "quest" : "not quest") + ", " + (secured ? "guards a place" : "on the street") + ")";
        if quest || secured {
            system.Debug("turf: left as the game made them: " + who);
            return;
        }
        if hostile {
            CEWorldUtil.MakeHostile(npc, player, false);
            system.Debug("turf: made hostile: " + who);
            return;
        }
        // Night City Remembers has this gang hostile for what V did to it: that stands.
        if CERemembers.Street(hostile, respect, CERemembers.Hostile(game, gang)) == 0 {
            system.Debug("turf: left hostile, as Night City Remembers has them: " + who);
            return;
        }
        // Never friendly: the game lets nobody raise a hand against a friend, whatever comes of it.
        CEWorldUtil.SetStance(npc, player, EAIAttitude.AIA_Neutral);
        system.Debug("turf: made neutral: " + who);
    }
}

// In the main menu's world. Asking takes Codeware; without it nobody asks.
@if(ModuleExists("Codeware"))
public static func CEIsPreGame() -> Bool {
    let handler = GameInstance.GetSystemRequestsHandler();
    return IsDefined(handler) && handler.IsPreGame();
}

@if(!ModuleExists("Codeware"))
public static func CEIsPreGame() -> Bool { return false; }

@wrapMethod(NPCPuppet)
protected cb func OnGameAttached() -> Bool {
    // Night City Remembers looks at whoever appears once this returns, whichever of the two
    // wraps the other, and leaves quest people be: one of ours is one for that moment.
    let spared = !CEIsPreGame() && CERemembers.Spares(this);
    if spared { this.CEMarkQuest(true); }
    let result = wrappedMethod();
    if CEIsPreGame() { return result; }
    if spared {
        let over = new CESparedCheck();
        over.npc = this;
        GameInstance.GetDelaySystem(this.GetGame()).DelayCallback(over, 1.0, false);
    }
    let check = new CEHostileTurfCheck();
    check.npc = this;
    GameInstance.GetDelaySystem(this.GetGame()).DelayCallback(check, 1.5, false);
    return result;
}

// The quest mark on somebody, which the game keeps to the object itself.
@addMethod(NPCPuppet)
public func CEMarkQuest(on: Bool) -> Void {
    this.MarkAsQuest(on);
    if !on { this.RequestHUDRefresh(); }
}

// Takes the quest mark off one of ours again, once Night City Remembers has looked.
public class CESparedCheck extends DelayCallback {
    public let npc: wref<NPCPuppet>;

    public func Call() -> Void {
        if IsDefined(this.npc) { this.npc.CEMarkQuest(false); }
    }
}

// ---- fights at a racket ----------------------------------------------------

public abstract class CEWorldConfig {
    public static func StartRange() -> Float { return 120.0; }   // V this close: the fight starts
    public static func AbortRange() -> Float { return 300.0; }   // V this far: it is called off
    public static func WearRange() -> Float { return 60.0; }
    public static func NavmeshRadius() -> Float { return 20.0; }
    public static func StuckRange() -> Float { return 30.0; }
    public static func StuckSeconds() -> Float { return 60.0; }
    public static func HereRange() -> Float { return 60.0; }     // V further from the fight than this: nobody is stuck, V isn't there
    public static func FootRadius() -> Float { return 24.0; }    // attackers on foot start about this far from the racket
    public static func WearLeaveRange() -> Float { return 150.0; }
    public static func CleanupRange() -> Float { return 150.0; }
    public static func UploadRange() -> Float { return 6.0; }
    public static func UploadSeconds() -> Float { return 90.0; }
    public static func WaveSeconds() -> Float { return 25.0; }

    public static func SkirmishRange() -> Float { return 80.0; }
    public static func SkirmishSize() -> Int32 { return 5; }
    public static func SkirmishSeconds() -> Float { return 240.0; }
    public static func StrongholdWaves() -> Int32 { return 3; }

    // Tougher members, mixed into the story's fights. The self-test asks the game for every record
    // here, in BossRecord and in GangRecords (bosses.cast.rules): ten of the first set were not in it.
    public static func EliteRecords(gang: String) -> array<String> {
        if Equals(gang, "tyger") { return ["Character.tyger_claws_gangster3_ranged3_sidewinder_ma", "Character.tyger_claws_biker3_shotgun2_tactician_wa", "Character.tyger_claws_kunoichi_fmelee3_katana_wa_elite"]; }
        if Equals(gang, "valentinos") { return ["Character.valentinos_elite2_ranged3_dual_ma_rare", "Character.valentinos_machete_hmelee3_machete_mb_elite", "Character.valentinos_strong2_shotgun2_igla_ma_rare"]; }
        if Equals(gang, "sixth") { return ["Character.sixthstreet_veteran3_ranged2_ajax_ma", "Character.sixthstreet_patrol2_shotgun3_satara_ma_elite"]; }
        if Equals(gang, "animals") { return ["Character.animals_elite3_shotgun3_carnage_mba_elite", "Character.animals_grunt3_gunner2_defender_mb_rare", "Character.animals_elite2_ranged3_burya_mba_rare"]; }
        if Equals(gang, "voodoo") { return ["Character.voodooboys_grunt3coat_shotgun3_zhuo_ma_elite", "Character.voodooboys_netrunner2_netrunner2_lexington_ma_rare", "Character.voodooboys_grunt1_fmelee2rare_baseball_ma_rare"]; }
        // The six added later: every name is in the list Cyber Engine Tweaks ships for the game (tweakdbstr).
        if Equals(gang, "maelstrom") { return ["Character.maelstrom_strong_gunner2_defender_mb_rare", "Character.maelstrom_fast_fmelee3_mantis_wa_elite", "Character.maelstrom_fast_sniper2_grad_ma"]; }
        if Equals(gang, "mox") { return ["Character.the_mox_elite2_fmelee2_machete_wa_rare", "Character.the_mox_elite2_fmelee2_knife_wa_rare"]; }
        if Equals(gang, "scavengers") { return ["Character.scavenger_strong3_gunner2_defender_mb_rare", "Character.scavenger_fast3_fmelee3_machete_wa_elite", "Character.scavenger_elite2_shotgun_tactician_ma"]; }
        if Equals(gang, "wraiths") { return ["Character.wraiths_warrior3_shotgun3_satara_ma_elite", "Character.wraiths_warrior3_ranged3_quasar_wa_rare", "Character.wraiths_operator3_shotgun2_crusher_ma_rare"]; }
        if Equals(gang, "aldecaldos") { return ["Character.aldecaldos_grunt2_sniper2_sor22_wa_elite"]; }
        if Equals(gang, "scrappers") { return ["Character.scrappers_elite2_shotgun_igla_ma", "Character.scrappers_ranged2_ajax_wa"]; }
        return ["Character.high_kurtz_elite3_shotgun3_shotgun_ma_elite", "Character.kurtz_recon_sniper2_achilles_ma_rare"];
    }

    public static func BossRecord(gang: String) -> String {
        if Equals(gang, "tyger") { return "Character.tyger_claws_biker3_shotgun3_zhuo_ma_elite"; }
        if Equals(gang, "valentinos") { return "Character.valentinos_elite3_ranged3_dual_ma_elite"; }
        if Equals(gang, "sixth") { return "Character.sixthstreet_officer_officer_overture_ma"; }
        if Equals(gang, "animals") { return "Character.animals_elite3_gunner3_hmg_mba_elite"; }
        if Equals(gang, "voodoo") { return "Character.voodooboys_netrunner3_netrunner3_quasar_wa_elite"; }
        if Equals(gang, "maelstrom") { return "Character.maelstrom_officer_officer_lexington_ma"; }
        if Equals(gang, "mox") { return "Character.the_mox_elite3_fmelee3_mantis_wa_elite"; }
        if Equals(gang, "scavengers") { return "Character.scavenger_butcher3_hmelee2_machete_mb_rare"; }
        if Equals(gang, "wraiths") { return "Character.wraiths_strong_gunner3_hmg_mb_elite"; }
        if Equals(gang, "aldecaldos") { return "Character.aldecaldos_grunt2_sniper2_sor22_wa_elite"; }
        if Equals(gang, "scrappers") { return "Character.scrappers_elite2_shotgun_igla_ma"; }
        return "Character.bou_kurtz_elite3_gunner3_HMG_mb_elite";
    }

    public static func StandRange() -> Float { return 70.0; }    // V this close: guards take their places
    public static func StandLeaveRange() -> Float { return 120.0; }
    public static func TagRange() -> Float { return 40.0; }      // V this close: V's people are marked
    public static func LastFew() -> Int32 { return 2; }           // this many enemies left: they are marked
    public static func NudgeSeconds() -> Float { return 15.0; }
    public static func LostSeconds() -> Float { return 90.0; }
    public static func LostRange() -> Float { return 20.0; }

    public static func LeanRange() -> Float { return 5.0; }
    public static func LeanSeconds() -> Float { return 8.0; }
    public static func DropRange() -> Float { return 25.0; }

    public static func TruckRecord() -> String { return "Vehicle.v_standard3_thorton_mackinaw_player"; }

    // The car a boost is after; the same one each time for the same job.
    public static func CarRecord(pick: Int32) -> String {
        let cars = ["Vehicle.v_sport1_herrera_outlaw_player", "Vehicle.v_sport1_rayfield_caliburn_player", "Vehicle.v_sport2_mizutani_shion_player", "Vehicle.v_standard2_villefort_cortes_player", "Vehicle.v_sport1_quadra_turbo_player"];
        return cars[pick % ArraySize(cars)];
    }

    // Ordinary armed members of each gang (records from the game's TweakDB).
    public static func GangRecords(gang: String) -> array<String> {
        if Equals(gang, "corpo") {
            return ["Character.arasaka_security1_ranged1_kenshin_ma", "Character.arasaka_guard2_ranged1_yukimura_wa", "Character.arasaka_guard2_ranged1_shingen_ma", "Character.security_guard1_ranged1_nue_wa"];
        }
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
        if Equals(gang, "maelstrom") {
            return ["Character.maelstrom_grunt1_melee1_wrench_ma", "Character.maelstrom_grunt1_ranged1_copperhead_ma", "Character.maelstrom_grunt1_ranged1_lexington_wa", "Character.maelstrom_grunt2_ranged2_ajax_ma"];
        }
        if Equals(gang, "mox") {
            return ["Character.the_mox_1_melee2_baseball_wa", "Character.the_mox_1_ranged1_lexington_wa", "Character.the_mox_1_ranged1_pulsar_wa"];
        }
        if Equals(gang, "scavengers") {
            return ["Character.scavenger_grunt1_melee1_tireiron_ma", "Character.scavenger_grunt1_ranged1_nova_ma", "Character.scavenger_grunt1_ranged1_pulsar_wa", "Character.scavenger_grunt2_ranged2_copperhead_ma"];
        }
        if Equals(gang, "wraiths") {
            return ["Character.wraiths_grunt1_melee1_tireiron_ma", "Character.wraiths_grunt1_ranged1_nova_ma", "Character.wraiths_grunt1_ranged1_pulsar_wa", "Character.wraiths_grunt2_ranged2_copperhead_ma"];
        }
        if Equals(gang, "aldecaldos") {
            return ["Character.aldecaldos_grunt2_melee2__ma", "Character.aldecaldos_grunt2_sniper2_sor22_wa_elite"];
        }
        if Equals(gang, "scrappers") {
            return ["Character.scrappers_grunt1_melee1_pipewrench_ma", "Character.scrappers_grunt1_ranged1_nova_ma", "Character.scrappers_grunt1_ranged1_pulsar_wa", "Character.scrappers_ranged2_copperhead_ma"];
        }
        return ["Character.bou_kurtz_grunt1_ranged1_handgun_ma", "Character.bou_kurtz_grunt1_ranged1_saratoga_ma", "Character.high_kurtz_grunt1_ranged1_saratoga_wa"];
    }

    public static func GuardRecords() -> array<String> {
        return ["Character.afterlife_merc_generic_medium_range_friendly", "Character.afterlife_merc_generic_medium_range_m_medium", "Character.afterlife_merc_fast_melee_m_medium"];
    }
}

@if(ModuleExists("Codeware"))
public class CrimeEmpireWorld extends ScriptableSystem {
    private let m_kind: Int32;          // 0 none, 1 defending an attack, 2 retake (clear out), 3 retake (upload), 4 wear-down,
                                        // 5 street fight between gangs, 6 the story's lieutenant, 7 stronghold,
                                        // 8 a job V is doing in person, 9 trouble (Trouble.reds)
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
    private let m_preview: array<EntityID>;   // Debug > Spots: somebody on every post, to look at
    private let m_previewMet: array<EntityID>;
    private let m_pinsThere: Int32;   // how many of m_pins the game had, last tick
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
    private let m_newborn: array<EntityID>; // asked for, and not seen in the world yet
    private let m_newbornAge: array<Float>;

    private let m_rivals: array<EntityID>;  // street fight: the second gang
    private let m_rivalGang: String;
    private let m_wave: Int32;              // stronghold wave now on the street
    private let m_waveSeen: Int32;          // m_seen when that wave was sent
    private let m_standAt: String;          // V's racket whose guards are out
    private let m_standing: array<EntityID>;
    private let m_standPos: Vector4;        // where that racket's spot was when they came
    private let m_tagged: array<EntityID>;  // people with a marker over their head
    private let m_tagPins: array<NewMappinID>;
    private let m_lastLeft: Int32;          // enemies left when last checked
    private let m_ran: array<EntityID>;     // enemies whose nerve CyberBane broke: beaten, and let go
    private let m_sinceKill: Float;         // seconds since that changed
    private let m_nudge: Float;
    private let m_boss: EntityID;           // the lieutenant, or a stronghold's boss
    private let m_greeted: array<EntityID>; // of those, the ones told V is a friend
    private let m_jobKind: Int32;           // as CEJob.kind
    private let m_jobCode: Int32;           // which job this is, in case V drops it and takes another
    private let m_witness: EntityID;
    private let m_witnessSeen: Bool;
    private let m_lean: Float;              // seconds V has leaned on the witness
    private let m_ride: EntityID;           // the car or truck to deliver
    private let m_rideReady: Bool;          // it is in the world and unlocked
    private let m_driving: Bool;            // V has taken it
    private let m_ambushed: Bool;
    private let m_lost: Float;              // seconds V has been away from it
    private let m_leftBehind: array<EntityID>;
    private let m_told: Bool;               // features know about the fight under way
    private let m_cars: array<ref<CEArrival>>;  // attackers on their way by car
    private let m_carPeople: array<EntityID>;   // who came that way: the game's, not Codeware's
    private let m_carsLeft: array<EntityID>;    // cars standing about afterwards
    private let m_leaving: array<EntityID>;     // cars and people turned back, until they are gone
    private let m_leaveIn: Float;               // until those are told again
    private let m_carsOff: array<Uint32>;       // asked for, but the fight is over
    private let m_byCar: Int32;                 // how many got out of one in this fight
    private let m_log: array<String>;

    // Lines for CET's log; the Lua tick prints and clears them (TakeLog).
    public func Log(text: String) -> Void {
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
        let place = this.Empire().PlaceName(this.m_racket);
        if this.m_kind == 5 {
            return "Street fight by the " + place + ": " + IntToString(this.Standing(this.m_enemies)) + " " + this.Empire().FindGang(this.m_gang).name + " against " + IntToString(this.Standing(this.m_rivals)) + " " + this.Empire().FindGang(this.m_rivalGang).name;
        }
        if this.m_kind == 8 {
            let job = this.Empire().GetMyJob();
            return IsDefined(job) ? "On the job: " + job.title : "";
        }
        if this.m_kind == 6 {
            return CEStory.Lieutenant(this.m_gang) + " is at the " + place + ": " + IntToString(this.EnemiesLeft()) + " left";
        }
        if this.m_kind == 7 {
            return "Storming the " + place + ": wave " + IntToString(this.m_wave) + "/" + IntToString(CEWorldConfig.StrongholdWaves()) + ", " + IntToString(this.EnemiesLeft()) + " left";
        }
        if this.m_kind == 4 {
            return "Wearing down the " + this.Empire().FindGang(this.m_gang).name + " at the " + place + ": " + IntToString(this.Empire().GetWear(this.m_racket)) + "/" + IntToString(this.Empire().WearTarget(this.m_racket)) + " taken out";
        }
        if this.m_kind == 9 {
            return "Trouble at the " + place + ": " + IntToString(this.EnemiesLeft()) + " " + this.Empire().FindGang(this.m_gang).name + " left" + this.ClockText(this.Empire());
        }
        let what = this.m_kind == 1 ? "Defending" : "Taking back";
        let status = what + " the " + place + ": " + IntToString(this.EnemiesLeft()) + " " + this.Empire().FindGang(this.m_gang).name + " left";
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
        this.AgeNewborn(dt);
        this.FinishDespawns();
        if !this.m_announced {
            this.m_announced = true;
            this.Log("running");
        }
        this.UpdatePins(empire);
        this.TidyRides(player);
        this.TidyCars(player, dt);
        this.UpdateStanding(empire, player);
        this.UpdateTags(empire, player);
        let features = empire.Features();
        for f in features { f.WorldTick(this, empire, player, dt); }
        if this.m_kind == 0 {
            // No new fight while V is down (the old one just ended on V's death).
            // Nor while somebody else is played, or V is in a fight of CyberBane's that V took a side in.
            if player.IsDead() || ScriptedPuppet.IsDefeated(player) || player.IsReplacer() || CEBane.Holds(empire) { return; }
            this.LookForFight(empire, player);
            if this.m_kind != 0 { this.TellBegan(empire); }
        } else {
            this.RunFight(empire, player, dt);
        }
    }

    // ---- map pins on contested rackets ----------------------------------

    private func CountPins() -> Int32 {
        let mappins = GameInstance.GetMappinSystem(this.GetGameInstance());
        let n = 0;
        for pin in this.m_pins { if CEPins.IsOurs(mappins.GetMappin(pin)) { n += 1; } }
        return n;
    }

    // At once, for the map's own row: nothing ticks while the map is open.
    public func RefreshPins() -> Void {
        let empire = CrimeEmpireSystem.GetInstance(this.GetGameInstance());
        if IsDefined(empire) { this.UpdatePins(empire); }
    }

    private func UpdatePins(empire: ref<CrimeEmpireSystem>) -> Void {
        let wanted: array<String>;
        let sieges = empire.GetSieges();
        let retakes = empire.GetRetakes();
        for id in sieges {
            if empire.HasFightLocation(id) { ArrayPush(wanted, id); }
        }
        for id in retakes {
            if empire.HasLocation(id) { ArrayPush(wanted, id); }
        }
        if empire.IsStrongholdOpen() { ArrayPush(wanted, "stronghold"); }
        let lieutenant = empire.GetLieutenantAt();
        if StrLen(lieutenant) > 0 && !ArrayContains(wanted, lieutenant) { ArrayPush(wanted, lieutenant); }
        let warSite = empire.GetWarSite();
        if StrLen(warSite) > 0 && !ArrayContains(wanted, warSite) { ArrayPush(wanted, warSite); }
        if empire.HasMyJob() { ArrayPush(wanted, "job"); }
        if empire.HasFightLocation("trouble") { ArrayPush(wanted, "trouble"); }
        if empire.HasFightLocation("errand") { ArrayPush(wanted, "errand"); }
        let quiet = CEPins.Quiet(empire, wanted);
        for id in quiet { ArrayPush(wanted, id); }
        // What each pin says and where it is, so that a racket's new spot, or the next
        // trouble under the same name, moves it. A job's goes to the drop once V has the ride.
        let key = "";
        for id in wanted {
            let at = empire.GetFightLocation(id);
            if Equals(id, "job") && this.m_driving { at = empire.GetMyJobDrop(); }
            key += id + " (" + (ArrayContains(quiet, id) ? CEPins.QuietNote(empire, id) : CEPins.Title(empire, id)) + ") " + IntToString(RoundF(at.X)) + "," + IntToString(RoundF(at.Y)) + "," + IntToString(RoundF(at.Z)) + ";";
        }
        // Put back a pin something else took away. Only one that was there to
        // begin with, so a pin the game never lists is not made over and over.
        let there = this.CountPins();
        let lost = there < this.m_pinsThere;
        this.m_pinsThere = there;
        if Equals(key, this.m_pinKey) && !lost { return; }
        if lost && Equals(key, this.m_pinKey) { this.Log("a pin was taken off the map; putting it back"); }
        this.m_pinKey = key;
        this.m_pinsThere = 0;
        let mappins = GameInstance.GetMappinSystem(this.GetGameInstance());
        for pin in this.m_pins { mappins.UnregisterMappin(pin); }
        ArrayClear(this.m_pins);
        this.Log("pins: " + (StrLen(key) > 0 ? key : "none"));
        for id in wanted {
            let data: MappinData;
            data.mappinType = t"Mappins.QuestDynamicMappinDefinition";
            // Not CustomPositionVariant: that is V's own waypoint, and the map
            // removes it on a right click. With this one a click sets the route.
            data.variant = gamedataMappinVariant.Zzz12_WorldEncounterVariant;
            data.active = true;
            data.visibleThroughWalls = true;
            let drop = Equals(id, "job") && this.m_driving;
            if ArrayContains(quiet, id) {
                data.visibleThroughWalls = false;
                data.debugCaption = CEPins.Caption(empire.PlaceName(id), CEPins.QuietNote(empire, id), "black_market_vendor", empire.IsOwned(id) ? 1 : 2);
            } else {
                data.debugCaption = CEPins.Caption(CEPins.Title(empire, id), CEPins.Note(empire, id), CEPins.Picture(empire, id));
            }
            ArrayPush(this.m_pins, mappins.RegisterMappin(data, drop ? empire.GetMyJobDrop() : CEPins.Aside(empire.GetFightLocation(id))));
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
        let lieutenant = empire.GetLieutenantAt();
        let warSite = empire.GetWarSite();
        // A skipped place (fight could not be staged, or called off) stays
        // skipped until it is no longer contested or V has walked away from it.
        if StrLen(this.m_skip) > 0 {
            let contested = ArrayContains(sieges, this.m_skip) || ArrayContains(retakes, this.m_skip) || ArrayContains(wearable, this.m_skip)
                || Equals(lieutenant, this.m_skip) || (Equals(this.m_skip, "stronghold") && empire.IsStrongholdOpen()) || (Equals(this.m_skip, "job") && empire.HasMyJob())
                || (Equals(this.m_skip, "trouble") && empire.HasFightLocation("trouble"));
            if !contested || (empire.HasFightLocation(this.m_skip) && Vector4.Distance(here, empire.GetFightLocation(this.m_skip)) > CEWorldConfig.WearLeaveRange()) {
                this.m_skip = "";
            }
        }
        for id in sieges {
            if this.InReach(empire, id, here, CEWorldConfig.StartRange()) {
                this.Begin(empire, id, 1);
                return;
            }
        }
        for id in retakes {
            if this.InReach(empire, id, here, CEWorldConfig.StartRange()) {
                let b = empire.FindBusiness(id);
                this.Begin(empire, id, b.hackRetake ? 3 : 2);
                return;
            }
        }
        // A rescue starts closer in; the rest are at one of V's rackets.
        if this.InReach(empire, "trouble", here, CETrouble.Kind(empire) == 3 ? CEWorldConfig.SkirmishRange() : CEWorldConfig.StartRange()) {
            this.Begin(empire, "trouble", 9);
            return;
        }
        if empire.IsStrongholdOpen() && this.InReach(empire, "stronghold", here, CEWorldConfig.SkirmishRange()) {
            this.Begin(empire, "stronghold", 7);
            return;
        }
        if StrLen(lieutenant) > 0 && this.InReach(empire, lieutenant, here, CEWorldConfig.SkirmishRange()) {
            this.Begin(empire, lieutenant, 6);
            return;
        }
        if empire.HasMyJob() && this.InReach(empire, "job", here, CEWorldConfig.SkirmishRange()) {
            this.Begin(empire, "job", 8);
            return;
        }
        for id in wearable {
            if this.InReach(empire, id, here, CEWorldConfig.WearRange()) {
                this.Begin(empire, id, 4);
                return;
            }
        }
        if StrLen(warSite) > 0 && this.InReach(empire, warSite, here, CEWorldConfig.SkirmishRange()) {
            this.Begin(empire, warSite, 5);
        }
    }

    private func InReach(empire: ref<CrimeEmpireSystem>, id: String, here: Vector4, range: Float) -> Bool {
        return !Equals(id, this.m_skip) && empire.HasFightLocation(id) && Vector4.Distance(here, empire.GetFightLocation(id)) < range;
    }

    private func Begin(empire: ref<CrimeEmpireSystem>, id: String, kind: Int32) -> Void {
        let place = empire.PlaceName(id);
        this.m_kind = kind;
        this.m_racket = id;
        // The story's lieutenant may be waiting at a racket on another gang's turf.
        this.m_gang = kind == 6 ? empire.GetStoryGang() : empire.GangAt(id);
        this.m_rivalGang = "";
        let nobody: EntityID;
        this.m_boss = nobody;
        this.m_wave = 0;
        this.m_waveSeen = 0;
        this.m_lastLeft = -1;
        this.m_sinceKill = 0.0;
        this.m_nudge = 0.0;
        ArrayClear(this.m_rivals);
        this.m_spawnedAny = false;
        this.m_seen = 0;
        this.m_elapsed = 0.0;
        this.m_retried = false;
        this.m_upload = 0.0;
        this.m_waveTimer = 0.0;
        ArrayClear(this.m_enemies);
        ArrayClear(this.m_guards);
        ArrayClear(this.m_wired);
        ArrayClear(this.m_ran);
        ArrayClear(this.m_corpses);
        ArrayClear(this.m_cars);
        this.m_byCar = 0;
        if this.m_cleanup {
            this.m_cleanup = false;
            this.DespawnTagged(n"CrimeEmpire.Enemy");
        }
        if !GameInstance.GetDynamicEntitySystem().IsReady() {
            this.Log("Codeware entity system not ready; waiting");
            this.m_kind = 0;
            return;
        }

        let center = empire.GetFightLocation(id);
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
        this.m_centerNav = this.SnapCenter(nav, center);
        // Fast-travel points sit on a terminal or a wall: spawn around the
        // walkable ground beside it, not around the pin itself.
        center = this.m_centerNav;
        ArrayClear(this.m_watch);
        ArrayClear(this.m_watchSince);
        let g = empire.FindGang(this.m_gang);
        let enemies: Int32 = 0;
        this.Log("begin kind " + IntToString(kind) + " at " + id + " (" + FloatToString(center.X) + ", " + FloatToString(center.Y) + ", " + FloatToString(center.Z) + "), Codeware ready " + ToString(GameInstance.GetDynamicEntitySystem().IsReady()));
        if kind == 8 {
            this.StartJob(empire, center);
            return;
        }
        if kind == 1 {
            let force = empire.GetForce(id);
            enemies = empire.AttackerCount(id);
            this.Log("attack level " + IntToString(force) + ": " + IntToString(enemies) + " attackers, pressure " + IntToString(empire.GetPressure(this.m_gang)));
            this.CallGuards(empire, id, center);
            this.Say(empire.IsTurfWar(id) ? "Turf war! Drive the " + g.name + " off your streets, or they take the " + place + "." : (force == 1 ? "A few " + g.name + " hotheads are" : (force == 2 ? "A " + g.name + " crew is" : "The " + g.name + " are")) + (this.ComeByCar(empire, kind) ? " driving up to the " : " at the ") + place + ". Drive them off!");
        } else if kind == 4 {
            enemies = this.WearCap(empire);
            this.Say("The " + g.name + " hold the " + place + ". Take out enough of them and they'll give it up (" + IntToString(empire.GetWear(id)) + "/" + IntToString(empire.WearTarget(id)) + ").");
        } else if kind == 9 {
            enemies = CETrouble.Count(empire);
            let what = CETrouble.Kind(empire);
            if what != 3 { this.CallGuards(empire, CETrouble.Racket(empire), center); }
            this.Say(what == 2 ? "They're setting charges at the " + place + ". Stop them before it blows!" : (what == 3 ? "This is where they're held. Clear the " + g.name + " out." : "The " + g.name + (this.ComeByCar(empire, kind) ? " are driving up to the " : " are at the ") + place + ". Drive them off!"));
        } else if kind == 5 {
            this.StartSkirmish(empire, center);
            return;
        } else if kind == 6 {
            enemies = 5;
            this.EnlistStanding(id);
            this.SpawnBoss(center);
            this.Say(CEStory.Lieutenant(this.m_gang) + " is waiting at the " + place + ", and not alone.");
        } else if kind == 7 {
            let crew = empire.GetReadyCrew();
            let k = 0;
            while k < crew {
                this.SpawnGuard(center, k, crew);
                k += 1;
            }
            this.SpawnWave(empire, center);
            return;
        } else {
            enemies = 6 + g.strength / 10 + 2 * empire.HeldCount(this.m_gang);
            this.Say(kind == 3 ? "Get to the access point at the " + place + " and hold it until the upload finishes." : "The " + g.name + " are dug in at the " + place + ". Clear them all out.");
        }
        if this.ComeByCar(empire, kind) {
            this.SendCars(Min(enemies, 12));
            return;
        }
        let n = 0;
        while n < Min(enemies, 12) {
            this.SpawnEnemy(center, n, enemies, kind == 1 || kind == 4 || kind == 9 ? 12.0 : 10.0);
            n += 1;
        }
    }

    // A racket's posted guards and hired guns, for a fight there. Whoever is
    // already standing there fights; only the rest are sent for.
    private func CallGuards(empire: ref<CrimeEmpireSystem>, id: String, center: Vector4) -> Void {
        let posted = empire.GetGuards(id);
        let guards = ArraySize(posted);
        if empire.HasUpgrade(id, 3) { guards += 2; }
        let i = empire.IsTurfWar(id) ? 0 : this.EnlistStanding(id);
        while i < guards {
            this.SpawnGuard(center, i, guards);
            i += 1;
        }
    }

    // Seconds before sabotage goes off, for the notices; "" in any other fight.
    private func ClockText(empire: ref<CrimeEmpireSystem>) -> String {
        if this.m_kind != 9 || CETrouble.Kind(empire) != 2 || !CETrouble.IsTakenOn(empire) { return ""; }
        return ", " + IntToString(Max(RoundF(CETroubleConfig.SabotageSeconds() - this.m_waveTimer), 0)) + " s to go";
    }

    // The nearest walkable ground to a fight's centre, within a few steps of it.
    public func SnapCenter(nav: ref<NavigationSystem>, center: Vector4) -> Vector4 {
        let ring = 0;
        while ring < 4 {
            let step = 0;
            while step < (ring == 0 ? 1 : 8) {
                let angle = 0.7854 * Cast<Float>(step);
                let r = 1.5 * Cast<Float>(ring);
                let probe = new Vector4(center.X + CosF(angle) * r, center.Y + SinF(angle) * r, center.Z + 0.5, 1.0);
                let snapped = nav.GetNearestNavmeshPointBelowOnlyHumanNavmesh(probe, 1.0, 5);
                if !Vector4.IsZero(snapped) && AbsF(snapped.Z - center.Z) < 4.0 { return snapped; }
                step += 1;
            }
            ring += 1;
        }
        this.Log("no walkable ground beside the spot");
        return center;
    }

    private func StartSkirmish(empire: ref<CrimeEmpireSystem>, center: Vector4) -> Void {
        empire.MarkSkirmish();
        let war = empire.WarAt(this.m_racket);
        this.m_gang = empire.GetWarA(war);
        this.m_rivalGang = empire.GetWarB(war);
        let each = CEWorldConfig.SkirmishSize();
        let n = 0;
        while n < each {
            // Two arcs facing each other across the centre.
            let a = this.SpawnGangster(this.m_gang, center, n, each * 2 + 2, 12.0);
            let b = this.SpawnGangster(this.m_rivalGang, center, n + each + 1, each * 2 + 2, 12.0);
            if EntityID.IsDefined(a) { ArrayPush(this.m_enemies, a); }
            if EntityID.IsDefined(b) { ArrayPush(this.m_rivals, b); }
            n += 1;
        }
        this.Say("The " + empire.FindGang(this.m_gang).name + " and the " + empire.FindGang(this.m_rivalGang).name + " are fighting it out here.");
    }

    private func RunFight(empire: ref<CrimeEmpireSystem>, player: ref<PlayerPuppet>, dt: Float) -> Void {
        if this.m_kind == 5 {
            this.RunSkirmish(empire, player, dt);
            return;
        }
        if this.m_kind == 8 {
            this.RunJob(empire, player, dt);
            return;
        }
        let place = empire.PlaceName(this.m_racket);
        let center = empire.GetFightLocation(this.m_racket);
        let distance = Vector4.Distance(player.GetWorldPosition(), center);
        let stillOn: Bool;
        if this.m_kind == 1 {
            stillOn = empire.IsUnderSiege(this.m_racket);
        } else if this.m_kind == 4 {
            let wearable = empire.GetWearable();
            stillOn = ArrayContains(wearable, this.m_racket);
        } else if this.m_kind == 6 {
            stillOn = Equals(empire.GetLieutenantAt(), this.m_racket);
        } else if this.m_kind == 7 {
            stillOn = empire.IsStrongholdOpen();
        } else if this.m_kind == 9 {
            stillOn = empire.HasFightLocation("trouble");
        } else {
            stillOn = empire.IsRetaking(this.m_racket) && empire.IsHeld(this.m_racket);
        }
        let range = this.m_kind == 4 ? CEWorldConfig.WearLeaveRange() : CEWorldConfig.AbortRange();
        if !stillOn || distance > range || player.IsDead() {
            if stillOn { this.Say("You left the fight at the " + place + "."); }
            // Nobody else will stop the charges, if V had taken it on.
            if stillOn && this.m_kind == 9 && CETrouble.Kind(empire) == 2 && CETrouble.IsTakenOn(empire) && !player.IsDead() { CETrouble.Report(empire, false); }
            this.End(true);
            return;
        }

        this.RunCars(player, dt);
        this.Wire(player);
        this.Recycle(player, this.m_centerNav, dt);

        // Nobody showed up: try once more right around V, then leave it to the dice.
        this.m_elapsed += dt;
        if this.m_seen == 0 && this.Riding() == 0 && this.m_elapsed >= 8.0 {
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
                // Without the lieutenant there would be nobody to beat.
                if this.m_kind == 6 { this.SpawnBoss(here); }
            } else if this.m_elapsed >= 16.0 {
                this.Log("still nothing after the retry; giving up on " + this.m_racket);
                this.Say("The fight at the " + place + " could not be staged." + (this.m_kind == 1 ? " Your guards will have to hold it." : " Come back later."));
                this.m_skip = this.m_racket;
                this.End(true);
                return;
            }
        }

        let left = this.EnemiesLeft();
        this.ChaseLastFew(player, left, dt);
        if this.m_kind == 4 {
            this.RunWear(empire, this.m_centerNav, left, dt);
            return;
        }
        if this.m_kind == 3 {
            if distance < CEWorldConfig.UploadRange() {
                this.m_upload += dt;
            }
            this.m_waveTimer += dt;
            if this.m_waveTimer >= CEWorldConfig.WaveSeconds() {
                this.m_waveTimer = 0.0;
                this.SpawnEnemy(this.m_centerNav, 0, 2, 14.0);
                this.SpawnEnemy(this.m_centerNav, 1, 2, 14.0);
            }
            if this.m_upload >= this.UploadNeeded() {
                this.m_cleanup = true;
                this.m_cleanupAt = center;
                empire.ReportRetake(this.m_racket);
                this.End(false);
                return;
            }
            this.Say("Upload " + IntToString(RoundF(100.0 * this.m_upload / this.UploadNeeded())) + "%" + (distance < CEWorldConfig.UploadRange() ? "" : " (stay at the access point)"));
            return;
        }

        if this.m_kind == 7 {
            // The next wave comes once this one has shown up and fallen.
            this.m_waveTimer += dt;
            if this.m_seen == this.m_waveSeen {
                if left == 0 && this.m_waveTimer > 20.0 { this.SendWaveAgain(empire); }
                return;
            }
            if this.m_wave < CEWorldConfig.StrongholdWaves() {
                if left == 0 && this.m_waveTimer > 6.0 { this.SpawnWave(empire, this.m_centerNav); }
                return;
            }
        }

        if this.m_kind == 9 { CETrouble.Approach(empire, distance); }
        if this.m_kind == 9 && CETrouble.Kind(empire) == 2 && CETrouble.IsTakenOn(empire) {
            this.m_waveTimer += dt;
            if this.m_waveTimer >= CETroubleConfig.SabotageSeconds() && left > 0 {
                this.Log("out of time at " + place);
                this.m_cleanup = true;
                this.m_cleanupAt = center;
                CETrouble.Report(empire, false);
                this.End(false, true);
                return;
            }
        }

        if this.m_seen > 0 && left == 0 {
            this.Log("won at " + this.m_racket + " (" + IntToString(this.m_seen) + " enemies)");
            this.m_cleanup = true;
            this.m_cleanupAt = center;
            if this.m_kind == 1 {
                empire.ReportDefense(this.m_racket, true);
            } else if this.m_kind == 6 {
                empire.ReportLieutenant();
            } else if this.m_kind == 7 {
                empire.ReportStronghold();
            } else if this.m_kind == 9 {
                CETrouble.Report(empire, true);
            } else {
                empire.ReportRetake(this.m_racket);
            }
            this.End(false);
            return;
        }
        if this.m_seen > 0 {
            this.Say(IntToString(left) + " " + empire.FindGang(this.m_gang).name + " left" + (this.IsMarking(left) ? ", marked" : "") + this.ClockText(empire));
        }
    }

    // ---- street fights between gangs --------------------------------------

    // The two gangs fight each other; V may join in. Every body counts toward
    // the war, whoever dropped it.
    private func RunSkirmish(empire: ref<CrimeEmpireSystem>, player: ref<PlayerPuppet>, dt: Float) -> Void {
        let center = empire.GetFightLocation(this.m_racket);
        let away = Vector4.Distance(player.GetWorldPosition(), center) > CEWorldConfig.WearLeaveRange();
        let war = empire.WarBetween(this.m_gang, this.m_rivalGang);
        if war < 0 || !Equals(empire.GetWarA(war), this.m_gang) || away || player.IsDead() {
            this.End(true);
            return;
        }
        this.m_elapsed += dt;
        this.m_waveTimer += dt;
        let side = empire.GetWarSide(war);
        this.WireSide(player, this.m_enemies, this.m_rivals, side == 1 ? 1 : (side == 2 ? -1 : 0));
        this.WireSide(player, this.m_rivals, this.m_enemies, side == 2 ? 1 : (side == 1 ? -1 : 0));
        if this.m_waveTimer > 8.0 {
            // Keep them at it: a threat fades when they lose sight of each other.
            this.m_waveTimer = 0.0;
            this.Provoke(this.m_enemies, this.m_rivals);
            this.Provoke(this.m_rivals, this.m_enemies);
        }
        this.NoteRunners();
        let lostA = this.CountFallen(this.m_enemies);
        let lostB = this.CountFallen(this.m_rivals);
        if lostA != lostB { empire.AddWarScore(war, lostB - lostA); }

        let leftA = this.Standing(this.m_enemies);
        let leftB = this.Standing(this.m_rivals);
        if this.m_seen == 0 {
            if this.m_elapsed > 16.0 {
                this.Log("nobody appeared for the street fight at " + this.m_racket);
                this.End(true);
            }
            return;
        }
        this.Say(empire.FindGang(this.m_gang).name + " " + IntToString(leftA) + " - " + IntToString(leftB) + " " + empire.FindGang(this.m_rivalGang).name);
        if (leftA == 0 || leftB == 0) && this.m_elapsed > 8.0 || this.m_elapsed > CEWorldConfig.SkirmishSeconds() {
            this.Log("street fight over at " + this.m_racket + ", " + IntToString(leftA) + " to " + IntToString(leftB) + ", war score " + IntToString(empire.GetWarScore(war)));
            if leftA != leftB {
                empire.Notify("The " + empire.FindGang(leftA > leftB ? this.m_gang : this.m_rivalGang).name + " won the street by the " + empire.PlaceName(this.m_racket) + ".");
            }
            this.m_cleanup = true;
            this.m_cleanupAt = center;
            this.End(false);
        }
    }

    // stance: 1 on V's side, -1 against V, 0 neither.
    private func WireSide(player: ref<PlayerPuppet>, side: array<EntityID>, foes: array<EntityID>, stance: Int32) -> Void {
        let des = GameInstance.GetDynamicEntitySystem();
        for id in side {
            if !ArrayContains(this.m_wired, id) && this.IsIn(id) {
                let npc = this.Body(id) as ScriptedPuppet;
                if IsDefined(npc) {
                    ArrayPush(this.m_wired, id);
                    this.m_seen += 1;
                    if stance < 0 {
                        CEWorldUtil.MakeHostile(npc, player, true);
                    } else {
                        CEWorldUtil.SetStance(npc, player, stance > 0 ? EAIAttitude.AIA_Friendly : EAIAttitude.AIA_Neutral);
                    }
                    for other in foes {
                        let foe = this.Body(other) as ScriptedPuppet;
                        if IsDefined(foe) && ArrayContains(this.m_wired, other) { CEWorldUtil.MakeFight(npc, foe); }
                    }
                }
            }
        }
    }

    private func Provoke(side: array<EntityID>, foes: array<EntityID>) -> Void {
        let des = GameInstance.GetDynamicEntitySystem();
        let target: ref<ScriptedPuppet> = null;
        for id in foes {
            let foe = this.Body(id) as ScriptedPuppet;
            if IsDefined(foe) && !foe.IsDead() && !ScriptedPuppet.IsDefeated(foe) { target = foe; }
        }
        if !IsDefined(target) { return; }
        for id in side {
            let npc = this.Body(id) as ScriptedPuppet;
            if IsDefined(npc) && !npc.IsDead() && !ScriptedPuppet.IsDefeated(npc) { TargetTrackingExtension.InjectThreat(npc, target); }
        }
    }

    // Newly dead, or run off, since the last call.
    private func CountFallen(side: array<EntityID>) -> Int32 {
        let des = GameInstance.GetDynamicEntitySystem();
        let n = 0;
        for id in side {
            if ArrayContains(this.m_wired, id) && !ArrayContains(this.m_corpses, id) {
                let npc = this.Body(id) as ScriptedPuppet;
                if IsDefined(npc) && (npc.IsDead() || ScriptedPuppet.IsDefeated(npc) || ArrayContains(this.m_ran, id)) {
                    ArrayPush(this.m_corpses, id);
                    n += 1;
                }
            }
        }
        return n;
    }

    // ---- V's people at V's rackets ------------------------------------------

    // The dead stay dead until V has been away. Those in a fight see it through,
    // though V may step back further than they are otherwise kept for.
    private func UpdateStanding(empire: ref<CrimeEmpireSystem>, player: ref<PlayerPuppet>) -> Void {
        // While the posts are shown for a look, only those shown stand there, all on V's side:
        // V's own people on the same spots, or one of them taken for an enemy, hide what is to be seen.
        if ArraySize(this.m_preview) > 0 {
            if StrLen(this.m_standAt) > 0 {
                this.DespawnTagged(n"CrimeEmpire.Standing");
                ArrayClear(this.m_standing);
                ArrayClear(this.m_greeted);
                this.m_standAt = "";
            }
            for id in this.m_preview {
                if !ArrayContains(this.m_previewMet, id) && this.IsIn(id) {
                    let shown = this.Body(id) as ScriptedPuppet;
                    if IsDefined(shown) {
                        ArrayPush(this.m_previewMet, id);
                        this.Befriend(shown, player);
                    }
                }
            }
            return;
        }
        let here = player.GetWorldPosition();
        let on = empire.GetSettings().guardsOnStreet;
        if StrLen(this.m_standAt) > 0 {
            if !on || !empire.IsOwned(this.m_standAt) || (!this.IsEnlisted() && Vector4.Distance(here, empire.GetLocation(this.m_standAt)) > CEWorldConfig.StandLeaveRange()) || Vector4.Distance(this.m_standPos, empire.GetLocation(this.m_standAt)) > 5.0 {
                this.DespawnTagged(n"CrimeEmpire.Standing");
                ArrayClear(this.m_standing);
                ArrayClear(this.m_greeted);
                this.m_standAt = "";
                return;
            }
            this.Greet(player);
            // Someone posted here while V is around joins them.
            if this.m_kind == 0 && ArraySize(this.m_standing) < empire.StreetGuards(this.m_standAt) { this.StandGuard(empire); }
            return;
        }
        // They are V's people: nobody turns up for whoever else is being played.
        if !on || this.m_kind != 0 || player.IsReplacer() || !GameInstance.GetDynamicEntitySystem().IsReady() { return; }
        let nav = GameInstance.GetNavigationSystem(this.GetGameInstance());
        for b in empire.GetBusinesses() {
            if StrLen(this.m_standAt) == 0 && empire.IsOwned(b.id) && !empire.IsUnderSiege(b.id) && empire.HasLocation(b.id) {
                let at = empire.GetLocation(b.id);
                if Vector4.Distance(here, at) < CEWorldConfig.StandRange() && nav.IsNavmeshStreamedInLocation(at, CEWorldConfig.NavmeshRadius()) {
                    this.m_standAt = b.id;
                    this.m_standPos = at;
                }
            }
        }
        if StrLen(this.m_standAt) > 0 {
            let count = empire.StreetGuards(this.m_standAt);
            this.Log(IntToString(count) + " standing at " + this.m_standAt);
            let n = 0;
            while n < count {
                this.StandGuard(empire);
                n += 1;
            }
        }
    }

    // One more guard beside the racket, back to it and facing the street.
    private func StandGuard(empire: ref<CrimeEmpireSystem>) -> Void {
        let nav = GameInstance.GetNavigationSystem(this.GetGameInstance());
        let center = this.SnapCenter(nav, empire.GetLocation(this.m_standAt));
        this.m_centerNav = center;   // no fight is on; Reachable measures to this
        let n = ArraySize(this.m_standing);
        let records = CEWorldConfig.GuardRecords();
        let pos = this.StandAt(this.m_standAt, center, n, 5, 3.0);
        let outward = new Vector4(2.0 * pos.X - center.X, 2.0 * pos.Y - center.Y, pos.Z, 1.0);
        let id = this.Spawn(records[n % ArraySize(records)], pos, outward, n"CrimeEmpire.Standing");
        // Counted even if refused, so a bad record is not retried every tick.
        ArrayPush(this.m_standing, id);
    }

    private func Greet(player: ref<PlayerPuppet>) -> Void {
        let des = GameInstance.GetDynamicEntitySystem();
        for id in this.m_standing {
            if EntityID.IsDefined(id) && !ArrayContains(this.m_greeted, id) && this.IsIn(id) {
                let npc = this.Body(id) as ScriptedPuppet;
                if IsDefined(npc) {
                    ArrayPush(this.m_greeted, id);
                    this.Befriend(npc, player);
                }
            }
        }
    }

    // Markers: over V's own people when V is close, so they stand out in a crowd,
    // and over enemies: all of them when they come to V's racket from anywhere, or
    // the last of any other fight, so nobody has to hunt for them.
    private func UpdateTags(empire: ref<CrimeEmpireSystem>, player: ref<PlayerPuppet>) -> Void {
        let friends: array<EntityID>;
        let foes: array<EntityID>;
        let here = player.GetWorldPosition();
        if empire.GetSettings().markOwnPeople {
            for id in this.m_standing { if this.IsUp(id, here, CEWorldConfig.TagRange()) { ArrayPush(friends, id); } }
            for id in this.m_guards { if !ArrayContains(friends, id) && this.IsUp(id, here, CEWorldConfig.TagRange()) { ArrayPush(friends, id); } }
        }
        if this.IsMarking(this.EnemiesLeft()) {
            for id in this.m_enemies { if this.IsUp(id, here, CEWorldConfig.AbortRange()) { ArrayPush(foes, id); } }
        }
        // The witness runs when shooting starts; V has to be able to follow.
        if this.m_kind == 8 && this.m_jobKind == 2 && this.IsUp(this.m_witness, here, CEWorldConfig.AbortRange()) { ArrayPush(foes, this.m_witness); }
        let i = ArraySize(this.m_tagged) - 1;
        while i >= 0 {
            let id = this.m_tagged[i];
            if !ArrayContains(friends, id) && !ArrayContains(foes, id) { this.Untag(id); }
            i -= 1;
        }
        for id in friends { this.Tag(id, gamedataMappinVariant.GenericRoleVariant); }
        for id in foes { this.Tag(id, gamedataMappinVariant.BountyHuntVariant); }
    }

    private func IsMarking(left: Int32) -> Bool {
        if !this.MarksLastFew() || this.m_seen == 0 { return false; }
        return this.m_kind == 1 || this.m_kind == 9 || left <= CEWorldConfig.LastFew();
    }

    // Fights won by leaving nobody standing.
    private func MarksLastFew() -> Bool {
        return this.m_kind == 1 || this.m_kind == 2 || this.m_kind == 6 || this.m_kind == 7 || this.m_kind == 9 || (this.m_kind == 8 && (this.m_jobKind == 0 || (this.m_jobKind == 1 && this.m_ambushed)));
    }

    public func IsUp(id: EntityID, here: Vector4, range: Float) -> Bool {
        if !EntityID.IsDefined(id) || !this.IsIn(id) || ArrayContains(this.m_ran, id) { return false; }
        let npc = this.Body(id) as ScriptedPuppet;
        return IsDefined(npc) && !npc.IsDead() && !ScriptedPuppet.IsDefeated(npc) && Vector4.Distance(npc.GetWorldPosition(), here) < range;
    }

    private func Tag(id: EntityID, icon: gamedataMappinVariant) -> Void {
        if ArrayContains(this.m_tagged, id) { return; }
        let npc = this.Body(id) as GameObject;
        if !IsDefined(npc) { return; }
        this.Outline(npc, Equals(icon, gamedataMappinVariant.BountyHuntVariant), true);
        let data: MappinData;
        data.mappinType = t"Mappins.QuestDynamicMappinDefinition";
        data.variant = icon;
        data.active = true;
        data.visibleThroughWalls = true;
        ArrayPush(this.m_tagged, id);
        ArrayPush(this.m_tagPins, GameInstance.GetMappinSystem(this.GetGameInstance()).RegisterMappinWithObject(data, npc, n"poi_mappin", new Vector3(0.0, 0.0, 2.0)));
    }

    // The outline Ping draws, seen through walls. HUD mods may hide mappins
    // (Limited HUD does, outside scanning and aiming); they leave this alone.
    public func Outline(npc: ref<GameObject>, foe: Bool, on: Bool) -> Void {
        if !IsDefined(npc) { return; }
        let source = GetPlayer(this.GetGameInstance()).GetEntityID();
        let look = new FocusForcedHighlightData();
        look.sourceID = source;
        look.sourceName = foe ? n"CrimeEmpire.Foe" : n"CrimeEmpire.Friend";
        look.highlightType = foe ? EFocusForcedHighlightType.HOSTILE : EFocusForcedHighlightType.FRIENDLY;
        look.outlineType = foe ? EFocusOutlineType.HOSTILE : EFocusOutlineType.FRIENDLY;
        look.priority = EPriority.Absolute;
        look.isRevealed = true;
        let paint = new ForceVisionApperanceEvent();
        paint.forcedHighlight = look;
        paint.apply = on;
        npc.QueueEvent(paint);
        let why: gameVisionModeSystemRevealIdentifier;
        why.sourceEntityId = source;
        why.reason = look.sourceName;
        let reveal = new RevealObjectEvent();
        reveal.reveal = on;
        reveal.reason = why;
        npc.QueueEvent(reveal);
    }

    private func Untag(id: EntityID) -> Void {
        let i = ArrayFindFirst(this.m_tagged, id);
        if i < 0 { return; }
        let npc = this.Body(id) as GameObject;
        this.Outline(npc, true, false);
        this.Outline(npc, false, false);
        GameInstance.GetMappinSystem(this.GetGameInstance()).UnregisterMappin(this.m_tagPins[i]);
        ArrayErase(this.m_tagged, i);
        ArrayErase(this.m_tagPins, i);
    }

    // The last few tend to lose V and wander off. Set them on V again every so
    // often; one that stays away from V all the same is replaced by the racket.
    private func ChaseLastFew(player: ref<PlayerPuppet>, left: Int32, dt: Float) -> Void {
        if left != this.m_lastLeft {
            // For the log: when the count moves, who is counted and where they are.
            if this.m_seen > 0 { this.Log("count " + IntToString(this.m_lastLeft) + " to " + IntToString(left) + ", " + IntToString(this.Riding()) + " in cars:" + this.Roll(player)); }
            this.m_lastLeft = left;
            this.m_sinceKill = 0.0;
            this.m_nudge = 0.0;
        }
        if !this.MarksLastFew() || this.m_seen == 0 || left == 0 || left > CEWorldConfig.LastFew() { return; }
        this.m_sinceKill += dt;
        this.m_nudge += dt;
        let des = GameInstance.GetDynamicEntitySystem();
        let here = player.GetWorldPosition();
        // Not the lieutenant or a stronghold's boss: there is only one of them.
        if this.m_sinceKill >= CEWorldConfig.LostSeconds() && (this.m_kind == 1 || this.m_kind == 2 || this.m_kind == 9) {
            this.m_sinceKill = 0.0;
            let lost: array<EntityID>;
            for id in this.m_enemies {
                if this.IsUp(id, here, 1000.0) && !this.IsUp(id, here, CEWorldConfig.LostRange()) { ArrayPush(lost, id); }
            }
            for id in lost {
                this.Log("lost track of an enemy; replacing it");
                this.Despawn(id);
                ArrayRemove(this.m_enemies, id);
                this.SpawnEnemy(this.m_centerNav, RandRange(0, 8), 8, 10.0);
            }
        }
        if this.m_nudge >= CEWorldConfig.NudgeSeconds() {
            this.m_nudge = 0.0;
            for id in this.m_enemies {
                if this.IsUp(id, here, 1000.0) { CEWorldUtil.MakeHostile(this.Body(id) as ScriptedPuppet, player, true); }
            }
        }
    }

    // Every enemy of this fight: up, down, dead or gone, and how far from V.
    private func Roll(player: ref<PlayerPuppet>) -> String {
        let here = player.GetWorldPosition();
        let text = "";
        for id in this.m_enemies {
            let npc = this.Body(id) as ScriptedPuppet;
            let state = "up";
            if ArrayContains(this.m_ran, id) { state = "ran"; }
            else if !this.IsIn(id) { state = this.IsComing(id) ? "coming" : "gone"; }
            else if !IsDefined(npc) { state = "no body"; }
            else if npc.IsDead() { state = "dead"; }
            else if ScriptedPuppet.IsDefeated(npc) { state = "down"; }
            text += " " + state + (IsDefined(npc) ? " " + IntToString(RoundF(Vector4.Distance(npc.GetWorldPosition(), here))) + " m" : "") + ";";
        }
        return text;
    }

    // ---- read-only, for the automated test (AutoTest.reds) -----------------

    // The game holds a pin of ours with this title.
    public func TestPinned(title: String) -> Bool {
        let mappins = GameInstance.GetMappinSystem(this.GetGameInstance());
        for pin in this.m_pins {
            let parts = CEPins.Parts(mappins.GetMappin(pin));
            if ArraySize(parts) == 5 && Equals(parts[1], title) { return true; }
        }
        return false;
    }

    // How many pins of ours the game holds with this look (0 busy, 1 V's, 2 a gang's).
    public func TestPinsLike(look: Int32) -> Int32 {
        let mappins = GameInstance.GetMappinSystem(this.GetGameInstance());
        let n = 0;
        for pin in this.m_pins {
            let parts = CEPins.Parts(mappins.GetMappin(pin));
            if ArraySize(parts) == 5 && Equals(parts[4], IntToString(look)) { n += 1; }
        }
        return n;
    }

    public func TestKind() -> Int32 { return this.m_kind; }
    public func TestSeen() -> Int32 { return this.m_seen; }
    public func TestByCar() -> Int32 { return this.m_byCar; }
    // Every car on its way and who is in it.
    public func TestRiders() -> array<EntityID> {
        let all: array<EntityID>;
        for a in this.m_cars {
            if a.state == 2 || a.state == 3 {
                ArrayPush(all, a.car);
                for id in a.crew { ArrayPush(all, id); }
            }
        }
        return all;
    }
    // The first car on its way, once it is near enough to see.
    public func TestCar() -> EntityID {
        let none: EntityID;
        for a in this.m_cars { if a.state == 2 || a.state == 3 { return a.car; } }
        return none;
    }
    public func TestEnemies() -> array<EntityID> { return this.m_enemies; }
    public func TestRivals() -> array<EntityID> { return this.m_rivals; }
    public func TestStanding() -> array<EntityID> { return this.m_standing; }
    public func TestIsTagged(id: EntityID) -> Bool { return ArrayContains(this.m_tagged, id); }
    public func TestOutline(id: EntityID, foe: Bool, on: Bool) -> Void {
        this.Outline(this.Body(id) as GameObject, foe, on);
    }
    public func TestRide() -> EntityID { return this.m_ride; }
    public func TestWitness() -> EntityID { return this.m_witness; }
    public func TestDriving() -> Bool { return this.m_driving; }

    // ---- for features (Features.reds) ----------------------------------------

    public func Kind() -> Int32 { return this.m_kind; }          // 0 when no fight is on
    public func FightId() -> String { return this.m_racket; }
    public func Gang() -> String { return this.m_gang; }         // who V is up against; not always the gang whose turf it is
    public func Center() -> Vector4 { return this.m_centerNav; }
    public func Guards() -> array<EntityID> { return this.m_guards; }
    public func Enemies() -> array<EntityID> { return this.m_enemies; }

    // Someone who fights on V's side in this fight; Wire() does the rest. They
    // keep their own tag, so whoever spawned them also sends them home.
    public func AddGuard(id: EntityID) -> Void {
        if EntityID.IsDefined(id) { ArrayPush(this.m_guards, id); }
    }

    private func TellBegan(empire: ref<CrimeEmpireSystem>) -> Void {
        this.m_told = true;
        let features = empire.Features();
        for f in features { f.FightBegan(this, empire, this.m_kind, this.m_racket, this.m_centerNav); }
    }

    // Only for a fight they were told about, and only once.
    private func TellEnded(won: Bool) -> Void {
        if this.m_kind == 0 || !this.m_told { return; }
        this.m_told = false;
        let empire = this.Empire();
        if !IsDefined(empire) { return; }
        let kind = this.m_kind;
        let id = this.m_racket;
        let features = empire.Features();
        for f in features { f.FightEnded(this, empire, kind, id, won); }
    }

    // V's side: V's friends and V's enemies are theirs.
    public func Befriend(npc: ref<ScriptedPuppet>, player: ref<PlayerPuppet>) -> Void {
        let agent = npc.GetAttitudeAgent();
        let mine = player.GetAttitudeAgent();
        if IsDefined(agent) && IsDefined(mine) {
            agent.SetAttitudeGroup(mine.GetAttitudeGroup());
            agent.SetAttitudeTowards(mine, EAIAttitude.AIA_Friendly);
        }
    }

    // Some of those standing at the racket are guards in the fight under way.
    private func IsEnlisted() -> Bool {
        if this.m_kind == 0 { return false; }
        for id in this.m_standing {
            if ArrayContains(this.m_guards, id) { return true; }
        }
        return false;
    }

    // A fight at the racket they stand at: they are its guards. Returns how many.
    // Whoever is still on the way in counts: V may have arrived on this very tick.
    private func EnlistStanding(id: String) -> Int32 {
        if !Equals(this.m_standAt, id) { return 0; }
        let des = GameInstance.GetDynamicEntitySystem();
        let n = 0;
        for guard in this.m_standing {
            let npc = this.Body(guard) as ScriptedPuppet;
            let fit = IsDefined(npc) ? (!npc.IsDead() && !ScriptedPuppet.IsDefeated(npc)) : this.IsComing(guard);
            if fit {
                ArrayPush(this.m_guards, guard);
                n += 1;
            }
        }
        return n;
    }

    // ---- jobs V does in person ---------------------------------------------

    private func StartJob(empire: ref<CrimeEmpireSystem>, center: Vector4) -> Void {
        let job = empire.GetMyJob();
        this.m_jobKind = job.kind;
        this.m_jobCode = empire.MyJobCode();
        this.m_lean = 0.0;
        this.m_lost = 0.0;
        this.m_driving = false;
        this.m_ambushed = false;
        this.m_rideReady = false;
        this.m_witnessSeen = false;
        let guards = 0;
        if job.kind == 0 {
            guards = 5 + empire.FindGang(this.m_gang).strength / 25;
            this.Say("There's the stash. Clear the " + this.FoeName(empire) + " out and it's yours.");
        } else if job.kind == 2 {
            guards = 3;
            this.m_witness = this.Spawn("Character.CitizenRichMaleCasual", this.Around(center, 0, 4, 3.0), center, n"CrimeEmpire.Enemy");
            this.Say("The witness has company. Get close and make your point.");
        } else {
            let wreck: EntityID;
            this.m_ride = wreck;
            if !this.SpawnRide(center, job.kind == 1 ? CEWorldConfig.TruckRecord() : CEWorldConfig.CarRecord(empire.MyJobCode())) {
                this.GiveUpJob("no room for the car here");
                return;
            }
            guards = job.kind == 3 ? 4 : 0;
            this.Say(job.kind == 1 ? "The truck is here. Get in and drive it to " + empire.MyJobDropName() + "." : "There's the car. Deal with the guards and take it.");
        }
        let n = 0;
        while n < guards {
            this.SpawnEnemy(center, n, guards, 9.0);
            n += 1;
        }
    }

    // Could not be staged here: leave it alone until V walks off and comes back.
    private func GiveUpJob(why: String) -> Void {
        this.Log("job not staged: " + why);
        this.Say("Nothing doing here right now. Come back in a while.");
        this.m_skip = "job";
        this.End(true);
    }

    private func RunJob(empire: ref<CrimeEmpireSystem>, player: ref<PlayerPuppet>, dt: Float) -> Void {
        if empire.MyJobCode() != this.m_jobCode || player.IsDead() {
            this.End(true);
            return;
        }
        if !this.m_driving && Vector4.Distance(player.GetWorldPosition(), empire.GetFightLocation("job")) > CEWorldConfig.AbortRange() {
            this.Say("You left the job. It's still there if you go back.");
            this.End(true);
            return;
        }
        this.m_elapsed += dt;
        this.Wire(player);
        // On the road there is nobody to replace, until the ambush at the drop.
        if !this.m_driving || this.m_ambushed { this.Recycle(player, this.m_centerNav, dt); }
        this.ChaseLastFew(player, this.EnemiesLeft(), dt);
        if this.m_jobKind == 0 {
            let left = this.EnemiesLeft();
            if this.m_seen == 0 {
                if this.m_elapsed > 16.0 { this.GiveUpJob("nobody appeared"); }
                return;
            }
            if left == 0 { this.WinJob(empire, true); } else { this.Say(IntToString(left) + " " + this.FoeName(empire) + " left"); }
        } else if this.m_jobKind == 2 {
            this.RunWitness(empire, player, dt);
        } else {
            this.RunRide(empire, player, dt);
        }
    }

    private func WinJob(empire: ref<CrimeEmpireSystem>, clean: Bool) -> Void {
        this.Log("job done, kind " + IntToString(this.m_jobKind));
        this.m_cleanup = true;
        this.m_cleanupAt = GetPlayer(this.GetGameInstance()).GetWorldPosition();
        empire.FinishMyJob(clean);
        this.End(false);
    }

    // Stand close to the witness for a few seconds. Knocked out counts; dead
    // does the job too, but brings heat instead of taking it away.
    private func RunWitness(empire: ref<CrimeEmpireSystem>, player: ref<PlayerPuppet>, dt: Float) -> Void {
        let npc = this.Body(this.m_witness) as ScriptedPuppet;
        if !IsDefined(npc) {
            if this.m_witnessSeen || this.m_elapsed > 16.0 { this.GiveUpJob("no witness"); }
            return;
        }
        this.m_witnessSeen = true;
        if npc.IsDead() {
            this.WinJob(empire, false);
            return;
        }
        if ScriptedPuppet.IsDefeated(npc) {
            this.WinJob(empire, true);
            return;
        }
        if Vector4.Distance(player.GetWorldPosition(), npc.GetWorldPosition()) < CEWorldConfig.LeanRange() {
            this.m_lean += dt;
            if this.m_lean >= CEWorldConfig.LeanSeconds() {
                this.WinJob(empire, true);
                return;
            }
            this.Say("They're listening. " + IntToString(RoundF(100.0 * this.m_lean / CEWorldConfig.LeanSeconds())) + "%");
        } else {
            this.Say("Get close to the witness. Don't kill them.");
        }
    }

    // A car or truck: get in, drive it to the drop, get out. A shipment is
    // ambushed at the far end.
    private func RunRide(empire: ref<CrimeEmpireSystem>, player: ref<PlayerPuppet>, dt: Float) -> Void {
        let car = this.Body(this.m_ride) as VehicleObject;
        if !IsDefined(car) {
            if this.m_rideReady || this.m_elapsed > 16.0 { this.GiveUpJob("no car"); }
            return;
        }
        if !this.m_rideReady {
            // Attached now, so its doors can be told to open for V.
            this.m_rideReady = true;
            car.GetVehiclePS().UnlockAllVehDoors();
            this.Log("ride in the world");
        }
        if car.IsDestroyed() {
            empire.FailMyJob("It's scrap now.");
            this.m_cleanup = true;
            this.m_cleanupAt = player.GetWorldPosition();
            this.End(false, true);
            return;
        }
        let mounted = player.GetMountedVehicle();
        let inside = IsDefined(mounted) && mounted.GetEntityID() == this.m_ride;
        let left = this.EnemiesLeft();
        if !this.m_driving {
            if !inside {
                this.Say(left > 0 ? IntToString(left) + " guards left. Take the " + this.RideName() + "." : "Get in the " + this.RideName() + ".");
                return;
            }
            // From here on only the ride matters; whoever is left at the start stays there.
            this.m_driving = true;
            this.m_leftBehind = this.m_enemies;
            ArrayClear(this.m_enemies);
            this.Log("V has the ride");
        }
        let drop = empire.GetMyJobDrop();
        let here = player.GetWorldPosition();
        let toGo = Vector4.Distance(car.GetWorldPosition(), drop);
        if ArraySize(this.m_leftBehind) > 0 && Vector4.Distance(here, empire.GetFightLocation("job")) > CEWorldConfig.CleanupRange() {
            for id in this.m_leftBehind { this.Despawn(id); }
            ArrayClear(this.m_leftBehind);
        }
        if Vector4.Distance(here, car.GetWorldPosition()) > 120.0 {
            this.m_lost += dt;
            this.Say("Go back to the " + this.RideName() + ", or the job starts over.");
            if this.m_lost > 60.0 {
                this.Log("ride abandoned");
                this.End(true);
            }
            return;
        }
        this.m_lost = 0.0;
        if this.m_jobKind == 1 && !this.m_ambushed && Vector4.Distance(here, drop) < 80.0 {
            let nav = GameInstance.GetNavigationSystem(this.GetGameInstance());
            if nav.IsNavmeshStreamedInLocation(drop, CEWorldConfig.NavmeshRadius()) {
                this.m_ambushed = true;
                this.m_centerNav = this.SnapCenter(nav, drop);
                let n = 0;
                while n < 4 {
                    this.SpawnEnemy(this.m_centerNav, n, 4, 10.0);
                    n += 1;
                }
                this.Say("Ambush! The " + this.FoeName(empire) + " want your shipment.");
                return;
            }
        }
        if toGo > CEWorldConfig.DropRange() {
            this.Say("Take the " + this.RideName() + " to " + empire.MyJobDropName() + " (" + IntToString(100 * (1 + FloorF(toGo / 100.0))) + " m)");
        } else if left > 0 {
            this.Say(IntToString(left) + " " + this.FoeName(empire) + " left");
        } else if inside {
            this.Say("This is the place. Get out and leave it here.");
        } else {
            this.WinJob(empire, true);
        }
    }

    private func RideName() -> String { return this.m_jobKind == 1 ? "truck" : "car"; }

    private func FoeName(empire: ref<CrimeEmpireSystem>) -> String {
        let g = empire.FindGang(this.m_gang);
        return IsDefined(g) ? g.name : "guards";
    }

    private func SpawnRide(center: Vector4, record: String) -> Bool {
        let id = TDBID.Create(record);
        if !IsDefined(TweakDBInterface.GetVehicleRecord(id)) {
            this.Log("no such vehicle record: " + record);
            return false;
        }
        let pos: Vector4;
        let yaw: Float;
        if !this.FindParking(center, pos, yaw) { return false; }
        let spec = new DynamicEntitySpec();
        spec.recordID = id;
        spec.position = new Vector4(pos.X, pos.Y, pos.Z + 0.3, 1.0);
        let angles: EulerAngles;
        angles.Yaw = yaw;
        spec.orientation = EulerAngles.ToQuat(angles);
        spec.persistState = false;
        spec.persistSpawn = false;
        spec.alwaysSpawned = true;
        spec.spawnInView = true;
        spec.active = true;
        ArrayPush(spec.tags, n"CrimeEmpire.Ride");
        this.m_ride = GameInstance.GetDynamicEntitySystem().CreateEntity(spec);
        this.Expect(this.m_ride);
        this.Log("ride " + record + " at (" + FloatToString(pos.X) + ", " + FloatToString(pos.Y) + ", " + FloatToString(pos.Z) + ") yaw " + FloatToString(yaw));
        return EntityID.IsDefined(this.m_ride);
    }

    // Level open ground big enough for a car, as near the centre as it comes:
    // the corners and sides of its outline must all be walkable.
    private func FindParking(center: Vector4, out pos: Vector4, out yaw: Float) -> Bool {
        let nav = GameInstance.GetNavigationSystem(this.GetGameInstance());
        let ring = 1;
        while ring <= 8 {
            let step = 0;
            while step < 8 {
                let angle = 0.7854 * Cast<Float>(step);
                let r = 3.0 * Cast<Float>(ring);
                let probe = new Vector4(center.X + CosF(angle) * r, center.Y + SinF(angle) * r, center.Z + 1.0, 1.0);
                let spot = nav.GetNearestNavmeshPointBelowOnlyHumanNavmesh(probe, 1.0, 5);
                if !Vector4.IsZero(spot) && AbsF(spot.Z - center.Z) < 3.0 {
                    let turn = 0;
                    while turn < 4 {
                        let heading = 45.0 * Cast<Float>(turn);
                        if this.RoomForCar(nav, spot, heading) && this.Reachable(nav, spot) {
                            pos = spot;
                            yaw = heading;
                            return true;
                        }
                        turn += 1;
                    }
                }
                step += 1;
            }
            ring += 1;
        }
        return false;
    }

    private func RoomForCar(nav: ref<NavigationSystem>, spot: Vector4, heading: Float) -> Bool {
        // A vehicle faces +Y at yaw 0.
        let rad = Deg2Rad(heading);
        let along = -1;
        while along <= 1 {
            let side = -1;
            while side <= 1 {
                let y = 2.9 * Cast<Float>(along);
                let x = 1.4 * Cast<Float>(side);
                let probe = new Vector4(spot.X + x * CosF(rad) - y * SinF(rad), spot.Y + x * SinF(rad) + y * CosF(rad), spot.Z + 0.8, 1.0);
                let ground = nav.GetNearestNavmeshPointBelowOnlyHumanNavmesh(probe, 0.5, 4);
                if Vector4.IsZero(ground) || AbsF(ground.Z - spot.Z) > 0.5 { return false; }
                if AbsF(ground.X - probe.X) > 0.5 || AbsF(ground.Y - probe.Y) > 0.5 { return false; }
                side += 1;
            }
            along += 1;
        }
        return true;
    }

    // Finished or abandoned rides go once V is out of them and has moved off.
    private func TidyRides(player: ref<PlayerPuppet>) -> Void {
        if this.m_kind == 8 { return; }
        let des = GameInstance.GetDynamicEntitySystem();
        if !des.IsReady() { return; }
        let ids = des.GetTaggedIDs(n"CrimeEmpire.Ride");
        if ArraySize(ids) == 0 { return; }
        let mounted = player.GetMountedVehicle();
        for id in ids {
            let car = this.Body(id) as VehicleObject;
            let using = IsDefined(mounted) && mounted.GetEntityID() == id;
            if !using && (!IsDefined(car) || Vector4.Distance(car.GetWorldPosition(), player.GetWorldPosition()) > 60.0) { this.Despawn(id); }
        }
    }

    // ---- strongholds -------------------------------------------------------

    // Nobody of this wave appeared: send it again rather than wait for it forever,
    // or give V the win for the last one.
    private func SendWaveAgain(empire: ref<CrimeEmpireSystem>) -> Void {
        this.Log("wave " + IntToString(this.m_wave) + " never appeared; sending it again");
        this.m_wave -= 1;
        this.SpawnWave(empire, this.m_centerNav);
    }

    private func SpawnWave(empire: ref<CrimeEmpireSystem>, center: Vector4) -> Void {
        this.m_wave += 1;
        this.m_waveTimer = 0.0;
        this.m_waveSeen = this.m_seen;
        this.m_retried = false;
        let last = this.m_wave >= CEWorldConfig.StrongholdWaves();
        let count = 4 + this.m_wave;
        this.Log("stronghold wave " + IntToString(this.m_wave));
        let n = 0;
        while n < count {
            this.SpawnEnemy(center, n, count, 14.0);
            n += 1;
        }
        if last { this.SpawnBoss(center); }
        this.Say(last ? "Here comes the boss. Finish this." : "Wave " + IntToString(this.m_wave) + " of " + IntToString(CEWorldConfig.StrongholdWaves()));
    }

    // An enemy that has not come within StuckRange of V for StuckSeconds is
    // probably shut in somewhere it cannot leave: replace it near the mark.
    private func Recycle(player: ref<PlayerPuppet>, center: Vector4, dt: Float) -> Void {
        let des = GameInstance.GetDynamicEntitySystem();
        let here = player.GetWorldPosition();
        let away = Vector4.Distance(here, center) > CEWorldConfig.HereRange();
        let i = ArraySize(this.m_watch) - 1;
        while i >= 0 {
            // V is what they are measured against, so the time V is elsewhere is not theirs.
            if away { this.m_watchSince[i] = this.m_watchSince[i] + dt; }
            let id = this.m_watch[i];
            let npc = this.Body(id) as ScriptedPuppet;
            let drop = false;
            // Nor anyone who ran, or whom ChaseLastFew has replaced already.
            if !IsDefined(npc) || npc.IsDead() || ScriptedPuppet.IsDefeated(npc) || ArrayContains(this.m_ran, id) || !ArrayContains(this.m_enemies, id) {
                drop = true;
            } else if Vector4.Distance(npc.GetWorldPosition(), here) < CEWorldConfig.StuckRange() {
                drop = true;
            } else if this.m_elapsed - this.m_watchSince[i] > (ArrayContains(this.m_carPeople, id) ? CEArrivalConfig.LostSeconds() : CEWorldConfig.StuckSeconds()) {
                drop = true;
                this.Log("enemy stuck away from V; replacing it");
                this.Despawn(id);
                ArrayRemove(this.m_enemies, id);
                if id == this.m_boss {
                    this.SpawnBoss(center);   // there is only one of them
                } else {
                    this.SpawnEnemy(center, RandRange(0, 8), 8, this.m_kind == 2 || this.m_kind == 3 ? 10.0 : 12.0);
                }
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
            let npc = this.Body(id) as ScriptedPuppet;
            if IsDefined(npc) && ArrayContains(this.m_wired, id) && (npc.IsDead() || ScriptedPuppet.IsDefeated(npc)) {
                kills += 1;
                ArrayPush(this.m_corpses, id);
            } else if ArrayContains(this.m_ran, id) {
                kills += 1;   // beaten all the same, and let go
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
    // failed: it is over where V stands, but V did not win (the ride is scrap).
    private func End(despawn: Bool, opt failed: Bool) -> Void {
        this.TellEnded(!despawn && !failed);
        this.CallOffCars();
        if despawn {
            this.DespawnTagged(n"CrimeEmpire.Enemy");
        }
        this.DespawnTagged(n"CrimeEmpire.Guard");
        ArrayClear(this.m_enemies);
        ArrayClear(this.m_rivals);
        ArrayClear(this.m_guards);
        ArrayClear(this.m_wired);
        ArrayClear(this.m_ran);
        ArrayClear(this.m_corpses);
        ArrayClear(this.m_leftBehind);
        this.m_driving = false;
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
        // A held racket stays held: leave its wear-down off until V walks away.
        // A second call-off (no fight running) must not clear that.
        if this.m_kind == 4 || this.m_kind == 6 { this.m_skip = this.m_racket; }
        this.End(true);
    }

    // Deleting an entity before it is in crashes the game: its data goes, but the
    // engine's population system still has the request to spawn it, and reads it
    // (both crash dumps of 2026-12-22). Codeware hands that request over a moment
    // after CreateEntity, and until then IsSpawning says false, so the world keeps
    // its own list. Such entities are deleted on a later tick, once they are in.
    public func Despawn(id: EntityID) -> Void {
        this.Untag(id);
        if ArrayContains(this.m_carPeople, id) {
            ArrayRemove(this.m_carPeople, id);
            // The game takes nobody away in plain sight: they stop fighting, and go
            // once V looks elsewhere (TidyCars asks again until then).
            this.StandDown(this.Body(id) as ScriptedPuppet);
            ArrayPush(this.m_leaving, id);
            GameInstance.GetPreventionSpawnSystem(this.GetGameInstance()).RequestDespawn(id);
            return;
        }
        let des = GameInstance.GetDynamicEntitySystem();
        if this.IsComing(id) {
            if !ArrayContains(this.m_doomed, id) { ArrayPush(this.m_doomed, id); }
        } else {
            des.DeleteEntity(id);
        }
    }

    private func StandDown(npc: ref<ScriptedPuppet>) -> Void {
        let player = GetPlayer(this.GetGameInstance());
        if !IsDefined(npc) || npc.IsDead() || !IsDefined(player) { return; }
        // Sic()'s order first: for two minutes it makes V a threat again and again.
        let ai = npc.GetAIControllerComponent();
        if IsDefined(ai) { ai.CancelOrInterruptCommand(n"AIInjectCombatThreatCommand", true, true); }
        CEWorldUtil.SetStance(npc, player, EAIAttitude.AIA_Neutral);
        CEWorldUtil.SetStance(player, npc, EAIAttitude.AIA_Neutral);
        let tracker = npc.GetTargetTrackerComponent();
        if IsDefined(tracker) { tracker.ClearThreats(); }
    }

    public func DespawnTagged(tag: CName) -> Void {
        let ids = GameInstance.GetDynamicEntitySystem().GetTaggedIDs(tag);
        for id in ids { this.Despawn(id); }
        if Equals(tag, n"CrimeEmpire.Enemy") {
            let came = this.m_carPeople;
            for id in came { this.Despawn(id); }
        }
    }

    // Whoever or whatever has this ID, made by Codeware or by the game itself.
    public func Body(id: EntityID) -> ref<Entity> {
        let des = GameInstance.GetDynamicEntitySystem();
        return des.IsManaged(id) ? des.GetEntity(id) : GameInstance.FindEntityByID(this.GetGameInstance(), id);
    }

    public func IsIn(id: EntityID) -> Bool {
        let des = GameInstance.GetDynamicEntitySystem();
        return des.IsManaged(id) ? des.IsSpawned(id) : IsDefined(GameInstance.FindEntityByID(this.GetGameInstance(), id));
    }

    // Asked for, and not in the world yet.
    public func IsComing(id: EntityID) -> Bool {
        return EntityID.IsDefined(id) && (ArrayContains(this.m_newborn, id) || GameInstance.GetDynamicEntitySystem().IsSpawning(id));
    }

    private func Expect(id: EntityID) -> Void {
        if !EntityID.IsDefined(id) { return; }
        ArrayPush(this.m_newborn, id);
        ArrayPush(this.m_newbornAge, 0.0);
    }

    // Off the list once in, or when the game has clearly turned them down.
    private func AgeNewborn(dt: Float) -> Void {
        let des = GameInstance.GetDynamicEntitySystem();
        let ids: array<EntityID>;
        let ages: array<Float>;
        let i = 0;
        while i < ArraySize(this.m_newborn) {
            let age = this.m_newbornAge[i] + dt;
            if !this.IsIn(this.m_newborn[i]) && age < 10.0 {
                ArrayPush(ids, this.m_newborn[i]);
                ArrayPush(ages, age);
            }
            i += 1;
        }
        this.m_newborn = ids;
        this.m_newbornAge = ages;
    }

    private func FinishDespawns() -> Void {
        if ArraySize(this.m_doomed) == 0 { return; }
        let des = GameInstance.GetDynamicEntitySystem();
        let waiting: array<EntityID>;
        for id in this.m_doomed {
            if this.IsComing(id) { ArrayPush(waiting, id); } else { des.DeleteEntity(id); }
        }
        this.m_doomed = waiting;
    }

    private func EnemiesLeft() -> Int32 {
        this.NoteRunners();
        return this.Standing(this.m_enemies) + this.Riding();
    }

    // With CyberBane, an enemy may lose their nerve and run or give up. That one is beaten: not
    // counted, marked, chased or replaced. What becomes of them is CyberBane's business.
    private func NoteRunners() -> Void {
        this.NoteRunnersOf(this.m_enemies, this.m_gang);
        this.NoteRunnersOf(this.m_rivals, this.m_rivalGang);
    }

    private func NoteRunnersOf(group: array<EntityID>, whose: String) -> Void {
        for id in group {
            if !ArrayContains(this.m_ran, id) && this.IsIn(id) {
                let npc = this.Body(id) as ScriptedPuppet;
                if IsDefined(npc) && !npc.IsDead() && CEBane.Broke(npc) {
                    ArrayPush(this.m_ran, id);
                    this.Log("an enemy broke (CyberBane); counted as beaten");
                    let empire = this.Empire();
                    let gang = empire.FindGang(whose);
                    empire.Notify("One of the " + (IsDefined(gang) ? gang.name : "enemy") + " lost their nerve. Let them run.");
                }
            }
        }
    }

    // How many of a group are alive, or still on their way in.
    public func Standing(group: array<EntityID>) -> Int32 {
        let des = GameInstance.GetDynamicEntitySystem();
        let left = 0;
        for id in group {
            if !ArrayContains(this.m_ran, id) && (this.IsIn(id) || this.IsComing(id)) {
                let npc = this.Body(id) as ScriptedPuppet;
                if !IsDefined(npc) || (!npc.IsDead() && !ScriptedPuppet.IsDefeated(npc)) { left += 1; }
            }
        }
        return left;
    }

    public func Say(text: String) -> Void {
        let player = GetPlayer(this.GetGameInstance());
        if IsDefined(player) && player.IsReplacer() { return; }
        if Equals(text, this.m_lastNotice) { return; }
        this.m_lastNotice = text;
        if IsDefined(player) { player.SetWarningMessage(text); }
    }

    // ---- spawning ---------------------------------------------------------

    // A point on walkable ground about radius from the centre. The navmesh query
    // looks down from a little above the centre's height; a point it cannot place
    // (wall, drop, other floor) is retried at another angle and nearer in. If all
    // fail, the mark itself is used, since V stood there when marking it.
    public func Around(center: Vector4, n: Int32, of: Int32, radius: Float) -> Vector4 {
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

    public func Spawn(record: String, pos: Vector4, center: Vector4, tag: CName) -> EntityID {
        return this.SpawnLook(record, n"random", pos, center, tag);
    }

    // look: one of the record's appearances, or n"random".
    public func SpawnLook(record: String, look: CName, pos: Vector4, center: Vector4, tag: CName) -> EntityID {
        let id = TDBID.Create(record);
        let none: EntityID;
        if !IsDefined(TweakDBInterface.GetCharacterRecord(id)) {
            this.Log("no such character record: " + record);
            return none;
        }
        let spec = new DynamicEntitySpec();
        spec.recordID = id;
        spec.appearanceName = look;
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
        this.Expect(entity);
        this.Log("spawn " + record + " at (" + FloatToString(pos.X) + ", " + FloatToString(pos.Y) + ", " + FloatToString(pos.Z) + ") -> " + (EntityID.IsDefined(entity) ? "requested" : "refused"));
        return entity;
    }

    private func SpawnEnemy(center: Vector4, n: Int32, of: Int32, radius: Float) -> Void {
        // A gang holding a racket stands where its people stand.
        if (this.m_kind == 2 || this.m_kind == 3) && this.Empire().GuardPostCount(this.m_racket) > 0 {
            let records = CEWorldConfig.GangRecords(this.m_gang);
            this.AddEnemy(this.Spawn(records[RandRange(0, ArraySize(records))], this.StandAt(this.m_racket, center, n, of, radius), center, n"CrimeEmpire.Enemy"));
            return;
        }
        this.AddEnemy(this.SpawnGangster(this.m_gang, center, n, of, radius));
    }

    // Testing: somebody at every place marked for a racket's people, to look at, and which of
    // those places nobody can walk from to the door.
    public func DebugShowPosts(id: String) -> String {
        this.DebugHidePosts();
        let empire = this.Empire();
        if !empire.HasLocation(id) { return "No spot on the map yet"; }
        if this.m_kind != 0 { return "A fight is on: end it first"; }
        let posts = empire.GuardPosts(id);
        let count = ArraySize(posts);
        if count == 0 { return "No guard posts here: its people stand around the spot"; }
        let nav = GameInstance.GetNavigationSystem(this.GetGameInstance());
        let keep = this.m_centerNav;
        let center = this.SnapCenter(nav, empire.GetLocation(id));
        this.m_centerNav = center;
        let records = CEWorldConfig.GuardRecords();
        let bad = "";
        let i = 0;
        while i < count {
            // Facing away from the door, as V's own people stand there.
            let outward = new Vector4(2.0 * posts[i].X - center.X, 2.0 * posts[i].Y - center.Y, posts[i].Z, 1.0);
            let shown = this.Spawn(records[0], posts[i], outward, n"CrimeEmpire.Preview");
            if EntityID.IsDefined(shown) { ArrayPush(this.m_preview, shown); }
            if !this.Reachable(nav, posts[i]) { bad += " " + IntToString(i + 1); }
            i += 1;
        }
        this.m_centerNav = keep;
        if StrLen(bad) > 0 { return IntToString(count) + " posted. No way on foot to the door from post" + bad; }
        return IntToString(count) + " posted. All of them can walk to the door";
    }

    public func DebugHidePosts() -> Void {
        this.DespawnTagged(n"CrimeEmpire.Preview");
        ArrayClear(this.m_preview);
        ArrayClear(this.m_previewMet);
    }

    // Where the n-th of those who stand at a racket goes: a place marked for them, or failing
    // that somewhere around the spot. Past the last mark they stand a step beside the earlier ones.
    private func StandAt(id: String, center: Vector4, n: Int32, of: Int32, radius: Float) -> Vector4 {
        let posts = this.Empire().GuardPosts(id);
        let count = ArraySize(posts);
        if count == 0 { return this.Around(center, n, of, radius); }
        let post = posts[n % count];
        let lap = Cast<Float>(n / count);
        return new Vector4(post.X + 0.9 * lap, post.Y + 0.7 * lap, post.Z, 1.0);
    }

    private func SpawnBoss(center: Vector4) -> Void {
        this.m_boss = this.Spawn(CEWorldConfig.BossRecord(this.m_gang), this.Around(center, RandRange(0, 8), 8, 10.0), center, n"CrimeEmpire.Enemy");
        this.AddEnemy(this.m_boss);
    }

    public func AddEnemy(id: EntityID) -> Void {
        if EntityID.IsDefined(id) {
            ArrayPush(this.m_enemies, id);
            this.m_spawnedAny = true;
        }
    }

    // One member of a gang; the story's fights mix in tougher ones.
    private func SpawnGangster(gang: String, center: Vector4, n: Int32, of: Int32, radius: Float) -> EntityID {
        let elite = (this.m_kind == 6 || this.m_kind == 7) && RandF() < 0.35;
        let records = elite ? CEWorldConfig.EliteRecords(gang) : CEWorldConfig.GangRecords(gang);
        return this.Spawn(records[RandRange(0, ArraySize(records))], this.Around(center, n, of, radius), center, n"CrimeEmpire.Enemy");
    }

    private func SpawnGuard(center: Vector4, n: Int32, of: Int32) -> Void {
        let records = CEWorldConfig.GuardRecords();
        let id = this.Spawn(records[n % ArraySize(records)], this.StandAt(this.m_racket, center, n, of, 3.0), center, n"CrimeEmpire.Guard");
        if EntityID.IsDefined(id) {
            ArrayPush(this.m_guards, id);
        }
    }

    // ---- attackers in cars (Arrivals.reds) -------------------------------------

    // An attack, a drive-by and a raid on V's stash come from elsewhere; the rest are there already.
    private func ComeByCar(empire: ref<CrimeEmpireSystem>, kind: Int32) -> Bool {
        if !empire.GetSettings().driveIn { return false; }
        return kind == 1 || (kind == 9 && (CETrouble.Kind(empire) == 1 || CETrouble.Kind(empire) == 4));
    }

    private func SendCars(count: Int32) -> Void {
        let sizes = CEArrivalConfig.Split(count, CEArrivalConfig.SeatsFor(this.m_gang, count));
        let wait = 0.0;
        let riding = 0;
        for size in sizes {
            let a = new CEArrival();
            a.size = size;
            a.wait = wait;
            ArrayPush(this.m_cars, a);
            wait += CEArrivalConfig.CarGap();
            riding += size;
        }
        this.Log("cars: " + IntToString(ArraySize(sizes)) + " for " + IntToString(riding) + " of " + IntToString(count));
        this.OnFoot(count - riding, "no seat");
    }

    // Attackers who are not at the fight yet. A car on its way counts as full: its
    // people may turn up a moment after it, and RunDrive corrects the size then.
    public func Riding() -> Int32 {
        let n = 0;
        for a in this.m_cars {
            if a.state <= 2 { n += a.size; }
            if a.state == 3 { n += ArraySize(a.crew); }
        }
        return n;
    }

    private func OnFoot(count: Int32, why: String) -> Void {
        if count <= 0 { return; }
        this.Log("cars: " + IntToString(count) + " come on foot, " + why);
        // Those only set out now: give them the time anyone gets to appear.
        if this.m_seen == 0 { this.m_elapsed = 0.0; }
        let n = 0;
        let records = CEWorldConfig.GangRecords(this.m_gang);
        while n < count {
            this.AddEnemy(this.Spawn(records[RandRange(0, ArraySize(records))], this.OutOfSight(this.m_centerNav, n, count), this.m_centerNav, n"CrimeEmpire.Enemy"));
            n += 1;
        }
    }

    // Ground some way off that V is not looking at, so nobody pops up in front of
    // V. The last one tried if V can see them all.
    private func OutOfSight(center: Vector4, n: Int32, of: Int32) -> Vector4 {
        let player = GetPlayer(this.GetGameInstance());
        let spot: Vector4;
        let attempt = 0;
        while attempt < 4 {
            spot = this.Around(center, n * 4 + attempt * of, of * 4, CEWorldConfig.FootRadius());
            if !IsDefined(player) || !CEWorldUtil.IsAhead(player.GetWorldPosition(), player.GetWorldForward(), spot) { return spot; }
            attempt += 1;
        }
        return spot;
    }

    private func RunCars(player: ref<PlayerPuppet>, dt: Float) -> Void {
        let asks = CEArrivalConfig.Asks(Vector4.Distance(player.GetWorldPosition(), this.m_centerNav), this.m_elapsed);
        for a in this.m_cars {
            if a.state > 0 || asks { a.age += dt; }
            if a.state == 0 && asks && a.age >= a.wait { this.AskForCar(a); }
            else if a.state == 1 && a.age > CEArrivalConfig.AnswerSeconds() {
                GameInstance.GetPreventionSpawnSystem(this.GetGameInstance()).CancelSpawnRequest(a.request);
                ArrayPush(this.m_carsOff, a.request);
                this.AskNearer(a, "no answer");
            }
            else if a.state == 2 { this.RunDrive(a, player, dt); }
            else if a.state == 3 { this.RunExit(a); }
            else if a.state == 5 && a.age > 2.0 { this.RunOut(a); }
        }
    }

    // Once more, from a road closer by; then they walk.
    private func AskNearer(a: ref<CEArrival>, why: String) -> Void {
        if a.nearer {
            a.Enter(4);
            this.OnFoot(a.size, why);
            return;
        }
        this.Log("cars: " + why + ", asking nearer by");
        a.nearer = true;
        a.wait = 0.0;
        a.Enter(0);
    }

    private func AskForCar(a: ref<CEArrival>) -> Void {
        let car = CEArrivalConfig.Pick(this.m_gang, a.size);
        if StrLen(car) == 0 {
            a.Enter(4);
            this.OnFoot(a.size, "no car seats them");
            return;
        }
        let records = CEWorldConfig.GangRecords(this.m_gang);
        let people: array<TweakDBID>;
        while ArraySize(people) < a.size { ArrayPush(people, TDBID.Create(records[RandRange(0, ArraySize(records))])); }
        let way = DriveTowardsPlayerStrategyRequest.Create(
            a.nearer ? new Vector2(CEArrivalConfig.FromLeast() / 2.0, CEArrivalConfig.FromMost()) : new Vector2(CEArrivalConfig.FromLeast(), CEArrivalConfig.FromMost()),
            a.nearer ? CEArrivalConfig.Direct() / 2.0 : CEArrivalConfig.Direct());
        a.Enter(1);
        a.request = GameInstance.GetPreventionSpawnSystem(this.GetGameInstance()).RequestChaseVehicle(TDBID.Create(car), people, way);
        this.Log("cars: asked for " + car + " with " + IntToString(a.size) + ", request " + ToString(a.request));
        if a.request == 0u {
            this.AskNearer(a, "refused");
        }
    }

    // True if the request was one of ours.
    public func CarCame(result: SpawnRequestResult) -> Bool {
        let objects = result.spawnedObjects;
        if ArrayContains(this.m_carsOff, result.requestID) {
            ArrayRemove(this.m_carsOff, result.requestID);
            for o in objects { if IsDefined(o) { GameInstance.GetPreventionSpawnSystem(this.GetGameInstance()).RequestDespawn(o.GetEntityID()); } }
            return true;
        }
        for a in this.m_cars {
            if a.state == 1 && a.request == result.requestID {
                for o in objects {
                    if IsDefined(o as VehicleObject) { a.car = o.GetEntityID(); }
                    if IsDefined(o as ScriptedPuppet) { this.TakeOn(a, o.GetEntityID()); }
                }
                this.Log("cars: request " + ToString(a.request) + (result.success ? " came" : " failed") + ", " + IntToString(ArraySize(a.crew)) + " people" + (EntityID.IsDefined(a.car) ? "" : ", no car"));
                if EntityID.IsDefined(a.car) {
                    a.Enter(2);
                    this.Drive(a);
                } else {
                    for id in a.crew { this.Despawn(id); }
                    ArrayClear(a.crew);
                    this.AskNearer(a, "no road");
                }
                return true;
            }
        }
        return false;
    }

    // To the road nearest V once V is there, else to the racket, at the pace of
    // someone in a hurry. The game's own order would let it stop twenty metres
    // short of V, or drive past.
    private func Drive(a: ref<CEArrival>) -> Void {
        let car = this.Body(a.car) as WheeledObject;
        let here = GetPlayer(this.GetGameInstance()).GetWorldPosition();
        if Vector4.Distance(here, this.m_centerNav) > CEArrivalConfig.ThereRange() {
            // Where V is now is not where V will be.
            a.road = this.m_centerNav;
            this.Log("cars: sent to the racket");
        } else {
            let info: NearestRoadFromPlayerInfo;
            GameInstance.GetPreventionSpawnSystem(this.GetGameInstance()).GetNearestRoadFromPlayerInfo(info);
            // It has no answer while V stands far from any road: then V is the goal, as
            // for the police, and the car goes as near as the road takes it.
            a.road = Vector4.IsXYZZero(info.point) ? here : info.point;
            this.Log("cars: sent to " + (Vector4.IsXYZZero(info.point) ? "V" : "the road by V"));
        }
        if !IsDefined(car) { return; }
        let go = new AIVehicleDriveToPointAutonomousCommand();
        go.targetPosition = Vector4.Vector4To3(a.road);
        go.maxSpeed = CEArrivalConfig.Speed();
        go.minSpeed = 6.0;
        go.clearTrafficOnPath = true;
        go.minimumDistanceToTarget = 6.0;
        go.forcedStartSpeed = 10.0;
        let order = new AICommandEvent();
        order.command = go;
        car.QueueEvent(order);
        car.GetAIComponent().SetInitCmd(go);
    }

    // The order the game's own gang chases give: V is a threat, wherever V is.
    private func Sic(npc: ref<ScriptedPuppet>) -> Void {
        let names: array<CName>;
        let threat = new AIInjectCombatThreatCommand();
        threat.targetPuppetRef = CreateEntityReference("#player", names);
        threat.duration = 120.0;
        AIComponent.SendCommand(npc, threat);
    }

    private func TakeOn(a: ref<CEArrival>, id: EntityID) -> Void {
        if ArrayContains(this.m_carPeople, id) { return; }
        ArrayPush(this.m_carPeople, id);
        ArrayPush(a.crew, id);
    }

    private func RunDrive(a: ref<CEArrival>, player: ref<PlayerPuppet>, dt: Float) -> Void {
        let car = this.Body(a.car) as VehicleObject;
        let game = this.GetGameInstance();
        if !IsDefined(car) {
            this.LeaveCar(a, "the car is gone");
            return;
        }
        // Its people may turn up a moment after it.
        let seated: array<wref<GameObject>>;
        VehicleComponent.GetAllPassengers(game, a.car, false, seated);
        for one in seated { if IsDefined(one as NPCPuppet) { this.TakeOn(a, one.GetEntityID()); } }
        if a.age > 4.0 && ArraySize(a.crew) < a.size {
            let missing = a.size - ArraySize(a.crew);
            a.size = ArraySize(a.crew);
            this.OnFoot(missing, "not in the car");
        }
        let hit = car.IsDestroyed();
        for id in a.crew {
            let npc = this.Body(id) as ScriptedPuppet;
            if IsDefined(npc) && npc.IsDead() { hit = true; }
        }
        let speed = AbsF(car.GetCurrentSpeed());
        a.still = speed < 1.0 && a.age > 3.0 ? a.still + dt : 0.0;
        a.moved = a.moved || speed > 3.0;
        // One that never set off, or stands in traffic, is told again.
        if a.tries < 3 && ((!a.moved && a.still > 0.0) || a.still >= 4.0 * Cast<Float>(a.tries + 1)) {
            a.tries += 1;
            if !a.moved { a.still = 0.0; }
            this.Drive(a);
        }
        let pos = car.GetWorldPosition();
        let near = MinF(Vector4.Distance(pos, player.GetWorldPosition()), Vector4.Distance(pos, this.m_centerNav));
        this.Log("cars: " + ToString(a.request) + " is " + IntToString(RoundF(near)) + " m off at " + IntToString(RoundF(speed)) + " m/s, " + IntToString(ArraySize(a.crew)) + " in it, " + IntToString(RoundF(Vector4.Distance(pos, a.road))) + " m to go");
        // Creeping about in traffic is as good as standing in it, and so is driving the wrong way.
        if a.best == 0.0 || near < a.best - 3.0 {
            a.best = near;
            a.held = 0.0;
        } else { a.held += dt; }
        let stop = CEArrivalConfig.Stop(near, CEArrivalConfig.Stood(near, a.still, a.held), a.age, hit);
        if stop == 0 && Vector4.Distance(pos, a.road) < CEArrivalConfig.RoadRange() { stop = 1; }
        // Not before all its people are known, or sent on foot (above): RunExit lets out only those it knows of.
        if stop > 0 && ArraySize(a.crew) < a.size { return; }
        if stop == 1 {
            a.kerb = this.KerbBy(pos);
            if Vector4.IsXYZZero(a.kerb) {
                // A flyover, or a road below the street: nobody could walk from here.
                if !hit && a.still < CEArrivalConfig.StillSeconds() && a.held < CEArrivalConfig.HeldSeconds() && a.age < CEArrivalConfig.DriveSeconds() { return; }
                this.LeaveCar(a, "no way on foot from the car");
                return;
            }
            car.ForceBrakesUntilStoppedOrFor(4.0);
            a.Enter(3);
        } else if stop == 2 {
            this.LeaveCar(a, "the car got stuck");
        }
    }

    // Out of the car they are enemies like any other.
    private func RunExit(a: ref<CEArrival>) -> Void {
        let game = this.GetGameInstance();
        let car = this.Body(a.car) as VehicleObject;
        let late = !IsDefined(car) || a.age > CEArrivalConfig.OutSeconds() * 2.5;
        let slow = !IsDefined(car) || AbsF(car.GetCurrentSpeed()) < 2.0 || a.age > 3.0;
        if !slow { return; }
        let step = a.age > CEArrivalConfig.OutSeconds() * 2.0 ? 3 : (a.age > CEArrivalConfig.OutSeconds() ? 2 : 1);
        let i = ArraySize(a.crew) - 1;
        while i >= 0 {
            let id = a.crew[i];
            let npc = this.Body(id) as ScriptedPuppet;
            if !IsDefined(npc) || npc.IsDead() || late || !VehicleComponent.IsMountedToVehicle(game, npc) {
                ArrayErase(a.crew, i);
                ArrayPush(a.out, id);
                this.AddEnemy(id);
                this.m_byCar += 1;
                if IsDefined(npc) && !npc.IsDead() { this.Sic(npc); }
            } else if step > a.helped {
                // Through the door; the last time without.
                GameInstance.GetWorkspotSystem(game).UnmountFromVehicle(car, npc, step == 3);
            }
            i -= 1;
        }
        if step > a.helped {
            a.helped = step;
            this.Log("cars: " + ToString(a.request) + (step == 1 ? " lets them out" : (step == 2 ? " has some who won't get out" : " has some put out")));
        }
        if ArraySize(a.crew) == 0 {
            this.Log("cars: everyone is out of " + ToString(a.request));
            ArrayPush(this.m_carsLeft, a.car);
            a.Enter(5);
        }
    }

    // Ground near a car that leads to the fight on foot, or nothing.
    private func KerbBy(pos: Vector4) -> Vector4 {
        let nav = GameInstance.GetNavigationSystem(this.GetGameInstance());
        let none: Vector4;
        let ring = 1;
        while ring <= 3 {
            let i = 0;
            while i < 8 {
                let turn = Deg2Rad(45.0 * Cast<Float>(i));
                let far = 2.5 * Cast<Float>(ring);
                let probe = pos + new Vector4(CosF(turn) * far, SinF(turn) * far, 1.0, 0.0);
                let ground = nav.GetNearestNavmeshPointBelowOnlyHumanNavmesh(probe, 1.0, 5);
                if !Vector4.IsXYZZero(ground) && AbsF(ground.Z - pos.Z) < 2.0 && this.Reachable(nav, ground) { return ground; }
                i += 1;
            }
            ring += 1;
        }
        return none;
    }

    // Whoever stepped out where there is no walking stands there for good, and V
    // would never find them: a few steps to the side, then.
    private func RunOut(a: ref<CEArrival>) -> Void {
        let game = this.GetGameInstance();
        let nav = GameInstance.GetNavigationSystem(game);
        for id in a.out {
            let npc = this.Body(id) as ScriptedPuppet;
            if IsDefined(npc) && !npc.IsDead() && !ScriptedPuppet.IsDefeated(npc) {
                let at = npc.GetWorldPosition();
                let ground = nav.GetNearestNavmeshPointBelowOnlyHumanNavmesh(at + new Vector4(0.0, 0.0, 1.0, 0.0), 1.0, 5);
                if Vector4.IsXYZZero(ground) || AbsF(ground.Z - at.Z) > 1.5 {
                    let go = new AITeleportCommand();
                    go.position = a.kerb;
                    go.doNavTest = false;
                    AIComponent.SendCommand(npc, go);
                    this.Log("cars: one had no ground to walk on, moved " + IntToString(RoundF(Vector4.Distance(at, a.kerb))) + " m");
                    this.Sic(npc);
                }
            }
        }
        ArrayClear(a.out);
        a.Enter(4);
    }

    // The car is given up and its people come on foot, but not those V shot in it:
    // they were here, and are beaten.
    private func LeaveCar(a: ref<CEArrival>, why: String) -> Void {
        let dead = 0;
        for id in a.crew {
            let npc = this.Body(id) as ScriptedPuppet;
            if IsDefined(npc) && (npc.IsDead() || ScriptedPuppet.IsDefeated(npc)) { dead += 1; }
        }
        this.m_seen += dead;
        this.ScrapCar(a);
        this.OnFoot(a.size - dead, why);
    }

    private func ScrapCar(a: ref<CEArrival>) -> Void {
        // The game takes nobody away in plain sight, so they drive off first.
        let car = this.Body(a.car) as WheeledObject;
        if IsDefined(car) { this.TurnBack(car); }
        for id in a.crew {
            this.Untag(id);
            ArrayRemove(this.m_carPeople, id);
            ArrayPush(this.m_leaving, id);
        }
        ArrayClear(a.crew);
        ArrayPush(this.m_leaving, a.car);
        a.Enter(4);
    }

    // As the game sends its police away once V has lost them: every order they
    // had is dropped first, or the car goes on with the one that brought it here.
    private func TurnBack(car: ref<WheeledObject>) -> Void {
        let prevention = GameInstance.GetPreventionSpawnSystem(this.GetGameInstance());
        prevention.InterruptAllActionAndCommands(car);
        let go = new AIVehiclePanicCommand();
        go.allowSimplifiedMovement = true;
        go.ignoreTickets = true;
        go.useSpeedBasedLookupRange = true;
        let order = new AICommandEvent();
        order.command = go;
        car.QueueEvent(order);
        car.GetAIComponent().SetInitCmd(go);
        prevention.RequestDespawnVehicleAndPassengers(car);
    }

    // The fight is over: whoever is still on the way turns back.
    private func CallOffCars() -> Void {
        for a in this.m_cars {
            if a.state == 1 {
                GameInstance.GetPreventionSpawnSystem(this.GetGameInstance()).CancelSpawnRequest(a.request);
                ArrayPush(this.m_carsOff, a.request);
            }
            if a.state == 2 || a.state == 3 { this.ScrapCar(a); }
        }
        ArrayClear(this.m_cars);
    }

    // Their cars stay until V has moved off; one V took is V's to leave.
    private func TidyCars(player: ref<PlayerPuppet>, dt: Float) -> Void {
        let mounted = player.GetMountedVehicle();
        // One that stands still is told again.
        this.m_leaveIn -= dt;
        let again = this.m_leaveIn <= 0.0;
        if again { this.m_leaveIn = 5.0; }
        let l = ArraySize(this.m_leaving) - 1;
        while l >= 0 {
            if !this.IsIn(this.m_leaving[l]) { ArrayErase(this.m_leaving, l); }
            else {
                // More than once: they tell each other about V.
                this.StandDown(this.Body(this.m_leaving[l]) as ScriptedPuppet);
                let car = this.Body(this.m_leaving[l]) as WheeledObject;
                if IsDefined(car) && again && AbsF(car.GetCurrentSpeed()) < 1.0 { this.TurnBack(car); }
                GameInstance.GetPreventionSpawnSystem(this.GetGameInstance()).RequestDespawn(this.m_leaving[l]);
            }
            l -= 1;
        }
        let i = ArraySize(this.m_carsLeft) - 1;
        while i >= 0 {
            let id = this.m_carsLeft[i];
            let car = this.Body(id) as VehicleObject;
            let using = IsDefined(mounted) && mounted.GetEntityID() == id;
            if !IsDefined(car) {
                ArrayErase(this.m_carsLeft, i);
            } else if !using && this.m_kind == 0 && Vector4.Distance(car.GetWorldPosition(), player.GetWorldPosition()) > CEArrivalConfig.LeaveRange() {
                GameInstance.GetPreventionSpawnSystem(this.GetGameInstance()).RequestDespawn(id);
                ArrayErase(this.m_carsLeft, i);
            }
            i -= 1;
        }
    }

    // ---- once spawned: who fights whom -------------------------------------

    // Called every tick of a fight: sets attitudes on anyone who has spawned
    // since the last tick.
    private func Wire(player: ref<PlayerPuppet>) -> Void {
        let des = GameInstance.GetDynamicEntitySystem();
        for id in this.m_guards {
            if !ArrayContains(this.m_wired, id) && this.IsIn(id) {
                let guard = this.Body(id) as ScriptedPuppet;
                if IsDefined(guard) {
                    ArrayPush(this.m_wired, id);
                    this.Log("guard in the world");
                    this.Befriend(guard, player);
                    for other in this.m_enemies {
                        let enemy = this.Body(other) as ScriptedPuppet;
                        if IsDefined(enemy) && ArrayContains(this.m_wired, other) {
                            CEWorldUtil.MakeHostile(enemy, guard, false);
                            CEWorldUtil.MakeHostile(guard, enemy, false);
                        }
                    }
                }
            }
        }
        for id in this.m_enemies {
            if !ArrayContains(this.m_wired, id) && this.IsIn(id) {
                let npc = this.Body(id) as ScriptedPuppet;
                if IsDefined(npc) {
                    ArrayPush(this.m_wired, id);
                    ArrayPush(this.m_watch, id);
                    ArrayPush(this.m_watchSince, this.m_elapsed);
                    this.m_seen += 1;
                    this.Log("enemy in the world (" + IntToString(this.m_seen) + ")");
                    CEWorldUtil.MakeHostile(npc, player, true);
                    for other in this.m_guards {
                        let guard = this.Body(other) as ScriptedPuppet;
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
    public func Kind() -> Int32 { return 0; }
    public func FightId() -> String { return ""; }
    public func Gang() -> String { return ""; }
    public func TakeLog() -> array<String> { let none: array<String>; return none; }
    public func DebugShowPosts(id: String) -> String { return "Needs Codeware"; }
    public func DebugHidePosts() -> Void {}
    public func RefreshPins() -> Void {}
}
