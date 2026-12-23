// SiteKit, the drawing half: a page with a header and a footer that stay, and a
// body that scrolls between them with the mouse wheel. Extend SiteView, say what
// is in the three parts and what a button does; see "SiteKit" in docs/DEVELOPMENT.md.

module SiteKit

// Rebuilds the page one frame after a click, so the clicked widget is not
// removed while its own callback is still running.
public class SiteRefresh extends DelayCallback {
    public let view: wref<SiteView>;

    public func Call() -> Void { if IsDefined(this.view) { this.view.Refresh(); } }
}

public class SiteFrameReport extends DelayCallback {
    public let view: wref<SiteView>;

    public func Call() -> Void { if IsDefined(this.view) { this.view.LogFrame(); } }
}

// The wheel, W and S, the arrows and the pad's cross are all UI_MoveUp and
// UI_MoveDown (r6/config/inputUserMappings.xml), and come as one press a notch.
public class SiteWheel {
    private let m_view: wref<SiteView>;

    public func Init(view: ref<SiteView>) -> Void { this.m_view = view; }

    protected cb func OnAction(action: ListenerAction, consumer: ListenerActionConsumer) -> Bool {
        if !IsDefined(this.m_view) || !ListenerAction.IsButtonJustPressed(action) { return false; }
        let name = ListenerAction.GetName(action);
        if Equals(name, n"UI_MoveDown") { this.m_view.Scroll(SiteScroll.Notch()); }
        else if Equals(name, n"UI_MoveUp") { this.m_view.Scroll(-SiteScroll.Notch()); }
        return false;
    }
}

// Where the body is, as numbers only.
public abstract class SiteScroll {
    public static func Notch() -> Float { return 130.0; }

    // The furthest it goes: its last line at the foot of the room.
    public static func Limit(tall: Float, room: Float) -> Float { return MaxF(tall - room, 0.0); }

    public static func To(offset: Float, tall: Float, room: Float) -> Float { return ClampF(offset, 0.0, SiteScroll.Limit(tall, room)); }

    // Whether anything of a block is in sight.
    public static func Shows(top: Float, height: Float, offset: Float, room: Float) -> Bool {
        return top + height > offset && top < offset + room;
    }
}

// How large a page is drawn in a browser window of a given size, as numbers only.
// All in the browser's units. The page keeps clear of the edges by these.
public abstract class SiteFit {
    public static func Left() -> Float { return 60.0; }
    public static func Top() -> Float { return 40.0; }
    // Beside the page, in its own units: the scroll bar and the corner mark.
    public static func Beside() -> Float { return 30.0; }
    // The window of V's computer in Megabuilding H10, and what the page takes above it. Used until the real one is known.
    public static func UsualRoom() -> Vector2 { return new Vector2(3138.0, 1240.0 + SiteFit.UsualRise()); }
    // What the address bar takes off the window's height, measured there too.
    public static func Bar() -> Float { return 200.0; }
    // The page begins above its place in the window: over the address bar, which it
    // hides anyway, up to the computer's own tabs (Net, Stock market), whose line
    // is some 220 above it on wide and on ordinary screens alike.
    public static func UsualRise() -> Float { return 180.0; }
    // above: from the top of the screen to where the browser puts the page:
    // 270 on an ordinary one, 552 on a wide one.
    public static func Rise(above: Float) -> Float { return ClampF(above - 80.0, 0.0, SiteFit.UsualRise()); }

    // zoom 1 fits a page this wide; more makes everything larger on a narrower page.
    public static func Scale(room: Vector2, width: Float, zoom: Float) -> Float {
        return ClampF((room.X - SiteFit.Left() - 40.0) / (width + SiteFit.Beside()) * zoom, 0.2, 5.0);
    }
    public static func Width(room: Vector2, scale: Float) -> Float { return (room.X - SiteFit.Left() - 40.0) / scale - SiteFit.Beside(); }
    public static func Height(room: Vector2, scale: Float) -> Float { return (room.Y - SiteFit.Top() - 10.0) / scale - 16.0; }
}

public class SiteFitting extends DelayCallback {
    public let view: wref<SiteView>;

    public func Call() -> Void { if IsDefined(this.view) { this.view.FitWindow(); } }
}

