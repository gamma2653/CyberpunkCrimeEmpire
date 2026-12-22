// Crime Empire: the dark-net site on V's computer, through Browser Extension.
// Address NETdir://undercity.net, with pages for Operations, Rackets, Crew, Turf, Jobs, Inbox and Ledger.
// The page is built in code from ink widgets; buttons call CrimeEmpireSystem.

module CrimeEmpire.Site

import CrimeEmpire.*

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
        this.m_siteData.shortName = "Undercity";
        this.m_siteData.iconAtlasPath = r"base\\gameplay\\gui\\world\\internet\\templates\\atlases\\icons_atlas.inkatlas";
        this.m_siteData.iconTexturePart = n"zetatech1";
    }

    public func GetWebPage(address: String) -> ref<inkCompoundWidget> {
        this.m_page = new CrimeEmpirePage();
        return this.m_page.Build(this.m_deviceLogicController.GetPlayerControlledObject().GetGame());
    }
}

@if(!ModuleExists("BrowserExtension.System"))
public class CrimeEmpireSiteListener {
    public func Init(logic: ref<BrowserGameController>) {}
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

@wrapMethod(BrowserGameController)
protected cb func OnUninitialize() -> Bool {
    let result = wrappedMethod();
    if IsDefined(this.m_crimeEmpireSite) {
        this.m_crimeEmpireSite.Uninit();
        this.m_crimeEmpireSite = null;
    }
    return result;
}

// Rebuilds the page one frame after a click, so the clicked widget is not
// removed while its own callback is still running.
public class CrimeEmpireRefreshCallback extends DelayCallback {
    public let page: wref<CrimeEmpirePage>;

    public func Call() -> Void {
        if IsDefined(this.page) {
            this.page.Refresh();
        }
    }
}

public class CrimeEmpirePage extends IScriptable {
    private let m_game: GameInstance;
    private let m_root: ref<inkCanvas>;
    private let m_body: ref<inkVerticalPanel>;
    private let m_tab: String = "ops";

    public static func Address() -> String { return "NETdir://undercity.net"; }

    // ---- style -----------------------------------------------------------

    private static func Font() -> String { return "base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily"; }
    private static func Cyan() -> HDRColor { return new HDRColor(0.3686, 0.9647, 1.1888, 1.0); }
    private static func Red() -> HDRColor { return new HDRColor(1.1761, 0.3809, 0.3476, 1.0); }
    private static func Yellow() -> HDRColor { return new HDRColor(1.1192, 0.8441, 0.2565, 1.0); }
    private static func Green() -> HDRColor { return new HDRColor(0.4, 1.1, 0.6, 1.0); }
    private static func Grey() -> HDRColor { return new HDRColor(0.45, 0.45, 0.5, 1.0); }
    private static func Dark() -> HDRColor { return new HDRColor(0.02, 0.03, 0.05, 1.0); }

    // ---- building --------------------------------------------------------

    public func Build(game: GameInstance) -> ref<inkCompoundWidget> {
        this.m_game = game;

        this.m_root = new inkCanvas();
        this.m_root.SetName(n"CrimeEmpireRoot");
        this.m_root.SetAnchor(inkEAnchor.Fill);

        let background = new inkRectangle();
        background.SetAnchor(inkEAnchor.Fill);
        background.SetSize(new Vector2(4000.0, 3000.0));
        background.SetTintColor(CrimeEmpirePage.Dark());
        background.SetOpacity(1.0);
        background.Reparent(this.m_root);

        this.m_body = new inkVerticalPanel();
        this.m_body.SetName(n"body");
        this.m_body.SetAnchor(inkEAnchor.TopLeft);
        this.m_body.SetMargin(new inkMargin(80.0, 60.0, 80.0, 40.0));
        // The browser shrinks site content; scale it back up to fill the page.
        this.m_body.SetScale(new Vector2(1.6, 1.6));
        this.m_body.Reparent(this.m_root);

        this.Refresh();
        return this.m_root;
    }

