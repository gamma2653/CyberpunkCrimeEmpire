// Crime Empire: what the pages of the site say. Each page is built as blocks
// (Layout.reds) from the rules, so the tests can read every one of them without
// a computer. Site.reds draws the blocks and hands button presses to the rules.

module CrimeEmpire

import SiteKit.*

public abstract class CESiteConfig {
    // The page, in its own units, as it is on V's computer in Megabuilding H10. Other
    // windows and the text size setting give other sizes (SiteFit).
    public static func Width() -> Float { return 2200.0; }
    public static func Height() -> Float { return SiteFit.Height(SiteFit.UsualRoom(), SiteFit.Scale(SiteFit.UsualRoom(), CESiteConfig.Width(), 1.0)); }
    public static func MaxAlerts() -> Int32 { return 2; }      // at the top of every page; Home lists them all
}

public abstract class CESite {
    // ---- tabs and their pages ---------------------------------------------------

    public static func Tabs() -> array<String> { return ["home", "empire", "people", "city", "messages"]; }

    public static func Subs(tab: String) -> array<String> {
        if Equals(tab, "empire") { return ["rackets", "fitout", "network", "books", "base", "power"]; }
        if Equals(tab, "people") { return ["crew", "jobs", "fixers"]; }
        if Equals(tab, "city") { return ["districts", "gangs", "war"]; }
        if Equals(tab, "messages") { return ["texts", "offers"]; }
        return ["ops", "story", "ledger"];
    }

    public static func TabOf(sub: String) -> String {
        let tabs = CESite.Tabs();
        for tab in tabs {
            let subs = CESite.Subs(tab);
            if ArrayContains(subs, sub) { return tab; }
        }
        return "home";
    }

    // Whether Site.reds has something to do for a button.
    public static func Knows(action: String) -> Bool {
        let whole: array<String> = ["collect", "bribe", "wash", "drawclean", "buildbase", "dropjob", "unstorm"];
        if ArrayContains(whole, action) { return true; }
        let kinds: array<String> = ["tab", "sub", "go", "f", "buy", "up", "hire", "fire", "tribute", "accept", "decline", "official", "offdrop", "base", "bonus", "myjob", "job", "guard", "recall",
            "strike", "buyback", "retake", "unretake", "mark", "autospot", "district", "back", "armboth", "storm", "sel", "upg", "hq"];
        return StrContains(action, ":") && ArrayContains(kinds, StrBeforeFirst(action, ":")) && StrLen(StrAfterFirst(action, ":")) > 0;
    }

    // Buttons that only name a place on today's board or in the offers: tomorrow the
    // same place holds something else.
    public static func IsOfTheDay(action: String) -> Bool {
        for kind in ["job:", "myjob:", "accept:", "decline:", "f:19:jobup:", "f:19:jobdown:"] {
            if StrBeginsWith(action, kind) { return true; }
        }
        return false;
    }

    public static func Label(sys: ref<CrimeEmpireSystem>, id: String) -> String {
        if Equals(id, "messages") {
            let n = sys.GetOfferCount() + CEPhone.Waiting(sys);
            return n > 0 ? "MESSAGES (" + IntToString(n) + ")" : "MESSAGES";
        }
        if Equals(id, "texts") {
            let n = CEPhone.Waiting(sys);
            return n > 0 ? "TEXTS (" + IntToString(n) + ")" : "TEXTS";
        }
        if Equals(id, "offers") {
            let n = sys.GetOfferCount();
            return n > 0 ? "OFFERS (" + IntToString(n) + ")" : "OFFERS";
        }
        if Equals(id, "ops") { return "OVERVIEW"; }
        if Equals(id, "fitout") { return "FIT-OUT"; }
        if Equals(id, "base") { return "HEADQUARTERS"; }
        if Equals(id, "power") { return "CITY POWER"; }
        return StrUpper(id);
    }

    // The features (Features.reds) know pages by these names, which the overlay
    // and the terminal menu use too.
    public static func FeaturePage(sub: String) -> String {
        if Equals(sub, "gangs") { return "turf"; }
        if Equals(sub, "texts") { return "inbox"; }
        if Equals(sub, "power") { return "money"; }
        return sub;
    }

    // Everything that needs V now, the worst first.
    public static func Alerts(sys: ref<CrimeEmpireSystem>, out bad: Int32) -> array<String> {
        let now: array<String>;
        let soon: array<String>;
        let list = sys.GetBusinesses();
        for b in list {
            let g = sys.FindGang(b.gang);
            if sys.IsUnderSiege(b.id) && sys.IsOwned(b.id) {
                let force = sys.GetForce(b.id);
                let what = force >= 3 ? "Under attack: the " + g.name + " are storming the " + b.name + ". Get there today."
                    : (force == 2 ? "Trouble: " + CESite.Sender(g.One()) + " crew is at the " : "Trouble: a few " + g.name + " hotheads are at the ") + b.name + ". Run them off today, or they trash it.";
                ArrayPush(now, what + (sys.HasFightLocation(b.id) ? " It is the red diamond on your map: click it there for a route." : " No spot marked: your guards are on their own."));
            } else if sys.IsThreatened(b.id) && sys.IsOwned(b.id) {
                ArrayPush(soon, "The " + g.name + " want the " + b.name + ". They attack in " + CEFormat.Days(sys.ThreatDays(b.id)) + ".");
            }
        }
        bad = ArraySize(now);
        for line in soon { ArrayPush(now, line); }
        let more = sys.GetAlerts();
        for line in more { ArrayPush(now, line); }
        return now;
    }

    // ---- the frame around every page ----------------------------------------------

