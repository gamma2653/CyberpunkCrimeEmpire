// Crime Empire: what people say, as subtitles. A text from a person is split into
// short lines and shown with the game's own subtitles, one after another, once
// nobody else is talking. With Audioware, those that have a recording are heard too
// (Voices.reds). See "What people say" in docs/GUIDE.md.

module CrimeEmpire

public abstract class CEDialogueConfig {
    public static func LineLength() -> Int32 { return 80; }     // characters, before a line is split
    public static func Shortest() -> Float { return 2.0; }      // seconds a line stays at least
    public static func PerCharacter() -> Float { return 0.065; }
    public static func Lead() -> Float { return 0.8; }          // on top, to find the line with your eyes
    public static func Patience() -> Float { return 120.0; }    // seconds a text waits for its turn; then it is a notice after all
    public static func Queue() -> Int32 { return 5; }           // texts that may wait at once
    public static func Beat() -> Float { return 0.25; }         // seconds between two looks
    public static func Remember() -> Int32 { return 24; }       // texts kept as heard: twice the inbox
}

// One subtitle.
public class CELine extends IScriptable {
    public let id: Uint64;        // the same for the same words by the same sender, in every game
    public let speaker: String;
    public let text: String;
    public let marked: String;    // the same with its *stressed words* marked, or ""
    public let seconds: Float;    // from its length, or its share of the recording's
    public let sound: CName;      // the whole text's recording, which starts with its first line
    public let voiced: Bool;      // is part of a recording
}

public abstract class CEDialogue {
    // Notices rather than somebody talking.
    public static func IsPerson(sender: String) -> Bool { return !Equals(sender, "ncpd") && !Equals(sender, "Endersité"); }

    // What the message is, for telling whether V heard it: the slot alone is used again.
    public static func KeyOf(m: ref<CEMessage>) -> String {
        return IntToString(m.kind) + "." + IntToString(m.a) + "." + IntToString(m.seq) + "." + IntToString(m.day);
    }

    public static func Seconds(text: String) -> Float {
        return MaxF(CEDialogueConfig.Lead() + CEDialogueConfig.PerCharacter() * Cast<Float>(StrLen(text)), CEDialogueConfig.Shortest());
    }

    public static func IdOf(sender: String, text: String) -> Uint64 {
        return TDBID.ToNumber(TDBID.Create("CrimeEmpire." + sender + "." + text));
    }

    // A stressed word is written *like this*. Only the subtitles show it, in bold.
    public static func Unmarked(text: String) -> String { return StrReplaceAll(text, "*", ""); }

    public static func Unmark(m: ref<CEMessage>) -> Void {
        if !StrContains(m.text, "*") { return; }
        m.marked = m.text;
        m.text = CEDialogue.Unmarked(m.text);
    }

    // The game draws styles only in a line that is partly in a speaker's mother tongue. This one
    // has no such part.
    public static func Styled(marked: String) -> String {
        let out = "";
        let rest = StrReplaceAll(marked, "\"", "'");
        let bold = false;
        let cut = StrFindFirst(rest, "*");
        while cut >= 0 {
            out += StrLeft(rest, cut) + (bold ? "</>" : "<Rich style=\\\"Bold\\\">");
            bold = !bold;
            rest = StrRight(rest, StrLen(rest) - cut - 1);
            cut = StrFindFirst(rest, "*");
        }
        return "<mothertongue l=\"eng\" m=\"\" b=\"\" a=\"" + out + rest + (bold ? "</>" : "") + "\"/>";
    }

    private static func EndsSentence(written: String) -> Bool {
        let word = CEDialogue.Unmarked(written);
        if Equals(word, "Mr.") || Equals(word, "Ms.") || Equals(word, "Mrs.") || Equals(word, "Dr.") || Equals(word, "St.") { return false; }
        return StrEndsWith(word, ".") || StrEndsWith(word, "!") || StrEndsWith(word, "?");
    }

