// Crime Empire: tests of the site's pages. The rules tests read every page's
// blocks (Layout.reds) with several empires behind it, so they catch text or
// buttons that don't fit without a computer in sight. The world test draws the
// pages over the screen, measures the real text and takes pictures.

module CrimeEmpire

import CrimeEmpire.Site.*
import SiteKit.*

public class CESiteFeature extends CEFeature {
    private let m_visited: array<EntityID>;
    private let m_opened: Int32;
    private let m_pages: array<String>;
    private let m_page: ref<CrimeEmpirePage>;
    private let m_root: ref<inkCompoundWidget>;
    private let m_screens: Int32;
    private let m_screen: Int32;
    private let m_bosses: Bool;      // V's settings
    private let m_alliances: Bool;
    private let m_ties: Bool;
    private let m_fixers: CEFixerMode;
    private let m_relic: CERelicMode;
    private let m_friends: Bool;
    private let m_kept: array<Int32>;   // every fact, as AllFactKeys()

    public func Owner() -> Int32 { return 10; }

    public func Tests() -> array<ref<CETest>> {
        return [
            CETest.Of("site.measure.rules", "format"),
            CETest.Of("site.scroll.rules", "format"),
            CETest.Of("site.faults.rules", "format"),
            CETest.Of("site.window.rules", "format"),
            CETest.Of("site.tabs.rules", "format"),
            CETest.Of("site.fit.rules", "format"),
            CETest.Of("site.front.rules", "format"),
            CETest.Of("site.says.rules", "format money heat"),
            CETest.Of("site.look.world", "format"),
            CETest.Of("site.computer.world", "format")
        ];
    }

    public func SelfTest(sys: ref<CrimeEmpireSystem>, name: String) -> Void {
        if Equals(name, "site.measure.rules") { this.TestMeasure(sys); }
        else if Equals(name, "site.scroll.rules") { this.TestScroll(sys); }
        else if Equals(name, "site.faults.rules") { this.TestFaults(sys); }
        else if Equals(name, "site.window.rules") { this.TestWindow(sys); }
        else if Equals(name, "site.tabs.rules") { this.TestTabs(sys); }
        else if Equals(name, "site.fit.rules") { this.TestFit(sys); }
        else if Equals(name, "site.front.rules") { this.TestFront(sys); }
        else if Equals(name, "site.says.rules") {
            this.TestSays(sys);
            this.TestAway(sys);
        }
    }

    private func TestMeasure(sys: ref<CrimeEmpireSystem>) -> Void {
        let one = SiteLayout.TextWidth("Tribute", 30);
        let two = SiteLayout.TextWidth("TributeTribute", 30);
        sys.Check(one > 0.0 && AbsF(two - 2.0 * one) < 0.1 && AbsF(SiteLayout.TextWidth("Tribute", 60) - two) < 0.1, "site: a text's width grows with its length and size");
        sys.Check(SiteLayout.TextWidth("TRIBUTE", 30) > one && SiteLayout.TextWidth("", 30) == 0.0, "site: capitals are wider, nothing is nothing");
        let word = SiteLayout.TextWidth("aaaa", 30);
        sys.Check(SiteLayout.Lines("aaaa aaaa aaaa", 30, word * 5.0) == 1 && SiteLayout.Lines("aaaa aaaa aaaa", 30, word * 1.5) == 3 && SiteLayout.Lines("aaaa aaaa aaaa", 30, word * 2.5) == 2, "site: a long text breaks between its words");
        let b = SiteBlock.Row(0).Text("aaaa", 30, 0, 500.0).Text("rest", 30, 0, 0.0).Button("Go", "x", true, false);
        b.Close(CESiteConfig.Width());
        let last = b.cells[2];
        sys.Check(AbsF(last.x + last.width + SiteMetrics.Gap() - CESiteConfig.Width()) < 0.5, "site: the open column takes what the others leave");
    }

