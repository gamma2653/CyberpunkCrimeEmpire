// Crime Empire: calls. Hired lieutenants are contacts on V's phone. What matters they
// ring about, and are heard only once V picks up; a call V misses is kept as a text.
// V can ring them too. See "Calls" in docs/GUIDE.md.
//
// The game's own phone does the ringing and the screen. A call is ours when its contact
// is; nothing here ends, answers or delays any other.

module CrimeEmpire

// Tuning.
public abstract class CECallsConfig {
    // Who is on the phone, in the order they are listed. Everything else follows from this.
    public static func People() -> array<String> { return ["brick", "kenji", "static", "june"]; }

    // What is worth a call, when a lieutenant has it to say. All else is a text.
    public static func Matters() -> array<Int32> {
        return [
            CEPhoneFeature.Attack(),
            CECrewFeature.Unhappy(),
            CEErrandsFeature.Ask(),
            CEErrandsFeature.There(),
            CERelicFeature.Notice(),
            CERelicFeature.Heir(),
            CERelicFeature.Dispute(),
            CECallsFeature.Test()
        ];
    }

    public static func Beat() -> Float { return 0.25; }       // seconds between two looks
    public static func RingsFor() -> Float { return 12.0; }   // the phone's own limit is 8
    public static func PicksUp() -> Float { return 2.5; }     // a lieutenant V calls
    public static func NoAnswer() -> Float { return 6.0; }    // when they can't
    public static func Hello() -> Float { return 0.75; }      // before the first line
    public static func Goodbye() -> Float { return 0.75; }    // after the last
    public static func Patience() -> Float { return 180.0; }  // a call waits this long for a good moment; then it is a text
    public static func Calm() -> Float { return 45.0; }       // after loading, waking or skipping time
    public static func AfterCall() -> Float { return 15.0; }
    public static func AfterTalk() -> Float { return 5.0; }
    public static func HashBase() -> Int32 { return 1129000100; }
}

// What V is in the middle of.
public class CEMoment extends IScriptable {
    public let somebodyElse: Bool;   // a flashback
    public let phone: Bool;          // on another call, or the phone is blocked
    public let fight: Bool;
    public let scene: Bool;
    public let menu: Bool;
    public let talk: Bool;           // somebody is talking
    public let calm: Float;          // seconds of peace left
}

public class CECall extends IScriptable {
    public let who: String;          // crew id
    public let m: ref<CEMessage>;    // what it is about; slot -1 when it is only talk
    public let byV: Bool;            // V is calling
    public let answers: Bool;        // and they will pick up
    public let known: Bool;          // the rules put it on screen already
    public let waited: Float;
}

public abstract class CECalls {
    public static func Feature(sys: ref<CrimeEmpireSystem>) -> ref<CECallsFeature> { return sys.FindFeature(17) as CECallsFeature; }

    // ---- contacts ----------------------------------------------------------

    public static func ContactId(id: String) -> String { return "crimeempire_" + id; }

    // Whose contact it is, or "".
    public static func WhoIs(contact: String) -> String {
        let people = CECallsConfig.People();
        for id in people {
            if Equals(CECalls.ContactId(id), contact) { return id; }
        }
        return "";
    }

    public static func IsOurs(contact: CName) -> Bool { return StrLen(CECalls.WhoIs(NameToString(contact))) > 0; }

    public static func Hash(id: String) -> Int32 {
        let people = CECallsConfig.People();
        let i = 0;
        while i < ArraySize(people) {
            if Equals(people[i], id) { return CECallsConfig.HashBase() + i; }
            i += 1;
        }
        return 0;
    }

    // Their texts, oldest first.
    public static func Thread(sys: ref<CrimeEmpireSystem>, id: String) -> array<ref<CEMessage>> {
        let out: array<ref<CEMessage>>;
        let list = CEPhone.Messages(sys);
        for m in list {
            if Equals(m.sender, "crew:" + id) { ArrayInsert(out, 0, m); }
        }
        return out;
    }

    // Their entry in the phone's lists; null when they are not on the crew.
    public static func Contact(sys: ref<CrimeEmpireSystem>, id: String, isText: Bool) -> ref<ContactData> {
        let c = sys.FindCrew(id);
        if !IsDefined(c) || !sys.IsHired(id) { return null; }
        let d = new ContactData();
        d.id = CECalls.ContactId(id);
        d.contactId = CECalls.ContactId(id);
        d.hash = CECalls.Hash(id);
        d.localizedName = c.name;
        d.avatarID = CECalls.Avatar(id);
        d.timeStamp = GameInstance.GetTimeSystem(sys.GetGameInstance()).GetGameTime();
        d.type = isText ? MessengerContactType.SingleThread : MessengerContactType.Contact;
        d.isCallable = !isText;   // the thread window can only ring contacts from the game's journal
        if !CEPhoneApp.IsThere() { return d; }
        let thread = CECalls.Thread(sys, id);
        d.messagesCount = ArraySize(thread);
        d.hasMessages = d.messagesCount > 0;
        for m in thread {
            d.lastMesssagePreview = m.text;
            d.localizedPreview = m.text;
            d.playerIsLastSender = m.answered > 0;
            if m.unread { ArrayPush(d.unreadMessages, m.seq); }
            if m.IsWaiting() { d.playerCanReply = true; }
        }
        d.unreadMessegeCount = ArraySize(d.unreadMessages);
        return d;
    }

    // Their picture: init.lua makes the records, for the sheet in archive/pc/mod.
    public static func Avatar(id: String) -> TweakDBID {
        let own = TDBID.Create("PhoneAvatars.CrimeEmpire_" + id);
        return IsDefined(TweakDBInterface.GetUIIconRecord(own)) ? own : t"PhoneAvatars.Avatar_Unknown";
    }

    // The picture for the call screen: ours for a call of ours, else the game's.
    public static func AvatarOnLine(given: TweakDBID) -> TweakDBID {
        let line = CECalls.Line(GetGameInstance());
        let id = CECalls.WhoIs(NameToString(line.contactName));
        return StrLen(id) > 0 ? CECalls.Avatar(id) : given;
    }

    // ---- rules ---------------------------------------------------------------

    // Is this something they call about, rather than text?
    public static func IsCall(sys: ref<CrimeEmpireSystem>, m: ref<CEMessage>) -> Bool {
        if !IsDefined(m) || !sys.GetSettings().phoneCalls || m.answered != 0 || !StrBeginsWith(m.sender, "crew:") { return false; }
        let id = StrAfterFirst(m.sender, ":");
        // In locals first: searching a function's result directly goes wrong in game.
        let matters = CECallsConfig.Matters();
        let people = CECallsConfig.People();
        return ArrayContains(matters, m.kind) && ArrayContains(people, id) && CECrewRules.IsAround(sys, id);
    }

    // Who tells V when nobody is posted where it happens: the first on the list who is around, or "".
    public static func Reporter(sys: ref<CrimeEmpireSystem>) -> String {
        let people = CECallsConfig.People();
        for id in people {
            if CECrewRules.IsAround(sys, id) { return id; }
        }
        return "";
    }

    // Why the phone can't ring now; "" when it can.
    public static func WhyNot(now: ref<CEMoment>) -> String {
        if now.somebodyElse { return "somebody else is played"; }
        if now.menu { return "a menu is open"; }
        if now.fight { return "a fight"; }
        if now.scene { return "a scene"; }
        if now.phone { return "another call, or no phone"; }
        if now.talk { return "somebody is talking"; }
        return now.calm > 0.0 ? "too soon" : "";
    }

    // Game time ran away from the clock: V slept, skipped time, or was moved by the story.
    // The game's day is 8 times as fast.
    public static func Skipped(seconds: Float, gameSeconds: Float) -> Bool { return AbsF(gameSeconds - seconds * 8.0) > 1800.0 + seconds * 8.0; }