    public func Refresh() -> Void {
        if !IsDefined(this.m_body) { return; }
        this.m_body.RemoveAllChildren();

        let system = CrimeEmpireSystem.GetInstance(this.m_game);
        if !IsDefined(system) || !system.InSession() {
            this.AddText(this.m_body, "UNDERCITY", 90, CrimeEmpirePage.Red());
            this.AddText(this.m_body, "Connection refused.", 44, CrimeEmpirePage.Grey());
            return;
        }

        this.AddHeader(system);
        if Equals(this.m_tab, "rackets") {
            this.AddRackets(system);
        } else if Equals(this.m_tab, "crew") {
            this.AddCrew(system);
        } else if Equals(this.m_tab, "turf") {
            this.AddTurf(system);
        } else if Equals(this.m_tab, "jobs") {
            this.AddJobs(system);
        } else if Equals(this.m_tab, "inbox") {
            this.AddInbox(system);
        } else if Equals(this.m_tab, "ledger") {
            this.AddLedger(system);
        } else {
            this.AddOperations(system);
        }
        this.AddFooter(system);
    }

    private func AddHeader(system: ref<CrimeEmpireSystem>) -> Void {
        this.AddText(this.m_body, "UNDERCITY", 90, CrimeEmpirePage.Red());
        this.AddText(this.m_body, "No names. No logs. Eddies only.", 36, CrimeEmpirePage.Grey());

        let nav = new inkHorizontalPanel();
        nav.SetMargin(new inkMargin(0.0, 20.0, 0.0, 20.0));
        nav.Reparent(this.m_body);
        this.AddButton(nav, "OPERATIONS", n"tab:ops", true, Equals(this.m_tab, "ops"), 300.0);
        this.AddButton(nav, "RACKETS", n"tab:rackets", true, Equals(this.m_tab, "rackets"), 260.0);
        this.AddButton(nav, "CREW", n"tab:crew", true, Equals(this.m_tab, "crew"), 200.0);
        this.AddButton(nav, "TURF", n"tab:turf", true, Equals(this.m_tab, "turf"), 200.0);
        this.AddButton(nav, "JOBS", n"tab:jobs", true, Equals(this.m_tab, "jobs"), 200.0);
        let offers = system.GetOfferCount();
        this.AddButton(nav, offers > 0 ? "INBOX (" + IntToString(offers) + ")" : "INBOX", n"tab:inbox", true, Equals(this.m_tab, "inbox"), 260.0);
        this.AddButton(nav, "LEDGER", n"tab:ledger", true, Equals(this.m_tab, "ledger"), 240.0);

        let stats = "Eddies E$" + CEFormat.Eddies(system.GetMoney())
            + "      Street Cred " + IntToString(system.GetStreetCred())
            + "      Rank: " + system.GetRankName();
        this.AddText(this.m_body, stats, 40, CrimeEmpirePage.Cyan());
    }

    private func AddOperations(system: ref<CrimeEmpireSystem>) -> Void {
        let takings = system.GetTakings();
        let heat = system.GetHeat();

        this.AddText(this.m_body, "Income E$" + CEFormat.Eddies(system.GetPerDay()) + " per day      Crew wages E$" + CEFormat.Eddies(system.GetWages()) + " per day      Uncollected E$" + CEFormat.Eddies(takings), 44, CrimeEmpirePage.Cyan());
        this.AddHeatBar(heat, system.GetHeatMax());
        if heat >= system.GetRaidThreshold() {
            this.AddText(this.m_body, "NCPD is watching. Raids possible every day.", 40, CrimeEmpirePage.Red());
        }

        this.AddButton(this.m_body, "Collect takings  (E$" + CEFormat.Eddies(takings) + ")", n"collect", takings > 0, false, 900.0);
        this.AddButton(this.m_body, "Pay off NCPD, heat -" + IntToString(system.GetBribeHeatDrop()) + "  (E$" + CEFormat.Eddies(system.GetBribeCost()) + ")", n"bribe", heat > 0, false, 900.0);
    }