    private func TestScroll(sys: ref<CrimeEmpireSystem>) -> Void {
        sys.Check(SiteScroll.Limit(1000.0, 400.0) == 600.0 && SiteScroll.Limit(300.0, 400.0) == 0.0, "site: a page scrolls until its last line is in sight, a short one not at all");
        sys.Check(SiteScroll.To(-50.0, 1000.0, 400.0) == 0.0 && SiteScroll.To(5000.0, 1000.0, 400.0) == 600.0 && SiteScroll.To(130.0, 1000.0, 400.0) == 130.0, "site: and never past either end");
        sys.Check(SiteScroll.Shows(100.0, 60.0, 130.0, 400.0) && !SiteScroll.Shows(100.0, 60.0, 160.0, 400.0) && SiteScroll.Shows(500.0, 60.0, 130.0, 400.0) && !SiteScroll.Shows(530.0, 60.0, 130.0, 400.0), "site: what is out of sight is hidden");
    }

    private func TestFaults(sys: ref<CrimeEmpireSystem>) -> Void {
        let good = SiteLayout.Of(1000.0);
        good.Head("HEAD", "a note");
        good.Add(SiteBlock.Row(0).Text("Line", 30, 0, 0.0).Button("Go", "x", true, false));
        let fine = good.Faults(400.0);
        let tall = good.Faults(20.0);
        sys.Check(Equals(fine, "") && !Equals(tall, ""), "site: a page that fits passes");
        let wide = SiteLayout.Of(1000.0);
        wide.Add(SiteBlock.Row(0).Text("x", 30, 0, 1100.0));
        let word = SiteLayout.Of(1000.0);
        word.Add(SiteBlock.Row(0).Text("Incomprehensibilities", 40, 0, 120.0));
        let mute = SiteLayout.Of(1000.0);
        mute.Add(SiteBlock.Row(0).Button("Press", "", true, false));
        let a = wide.Faults(400.0);
        let b = word.Faults(400.0);
        let c = mute.Faults(400.0);
        sys.Check(!Equals(a, "") && !Equals(b, "") && !Equals(c, ""), "site: and the check notices what does not");
    }

    // Whatever the window and the text size, the page ends inside it.
    private func TestWindow(sys: ref<CrimeEmpireSystem>) -> Void {
        let rooms: array<Vector2> = [SiteFit.UsualRoom(), new Vector2(1900.0, 900.0), new Vector2(3840.0, 1900.0), new Vector2(2400.0, 1700.0)];
        let ok = true;
        for room in rooms {
            for zoom in [0.7, 1.0, 1.15] {
                let scale = SiteFit.Scale(room, CESiteConfig.Width(), zoom);
                let w = SiteFit.Width(room, scale);
                let h = SiteFit.Height(room, scale);
                if w < 500.0 || SiteFit.Left() + scale * (w + SiteFit.Beside()) > room.X || SiteFit.Top() + scale * (h + 16.0) > room.Y { ok = false; }
            }
        }
        sys.Check(ok, "site: the page ends inside its window, whatever the window and the text size");
        sys.Check(SiteFit.Rise(0.0) == 0.0 && SiteFit.Rise(200.0) < 200.0 && SiteFit.Rise(5000.0) == SiteFit.UsualRise(), "site: it only begins higher where the screen has the room");
        let usual = SiteFit.Scale(SiteFit.UsualRoom(), CESiteConfig.Width(), 1.0);
        sys.Check(AbsF(SiteFit.Width(SiteFit.UsualRoom(), usual) - CESiteConfig.Width()) < 1.0, "site: at 100% it has the width it was made for");
    }