    public static func Header(sys: ref<CrimeEmpireSystem>, sub: String, width: Float) -> ref<SiteLayout> {
        let page = SiteLayout.Of(width);
        let tab = CESite.TabOf(sub);
        let h = sys.Hash(sys.GetDay(), 401);
        page.Add(SiteBlock.Bare()
            .Text("NETdir://endersite.net/" + tab + "/" + sub, 24, 4, 0.0)
            .Text("ICE: up  |  NetWatch: blind  |  hops: " + IntToString(5 + h % 5) + "  |  session " + IntToString(1000 + h % 9000) + "-" + IntToString(1000 + (h / 7) % 9000), 24, 6, 900.0));
        let title = SiteBlock.Bare()
            .Text("ENDERSITÉ", 72, 5, 520.0)
            .Text("Bankroll E$" + sys.BankText() + "    Pocket E$" + CEFormat.Eddies(sys.GetPocket()) + "    Clean E$" + sys.CleanText() + "    Heat " + IntToString(sys.GetHeat()) + "    Street Cred " + IntToString(sys.GetStreetCred()) + "    " + sys.GetRankName(), 32, 0, 0.0);
        page.Add(title);

        let labels: array<String>;
        let actions: array<String>;
        let on: array<Bool>;
        let tabs = CESite.Tabs();
        for t in tabs {
            ArrayPush(labels, CESite.Label(sys, t));
            ArrayPush(actions, "tab:" + t);
            ArrayPush(on, true);
        }
        page.Buttons(labels, actions, on, "tab:" + tab);
        ArrayClear(labels);
        ArrayClear(actions);
        ArrayClear(on);
        let subs = CESite.Subs(tab);
        for s in subs {
            ArrayPush(labels, CESite.Label(sys, s));
            ArrayPush(actions, "sub:" + s);
            ArrayPush(on, true);
        }
        page.Buttons(labels, actions, on, "sub:" + sub);

        // The overview lists them all.
        if !Equals(sub, "ops") {
            let bad = 0;
            let alerts = CESite.Alerts(sys, bad);
            let i = 0;
            while i < Min(ArraySize(alerts), CESiteConfig.MaxAlerts()) {
                page.Add(SiteBlock.Row(i < bad ? 3 : 2).Text(alerts[i], 30, i < bad ? 3 : 2, 0.0));
                i += 1;
            }
            if ArraySize(alerts) > i { page.Note("+ " + IntToString(ArraySize(alerts) - i) + " more on the overview", 4); }
        }
        return page;
    }

    // ---- the front, for anyone ---------------------------------------------------------

    // To the net at large Endersité sells "rare goods and services", and shows nobody what. The
    // house takes no applications: somebody vouches for you, or you look at an empty page. Ines
    // Varga vouches for V after Konpeki (CrimeEmpireSystem.AccountTick).
    public static func IsMember(sys: ref<CrimeEmpireSystem>) -> Bool { return sys.HasAccount(); }

    public static func GuestHeader(sys: ref<CrimeEmpireSystem>, width: Float) -> ref<SiteLayout> {
        let page = SiteLayout.Of(width);
        page.Add(SiteBlock.Bare()
            .Text("NETdir://endersite.net", 24, 4, 0.0)
            .Text("guest  |  not signed in", 24, 6, 900.0));
        page.Add(SiteBlock.Bare()
            .Text("ENDERSITÉ", 72, 5, 520.0)
            .Text("Rare goods and services.", 32, 0, 0.0));
        return page;
    }

    // Nothing to browse and nothing to press.
    public static func Front(sys: ref<CrimeEmpireSystem>, width: Float) -> ref<SiteLayout> {
        let page = SiteLayout.Of(width);
        page.Head("ACCOUNT HOLDERS ONLY", "");
        page.Note("Listings are shown to account holders.", 0);
        page.Note("Accounts are opened by introduction. The house takes no applications, sells no invitations, and does not say who may vouch for you.", 4);
        page.Note("If nobody has vouched for you, there is nothing here for you. If somebody has, you were sent a key.", 4);
        return page;
    }

    // long: the page is longer than the screen, so it gets buttons for whoever has no wheel.
    public static func Footer(sys: ref<CrimeEmpireSystem>, long: Bool, width: Float) -> ref<SiteLayout> {
        let page = SiteLayout.Of(width);
        let last = sys.GetLastMessage();
        if StrLen(last) > 0 { page.Add(SiteBlock.Row(2).Text("> " + last, 30, 2, 0.0)); }
        let foot = SiteBlock.Bare().Text(CESite.Motto(sys.GetDay()), 24, 4, 0.0);
        if long { foot.Button("Page up", SiteView.Up(), true, false).Button("Page down", SiteView.Down(), true, false); }
        page.Add(foot);
        return page;
    }

    private static func Motto(day: Int32) -> String {
        let lines: array<String> = [
            "No names. No logs. Eddies only.",
            "If you can read this, NetWatch can't. Keep it that way.",
            "Escrow is for people who trust each other. We hold the eddies.",
            "Mirrors go down. The house doesn't.",
            "Nobody here is a cop. We asked their ICE.",
            "Lost your key? Then you were never here.",
            "Feedback is anonymous. Consequences aren't."
        ];
        return lines[Abs(day) % ArraySize(lines)];
    }

    // What is left for the page itself.
    public static func Room(sys: ref<CrimeEmpireSystem>, header: ref<SiteLayout>, height: Float) -> Float {
        return height - header.Height() - SiteView.Line() - CESite.Footer(sys, true, header.width).Height();
    }

    // ---- the pages ------------------------------------------------------------------

    // district and racket: what is picked on the pages with a picker.
    public static func Page(sys: ref<CrimeEmpireSystem>, sub: String, district: String, racket: String, width: Float) -> ref<SiteLayout> {
        let page = SiteLayout.Of(width);
        if Equals(sub, "rackets") { CESite.Rackets(sys, page, district); }
        else if Equals(sub, "fitout") { CESite.FitOut(sys, page, district, racket); }
        else if Equals(sub, "network") { CESite.Network(sys, page); }
        else if Equals(sub, "books") { CESite.Books(sys, page); }
        else if Equals(sub, "base") { CESite.Base(sys, page); }
        else if Equals(sub, "crew") { CESite.Crew(sys, page); }
        else if Equals(sub, "jobs") { CESite.Jobs(sys, page); }
        else if Equals(sub, "districts") { CESite.Districts(sys, page); }
        else if Equals(sub, "gangs") { CESite.Gangs(sys, page); }
        else if Equals(sub, "war") { CESite.War(sys, page); }
        else if Equals(sub, "offers") { CESite.Offers(sys, page); }
        else if Equals(sub, "story") { CESite.Story(sys, page); }
        else if Equals(sub, "ledger") { CESite.Ledger(sys, page); }
        else if Equals(sub, "ops") { CESite.Overview(sys, page); }

        let rows = sys.GetRows(CESite.FeaturePage(sub));
        if ArraySize(rows) > 0 {
            if Equals(sub, "crew") { page.Head("ON THE STREET", ""); }
            if Equals(sub, "books") { page.Head("YOUR CUT", "What the outfit keeps, and what is set aside for you."); }
            if Equals(sub, "story") { page.Head("WHAT THE STREETS REMEMBER", ""); }
            if Equals(sub, "gangs") { page.Head("WHO TO TALK TO", "Bosses remember what you did to them."); }
            if Equals(sub, "fixers") { page.Head("THE FIXERS", "War on their streets costs you their goodwill. Work and quiet days win it back."); }
            for row in rows { CESite.AddRow(page, row); }
        } else if Equals(sub, "texts") {
            page.Note("No texts.", 4);
        }
        if Equals(sub, "ops") { CESite.Feed(sys, page); }
        return page;
    }

