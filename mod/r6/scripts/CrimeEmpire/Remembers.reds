// Crime Empire: living beside Night City Remembers (DigitalVixen), which keeps count of
// who V killed, turns a gang hostile when it knows it was V, and thins out a gang V has
// bled. Everything here compiles to nothing without it, and nothing of it is in this mod.
// Read against Night City Remembers 3.10.0.
//
// What is settled here:
//   our people     with its spawn culling switched on (it is off as it comes) it deletes
//                  some of a thinned-out gang's people as they appear. Aimed at ours, the
//                  attackers of a wiped-out gang came without their markers (and called
//                  straight at one of ours, its deletion left a ghost at the middle of the
//                  map). It leaves quest people alone, and it looks when they appear: so
//                  those this mod puts in the world (attackers, a war's fighters, allies,
//                  guards) are marked as quest people for the second that takes, and no
//                  longer.
//   the street     where V runs a district this mod calms the local gang. Not a gang
//                  Night City Remembers has hostile: what V did to them counts for more.

module CrimeEmpire

@if(ModuleExists("NightCityRemembers"))
import NightCityRemembers.*

public abstract class CERemembers {
    // Its number for one of our gangs (NCRFactions.GetIndex), -1 for one it does not keep.
    public static func Faction(gang: String) -> Int32 {
        switch gang {
            case "maelstrom": return 0;
            case "tyger": return 1;
            case "animals": return 2;
            case "scavengers": return 3;
            case "valentinos": return 4;
            case "voodoo": return 5;
            case "sixth": return 6;
            case "wraiths": return 11;
            case "barghest": return 12;
            case "mox": return 14;
            case "aldecaldos": return 15;
        }
        return -1;
    }

    @if(ModuleExists("NightCityRemembers"))
    public static func IsThere(game: GameInstance) -> Bool {
        let theirs = NCRSystem.Get(game);
        return IsDefined(theirs) && theirs.IsEnabled();
    }
    @if(!ModuleExists("NightCityRemembers"))
    public static func IsThere(game: GameInstance) -> Bool { return false; }

    // That gang knows what V did to it, over there.
    @if(ModuleExists("NightCityRemembers"))
    public static func Hostile(game: GameInstance, gang: String) -> Bool {
        let faction = CERemembers.Faction(gang);
        if faction < 0 || !CERemembers.IsThere(game) { return false; }
        return NCRSystem.Get(game).IsFactionHostile(faction);
    }
    @if(!ModuleExists("NightCityRemembers"))
    public static func Hostile(game: GameInstance, gang: String) -> Bool { return false; }

    // What this mod does with a gang member on the street: 0 leaves them as they are, 1 makes
    // them hostile, 2 calms them. ours: this mod has the gang hostile here; respect: it would
    // calm them; theirs: Night City Remembers has the gang hostile.
    public static func Street(ours: Bool, respect: Int32, theirs: Bool) -> Int32 {
        if ours { return 1; }
        if respect == 0 || theirs { return 0; }
        return 2;
    }

    // Someone this mod put in the world.
    @if(ModuleExists("NightCityRemembers"))
    public static func IsOurs(npc: ref<ScriptedPuppet>) -> Bool {
        if !IsDefined(npc) { return false; }
        let entities = GameInstance.GetDynamicEntitySystem();
        return IsDefined(entities) && entities.IsTagged(npc.GetEntityID(), n"CrimeEmpire.Spawned");
    }

    // One of ours appearing, to be kept out of its culling. Not somebody who is a quest
    // person already: that mark is not ours to take off again.
    @if(ModuleExists("NightCityRemembers"))
    public static func Spares(npc: ref<NPCPuppet>) -> Bool {
        return CERemembers.IsThere(npc.GetGame()) && CERemembers.IsOurs(npc) && !npc.IsQuest();
    }
    @if(!ModuleExists("NightCityRemembers"))
    public static func Spares(npc: ref<NPCPuppet>) -> Bool { return false; }

    // Testing: bleeds a gang dry over there and switches its culling on, so that every one of
    // that gang's people is deleted as they appear; or puts both back. Returns how thinned out
    // it now counts them (7 is wiped out), -1 when it is not installed. Its own API and its
    // settings object, nothing of it is written to a save: the tests block saving.
    @if(ModuleExists("NightCityRemembers"))
    public static func TestBleed(sys: ref<CrimeEmpireSystem>, gang: String, on: Bool) -> Int32 {
        let game = sys.GetGameInstance();
        let faction = CERemembers.Faction(gang);
        if faction < 0 || !CERemembers.IsThere(game) { return -1; }
        let theirs = NCRSystem.Get(game);
        let settings = theirs.GetConfig();
        if Equals(on, sys.GetFact("test_bled") > 0) { return theirs.GetFactionExtinctionTier(faction); }
        if on {
            sys.SetFact("test_bled", settings.spawnCullingEnabled ? 2 : 1);
            settings.spawnCullingEnabled = true;
            theirs.AdjustPopulation(faction, -1000000, "Crime Empire's test");
        } else {
            settings.spawnCullingEnabled = sys.GetFact("test_bled") == 2;
            sys.SetFact("test_bled", 0);
            theirs.AdjustPopulation(faction, 1000000, "Crime Empire's test, put back");
        }
        return theirs.GetFactionExtinctionTier(faction);
    }
    @if(!ModuleExists("NightCityRemembers"))
    public static func TestBleed(sys: ref<CrimeEmpireSystem>, gang: String, on: Bool) -> Int32 { return -1; }
}