    // What V hears when calling: what they have been waiting to say, else how things stand.
    public static func Answer(sys: ref<CrimeEmpireSystem>, id: String) -> ref<CEMessage> {
        let thread = CECalls.Thread(sys, id);
        let matters = CECallsConfig.Matters();
        let i = ArraySize(thread) - 1;
        while i >= 0 {
            let old = thread[i];
            if old.IsWaiting() || (old.unread && ArrayContains(matters, old.kind)) { return old; }
            i -= 1;
        }
        let m = new CEMessage();
        m.slot = -1;
        m.sender = "crew:" + id;
        m.text = CECalls.HowThingsStand(sys, id);
        return m;
    }

    public static func HowThingsStand(sys: ref<CrimeEmpireSystem>, id: String) -> String {
        let owned = sys.OwnedAll();
        for b in owned {
            if sys.IsUnderSiege(b.id) { return "Can't talk, boss. They're at the " + b.name + (Equals(id, "brick") ? " right now. Jackin' out." : " right now. Get over there."); }
        }
        if sys.GetLoyalty(id) < CECrewConfig.WarnUnder() { return "You want something? Funny. So do I. Eddies, mostly."; }
        if Equals(CECrewRules.With(sys), id) { return CECrewRules.HereLine(id); }
        if sys.GetHeat() >= sys.GetRaidThreshold() { return "Keep it short. Badges are all over us, and they've got ears."; }
        if sys.GetTakings() > 0 { return "All quiet. E$" + CEFormat.Eddies(sys.GetTakings()) + " in the bag, whenever you want it."; }
        if Equals(id, "brick") { return "All quiet, boss. Nobody's bleeding who shouldn't be."; }
        if Equals(id, "kenji") { return "All quiet. Engine's warm, if you need me."; }
        if Equals(id, "static") { return "Net's quiet. I don't trust it, but it's quiet."; }
        return "All quiet, V. Enjoy it. It never lasts.";
    }

    // ---- the line ------------------------------------------------------------

    public static func Phone(game: GameInstance) -> ref<PhoneSystem> { return GameInstance.GetScriptableSystemsContainer(game).Get(n"PhoneSystem") as PhoneSystem; }

    public static func Line(game: GameInstance) -> PhoneCallInformation {
        let none: PhoneCallInformation;
        let board = GameInstance.GetBlackboardSystem(game).Get(GetAllBlackboardDefs().UI_ComDevice);
        return IsDefined(board) ? FromVariant<PhoneCallInformation>(board.GetVariant(GetAllBlackboardDefs().UI_ComDevice.PhoneCallInformation)) : none;
    }

    // Also true in its pauses, when there are no subtitles.
    public static func InConversation(player: ref<PlayerPuppet>) -> Bool {
        if !IsDefined(player) { return false; }
        let scenes = GameInstance.GetSceneSystem(player.GetGame()).GetScriptInterface();
        return IsDefined(scenes) && scenes.IsEntityInDialogue(player.GetEntityID());
    }

    public static func IsLive(call: PhoneCallInformation) -> Bool { return Equals(call.callPhase, questPhoneCallPhase.IncomingCall) || Equals(call.callPhase, questPhoneCallPhase.StartCall); }

    // The name to put on the call screen, or "" when the call is the game's.
    public static func NameOnLine() -> String {
        let game = GetGameInstance();
        let sys = CrimeEmpireSystem.GetInstance(game);
        if !IsDefined(sys) { return ""; }
        // In a local first: a field of a function's result directly is empty in game.
        let line = CECalls.Line(game);
        let c = sys.FindCrew(CECalls.WhoIs(NameToString(line.contactName)));
        return IsDefined(c) ? c.name : "";
    }

    // A call of ours that nobody is on any more, as after loading: the phone would ring again.
    public static func Sweep(game: GameInstance) -> Void {
        let call = CECalls.Line(game);
        if !CECalls.IsLive(call) || !CECalls.IsOurs(call.contactName) { return; }
        call.callPhase = questPhoneCallPhase.EndCall;
        GameInstance.GetBlackboardSystem(game).Get(GetAllBlackboardDefs().UI_ComDevice).SetVariant(GetAllBlackboardDefs().UI_ComDevice.PhoneCallInformation, ToVariant(call), true);
    }
}

// The calls waiting for a good moment, and the one V is on. Nothing of it is saved: after
// a load, whatever they had to say is among the texts.
public class CECallsFeature extends CEFeature {
    private let m_waiting: array<ref<CECall>>;
    private let m_call: ref<CECall>;
    private let m_talking: Bool;             // picked up; before that it rings
    private let m_time: Float;               // seconds of ringing
    private let m_lines: array<ref<CELine>>;
    private let m_next: Int32;
    private let m_showing: ref<CELine>;
    private let m_left: Float;
    private let m_closing: Bool;
    private let m_sound: CName;              // the recording that plays
    private let m_beating: Bool;
    private let m_sinceBeat: Float;
    private let m_clock: Float;              // as of the last look
    private let m_gameClock: Float;
    private let m_peaceAt: Float;            // no ringing before this
    private let m_tidied: Bool;
    private let m_hud: wref<NewHudPhoneGameController>;
    private let m_threads: array<ref<IScriptable>>;   // the framework holds these weakly, so they are kept here
    private let m_testStep: Int32;
    private let m_game: CName;               // for testing: the game's contact who rings
    private let m_gameLeft: Float;
    private let m_gameFact: Int32;
    private let m_testSlot: Int32;

    public static func Test() -> Int32 { return 1700; }   // a = index in People()

    public func Owner() -> Int32 { return 17; }

    public func SetHud(hud: ref<NewHudPhoneGameController>) -> Void { this.m_hud = hud; }
    public func HasHud() -> Bool { return IsDefined(this.m_hud); }
    public func IsOnCall() -> Bool { return IsDefined(this.m_call); }

    // It will ring about this one, or is doing so.
    public func Has(m: ref<CEMessage>) -> Bool {
        let key = CEDialogue.KeyOf(m);
        if IsDefined(this.m_call) && Equals(CEDialogue.KeyOf(this.m_call.m), key) { return true; }
        for c in this.m_waiting {
            if Equals(CEDialogue.KeyOf(c.m), key) { return true; }
        }
        return false;
    }

    // Rings about a message when the moment is right. False when it is for the texts. known: V has seen the news on screen.
    public func Ring(sys: ref<CrimeEmpireSystem>, m: ref<CEMessage>, known: Bool) -> Bool {
        if sys.IsQuiet() || sys.IsSomebodyElse() || !CECalls.IsCall(sys, m) || !CEDialogue.Feature(sys).CanShow() { return false; }
        if this.Has(m) { return true; }
        let c = new CECall();
        c.who = StrAfterFirst(m.sender, ":");
        c.m = m;
        c.known = known;
        ArrayPush(this.m_waiting, c);
        this.Beat(sys);
        return true;
    }

    // V calls one of them.
    public func Dial(sys: ref<CrimeEmpireSystem>, id: String) -> Void {
        if IsDefined(this.m_call) || !sys.IsHired(id) { return; }
        let c = new CECall();
        c.who = id;
        c.byV = true;
        c.answers = CECrewRules.IsAround(sys, id);
        c.m = CECalls.Answer(sys, id);
        // Without subtitles there is nothing to hear: they text back.
        if c.answers && !CEDialogue.Feature(sys).CanShow() {
            CEPhone.Notice(sys, c.m, false);
            return;
        }
        // They needn't ring about it any more.
        let i = ArraySize(this.m_waiting) - 1;
        while i >= 0 {
            if Equals(CEDialogue.KeyOf(this.m_waiting[i].m), CEDialogue.KeyOf(c.m)) { ArrayErase(this.m_waiting, i); }
            i -= 1;
        }
        this.Start(sys, c);
    }

