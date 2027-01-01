// Crime Empire: the dark-net site on V's computer, through Browser Extension.
// Address NETdir://endersite.net. SitePages.reds says what is on each page and Layout.reds
// how it fits (SiteKit); this file joins the two and hands button presses to CrimeEmpireSystem.

module CrimeEmpire.Site

import CrimeEmpire.*
import SiteKit.*

@if(ModuleExists("BrowserExtension.System"))
import BrowserExtension.DataStructures.*
@if(ModuleExists("BrowserExtension.System"))
import BrowserExtension.Classes.*
@if(ModuleExists("BrowserExtension.System"))
import BrowserExtension.System.*

@if(ModuleExists("BrowserExtension.System"))
public class CrimeEmpireSiteListener extends BrowserEventsListener {
    private let m_page: ref<CrimeEmpirePage>;

    public func Init(logic: ref<BrowserGameController>) {
        super.Init(logic);
        this.m_siteData.address = CrimeEmpirePage.Address();
        this.m_siteData.shortName = "Endersité";
        // Its own mark, drawn by tools/portraits.py logo and packed into CrimeEmpire.archive.
        this.m_siteData.iconAtlasPath = r"crimeempire\\site.inkatlas";
        this.m_siteData.iconTexturePart = n"endersite";
    }

    public func GetWebPage(address: String) -> ref<inkCompoundWidget> {
        if IsDefined(this.m_page) { this.m_page.Close(); }
        this.m_page = new CrimeEmpirePage();
        return this.m_page.Open(this.m_deviceLogicController.GetPlayerControlledObject().GetGame());
    }

    public func Page() -> ref<CrimeEmpirePage> { return this.m_page; }

    public func Uninit() {
        if IsDefined(this.m_page) { this.m_page.Close(); }
        this.m_page = null;
        super.Uninit();
    }
}

@if(!ModuleExists("BrowserExtension.System"))
public class CrimeEmpireSiteListener {
    public func Init(logic: ref<BrowserGameController>) {}
    public func Page() -> ref<CrimeEmpirePage> { return null; }
    public func Uninit() {}
}

@addField(BrowserGameController)
private let m_crimeEmpireSite: ref<CrimeEmpireSiteListener>;

@wrapMethod(BrowserGameController)
protected cb func OnInitialize() -> Bool {
    let result = wrappedMethod();
    this.m_crimeEmpireSite = new CrimeEmpireSiteListener();
    this.m_crimeEmpireSite.Init(this);
    return result;
}

@addMethod(BrowserGameController)
public func CrimeEmpirePage() -> ref<CrimeEmpirePage> { return IsDefined(this.m_crimeEmpireSite) ? this.m_crimeEmpireSite.Page() : null; }

@if(ModuleExists("Codeware"))
@wrapMethod(BrowserGameController)
protected cb func OnInitialize() -> Bool {
    let result = wrappedMethod();
    let test = GameInstance.GetScriptableSystemsContainer(GetGameInstance()).Get(n"CrimeEmpire.CrimeEmpireTest") as CrimeEmpireTest;
    if IsDefined(test) { test.AddBrowser(this); }
    return result;
}

@wrapMethod(BrowserGameController)
protected cb func OnUninitialize() -> Bool {
    let result = wrappedMethod();
    if IsDefined(this.m_crimeEmpireSite) {
        this.m_crimeEmpireSite.Uninit();
        this.m_crimeEmpireSite = null;
    }
    return result;
}

public class CrimeEmpirePage extends SiteView {
    private let m_sub: String = "ops";
    private let m_district: String = "Watson";   // picked on the pages with a district picker
    private let m_selected: String;              // racket picked on the fit-out page
    private let m_day: Int32;                    // the empire's day when the page was drawn

    public static func Address() -> String { return "NETdir://endersite.net"; }

    public func Open(game: GameInstance) -> ref<inkCompoundWidget> {
        let system = CrimeEmpireSystem.GetInstance(game);
        return this.BuildToFit(game, CESiteConfig.Width(), IsDefined(system) ? Cast<Float>(system.GetSettings().siteZoom) / 100.0 : 1.0);
    }