    // Whole sentences, as many as fit a line. A longer sentence breaks after a comma if it can.
    public static func Split(text: String) -> array<String> {
        let lines: array<String>;
        let line = "";
        let sentence = "";
        let words = StrSplit(text, " ");
        let i = 0;
        while i < ArraySize(words) {
            let word = words[i];
            i += 1;
            if StrLen(word) > 0 {
                if StrLen(sentence) > 0 && StrLen(sentence) + 1 + StrLen(word) > CEDialogueConfig.LineLength() {
                    if StrLen(line) > 0 { ArrayPush(lines, line); line = ""; }
                    let cut = StrFindLast(sentence, ", ");
                    if cut >= CEDialogueConfig.LineLength() / 3 {
                        ArrayPush(lines, StrLeft(sentence, cut + 1));
                        sentence = StrMid(sentence, cut + 2);
                    } else {
                        ArrayPush(lines, sentence);
                        sentence = "";
                    }
                }
                sentence = StrLen(sentence) > 0 ? sentence + " " + word : word;
                if CEDialogue.EndsSentence(word) || i == ArraySize(words) {
                    if StrLen(line) > 0 && StrLen(line) + 1 + StrLen(sentence) > CEDialogueConfig.LineLength() {
                        ArrayPush(lines, line);
                        line = "";
                    }
                    line = StrLen(line) > 0 ? line + " " + sentence : sentence;
                    sentence = "";
                }
            }
        }
        if StrLen(sentence) > 0 { line = StrLen(line) > 0 ? line + " " + sentence : sentence; }
        if StrLen(line) > 0 { ArrayPush(lines, line); }
        return lines;
    }

    public static func Lines(sys: ref<CrimeEmpireSystem>, m: ref<CEMessage>) -> array<ref<CELine>> {
        let out: array<ref<CELine>>;
        let name = CEPhone.SenderName(sys, m.sender);
        CEDialogue.Unmark(m);
        let texts = CEDialogue.Split(StrLen(m.marked) > 0 ? m.marked : m.text);
        let bold = false;
        for written in texts {
            let line = new CELine();
            let text = CEDialogue.Unmarked(written);
            if bold || !Equals(text, written) { line.marked = (bold ? "*" : "") + written; }
            // Stressed words may go on in the next line.
            if (StrLen(written) - StrLen(text)) % 2 == 1 { bold = !bold; }
            line.id = CEDialogue.IdOf(m.sender, text);
            line.speaker = name;
            line.text = text;
            line.seconds = CEDialogue.Seconds(text);
            ArrayPush(out, line);
        }
        CEVoices.Fit(sys, m, out);
        return out;
    }

    public static func Feature(sys: ref<CrimeEmpireSystem>) -> ref<CEDialogueFeature> { return sys.FindFeature(16) as CEDialogueFeature; }

    // Codeware makes the line's number; without it texts stay notices.
    @if(ModuleExists("Codeware"))
    public static func CanNumber() -> Bool { return true; }
    @if(!ModuleExists("Codeware"))
    public static func CanNumber() -> Bool { return false; }
    @if(ModuleExists("Codeware"))
    public static func Number(id: Uint64) -> CRUID { return HashToCRUID(id); }
    @if(!ModuleExists("Codeware"))
    public static func Number(id: Uint64) -> CRUID { let none: CRUID; return none; }

    // The game never takes a line away by itself: whoever shows one hides it.
    public static func Show(game: GameInstance, line: ref<CELine>) -> Void {
        let data: scnDialogLineData;
        data.id = CEDialogue.Number(line.id);
        data.text = StrLen(line.marked) > 0 ? CEDialogue.Styled(line.marked) : line.text;
        data.type = scnDialogLineType.OwnerlessRegular;   // the one type that needs no speaker in the world
        data.speaker = GetPlayer(game);
        data.speakerName = line.speaker;
        data.isPersistent = true;                         // at full opacity
        data.duration = line.seconds;
        GameInstance.GetBlackboardSystem(game).Get(GetAllBlackboardDefs().UIGameData).SetVariant(GetAllBlackboardDefs().UIGameData.ShowDialogLine, ToVariant([data]), true);
    }

    public static func Hide(game: GameInstance, line: ref<CELine>) -> Void {
        GameInstance.GetBlackboardSystem(game).Get(GetAllBlackboardDefs().UIGameData).SetVariant(GetAllBlackboardDefs().UIGameData.HideDialogLine, ToVariant([CEDialogue.Number(line.id)]), true);
    }
}

// Texts waiting to be spoken, and the one being spoken. Nothing of it is saved:
// after a load, a text that still waits for an answer is said again.
public class CEDialogueFeature extends CEFeature {
    private let m_queue: array<String>;      // CEDialogue.KeyOf() of each, first one first
    private let m_slots: array<Int32>;
    private let m_heard: array<String>;
    private let m_aloud: array<String>;      // those V asked to hear, whatever the settings say
    private let m_lines: array<ref<CELine>>; // of the first in the queue, once it has begun
    private let m_next: Int32;
    private let m_showing: ref<CELine>;
    private let m_left: Float;
    private let m_waited: Float;
    private let m_beating: Bool;
    private let m_sinceBeat: Float;
    private let m_screen: wref<SubtitlesGameController>;