    // ---- the clock -------------------------------------------------------------

    private func Beat(sys: ref<CrimeEmpireSystem>) -> Void {
        if this.m_beating { return; }
        this.m_beating = true;
        this.m_sinceBeat = 0.0;
        let beat = new CECallsBeat();
        beat.sys = sys;
        GameInstance.GetDelaySystem(sys.GetGameInstance()).DelayCallback(beat, CECallsConfig.Beat(), false);
    }

    public func OnBeat(sys: ref<CrimeEmpireSystem>) -> Void {
        this.m_beating = false;
        this.Step(sys);
        if IsNameValid(this.m_game) { this.RunGameCall(sys); }
        if IsDefined(this.m_call) || ArraySize(this.m_waiting) > 0 || IsNameValid(this.m_game) { this.Beat(sys); }
    }

    public func WorldTick(world: ref<CrimeEmpireWorld>, sys: ref<CrimeEmpireSystem>, player: ref<PlayerPuppet>, dt: Float) -> Void {
        this.Prepare(sys, player);
        this.Watch(sys);
        if IsDefined(this.m_call) || ArraySize(this.m_waiting) > 0 {
            // Should the beat ever be lost, this starts it again.
            this.m_sinceBeat += dt;
            if this.m_sinceBeat > 10.0 { this.m_beating = false; this.Beat(sys); }
        } else {
            let line = CECalls.Line(sys.GetGameInstance());
            if CECalls.IsLive(line) && CECalls.IsOurs(line.contactName) { CECalls.Sweep(sys.GetGameInstance()); }
        }
    }

    // Once a session: threads in the phone's own Messages, and no call left over from the save.
    public func Prepare(sys: ref<CrimeEmpireSystem>, player: ref<GameObject>) -> Void {
        if this.m_tidied || !IsDefined(player) { return; }
        this.m_tidied = true;
        this.m_threads = CEPhoneApp.Open(sys, player);
        let people = CECallsConfig.People();
        for id in people {
            this.Forget(sys, id, true);
            this.Forget(sys, id, false);
        }
    }

    // The game notes the state of every call in a fact, for its quests. Ours goes back to nothing.
    private func FactOf(sys: ref<CrimeEmpireSystem>, id: String, byV: Bool) -> String {
        let contact = StringToName(CECalls.ContactId(id));
        let phone = CECalls.Phone(sys.GetGameInstance());
        return byV ? phone.GetPhoneCallFactName(n"player", contact) : phone.GetPhoneCallFactName(contact, n"player");
    }

    private func Forget(sys: ref<CrimeEmpireSystem>, id: String, byV: Bool) -> Void {
        let quests = GameInstance.GetQuestsSystem(sys.GetGameInstance());
        let fact = this.FactOf(sys, id, byV);
        if quests.GetFactStr(fact) != 0 { quests.SetFactStr(fact, 0); }
    }

    private func Clock(sys: ref<CrimeEmpireSystem>) -> Float { return EngineTime.ToFloat(GameInstance.GetSimTime(sys.GetGameInstance())); }

    private func Peace(sys: ref<CrimeEmpireSystem>, seconds: Float) -> Void { this.m_peaceAt = MaxF(this.m_peaceAt, this.Clock(sys) + seconds); }

    // Notices when V has just loaded, woken up, or put the phone or a talk behind them.
    private func Watch(sys: ref<CrimeEmpireSystem>) -> Void {
        let game = sys.GetGameInstance();
        let now = this.Clock(sys);
        let gameNow = GameInstance.GetTimeSystem(game).GetGameTimeStamp();
        if this.m_gameClock <= 0.0 || CECalls.Skipped(now - this.m_clock, gameNow - this.m_gameClock) { this.Peace(sys, CECallsConfig.Calm()); }
        this.m_clock = now;
        this.m_gameClock = gameNow;
        if CECalls.IsLive(CECalls.Line(game)) { this.Peace(sys, CECallsConfig.AfterCall()); }
        if CEDialogue.Feature(sys).OthersTalk() || CECalls.InConversation(sys.Player()) { this.Peace(sys, CECallsConfig.AfterTalk()); }
    }

    private let m_testShown: Bool;
    private let m_why: String;               // what held a call back at the last look, for the log

    private func Details(sys: ref<CrimeEmpireSystem>, now: ref<CEMoment>) -> String {
        let out = "";
        if now.phone {
            let game = sys.GetGameInstance();
            let line = CECalls.Line(game);
            let phone = CECalls.Phone(game);
            let comms = GameInstance.GetBlackboardSystem(game).Get(GetAllBlackboardDefs().UI_ComDevice);
            out += " (the phone " + (IsDefined(phone) && phone.IsPhoneEnabled() ? "works" : "is off");
            out += comms.GetBool(GetAllBlackboardDefs().UI_ComDevice.ContactsActive) ? ", its list is open" : ", its list is closed";
            out += ", line: " + NameToString(line.contactName) + " " + IntToString(EnumInt(line.callPhase)) + ")";
        }
        let player = sys.Player();
        if now.scene && IsDefined(player) { out += " (tier " + IntToString(PlayerPuppet.GetSceneTier(player)) + ")"; }
        if now.calm > 0.0 { out += " (" + FloatToString(now.calm) + " s to go)"; }
        return out;
    }

    // For a test that waits in vain: what stands in the way, and who V is in a fight with.
    public func TestWhyNot(sys: ref<CrimeEmpireSystem>) -> String {
        let why = CECalls.WhyNot(this.Now(sys));
        let player = sys.Player();
        if !IsDefined(player) || !player.IsInCombat() { return why; }
        let threats = player.GetTargetTrackerComponent().GetHostileThreats(false);
        for threat in threats {
            let who = threat.entity as ScriptedPuppet;
            if IsDefined(who) {
                why += "; " + TDBID.ToStringDEBUG(who.GetRecordID()) + " " + FloatToString(Vector4.Distance(who.GetWorldPosition(), player.GetWorldPosition())) + " m off" + (who.IsDead() ? ", dead" : "") + (VehicleComponent.IsMountedToVehicle(sys.GetGameInstance(), who) ? ", in a car" : "");
            }
        }
        return why;
    }

    private func Now(sys: ref<CrimeEmpireSystem>) -> ref<CEMoment> {
        let now = new CEMoment();
        let player = sys.Player();
        let talk = CEDialogue.Feature(sys);
        let phone = CECalls.Phone(sys.GetGameInstance());
        now.somebodyElse = sys.IsSomebodyElse();
        // Nor while V has the phone out: ringing would close it.
        let comms = GameInstance.GetBlackboardSystem(sys.GetGameInstance()).Get(GetAllBlackboardDefs().UI_ComDevice);
        now.phone = !IsDefined(phone) || !phone.IsCallingEnabled() || comms.GetBool(GetAllBlackboardDefs().UI_ComDevice.ContactsActive);
        now.fight = !IsDefined(player) || player.IsInCombat();
        // Tier 2 is no scene by itself: V's apartment is one all the time.
        now.scene = !IsDefined(player) || player.IsDead() || PlayerPuppet.GetSceneTier(player) >= 3;
        now.menu = talk.InMenu(sys);
        now.talk = talk.OthersTalk() || CECalls.InConversation(player);
        now.calm = this.m_peaceAt - this.Clock(sys);
        return now;
    }

    // ---- a call ------------------------------------------------------------------

