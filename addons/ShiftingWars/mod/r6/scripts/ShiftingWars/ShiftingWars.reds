// Shifting Wars: an add-on for CyberBane (Underworld Overhaul) that lets other mods say
// which gangs are at war right now.
//
// CyberBane's gangs hate each other by a fixed list (each faction's rivalFactions). Who pays
// a bounty, whose people clash on a contested street and whom V pleases by hurting a gang
// all follow that list. This adds to it while a war lasts, and takes back only what it added:
// the rivalries CyberBane came with are never touched.
//
//   ShiftingWarsAPI.Declare(a, b)   a and b are at war from now on; false when nothing changed
//   ShiftingWarsAPI.End(a, b)       that war is over; a rivalry of CyberBane's own stays
//   ShiftingWarsAPI.EndAll()        every war declared here is over
//   ShiftingWarsAPI.IsDeclared(a, b)
//   ShiftingWarsAPI.AreRivals(a, b) by CyberBane's list as it stands, either way round
//
// a and b are CyberBane's faction ids (n"TygerClaws", n"Valentinos"). Import ShiftingWars.* and
// guard the import and each call with @if(ModuleExists("ShiftingWars")).
//
// UNSUPPORTED BY CYBERBANE. Its add-on API (level 6 to 9) has no call for this, so the list is
// written directly, through public fields that are not part of that API. An update of
// CyberBane can break it without a word. Nothing is saved: a mod that declares wars declares
// them again each session, and until it does the rivalries are CyberBane's own. Without
// CyberBane this compiles to calls that do nothing. Needs Codeware, as CyberBane does.

module ShiftingWars

public abstract class ShiftingWarsAPI {
    public static func Version() -> Int32 { return 1; }

    @if(ModuleExists("Cyberbane.Api6"))
    public static func IsReady() -> Bool { return IsDefined(ShiftingWarsBook.Get()) && IsDefined(CyberbaneContent.Get()); }
    @if(!ModuleExists("Cyberbane.Api6"))
    public static func IsReady() -> Bool { return false; }

    @if(ModuleExists("Cyberbane.Api6"))
    public static func AreRivals(a: CName, b: CName) -> Bool {
        return ShiftingWarsAPI.Hates(a, b) || ShiftingWarsAPI.Hates(b, a);
    }
    @if(!ModuleExists("Cyberbane.Api6"))
    public static func AreRivals(a: CName, b: CName) -> Bool { return false; }

    @if(ModuleExists("Cyberbane.Api6"))
    public static func IsDeclared(a: CName, b: CName) -> Bool {
        let book = ShiftingWarsBook.Get();
        return IsDefined(book) && book.Find(a, b) >= 0;
    }
    @if(!ModuleExists("Cyberbane.Api6"))
    public static func IsDeclared(a: CName, b: CName) -> Bool { return false; }

    @if(ModuleExists("Cyberbane.Api6"))
    public static func Declare(a: CName, b: CName) -> Bool {
        let book = ShiftingWarsBook.Get();
        let content = CyberbaneContent.Get();
        if !IsDefined(book) || !IsDefined(content) || Equals(a, b) || book.Find(a, b) >= 0 { return false; }
        let first = content.GetFaction(a);
        let second = content.GetFaction(b);
        if !IsDefined(first) || !IsDefined(second) { return false; }
        // Only what was not there is ours to take back.
        let addedFirst = !ArrayContains(first.rivalFactions, b);
        let addedSecond = !ArrayContains(second.rivalFactions, a);
        if addedFirst { ArrayPush(first.rivalFactions, b); }
        if addedSecond { ArrayPush(second.rivalFactions, a); }
        book.Add(a, b, addedFirst, addedSecond);
        return true;
    }
    @if(!ModuleExists("Cyberbane.Api6"))
    public static func Declare(a: CName, b: CName) -> Bool { return false; }