public class SiteView extends IScriptable {
    protected let m_game: GameInstance;
    protected let m_width: Float;
    private let m_height: Float;
    private let m_base: Float;                 // the width it was made for; 0 for a fixed size
    private let m_zoom: Float;
    private let m_rise: Float;                 // how far above its place it begins
    private let m_window: Vector2;             // the room it is fitted to
    private let m_root: ref<inkCanvas>;
    private let m_page: ref<inkCanvas>;        // scaled; everything below is in its units
    private let m_body: ref<inkCanvas>;        // slides
    private let m_thumb: ref<inkRectangle>;
    private let m_into: ref<inkCanvas>;        // where the next thing is drawn
    private let m_wheel: ref<SiteWheel>;
    private let m_player: wref<GameObject>;

    private let m_offset: Float;
    private let m_top: Float;                  // where the body begins
    private let m_room: Float;
    private let m_tall: Float;
    private let m_rows: array<ref<inkCanvas>>; // the body's blocks
    private let m_tops: array<Float>;
    private let m_heights: array<Float>;

    private let m_drawn: array<ref<SiteCell>>; // for Probe()
    private let m_probes: array<ref<inkText>>;
    private let m_probe: ref<inkCanvas>;

    // ---- what a site says -----------------------------------------------------------

    public func Header() -> ref<SiteLayout> { return SiteLayout.Of(this.m_width); }
    public func Body() -> ref<SiteLayout> { return SiteLayout.Of(this.m_width); }
    // long: the body does not fit. Buttons with Up() and Down() turn a page.
    public func Footer(long: Bool) -> ref<SiteLayout> { return SiteLayout.Of(this.m_width); }
    // A button's action. The page is drawn again a moment later.
    public func Pressed(action: String) -> Void {}
    public func IsSelected(action: String) -> Bool { return false; }
    public func Log(text: String) -> Void {}

    // 0 plain, 1 good, 2 warning, 3 bad, 4 quiet, 5 heading, 6 neon.
    public func Tone(tone: Int32) -> HDRColor {
        if tone == 1 { return new HDRColor(0.35, 1.0, 0.55, 1.0); }
        if tone == 2 { return new HDRColor(1.1192, 0.8441, 0.2565, 1.0); }
        if tone == 3 || tone == 5 { return new HDRColor(1.1761, 0.3809, 0.3476, 1.0); }
        if tone == 4 { return new HDRColor(0.46, 0.5, 0.52, 1.0); }
        if tone == 6 { return new HDRColor(0.3686, 0.9647, 1.1888, 1.0); }
        return new HDRColor(0.82, 0.86, 0.84, 1.0);
    }
    public func Dark() -> HDRColor { return new HDRColor(0.008, 0.012, 0.014, 1.0); }
    public func Font() -> String { return "base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily"; }

    public static func Up() -> String { return "sitekit:up"; }
    public static func Down() -> String { return "sitekit:down"; }
    // What the line under the header takes.
    public static func Line() -> Float { return 10.0; }

    // ---- building ---------------------------------------------------------------------

    // A page made for this width in its own units, drawn to fit the browser's window.
    public func BuildToFit(game: GameInstance, width: Float, zoom: Float) -> ref<inkCompoundWidget> {
        this.m_base = width;
        this.m_zoom = zoom;
        this.m_window = SiteFit.UsualRoom();
        this.m_rise = SiteFit.UsualRise();
        let scale = SiteFit.Scale(this.m_window, width, zoom);
        let root = this.Build(game, SiteFit.Width(this.m_window, scale), SiteFit.Height(this.m_window, scale), scale);
        // The window's size is known once the page is in it and laid out, and its
        // place when it has finished opening.
        for wait in [0.05, 0.3, 0.9, 2.0] {
            let fitting = new SiteFitting();
            fitting.view = this;
            GameInstance.GetDelaySystem(game).DelayCallback(fitting, wait, false);
        }
        return root;
    }

    // Reads the window's size, and draws the page again if it is not the one it was drawn for.
    public func FitWindow() -> Void {
        if this.m_base <= 0.0 || !IsDefined(this.m_root) { return; }
        let rise = SiteFit.Rise(this.Above());
        let room = this.Window();
        room.Y += rise;
        if room.X <= 0.0 || (AbsF(rise - this.m_rise) < 2.0 && AbsF(room.X - this.m_window.X) < 2.0 && AbsF(room.Y - this.m_window.Y) < 2.0) { return; }
        this.m_window = room;
        this.m_rise = rise;
        this.PlacePage();
        let scale = SiteFit.Scale(room, this.m_base, this.m_zoom);
        this.m_width = SiteFit.Width(room, scale);
        this.m_height = SiteFit.Height(room, scale);
        this.m_page.SetSize(new Vector2(this.m_width, this.m_height));
        this.m_page.SetScale(new Vector2(scale, scale));
        this.Log("fitted to " + IntToString(RoundF(room.X)) + " x " + IntToString(RoundF(room.Y)) + ": page " + IntToString(RoundF(this.m_width)) + " x " + IntToString(RoundF(this.m_height)) + ", scale " + FloatToString(scale) + ", " + IntToString(RoundF(rise)) + " up");
        this.Refresh();
    }

