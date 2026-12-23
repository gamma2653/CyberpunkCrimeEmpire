// Crime Empire: how a page of the site is laid out. A page is a list of blocks
// (a heading, a row of cells) with their sizes worked out before anything is
// drawn, so it can be split to fit the screen and checked by a test.
// SitePages.reds writes the pages, Site.reds draws them.

module CrimeEmpire

public abstract class CESiteConfig {
    // The page, in its own units. At the default site size this is about
    // 3,520 x 1,790 of the browser's.
    public static func Width() -> Float { return 2200.0; }
    public static func Height() -> Float { return 1120.0; }
    public static func Gap() -> Float { return 16.0; }         // between cells
    public static func RowGap() -> Float { return 6.0; }
    public static func Pad() -> Float { return 14.0; }         // left of the first cell
    public static func ButtonHeight() -> Float { return 56.0; }
    public static func ButtonSize() -> Int32 { return 34; }    // letters
    public static func ButtonPad() -> Float { return 44.0; }   // both sides together
    public static func LeastFill() -> Float { return 420.0; }  // a row's main text never gets less
    public static func MaxAlerts() -> Int32 { return 2; }      // at the top of every page; Home lists them all
}

// Tones: 0 plain, 1 good, 2 warning, 3 bad (as CERow), 4 quiet, 5 heading, 6 neon.
public class CECell extends IScriptable {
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

public class CEBlock extends IScriptable {
    public let cells: array<ref<CECell>>;
    public let height: Float;
    public let heading: Bool;
    public let plate: Bool;       // a faint plate behind it
    public let edge: Int32;       // tone of the stripe at its left edge; -1 none
    public let keep: Bool;        // stays on the same page as the next one

    public static func Row(edge: Int32) -> ref<CEBlock> {
        let b = new CEBlock();
        b.plate = true;
        b.edge = edge;
        return b;
    }

    // One without plate or stripe.
    public static func Bare() -> ref<CEBlock> {
        let b = new CEBlock();
        b.edge = -1;
        return b;
    }

    public func Keep() -> ref<CEBlock> {
        this.keep = true;
        return this;
    }

    // Text in a column; width 0 takes whatever the other cells leave.
    public func Text(text: String, size: Int32, tone: Int32, width: Float) -> ref<CEBlock> {
        let c = new CECell();
        c.text = text;
        c.size = size;
        c.tone = tone;
        c.width = width;
        ArrayPush(this.cells, c);
        return this;
    }

    // As wide as its label.
    public func Button(label: String, action: String, enabled: Bool, selected: Bool) -> ref<CEBlock> {
        let c = new CECell();
        c.kind = 1;
        c.text = label;
        c.size = CESiteConfig.ButtonSize();
        c.action = action;
        c.enabled = enabled;
        c.selected = selected;
        c.width = CELayout.ButtonWidth(label);
        c.height = CESiteConfig.ButtonHeight();
        ArrayPush(this.cells, c);
        return this;
    }

    public func Bar(text: String, share: Float, tone: Int32, width: Float) -> ref<CEBlock> {
        let c = new CECell();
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
        let w = CESiteConfig.Pad();
        for c in this.cells { w += c.width + CESiteConfig.Gap(); }
        return w;
    }

    // Gives the open cell its width, breaks the text and sets the height.
    public func Close() -> Void {
        let left = CESiteConfig.Width() - this.Taken();
        let x = CESiteConfig.Pad();
        let tall = 0.0;
        for c in this.cells {
            if c.width <= 0.0 { c.width = MaxF(left, 10.0); }
            c.x = x;
            x += c.width + CESiteConfig.Gap();
            if c.kind == 0 { c.height = Cast<Float>(CELayout.Lines(c.text, c.size, c.width)) * CELayout.LineHeight(c.size); }
            tall = MaxF(tall, c.height);
        }
        this.height = tall + (this.plate ? 12.0 : 4.0);
    }
}

public class CELayout extends IScriptable {
    public let blocks: array<ref<CEBlock>>;

    public func Add(block: ref<CEBlock>) -> Void {
        block.Close();
        ArrayPush(this.blocks, block);
    }