    @if(ModuleExists("Cyberbane.Api6"))
    public static func End(a: CName, b: CName) -> Bool {
        let book = ShiftingWarsBook.Get();
        let index = IsDefined(book) ? book.Find(a, b) : -1;
        if index < 0 { return false; }
        ShiftingWarsAPI.TakeBack(book, index);
        return true;
    }
    @if(!ModuleExists("Cyberbane.Api6"))
    public static func End(a: CName, b: CName) -> Bool { return false; }

    @if(ModuleExists("Cyberbane.Api6"))
    public static func EndAll() -> Void {
        let book = ShiftingWarsBook.Get();
        if !IsDefined(book) { return; }
        while book.Count() > 0 { ShiftingWarsAPI.TakeBack(book, book.Count() - 1); }
    }
    @if(!ModuleExists("Cyberbane.Api6"))
    public static func EndAll() -> Void {}

    @if(ModuleExists("Cyberbane.Api6"))
    private static func Hates(a: CName, b: CName) -> Bool {
        let content = CyberbaneContent.Get();
        let faction = IsDefined(content) ? content.GetFaction(a) : null;
        return IsDefined(faction) && ArrayContains(faction.rivalFactions, b);
    }

    @if(ModuleExists("Cyberbane.Api6"))
    private static func TakeBack(book: ref<ShiftingWarsBook>, index: Int32) -> Void {
        let content = CyberbaneContent.Get();
        if IsDefined(content) {
            let first = content.GetFaction(book.A(index));
            let second = content.GetFaction(book.B(index));
            if book.AddedFirst(index) && IsDefined(first) { ArrayRemove(first.rivalFactions, book.B(index)); }
            if book.AddedSecond(index) && IsDefined(second) { ArrayRemove(second.rivalFactions, book.A(index)); }
        }
        book.Erase(index);
    }
}

// The wars declared, and what each added to CyberBane's lists. A service, as CyberBane's own
// content is: both live as long as the game runs, through every load, so what was added is
// always known and can always be taken back.
@if(ModuleExists("Cyberbane.Api6"))
public class ShiftingWarsBook extends ScriptableService {
    private let m_a: array<CName>;
    private let m_b: array<CName>;
    private let m_addedFirst: array<Bool>;
    private let m_addedSecond: array<Bool>;

    public static func Get() -> ref<ShiftingWarsBook> {
        // Null during world transitions, as CyberBane found.
        let container = GameInstance.GetScriptableServiceContainer();
        return IsDefined(container) ? container.GetService(n"ShiftingWars.ShiftingWarsBook") as ShiftingWarsBook : null;
    }

    public func Count() -> Int32 { return ArraySize(this.m_a); }
    public func A(index: Int32) -> CName { return this.m_a[index]; }
    public func B(index: Int32) -> CName { return this.m_b[index]; }
    public func AddedFirst(index: Int32) -> Bool { return this.m_addedFirst[index]; }
    public func AddedSecond(index: Int32) -> Bool { return this.m_addedSecond[index]; }

    // Either way round, as the same war. -1 when it was not declared.
    public func Find(a: CName, b: CName) -> Int32 {
        let i = 0;
        while i < ArraySize(this.m_a) {
            if Equals(this.m_a[i], a) && Equals(this.m_b[i], b) || Equals(this.m_a[i], b) && Equals(this.m_b[i], a) { return i; }
            i += 1;
        }
        return -1;
    }

    public func Add(a: CName, b: CName, addedFirst: Bool, addedSecond: Bool) -> Void {
        ArrayPush(this.m_a, a);
        ArrayPush(this.m_b, b);
        ArrayPush(this.m_addedFirst, addedFirst);
        ArrayPush(this.m_addedSecond, addedSecond);
    }

    public func Erase(index: Int32) -> Void {
        ArrayErase(this.m_a, index);
        ArrayErase(this.m_b, index);
        ArrayErase(this.m_addedFirst, index);
        ArrayErase(this.m_addedSecond, index);
    }
}