    private func TestTabs(sys: ref<CrimeEmpireSystem>) -> Void {
        let seen: array<String>;
        let feature: array<String>;
        let ok = true;
        let tabs = CESite.Tabs();
        for tab in tabs {
            let subs = CESite.Subs(tab);
            if ArraySize(subs) == 0 { ok = false; }
            for sub in subs {
                if ArrayContains(seen, sub) || !Equals(CESite.TabOf(sub), tab) { ok = false; }
                ArrayPush(seen, sub);
                ArrayPush(feature, CESite.FeaturePage(sub));
            }
        }
        sys.Check(ok && ArraySize(tabs) == 5, "site: five tabs, and each page under exactly one of them");
        let missing = "";
        for page in ["ops", "crew", "turf", "jobs", "fixers", "inbox", "money"] {
            if !ArrayContains(feature, page) { missing += " " + page; }
        }
        sys.Check(Equals(missing, ""), "site: everything the features have to say has a page" + missing);
        // Every button does something Site.reds knows.
        this.Stage(sys, 2);
        this.ShowAll(sys);
        let odd = "";
        let districts = sys.GetDistricts();
        for sub in seen {
            for d in districts {
                let page = CESite.Page(sys, sub, d, "", CESiteConfig.Width());
                for b in page.blocks {
                    for c in b.cells {
                        if c.kind == 1 && !CESite.Knows(c.action) { odd += " " + c.action; }
                    }
                }
            }
        }
        this.ShowBack(sys);
        sys.Check(Equals(odd, ""), "site: every button does something" + odd);
    }

    // What the pages say and offer is what the rules do.
    private func TestSays(sys: ref<CrimeEmpireSystem>) -> Void {
        let s = sys.GetSettings();
        let raids = s.raidsEnabled;
        this.Wipe(sys);
        sys.SetFact("lvl_kabuki_bd", 1);
        sys.SetFact("heat", 100);
        s.raidsEnabled = true;
        let on = CESite.Page(sys, "ops", "Watson", "", CESiteConfig.Width());
        s.raidsEnabled = false;
        let off = CESite.Page(sys, "ops", "Watson", "", CESiteConfig.Width());
        s.raidsEnabled = raids;
        sys.Check(this.Says(on, "Raids possible") && !this.Says(off, "Raids possible"), "site: no word of raids when they are turned off");
        let ok = true;
        for sub in ["ops", "books"] {
            sys.SetTakings(sys.WashMin() - 1);
            let few = CESite.Page(sys, sub, "Watson", "", CESiteConfig.Width());
            sys.SetTakings(sys.WashMin());
            let enough = CESite.Page(sys, sub, "Watson", "", CESiteConfig.Width());
            if this.Offers(few, "wash") || !this.Offers(enough, "wash") { ok = false; }
        }
        sys.Check(ok, "site: laundering is offered from the least the launderer takes");
        sys.Check(Equals(CESite.Sender("The Animals"), "the Animals") && Equals(CESite.Sender("Your runners"), "your runners") && Equals(CESite.Sender("An NCPD sergeant"), "an NCPD sergeant") && Equals(CESite.Sender("Ines Varga"), "Ines Varga"), "site: an offer's sender reads well after 'from'");
        let story = s.storyEnabled;
        s.storyEnabled = false;
        sys.TestControlOf("Badlands", 3);
        let war = CESite.Page(sys, "war", "Watson", "", CESiteConfig.Width());
        s.storyEnabled = story;
        sys.Check(this.Says(war, "The Wraiths in the Badlands") && this.Offers(war, "storm:Badlands"), "site: a stronghold is in the Badlands, not in Badlands");
        sys.Check(CESite.IsOfTheDay("job:0") && CESite.IsOfTheDay("myjob:1") && CESite.IsOfTheDay("accept:0") && CESite.IsOfTheDay("decline:0") && CESite.IsOfTheDay("f:19:jobup:0") && !CESite.IsOfTheDay("sub:jobs") && !CESite.IsOfTheDay("collect"), "site: jobs and offers are only good for the day they were shown");
        this.Wipe(sys);
    }