    public func Owner() -> Int32 { return 16; }
    public func SetScreen(screen: ref<SubtitlesGameController>) -> Void { this.m_screen = screen; }
    public func Showing() -> ref<CELine> { return this.m_showing; }
    public func IsOnScreen(line: ref<CELine>) -> Bool { return IsDefined(this.m_screen) && this.m_screen.CrimeEmpireHasLine(CEDialogue.Number(line.id)); }

    // Whether there can be subtitles at all.
    public func CanShow() -> Bool { return CEDialogue.CanNumber() && !(IsDefined(this.m_screen) && this.m_screen.CrimeEmpireIsOff()); }

    // Whether this text is read aloud: by the settings, or because V asked for it.
    private func CanSpeak(sys: ref<CrimeEmpireSystem>, key: String) -> Bool {
        return this.CanShow() && (sys.GetSettings().spokenTexts || ArrayContains(this.m_aloud, key));
    }

    // Puts a message up as a notice, or reads it aloud when its turn comes.
    public func Say(sys: ref<CrimeEmpireSystem>, m: ref<CEMessage>, aloud: Bool) -> Void {
        if sys.IsSomebodyElse() { return; }   // not heard yet: it is offered when V is back
        let key = CEDialogue.KeyOf(m);
        if ArrayContains(this.m_queue, key) { return; }
        if aloud && !ArrayContains(this.m_aloud, key) { ArrayPush(this.m_aloud, key); }
        if !CEDialogue.IsPerson(m.sender) || !this.CanSpeak(sys, key) || ArraySize(this.m_queue) >= CEDialogueConfig.Queue() {
            this.Notice(sys, m, aloud);
            this.Heard(key);
            return;
        }
        ArrayPush(this.m_queue, key);
        ArrayPush(this.m_slots, m.slot);
        this.Beat(sys);
    }

    // With the notices turned off, only one V asked for.
    private func Notice(sys: ref<CrimeEmpireSystem>, m: ref<CEMessage>, asked: Bool) -> Void {
        if asked || sys.GetSettings().phonePopups { CEPhone.Notice(sys, m, false); }
    }

    public func MarkHeard(m: ref<CEMessage>) -> Void { this.Heard(CEDialogue.KeyOf(m)); }

    // Has V heard it, so the replies can be offered? If not, V is told now, or a call is about to.
    public func Offer(sys: ref<CrimeEmpireSystem>, m: ref<CEMessage>) -> Bool {
        if sys.IsQuiet() || ArrayContains(this.m_heard, CEDialogue.KeyOf(m)) { return true; }
        if sys.IsSomebodyElse() || CECalls.Feature(sys).Has(m) { return false; }
        this.Say(sys, m, false);
        return ArrayContains(this.m_heard, CEDialogue.KeyOf(m));
    }

    public func Again(sys: ref<CrimeEmpireSystem>, m: ref<CEMessage>) -> Void {
        ArrayRemove(this.m_heard, CEDialogue.KeyOf(m));
        this.Say(sys, m, true);
    }

    private func Heard(key: String) -> Void {
        ArrayRemove(this.m_aloud, key);
        if ArrayContains(this.m_heard, key) { return; }
        ArrayPush(this.m_heard, key);
        while ArraySize(this.m_heard) > CEDialogueConfig.Remember() { ArrayErase(this.m_heard, 0); }
    }

    private func Beat(sys: ref<CrimeEmpireSystem>) -> Void {
        if this.m_beating { return; }
        this.m_beating = true;
        this.m_sinceBeat = 0.0;
        let beat = new CEDialogueBeat();
        beat.sys = sys;
        GameInstance.GetDelaySystem(sys.GetGameInstance()).DelayCallback(beat, CEDialogueConfig.Beat(), false);
    }

    // Should the beat ever be lost, the slow tick starts it again.
    public func WorldTick(world: ref<CrimeEmpireWorld>, sys: ref<CrimeEmpireSystem>, player: ref<PlayerPuppet>, dt: Float) -> Void {
        if ArraySize(this.m_queue) == 0 { return; }
        this.m_sinceBeat += dt;
        if this.m_sinceBeat > 10.0 { this.m_beating = false; this.Beat(sys); }
    }

    public func OnBeat(sys: ref<CrimeEmpireSystem>) -> Void {
        this.m_beating = false;
        this.Step(sys);
        if ArraySize(this.m_queue) > 0 { this.Beat(sys); }
    }