    private func Step(sys: ref<CrimeEmpireSystem>) -> Void {
        this.Watch(sys);
        if CEDialogue.Feature(sys).InMenu(sys) { return; }
        if IsDefined(this.m_call) {
            this.Run(sys);
            return;
        }
        if ArraySize(this.m_waiting) == 0 { return; }
        let c = this.m_waiting[0];
        let m = CEPhone.Read(sys, c.m.slot);
        // Its matter is over, or V has read or answered it elsewhere.
        if !IsDefined(m) || !Equals(CEDialogue.KeyOf(m), CEDialogue.KeyOf(c.m)) || m.answered != 0 || !m.unread {
            CEDialogue.Feature(sys).MarkHeard(c.m);
            ArrayErase(this.m_waiting, 0);
            return;
        }
        let now = this.Now(sys);
        if now.somebodyElse { return; }   // it rings when V is back
        for waiting in this.m_waiting { waiting.waited += CECallsConfig.Beat(); }   // those behind it wait as well
        // Too late, or whoever would call no longer can.
        if c.waited > CECallsConfig.Patience() || !CECalls.IsCall(sys, m) || !Equals(m.sender, "crew:" + c.who) {
            ArrayErase(this.m_waiting, 0);
            if c.known { CEDialogue.Feature(sys).MarkHeard(m); } else { this.AsText(sys, m, false); }
            return;
        }
        let why = CECalls.WhyNot(now);
        if !Equals(why, this.m_why) {
            this.m_why = why;
            if StrLen(why) > 0 { sys.Debug("calls: " + c.who + " can't ring yet: " + why + this.Details(sys, now)); }
        }
        if StrLen(why) > 0 { return; }
        sys.Debug("calls: " + c.who + " rings");
        ArrayErase(this.m_waiting, 0);
        c.m = m;
        this.Start(sys, c);
    }

    private func Start(sys: ref<CrimeEmpireSystem>, c: ref<CECall>) -> Void {
        this.Forget(sys, c.who, c.byV);
        this.m_call = c;
        this.m_talking = false;
        this.m_time = 0.0;
        if !this.Signal(sys, questPhoneCallPhase.IncomingCall) {
            this.m_call = null;
            if !c.byV { this.AsText(sys, c.m, false); }
            return;
        }
        this.Beat(sys);
    }

    // Tells the phone what our call does. False when the line is not ours to use.
    private func Signal(sys: ref<CrimeEmpireSystem>, phase: questPhoneCallPhase) -> Bool {
        let phone = CECalls.Phone(sys.GetGameInstance());
        if !IsDefined(phone) || !IsDefined(this.m_call) { return false; }
        let contact = StringToName(CECalls.ContactId(this.m_call.who));
        let request = new questTriggerCallRequest();
        request.caller = this.m_call.byV ? n"Player" : contact;
        request.addressee = this.m_call.byV ? contact : n"Player";
        request.callPhase = phase;
        request.callMode = questPhoneCallMode.Audio;
        request.isRejectable = !this.m_call.byV;
        request.visuals = questPhoneCallVisuals.Default;
        return phone.CrimeEmpireCall(request);
    }

    private func Run(sys: ref<CrimeEmpireSystem>) -> Void {
        let c = this.m_call;
        let line = CECalls.Line(sys.GetGameInstance());
        this.m_time += CECallsConfig.Beat();
        // The phone ended it: nobody picked up in time, or V changed their mind.
        if !CECalls.IsLive(line) || !Equals(line.contactName, StringToName(CECalls.ContactId(c.who))) {
            this.Over(sys, true);
            return;
        }
        let player = sys.Player();
        if sys.IsSomebodyElse() || !IsDefined(player) || player.IsDead() || PlayerPuppet.GetSceneTier(player) >= 3 {
            this.Over(sys, true);
            return;
        }
        if this.m_talking {
            this.Talk(sys);
            return;
        }
        if player.IsInCombat() {
            this.Over(sys, true);
            return;
        }
        if c.byV {
            if c.answers && this.m_time >= CECallsConfig.PicksUp() {
                this.PickUp(sys);
            } else if !c.answers && this.m_time >= CECallsConfig.NoAnswer() {
                this.Over(sys, true);
                let member = sys.FindCrew(c.who);
                // Nobody knows when a gang lets somebody go.
                let why = CETrouble.IsHeld(sys, c.who) ? "A gang has them." : "Back in " + CEFormat.Days(sys.CrewDaysLeft(c.who)) + ".";
                sys.Notify(member.name + " isn't picking up. " + why);
            }
            return;
        }
        // V's answer, where the game's quests look for it.
        let answer = GameInstance.GetQuestsSystem(sys.GetGameInstance()).GetFactStr(this.FactOf(sys, c.who, false));
        if answer == EnumInt(questPhoneTalkingState.Talking) {
            this.PickUp(sys);
        } else if answer == EnumInt(questPhoneTalkingState.Rejected) || this.m_time >= CECallsConfig.RingsFor() {
            this.Over(sys, true);
        }
    }

    private func PickUp(sys: ref<CrimeEmpireSystem>) -> Void {
        this.StopRinging(sys);
        if !this.Signal(sys, questPhoneCallPhase.StartCall) {
            this.Over(sys, true);
            return;
        }
        // The phone makes this sound itself, but only for contacts in the journal.
        GameInstance.GetAudioSystem(sys.GetGameInstance()).Play(n"ui_phone_incoming_call_positive");
        this.m_talking = true;
        this.m_closing = false;
        this.m_lines = CEDialogue.Lines(sys, this.m_call.m);
        this.m_next = 0;
        this.m_left = CECallsConfig.Hello();
    }

    private func Talk(sys: ref<CrimeEmpireSystem>) -> Void {
        this.m_left -= CECallsConfig.Beat();
        if this.m_left > 0.0 { return; }
        if IsDefined(this.m_showing) {
            CEDialogue.Hide(sys.GetGameInstance(), this.m_showing);
            this.m_showing = null;
        }
        if this.m_next < ArraySize(this.m_lines) {
            this.m_showing = this.m_lines[this.m_next];
            this.m_next += 1;
            this.m_left = this.m_showing.seconds;
            CEDialogue.Show(sys.GetGameInstance(), this.m_showing);
            if IsNameValid(this.m_showing.sound) {
                this.m_sound = this.m_showing.sound;
                CEVoices.Play(sys.GetGameInstance(), this.m_sound);
            }
        } else if !this.m_closing {
            this.m_closing = true;
            this.m_left = CECallsConfig.Goodbye();
        } else {
            this.Over(sys, false);
        }
    }

    private func StopRinging(sys: ref<CrimeEmpireSystem>) -> Void {
        let audio = GameInstance.GetAudioSystem(sys.GetGameInstance());
        audio.Play(n"ui_phone_initiation_call_stop");
        audio.Play(n"ui_phone_incoming_call_stop");
    }

    private func StopTalking(sys: ref<CrimeEmpireSystem>) -> Void {
        if IsDefined(this.m_showing) { CEDialogue.Hide(sys.GetGameInstance(), this.m_showing); }
        if IsNameValid(this.m_sound) && !this.m_closing { CEVoices.Stop(sys.GetGameInstance(), this.m_sound); }
        this.m_showing = null;
        this.m_sound = n"";
        ArrayClear(this.m_lines);
        this.m_talking = false;
    }

    // Our call is over. cut: V did not hear it out.
    private func Over(sys: ref<CrimeEmpireSystem>, cut: Bool) -> Void {
        if !this.m_talking { this.StopRinging(sys); }
        this.Signal(sys, questPhoneCallPhase.EndCall);
        this.Close(sys, cut);
    }

