// Crime Empire: the recordings of what people say. They are made and listed by
// tools/voices.py (voice/lines.json) and played by Audioware, which is optional:
// without it, or for a text without a recording, the subtitles are silent.

module CrimeEmpire

// The types of Duration()'s optional arguments.
@if(ModuleExists("Audioware"))
import Audioware.LocaleExt
@if(ModuleExists("Audioware"))
import Codeware.Localization.PlayerGender

enum CEVoice {
    A = 0,
    B = 1,
    C = 2,
    Off = 3,
    Recorded = 4,  // somebody's own takes (tools/record.py), and A for the lines without one
    Own = 5        // generated from somebody's own voice, in a mod of its own (tools/voices.py own), or A
}

public abstract class CEVoices {
    // Append only: the Testing messages store the index.
    public static func People() -> array<String> { return ["brick", "tyger"]; }
    public static func SenderOf(who: String) -> String { return Equals(who, "brick") ? "crew:brick" : "gang:" + who; }

    public static func Sample(who: String) -> String {
        if Equals(who, "brick") { return CERelic.Notice("brick", 1); }
        let lines = CEBossConfig.Lines(who);
        return lines[0];
    }

    // Whose voice it is, or "". A boss without a gang signs by name.
    public static func Who(sender: String) -> String {
        let people = CEVoices.People();
        for who in people {
            if Equals(sender, CEVoices.SenderOf(who)) { return who; }
            let boss = CEBossConfig.Boss(who);
            if StrLen(boss) > 0 && StrBeginsWith(sender, boss + ", ") { return who; }
        }
        return "";
    }

    // The one chosen in the settings: "a", "b", "c", "r" or "o", or "" for none.
    public static func Chosen(sys: ref<CrimeEmpireSystem>, who: String) -> String {
        let settings = sys.GetSettings();
        let voice = Equals(who, "brick") ? settings.voiceBrick : settings.voiceTyger;
        switch voice {
            case CEVoice.A: return "a";
            case CEVoice.B: return "b";
            case CEVoice.C: return "c";
            case CEVoice.Recorded: return "r";
            case CEVoice.Own: return "o";
        }
        return "";
    }

    // The same name in tools/voices.py: sound().
    public static func Name(who: String, voice: String, text: String) -> CName {
        return StringToName("ce_vo_" + who + "_" + voice + "_" + ToString(CEDialogue.IdOf(who, text)));
    }

    // Gives the lines of a text its recording, and each its share of the time.
    public static func Fit(sys: ref<CrimeEmpireSystem>, sender: String, text: String, lines: array<ref<CELine>>) -> Void {
        let who = CEVoices.Who(sender);
        if StrLen(who) == 0 || ArraySize(lines) == 0 { return; }
        let voice = CEVoices.Chosen(sys, who);
        if StrLen(voice) == 0 { return; }
        let sound = CEVoices.Name(who, voice, text);
        let length = CEVoices.Length(sys.GetGameInstance(), sound);
        if length <= 0.0 && (Equals(voice, "r") || Equals(voice, "o")) {
            sound = CEVoices.Name(who, "a", text);
            length = CEVoices.Length(sys.GetGameInstance(), sound);
        }
        if length <= 0.0 { return; }
        CEVoices.Share(lines, length);
        let first = lines[0];
        first.sound = sound;
    }

    public static func Share(lines: array<ref<CELine>>, length: Float) -> Void {
        let letters = 0;
        for line in lines { letters += StrLen(line.text); }
        for line in lines {
            line.voiced = true;
            line.seconds = length * Cast<Float>(StrLen(line.text)) / Cast<Float>(Max(letters, 1));
        }
        let last = lines[ArraySize(lines) - 1];
        last.seconds += CEVoices.Tail();
    }

    public static func Tail() -> Float { return 0.5; }   // seconds the last line stays after the last word

    // Audioware: seconds, or -1 for a recording it does not have. It pauses them in menus by itself.
    @if(ModuleExists("Audioware"))
    public static func Length(game: GameInstance, sound: CName) -> Float { return GameInstance.GetAudioSystemExt(game).Duration(sound); }
    @if(!ModuleExists("Audioware"))
    public static func Length(game: GameInstance, sound: CName) -> Float { return -1.0; }

    @if(ModuleExists("Audioware"))
    public static func Play(game: GameInstance, sound: CName) -> Void { GameInstance.GetAudioSystemExt(game).Play(sound); }
    @if(!ModuleExists("Audioware"))
    public static func Play(game: GameInstance, sound: CName) -> Void {}

    @if(ModuleExists("Audioware"))
    public static func Stop(game: GameInstance, sound: CName) -> Void { GameInstance.GetAudioSystemExt(game).Stop(sound); }
    @if(!ModuleExists("Audioware"))
    public static func Stop(game: GameInstance, sound: CName) -> Void {}

    @if(ModuleExists("Audioware"))
    public static func CanPlay() -> Bool { return true; }
    @if(!ModuleExists("Audioware"))
    public static func CanPlay() -> Bool { return false; }
}