    private func AddRackets(system: ref<CrimeEmpireSystem>) -> Void {
        for b in system.GetBusinesses() {
            let level = system.GetLevel(b.id);
            let row = new inkHorizontalPanel();
            row.SetMargin(new inkMargin(0.0, 6.0, 0.0, 6.0));
            row.Reparent(this.m_body);

            let closed = system.ClosedDays(b.id);
            let color = level > 0 ? (closed > 0 ? CrimeEmpirePage.Red() : CrimeEmpirePage.Green()) : CrimeEmpirePage.Cyan();
            let gang = system.FindGang(b.gang);
            let label = b.name + "  [" + b.district + (IsDefined(gang) ? ", " + gang.name : "") + "]";
            if level > 0 {
                label += "  level " + IntToString(level);
            }
            if closed > 0 {
                label += "  CLOSED " + CEFormat.Days(closed);
            }
            let boost = system.BoostDays(b.id);
            if level > 0 && boost > 0 {
                label += "  +50% for " + CEFormat.Days(boost);
            }
            this.AddSizedText(row, label, 40, color, 820.0);
            this.AddSizedText(row, "E$" + CEFormat.Eddies(system.IncomeFor(b, Max(level, 1))) + "/day", 40, color, 300.0);

            if level > 0 {
                let upgrade = system.UpgradeCost(b, level);
                if upgrade >= 0 {
                    this.AddButton(row, "Expand  (E$" + CEFormat.Eddies(upgrade) + ")", StringToName("up:" + b.id), true, false, 520.0);
                } else {
                    this.AddSizedText(row, "Fully expanded", 40, CrimeEmpirePage.Grey(), 520.0);
                }
            } else {
                if !system.MeetsCred(b.cred) {
                    this.AddSizedText(row, "Needs Street Cred " + IntToString(b.cred), 40, CrimeEmpirePage.Grey(), 520.0);
                } else {
                    this.AddButton(row, "Take over  (E$" + CEFormat.Eddies(system.PriceOf(b)) + ")", StringToName("buy:" + b.id), true, false, 520.0);
                }
            }
        }
    }

    private func AddCrew(system: ref<CrimeEmpireSystem>) -> Void {
        this.AddText(this.m_body, "Wages come out of the takings each day, then out of your pocket. Unpaid crew walk.", 34, CrimeEmpirePage.Grey());
        for c in system.GetCrew() {
            let hired = system.IsHired(c.id);
            let row = new inkHorizontalPanel();
            row.SetMargin(new inkMargin(0.0, 6.0, 0.0, 0.0));
            row.Reparent(this.m_body);

            let color = hired ? CrimeEmpirePage.Green() : CrimeEmpirePage.Cyan();
            this.AddSizedText(row, c.name + "  (" + c.role + ")", 40, color, 820.0);
            this.AddSizedText(row, "E$" + CEFormat.Eddies(system.WageOf(c)) + "/day", 40, color, 300.0);

            if hired {
                let away = system.CrewDaysLeft(c.id);
                if away > 0 {
                    let why = system.IsInjured(c.id) ? "Laid up, " : "On a job, ";
                    this.AddSizedText(row, why + CEFormat.Days(away), 40, CrimeEmpirePage.Yellow(), 520.0);
                } else {
                    this.AddButton(row, "Let go", StringToName("fire:" + c.id), true, false, 520.0);
                }
            } else if !system.MeetsCred(c.cred) {
                this.AddSizedText(row, "Needs Street Cred " + IntToString(c.cred), 40, CrimeEmpirePage.Grey(), 520.0);
            } else {
                this.AddButton(row, "Hire  (E$" + CEFormat.Eddies(system.HireCost(c)) + ")", StringToName("hire:" + c.id), true, false, 520.0);
            }
            this.AddText(this.m_body, "      " + c.perk + "   (job skill +" + IntToString(c.skill) + ")", 32, CrimeEmpirePage.Grey());
        }
    }