    // Why a lieutenant is away, on the Crew page and in their own row below it.
    private func TestAway(sys: ref<CrimeEmpireSystem>) -> Void {
        let s = sys.GetSettings();
        let person = s.crewInPerson;
        s.crewInPerson = true;
        this.Wipe(sys);
        sys.SetFact("lvl_kabuki_bd", 1);
        sys.SetFact("crew_brick", 1);
        sys.SetFact("crewback_brick", sys.GetDay() + 3);
        let hurt = CESite.Page(sys, "crew", "Watson", "", CESiteConfig.Width());
        sys.Check(this.Says(hurt, "Laid up") && this.Says(hurt, "laid up"), "site: a hurt lieutenant is laid up");
        sys.SetFact("trouble", 3);
        sys.SetFact("trouble_who", CETrouble.CrewIndex(sys, "brick") + 1);
        let held = CESite.Page(sys, "crew", "Watson", "", CESiteConfig.Width());
        sys.SetFact("trouble", 0);
        sys.SetFact("trouble_who", 0);
        sys.SetFact("trouble_sour_brick", 1);
        let left = CESite.Page(sys, "crew", "Watson", "", CESiteConfig.Width());
        sys.Check(this.Says(held, "Held by a gang") && this.Says(held, "held by a gang") && !this.Says(held, "aid up"), "site: a kidnapped one is held");
        sys.Check(this.Says(left, "Held by a gang") && this.Says(left, "held by a gang") && !this.Says(left, "aid up"), "site: also once V has given up on them");
        sys.SetFact("trouble_sour_brick", 0);
        sys.SetFact("crewout_brick", sys.GetFact("crewback_brick"));
        let lent = CESite.Page(sys, "crew", "Watson", "", CESiteConfig.Width());
        sys.Check(this.Says(lent, "Away, ") && this.Says(lent, "away, ") && !this.Says(lent, "aid up"), "site: one lent to a fixer is away");
        // Posted at a racket that is then switched off in the settings.
        sys.SetFact("crewback_brick", 0);
        sys.SetFact("crewout_brick", 0);
        sys.SetFact("crewpost_brick", sys.BusinessIndex("kabuki_bd") + 1);
        let was = s.RacketOn("kabuki_bd");
        s.SetRacketOn("kabuki_bd", false);
        let post = CESite.Page(sys, "crew", "Watson", "", CESiteConfig.Width());
        s.SetRacketOn("kabuki_bd", was);
        let den = sys.PlaceName("kabuki_bd");
        sys.Check(this.Says(post, "At the " + den + ", switched off") && this.Says(post, "posted at the " + den + ", which is switched off"), "site: one posted at a racket that is switched off is said to be there");
        // City Center has three rackets, none of them V's here.
        let three = CESite.Page(sys, "rackets", "City Center", "", CESiteConfig.Width());
        was = s.RacketOn("dtn_loans");
        s.SetRacketOn("dtn_loans", false);
        let two = CESite.Page(sys, "rackets", "City Center", "", CESiteConfig.Width());
        s.SetRacketOn("dtn_loans", was);
        sys.Check(this.Says(three, "Two thirds of its rackets make it yours") && !this.Says(three, "Its two rackets"), "site: two thirds of three rackets make a district V's");
        sys.Check(this.Says(two, "Its two rackets lock it down together.") && !this.Says(two, "Two thirds"), "site: with one of them switched off, two lock it down");
        this.Wipe(sys);
        s.crewInPerson = person;
    }

    private func Says(page: ref<SiteLayout>, text: String) -> Bool {
        for b in page.blocks {
            for c in b.cells {
                if StrContains(c.text, text) { return true; }
            }
        }
        return false;
    }

    // The page has this button, and it can be pressed.
    private func Offers(page: ref<SiteLayout>, action: String) -> Bool {
        for b in page.blocks {
            for c in b.cells {
                if c.kind == 1 && c.enabled && Equals(c.action, action) { return true; }
            }
        }
        return false;
    }