    // A feature's row: its text, a quiet line under it, and its buttons beside
    // the text when they are few and short, else below.
    public static func AddRow(page: ref<SiteLayout>, row: ref<CERow>) -> Void {
        let n = ArraySize(row.buttons);
        let wide = 0.0;
        let actions: array<String>;
        let i = 0;
        while i < n {
            wide += SiteLayout.ButtonWidth(row.buttons[i]) + SiteMetrics.Gap();
            ArrayPush(actions, "f:" + IntToString(row.owner) + ":" + row.commands[i]);
            i += 1;
        }
        let beside = n > 0 && wide <= 800.0;
        let b = SiteBlock.Row(row.tone).Text(row.text, 34, row.tone, 0.0);
        if beside {
            i = 0;
            while i < n {
                b.Button(row.buttons[i], actions[i], row.enabled[i], false);
                i += 1;
            }
        }
        page.Add(b);
        if StrLen(row.note) > 0 {
            let note = SiteBlock.Bare().Text(row.note, 28, 4, 0.0);
            page.Add(note);
        }
        if n > 0 && !beside { page.Buttons(row.buttons, actions, row.enabled, ""); }
    }

    private static func Price(label: String, cost: Int32) -> String { return label + "  E$" + CEFormat.Eddies(cost); }

    private static func Overview(sys: ref<CrimeEmpireSystem>, page: ref<SiteLayout>) -> Void {
        let bad = 0;
        let alerts = CESite.Alerts(sys, bad);
        if ArraySize(alerts) > 0 {
            page.Head("NEEDS YOU", "");
            let i = 0;
            while i < ArraySize(alerts) {
                page.Add(SiteBlock.Row(i < bad ? 3 : 2).Text(alerts[i], 32, i < bad ? 3 : 2, 0.0));
                i += 1;
            }
        }
        let takings = sys.GetTakings();
        let heat = sys.GetHeat();
        page.Head("THE TILL", "");
        let upkeep = sys.GetUpkeep();
        let watched = heat >= sys.GetRaidThreshold() && sys.GetSettings().raidsEnabled;
        page.Add(SiteBlock.Row(0)
            .Text("Income  E$" + CEFormat.Eddies(sys.GetPerDay()) + " a day", 34, 0, 560.0)
            .Text("Wages  E$" + CEFormat.Eddies(sys.GetWages()) + (upkeep > 0 ? "    Guns and turrets  E$" + CEFormat.Eddies(upkeep) : ""), 34, 0, 0.0));
        page.Add(SiteBlock.Row(takings > 0 ? 1 : 0)
            .Text("Uncollected  E$" + sys.TakingsText(), 34, takings > 0 ? 1 : 0, 0.0)
            .Button("Collect for the bankroll", "collect", takings > 0, false)
            .Button("Launder  -" + IntToString(sys.WashCut()) + "%", "wash", takings >= sys.WashMin() && sys.GetWashing() == 0, false));
        page.Note("The bankroll buys rackets, gear and crew, and your own pocket covers what it can't. Officials, a headquarters and city power want clean money.", 4);
        page.Add(SiteBlock.Row(watched ? 3 : 0)
            .Bar("HEAT " + IntToString(heat) + " / " + IntToString(sys.GetHeatMax()), Cast<Float>(heat) / Cast<Float>(Max(sys.GetHeatMax(), 1)), 3, 700.0)
            .Text(watched ? "NCPD is watching. Raids possible every day." : "", 30, 3, 0.0)
            .Button("Pay off NCPD  -" + IntToString(sys.GetBribeHeatDrop()) + "  E$" + CEFormat.Eddies(sys.GetBribeCost()), "bribe", heat > 0, false));
    }

    // The latest events, newest first.
    private static func Feed(sys: ref<CrimeEmpireSystem>, page: ref<SiteLayout>) -> Void {
        let log = sys.GetLog();
        if ArraySize(log) == 0 { return; }
        page.Head("FEED", "");
        for line in log { page.Add(SiteBlock.Bare().Text("> " + line, 28, 4, 0.0)); }
    }

    private static func Story(sys: ref<CrimeEmpireSystem>, page: ref<SiteLayout>) -> Void {
        if !sys.GetSettings().storyEnabled {
            page.Note("The story is turned off in Mod Settings.", 4);
            return;
        }
        let chapter = sys.GetChapter();
        let gang = sys.GetStoryGang();
        let open = chapter > CEStory.Chapters() || (chapter > 0 && sys.IsChapterOpen());
        if open {
            let g = sys.FindGang(gang);
            page.Head(StrUpper(chapter > CEStory.Chapters() ? CEStory.Title(chapter) : IntToString(chapter) + ". " + CEStory.Title(chapter)), "from " + CEStory.Fixer());
            page.Add(SiteBlock.Row(6).Text(CEStory.Message(chapter, IsDefined(g) ? g.name : "", CEStory.Lieutenant(gang)), 34, 0, 0.0));
        } else {
            page.Head(chapter == 0 ? "NOBODY KNOWS YOUR NAME YET" : IntToString(chapter) + ". ...", "");
        }
        page.Add(SiteBlock.Row(1).Text(sys.GetStoryGoal(), 34, 1, 0.0));
        if sys.IsCrackdown() {
            page.Add(SiteBlock.Row(3).Text(sys.GetSettings().raidsEnabled ? "NCPD crackdown: raids are half again as likely. At heat " + IntToString(CEStory.MaxTacHeat()) + " they send MaxTac." : "NCPD crackdown. Raids are turned off in Mod Settings.", 32, 3, 0.0));
        }
        let n = Min(chapter - 1, CEStory.Chapters());
        if n > 0 { page.Head("DONE", ""); }
        while n > 0 {
            page.Add(SiteBlock.Bare().Text(IntToString(n) + ".  " + CEStory.Title(n), 30, 4, 0.0));
            n -= 1;
        }
    }