    // The page to show, for the tests.
    public func Show(sub: String, district: String) -> Void {
        this.m_sub = sub;
        this.m_district = district;
        this.ToTop();
        this.Refresh();
    }

    private func System() -> ref<CrimeEmpireSystem> {
        let system = CrimeEmpireSystem.GetInstance(this.m_game);
        return IsDefined(system) && system.InSession() ? system : null;
    }

    public func Header() -> ref<SiteLayout> {
        let system = this.System();
        if IsDefined(system) { return CESite.IsMember(system) ? CESite.Header(system, this.m_sub, this.m_width) : CESite.GuestHeader(system, this.m_width); }
        let lost = SiteLayout.Of(this.m_width);
        lost.Add(SiteBlock.Bare().Text("ENDERSITÉ", 72, 5, 520.0));
        return lost;
    }

    public func Body() -> ref<SiteLayout> {
        let system = this.System();
        if IsDefined(system) { this.m_day = system.GetDay(); }
        if IsDefined(system) { return CESite.IsMember(system) ? CESite.Page(system, this.m_sub, this.m_district, this.m_selected, this.m_width) : CESite.Front(system, this.m_width); }
        let lost = SiteLayout.Of(this.m_width);
        lost.Note("Connection refused.", 4);
        return lost;
    }

    public func Footer(long: Bool) -> ref<SiteLayout> {
        let system = this.System();
        return IsDefined(system) ? CESite.Footer(system, long, this.m_width) : SiteLayout.Of(this.m_width);
    }

    public func Log(text: String) -> Void {
        let system = CrimeEmpireSystem.GetInstance(this.m_game);
        if IsDefined(system) { system.Debug("site: " + text); }
    }

    public func IsSelected(action: String) -> Bool {
        return Equals(action, "sub:" + this.m_sub) || Equals(action, "tab:" + CESite.TabOf(this.m_sub)) || Equals(action, "district:" + this.m_district)
            || Equals(action, "sel:" + CESite.Picked(CrimeEmpireSystem.GetInstance(this.m_game), this.m_district, this.m_selected));
    }

