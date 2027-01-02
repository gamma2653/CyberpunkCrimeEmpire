// Crime Empire: attackers who drive to the fight instead of appearing at it.
// The game's own system for police chases does the hard part: it finds a road
// near V, puts a car with its people on it and sends it V's way. It only treats
// a car as the police's when the police asked for it (PreventionSystem goes by its
// own tickets), so these stay a gang's. World.reds runs them (RunCars).

module CrimeEmpire

public abstract class CEArrivalConfig {
    public static func Seats() -> Int32 { return 4; }
    public static func MostCars() -> Int32 { return 3; }
    // The road is found from where V is, so they wait for V to be here, and not
    // still driving up. V may also stop short of it: then they come regardless.
    public static func AskRange() -> Float { return 80.0; }
    public static func AskSeconds() -> Float { return 30.0; }
    public static func ThereRange() -> Float { return 45.0; }     // V this near the racket: they make for V, else for the racket
    public static func CarGap() -> Float { return 2.5; }          // seconds between two of them
    public static func FromLeast() -> Float { return 110.0; }     // along the road from V
    public static func FromMost() -> Float { return 230.0; }
    public static func Direct() -> Float { return 70.0; }         // as the crow flies, at least
    public static func AnswerSeconds() -> Float { return 8.0; }   // for the game to find a road
    public static func StopRange() -> Float { return 32.0; }      // this near V or the racket they get out
    public static func RoadRange() -> Float { return 14.0; }      // or this near the road beside V
    public static func Speed() -> Float { return 17.0; }          // metres a second
    public static func StillSeconds() -> Float { return 4.0; }    // held up this long: they get out there
    public static func FarStillSeconds() -> Float { return 12.0; }  // further off they wait it out longer
    public static func HeldSeconds() -> Float { return 8.0; }     // or no nearer for this long
    public static func FarHeldSeconds() -> Float { return 15.0; }  // the same, further off: the road may lead away first
    public static func DriveSeconds() -> Float { return 45.0; }
    public static func WalkRange() -> Float { return 95.0; }      // further than this is no arrival
    public static func CloseRange() -> Float { return 55.0; }     // held up nearer than this they get out sooner
    public static func OutSeconds() -> Float { return 5.0; }      // then they are helped out
    public static func LostSeconds() -> Float { return 25.0; }    // out of it and still nowhere near V: others come instead
    public static func LeaveRange() -> Float { return 70.0; }     // their cars go when V is this far off

    // A gang's own cars. The Animals and the Scrappers have none.
    public static func Cars(gang: String) -> array<String> {
        if Equals(gang, "tyger") { return ["Vehicle.v_standard2_archer_quartz_tyger", "Vehicle.v_standard25_villefort_columbus_tyger"]; }
        if Equals(gang, "valentinos") { return ["Vehicle.v_standard2_thorton_colby_valentinos", "Vehicle.v_standard3_thorton_mackinaw_valentinos"]; }
        if Equals(gang, "sixth") { return ["Vehicle.v_standard2_chevalier_thrax_sixth_street", "Vehicle.v_standard2_archer_hella_sixth_street"]; }
        if Equals(gang, "voodoo") { return ["Vehicle.v_standard2_thorton_galena_voodoo_boys"]; }
        if Equals(gang, "barghest") { return ["Vehicle.v_standard2_archer_hella_kurtz"]; }
        if Equals(gang, "maelstrom") { return ["Vehicle.v_standard2_chevalier_thrax_maelstrom", "Vehicle.v_standard2_thorton_galena_maelstrom"]; }
        if Equals(gang, "mox") { return ["Vehicle.v_standard2_archer_quartz_mox", "Vehicle.v_sport2_villefort_alvarado_mox"]; }
        if Equals(gang, "scavengers") { return ["Vehicle.v_standard2_archer_hella_scavengers", "Vehicle.v_standard25_villefort_columbus_scavengers"]; }
        if Equals(gang, "wraiths") { return ["Vehicle.v_standard25_thorton_colby_nomad_wraith", "Vehicle.v_standard2_thorton_galena_nomad_wraith"]; }
        if Equals(gang, "aldecaldos") { return ["Vehicle.v_standard25_thorton_colby_nomad", "Vehicle.v_standard2_thorton_galena_nomad"]; }
        return ["Vehicle.v_standard2_villefort_cortes_poor", "Vehicle.v_standard2_archer_hella_poor", "Vehicle.v_standard2_thorton_galena_poor"];
    }