    public func Risen() -> Float { return this.m_rise; }
    private func PlacePage() -> Void { this.m_page.SetMargin(new inkMargin(SiteFit.Left(), SiteFit.Top() - this.m_rise, 40.0, 40.0)); }

    // From the top of the screen to where the browser puts the page, in the page's
    // units: margins, and frames drawn smaller about their middle. The outermost
    // frame is the screen itself.
    private func Above() -> Float {
        let y = 0.0;
        let scale = 1.0;
        let w = this.m_root.GetParentWidget();
        let i = 0;
        while IsDefined(w) && IsDefined(w.GetParentWidget()) && i < 16 {
            // Read into variables first: a field taken straight off a call is wrong in game.
            let size = w.GetScale();
            let want = w.GetDesiredSize();
            let margin = w.GetMargin();
            let half = size.Y < 0.99 ? want.Y / 2.0 : 0.0;
            y = MaxF(margin.top, 0.0) + half + (y - half) * size.Y;
            scale *= size.Y;
            w = w.GetParentWidget();
            i += 1;
        }
        return scale > 0.01 ? y / scale : 0.0;
    }

    // The nearest thing around the page that has a size, less what lies above the page. 0 when nothing has one yet.
    private func Window() -> Vector2 {
        let above = 0.0;
        let w = this.m_root.GetParentWidget();
        let i = 0;
        while IsDefined(w) && i < 8 {
            let size = w.GetSize();
            if size.X > 400.0 && size.Y > 400.0 { return new Vector2(size.X, size.Y - MaxF(above, SiteFit.Bar())); }
            let margin = w.GetMargin();
            above += MaxF(margin.top, 0.0);
            w = w.GetParentWidget();
            i += 1;
        }
        return new Vector2(0.0, 0.0);
    }

    // A page this large in its own units, drawn at this scale.
    public func Build(game: GameInstance, width: Float, height: Float, scale: Float) -> ref<inkCompoundWidget> {
        this.m_game = game;
        this.m_width = width;
        this.m_height = height;

        this.m_root = new inkCanvas();
        this.m_root.SetName(n"SiteKitRoot");
        this.m_root.SetAnchor(inkEAnchor.Fill);
        let background = new inkRectangle();
        background.SetAnchor(inkEAnchor.Fill);
        background.SetSize(new Vector2(4000.0, 3000.0));
        background.SetTintColor(this.Dark());
        background.Reparent(this.m_root);

        this.m_page = new inkCanvas();
        this.m_page.SetSize(new Vector2(width, height));
        this.m_page.SetAnchor(inkEAnchor.TopLeft);
        this.PlacePage();
        // From the top-left corner: scaling about the centre pushed the page off
        // the left edge on smaller screens.
        this.m_page.SetRenderTransformPivot(new Vector2(0.0, 0.0));
        this.m_page.SetScale(new Vector2(scale, scale));
        this.m_page.Reparent(this.m_root);

        this.Refresh();
        this.m_player = GetPlayer(game);
        if IsDefined(this.m_player) {
            this.m_wheel = new SiteWheel();
            this.m_wheel.Init(this);
            this.m_player.RegisterInputListener(this.m_wheel, n"UI_MoveDown");
            this.m_player.RegisterInputListener(this.m_wheel, n"UI_MoveUp");
        }
        let report = new SiteFrameReport();
        report.view = this;
        GameInstance.GetDelaySystem(game).DelayCallback(report, 1.0, false);
        return this.m_root;
    }

    // Call it when the browser closes or opens another page, or the wheel stays taken.
    public func Close() -> Void {
        if IsDefined(this.m_player) && IsDefined(this.m_wheel) { this.m_player.UnregisterInputListener(this.m_wheel); }
        this.m_wheel = null;
    }

    public func ToTop() -> Void { this.m_offset = 0.0; }

