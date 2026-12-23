// SiteKit: pages for the computers in Night City, out of ink widgets.
// This file is the measuring half. A page is a SiteLayout: a list of blocks (a
// heading, a row of cells) whose sizes are worked out before anything is drawn,
// so a test can say whether everything fits. View.reds draws one and scrolls it.
// Nothing in SiteKit knows about the mod it is used in.

module SiteKit

public abstract class SiteMetrics {
    public static func Gap() -> Float { return 16.0; }         // between cells
    public static func RowGap() -> Float { return 6.0; }
    public static func Pad() -> Float { return 14.0; }         // left of the first cell
    public static func ButtonHeight() -> Float { return 56.0; }
    public static func ButtonSize() -> Int32 { return 34; }    // letters
    public static func ButtonPad() -> Float { return 44.0; }   // both sides together
}

// Tones: 0 plain, 1 good, 2 warning, 3 bad (as CERow), 4 quiet, 5 heading, 6 neon.
public class SiteCell extends IScriptable {
    public let kind: Int32;       // 0 text, 1 button, 2 bar
    public let text: String;
    public let size: Int32;
    public let tone: Int32;
    public let x: Float;
    public let width: Float;      // 0 until the row is closed: takes what is left
    public let height: Float;
    public let action: String;
    public let enabled: Bool;
    public let selected: Bool;
    public let share: Float;      // how full a bar is, 0 to 1
}

public class SiteBlock extends IScriptable {
    public let cells: array<ref<SiteCell>>;
    public let height: Float;
    public let heading: Bool;
    public let plate: Bool;       // a faint plate behind it
    public let edge: Int32;       // tone of the stripe at its left edge; -1 none

    public static func Row(edge: Int32) -> ref<SiteBlock> {
        let b = new SiteBlock();
        b.plate = true;
        b.edge = edge;
        return b;
    }

    // One without plate or stripe.
    public static func Bare() -> ref<SiteBlock> {
        let b = new SiteBlock();
        b.edge = -1;
        return b;
    }

    // Text in a column; width 0 takes whatever the other cells leave.
    public func Text(text: String, size: Int32, tone: Int32, width: Float) -> ref<SiteBlock> {
        let c = new SiteCell();
        c.text = text;
        c.size = size;
        c.tone = tone;
        c.width = width;
        ArrayPush(this.cells, c);
        return this;
    }

    // As wide as its label.
    public func Button(label: String, action: String, enabled: Bool, selected: Bool) -> ref<SiteBlock> {
        let c = new SiteCell();
        c.kind = 1;
        c.text = label;
        c.size = SiteMetrics.ButtonSize();
        c.action = action;
        c.enabled = enabled;
        c.selected = selected;
        c.width = SiteLayout.ButtonWidth(label);
        c.height = SiteMetrics.ButtonHeight();
        ArrayPush(this.cells, c);
        return this;
    }

    public func Bar(text: String, share: Float, tone: Int32, width: Float) -> ref<SiteBlock> {
        let c = new SiteCell();
        c.kind = 2;
        c.text = text;
        c.size = 30;
        c.share = ClampF(share, 0.0, 1.0);
        c.tone = tone;
        c.width = width;
        c.height = 44.0;
        ArrayPush(this.cells, c);
        return this;
    }

    // What its cells need besides the one that takes the rest.
    public func Taken() -> Float {
        let w = SiteMetrics.Pad();
        for c in this.cells { w += c.width + SiteMetrics.Gap(); }
        return w;
    }

    // Gives the open cell its width, breaks the text and sets the height.
    public func Close(room: Float) -> Void {
        let left = room - this.Taken();
        let x = SiteMetrics.Pad();
        let tall = 0.0;
        for c in this.cells {
            if c.width <= 0.0 { c.width = MaxF(left, 10.0); }
            c.x = x;
            x += c.width + SiteMetrics.Gap();
            if c.kind == 0 { c.height = Cast<Float>(SiteLayout.Lines(c.text, c.size, c.width)) * SiteLayout.LineHeight(c.size); }
            tall = MaxF(tall, c.height);
        }
        this.height = tall + (this.plate ? 12.0 : 4.0);
    }
}

public class SiteLayout extends IScriptable {
    public let blocks: array<ref<SiteBlock>>;
    public let width: Float;