    // Seats in a car, as its record has them.
    public static func SeatsIn(car: String) -> Int32 {
        let record = TweakDBInterface.GetVehicleRecord(TDBID.Create(car));
        if !IsDefined(record) || !IsDefined(record.VehDataPackage()) || !IsDefined(record.VehDataPackage().VehSeatSet()) { return 0; }
        return record.VehDataPackage().VehSeatSet().GetVehSeatsCount();
    }

    // As many to a car as the gang's own cars seat, if three of those will carry
    // them all; else four, in plain ones if need be.
    public static func SeatsFor(gang: String, count: Int32) -> Int32 {
        let most = 0;
        let cars = CEArrivalConfig.Cars(gang);
        for car in cars { most = Max(most, CEArrivalConfig.SeatsIn(car)); }
        return most > 0 && most * CEArrivalConfig.MostCars() >= count ? Min(most, CEArrivalConfig.Seats()) : CEArrivalConfig.Seats();
    }

    // One of the gang's cars that seats this many, or else a plain one; "" for none.
    public static func Pick(gang: String, size: Int32) -> String {
        let cars = CEArrivalConfig.Cars(gang);
        let fit: array<String>;
        for car in cars { if CEArrivalConfig.SeatsIn(car) >= size { ArrayPush(fit, car); } }
        if ArraySize(fit) == 0 && StrLen(gang) > 0 { return CEArrivalConfig.Pick("", size); }
        return ArraySize(fit) > 0 ? fit[RandRange(0, ArraySize(fit))] : "";
    }

    // How many ride in each car: as few cars as will do, evenly filled. Whoever
    // finds no seat comes on foot.
    public static func Split(count: Int32, seats: Int32) -> array<Int32> {
        let sizes: array<Int32>;
        let riding = Min(count, seats * CEArrivalConfig.MostCars());
        if riding <= 0 { return sizes; }
        let cars = (riding + seats - 1) / seats;
        let i = 0;
        while i < cars {
            ArrayPush(sizes, riding / cars + (i < riding % cars ? 1 : 0));
            i += 1;
        }
        return sizes;
    }

    // Whether they are sent for now.
    public static func Asks(vAway: Float, waited: Float) -> Bool {
        return vAway <= CEArrivalConfig.AskRange() || waited >= CEArrivalConfig.AskSeconds();
    }

    // How long a car counts as standing still, one that gets no nearer included.
    public static func Stood(near: Float, still: Float, held: Float) -> Float {
        let most = near <= CEArrivalConfig.CloseRange() ? CEArrivalConfig.HeldSeconds() : CEArrivalConfig.FarHeldSeconds();
        return held >= most ? MaxF(still, CEArrivalConfig.FarStillSeconds()) : still;
    }

    // Whether a car on its way should let them out: 0 drive on, 1 here, 2 it never got near.
    public static func Stop(near: Float, still: Float, age: Float, hit: Bool) -> Int32 {
        if near <= CEArrivalConfig.StopRange() { return 1; }
        let most = near <= CEArrivalConfig.CloseRange() ? CEArrivalConfig.StillSeconds() : CEArrivalConfig.FarStillSeconds();
        if hit || still >= most || age >= CEArrivalConfig.DriveSeconds() {
            return near <= CEArrivalConfig.WalkRange() ? 1 : 2;
        }
        return 0;
    }
}

public class CEArrival extends IScriptable {
    public let size: Int32;
    public let wait: Float;             // before it is asked for
    public let state: Int32;            // 0 to be asked for, 1 asked for, 2 on its way, 3 getting out, 4 over, 5 just out
    public let age: Float;              // seconds in that state
    public let still: Float;
    public let best: Float;             // the nearest it has been
    public let held: Float;             // seconds since it last got nearer
    public let request: Uint32;
    public let nearer: Bool;            // asked for a second time, from nearby
    public let car: EntityID;
    public let crew: array<EntityID>;   // those still in it
    public let out: array<EntityID>;    // those who have left it
    public let kerb: Vector4;           // by the car, with a way to the fight on foot
    public let helped: Int32;
    public let moved: Bool;
    public let tries: Int32;            // orders to drive given again
    public let road: Vector4;           // where it is headed

    public func Enter(state: Int32) -> Void {
        this.state = state;
        this.age = 0.0;
    }
}

// The game's answer to a request. It knows none of the police's about these, and
// leaves the ones it does not know alone.
@if(ModuleExists("Codeware"))
@wrapMethod(PreventionSpawnSystem)
protected func SpawnRequestFinished(requestResult: SpawnRequestResult) -> Void {
    let world = CrimeEmpireWorld.GetInstance(GetGameInstance());
    if IsDefined(world) && world.CarCame(requestResult) { return; }
    wrappedMethod(requestResult);
}