    public func Refresh() -> Void {
        if !IsDefined(this.m_page) { return; }
        this.m_page.RemoveAllChildren();
        ArrayClear(this.m_drawn);
        ArrayClear(this.m_probes);
        ArrayClear(this.m_rows);
        ArrayClear(this.m_tops);
        ArrayClear(this.m_heights);
        this.m_probe = null;
        this.m_thumb = null;

        let header = this.Header();
        let body = this.Body();
        let footer = this.Footer(false);
        this.m_top = header.Height() + SiteView.Line();
        this.m_tall = body.Height();
        let long = this.m_tall > this.m_height - this.m_top - footer.Height();
        if long { footer = this.Footer(true); }
        this.m_room = this.m_height - this.m_top - footer.Height();

        // The page reaches above the background.
        this.m_into = this.m_page;
        this.Cover(-24.0, this.m_height + 20.0);
        // The body lies under the header and the footer, which hide what sticks out.
        this.m_body = this.Canvas(this.m_page, 0.0, this.m_top, this.m_width, this.m_tall);
        let y = 0.0;
        for b in body.blocks {
            this.m_into = this.Canvas(this.m_body, 0.0, y, this.m_width, b.height);
            this.DrawBlock(b, 0.0);
            ArrayPush(this.m_rows, this.m_into);
            ArrayPush(this.m_tops, y);
            ArrayPush(this.m_heights, b.height);
            y += b.height + SiteMetrics.RowGap();
        }
        this.m_into = this.Canvas(this.m_page, 0.0, 0.0, this.m_width, this.m_height);
        this.Cover(-24.0, this.m_top);
        this.Cover(this.m_height - footer.Height(), footer.Height() + 1000.0);
        y = 0.0;
        for b in header.blocks {
            this.DrawBlock(b, y);
            y += b.height + SiteMetrics.RowGap();
        }
        this.Rule(0.0, y, this.m_width, 2.0, 5, 0.6);
        y = this.m_height - footer.Height();
        for b in footer.blocks {
            this.DrawBlock(b, y);
            y += b.height + SiteMetrics.RowGap();
        }
        if long {
            this.Rule(this.m_width + 8.0, this.m_top, 8.0, this.m_room, 4, 0.25);
            this.m_thumb = this.Rule(this.m_width + 8.0, this.m_top, 8.0, MaxF(this.m_room * this.m_room / this.m_tall, 40.0), 6, 0.8);
        }
        this.Corners();
        this.Scroll(0.0);
    }

    // ---- scrolling ----------------------------------------------------------------------

    public func Scroll(by: Float) -> Void {
        if !IsDefined(this.m_body) { return; }
        this.m_offset = SiteScroll.To(this.m_offset + by, this.m_tall, this.m_room);
        this.m_body.SetMargin(new inkMargin(0.0, this.m_top - this.m_offset, 0.0, 0.0));
        let i = 0;
        while i < ArraySize(this.m_rows) {
            // Out of sight is out of reach too: nothing under the header can be pressed.
            this.m_rows[i].SetVisible(SiteScroll.Shows(this.m_tops[i], this.m_heights[i], this.m_offset, this.m_room));
            i += 1;
        }
        let limit = SiteScroll.Limit(this.m_tall, this.m_room);
        if IsDefined(this.m_thumb) && limit > 0.0 {
            let way = this.m_room - MaxF(this.m_room * this.m_room / this.m_tall, 40.0);
            this.m_thumb.SetMargin(new inkMargin(this.m_width + 8.0, this.m_top + way * this.m_offset / limit, 0.0, 0.0));
        }
    }

    public func Offset() -> Float { return this.m_offset; }

    // How many times the room the body takes.
    public func Pages() -> Int32 { return Max(CeilF(this.m_tall / MaxF(this.m_room, 1.0)), 1); }

    public func Turn(pages: Int32) -> Void { this.Scroll(Cast<Float>(pages) * (this.m_room - 60.0)); }

    // ---- measuring, for tests -------------------------------------------------------------