    public static func Of(width: Float) -> ref<SiteLayout> {
        let page = new SiteLayout();
        page.width = width;
        return page;
    }

    public func Height() -> Float {
        let h = 0.0;
        for b in this.blocks { h += b.height + SiteMetrics.RowGap(); }
        return h;
    }

    public func Add(block: ref<SiteBlock>) -> Void {
        block.Close(this.width);
        ArrayPush(this.blocks, block);
    }

    public func Head(title: String, note: String) -> Void {
        let b = SiteBlock.Bare().Text("// " + title, 38, 5, SiteLayout.TextWidth("// " + title, 38) + 20.0).Text(note, 28, 4, 0.0);
        b.heading = true;
        this.Add(b);
    }

    public func Note(text: String, tone: Int32) -> Void { this.Add(SiteBlock.Bare().Text(text, 30, tone, 0.0)); }

    // Buttons side by side, on as many rows as they take.
    public func Buttons(labels: array<String>, actions: array<String>, enabled: array<Bool>, selected: String) -> Void {
        let row: ref<SiteBlock>;
        let i = 0;
        while i < ArraySize(labels) {
            if IsDefined(row) && row.Taken() + SiteLayout.ButtonWidth(labels[i]) + SiteMetrics.Gap() > this.width {
                this.Add(row);
                row = null;
            }
            if !IsDefined(row) { row = SiteBlock.Bare(); }
            row.Button(labels[i], actions[i], enabled[i], StrLen(selected) > 0 && Equals(actions[i], selected));
            i += 1;
        }
        if IsDefined(row) { this.Add(row); }
    }

    // ---- measuring -------------------------------------------------------------

    // About how wide a text is in the site's font, a little on the safe side.
    // SiteView.Measured() compares it with what the game says.
    public static func TextWidth(text: String, size: Int32) -> Float {
        let w = 0.0;
        let n = StrLen(text);
        let i = 0;
        while i < n {
            let c = StrMid(text, i, 1);
            if StrContains(" .,:;'|!iIjl()[]", c) {
                w += 0.29;
            } else if StrContains("mwMW%", c) {
                w += 0.86;
            } else if !Equals(StrLower(c), c) {
                w += 0.62;
            } else {
                w += 0.54;
            }
            i += 1;
        }
        return w * Cast<Float>(size);
    }

    public static func LineHeight(size: Int32) -> Float { return Cast<Float>(size) * 1.3; }
    public static func ButtonWidth(label: String) -> Float { return SiteLayout.TextWidth(label, SiteMetrics.ButtonSize()) + SiteMetrics.ButtonPad(); }

    // How many lines it takes in a column, breaking between words.
    public static func Lines(text: String, size: Int32, width: Float) -> Int32 {
        if SiteLayout.TextWidth(text, size) <= width { return 1; }
        let lines = 1;
        let used = 0.0;
        let words = StrSplit(text, " ");
        let space = SiteLayout.TextWidth(" ", size);
        for word in words {
            let w = SiteLayout.TextWidth(word, size);
            if used > 0.0 && used + space + w > width {
                lines += 1;
                used = w;
            } else {
                used += (used > 0.0 ? space : 0.0) + w;
            }
        }
        return lines;
    }

    // What is wrong with it, "" for nothing. For the tests.
    public func Faults(room: Float) -> String {
        for b in this.blocks {
            let first = ArraySize(b.cells) > 0 ? b.cells[0].text : "";
            if b.height + SiteMetrics.RowGap() > room { return "too tall: " + first; }
            for c in b.cells {
                if c.x + c.width > this.width + 1.0 { return "off the right edge: " + c.text; }
                if c.kind == 1 && StrLen(c.text) == 0 { return "a button without a label: " + c.action; }
                if c.kind == 1 && StrLen(c.action) == 0 { return "a button that does nothing: " + c.text; }
                if c.kind != 1 && !b.heading && StrLen(c.text) > 0 && c.width < 100.0 { return "no room for: " + c.text; }
                if c.kind == 0 {
                    let words = StrSplit(c.text, " ");
                    for word in words {
                        if SiteLayout.TextWidth(word, c.size) > c.width { return "a word wider than its column: " + word; }
                    }
                }
            }
        }
        return "";
    }
}