    private func Step(sys: ref<CrimeEmpireSystem>) -> Void {
        if ArraySize(this.m_queue) == 0 || this.InMenu(sys) { return; }
        if IsDefined(this.m_showing) {
            this.m_left -= CEDialogueConfig.Beat();
            if this.m_left > 0.0 { return; }
            CEDialogue.Hide(sys.GetGameInstance(), this.m_showing);
            this.m_showing = null;
            if this.m_next >= ArraySize(this.m_lines) {
                // V has heard it out, as after a call.
                let told = CEPhone.Read(sys, this.m_slots[0]);
                if IsDefined(told) && Equals(CEDialogue.KeyOf(told), this.m_queue[0]) { CEPhone.MarkRead(sys, told); }
                this.Done();
            }
            return;
        }
        if sys.IsSomebodyElse() { return; }   // said when V is back
        if ArraySize(this.m_lines) == 0 {
            // Its matter may be over, or V may have answered it on the site meanwhile.
            let m = CEPhone.Read(sys, this.m_slots[0]);
            if !IsDefined(m) || !Equals(CEDialogue.KeyOf(m), this.m_queue[0]) || m.answered != 0 {
                this.Done();
                return;
            }
            let busy = this.IsBusy(sys);
            if busy { this.m_waited += CEDialogueConfig.Beat(); }
            if this.m_waited >= CEDialogueConfig.Patience() || !this.CanSpeak(sys, this.m_queue[0]) {
                this.Notice(sys, m, ArrayContains(this.m_aloud, this.m_queue[0]));
                this.Done();
                return;
            }
            if busy { return; }
            this.m_lines = CEDialogue.Lines(sys, m);
            this.m_next = 0;
            if ArraySize(this.m_lines) == 0 { this.Done(); return; }
        } else {
            // A recording does not wait between two of its lines.
            let next = this.m_lines[this.m_next];
            if !next.voiced && this.OthersTalk() { return; }
        }
        this.m_showing = this.m_lines[this.m_next];
        this.m_next += 1;
        this.m_left = this.m_showing.seconds;
        CEDialogue.Show(sys.GetGameInstance(), this.m_showing);
        if IsNameValid(this.m_showing.sound) { CEVoices.Play(sys.GetGameInstance(), this.m_showing.sound); }
    }

    // The first in the queue is over, one way or another.
    private func Done() -> Void {
        this.Heard(this.m_queue[0]);
        ArrayErase(this.m_queue, 0);
        ArrayErase(this.m_slots, 0);
        ArrayClear(this.m_lines);
        this.m_next = 0;
        this.m_waited = 0.0;
    }

    public func InMenu(sys: ref<CrimeEmpireSystem>) -> Bool {
        return GameInstance.GetBlackboardSystem(sys.GetGameInstance()).Get(GetAllBlackboardDefs().UI_System).GetBool(GetAllBlackboardDefs().UI_System.IsInMenu);
    }

    public func OthersTalk() -> Bool {
        if !IsDefined(this.m_screen) { return true; }
        return this.m_screen.CrimeEmpireLineCount() > 0;
    }

    // A fight, a cutscene, a call, or somebody else talking.
    private func IsBusy(sys: ref<CrimeEmpireSystem>) -> Bool {
        let player = GetPlayer(sys.GetGameInstance());
        return !IsDefined(player) || player.IsInCombat() || player.IsDead() || PlayerPuppet.GetSceneTier(player) >= 3 || CECalls.Feature(sys).IsOnCall() || this.OthersTalk();
    }

    // ---- tests ---------------------------------------------------------------

    public func Tests() -> array<ref<CETest>> {
        return [
            CETest.Of("dialogue.lines.rules", "phone"),
            CETest.Of("dialogue.voices.rules", "phone"),
            CETest.Of("dialogue.subtitles.world", "phone"),
            CETest.Of("dialogue.voices.world", "phone"),
            CETest.Of("dialogue.stressed.world", "phone")
        ];
    }