    // Draws every text once more, next to invisible and free to be as wide as it likes.
    public func Probe() -> Void {
        this.m_probe = this.Canvas(this.m_page, 0.0, 0.0, this.m_width, this.m_height);
        for c in this.m_drawn {
            let t = new inkText();
            t.SetText(c.text);
            t.SetFontFamily(this.Font());
            t.SetFontStyle(c.kind == 1 ? n"Semi-Bold" : n"Medium");
            t.SetFontSize(c.size);
            t.SetFitToContent(true);
            t.SetOpacity(0.01);
            t.SetAnchor(inkEAnchor.TopLeft);
            t.Reparent(this.m_probe);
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
            if c.kind == 0 && SiteLayout.Lines(c.text, c.size, c.width) > 1 { room = SiteLayout.TextWidth(c.text, c.size); }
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
            let guess = SiteLayout.TextWidth(c.text, c.size);
            if guess > 0.0 && this.m_probes[i].GetDesiredWidth() / guess > most {
                most = this.m_probes[i].GetDesiredWidth() / guess;
                text = c.text;
            }
            i += 1;
        }
        return "at most " + IntToString(RoundF(most * 100.0)) + "% of the estimate (" + text + ")";
    }

    // They show a little, so not in a picture.
    public func ProbeDone() -> Void {
        if IsDefined(this.m_probe) { this.m_page.RemoveChild(this.m_probe); }
        this.m_probe = null;
        ArrayClear(this.m_probes);
    }

    // The sizes of what the browser puts the page in, up to the top, to see how it was fitted.
    public func LogFrame() -> Void {
        if !IsDefined(this.m_root) { return; }
        let w = this.m_root.GetParentWidget();
        let i = 0;
        while IsDefined(w) && i < 16 {
            let size = w.GetSize();
            let want = w.GetDesiredSize();
            let scale = w.GetScale();
            let margin = w.GetMargin();
            this.Log("frame " + IntToString(i) + " " + NameToString(w.GetName()) + ": " + IntToString(RoundF(size.X)) + " x " + IntToString(RoundF(size.Y))
                + ", wants " + IntToString(RoundF(want.X)) + " x " + IntToString(RoundF(want.Y)) + ", scale " + FloatToString(scale.X) + ", " + IntToString(RoundF(margin.top)) + " from the top");
            w = w.GetParentWidget();
            i += 1;
        }
    }

    // ---- drawing ----------------------------------------------------------------------------

    private func Canvas(parent: ref<inkCompoundWidget>, x: Float, y: Float, width: Float, height: Float) -> ref<inkCanvas> {
        let c = new inkCanvas();
        c.SetAnchor(inkEAnchor.TopLeft);
        c.SetMargin(new inkMargin(x, y, 0.0, 0.0));
        c.SetSize(new Vector2(width, height));
        c.Reparent(parent);
        return c;
    }

    // Plain background over whatever the body has there.
    private func Cover(y: Float, height: Float) -> Void {
        let r = new inkRectangle();
        r.SetAnchor(inkEAnchor.TopLeft);
        // The upper one begins above the page and still ends where it says.
        r.SetMargin(new inkMargin(-60.0, y, 0.0, 0.0));
        r.SetSize(new Vector2(this.m_width + 120.0, y < 0.0 ? height - y : height));
        r.SetTintColor(this.Dark());
        r.Reparent(this.m_into);
    }

    private func DrawBlock(b: ref<SiteBlock>, y: Float) -> Void {
        if b.plate {
            this.Rule(0.0, y, this.m_width, b.height, b.edge, 0.06);
            this.Rule(0.0, y, 5.0, b.height, b.edge, 0.9);
        }
        for c in b.cells {
            ArrayPush(this.m_drawn, c);
            let top = y + (b.height - c.height) / 2.0;
            if c.kind == 1 {
                this.DrawButton(c, top);
            } else if c.kind == 2 {
                this.Rule(c.x, top, c.width, c.height, 4, 0.25);
                this.Rule(c.x, top, c.width * c.share, c.height, c.tone, 0.4);
                this.DrawText(c.text, c.size, 0, c.x + 14.0, top, c.width - 28.0, c.height);
            } else if StrLen(c.text) > 0 {
                // A title: a cheap relay, so its colours have come apart.
                if c.size >= 72 {
                    this.DrawText(c.text, c.size, 6, c.x - 5.0, top + 2.0, c.width, c.height).SetOpacity(0.55);
                    this.DrawText(c.text, c.size, 2, c.x + 5.0, top - 2.0, c.width, c.height).SetOpacity(0.35);
                }
                this.DrawText(c.text, c.size, c.tone, c.x, top, c.width, c.height);
            }
        }
        if b.heading { this.Rule(0.0, y + b.height, this.m_width, 1.5, 4, 0.5); }
    }

