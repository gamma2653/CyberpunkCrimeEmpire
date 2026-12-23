// Crime Empire: the dark-net site on V's computer, through Browser Extension.
// Address NETdir://endersite.net. SitePages.reds says what is on each page and Layout.reds
// how it fits; this file draws it with ink widgets and hands button presses to CrimeEmpireSystem.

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

public class CrimeEmpireFrameCallback extends DelayCallback {
    public let page: wref<CrimeEmpirePage>;

    public func Call() -> Void {
        if IsDefined(this.page) { this.page.LogFrame(); }
    }
}

public class CrimeEmpirePage extends IScriptable {
    private let m_game: GameInstance;
    private let m_root: ref<inkCanvas>;
    private let m_body: ref<inkCanvas>;
    private let m_sub: String = "ops";
    private let m_district: String = "Watson";   // picked on the pages with a district picker
    private let m_selected: String;              // racket picked on the fit-out page
    private let m_screen: Int32;                 // of a page too long for one
    private let m_y: Float;                      // where the next block goes
    private let m_drawn: array<ref<CECell>>;     // what the last Refresh drew, for the tests
    private let m_probes: array<ref<inkText>>;

    public static func Address() -> String { return "NETdir://endersite.net"; }

    // ---- style -----------------------------------------------------------

    private static func Font() -> String { return "base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily"; }
    // A plain black market with a little neon.
    private static func Tone(tone: Int32) -> HDRColor {
        if tone == 1 { return new HDRColor(0.35, 1.0, 0.55, 1.0); }        // good: phosphor green
        if tone == 2 { return new HDRColor(1.1192, 0.8441, 0.2565, 1.0); } // warning
        if tone == 3 { return new HDRColor(1.1761, 0.3809, 0.3476, 1.0); } // bad
        if tone == 4 { return new HDRColor(0.46, 0.5, 0.52, 1.0); }        // quiet
        if tone == 5 { return new HDRColor(1.1761, 0.3809, 0.3476, 1.0); } // headings
        if tone == 6 { return new HDRColor(0.3686, 0.9647, 1.1888, 1.0); } // neon
        return new HDRColor(0.82, 0.86, 0.84, 1.0);
    }
    private static func Dark() -> HDRColor { return new HDRColor(0.008, 0.012, 0.014, 1.0); }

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