    private func AddTurf(system: ref<CrimeEmpireSystem>) -> Void {
        this.AddText(this.m_body, "Gangs lean on rackets in their turf. Past " + IntToString(system.GetGangHitThreshold()) + " pressure they start hitting them.", 34, CrimeEmpirePage.Grey());
        for g in system.GetGangs() {
            let pressure = system.GetPressure(g.id);
            let turf = system.GetTurfCount(g.id);
            let row = new inkHorizontalPanel();
            row.SetMargin(new inkMargin(0.0, 6.0, 0.0, 6.0));
            row.Reparent(this.m_body);

            let color = pressure >= system.GetGangHitThreshold() ? CrimeEmpirePage.Red() : (pressure > 0 ? CrimeEmpirePage.Yellow() : CrimeEmpirePage.Cyan());
            let rackets = turf == 1 ? "1 racket" : IntToString(turf) + " rackets";
            this.AddSizedText(row, g.name + "  (" + rackets + " on their turf)", 40, color, 820.0);
            this.AddSizedText(row, "Pressure " + IntToString(pressure) + "/" + IntToString(system.GetPressureMax()), 40, color, 300.0);
            if pressure > 0 {
                this.AddButton(row, "Pay tribute -" + IntToString(system.GetTributeDrop()) + "  (E$" + CEFormat.Eddies(system.GetTributeCost(g.id)) + ")", StringToName("tribute:" + g.id), true, false, 620.0);
            }
        }
    }

    private func AddJobs(system: ref<CrimeEmpireSystem>) -> Void {
        let crew = system.BestFreeCrew();
        let hint = IsDefined(crew) ? "Next free crew: " + crew.name : "No free crew. Hire someone, or wait for them to come back.";
        this.AddText(this.m_body, "New jobs every day. " + hint, 34, CrimeEmpirePage.Grey());
        for job in system.GetJobs() {
            let row = new inkHorizontalPanel();
            row.SetMargin(new inkMargin(0.0, 6.0, 0.0, 0.0));
            row.Reparent(this.m_body);

            let taken = system.IsJobTaken(job.slot);
            let color = taken ? CrimeEmpirePage.Grey() : CrimeEmpirePage.Cyan();
            this.AddSizedText(row, job.title, 40, color, 820.0);
            this.AddSizedText(row, job.payout > 0 ? "E$" + CEFormat.Eddies(job.payout) : "No pay", 40, color, 300.0);
            if taken {
                this.AddSizedText(row, "Taken", 40, CrimeEmpirePage.Grey(), 520.0);
            } else if IsDefined(crew) {
                let label = "Send " + crew.name + "  (" + IntToString(system.SuccessChance(job, crew)) + "%)";
                this.AddButton(row, label, StringToName("job:" + IntToString(job.slot)), true, false, 720.0);
            } else {
                this.AddButton(row, "No free crew", n"job:none", false, false, 520.0);
            }
            let effect = job.heat < 0 ? "heat " + IntToString(job.heat) : "heat +" + IntToString(job.heat);
            if StrLen(job.gang) > 0 {
                effect += ", gang pressure -30";
            }
            this.AddText(this.m_body, "      " + CEFormat.Days(job.days) + ", " + effect + ". A botched job adds heat and puts the crew member out for 2 days.", 32, CrimeEmpirePage.Grey());
        }
    }

    private func AddInbox(system: ref<CrimeEmpireSystem>) -> Void {
        let offers = system.GetOffers();
        if ArraySize(offers) == 0 {
            this.AddText(this.m_body, "Nothing new. Offers arrive as the days go by and expire after a few days.", 36, CrimeEmpirePage.Grey());
            return;
        }
        for o in offers {
            this.AddText(this.m_body, o.title, 44, CrimeEmpirePage.Yellow());
            this.AddText(this.m_body, "From: " + o.from, 32, CrimeEmpirePage.Grey());
            this.AddText(this.m_body, o.body, 36, CrimeEmpirePage.Cyan());
            let row = new inkHorizontalPanel();
            row.SetMargin(new inkMargin(0.0, 4.0, 0.0, 18.0));
            row.Reparent(this.m_body);
            let label = o.cost > 0 ? o.accept + "  (E$" + CEFormat.Eddies(o.cost) + ")" : o.accept;
            this.AddButton(row, label, StringToName("accept:" + IntToString(o.slot)), true, false, 820.0);
            this.AddButton(row, o.decline, StringToName("decline:" + IntToString(o.slot)), true, false, 360.0);
        }
    }