    private func Close(sys: ref<CrimeEmpireSystem>, cut: Bool) -> Void {
        let c = this.m_call;
        this.StopTalking(sys);
        this.Forget(sys, c.who, c.byV);
        this.m_call = null;
        this.Peace(sys, CECallsConfig.AfterCall());
        if c.m.slot < 0 { return; }
        let m = CEPhone.Read(sys, c.m.slot);
        if !IsDefined(m) || !Equals(CEDialogue.KeyOf(m), CEDialogue.KeyOf(c.m)) { return; }
        if !cut {
            CEPhone.MarkRead(sys, m);
            CEDialogue.Feature(sys).MarkHeard(m);   // the replies are offered now
        } else if !c.byV {
            this.AsText(sys, m, true);
        }
    }

    private func AsText(sys: ref<CrimeEmpireSystem>, m: ref<CEMessage>, missed: Bool) -> Void {
        if sys.IsSomebodyElse() { return; }   // it waits under Messages
        CEDialogue.Feature(sys).MarkHeard(m);
        if sys.GetSettings().phonePopups { CEPhone.Notice(sys, m, missed); }
    }

    // Another call takes the line this moment. Ours makes way and leaves the line alone.
    public func MakeWay(sys: ref<CrimeEmpireSystem>) -> Void {
        if !IsDefined(this.m_call) { return; }
        if !this.m_talking { this.StopRinging(sys); }
        this.Close(sys, true);
    }

    // The session ends: nothing of ours may stay on the phone.
    public func Leave(sys: ref<CrimeEmpireSystem>) -> Void {
        ArrayClear(this.m_waiting);
        if !IsDefined(this.m_call) { return; }
        if !this.m_talking { this.StopRinging(sys); }
        this.StopTalking(sys);
        this.m_call = null;
        CECalls.Sweep(sys.GetGameInstance());
    }

    public func CallOff(sys: ref<CrimeEmpireSystem>) -> Void {
        ArrayClear(this.m_waiting);
        if IsDefined(this.m_call) { this.Over(sys, true); }
    }

    // ---- testing -------------------------------------------------------------------

    public func Write(sys: ref<CrimeEmpireSystem>, m: ref<CEMessage>) -> Bool {
        let people = CECallsConfig.People();
        if m.kind != CECallsFeature.Test() || m.a < 0 || m.a >= ArraySize(people) || !sys.IsHired(people[m.a]) { return false; }
        m.sender = "crew:" + people[m.a];
        m.text = CERelic.Notice(people[m.a], 1);   // Brick's is recorded
        m.Reply("Loud and clear", 0);
        m.Reply("Wrong number", 0);
        return true;
    }

    public func Rows(sys: ref<CrimeEmpireSystem>, page: String) -> array<ref<CERow>> {
        let rows: array<ref<CERow>>;
        if !Equals(page, "testing") { return rows; }
        let note = CEPhoneApp.IsThere() ? "Threads: Phone Extension Framework" : "Threads: this mod's own Messages only";
        if ArraySize(this.m_waiting) > 0 { note += ". Waiting to ring: " + CECalls.WhyNot(this.Now(sys)); }
        ArrayPush(rows, CERow.Make("Calls", note, 0)
            .Button(sys.IsHired("brick") && !CECrewRules.IsAround(sys, "brick") ? "Brick is away" : "Brick calls", "test_ring", CECrewRules.IsAround(sys, "brick"))
            .Button("V calls Brick", "test_dial", sys.IsHired("brick"))
            .Button("A game's call", "test_game", !IsNameValid(this.m_game))
            .Button("End the call", "test_end", this.IsOnCall()));
        return rows;
    }

    public func Command(sys: ref<CrimeEmpireSystem>, command: String) -> String {
        if Equals(command, "test_ring") {
            CEPhone.Forget(sys, CECallsFeature.Test(), -1);
            let slot = CEPhone.Send(sys, CECallsFeature.Test(), 0, 0);
            if slot < 0 { return "It would not send"; }
            if !this.Has(CEPhone.Read(sys, slot)) { return "Sent as a text: calls are off, Brick is away, or there are no subtitles"; }
            this.m_peaceAt = 0.0;
            let why = CECalls.WhyNot(this.Now(sys));
            return StrLen(why) > 0 ? "Brick rings as soon as nothing is in the way. Now: " + why : "";
        }
        if Equals(command, "test_dial") {
            this.Dial(sys, "brick");
            return "";
        }
        if Equals(command, "test_game") { return this.GameCall(sys) ? "" : "Nobody to call, or the line is taken"; }
        if Equals(command, "test_end") {
            this.CallOff(sys);
            return "";
        }
        return "Unknown command";
    }

    public func Tests() -> array<ref<CETest>> {
        return [
            CETest.Of("calls.contacts.rules", "phone crew"),
            CETest.Of("calls.matters.rules", "phone crew"),
            CETest.Of("calls.moment.rules", "phone"),
            CETest.Of("calls.answer.rules", "phone crew"),
            CETest.Of("calls.ring.world", "phone crew"),
            CETest.Of("calls.real.world", "phone crew"),
            CETest.Of("calls.button.world", "phone crew")
        ];
    }

    public func SelfTest(sys: ref<CrimeEmpireSystem>, name: String) -> Void {
        if !StrBeginsWith(name, "calls.") { return; }
        let s = sys.GetSettings();
        let calls = s.phoneCalls;
        s.phoneCalls = true;
        sys.TestForce(1);
        if Equals(name, "calls.contacts.rules") { this.TestContacts(sys); }
        else if Equals(name, "calls.matters.rules") { this.TestMatters(sys); }
        else if Equals(name, "calls.moment.rules") { this.TestMoment(sys); }
        else if Equals(name, "calls.answer.rules") { this.TestAnswer(sys); }
        s.phoneCalls = calls;
    }

    private func TestContacts(sys: ref<CrimeEmpireSystem>) -> Void {
        sys.Check(!IsDefined(CECalls.Contact(sys, "brick", false)), "calls: nobody is on the phone before they are hired");
        sys.SetFact("crew_brick", 1);
        let c = CECalls.Contact(sys, "brick", false);
        sys.Check(IsDefined(c) && c.isCallable && Equals(c.localizedName, CEPhone.PlainName(sys, "crew:brick")) && Equals(CECalls.WhoIs(c.contactId), "brick"), "calls: once hired they are a contact V can call");
        let people = CECallsConfig.People();
        let hashes: array<Int32>;
        let known = true;
        for id in people {
            if !IsDefined(sys.FindCrew(id)) || ArrayContains(hashes, CECalls.Hash(id)) { known = false; }
            ArrayPush(hashes, CECalls.Hash(id));
        }
        let crew = sys.GetCrew();
        sys.Check(known && ArraySize(people) == ArraySize(crew), "calls: every lieutenant has a contact of their own");
        sys.Check(!CECalls.IsOurs(n"mr_hands") && !CECalls.IsOurs(n"brick") && !CECalls.IsOurs(n"") && CECalls.IsOurs(n"crimeempire_brick"), "calls: the game's contacts are not ours");
        let pictured = true;
        for id in people { if CECalls.Avatar(id) == t"PhoneAvatars.Avatar_Unknown" { pictured = false; } }
        sys.Check(pictured && c.avatarID == CECalls.Avatar("brick"), "calls: every lieutenant has a picture of their own");
        sys.Check(CECalls.Avatar("nobody") == t"PhoneAvatars.Avatar_Unknown", "calls: anybody else gets the game's unknown one");
        CEPhone.SendSilently(sys, CECallsFeature.Test(), 0, 0);
        CEPhone.SendSilently(sys, CECrewFeature.Unhappy(), 0, 0);
        CEPhone.SendSilently(sys, CEPhoneFeature.Test(), 0, 0);
        let thread = CECalls.Thread(sys, "brick");
        sys.Check(ArraySize(thread) == 2 && thread[0].seq < thread[1].seq, "calls: a thread holds their texts only, oldest first");
    }

