// Crime Empire: lieutenants' texts as threads in the phone's own Messages, with replies.
// Needs Phone Extension Framework (r457 & gh057), which is optional: without it the texts
// are where they always were, under Messages on the site, and in the choice prompt.
// See "Threads on V's phone" in docs/GUIDE.md.

module CrimeEmpire

@if(ModuleExists("PhoneExtension.System"))
import PhoneExtension.System.PhoneExtensionSystem
@if(ModuleExists("PhoneExtension.System"))
import PhoneExtension.Classes.PhoneEventsListener

public abstract class CEPhoneApp {
    @if(ModuleExists("PhoneExtension.System"))
    public static func IsThere() -> Bool { return true; }
    @if(!ModuleExists("PhoneExtension.System"))
    public static func IsThere() -> Bool { return false; }

    // A thread for everybody on the phone. Whoever asks has to keep them.
    @if(ModuleExists("PhoneExtension.System"))
    public static func Open(sys: ref<CrimeEmpireSystem>, player: ref<GameObject>) -> array<ref<IScriptable>> {
        let threads: array<ref<IScriptable>>;
        let system = PhoneExtensionSystem.GetInstance(player);
        if !IsDefined(system) { return threads; }
        let people = CECallsConfig.People();
        for id in people {
            let thread = new CEPhoneThread();
            thread.Init(sys, id);
            system.Register(thread);
            ArrayPush(threads, thread);
        }
        return threads;
    }
    @if(!ModuleExists("PhoneExtension.System"))
    public static func Open(sys: ref<CrimeEmpireSystem>, player: ref<GameObject>) -> array<ref<IScriptable>> { let none: array<ref<IScriptable>>; return none; }

    // The phone's own pop-up, which opens the thread. False when it can't be shown for this one.
    @if(ModuleExists("PhoneExtension.System"))
    public static func Notify(sys: ref<CrimeEmpireSystem>, m: ref<CEMessage>, title: String) -> Bool {
        let id = StrBeginsWith(m.sender, "crew:") ? StrAfterFirst(m.sender, ":") : "";
        let player = sys.Player();
        if m.slot < 0 || CECalls.Hash(id) == 0 || !IsDefined(player) || !CECalls.Feature(sys).HasHud() { return false; }
        let system = PhoneExtensionSystem.GetInstance(player);
        if !IsDefined(system) { return false; }
        system.NotifyNewMessageCustom(CECalls.Hash(id), title, m.text);
        return true;
    }
    @if(!ModuleExists("PhoneExtension.System"))
    public static func Notify(sys: ref<CrimeEmpireSystem>, m: ref<CEMessage>, title: String) -> Bool { return false; }
}

// One lieutenant's thread. The texts stay where they are; this only shows them, and
// passes a reply on to CEPhone.Answer() like every other page.
@if(ModuleExists("PhoneExtension.System"))
public class CEPhoneThread extends PhoneEventsListener {
    private let m_sys: wref<CrimeEmpireSystem>;
    private let m_who: String;
    private let m_window: wref<MessengerDialogViewController>;
    private let m_slot: Int32;     // the text the replies on screen are to
    private let m_stamp: Int32;

    public func Init(sys: ref<CrimeEmpireSystem>, who: String) -> Void {
        this.m_sys = sys;
        this.m_who = who;
        this.m_slot = -1;
    }

    public func GetContactHash() -> Int32 { return CECalls.Hash(this.m_who); }

    // Null leaves them out: not hired, or nothing to read.
    public func GetContactData(isText: Bool) -> ref<ContactData> {
        let sys: ref<CrimeEmpireSystem> = this.m_sys;
        if !IsDefined(sys) || sys.IsSomebodyElse() { return null; }
        let c = CECalls.Contact(sys, this.m_who, isText);
        return IsDefined(c) && isText && !c.hasMessages ? null : c;
    }

    public func ShowDialog(messengerController: wref<MessengerDialogViewController>) -> Bool {
        let sys: ref<CrimeEmpireSystem> = this.m_sys;
        if !IsDefined(sys) || !IsDefined(messengerController) { return false; }
        this.m_window = messengerController;
        messengerController.ClearRepliesCustom();
        messengerController.ClearMessagesCustom();
        let name = CEPhone.SenderName(sys, "crew:" + this.m_who);
        let open: ref<CEMessage>;
        let thread = CECalls.Thread(sys, this.m_who);
        for m in thread {
            messengerController.PushMessageCustom(m.text, MessageViewType.Received, name, false);
            if m.answered > 0 && m.answered <= ArraySize(m.replies) { messengerController.PushMessageCustom(m.replies[m.answered - 1], MessageViewType.Sent, "V", false); }
            if m.IsWaiting() { open = m; }
            CEPhone.MarkRead(sys, m);
            CEDialogue.Feature(sys).MarkHeard(m);
        }
        this.m_slot = -1;
        if !IsDefined(open) { return true; }
        // Replies are to the newest text that waits.
        this.m_slot = open.slot;
        this.m_stamp = CEPhone.Stamp(open);
        let i = 0;
        while i < ArraySize(open.replies) {
            let cost = open.costs[i];
            messengerController.PushReplyCustom(i, open.replies[i] + (cost > 0 ? " (E$" + CEFormat.Eddies(cost) + ")" : ""), false, i == 0, true);
            i += 1;
        }
        return true;
    }

    public func ActivateReply(messageID: Int32) -> Void {
        let sys: ref<CrimeEmpireSystem> = this.m_sys;
        if !IsDefined(sys) || this.m_slot < 0 { return; }
        let m = CEPhone.Read(sys, this.m_slot);
        let why = "That message has changed. Look again.";
        if IsDefined(m) && CEPhone.Stamp(m) == this.m_stamp { why = CEPhone.Answer(sys, this.m_slot, messageID); }
        if StrLen(why) > 0 { sys.Notify(why); }
        this.ShowDialog(this.m_window);
    }
}