    private func AddLedger(system: ref<CrimeEmpireSystem>) -> Void {
        let next = system.GetNextRankAt();
        let earned = system.GetStat("earned");
        this.AddText(this.m_body, "Rank: " + system.GetRankName(), 48, CrimeEmpirePage.Yellow());
        if next >= 0 {
            this.AddText(this.m_body, "Next rank at E$" + CEFormat.Eddies(next) + " earned (E$" + CEFormat.Eddies(next - earned) + " to go). Ranks 3 and 5 add a job to the board.", 34, CrimeEmpirePage.Grey());
        } else {
            this.AddText(this.m_body, "Night City has no higher rank.", 34, CrimeEmpirePage.Grey());
        }
        this.AddText(this.m_body, "Day " + IntToString(system.GetDay()) + " of the empire", 40, CrimeEmpirePage.Cyan());
        this.AddText(this.m_body, "Earned, all time: E$" + CEFormat.Eddies(earned), 40, CrimeEmpirePage.Cyan());
        this.AddText(this.m_body, "Jobs pulled off: " + IntToString(system.GetStat("jobsok")) + "      botched: " + IntToString(system.GetStat("jobsbad")), 40, CrimeEmpirePage.Cyan());
        this.AddText(this.m_body, "NCPD raids: " + IntToString(system.GetRaids()) + "      gang hits: " + IntToString(system.GetStat("hits")), 40, CrimeEmpirePage.Cyan());
        this.AddText(this.m_body, "Paid to NCPD: E$" + CEFormat.Eddies(system.GetStat("bribes")) + "      to gangs: E$" + CEFormat.Eddies(system.GetStat("tribute")), 40, CrimeEmpirePage.Cyan());
    }

    private func AddFooter(system: ref<CrimeEmpireSystem>) -> Void {
        let last = system.GetLastMessage();
        if StrLen(last) > 0 {
            this.AddText(this.m_body, last, 40, CrimeEmpirePage.Yellow());
        }
        for line in system.GetLog() {
            if !Equals(line, last) {
                this.AddText(this.m_body, line, 32, CrimeEmpirePage.Grey());
            }
        }
    }

    private func AddHeatBar(heat: Int32, maxHeat: Int32) -> Void {
        let width = 900.0;
        let bar = new inkCanvas();
        bar.SetSize(new Vector2(width, 44.0));
        bar.SetMargin(new inkMargin(0.0, 12.0, 0.0, 12.0));
        bar.Reparent(this.m_body);

        let track = new inkRectangle();
        track.SetAnchor(inkEAnchor.Fill);
        track.SetTintColor(CrimeEmpirePage.Grey());
        track.SetOpacity(0.25);
        track.Reparent(bar);

        let fraction = ClampF(Cast<Float>(heat) / Cast<Float>(Max(maxHeat, 1)), 0.0, 1.0);
        let fill = new inkRectangle();
        fill.SetAnchor(inkEAnchor.LeftFillVerticaly);
        fill.SetSize(new Vector2(width * fraction, 44.0));
        fill.SetTintColor(CrimeEmpirePage.Red());
        fill.SetOpacity(0.8);
        fill.Reparent(bar);

        let label = new inkText();
        label.SetText("HEAT " + IntToString(heat) + " / " + IntToString(maxHeat));
        label.SetFontFamily(CrimeEmpirePage.Font());
        label.SetFontStyle(n"Medium");
        label.SetFontSize(32);
        label.SetTintColor(CrimeEmpirePage.Cyan());
        label.SetAnchor(inkEAnchor.CenterLeft);
        label.SetAnchorPoint(new Vector2(0.0, 0.5));
        label.SetMargin(new inkMargin(16.0, 0.0, 0.0, 0.0));
        label.Reparent(bar);
    }