    // Without an account the site shows nothing, and the fixer's word opens it.
    private func TestFront(sys: ref<CrimeEmpireSystem>) -> Void {
        this.Wipe(sys);
        sys.Check(!CESite.IsMember(sys), "front: nobody has vouched for V, so V has no account");
        let buttons = 0;
        let said = false;
        let listed = false;
        let all = sys.GetBusinesses();
        let header = CESite.GuestHeader(sys, CESiteConfig.Width());
        let front = CESite.Front(sys, CESiteConfig.Width());
        let both: array<ref<SiteLayout>> = [header, front];
        for page in both {
            for b in page.blocks {
                for c in b.cells {
                    if c.kind == 1 { buttons += 1; }
                    if StrContains(c.text, "Rare goods and services") { said = true; }
                    for racket in all {
                        if StrContains(c.text, racket.name) { listed = true; }
                    }
                }
            }
        }
        sys.Check(said && buttons == 0 && !listed && front.Height() > 0.0, "front: what the house says it sells, no listings and nothing to press");
        let storyAnytime = sys.GetSettings().storyAnytime;
        sys.GetSettings().storyAnytime = true;
        sys.AccountTick();
        let text = this.Newest(sys, CEPhoneFeature.Welcome());
        sys.Check(CESite.IsMember(sys) && IsDefined(text) && StrContains(text.text, sys.AccountKey()) && ArraySize(text.replies) == 0, "front: the fixer vouches, and texts V the key");
        sys.AccountTick();
        let texts = 0;
        let inbox = CEPhone.Messages(sys);
        for m in inbox {
            if m.kind == CEPhoneFeature.Welcome() { texts += 1; }
        }
        sys.Check(texts == 1, "front: once");
        this.Wipe(sys);
        sys.SetFact("lvl_kabuki_bd", 1);
        sys.AccountTick();
        sys.Check(CESite.IsMember(sys) && !IsDefined(this.Newest(sys, CEPhoneFeature.Welcome())), "front: an empire from before keeps its account, without the text");
        this.Wipe(sys);
        sys.GetSettings().storyAnytime = storyAnytime;
    }

    private func Newest(sys: ref<CrimeEmpireSystem>, kind: Int32) -> ref<CEMessage> {
        let list = CEPhone.Messages(sys);
        for m in list {
            if m.kind == kind { return m; }
        }
        return null;
    }

    // Facts only: the settings and V's eddies are the runner's business.
    private func Wipe(sys: ref<CrimeEmpireSystem>) -> Void {
        let keys = sys.AllFactKeys();
        for key in keys { sys.SetFact(key, 0); }
    }

    // The world test leaves the empire as it found it: other tests come after it.
    private func Keep(sys: ref<CrimeEmpireSystem>) -> Void {
        ArrayClear(this.m_kept);
        let keys = sys.AllFactKeys();
        for key in keys { ArrayPush(this.m_kept, sys.GetFact(key)); }
    }

    private func PutBack(sys: ref<CrimeEmpireSystem>) -> Void {
        let keys = sys.AllFactKeys();
        let i = 0;
        while i < ArraySize(keys) && i < ArraySize(this.m_kept) {
            sys.SetFact(keys[i], this.m_kept[i]);
            i += 1;
        }
    }

    // The features with rows of their own, whatever V's settings say.
    private func ShowAll(sys: ref<CrimeEmpireSystem>) -> Void {
        let s = sys.GetSettings();
        this.m_bosses = s.rivalBosses;
        this.m_alliances = s.alliances;
        this.m_ties = s.storyTies;
        this.m_fixers = s.fixerMode;
        this.m_relic = s.relicMode;
        this.m_friends = s.friendsOfV;
        s.fixerMode = CEFixerMode.Story;
        s.relicMode = CERelicMode.Full;
        s.friendsOfV = true;
        s.rivalBosses = true;
        s.alliances = true;
        s.storyTies = true;
    }

    private func ShowBack(sys: ref<CrimeEmpireSystem>) -> Void {
        let s = sys.GetSettings();
        s.rivalBosses = this.m_bosses;
        s.alliances = this.m_alliances;
        s.storyTies = this.m_ties;
        s.fixerMode = this.m_fixers;
        s.relicMode = this.m_relic;
        s.friendsOfV = this.m_friends;
    }