    private static func Ledger(sys: ref<CrimeEmpireSystem>, page: ref<SiteLayout>) -> Void {
        let next = sys.GetNextRankAt();
        let earned = sys.GetStat("earned");
        page.Head(StrUpper(sys.GetRankName()), "day " + IntToString(sys.GetDay()));
        if next >= 0 {
            page.Add(SiteBlock.Row(6)
                .Bar("E$" + CEFormat.Eddies(earned) + " of E$" + CEFormat.Eddies(next), Cast<Float>(earned) / Cast<Float>(Max(next, 1)), 6, 800.0)
                .Text("E$" + CEFormat.Eddies(next - earned) + " to the next rank. Ranks 3 and 5 add a job to the board.", 30, 4, 0.0));
        } else {
            page.Add(SiteBlock.Row(6).Text("Night City has no higher rank.", 32, 6, 0.0));
        }
        CESite.Pair(page, "Earned, all time", "E$" + sys.EarnedText(), "Days in business", IntToString(sys.GetDay()));
        CESite.Pair(page, "Jobs pulled off", IntToString(sys.GetStat("jobsok")), "Jobs botched", IntToString(sys.GetStat("jobsbad")));
        CESite.Pair(page, "NCPD raids", IntToString(sys.GetRaids()), "Gang hits", IntToString(sys.GetStat("hits")));
        CESite.Pair(page, "Paid to NCPD", "E$" + sys.StatText("bribes"), "Paid to gangs", "E$" + sys.StatText("tribute"));
    }

    private static func Pair(page: ref<SiteLayout>, a: String, av: String, b: String, bv: String) -> Void {
        page.Add(SiteBlock.Row(0).Text(a, 32, 4, 420.0).Text(av, 32, 0, 500.0).Text(b, 32, 4, 420.0).Text(bv, 32, 0, 0.0));
    }

    // Districts as buttons, with how many of their rackets V runs.
    private static func Picker(sys: ref<CrimeEmpireSystem>, page: ref<SiteLayout>, district: String) -> Void {
        let labels: array<String>;
        let actions: array<String>;
        let on: array<Bool>;
        let list = sys.GetDistricts();
        for d in list {
            ArrayPush(labels, d + " " + IntToString(sys.DistrictOwned(d)) + "/" + IntToString(sys.DistrictTotal(d)));
            ArrayPush(actions, "district:" + d);
            ArrayPush(on, true);
        }
        page.Buttons(labels, actions, on, "district:" + district);
    }

    // total: the district's rackets in the game. Those switched off in the settings do not count.
    private static func ControlEffect(control: Int32, total: Int32) -> String {
        if control >= 3 { return "+20% income, half the pressure. The local gangs leave you alone."; }
        if control == 2 { return "+10% income, half the pressure. The local gangs leave you alone."; }
        if total == 0 { return "Its rackets are switched off in the settings."; }
        if total == 1 { return "Its one racket locks it down."; }
        return total == 2 ? "Its two rackets lock it down together." : "Two thirds of its rackets make it yours, all of them lock it down.";
    }

    private static func Rackets(sys: ref<CrimeEmpireSystem>, page: ref<SiteLayout>, district: String) -> Void {
        CESite.Picker(sys, page, district);
        let control = sys.GetControl(district);
        page.Head(StrUpper(district) + "  [" + CETerritory.ControlName(control) + "]", CESite.ControlEffect(control, sys.DistrictTotal(district)));
        let list = sys.GetBusinesses();
        for b in list {
            if Equals(b.district, district) { CESite.Racket(sys, page, b); }
        }
    }