        this.m_body = new inkCanvas();
        this.m_body.SetSize(new Vector2(CESiteConfig.Width(), CESiteConfig.Height()));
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
        let frame = new CrimeEmpireFrameCallback();
        frame.page = this;
        GameInstance.GetDelaySystem(game).DelayCallback(frame, 1.0, false);
        return this.m_root;
    }

    // The page to show, for the tests.
    public func Open(sub: String, district: String, screen: Int32) -> Int32 {
        this.m_sub = sub;
        this.m_district = district;
        this.m_screen = screen;
        this.Refresh();
        let system = CrimeEmpireSystem.GetInstance(this.m_game);
        let page = CESite.Page(system, sub, district, this.m_selected);
        let starts = page.Split(CESite.Room(system, CESite.Header(system, sub)));
        return ArraySize(starts);
    }

    public func Refresh() -> Void {
        if !IsDefined(this.m_body) { return; }
        this.m_body.RemoveAllChildren();
        this.m_y = 0.0;
        ArrayClear(this.m_drawn);
        ArrayClear(this.m_probes);

        let system = CrimeEmpireSystem.GetInstance(this.m_game);
        if !IsDefined(system) || !system.InSession() {
            let lost = new CELayout();
            lost.Add(CEBlock.Bare().Text("ENDERSITÉ", 72, 5, 520.0));
            lost.Note("Connection refused.", 4);
            this.DrawBlocks(lost, 0, ArraySize(lost.blocks));
            return;
        }

        let header = CESite.Header(system, this.m_sub);
        let page = CESite.Page(system, this.m_sub, this.m_district, this.m_selected);
        let starts = page.Split(CESite.Room(system, header));
        let screens = ArraySize(starts);
        this.m_screen = Clamp(this.m_screen, 0, screens - 1);

        this.DrawBlocks(header, 0, ArraySize(header.blocks));
        this.Rule(0.0, this.m_y, CESiteConfig.Width(), 2.0, 5, 0.6);
        this.m_y += 10.0;
        this.DrawBlocks(page, starts[this.m_screen], this.m_screen + 1 < screens ? starts[this.m_screen + 1] : ArraySize(page.blocks));

        let footer = CESite.Footer(system, this.m_screen, screens);
        this.m_y = CESiteConfig.Height() - CESite.Height(footer);
        this.DrawBlocks(footer, 0, ArraySize(footer.blocks));
        this.Corners();
    }

    // ---- measuring, for the tests ------------------------------------------------

    // Draws every text once more, next to invisible and free to be as wide as it likes.
    public func Probe() -> Void {
        for c in this.m_drawn {
            let t = new inkText();
            t.SetText(c.text);
            t.SetFontFamily(CrimeEmpirePage.Font());
            t.SetFontStyle(c.kind == 1 ? n"Semi-Bold" : n"Medium");
            t.SetFontSize(c.size);
            t.SetFitToContent(true);
            t.SetOpacity(0.01);
            t.SetAnchor(inkEAnchor.TopLeft);
            t.Reparent(this.m_body);
            ArrayPush(this.m_probes, t);
        }
    }

    // A moment later: what is wider than its place, "" for nothing.
    public func Measured() -> String {
        let i = 0;
        let seen = 0;
        while i < ArraySize(this.m_probes) {
            let c = this.m_drawn[i];
            let real = this.m_probes[i].GetDesiredWidth();
            if real > 0.0 { seen += 1; }
            // One line has its column; several were broken by the estimate.
            let room = c.width;
            if c.kind == 1 { room = c.width - 16.0; }
            if c.kind == 2 { room = c.width - 28.0; }
            if c.kind == 0 && CELayout.Lines(c.text, c.size, c.width) > 1 { room = CELayout.TextWidth(c.text, c.size); }
            if real > room + 1.0 { return ": " + IntToString(RoundF(real)) + " in " + IntToString(RoundF(room)) + ", " + c.text; }
            i += 1;
        }
        return seen > 0 ? "" : ": nothing could be measured";
    }

    // How near the estimate came to the real width, at its worst.
    public func Closest() -> String {
        let most = 0.0;
        let text = "";
        let i = 0;
        while i < ArraySize(this.m_probes) {
            let c = this.m_drawn[i];
            let guess = CELayout.TextWidth(c.text, c.size);
            if guess > 0.0 && this.m_probes[i].GetDesiredWidth() / guess > most {
                most = this.m_probes[i].GetDesiredWidth() / guess;
                text = c.text;
            }
            i += 1;
        }
        return "at most " + IntToString(RoundF(most * 100.0)) + "% of the estimate (" + text + ")";
    }

    // The browser's own frame, for the log: the page is drawn to a fixed size.
    public func LogFrame() -> Void {
        let system = CrimeEmpireSystem.GetInstance(this.m_game);
        if !IsDefined(this.m_root) || !IsDefined(system) { return; }
        let parent = this.m_root.GetParentWidget();
        if !IsDefined(parent) { return; }
        let size = parent.GetSize();
        let want = parent.GetDesiredSize();
        system.Debug("the browser's page frame is " + FloatToString(size.X) + " x " + FloatToString(size.Y) + ", wants " + FloatToString(want.X) + " x " + FloatToString(want.Y));
    }

    // ---- drawing --------------------------------------------------------------

    private func DrawBlocks(page: ref<CELayout>, first: Int32, end: Int32) -> Void {
        let i = first;
        while i < end {
            this.DrawBlock(page.blocks[i]);
            i += 1;
        }
    }

    private func DrawBlock(b: ref<CEBlock>) -> Void {
        if b.plate {
            this.Rule(0.0, this.m_y, CESiteConfig.Width(), b.height, b.edge, 0.06);
            this.Rule(0.0, this.m_y, 5.0, b.height, b.edge, 0.9);
        }
        for c in b.cells {
            ArrayPush(this.m_drawn, c);
            let top = this.m_y + (b.height - c.height) / 2.0;
            if c.kind == 1 {
                this.DrawButton(c, top);
            } else if c.kind == 2 {
                this.DrawBar(c, top);
            } else if StrLen(c.text) > 0 {
                // The title: a cheap relay, so its colours have come apart.
                if c.size >= 72 {
                    this.DrawText(c.text, c.size, 6, c.x - 5.0, top + 2.0, c.width, c.height).SetOpacity(0.55);
                    this.DrawText(c.text, c.size, 2, c.x + 5.0, top - 2.0, c.width, c.height).SetOpacity(0.35);
                }
                this.DrawText(c.text, c.size, c.tone, c.x, top, c.width, c.height);
            }
        }
        if b.heading { this.Rule(0.0, this.m_y + b.height, CESiteConfig.Width(), 1.5, 4, 0.5); }
        this.m_y += b.height + CESiteConfig.RowGap();
    }

    // Small neon brackets in the corners of the page.
    private func Corners() -> Void {
        let w = CESiteConfig.Width() + 24.0;
        let h = CESiteConfig.Height() + 16.0;
        this.Rule(-24.0, -16.0, 60.0, 3.0, 6, 0.8);
        this.Rule(-24.0, -16.0, 3.0, 40.0, 6, 0.8);
        this.Rule(w - 60.0, h - 3.0, 60.0, 3.0, 2, 0.8);
        this.Rule(w - 3.0, h - 40.0, 3.0, 40.0, 2, 0.8);
    }

    private func Rule(x: Float, y: Float, width: Float, height: Float, tone: Int32, opacity: Float) -> Void {
        let r = new inkRectangle();
        r.SetAnchor(inkEAnchor.TopLeft);
        r.SetMargin(new inkMargin(x, y, 0.0, 0.0));
        r.SetSize(new Vector2(width, height));
        r.SetTintColor(CrimeEmpirePage.Tone(tone));
        r.SetOpacity(opacity);
        r.Reparent(this.m_body);
    }

    private func DrawText(text: String, size: Int32, tone: Int32, x: Float, y: Float, width: Float, height: Float) -> ref<inkText> {
        let t = new inkText();
        t.SetText(text);
        t.SetFontFamily(CrimeEmpirePage.Font());
        t.SetFontStyle(n"Medium");
        t.SetFontSize(size);
        t.SetTintColor(CrimeEmpirePage.Tone(tone));
        t.SetAnchor(inkEAnchor.TopLeft);
        t.SetMargin(new inkMargin(x, y, 0.0, 0.0));
        t.SetSize(new Vector2(width, height));
        t.SetVerticalAlignment(textVerticalAlignment.Center);
        t.SetWrapping(true, width);
        t.Reparent(this.m_body);
        return t;
    }

    private func DrawBar(c: ref<CECell>, top: Float) -> Void {
        this.Rule(c.x, top, c.width, c.height, 4, 0.25);
        this.Rule(c.x, top, c.width * c.share, c.height, c.tone, 0.7);
        this.DrawText(c.text, c.size, 0, c.x + 14.0, top, c.width - 28.0, c.height);
    }

    private func DrawButton(c: ref<CECell>, top: Float) -> Void {
        let tone = c.enabled ? 6 : 4;
        let button = new inkCanvas();
        button.SetName(StringToName(c.action));
        button.SetAnchor(inkEAnchor.TopLeft);
        button.SetSize(new Vector2(c.width, c.height));
        button.SetMargin(new inkMargin(c.x, top, 0.0, 0.0));
        button.Reparent(this.m_body);

        let frame = new inkRectangle();
        frame.SetName(n"bg");
        frame.SetAnchor(inkEAnchor.Fill);
        frame.SetTintColor(CrimeEmpirePage.Tone(tone));
        frame.SetOpacity(c.selected ? 0.45 : 0.12);
        frame.Reparent(button);

        // An underline marks what can be pressed, brighter where V is.
        let line = new inkRectangle();
        line.SetAnchor(inkEAnchor.TopLeft);
        line.SetMargin(new inkMargin(0.0, c.height - 3.0, 0.0, 0.0));
        line.SetSize(new Vector2(c.width, 3.0));
        line.SetTintColor(CrimeEmpirePage.Tone(c.selected ? 2 : tone));
        line.SetOpacity(c.enabled ? 0.9 : 0.3);
        line.Reparent(button);

        let text = new inkText();
        text.SetText(c.text);
        text.SetFontFamily(CrimeEmpirePage.Font());
        text.SetFontStyle(n"Semi-Bold");
        text.SetFontSize(c.size);
        text.SetTintColor(CrimeEmpirePage.Tone(tone));
        text.SetAnchor(inkEAnchor.Centered);
        text.SetAnchorPoint(new Vector2(0.5, 0.5));
        text.Reparent(button);

        if c.enabled {
            button.SetInteractive(true);
            button.RegisterToCallback(n"OnRelease", this, n"OnButtonRelease");
            button.RegisterToCallback(n"OnHoverOver", this, n"OnButtonHoverOver");
            button.RegisterToCallback(n"OnHoverOut", this, n"OnButtonHoverOut");
        }
    }

    private func IsSelected(action: String) -> Bool {
        return Equals(action, "sub:" + this.m_sub) || Equals(action, "tab:" + CESite.TabOf(this.m_sub)) || Equals(action, "district:" + this.m_district)
            || Equals(action, "sel:" + CESite.Picked(CrimeEmpireSystem.GetInstance(this.m_game), this.m_district, this.m_selected));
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
            let selected = this.IsSelected(NameToString(button.GetName()));
            if IsDefined(frame) { frame.SetOpacity(selected ? 0.45 : 0.12); }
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
            let subs = CESite.Subs(StrAfterFirst(action, "tab:"));
            this.m_sub = subs[0];
            this.m_screen = 0;
        } else if StrBeginsWith(action, "sub:") {
            this.m_sub = StrAfterFirst(action, "sub:");
            this.m_screen = 0;
        } else if StrBeginsWith(action, "screen:") {
            this.m_screen = StringToInt(StrAfterFirst(action, "screen:"));
        } else if StrBeginsWith(action, "go:") {
            this.m_district = StrAfterFirst(action, "go:");
            this.m_sub = "rackets";
            this.m_screen = 0;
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
            this.m_screen = 0;
        } else if StrBeginsWith(action, "back:") {
            system.BackGang(StrAfterFirst(action, "back:"));
        } else if Equals(action, "armboth") {
            system.ArmBothSides();
        } else if StrBeginsWith(action, "storm:") {
            system.StartStronghold(StrAfterFirst(action, "storm:"));
        } else if Equals(action, "unstorm") {
            system.CancelStronghold();
        } else if StrBeginsWith(action, "sel:") {
            this.m_selected = StrAfterFirst(action, "sel:");
            this.m_screen = 0;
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