    private func TestMatters(sys: ref<CrimeEmpireSystem>) -> Void {
        sys.SetFact("crew_brick", 1);
        let m = CEPhone.Read(sys, CEPhone.SendSilently(sys, CECrewFeature.Unhappy(), 0, 0));
        sys.Check(CECalls.IsCall(sys, m), "calls: a lieutenant with a problem calls");
        sys.Check(!this.Ring(sys, m, false) && !this.Has(m), "calls: the self-test rings nobody");
        sys.GetSettings().phoneCalls = false;
        sys.Check(!CECalls.IsCall(sys, m), "calls: turned off, they text");
        sys.GetSettings().phoneCalls = true;
        sys.SetFact("crewback_brick", sys.GetDay() + 3);
        sys.Check(!CECalls.IsCall(sys, m) && Equals(CECalls.Reporter(sys), ""), "calls: nobody rings from a gig or a ripper's chair");
        sys.SetFact("crewback_brick", 0);
        sys.SetFact("lvl_kabuki_bd", 1);
        sys.DebugAttack("kabuki_bd", 1);
        let attack = CEPhone.Find(sys, CEPhoneFeature.Attack(), sys.BusinessIndex("kabuki_bd"));
        sys.Check(IsDefined(attack) && Equals(attack.sender, "crew:brick") && CECalls.IsCall(sys, attack), "calls: whoever is around calls about an attack");
        CEPhone.Answer(sys, m.slot, 1);
        sys.Check(!CECalls.IsCall(sys, CEPhone.Read(sys, m.slot)), "calls: not about what V has answered");
        let news = CEPhone.Read(sys, CEPhone.SendSilently(sys, CEPhoneFeature.JobResult(), 0, 0));
        let fixer = CEPhone.Read(sys, CEPhone.SendSilently(sys, CEPhoneFeature.Test(), 0, 0));
        sys.Check(IsDefined(news) && !CECalls.IsCall(sys, news) && !CECalls.IsCall(sys, fixer), "calls: everyday news, and everybody else, stay texts");
    }

    private func TestMoment(sys: ref<CrimeEmpireSystem>) -> Void {
        let now = new CEMoment();
        sys.Check(Equals(CECalls.WhyNot(now), ""), "calls: a quiet moment will do");
        now.somebodyElse = true;
        let no = StrLen(CECalls.WhyNot(now)) > 0;
        now.somebodyElse = false; now.phone = true;
        no = no && StrLen(CECalls.WhyNot(now)) > 0;
        now.phone = false; now.fight = true;
        no = no && StrLen(CECalls.WhyNot(now)) > 0;
        now.fight = false; now.scene = true;
        no = no && StrLen(CECalls.WhyNot(now)) > 0;
        now.scene = false; now.menu = true;
        no = no && StrLen(CECalls.WhyNot(now)) > 0;
        now.menu = false; now.talk = true;
        no = no && StrLen(CECalls.WhyNot(now)) > 0;
        now.talk = false; now.calm = 1.0;
        no = no && StrLen(CECalls.WhyNot(now)) > 0;
        sys.Check(no, "calls: not in a flashback, a call, a fight, a scene, a menu, a talk, or straight after waking");
        sys.Check(!CECalls.Skipped(2.0, 16.0) && !CECalls.Skipped(2.0, 0.0) && !CECalls.Skipped(600.0, 4800.0), "calls: time passing is not sleeping");
        sys.Check(CECalls.Skipped(2.0, 3600.0) && CECalls.Skipped(2.0, 28800.0), "calls: an hour gone at once is");
    }

    private func TestAnswer(sys: ref<CrimeEmpireSystem>) -> Void {
        sys.SetFact("crew_brick", 1);
        sys.SetFact("loyal_brick", 61);
        let m = CECalls.Answer(sys, "brick");
        sys.Check(m.slot == -1 && StrLen(m.text) > 0 && Equals(m.sender, "crew:brick"), "calls: V calls, and hears how things stand");
        let calm = m.text;
        sys.SetTakings(1234);
        m = CECalls.Answer(sys, "brick");
        sys.Check(!Equals(m.text, calm) && StrContains(m.text, CEFormat.Eddies(1234)), "calls: and what is in the bag");
        let slot = CEPhone.SendSilently(sys, CECrewFeature.Unhappy(), 0, 0);
        m = CECalls.Answer(sys, "brick");
        sys.Check(m.slot == slot, "calls: what they have been waiting to say comes first");
        CEPhone.Answer(sys, slot, 1);
        m = CECalls.Answer(sys, "brick");
        sys.Check(m.slot == -1, "calls: until V has answered it");
    }

    // V picks up, V lets it ring, V calls.
    // One of the game's own contacts rings V, the way a quest does it. Nobody speaks.
    private func GameCall(sys: ref<CrimeEmpireSystem>) -> Bool {
        let game = sys.GetGameInstance();
        let line = CECalls.Line(game);
        if IsNameValid(this.m_game) || (CECalls.IsLive(line) && !CECalls.IsOurs(line.contactName)) { return false; }
        let journal = GameInstance.GetJournalManager(game);
        let context: JournalRequestContext;
        context.stateFilter.active = true;
        let entries: array<wref<JournalEntry>>;
        journal.GetContacts(context, entries);
        // Somebody with a first and last name, if V knows any.
        let full = false;
        for entry in entries {
            let contact = entry as JournalContact;
            if IsDefined(contact) && !full {
                let named = contact.GetLocalizedName(journal);
                full = StrContains(named, " ");
                if full || (StrLen(named) > 0 && !IsNameValid(this.m_game)) { this.m_game = StringToName(contact.GetId()); }
            }
        }
        if !IsNameValid(this.m_game) { return false; }
        this.m_gameFact = GameInstance.GetQuestsSystem(game).GetFactStr(this.GameFact(sys));
        this.m_gameLeft = 10.0;
        this.SignalGame(sys, questPhoneCallPhase.IncomingCall);
        this.Beat(sys);
        return true;
    }

    private func GameFact(sys: ref<CrimeEmpireSystem>) -> String { return CECalls.Phone(sys.GetGameInstance()).GetPhoneCallFactName(this.m_game, n"player"); }

    private func SignalGame(sys: ref<CrimeEmpireSystem>, phase: questPhoneCallPhase) -> Void {
        let request = new questTriggerCallRequest();
        request.caller = this.m_game;
        request.addressee = n"Player";
        request.callPhase = phase;
        request.callMode = questPhoneCallMode.Audio;
        request.isRejectable = true;
        request.showAvatar = true;
        request.visuals = questPhoneCallVisuals.Default;
        CECalls.Phone(sys.GetGameInstance()).QueueRequest(request);
    }

    private func RunGameCall(sys: ref<CrimeEmpireSystem>) -> Void {
        let game = sys.GetGameInstance();
        let quests = GameInstance.GetQuestsSystem(game);
        let line = CECalls.Line(game);
        let state = quests.GetFactStr(this.GameFact(sys));
        this.m_gameLeft -= CECallsConfig.Beat();
        if this.m_gameLeft > 0.0 && state != EnumInt(questPhoneTalkingState.Rejected) {
            if state == EnumInt(questPhoneTalkingState.Talking) && Equals(line.callPhase, questPhoneCallPhase.IncomingCall) && Equals(line.contactName, this.m_game) {
                this.m_gameLeft = 5.0;
                this.SignalGame(sys, questPhoneCallPhase.StartCall);
            }
            return;
        }
        if this.m_gameLeft > -1.0 && CECalls.IsLive(line) && Equals(line.contactName, this.m_game) {
            this.StopRinging(sys);
            this.SignalGame(sys, questPhoneCallPhase.EndCall);
            return;
        }
        quests.SetFactStr(this.GameFact(sys), this.m_gameFact);
        this.m_game = n"";
    }