    // A listing: name, whose turf and state; the numbers; what V can do.
    private static func Racket(sys: ref<CrimeEmpireSystem>, page: ref<SiteLayout>, b: ref<CEBusiness>) -> Void {
        let level = sys.GetLevel(b.id);
        let closed = sys.ClosedDays(b.id);
        let held = sys.IsHeld(b.id);
        let owned = sys.IsOwned(b.id);
        let gang = sys.FindGang(b.gang);
        let boost = sys.BoostDays(b.id);
        let state = "FOR SALE";
        let tone = 0;
        if held {
            state = "HELD BY THE " + StrUpper(gang.name);
            if sys.GetWear(b.id) > 0 { state += "  (" + IntToString(sys.GetWear(b.id)) + "/" + IntToString(sys.WearTarget(b.id)) + " worn down)"; }
            tone = 3;
        } else if owned {
            state = "YOURS, level " + IntToString(level);
            tone = 1;
            if sys.IsUnderSiege(b.id) {
                state += ", UNDER ATTACK";
                tone = 3;
            }
            if closed > 0 {
                state += ", closed " + CEFormat.Days(closed);
                tone = 3;
            }
            if boost > 0 { state += ", +50% for " + CEFormat.Days(boost); }
        }
        page.Add(SiteBlock.Row(tone)
            .Text(b.name, 38, tone, 640.0)
            .Text(gang.name, 30, 4, 260.0)
            .Text(state, 30, tone, 0.0)
            .Text("E$" + CEFormat.Eddies(owned ? sys.DayIncome(b) : sys.IncomeFor(b, Max(level, 1))) + " a day", 34, tone, 300.0));

        let detail = "";
        if owned {
            detail = "Defense " + IntToString(sys.GetDefense(b.id)) + " vs " + IntToString(sys.GetAttackOn(b.id)) + ", guards alone hold " + IntToString(sys.HoldChance(b.id)) + "%.";
            let guards = sys.GetGuards(b.id);
            if ArraySize(guards) > 0 {
                detail += " Guards:";
                let i = 0;
                while i < ArraySize(guards) {
                    detail += (i > 0 ? ", " : " ") + guards[i].name;
                    i += 1;
                }
                detail += ".";
            }
            if sys.IsWeak(b.id) { detail += " Weak after a raid."; }
        } else if held {
            detail = b.hackRetake ? "To retake it, hold the access point while the upload runs." : "To retake it, clear out every " + gang.name + " inside.";
        }
        if owned || held {
            let spot = sys.SpotName(b.id);
            detail += sys.HasLocation(b.id) ? (StrLen(spot) > 0 ? " By " + spot : (sys.IsMarkedByHand(b.id) ? " Where you marked it" : " At its own address")) + ", " + IntToString(sys.SpotDistance(b.id)) + " m from you." : " No spot on the map yet.";
            page.Add(SiteBlock.Bare().Text(detail, 28, 4, 0.0));
        }

        let labels: array<String>;
        let actions: array<String>;
        let on: array<Bool>;
        if held {
            ArrayPush(labels, CESite.Price("Buy it back", sys.BuyBackCost(b)));
            ArrayPush(actions, "buyback:" + b.id);
            ArrayPush(on, true);
            let retaking = sys.IsRetaking(b.id);
            ArrayPush(labels, retaking ? "Call off the retake" : "Take it back");
            ArrayPush(actions, (retaking ? "unretake:" : "retake:") + b.id);
            ArrayPush(on, retaking || sys.HasLocation(b.id));
        } else if owned {
            let upgrade = sys.UpgradeCost(b, level);
            ArrayPush(labels, upgrade >= 0 ? CESite.Price("Expand", upgrade) : "Fully expanded");
            ArrayPush(actions, "up:" + b.id);
            ArrayPush(on, upgrade >= 0);
            let crew = sys.BestFreeCrew();
            if IsDefined(crew) {
                ArrayPush(labels, "Post " + crew.name);
                ArrayPush(actions, "guard:" + crew.id + ":" + b.id);
                ArrayPush(on, true);
            }
        } else {
            let cred = sys.MeetsCred(b.cred);
            ArrayPush(labels, cred ? CESite.Price("Take over", sys.PriceOf(b)) : "Needs Street Cred " + IntToString(b.cred));
            ArrayPush(actions, "buy:" + b.id);
            ArrayPush(on, cred);
        }
        if owned || held {
            ArrayPush(labels, "Mark it where I stand");
            ArrayPush(actions, "mark:" + b.id);
            ArrayPush(on, true);
            if sys.IsMarkedByHand(b.id) {
                ArrayPush(labels, "Use the default spot");
                ArrayPush(actions, "autospot:" + b.id);
                ArrayPush(on, true);
            }
        }
        page.Buttons(labels, actions, on, "");
    }

    private static func Upgrade(page: ref<SiteLayout>, u: ref<CEUpgrade>, has: Bool, owned: String, price: Int32, action: String, daily: Int32) -> Void {
        let b = SiteBlock.Row(has ? 1 : 0).Text(u.name, 32, has ? 1 : 0, 460.0).Text(u.desc + (daily > 0 ? " E$" + CEFormat.Eddies(daily) + " a day." : ""), 28, 4, 0.0);
        if has { b.Text(owned, 32, 1, 200.0); } else { b.Button(CESite.Price("Buy", price), action, true, false); }
        page.Add(b);
    }

    private static func FitOut(sys: ref<CrimeEmpireSystem>, page: ref<SiteLayout>, district: String, racket: String) -> Void {
        CESite.Picker(sys, page, district);
        let labels: array<String>;
        let actions: array<String>;
        let on: array<Bool>;
        let list = sys.GetBusinesses();
        for b in list {
            if sys.IsOwned(b.id) && Equals(b.district, district) {
                ArrayPush(labels, b.name);
                ArrayPush(actions, "sel:" + b.id);
                ArrayPush(on, true);
            }
        }
        if ArraySize(labels) == 0 {
            page.Note("You run nothing in this district yet.", 4);
            return;
        }
        let place = sys.FindBusiness(CESite.Picked(sys, district, racket));
        page.Buttons(labels, actions, on, "sel:" + place.id);
        page.Head(StrUpper(place.name), "A gang that takes the place tears out its security, the first six.");
        let upgrades = sys.GetRacketUpgrades();
        for u in upgrades {
            CESite.Upgrade(page, u, sys.HasUpgrade(place.id, u.bit), "Installed", sys.RacketUpgradePrice(place, u), "upg:" + place.id + ":" + IntToString(u.bit), u.upkeep > 0 ? sys.UpkeepOf(place, u) : 0);
        }
    }

    // The racket picked, or V's first one in the district.
    public static func Picked(sys: ref<CrimeEmpireSystem>, district: String, racket: String) -> String {
        let b = sys.FindBusiness(racket);
        if IsDefined(b) && sys.IsOwned(racket) && Equals(b.district, district) { return racket; }
        let list = sys.GetBusinesses();
        for other in list {
            if sys.IsOwned(other.id) && Equals(other.district, district) { return other.id; }
        }
        return "";
    }

    private static func Network(sys: ref<CrimeEmpireSystem>, page: ref<SiteLayout>) -> Void {
        page.Head("THE NETWORK", "One of each, for the whole empire.");
        let upgrades = sys.GetEmpireUpgrades();
        for u in upgrades {
            CESite.Upgrade(page, u, sys.HasEmpireUpgrade(u.bit), "Yours", sys.EmpireUpgradePrice(u), "hq:" + IntToString(u.bit), 0);
        }
    }

