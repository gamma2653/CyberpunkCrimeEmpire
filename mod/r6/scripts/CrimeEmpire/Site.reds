// Crime Empire: the dark-net site on V's computer, through Browser Extension.
// Address NETdir://endersite.net, with pages for Operations, Rackets, Upgrades, Crew, Turf, Jobs, Inbox and Ledger.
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
        this.m_siteData.shortName = "Endersité";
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
    private let m_selected: String;   // racket picked on the Upgrades page

    public static func Address() -> String { return "NETdir://endersite.net"; }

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
        this.m_body.SetMargin(new inkMargin(60.0, 40.0, 40.0, 40.0));
        // The browser shrinks site content; scale it back up to fill the page.
        // Scale from the top-left corner: scaling about the centre pushed the
        // page off the left edge on smaller screens.
        let scale = 1.6;
        let system = CrimeEmpireSystem.GetInstance(game);
        if IsDefined(system) {
            scale = Cast<Float>(system.GetSettings().siteScale) / 100.0;
        }
        this.m_body.SetRenderTransformPivot(new Vector2(0.0, 0.0));
        this.m_body.SetScale(new Vector2(scale, scale));
        this.m_body.Reparent(this.m_root);

        this.Refresh();
        return this.m_root;
    }

    public func Refresh() -> Void {
        if !IsDefined(this.m_body) { return; }
        this.m_body.RemoveAllChildren();

        let system = CrimeEmpireSystem.GetInstance(this.m_game);
        if !IsDefined(system) || !system.InSession() {
            this.AddText(this.m_body, "ENDERSITÉ", 90, CrimeEmpirePage.Red());
            this.AddText(this.m_body, "Connection refused.", 44, CrimeEmpirePage.Grey());
            return;
        }

        this.AddHeader(system);
        if Equals(this.m_tab, "rackets") {
            this.AddRackets(system);
        } else if Equals(this.m_tab, "upgrades") {
            this.AddUpgrades(system);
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
        this.AddText(this.m_body, "ENDERSITÉ", 90, CrimeEmpirePage.Red());
        this.AddText(this.m_body, "No names. No logs. Eddies only.", 36, CrimeEmpirePage.Grey());

        let nav = new inkHorizontalPanel();
        nav.SetMargin(new inkMargin(0.0, 20.0, 0.0, 20.0));
        nav.Reparent(this.m_body);
        this.AddTab(nav, "OPERATIONS", "ops");
        this.AddTab(nav, "RACKETS", "rackets");
        this.AddTab(nav, "UPGRADES", "upgrades");
        this.AddTab(nav, "CREW", "crew");
        this.AddTab(nav, "TURF", "turf");
        this.AddTab(nav, "JOBS", "jobs");
        let offers = system.GetOfferCount();
        this.AddTab(nav, offers > 0 ? "INBOX (" + IntToString(offers) + ")" : "INBOX", "inbox");
        this.AddTab(nav, "LEDGER", "ledger");

        // Anything that needs V now goes at the top of every page.
        for b in system.GetBusinesses() {
            let g = system.FindGang(b.gang);
            if system.IsUnderSiege(b.id) && system.IsOwned(b.id) {
                let where = system.HasLocation(b.id) ? " It's marked on your map." : " (No location marked: your guards are on their own.)";
                this.AddText(this.m_body, "UNDER ATTACK: the " + g.name + " are storming the " + b.name + ". Get there today." + where, 40, CrimeEmpirePage.Red());
            } else if system.IsThreatened(b.id) && system.IsOwned(b.id) {
                this.AddText(this.m_body, "The " + g.name + " want the " + b.name + ". They attack in " + CEFormat.Days(system.ThreatDays(b.id)) + ".", 38, CrimeEmpirePage.Yellow());
            }
        }

        let stats = "Eddies E$" + CEFormat.Eddies(system.GetMoney())
            + "      Street Cred " + IntToString(system.GetStreetCred())
            + "      Rank: " + system.GetRankName();
        this.AddText(this.m_body, stats, 40, CrimeEmpirePage.Cyan());
    }

    private func AddOperations(system: ref<CrimeEmpireSystem>) -> Void {
        let takings = system.GetTakings();
        let heat = system.GetHeat();

        this.AddText(this.m_body, "Income E$" + CEFormat.Eddies(system.GetPerDay()) + " per day      Crew wages E$" + CEFormat.Eddies(system.GetWages()) + " per day      Uncollected E$" + CEFormat.Eddies(takings), 44, CrimeEmpirePage.Cyan());
        let upkeep = system.GetUpkeep();
        if upkeep > 0 {
            this.AddText(this.m_body, "Guns and turrets E$" + CEFormat.Eddies(upkeep) + " per day", 36, CrimeEmpirePage.Grey());
        }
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
            let held = system.IsHeld(b.id);
            let owned = system.IsOwned(b.id);
            let color = held || closed > 0 || system.IsUnderSiege(b.id) ? CrimeEmpirePage.Red() : (owned ? CrimeEmpirePage.Green() : CrimeEmpirePage.Cyan());
            let gang = system.FindGang(b.gang);
            let label = b.name + "  [" + b.district + (IsDefined(gang) ? ", " + gang.name : "") + "]";
            if level > 0 {
                label += "  level " + IntToString(level);
            }
            if held {
                label += "  HELD BY THE " + StrUpper(gang.name);
                if system.GetWear(b.id) > 0 {
                    label += " (" + IntToString(system.GetWear(b.id)) + "/" + IntToString(system.WearTarget(b.id)) + " WORN DOWN)";
                }
            } else if closed > 0 {
                label += "  CLOSED " + CEFormat.Days(closed);
            }
            let boost = system.BoostDays(b.id);
            if owned && boost > 0 {
                label += "  +50% for " + CEFormat.Days(boost);
            }
            this.AddSizedText(row, label, 40, color, 1000.0);
            this.AddSizedText(row, "E$" + CEFormat.Eddies(owned ? system.DayIncome(b) : system.IncomeFor(b, Max(level, 1))) + "/day", 40, color, 260.0);

            if held {
                this.AddButton(row, "Buy back  (E$" + CEFormat.Eddies(system.BuyBackCost(b)) + ")", StringToName("buyback:" + b.id), true, false, 460.0);
                if system.IsRetaking(b.id) {
                    this.AddButton(row, "Retake under way (call off)", StringToName("unretake:" + b.id), true, true, 520.0);
                } else {
                    this.AddButton(row, "Take it back", StringToName("retake:" + b.id), system.HasLocation(b.id), false, 360.0);
                }
            } else if owned {
                let upgrade = system.UpgradeCost(b, level);
                if upgrade >= 0 {
                    this.AddButton(row, "Expand  (E$" + CEFormat.Eddies(upgrade) + ")", StringToName("up:" + b.id), true, false, 460.0);
                } else {
                    this.AddSizedText(row, "Fully expanded", 40, CrimeEmpirePage.Grey(), 460.0);
                }
                let crew = system.BestFreeCrew();
                if IsDefined(crew) {
                    this.AddButton(row, "Post " + crew.name + " as guard", StringToName("guard:" + crew.id + ":" + b.id), true, false, 620.0);
                }
            } else {
                if !system.MeetsCred(b.cred) {
                    this.AddSizedText(row, "Needs Street Cred " + IntToString(b.cred), 40, CrimeEmpirePage.Grey(), 460.0);
                } else {
                    this.AddButton(row, "Take over  (E$" + CEFormat.Eddies(system.PriceOf(b)) + ")", StringToName("buy:" + b.id), true, false, 460.0);
                }
            }

            if owned || held {
                let detail = "      ";
                if owned {
                    detail += "Defense " + IntToString(system.GetDefense(b.id)) + " vs " + gang.name + " " + IntToString(system.GetAttack(b.gang)) + " (guards alone hold " + IntToString(system.HoldChance(b.id)) + "%)";
                    let guards = system.GetGuards(b.id);
                    if ArraySize(guards) > 0 {
                        detail += ".  Guards:";
                        for c in guards { detail += " " + c.name; }
                    }
                    if system.IsWeak(b.id) { detail += ".  Weak after a raid"; }
                } else {
                    detail += b.hackRetake ? "Retake: hold the access point while the upload runs." : "Retake: clear out every " + gang.name + " inside.";
                }
                detail += system.HasLocation(b.id) ? ".  Location marked." : ".  No location marked yet.";
                let line = new inkHorizontalPanel();
                line.Reparent(this.m_body);
                this.AddSizedText(line, detail, 32, CrimeEmpirePage.Grey(), 1720.0);
                this.AddButton(line, "Mark it where I stand", StringToName("mark:" + b.id), true, false, 460.0);
            }
        }
    }

    private func AddUpgrades(system: ref<CrimeEmpireSystem>) -> Void {
        let owned: array<ref<CEBusiness>>;
        for b in system.GetBusinesses() {
            if system.IsOwned(b.id) { ArrayPush(owned, b); }
        }
        if ArraySize(owned) > 0 {
            if !IsDefined(system.FindBusiness(this.m_selected)) || !system.IsOwned(this.m_selected) {
                this.m_selected = owned[0].id;
            }
            this.AddText(this.m_body, "Fit out a racket. Security (the first six) is torn out if a gang takes the place.", 34, CrimeEmpirePage.Grey());
            let picker = new inkHorizontalPanel();
            picker.Reparent(this.m_body);
            for b in owned {
                this.AddButton(picker, b.name, StringToName("sel:" + b.id), true, Equals(b.id, this.m_selected), 60.0 + 19.0 * Cast<Float>(StrLen(b.name)));
            }
            let racket = system.FindBusiness(this.m_selected);
            for u in system.GetRacketUpgrades() {
                let has = system.HasUpgrade(racket.id, u.bit);
                let row = new inkHorizontalPanel();
                row.Reparent(this.m_body);
                this.AddSizedText(row, u.name, 40, has ? CrimeEmpirePage.Green() : CrimeEmpirePage.Cyan(), 560.0);
                this.AddSizedText(row, u.desc, 32, CrimeEmpirePage.Grey(), 1180.0);
                if has {
                    this.AddSizedText(row, "Installed", 40, CrimeEmpirePage.Green(), 360.0);
                } else {
                    this.AddButton(row, "Buy  (E$" + CEFormat.Eddies(system.RacketUpgradePrice(racket, u)) + ")", StringToName("upg:" + racket.id + ":" + IntToString(u.bit)), true, false, 360.0);
                }
            }
        } else {
            this.AddText(this.m_body, "Run a racket first, then fit it out here.", 36, CrimeEmpirePage.Grey());
        }

        this.AddText(this.m_body, "THE EMPIRE", 48, CrimeEmpirePage.Yellow());
        for u in system.GetEmpireUpgrades() {
            let has = system.HasEmpireUpgrade(u.bit);
            let row = new inkHorizontalPanel();
            row.Reparent(this.m_body);
            this.AddSizedText(row, u.name, 40, has ? CrimeEmpirePage.Green() : CrimeEmpirePage.Cyan(), 560.0);
            this.AddSizedText(row, u.desc, 32, CrimeEmpirePage.Grey(), 1180.0);
            if has {
                this.AddSizedText(row, "Yours", 40, CrimeEmpirePage.Green(), 360.0);
            } else {
                this.AddButton(row, "Buy  (E$" + CEFormat.Eddies(system.EmpireUpgradePrice(u)) + ")", StringToName("hq:" + IntToString(u.bit)), true, false, 360.0);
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
                let post = system.GetCrewPost(c.id);
                if away > 0 {
                    let why = system.IsStriking(c.id) ? "Striking a gang, " : (system.IsInjured(c.id) ? "Laid up, " : "On a job, ");
                    this.AddSizedText(row, why + CEFormat.Days(away), 40, CrimeEmpirePage.Yellow(), 520.0);
                } else if StrLen(post) > 0 {
                    this.AddButton(row, "Guarding the " + system.FindBusiness(post).name + " (recall)", StringToName("recall:" + c.id), true, true, 900.0);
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
        this.AddText(this.m_body, "Gangs lean on rackets in their turf. Past " + IntToString(system.GetGangHitThreshold()) + " pressure they hit them; past 75 they come to take one.", 34, CrimeEmpirePage.Grey());
        let striker = system.BestFreeCrew();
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
                if IsDefined(striker) {
                    this.AddButton(row, "Strike first: " + striker.name + " (" + IntToString(system.StrikeChance(striker, g.id)) + "%)", StringToName("strike:" + g.id), true, false, 700.0);
                }
            }

            let held = system.HeldCount(g.id);
            let news = "";
            for b in system.GetBusinesses() {
                if Equals(b.gang, g.id) && system.IsOwned(b.id) {
                    if system.IsUnderSiege(b.id) {
                        news += "Storming your " + b.name + " now.  ";
                    } else if system.IsThreatened(b.id) {
                        news += "Want your " + b.name + ", attack in " + CEFormat.Days(system.ThreatDays(b.id)) + ".  ";
                    }
                }
            }
            if held > 0 {
                news += "Holding " + (held == 1 ? "1 of your rackets" : IntToString(held) + " of your rackets") + ": they shoot on sight there.";
            }
            if StrLen(news) > 0 {
                this.AddText(this.m_body, "      " + news, 32, CrimeEmpirePage.Red());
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

    // A nav tab, as wide as its label.
    private func AddTab(parent: ref<inkCompoundWidget>, label: String, tab: String) -> Void {
        this.AddButton(parent, label, StringToName("tab:" + tab), true, Equals(this.m_tab, tab), 60.0 + 22.0 * Cast<Float>(StrLen(label)));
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
        } else if StrBeginsWith(action, "sel:") {
            this.m_selected = StrAfterFirst(action, "sel:");
        } else if StrBeginsWith(action, "upg:") {
            let rest = StrAfterFirst(action, "upg:");
            system.BuyRacketUpgrade(StrBeforeFirst(rest, ":"), StringToInt(StrAfterFirst(rest, ":")));
        } else if StrBeginsWith(action, "hq:") {
            system.BuyEmpireUpgrade(StringToInt(StrAfterFirst(action, "hq:")));
        }

        let refresh = new CrimeEmpireRefreshCallback();
        refresh.page = this;
        GameInstance.GetDelaySystem(this.m_game).DelayCallback(refresh, 0.05, false);
        return true;
    }
}