    public func SelfTest(sys: ref<CrimeEmpireSystem>, name: String) -> Void {
        if Equals(name, "dialogue.voices.rules") { this.TestVoices(sys); }
        if !Equals(name, "dialogue.lines.rules") { return; }
        let text = "I bury people from every side, mijo. A quarrel I can bless. A Heywood that falls apart, I cannot. Think about it.";
        let lines = CEDialogue.Split(text);
        sys.Check(ArraySize(lines) == 2 && Equals(lines[0], "I bury people from every side, mijo. A quarrel I can bless.") && Equals(lines[1], "A Heywood that falls apart, I cannot. Think about it."), "dialogue: a text splits between sentences");
        lines = CEDialogue.Split("Mr. Hands sends his regards.");
        sys.Check(ArraySize(lines) == 1, "dialogue: a short one stays whole");
        let long = "They came in through the back with the lights off, took everything that was not nailed down, and left a card on the counter with your name on it";
        lines = CEDialogue.Split(long);
        let whole = "";
        let fits = ArraySize(lines) > 1;
        for line in lines {
            if StrLen(line) > CEDialogueConfig.LineLength() { fits = false; }
            whole += (StrLen(whole) > 0 ? " " : "") + line;
        }
        sys.Check(fits && Equals(whole, long), "dialogue: a long sentence is split and no word is lost");
        lines = CEDialogue.Split("");
        sys.Check(ArraySize(lines) == 0, "dialogue: nothing said, nothing shown");
        let stressed = new CEMessage();
        stressed.sender = "crew:brick";
        stressed.text = "Until *someone* shows me they *can.* And not before.";
        let said = CEDialogue.Lines(sys, stressed);
        sys.Check(ArraySize(said) == 1 && Equals(said[0].text, "Until someone shows me they can. And not before.") && Equals(stressed.text, said[0].text), "dialogue: a stressed word is plain everywhere else");
        sys.Check(StrContains(CEDialogue.Styled(said[0].marked), ">someone</> shows me they <") && !StrContains(CEDialogue.Styled(said[0].marked), "*"), "dialogue: and bold in the subtitles");
        let id = CEDialogue.IdOf("crew:brick", text);
        sys.Check(id == CEDialogue.IdOf("crew:brick", text) && id != CEDialogue.IdOf("crew:kenji", text) && id != CEDialogue.IdOf("crew:brick", long), "dialogue: a line's id depends on who says what");
        sys.Check(CEDialogue.Seconds("No.") == CEDialogueConfig.Shortest() && CEDialogue.Seconds(long) > CEDialogue.Seconds("Think about it."), "dialogue: longer lines stay longer");
        sys.Check(CEDialogue.IsPerson("crew:brick") && !CEDialogue.IsPerson("ncpd"), "dialogue: the police send notices");
    }

    private func TestVoices(sys: ref<CrimeEmpireSystem>) -> Void {
        sys.Check(Equals(CEVoices.Who("crew:brick"), "brick") && Equals(CEVoices.Who("gang:tyger"), "tyger") && Equals(CEVoices.Who("Akemi Kurosu, Tyger Claws"), "tyger"), "voices: known by crew, gang or name");
        let people = CEVoices.People();
        let all = true;
        for who in people { if !Equals(CEVoices.Who(CEVoices.SenderOf(who)), who) || StrLen(CEVoices.Sample(who)) == 0 { all = false; } }
        sys.Check(all && Equals(CEVoices.Who("ncpd"), "") && Equals(CEVoices.Who(""), ""), "voices: everybody has one, but not the police");
        let b = sys.FindBusiness("kabuki_bd");
        sys.Check(Equals(CEVoices.Plain(sys, "NCPD just tossed the " + b.name + ". They klepped E$1,234,567 and called it evidence."), "NCPD just tossed the {racket}. They klepped E$# and called it evidence."), "voices: one recording for every place and amount");
        sys.Check(Equals(CEVoices.Plain(sys, "In 1 day. (Not said.)"), CEVoices.Plain(sys, "In 14 days. (Nor this.)")), "voices: and for any number of days, without what is in brackets");
        // The number tools/voices.py gives the same line.
        sys.Check(Equals(NameToString(CEVoices.Name("brick", "a", CEVoices.Sample("brick"))), "ce_vo_brick_a_421262426003"), "voices: a recording is found by who says what");
        let settings = sys.GetSettings();
        let kept = settings.voiceBrick;
        settings.voiceBrick = CEVoice.C;
        sys.Check(Equals(CEVoices.Chosen(sys, "brick"), "c"), "voices: the one from the settings");
        settings.voiceBrick = CEVoice.Recorded;
        sys.Check(Equals(CEVoices.Chosen(sys, "brick"), "r"), "voices: or the recorded one");
        settings.voiceBrick = CEVoice.Own;
        sys.Check(Equals(CEVoices.Chosen(sys, "brick"), "o"), "voices: or one generated from their voice");
        settings.voiceBrick = CEVoice.Off;
        sys.Check(Equals(CEVoices.Chosen(sys, "brick"), ""), "voices: or none");
        let heard = settings.voiceKenji;
        settings.voiceKenji = true;
        let on = Equals(CEVoices.Chosen(sys, "kenji"), "a");
        settings.voiceKenji = false;
        sys.Check(on && Equals(CEVoices.Chosen(sys, "kenji"), ""), "voices: each of the others can be silenced");
        settings.voiceKenji = heard;
        let lines: array<ref<CELine>>;
        for text in ["Ten chars.", "Twenty characters, no."] {
            let line = new CELine();
            line.text = text;
            line.seconds = 1.0;
            ArrayPush(lines, line);
        }
        let m = new CEMessage();
        m.sender = "crew:brick";
        m.text = CEVoices.Sample("brick");
        CEVoices.Fit(sys, m, lines);
        let first = lines[0];
        let last = lines[1];
        sys.Check(first.seconds == 1.0 && !first.voiced && !IsNameValid(first.sound), "voices: silent, the lines keep their reading time");
        settings.voiceBrick = kept;
        CEVoices.Share(lines, 8.0);
        sys.Check(first.voiced && AbsF(first.seconds + last.seconds - 8.0 - CEVoices.Tail()) < 0.01 && first.seconds < last.seconds, "voices: the lines share the recording's length");
    }