    private static func Books(sys: ref<CrimeEmpireSystem>, page: ref<SiteLayout>) -> Void {
        let clean = sys.GetClean();
        page.Head("THE OUTFIT'S MONEY, AND YOURS", "");
        page.Add(SiteBlock.Row(0).Text("Bankroll  E$" + sys.BankText(), 34, 0, 560.0).Text("The outfit's street money: what the rackets and the jobs bring in. It pays for rackets, gear, crew, bribes and everything else on the street.", 28, 4, 0.0));
        page.Add(SiteBlock.Row(0).Text("Pocket  E$" + CEFormat.Eddies(sys.GetPocket()), 34, 0, 560.0).Text("Your own eddies. They cover what the bankroll can't; the only way back out is your cut, paid out as it says below.", 28, 4, 0.0));
        page.Add(SiteBlock.Row(clean > 0 ? 1 : 0).Text("Clean  E$" + sys.CleanText(), 34, clean > 0 ? 1 : 0, 560.0).Text("Takings you put through the books. Officials, a headquarters and city power take nothing else.", 28, 4, 0.0).Button("Draw it all into the bankroll", "drawclean", clean > 0, false));
        page.Note("Your takings go one way or the other: collect them for the bankroll, or launder them. What is in the bankroll or your pocket can't be laundered.", 4);
        page.Head("THE BOOKS", "Raids and gangs can't touch money in the books.");
        if sys.GetWashing() > 0 {
            page.Add(SiteBlock.Row(2).Text("Washing  E$" + CEFormat.Eddies(sys.GetWashing()) + ", clean in " + CEFormat.Days(sys.WashDaysLeft()) + ".", 34, 2, 0.0));
        } else {
            page.Add(SiteBlock.Row(0)
                .Text("Takings  E$" + sys.TakingsText() + ". The launderer keeps " + IntToString(sys.WashCut()) + "%, up to E$" + CEFormat.Eddies(sys.WashCap()) + " at a time" + (sys.GetTakings() < sys.WashMin() ? ", and nothing under E$" + CEFormat.Eddies(sys.WashMin()) : "") + ".", 34, 0, 0.0)
                .Button("Launder the takings", "wash", sys.GetTakings() >= sys.WashMin(), false));
        }
        page.Note("Each laundering front you fit takes 5% off what the launderer keeps and lets more through.", 4);
        page.Head("ON THE PAYROLL", "Clean money only: their bank asks questions.");
        let officials = sys.GetOfficials();
        for o in officials {
            let has = sys.HasOfficial(o.bit);
            let b = SiteBlock.Row(has ? 1 : 0).Text(o.name, 32, has ? 1 : 0, 400.0).Text(o.desc + " E$" + CEFormat.Eddies(sys.OfficialWage(o)) + " a day.", 28, 4, 0.0);
            if has { b.Button("Stop paying", "offdrop:" + IntToString(o.bit), true, false); }
            else { b.Button(CESite.Price("Approach", sys.OfficialPrice(o)), "official:" + IntToString(o.bit), clean >= sys.OfficialPrice(o), false); }
            page.Add(b);
        }
    }

    private static func Base(sys: ref<CrimeEmpireSystem>, page: ref<SiteLayout>) -> Void {
        let base = sys.GetBase();
        let steps = sys.GetBaseSteps();
        let cost = sys.BaseCost();
        let clean = sys.GetClean();
        page.Head("HEADQUARTERS", "Clean money only. You have E$" + sys.CleanText() + ". Launder takings under Books.");
        if StrLen(base) > 0 {
            let held = sys.IsHeld(base);
            let b = SiteBlock.Row(held ? 3 : 1).Text("The " + sys.FindBusiness(base).name + (held ? ". A gang is sitting in your chair." : ""), 34, held ? 3 : 1, 0.0);
            if cost >= 0 && !held { b.Button(CESite.Price("Build the next step", cost), "buildbase", clean >= cost, false); }
            page.Add(b);
        }
        let n = 1;
        while n <= 3 {
            page.Add(SiteBlock.Row(n <= steps ? 1 : 0).Text(IntToString(n), 32, n <= steps ? 1 : 4, 100.0).Text(CEConfig.BaseStep(n), 30, n <= steps ? 1 : 4, 0.0));
            n += 1;
        }
        if StrLen(base) > 0 { return; }
        let labels: array<String>;
        let actions: array<String>;
        let on: array<Bool>;
        let list = sys.GetBusinesses();
        for b in list {
            if sys.CanBeBase(b.id) {
                ArrayPush(labels, b.name);
                ArrayPush(actions, "base:" + b.id);
                ArrayPush(on, clean >= cost);
            }
        }
        if ArraySize(labels) == 0 {
            page.Note("Take control of a district first, then pick one of its rackets.", 4);
            return;
        }
        page.Head("PICK A PLACE", "E$" + CEFormat.Eddies(cost));
        page.Buttons(labels, actions, on, "");
    }

    private static func Crew(sys: ref<CrimeEmpireSystem>, page: ref<SiteLayout>) -> Void {
        page.Head("FOR HIRE", "Paid from the takings each day, then from the bankroll.");
        let inPerson = CECrewRules.IsOn(sys);
        let crew = sys.GetCrew();
        for c in crew {
            let hired = sys.IsHired(c.id);
            let tone = !hired ? 0 : (sys.IsRestless(c.id) ? 3 : 1);
            let b = SiteBlock.Row(tone).Text(c.name, 36, tone, 560.0).Text(c.role, 30, 4, 220.0).Text("E$" + CEFormat.Eddies(sys.WageOf(c)) + " a day", 32, tone, 280.0);
            if hired {
                let away = sys.CrewDaysLeft(c.id);
                let post = sys.GetCrewPost(c.id);
                if CETrouble.IsHeld(sys, c.id) {
                    b.Text("Held by a gang", 32, 3, 0.0);
                } else if away > 0 {
                    b.Text((sys.IsStriking(c.id) ? "Striking a gang, " : (sys.IsInjured(c.id) ? "Laid up, " : "Away, ")) + CEFormat.Days(away), 32, 2, 0.0);
                } else if StrLen(post) > 0 {
                    b.Text("At the " + sys.PlaceName(post) + (sys.IsInPlay(post) ? "" : ", switched off"), 30, 1, 0.0).Button("Recall", "recall:" + c.id, true, false);
                } else {
                    b.Text("Free", 30, 1, 0.0).Button("Let go", "fire:" + c.id, true, false);
                }
            } else {
                let cred = sys.MeetsCred(c.cred);
                b.Text("", 30, 4, 0.0).Button(cred ? CESite.Price("Hire", sys.HireCost(c)) : "Needs Street Cred " + IntToString(c.cred), "hire:" + c.id, cred, false);
            }
            page.Add(b);
            let under = SiteBlock.Bare();
            if hired {
                under.Text("Loyalty " + IntToString(sys.GetLoyalty(c.id)) + ", " + (sys.IsLoyal(c.id) ? "loyal" : (sys.IsRestless(c.id) ? "restless" : "steady")) + ".  Skill +" + IntToString(sys.SkillOf(c)) + ".  " + c.perk, 28, 4, 0.0);
                // With lieutenants in person, their row below has it.
                if !inPerson { under.Button(CESite.Price("Bonus", sys.BonusCost(c)), "bonus:" + c.id, sys.CanBonus(c.id), false); }
            } else {
                under.Text("Skill +" + IntToString(c.skill) + ".  " + c.perk, 28, 4, 0.0);
            }
            page.Add(under);
        }
        page.Note("Wins, pay and bonuses build loyalty; injuries and missed paydays cost it. At 80 and up they get better. Under 30 they steal, or sell you out.", 4);
    }