    // The button, in the save's own empire. A call V dialled goes before it, as in a playtest.
    @if(ModuleExists("Codeware"))
    private func ButtonTest(t: ref<CrimeEmpireTest>, player: ref<PlayerPuppet>) -> Bool {
        let sys = t.Empire();
        let line = CECalls.Line(player.GetGame());
        let ours = CECalls.IsLive(line) && Equals(line.contactName, n"crimeempire_brick");
        if t.Phase() == 0 || t.Phase() == 3 {
            if t.Time() < 3.0 { return true; }
            sys.SetFact("crew_brick", 1);
            sys.SetFact("crewback_brick", 0);
            sys.GetSettings().phoneCalls = true;
            t.Say("INFO  calls: the button says: " + this.Command(sys, "test_ring"));
            t.Enter(t.Phase() + 1);
            return true;
        }
        if t.Phase() == 1 || t.Phase() == 4 {
            if !ours && t.Time() < 90.0 { return true; }
            t.Expect(ours, "calls: the button makes the phone ring after " + IntToString(RoundF(t.Time())) + " s" + (ours ? "" : ", but: " + CECalls.WhyNot(this.Now(sys)) + this.Details(sys, this.Now(sys))));
            t.Enter(t.Phase() + 1);
            return true;
        }
        if this.IsOnCall() && t.Time() < 30.0 { return true; }
        if t.Phase() == 2 {
            this.Dial(sys, "brick");
            t.Enter(6);
            return true;
        }
        if t.Phase() == 6 {
            t.Enter(3);
            return true;
        }
        t.Next();
        return true;
    }

    // A call of the game's while Brick's rings, then while V talks to Brick.
    @if(ModuleExists("Codeware"))
    private func RealTest(t: ref<CrimeEmpireTest>, player: ref<PlayerPuppet>) -> Bool {
        let sys = t.Empire();
        let game = player.GetGame();
        let line = CECalls.Line(game);
        let ours = CECalls.IsLive(line) && Equals(line.contactName, n"crimeempire_brick");
        if t.Phase() == 0 {
            if !IsDefined(this.m_hud) && t.Time() < 60.0 { return true; }
            sys.TestBlank();
            sys.GetSettings().phoneCalls = true;
            sys.GetSettings().phonePopups = true;
            sys.SetFact("crew_brick", 1);
            sys.SetFact("loyal_brick", 61);
            this.TestRing(sys);
            t.Enter(1);
            return true;
        }
        let what = t.Phase() < 4 ? "while ours rings" : "while V talks to Brick";
        if t.Phase() == 1 || t.Phase() == 4 {
            if !ours && t.Time() < 60.0 { return true; }
            if t.Time() < 1.0 { return true; }
            if t.Phase() == 4 && !this.m_talking && t.Time() < 60.0 {
                let pick = new PickupPhoneRequest();
                pick.CallInformation = line;
                CECalls.Phone(game).QueueRequest(pick);
                return true;
            }
            t.Expect(ours && (t.Phase() == 1 || this.m_talking) && this.GameCall(sys), "real call: one comes " + what);
            t.Enter(t.Phase() + 1);
            return true;
        }
        if t.Phase() == 2 || t.Phase() == 5 {
            if t.Time() < 3.0 { return true; }
            let m = CEPhone.Read(sys, this.m_testSlot);
            t.Expect(CECalls.IsLive(line) && IsNameValid(this.m_game) && Equals(line.contactName, this.m_game) && Equals(CECalls.NameOnLine(), ""), "real call: it has the line, under its own name (" + NameToString(line.contactName) + "), " + what);
            t.Expect(!this.IsOnCall() && !IsDefined(this.m_showing) && IsDefined(m) && m.unread, "real call: ours made way and is kept as a text, " + what);
            t.Expect(IsDefined(this.m_hud) && this.m_hud.CrimeEmpireCanPickUp(), "real call: V can pick it up, " + what + (Equals(line.callPhase, questPhoneCallPhase.StartCall) ? ", but somebody has (a key pressed in the game?)" : ""));
            t.ShotNow("calls-real-" + IntToString(t.Phase()));
            t.Enter(t.Phase() + 1);
            return true;
        }
        if IsNameValid(this.m_game) && t.Time() < 30.0 { return true; }
        if t.Time() < 2.0 { return true; }
        t.Expect(!CECalls.IsLive(line) && CECalls.Phone(game).IsPhoneAvailable(), "real call: the line is free afterwards, " + what);
        if t.Phase() == 3 {
            this.TestRing(sys);
            t.Enter(4);
            return true;
        }
        t.Next();
        return true;
    }

    @if(ModuleExists("Codeware"))
    public func AutoTest(t: ref<CrimeEmpireTest>, name: String, player: ref<PlayerPuppet>) -> Bool {
        if Equals(name, "calls.real.world") { return this.RealTest(t, player); }
        if Equals(name, "calls.button.world") { return this.ButtonTest(t, player); }
        if !Equals(name, "calls.ring.world") { return false; }
        let sys = t.Empire();
        let game = player.GetGame();
        let line = CECalls.Line(game);
        let ours = CECalls.IsLive(line) && Equals(line.contactName, n"crimeempire_brick");
        if t.Phase() == 0 {
            if !IsDefined(this.m_hud) && t.Time() < 60.0 { return true; }
            sys.TestBlank();
            sys.GetSettings().phoneCalls = true;
            sys.GetSettings().phonePopups = true;
            sys.GetSettings().phoneAnywhere = true;
            sys.SetFact("crew_brick", 1);
            sys.SetFact("loyal_brick", 61);
            t.Expect(IsDefined(this.m_hud), "calls: V's phone is there");
            this.TestRing(sys);
            this.m_testShown = false;
            t.Expect(this.Has(CEPhone.Read(sys, this.m_testSlot)), "calls: Brick means to call");
            t.Enter(1);
            return true;
        }
        let m = CEPhone.Read(sys, this.m_testSlot);
        if t.Phase() == 1 || t.Phase() == 4 {
            if !ours && t.Time() < 60.0 { return true; }
            t.Expect(ours && !this.m_talking, "calls: the phone rings" + (ours ? "" : ", but: " + CECalls.WhyNot(this.Now(sys))));
            t.ShotNow("calls-ringing-" + IntToString(t.Phase()));
            if t.Phase() == 1 {
                t.Expect(!IsDefined(this.m_showing), "calls: and nobody is heard before V picks up");
                let pick = new PickupPhoneRequest();
                pick.CallInformation = line;
                CECalls.Phone(game).QueueRequest(pick);
            }
            t.Enter(t.Phase() + 1);
            return true;
        }
        if t.Phase() == 2 {
            if !IsDefined(this.m_showing) && t.Time() < 10.0 { return true; }
            t.Expect(ours && this.m_talking && IsDefined(this.m_showing), "calls: V picks up and hears Brick");
            t.Expect(StrLen(CECalls.NameOnLine()) > 0 && CECalls.AvatarOnLine(t"PhoneAvatars.Avatar_Unknown") == CECalls.Avatar("brick"), "calls: with Brick's name and picture on the screen");
            t.ShotNow("calls-talking");
            t.Enter(3);
            return true;
        }
        if t.Phase() == 3 {
            // Once more when the picture has faded in.
            if this.IsOnCall() && t.Time() > 2.0 && !this.m_testShown {
                this.m_testShown = true;
                t.ShotNow("calls-picture");
                return true;
            }
            if this.IsOnCall() && t.Time() < 60.0 { return true; }
            if t.Time() < 1.0 { return true; }
            t.Expect(!this.IsOnCall() && !ours, "calls: the call ends");
            let prompt = sys.GetRows("prompt");
            t.Expect(CECalls.Phone(game).IsPhoneAvailable() && !m.unread && ArraySize(prompt) > 0, "calls: the line is free, and V can answer");
            this.TestRing(sys);
            t.Enter(4);
            return true;
        }
        if t.Phase() == 5 {
            if this.IsOnCall() && t.Time() < 30.0 { return true; }
            t.Expect(!this.IsOnCall() && !ours && IsDefined(m) && m.unread, "calls: a missed call is kept as a text" + (IsDefined(m) && !m.unread ? ", but somebody picked it up (a key pressed in the game?)" : ""));
            t.ShotNow("calls-missed");
            t.Enter(6);
            return true;
        }
        if t.Phase() == 6 {
            if t.Time() < 3.0 { return true; }
            let who = CECalls.Contact(sys, "brick", false);
            if IsDefined(this.m_hud) { this.m_hud.CallSelectedContact(who); }
            t.Expect(this.IsOnCall(), "calls: V calls Brick from the phone's list");
            t.Enter(7);
            return true;
        }
        if t.Phase() == 7 {
            if !IsDefined(this.m_showing) && t.Time() < 15.0 { return true; }
            t.Expect(this.m_talking, "calls: and Brick picks up");
            t.ShotNow("calls-outgoing");
            t.Enter(8);
            return true;
        }
        if this.IsOnCall() && t.Time() < 60.0 { return true; }
        t.Expect(!this.IsOnCall() && !ours, "calls: that one ends too");
        t.Next();
        return true;
    }