    private let m_testSlot: Int32;
    private let m_testSeen: Int32;
    private let m_testLast: String;
    private let m_testEarly: Bool;

    // The fixer's warning that used to run off the screen.
    @if(ModuleExists("Codeware"))
    public func AutoTest(t: ref<CrimeEmpireTest>, name: String, player: ref<PlayerPuppet>) -> Bool {
        if Equals(name, "dialogue.voices.world") { return this.VoicesTest(t); }
        if Equals(name, "dialogue.stressed.world") { return this.StyleTest(t); }
        if !Equals(name, "dialogue.subtitles.world") { return false; }
        let sys = t.Empire();
        if t.Phase() == 0 {
            if t.Time() < 1.0 { return true; }
            sys.TestBlank();
            sys.GetSettings().phonePopups = true;
            sys.GetSettings().phoneAnywhere = true;
            sys.GetSettings().spokenTexts = true;
            sys.SetFact("crew_brick", 1);
            t.Expect(IsDefined(this.m_screen) && this.CanShow(), "dialogue: the game's subtitles are there and turned on");
            this.m_testSeen = 0;
            this.m_testLast = "";
            this.m_testEarly = false;
            this.m_testSlot = CEPhone.Send(sys, CEPhoneFeature.Test(), 0, 5);
            t.Enter(1);
            return true;
        }
        let m = CEPhone.Read(sys, this.m_testSlot);
        let heard = ArrayContains(this.m_heard, CEDialogue.KeyOf(m));
        let rows = sys.GetRows("prompt");
        if t.Phase() == 1 {
            if ArraySize(rows) > 0 && !heard { this.m_testEarly = true; }
            if IsDefined(this.m_showing) && !Equals(this.m_testLast, this.m_showing.text) && this.IsOnScreen(this.m_showing) {
                this.m_testLast = this.m_showing.text;
                this.m_testSeen += 1;
                t.Say("INFO  dialogue: " + this.m_showing.speaker + ": " + this.m_showing.text + " (" + FloatToString(this.m_showing.seconds) + " s, id " + ToString(this.m_showing.id) + ")");
                t.ShotNow("dialogue-line-" + IntToString(this.m_testSeen));
                return true;
            }
            if !heard && t.Time() < 60.0 { return true; }
            let lines = CEDialogue.Lines(sys, m);
            if this.m_testSeen == 0 { t.Say("INFO  dialogue: held up by " + CECalls.Feature(sys).TestWhyNot(sys)); }
            t.Expect(heard && this.m_testSeen == ArraySize(lines), "dialogue: every line was on screen (" + IntToString(this.m_testSeen) + " of " + IntToString(ArraySize(lines)) + ")");
            t.Expect(!this.m_testEarly, "dialogue: no replies before the last line");
            t.Enter(2);
            return true;
        }
        if t.Time() < 1.5 { return true; }
        t.Expect(this.m_screen.CrimeEmpireLineCount() == 0, "dialogue: the last line is gone again");
        t.Expect(ArraySize(rows) == 1 && Equals(rows[0].title, CEPhone.SenderName(sys, m.sender)), "dialogue: then the replies, under the sender's name");
        t.Shot("dialogue-replies");
        t.Next();
        return true;
    }

    private let m_testHeard: Int32;