    // 0 blank, 1 a first racket, 2 everything V can have, 3 everything going wrong.
    public func Stage(sys: ref<CrimeEmpireSystem>, state: Int32) -> Void {
        let list = sys.GetBusinesses();
        let crew = sys.GetCrew();
        let gangs = sys.GetGangs();
        let day = sys.GetDay();
        this.Wipe(sys);
        if state == 0 { return; }
        sys.SetFact("lvl_kabuki_bd", 1);
        sys.SetTakings(1200);
        if state == 1 {
            sys.SetFact("standing_tyger", 60);   // would sign an alliance
            return;
        }
        for g in gangs { sys.SetFact("standing_" + g.id, state == 2 ? 100 : -100); }
        let features = sys.Features();
        for f in features { f.TestStage(sys, state); }
        let ties = CETies.Table();
        let n = 0;
        while n < ArraySize(ties) {
            // The longest lines come last, so they are the ones shown.
            let place = 1;
            let k = 0;
            while k < ArraySize(ties) {
                if StrLen(ties[k].line) < StrLen(ties[n].line) || (StrLen(ties[k].line) == StrLen(ties[n].line) && k < n) { place += 1; }
                k += 1;
            }
            sys.SetFact("tie_" + ties[n].id, place);
            n += 1;
        }
        sys.SetFact("tie_seq", ArraySize(ties));
        if state == 2 {
            sys.SetFact("ally_tyger", day + 1);
            sys.SetFact("ally_sixth", day + 1);
        }
        for b in list {
            sys.SetFact("lvl_" + b.id, 3);
            sys.SetFact("upg_" + b.id, state == 2 ? 1023 : 0);
            sys.SetFact("posset_" + b.id, 1);
            sys.SetFact("posx_" + b.id, 99999);
        }
        for c in crew { sys.SetFact("crew_" + c.id, 1); }
        for g in gangs { sys.SetFact("press_" + g.id, state == 2 ? 49 : 100); }
        sys.SetTakings(98765432);
        sys.SetClean(98765432);
        sys.SetFact("heat", 100);
        sys.SetFact("stat_earned", 987654321);
        sys.SetFact("rank", 5);
        let slot = 0;
        while slot < CEConfig.OfferSlots() {
            sys.SetFact("offer_" + IntToString(slot), day * 100 + slot + 1 + (state == 2 ? 0 : 3));
            slot += 1;
        }
        CEPhone.SendSilently(sys, CEPhoneFeature.Test(), 0, 0);
        if state == 2 {
            sys.SetFact("war_a", 1);
            sys.SetFact("war_b", 2);
            sys.SetFact("war_end", day + 4);
            sys.SetFact("officials", 7);
            sys.SetFact("wash_amt", 40000);
            sys.SetFact("wash_end", day + 2);
            return;
        }
        let i = 0;
        for b in list {
            if i % 3 == 0 {
                sys.SetFact("held_" + b.id, 1);
                sys.SetFact("worn_" + b.id, 25);
            } else if i % 3 == 1 {
                sys.SetFact("siege_" + b.id, day + 1);
                sys.SetFact("force_" + b.id, 3);
                sys.SetFact("closed_" + b.id, day + 5);
                sys.SetFact("boost_" + b.id, day + 5);
                sys.SetFact("weak_" + b.id, day + 5);
            } else {
                sys.SetFact("threat_" + b.id, day + 3);
            }
            i += 1;
        }
        // All of them at one racket: the longest line of guards there is.
        for c in crew { sys.SetFact("crewpost_" + c.id, 2); }
    }

    // Every page, in every district, with each of those empires, at 100% and at the largest text.
    private func TestFit(sys: ref<CrimeEmpireSystem>) -> Void {
        this.TestFitAt(sys, 1.0);
        this.TestFitAt(sys, 1.15);
    }