    public func Head(title: String, note: String) -> Void {
        let b = CEBlock.Bare().Text("// " + title, 38, 5, CELayout.TextWidth("// " + title, 38) + 20.0).Text(note, 28, 4, 0.0);
        b.heading = true;
        b.keep = true;
        this.Add(b);
    }

    public func Note(text: String, tone: Int32) -> Void { this.Add(CEBlock.Bare().Text(text, 30, tone, 0.0)); }

    // Buttons side by side, on as many rows as they take.
    public func Buttons(labels: array<String>, actions: array<String>, enabled: array<Bool>, selected: String, keep: Bool) -> Void {
        let row: ref<CEBlock>;
        let i = 0;
        while i < ArraySize(labels) {
            if IsDefined(row) && row.Taken() + CELayout.ButtonWidth(labels[i]) + CESiteConfig.Gap() > CESiteConfig.Width() {
                row.keep = keep;
                this.Add(row);
                row = null;
            }
            if !IsDefined(row) { row = CEBlock.Bare(); }
            row.Button(labels[i], actions[i], enabled[i], StrLen(selected) > 0 && Equals(actions[i], selected));
            i += 1;
        }
        if IsDefined(row) {
            row.keep = keep;
            this.Add(row);
        }
    }

    // Splits the blocks over screens of this height: the index of each screen's
    // first block. A block that is kept with the next moves along with it.
    public func Split(room: Float) -> array<Int32> {
        let starts: array<Int32> = [0];
        let used = 0.0;
        let i = 0;
        while i < ArraySize(this.blocks) {
            // Everything from here that has to stay together.
            let last = i;
            let need = this.blocks[i].height + CESiteConfig.RowGap();
            while last + 1 < ArraySize(this.blocks) && this.blocks[last].keep {
                last += 1;
                need += this.blocks[last].height + CESiteConfig.RowGap();
            }
            if used > 0.0 && used + need > room {
                ArrayPush(starts, i);
                used = 0.0;
            }
            used += need;
            i = last + 1;
        }
        return starts;
    }

    // ---- measuring -------------------------------------------------------------

    // About how wide a text is in the site's font, a little on the safe side.
    // site.look.world compares it with what the game says.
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
    public static func ButtonWidth(label: String) -> Float { return CELayout.TextWidth(label, CESiteConfig.ButtonSize()) + CESiteConfig.ButtonPad(); }

    // How many lines it takes in a column, breaking between words.
    public static func Lines(text: String, size: Int32, width: Float) -> Int32 {
        if CELayout.TextWidth(text, size) <= width { return 1; }
        let lines = 1;
        let used = 0.0;
        let words = StrSplit(text, " ");
        let space = CELayout.TextWidth(" ", size);
        for word in words {
            let w = CELayout.TextWidth(word, size);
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
            if b.height + CESiteConfig.RowGap() > room { return "too tall: " + first; }
            for c in b.cells {
                if c.x + c.width > CESiteConfig.Width() + 1.0 { return "off the right edge: " + c.text; }
                if c.kind == 1 && StrLen(c.text) == 0 { return "a button without a label: " + c.action; }
                if c.kind == 1 && StrLen(c.action) == 0 { return "a button that does nothing: " + c.text; }
                if c.kind != 1 && !b.heading && StrLen(c.text) > 0 && c.width < 100.0 { return "no room for: " + c.text; }
                if c.kind == 0 {
                    let words = StrSplit(c.text, " ");
                    for word in words {
                        if CELayout.TextWidth(word, c.size) > c.width { return "a word wider than its column: " + word; }
                    }
                }
            }
        }
        // Nothing may be lost or run over between the screens.
        let starts = this.Split(room);
        let s = 0;
        while s < ArraySize(starts) {
            let end = s + 1 < ArraySize(starts) ? starts[s + 1] : ArraySize(this.blocks);
            let used = 0.0;
            let i = starts[s];
            while i < end {
                used += this.blocks[i].height + CESiteConfig.RowGap();
                i += 1;
            }
            if used > room + 1.0 { return "screen " + IntToString(s + 1) + " runs over"; }
            if end > 0 && end < ArraySize(this.blocks) && this.blocks[end - 1].keep { return "a heading left at the foot of screen " + IntToString(s + 1); }
            s += 1;
        }
        return "";
    }
}