    // Small neon brackets in the corners of the page.
    private func Corners() -> Void {
        let w = this.m_width + 24.0;
        let h = this.m_height + 16.0;
        this.Rule(-24.0, -16.0, 60.0, 3.0, 6, 0.8);
        this.Rule(-24.0, -16.0, 3.0, 40.0, 6, 0.8);
        this.Rule(w - 60.0, h - 3.0, 60.0, 3.0, 2, 0.8);
        this.Rule(w - 3.0, h - 40.0, 3.0, 40.0, 2, 0.8);
    }

    private func Rule(x: Float, y: Float, width: Float, height: Float, tone: Int32, opacity: Float) -> ref<inkRectangle> {
        let r = new inkRectangle();
        r.SetAnchor(inkEAnchor.TopLeft);
        r.SetMargin(new inkMargin(x, y, 0.0, 0.0));
        r.SetSize(new Vector2(width, height));
        r.SetTintColor(this.Tone(tone));
        r.SetOpacity(opacity);
        r.Reparent(this.m_into);
        return r;
    }

    private func DrawText(text: String, size: Int32, tone: Int32, x: Float, y: Float, width: Float, height: Float) -> ref<inkText> {
        let t = new inkText();
        t.SetText(text);
        t.SetFontFamily(this.Font());
        t.SetFontStyle(n"Medium");
        t.SetFontSize(size);
        t.SetTintColor(this.Tone(tone));
        t.SetAnchor(inkEAnchor.TopLeft);
        t.SetMargin(new inkMargin(x, y, 0.0, 0.0));
        t.SetSize(new Vector2(width, height));
        t.SetVerticalAlignment(textVerticalAlignment.Center);
        t.SetWrapping(true, width);
        t.Reparent(this.m_into);
        return t;
    }

    private func DrawButton(c: ref<SiteCell>, top: Float) -> Void {
        let tone = c.enabled ? 6 : 4;
        let button = this.Canvas(this.m_into, c.x, top, c.width, c.height);
        button.SetName(StringToName(c.action));

        let frame = new inkRectangle();
        frame.SetName(n"bg");
        frame.SetAnchor(inkEAnchor.Fill);
        frame.SetTintColor(this.Tone(tone));
        frame.SetOpacity(SiteView.Fill(c.selected));
        frame.Reparent(button);

        // An underline marks what can be pressed, brighter where V is.
        let line = new inkRectangle();
        line.SetAnchor(inkEAnchor.TopLeft);
        line.SetMargin(new inkMargin(0.0, c.height - 3.0, 0.0, 0.0));
        line.SetSize(new Vector2(c.width, 3.0));
        line.SetTintColor(this.Tone(c.selected ? 2 : tone));
        line.SetOpacity(c.enabled ? 0.9 : 0.3);
        line.Reparent(button);

        let text = new inkText();
        text.SetText(c.text);
        text.SetFontFamily(this.Font());
        text.SetFontStyle(n"Semi-Bold");
        text.SetFontSize(c.size);
        // Dark on the bright plate of the one V is on.
        text.SetTintColor(c.selected ? this.Dark() : this.Tone(tone));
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

    private static func Fill(selected: Bool) -> Float { return selected ? 0.8 : 0.12; }

    // ---- input ----------------------------------------------------------------------------------

    protected cb func OnButtonHoverOver(e: ref<inkPointerEvent>) -> Bool {
        let button = e.GetCurrentTarget() as inkCompoundWidget;
        if IsDefined(button) && !this.IsSelected(NameToString(button.GetName())) {
            let frame = button.GetWidget(n"bg");
            if IsDefined(frame) { frame.SetOpacity(0.35); }
        }
        return false;
    }

    protected cb func OnButtonHoverOut(e: ref<inkPointerEvent>) -> Bool {
        let button = e.GetCurrentTarget() as inkCompoundWidget;
        if IsDefined(button) {
            let frame = button.GetWidget(n"bg");
            if IsDefined(frame) { frame.SetOpacity(SiteView.Fill(this.IsSelected(NameToString(button.GetName())))); }
        }
        return false;
    }

    protected cb func OnButtonRelease(e: ref<inkPointerEvent>) -> Bool {
        if !e.IsAction(n"click") { return false; }
        let button = e.GetCurrentTarget();
        if !IsDefined(button) { return false; }
        let action = NameToString(button.GetName());
        if Equals(action, SiteView.Up()) { this.Turn(-1); return true; }
        if Equals(action, SiteView.Down()) { this.Turn(1); return true; }

        this.Pressed(action);
        let refresh = new SiteRefresh();
        refresh.view = this;
        GameInstance.GetDelaySystem(this.m_game).DelayCallback(refresh, 0.05, false);
        return true;
    }
}