    private func TestFitAt(sys: ref<CrimeEmpireSystem>, zoom: Float) -> Void {
        let scale = SiteFit.Scale(SiteFit.UsualRoom(), CESiteConfig.Width(), zoom);
        let width = SiteFit.Width(SiteFit.UsualRoom(), scale);
        let height = SiteFit.Height(SiteFit.UsualRoom(), scale);
        let names: array<String> = ["a blank empire", "a first racket", "everything V can have", "everything going wrong"];
        let districts = sys.GetDistricts();
        let story = sys.GetSettings().storyEnabled;
        this.ShowAll(sys);
        let state = 0;
        while state < 4 {
            this.Stage(sys, state);
            sys.GetSettings().storyEnabled = true;
            sys.SetFact("story", state + 1);
            sys.SetFact("story_step", state > 0 ? 1 : 0);
            sys.SetFact("story_g", 1);
            let fault = "";
            let pages = 0;
            let tabs = CESite.Tabs();
            for tab in tabs {
                let subs = CESite.Subs(tab);
                for sub in subs {
                    let header = CESite.Header(sys, sub, width);
                    let room = CESite.Room(sys, header, height);
                    let wrong = header.Faults(height);
                    if Equals(wrong, "") && room < 200.0 { wrong = "the header leaves only " + IntToString(RoundF(room)); }
                    if !Equals(wrong, "") && Equals(fault, "") { fault = ": " + sub + ", header, " + wrong; }
                    let picks = Equals(sub, "rackets") || Equals(sub, "fitout");
                    let i = 0;
                    while i < (picks ? ArraySize(districts) : 1) {
                        let page = CESite.Page(sys, sub, districts[i], "", width);
                        wrong = page.Faults(room);
                        if !Equals(wrong, "") && Equals(fault, "") { fault = ": " + sub + ", " + districts[i] + ", " + wrong; }
                        pages += 1;
                        i += 1;
                    }
                }
            }
            sys.Check(Equals(fault, ""), "site: " + IntToString(pages) + " pages fit at " + IntToString(RoundF(zoom * 100.0)) + "% with " + names[state] + fault);
            state += 1;
        }
        sys.GetSettings().storyEnabled = story;
        this.ShowBack(sys);
    }

    // The site through the browser of the computers in and around V's home in
    // Megabuilding H10, up to four: their screens differ in shape.
    @if(ModuleExists("Codeware"))
    private func RunComputer(t: ref<CrimeEmpireTest>) -> Void {
        if t.Phase() == 0 {
            ArrayClear(this.m_visited);
            this.m_opened = 0;
            t.Enter(1);
            t.MoveTo(new Vector4(-1380.0, 1274.0, 123.1, 1.0));
            return;
        }
        let screen = t.Computer(60.0, this.m_visited);
        let owner = IsDefined(screen) ? screen.GetOwnerEntity() as Computer : null;
        let seen = ArraySize(this.m_visited);
        if t.Phase() == 1 {
            if t.Time() < 6.0 || (!IsDefined(owner) && seen == 0 && t.Time() < 30.0) { return; }
            if !IsDefined(owner) || seen >= 4 {
                t.Expect(this.m_opened >= 2, "computer: the site was opened on " + IntToString(this.m_opened) + ", the desk one and the wide one");
                t.Next();
                return;
            }
            let at = owner.GetWorldPosition();
            t.Say("INFO  computer " + IntToString(seen + 1) + ": at " + FloatToString(at.X) + ", " + FloatToString(at.Y) + ", " + FloatToString(at.Z));
            owner.CrimeEmpireZoom(true);
            // As its start page: the browser goes back to that whenever the screen
            // refreshes and a page from Browser Extension is showing.
            screen.RequestMenuButtonWidgetsUpdate();
            screen.GetMainLayoutController().ShowInternet(CrimeEmpirePage.Address());
            t.Enter(2);
            return;
        }
        if t.Phase() == 2 {
            if t.Time() < 7.0 { return; }
            let browser = t.Browser(owner);
            let page = IsDefined(browser) ? browser.CrimeEmpirePage() : null;
            let name = "computer " + IntToString(seen + 1) + ": ";
            // An aquarium is one too, without a browser.
            if !IsDefined(page) { t.Say("INFO  " + name + "no browser"); }
            if IsDefined(page) {
                this.m_opened += 1;
                screen.GetMainLayoutController().HideScreenSaver();
                screen.RequestMenuButtonWidgetsUpdate();
                page.LogFrame();
                t.Expect(page.Risen() == SiteFit.UsualRise(), name + "it begins right under the computer's tabs (" + IntToString(RoundF(page.Risen())) + " up)");
            }
            t.ShotNow("computer" + IntToString(seen + 1));
            t.Enter(3);
            return;
        }
        if IsDefined(owner) {
            owner.CrimeEmpireZoom(false);
            ArrayPush(this.m_visited, owner.GetEntityID());
        }
        t.Enter(1);
    }