    private func TestRing(sys: ref<CrimeEmpireSystem>) -> Void {
        CEPhone.Forget(sys, CECallsFeature.Test(), -1);
        this.m_testSlot = CEPhone.Send(sys, CECallsFeature.Test(), 0, 0);
        this.m_peaceAt = 0.0;
    }
}

public class CECallsBeat extends DelayCallback {
    public let sys: wref<CrimeEmpireSystem>;
    public func Call() -> Void {
        if !IsDefined(this.sys) { return; }
        let calls = CECalls.Feature(this.sys);
        if IsDefined(calls) { calls.OnBeat(this.sys); }
    }
}

// ---- the game's phone ----------------------------------------------------------

// Looks and acts in one go, so a real call can't slip in between and be ended by ours.
@addMethod(PhoneSystem)
public func CrimeEmpireCall(request: ref<questTriggerCallRequest>) -> Bool {
    let live = CECalls.IsLive(this.m_LastCallInformation);
    let ours = live && CECalls.IsOurs(this.m_LastCallInformation.contactName);
    // Ringing needs a free line; talking and hanging up need a call of ours on it.
    if Equals(request.callPhase, questPhoneCallPhase.IncomingCall) ? live : !ours { return false; }
    this.OnTriggerCall(request);
    return true;
}

// The game's calls go first, whatever ours is doing.
@wrapMethod(PhoneSystem)
private final func OnTriggerCall(request: ref<questTriggerCallRequest>) -> Void {
    if CECalls.IsLive(this.m_LastCallInformation) && CECalls.IsOurs(this.m_LastCallInformation.contactName) && !CECalls.IsOurs(request.caller) && !CECalls.IsOurs(request.addressee) {
        let sys = CrimeEmpireSystem.GetInstance(this.GetGameInstance());
        if IsDefined(sys) { CECalls.Feature(sys).MakeWay(sys); }
    }
    wrappedMethod(request);
}

@wrapMethod(NewHudPhoneGameController)
protected cb func OnInitialize() -> Bool {
    let game = GetGameInstance();
    let sys = CrimeEmpireSystem.GetInstance(game);
    // The phone rings again for a call that was on when it was last on screen.
    if !IsDefined(sys) || !CECalls.Feature(sys).IsOnCall() { CECalls.Sweep(game); }
    let result = wrappedMethod();
    if IsDefined(sys) {
        CECalls.Feature(sys).SetHud(this);
        CECalls.Feature(sys).Prepare(sys, this.GetPlayerControlledObject());
    }
    return result;
}

// For the tests: whether the box to pick up a call is on screen.
@addMethod(NewHudPhoneGameController)
public func CrimeEmpireCanPickUp() -> Bool { return IsDefined(this.incomingCallElement.widget); }

// A real call right after ours: the screen is cleared first, or it would keep our name.
@wrapMethod(NewHudPhoneGameController)
protected cb func OnPhoneCall(value: Variant) -> Bool {
    let next = FromVariant<PhoneCallInformation>(value);
    if CECalls.IsLive(this.m_CurrentCallInformation) && CECalls.IsOurs(this.m_CurrentCallInformation.contactName) && !CECalls.IsOurs(next.contactName) {
        this.SetPhoneFunction(EHudPhoneFunction.Inactive);
    }
    return wrappedMethod(value);
}

@wrapMethod(NewHudPhoneGameController)
public final func CallSelectedContact(contactData: wref<ContactData>) -> Void {
    let id = IsDefined(contactData) ? CECalls.WhoIs(contactData.contactId) : "";
    if StrLen(id) == 0 {
        wrappedMethod(contactData);
        return;
    }
    let sys = CrimeEmpireSystem.GetInstance(GetGameInstance());
    CECalls.Feature(sys).Dial(sys, id);
}

// The Contacts list. Phone Extension Framework puts them there itself.
@wrapMethod(MessengerUtils)
public final static func GetCallableAndNonEmptyContacts(journal: ref<JournalManager>) -> array<ref<IScriptable>> {
    let list = wrappedMethod(journal);
    if CEPhoneApp.IsThere() { return list; }
    let sys = CrimeEmpireSystem.GetInstance(GetGameInstance());
    if !IsDefined(sys) || sys.IsSomebodyElse() { return list; }
    let people = CECallsConfig.People();
    for id in people {
        let c = CECalls.Contact(sys, id, false);
        if IsDefined(c) { ArrayPush(list, c); }
    }
    return list;
}

// The call screen asks the journal for the name, and ours are not in it.
@wrapMethod(IncomingCallLogicController)
public final func SetCallInfo(const contactName: script_ref<String>, contactEntry: wref<JournalContact>, journalMgr: wref<JournalManager>, isRejectable: Bool) -> Void {
    let name = CECalls.NameOnLine();
    if StrLen(name) > 0 { wrappedMethod(name, contactEntry, journalMgr, isRejectable); } else { wrappedMethod(contactName, contactEntry, journalMgr, isRejectable); }
}

@wrapMethod(HoloAudioCallLogicController)
public final func ShowIncomingContact(avatarID: TweakDBID, const contactName: script_ref<String>) -> Void {
    let name = CECalls.NameOnLine();
    if StrLen(name) > 0 { wrappedMethod(CECalls.AvatarOnLine(avatarID), name); } else { wrappedMethod(avatarID, contactName); }
}

@wrapMethod(HoloAudioCallLogicController)
public final func StartAudiocall(avatarID: TweakDBID, const contactName: script_ref<String>, showAvatar: Bool) -> Void {
    let name = CECalls.NameOnLine();
    if StrLen(name) > 0 { wrappedMethod(CECalls.AvatarOnLine(avatarID), name, true); } else { wrappedMethod(avatarID, contactName, showAvatar); }
}

@wrapMethod(HoloAudioCallLogicController)
public final func ShowEndCallContact(avatarID: TweakDBID, const contactName: script_ref<String>) -> Void {
    let name = CECalls.NameOnLine();
    if StrLen(name) > 0 { wrappedMethod(CECalls.AvatarOnLine(avatarID), name); } else { wrappedMethod(avatarID, contactName); }
}