    // One of each kind of text, as the game writes it, has its recording.
    @if(ModuleExists("Codeware"))
    private func TestRecordings(t: ref<CrimeEmpireTest>, sys: ref<CrimeEmpireSystem>) -> Void {
        let game = sys.GetGameInstance();
        let people = CEVoices.People();
        for who in people {
            let ok = CEVoices.Length(game, CEVoices.Name(who, "a", CEVoices.Sample(who))) > 0.5;
            if StrLen(CEBossConfig.Boss(who)) > 0 {
                let lines = CEBossConfig.Lines(who);
                for line in lines { if !StrContains(line, "{enemy}") && CEVoices.Length(game, CEVoices.Name(who, "a", line)) < 0.5 { ok = false; t.Say("INFO  voices: missing: " + line); } }
            }
            t.Expect(ok, "voices: " + who + " has recordings");
            // Only on a computer where somebody recorded this line.
            if CEVoices.Length(game, CEVoices.Name(who, "r", CEVoices.Sample(who))) > 0.0 {
                let own = new CEMessage();
                own.sender = CEVoices.SenderOf(who);
                own.text = CEVoices.Sample(who);
                sys.GetSettings().voiceTakes = true;
                let said = CEDialogue.Lines(sys, own);
                sys.GetSettings().voiceTakes = false;
                let usual = CEDialogue.Lines(sys, own);
                t.Expect(ArraySize(said) > 0 && Equals(said[0].sound, CEVoices.Name(who, "r", own.text)) && !Equals(usual[0].sound, said[0].sound), "voices: " + who + "'s own take is played when that is on");
            }
        }
        // Brick's own voice is a person's, and comes with the mod.
        t.Expect(CEVoices.Length(game, CEVoices.Name("brick", "h", CEVoices.Sample("brick"))) > 0.5, "voices: Brick's recorded voice is there");
        t.Expect(CEVoices.Length(game, CEVoices.Name("tyger", "h", CEVoices.Sample("tyger"))) > 0.5, "voices: and Akemi Kurosu's");
        let chosen = sys.GetSettings().voiceBrick;
        sys.GetSettings().voiceBrick = CEVoice.Recorded;
        let person = new CEMessage();
        person.sender = "crew:brick";
        person.text = CEVoices.Sample("brick");
        let spoken = CEDialogue.Lines(sys, person);
        // A take made on this computer goes first.
        t.Expect(ArraySize(spoken) > 0 && (Equals(spoken[0].sound, CEVoices.Name("brick", "h", person.text)) || Equals(spoken[0].sound, CEVoices.Name("brick", "r", person.text))), "voices: and is played when it is chosen");
        sys.GetSettings().voiceBrick = chosen;
        sys.SetFact("lvl_kabuki_bd", 1);
        sys.DebugAttack("kabuki_bd", 1);
        for id in ["brick", "kenji", "static", "june"] {
            let all = sys.GetCrew();
            for c in all { sys.SetFact("crew_" + c.id, Equals(c.id, id) ? 1 : 0); }
            let attack = CEPhone.Find(sys, CEPhoneFeature.Attack(), sys.BusinessIndex("kabuki_bd"));
            let lines = IsDefined(attack) ? CEDialogue.Lines(sys, attack) : [];
            t.Expect(IsDefined(attack) && Equals(attack.sender, "crew:" + id) && ArraySize(lines) > 0 && IsNameValid(lines[0].sound), "voices: " + id + " is heard about an attack");
            let m = CECalls.Answer(sys, id);
            lines = CEDialogue.Lines(sys, m);
            t.Expect(IsNameValid(lines[0].sound), "voices: and when V calls");
        }
        sys.GetSettings().voiceAttacks = false;
        let quiet = CEPhone.Find(sys, CEPhoneFeature.Attack(), sys.BusinessIndex("kabuki_bd"));
        let shown = CEDialogue.Lines(sys, quiet);
        t.Expect(ArraySize(shown) > 0 && !IsNameValid(shown[0].sound), "voices: attack calls can be silenced, and keep their subtitles");
        sys.GetSettings().voiceAttacks = true;
        sys.DebugCallOff();
    }