    // ---- on screen ----------------------------------------------------------------

    @if(ModuleExists("Codeware"))
    public func AutoTest(t: ref<CrimeEmpireTest>, name: String, player: ref<PlayerPuppet>) -> Bool {
        if Equals(name, "site.computer.world") { this.RunComputer(t); return true; }
        if !Equals(name, "site.look.world") { return false; }
        let sys = t.Empire();
        if t.Phase() == 0 {
            ArrayClear(this.m_pages);
            let tabs = CESite.Tabs();
            for tab in tabs {
                let subs = CESite.Subs(tab);
                for sub in subs { ArrayPush(this.m_pages, sub); }
            }
            this.Keep(sys);
            this.ShowAll(sys);
            this.Stage(sys, 2);
            this.m_page = new CrimeEmpirePage();
            // The whole page on a 1080p screen; what is measured is in the page's own units.
            this.m_root = this.m_page.Build(player.GetGame(), CESiteConfig.Width(), CESiteConfig.Height(), 0.8);
            let window = GameInstance.GetInkSystem().GetLayer(n"inkHUDLayer").GetVirtualWindow();
            this.m_root.Reparent(window);
            this.m_screen = 0;
            t.Enter(1);
            return true;
        }
        // Even phases draw a screen, odd ones measure it.
        if t.Phase() % 2 == 1 {
            if t.Time() < 0.1 { return true; }
            if ArraySize(this.m_pages) == 0 {
                GameInstance.GetInkSystem().GetLayer(n"inkHUDLayer").GetVirtualWindow().RemoveChild(this.m_root);
                this.m_root = null;
                this.m_page.Close();
                this.m_page = null;
                this.ShowBack(sys);
                this.PutBack(sys);
                t.Next();
                return true;
            }
            if this.m_screen == 0 { this.m_page.Show(this.m_pages[0], "Watson"); } else { this.m_page.Turn(1); }
            this.m_screens = this.m_page.Pages();
            this.m_page.Probe();
            t.Enter(t.Phase() + 1);
            return true;
        }
        if t.Time() < 0.5 { return true; }
        let what = this.m_pages[0] + ", part " + IntToString(this.m_screen + 1) + " of " + IntToString(this.m_screens);
        let wrong = this.m_page.Measured();
        t.Say("INFO  site: " + what + ": " + this.m_page.Closest());
        this.m_page.ProbeDone();
        if this.m_screen > 0 { t.Expect(this.m_page.Offset() > 0.0, "site: " + what + " is scrolled"); }
        t.Expect(Equals(wrong, ""), "site: " + what + " is drawn as measured" + wrong);
        t.ShotNow("site-" + this.m_pages[0] + IntToString(this.m_screen + 1));
        this.m_screen += 1;
        if this.m_screen >= this.m_screens {
            this.m_screen = 0;
            ArrayErase(this.m_pages, 0);
        }
        t.Enter(t.Phase() + 1);
        return true;
    }
}