    private static func Jobs(sys: ref<CrimeEmpireSystem>, page: ref<SiteLayout>) -> Void {
        let crew = sys.BestFreeCrew();
        let mine = sys.GetMyJob();
        if IsDefined(mine) {
            page.Head("YOURS", "");
            page.Add(SiteBlock.Row(2).Text(mine.title + ". On your map, " + CEFormat.Days(sys.MyJobDaysLeft()) + " left.", 34, 2, 0.0).Button("Drop it", "dropjob", true, false));
        }
        page.Head("THE BOARD", IsDefined(crew) ? "New every day. Next free crew: " + crew.name + "." : "New every day. No free crew: hire someone, or wait for them to come back.");
        let jobs = sys.GetJobs();
        for job in jobs {
            let taken = sys.IsJobTaken(job.slot);
            let tone = taken ? 4 : 0;
            page.Add(SiteBlock.Row(tone)
                .Text(job.title, 34, tone, 0.0)
                .Text(taken ? "Taken" : (job.payout > 0 ? "E$" + CEFormat.Eddies(job.payout) : "No pay"), 34, tone, 300.0));
            let detail = SiteBlock.Bare().Text(CEFormat.Days(job.days) + " for crew, heat " + (job.heat < 0 ? "" : "+") + IntToString(job.heat) + (StrLen(job.gang) > 0 ? ", gang pressure -30" : "") + "."
                + (!taken && job.payout > 0 ? " " + CECut.SplitLine(sys, job.slot) : ""), 28, 4, 0.0);
            if !taken {
                if job.payout > 0 {
                    detail.Button(CECut.StepLabel(false), "f:19:" + CECut.StepCommand(job.slot, false), CECut.CanShift(sys, job.slot, false), false);
                    detail.Button(CECut.StepLabel(true), "f:19:" + CECut.StepCommand(job.slot, true), CECut.CanShift(sys, job.slot, true), false);
                }
                if IsDefined(crew) { detail.Button("Send " + crew.name + " (" + IntToString(sys.SuccessChance(job, crew)) + "% chance to pull off)", "job:" + IntToString(job.slot), true, false); }
                detail.Button(job.payout > 0 ? CESite.Price("Do it yourself", sys.MyJobPay(job)) : "Do it yourself", "myjob:" + IntToString(job.slot), !IsDefined(mine), false);
            }
            page.Add(detail);
        }
        page.Note("A botched job adds heat and lays the crew member up for " + CEFormat.Days(sys.InjuryDays()) + ". A job's pay is split as it comes in: the outfit's part to the bankroll, yours set aside on Books. " + CECut.StepLabel(false) + " and " + CECut.StepLabel(true) + " change it for that one job, up to 25 either way, whoever does it.", 4);
    }

    private static func Districts(sys: ref<CrimeEmpireSystem>, page: ref<SiteLayout>) -> Void {
        page.Head("WHO RUNS WHAT", "Two thirds of a district's rackets make it yours, all of them lock it down.");
        let list = sys.GetDistricts();
        for d in list {
            let control = sys.GetControl(d);
            let tone = control >= 2 ? 1 : (control == 1 ? 2 : 0);
            page.Add(SiteBlock.Row(tone)
                .Text(d, 34, tone, 360.0)
                .Text(CETerritory.ControlName(control) + "  " + IntToString(sys.DistrictOwned(d)) + "/" + IntToString(sys.DistrictTotal(d)), 32, tone, 360.0)
                .Text(CESite.GroundIn(sys, d), 28, 4, 0.0)
                .Button("Rackets", "go:" + d, true, false));
        }
    }

    // "Voodoo Boys: Coastview.  Animals: West Wind Estate."
    private static func GroundIn(sys: ref<CrimeEmpireSystem>, district: String) -> String {
        if sys.GetControl(district) >= 2 { return "Your ground."; }
        let holds = CEGround.List(sys);
        let gangs = sys.GetGangs();
        let text = "";
        for g in gangs {
            let places = "";
            for h in holds {
                if Equals(h.district, district) && Equals(h.gang, g.id) { places += (StrLen(places) > 0 ? ", " : "") + h.name; }
            }
            if StrLen(places) > 0 { text += (StrLen(text) > 0 ? "  " : "") + g.name + ": " + places + "."; }
        }
        return StrLen(text) > 0 ? text : "Nobody's ground.";
    }