    // A stressed word, in a line that wraps. Whether it is bold is for the picture to show.
    @if(ModuleExists("Codeware"))
    private func StyleTest(t: ref<CrimeEmpireTest>) -> Bool {
        let sys = t.Empire();
        let m = new CEMessage();
        m.sender = "crew:brick";
        m.text = "One of your rackets answers to me until *someone* shows me they can, all right?";
        let lines = CEDialogue.Lines(sys, m);
        if t.Phase() == 0 {
            if t.Time() < 1.0 { return true; }
            CEDialogue.Show(sys.GetGameInstance(), lines[0]);
            t.Enter(1);
            return true;
        }
        if t.Phase() == 1 {
            if t.Time() < 1.5 { return true; }
            t.Expect(this.IsOnScreen(lines[0]), "dialogue: a line with a stressed word is on screen");
            t.ShotNow("dialogue-stressed");
            t.Enter(2);
            return true;
        }
        if t.Time() < 1.0 { return true; }
        CEDialogue.Hide(sys.GetGameInstance(), lines[0]);
        t.Next();
        return true;
    }

    // Brick, then the boss: each with a recording as long as its subtitles.
    @if(ModuleExists("Codeware"))
    private func VoicesTest(t: ref<CrimeEmpireTest>) -> Bool {
        let sys = t.Empire();
        if t.Phase() == 0 {
            if t.Time() < 1.0 { return true; }
            sys.TestBlank();
            sys.GetSettings().phonePopups = true;
            sys.GetSettings().spokenTexts = true;
            sys.GetSettings().voiceTakes = false;
            sys.GetSettings().voiceBrick = CEVoice.A;
            sys.GetSettings().voiceTyger = CEVoice.A;
            sys.SetFact("crew_brick", 1);
            this.m_testHeard = 0;
            ArrayClear(this.m_heard);   // a blank empire counts its messages from the start again
            if !CEVoices.CanPlay() { t.Say("INFO  voices: no Audioware, nothing to hear"); t.Next(); return true; }
            this.m_testSlot = CEPhone.Send(sys, CEPhoneFeature.Test(), 0, 10);
            t.Enter(1);
            return true;
        }
        let who = t.Phase() == 1 ? "brick" : "tyger";
        let m = CEPhone.Read(sys, this.m_testSlot);
        let sound = CEVoices.Name(who, "a", CEVoices.Sample(who));
        if IsDefined(this.m_showing) && this.m_testHeard < t.Phase() && Equals(this.m_showing.sound, sound) {
            this.m_testHeard = t.Phase();
            t.Say("INFO  voices: " + this.m_showing.speaker + ", " + NameToString(this.m_showing.sound) + ", " + FloatToString(CEVoices.Length(sys.GetGameInstance(), this.m_showing.sound)) + " s: " + this.m_showing.text);
            t.ShotNow("dialogue-voice-" + who);
            return true;
        }
        if !ArrayContains(this.m_heard, CEDialogue.KeyOf(m)) && t.Time() < 30.0 { return true; }
        t.Expect(this.m_testHeard == t.Phase(), "voices: " + who + " is heard");
        for voice in ["a", "b", "c"] {
            t.Expect(CEVoices.Length(sys.GetGameInstance(), CEVoices.Name(who, voice, CEVoices.Sample(who))) > 0.5, "voices: Audioware has " + who + " with voice " + voice);
        }
        if t.Phase() == 2 {
            this.TestRecordings(t, sys);
            t.Next();
            return true;
        }
        this.m_testSlot = CEPhone.Send(sys, CEPhoneFeature.Test(), 0, 10 + t.Phase());
        t.Enter(t.Phase() + 1);
        return true;
    }
}

public class CEDialogueBeat extends DelayCallback {
    public let sys: wref<CrimeEmpireSystem>;
    public func Call() -> Void {
        if !IsDefined(this.sys) { return; }
        let talk = CEDialogue.Feature(this.sys);
        if IsDefined(talk) { talk.OnBeat(this.sys); }
    }
}

// The game's subtitles: which lines are up, and whether the player has them on.
@wrapMethod(SubtitlesGameController)
protected cb func OnInitialize() -> Bool {
    let result = wrappedMethod();
    let player = this.GetPlayerControlledObject();
    if IsDefined(player) {
        let sys = CrimeEmpireSystem.GetInstance(player.GetGame());
        if IsDefined(sys) { CEDialogue.Feature(sys).SetScreen(this); }
    }
    return result;
}

@addMethod(BaseSubtitlesGameController)
public func CrimeEmpireIsOff() -> Bool { return this.m_disabledBySettings; }

@addMethod(BaseSubtitlesGameController)
public func CrimeEmpireLineCount() -> Int32 { return ArraySize(this.m_lineMap); }

@addMethod(BaseSubtitlesGameController)
public func CrimeEmpireHasLine(id: CRUID) -> Bool {
    let ids: array<CRUID>;
    for entry in this.m_lineMap { ArrayPush(ids, entry.id); }
    return ArrayContains(ids, id);
}