    private func AddText(parent: ref<inkCompoundWidget>, text: String, size: Int32, color: HDRColor) -> ref<inkText> {
        let t = new inkText();
        t.SetText(text);
        t.SetFontFamily(CrimeEmpirePage.Font());
        t.SetFontStyle(n"Medium");
        t.SetFontSize(size);
        t.SetTintColor(color);
        t.SetMargin(new inkMargin(0.0, 4.0, 0.0, 4.0));
        t.Reparent(parent);
        return t;
    }

    private func AddSizedText(parent: ref<inkCompoundWidget>, text: String, size: Int32, color: HDRColor, width: Float) -> ref<inkText> {
        let t = this.AddText(parent, text, size, color);
        t.SetSize(new Vector2(width, Cast<Float>(size) + 16.0));
        t.SetVerticalAlignment(textVerticalAlignment.Center);
        return t;
    }

    private func AddButton(parent: ref<inkCompoundWidget>, label: String, action: CName, enabled: Bool, selected: Bool, width: Float) -> ref<inkCanvas> {
        let button = new inkCanvas();
        button.SetName(action);
        button.SetSize(new Vector2(width, 64.0));
        button.SetMargin(new inkMargin(0.0, 6.0, 16.0, 6.0));
        button.Reparent(parent);

        let frame = new inkRectangle();
        frame.SetName(n"bg");
        frame.SetAnchor(inkEAnchor.Fill);
        frame.SetTintColor(enabled ? CrimeEmpirePage.Cyan() : CrimeEmpirePage.Grey());
        frame.SetOpacity(selected ? 0.45 : 0.15);
        frame.Reparent(button);

        let text = new inkText();
        text.SetText(label);
        text.SetFontFamily(CrimeEmpirePage.Font());
        text.SetFontStyle(n"Semi-Bold");
        text.SetFontSize(38);
        text.SetTintColor(enabled ? CrimeEmpirePage.Cyan() : CrimeEmpirePage.Grey());
        text.SetAnchor(inkEAnchor.CenterLeft);
        text.SetAnchorPoint(new Vector2(0.0, 0.5));
        text.SetMargin(new inkMargin(20.0, 0.0, 0.0, 0.0));
        text.Reparent(button);

        if enabled {
            button.SetInteractive(true);
            button.RegisterToCallback(n"OnRelease", this, n"OnButtonRelease");
            button.RegisterToCallback(n"OnHoverOver", this, n"OnButtonHoverOver");
            button.RegisterToCallback(n"OnHoverOut", this, n"OnButtonHoverOut");
        }
        return button;
    }

    // ---- input -----------------------------------------------------------

    protected cb func OnButtonHoverOver(e: ref<inkPointerEvent>) -> Bool {
        let button = e.GetCurrentTarget() as inkCompoundWidget;
        if IsDefined(button) {
            let frame = button.GetWidget(n"bg");
            if IsDefined(frame) { frame.SetOpacity(0.6); }
        }
        return false;
    }

    protected cb func OnButtonHoverOut(e: ref<inkPointerEvent>) -> Bool {
        let button = e.GetCurrentTarget() as inkCompoundWidget;
        if IsDefined(button) {
            let frame = button.GetWidget(n"bg");
            let selected = Equals(NameToString(button.GetName()), "tab:" + this.m_tab);
            if IsDefined(frame) { frame.SetOpacity(selected ? 0.45 : 0.15); }
        }
        return false;
    }

    protected cb func OnButtonRelease(e: ref<inkPointerEvent>) -> Bool {
        if !e.IsAction(n"click") { return false; }
        let button = e.GetCurrentTarget();
        if !IsDefined(button) { return false; }

        let action = NameToString(button.GetName());
        let system = CrimeEmpireSystem.GetInstance(this.m_game);
        if !IsDefined(system) { return false; }

        if StrBeginsWith(action, "tab:") {
            this.m_tab = StrAfterFirst(action, "tab:");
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
        } else if StrBeginsWith(action, "job:") {
            system.TakeJob(StringToInt(StrAfterFirst(action, "job:")));
        }

        let refresh = new CrimeEmpireRefreshCallback();
        refresh.page = this;
        GameInstance.GetDelaySystem(this.m_game).DelayCallback(refresh, 0.05, false);
        return true;
    }
}