    private static func Gangs(sys: ref<CrimeEmpireSystem>, page: ref<SiteLayout>) -> Void {
        page.Head("PRESSURE", "From " + IntToString(sys.GetGangHitThreshold()) + " hotheads come, from 65 a crew, from 75 they come to take it.");
        let striker = sys.BestFreeCrew();
        let list = sys.GetGangs();
        let all = sys.GetBusinesses();
        for g in list {
            let pressure = sys.GetPressure(g.id);
            let turf = sys.GetTurfCount(g.id);
            let tone = pressure >= sys.GetGangHitThreshold() ? 3 : (pressure > 0 ? 2 : 0);
            let news = "";
            if sys.IsBroken(g.id) { news += "Broken. They will never bother you again. "; }
            if sys.IsWeakGang(g.id) { news += "Weak after losing a war. "; }
            for b in all {
                if Equals(b.gang, g.id) && sys.IsOwned(b.id) {
                    if sys.IsUnderSiege(b.id) {
                        news += (sys.GetForce(b.id) >= 3 ? "Storming your " : "Making trouble at your ") + b.name + " now. ";
                    } else if sys.IsThreatened(b.id) {
                        news += "Want your " + b.name + ", attack in " + CEFormat.Days(sys.ThreatDays(b.id)) + ". ";
                    }
                }
            }
            let held = sys.HeldCount(g.id);
            if held > 0 { news += "Holding " + (held == 1 ? "1 of your rackets" : IntToString(held) + " of your rackets") + (sys.GetSettings().hostileTurf ? ": they shoot on sight there." : "."); }
            let b = SiteBlock.Row(tone)
                .Text(g.name, 34, tone, 280.0)
                .Text(turf == 1 ? "1 racket" : IntToString(turf) + " rackets", 28, 4, 180.0)
                .Bar(IntToString(pressure) + " / " + IntToString(sys.GetPressureMax()), Cast<Float>(pressure) / Cast<Float>(Max(sys.GetPressureMax(), 1)), tone, 320.0)
                .Text("", 28, 4, 0.0);
            if pressure > 0 {
                b.Button("Tribute -" + IntToString(sys.GetTributeDrop()) + "  E$" + CEFormat.Eddies(sys.GetTributeCost(g.id)), "tribute:" + g.id, true, false);
                if IsDefined(striker) { b.Button("Strike  " + IntToString(sys.StrikeChance(striker, g.id)) + "%", "strike:" + g.id, true, false); }
            }
            page.Add(b);
            if StrLen(news) > 0 { page.Add(SiteBlock.Bare().Text(news, 28, 3, 0.0)); }
        }
        if IsDefined(striker) { page.Note("A strike sends " + striker.name + ", back the next day. It cuts pressure by 40 if it works, and draws heat.", 4); }
    }

    private static func War(sys: ref<CrimeEmpireSystem>, page: ref<SiteLayout>) -> Void {
        let wars = sys.GetWars();
        page.Head(ArraySize(wars) > 1 ? "GANG WARS" : "GANG WAR", "");
        let site = StrLen(sys.GetWarSite()) > 0 ? sys.WarAt(sys.GetWarSite()) : -1;
        for war in wars {
            let a = sys.FindGang(sys.GetWarA(war));
            let b = sys.FindGang(sys.GetWarB(war));
            let score = sys.GetWarScore(war);
            page.Add(SiteBlock.Row(2)
                .Text(a.name + " against " + b.name + (sys.AreRivals(a.id, b.id) ? ", old enemies, " : ", ") + CEFormat.Days(sys.GetWarDays(war)) + " left. " + (score == 0 ? "Dead even." : "The " + (score > 0 ? a.name : b.name) + " are ahead by " + IntToString(Abs(score)) + "."), 36, 2, 0.0));
            let side = sys.GetWarSide(war);
            if side == 0 {
                let labels: array<String> = [CESite.Price("Back the " + a.name, sys.GetWarBackCost()), CESite.Price("Back the " + b.name, sys.GetWarBackCost()), "Arm both  +E$" + CEFormat.Eddies(sys.Grow(CETerritory.WarArmsPerDay())) + " a day"];
                let actions: array<String> = ["back:" + IntToString(war) + ":" + a.id, "back:" + IntToString(war) + ":" + b.id, "armboth:" + IntToString(war)];
                let on: array<Bool> = [true, true, true];
                page.Buttons(labels, actions, on, "");
            } else {
                page.Note((side == 3 ? "You are arming both sides." : "You are with the " + (side == 1 ? a.name : b.name) + ".") + (site == war ? " Today's street fight is on your map." : ""), 0);
            }
        }
        if ArraySize(wars) == 0 {
            page.Note("Quiet for now. When two gangs go at it, you can back one or arm both.", 4);
        }
        page.Head("STRONGHOLDS", "Lock a district down and its gang has nowhere left to go.");
        if sys.IsStrongholdOpen() {
            page.Add(SiteBlock.Row(3).Text("Assault: the " + sys.PlaceName("stronghold") + " is on your map.", 34, 3, 0.0).Button("Call it off", "unstorm", true, false));
            return;
        }
        let any = false;
        let list = sys.GetDistricts();
        for d in list {
            let target = sys.StrongholdTarget(d);
            if StrLen(target) > 0 {
                any = true;
                page.Add(SiteBlock.Row(2).Text("The " + sys.FindGang(target).name + " in " + CETerritory.NameOf(d), 34, 2, 0.0).Button("Storm it", "storm:" + d, true, false));
            }
        }
        if !any { page.Note("None you can storm yet.", 4); }
    }

    // Who an offer is from, as it reads after "from": "the Tyger Claws", "your runners".
    public static func Sender(name: String) -> String {
        for word in ["A ", "An ", "The ", "Your "] {
            if StrBeginsWith(name, word) { return StrLower(StrLeft(name, 1)) + StrMid(name, 1); }
        }
        return name;
    }

    private static func Offers(sys: ref<CrimeEmpireSystem>, page: ref<SiteLayout>) -> Void {
        let offers = sys.GetOffers();
        if ArraySize(offers) == 0 {
            page.Note("No offers. They arrive as the days go by and expire after a few days.", 4);
            return;
        }
        for o in offers {
            page.Head(StrUpper(o.title), "from " + CESite.Sender(o.from));
            page.Add(SiteBlock.Row(2).Text(o.body, 32, 0, 0.0));
            let labels: array<String> = [o.cost > 0 ? CESite.Price(o.accept, o.cost) : o.accept, o.decline];
            let actions: array<String> = ["accept:" + IntToString(o.slot), "decline:" + IntToString(o.slot)];
            let on: array<Bool> = [true, true];
            page.Buttons(labels, actions, on, "");
        }
    }
}