    public func Pressed(action: String) -> Void {
        let system = CrimeEmpireSystem.GetInstance(this.m_game);
        if !IsDefined(system) { return; }
        // Not signed in: the front page, and nothing behind it.
        if !CESite.IsMember(system) { return; }
        // Drawn yesterday: the button would act on a job or an offer V has not seen.
        if CESite.IsOfTheDay(action) && system.GetDay() != this.m_day {
            system.Fail("A new day began while this page was open. Look again before you pick.");
            return;
        }

        if StrBeginsWith(action, "tab:") {
            let subs = CESite.Subs(StrAfterFirst(action, "tab:"));
            this.m_sub = subs[0];
            this.ToTop();
        } else if StrBeginsWith(action, "sub:") {
            this.m_sub = StrAfterFirst(action, "sub:");
            this.ToTop();
        } else if StrBeginsWith(action, "go:") {
            this.m_district = StrAfterFirst(action, "go:");
            this.m_sub = "rackets";
            this.ToTop();
        } else if StrBeginsWith(action, "f:") {
            // f:<owner>:<command>, and the command may hold colons itself.
            let rest = StrAfterFirst(action, "f:");
            system.RunCommand(StringToInt(StrBeforeFirst(rest, ":")), StrAfterFirst(rest, ":"));
        } else if Equals(action, "collect") {
            system.Collect();
        } else if Equals(action, "bribe") {
            system.Bribe();
        } else if StrBeginsWith(action, "buy:") {
            system.Buy(StrAfterFirst(action, "buy:"));
        } else if StrBeginsWith(action, "up:") {
            system.Upgrade(StrAfterFirst(action, "up:"));
        } else if StrBeginsWith(action, "hire:") {
            system.Hire(StrAfterFirst(action, "hire:"));
        } else if StrBeginsWith(action, "fire:") {
            system.Fire(StrAfterFirst(action, "fire:"));
        } else if StrBeginsWith(action, "tribute:") {
            system.Tribute(StrAfterFirst(action, "tribute:"));
        } else if StrBeginsWith(action, "accept:") {
            system.AcceptOffer(StringToInt(StrAfterFirst(action, "accept:")));
        } else if StrBeginsWith(action, "decline:") {
            system.DeclineOffer(StringToInt(StrAfterFirst(action, "decline:")));
        } else if Equals(action, "wash") {
            system.Wash();
        } else if Equals(action, "drawclean") {
            system.WithdrawClean();
        } else if StrBeginsWith(action, "official:") {
            system.BuyOfficial(StringToInt(StrAfterFirst(action, "official:")));
        } else if StrBeginsWith(action, "offdrop:") {
            system.DropOfficial(StringToInt(StrAfterFirst(action, "offdrop:")));
        } else if StrBeginsWith(action, "base:") {
            system.FoundBase(StrAfterFirst(action, "base:"));
        } else if Equals(action, "buildbase") {
            system.BuildBase();
        } else if StrBeginsWith(action, "bonus:") {
            system.PayBonus(StrAfterFirst(action, "bonus:"));
        } else if Equals(action, "dropjob") {
            system.DropMyJob();
        } else if StrBeginsWith(action, "myjob:") {
            system.TakeJobMyself(StringToInt(StrAfterFirst(action, "myjob:")));
        } else if StrBeginsWith(action, "job:") {
            system.TakeJob(StringToInt(StrAfterFirst(action, "job:")));
        } else if StrBeginsWith(action, "guard:") {
            let rest = StrAfterFirst(action, "guard:");
            system.PostGuard(StrBeforeFirst(rest, ":"), StrAfterFirst(rest, ":"));
        } else if StrBeginsWith(action, "recall:") {
            system.Recall(StrAfterFirst(action, "recall:"));
        } else if StrBeginsWith(action, "strike:") {
            system.StrikeBack(StrAfterFirst(action, "strike:"));
        } else if StrBeginsWith(action, "buyback:") {
            system.BuyBack(StrAfterFirst(action, "buyback:"));
        } else if StrBeginsWith(action, "retake:") {
            system.StartRetake(StrAfterFirst(action, "retake:"));
        } else if StrBeginsWith(action, "unretake:") {
            system.CancelRetake(StrAfterFirst(action, "unretake:"));
        } else if StrBeginsWith(action, "mark:") {
            system.MarkLocation(StrAfterFirst(action, "mark:"));
        } else if StrBeginsWith(action, "autospot:") {
            system.UseAutoSpot(StrAfterFirst(action, "autospot:"));
        } else if StrBeginsWith(action, "district:") {
            this.m_district = StrAfterFirst(action, "district:");
            this.ToTop();
        } else if StrBeginsWith(action, "back:") {
            // back:<war>:<gang>
            let backed = StrAfterFirst(action, "back:");
            system.BackGangIn(StringToInt(StrBeforeFirst(backed, ":")), StrAfterFirst(backed, ":"));
        } else if StrBeginsWith(action, "armboth:") {
            system.ArmBoth(StringToInt(StrAfterFirst(action, "armboth:")));
        } else if StrBeginsWith(action, "storm:") {
            system.StartStronghold(StrAfterFirst(action, "storm:"));
        } else if Equals(action, "unstorm") {
            system.CancelStronghold();
        } else if StrBeginsWith(action, "sel:") {
            this.m_selected = StrAfterFirst(action, "sel:");
            this.ToTop();
        } else if StrBeginsWith(action, "upg:") {
            let rest = StrAfterFirst(action, "upg:");
            system.BuyRacketUpgrade(StrBeforeFirst(rest, ":"), StringToInt(StrAfterFirst(rest, ":")));
        } else if StrBeginsWith(action, "hq:") {
            system.BuyEmpireUpgrade(StringToInt(StrAfterFirst(action, "hq:")));
        }
    }
}
