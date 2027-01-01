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
    Recorded = 0,  // spoken by a person: takes made on this computer (tools/record.py), those that come with the mod, or A
    A = 1,         // A to C are generated
    B = 2,
    C = 3,
    Off = 4,
    Own = 5        // generated from somebody's own voice, in a mod of its own (tools/voices.py own), or A
}

public abstract class CEVoices {
    // Append only: the Testing messages store the index.
    public static func People() -> array<String> {
        return ["brick", "tyger", "kenji", "static", "june", "valentinos", "sixth", "animals", "voodoo", "barghest", 
            "regina", "wakako", "padre", "capitan", "hands", "dino", "dakota", "panam", "judy", "river", "kerry", "johnny", "lookout",
            "maelstrom", "mox", "scavengers", "wraiths", "aldecaldos", "scrappers"];
    }

    public static func SenderOf(who: String) -> String {
        if Equals(who, "brick") || Equals(who, "kenji") || Equals(who, "static") || Equals(who, "june") { return "crew:" + who; }
        if StrLen(CEBossConfig.Boss(who)) > 0 { return "gang:" + who; }
        if Equals(who, "johnny") { return CERelicFeature.JohnnyName(); }
        if Equals(who, "lookout") { return who; }
        let friends = CEFriends.Table();
        for f in friends { if Equals(f.id, who) { return f.name; } }
        return "contact:" + who;
    }

    // Something each of them says, to try the voice with.
    public static func Sample(who: String) -> String {
        let sender = CEVoices.SenderOf(who);
        if StrBeginsWith(sender, "crew:") { return CERelic.Notice(who, 1); }
        if StrBeginsWith(sender, "gang:") {
            let lines = CEBossConfig.Lines(who);
            return lines[0];
        }
        if StrBeginsWith(sender, "contact:") { return CEFixersFeature.WarningOf(who); }
        if Equals(who, "johnny") {
            let lines = CERelicFeature.JohnnyLines();
            return lines[0];
        }
        let friends = CEFriends.Table();
        for f in friends { if Equals(f.id, who) { return f.text; } }
        return CEEndgameFeature.PacksText();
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
        if !Equals(who, "brick") && !Equals(who, "tyger") { return CEVoices.IsHeard(settings, who) ? "a" : ""; }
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

    private static func IsHeard(settings: ref<CESettings>, who: String) -> Bool {
        switch who {
            case "kenji": return settings.voiceKenji;
            case "static": return settings.voiceStatic;
            case "june": return settings.voiceJune;
            case "valentinos": return settings.voiceValentinos;
            case "sixth": return settings.voiceSixth;
            case "animals": return settings.voiceAnimals;
            case "voodoo": return settings.voiceVoodoo;
            case "barghest": return settings.voiceBarghest;
            case "maelstrom": return settings.voiceMaelstrom;
            case "mox": return settings.voiceMox;
            case "scavengers": return settings.voiceScavengers;
            case "wraiths": return settings.voiceWraiths;
            case "aldecaldos": return settings.voiceAldecaldos;
            case "scrappers": return settings.voiceScrappers;
            case "regina": return settings.voiceRegina;
            case "wakako": return settings.voiceWakako;
            case "padre": return settings.voicePadre;
            case "capitan": return settings.voiceCapitan;
            case "hands": return settings.voiceHands;
            case "dino": return settings.voiceDino;
            case "dakota": return settings.voiceDakota;
            case "panam": return settings.voicePanam;
            case "judy": return settings.voiceJudy;
            case "river": return settings.voiceRiver;
            case "kerry": return settings.voiceKerry;
            case "johnny": return settings.voiceJohnny;
            case "lookout": return settings.voiceLookout;
        }
        return false;
    }

    // A text as its recording knows it: what changes from one time to the next is a
    // placeholder, and what stands in brackets is not said.
    public static func Plain(sys: ref<CrimeEmpireSystem>, text: String) -> String {
        let cut = StrFindFirst(text, " (");
        if cut > 0 { text = StrLeft(text, cut); }
        let rackets = sys.AllBusinesses();
        for b in rackets { text = StrReplaceAll(text, b.name, "{racket}"); }
        let gangs = sys.GetGangs();
        for g in gangs { text = StrReplaceAll(text, g.name, "{gang}"); }
        let crew = sys.GetCrew();
        for c in crew { text = StrReplaceAll(text, c.name, "{crew}"); }
        let digits = ["0", "1", "2", "3", "4", "5", "6", "7", "8", "9"];
        for d in digits { text = StrReplaceAll(text, d, "#"); }
        text = StrReplaceAll(text, "#,#", "##");
        while StrContains(text, "##") { text = StrReplaceAll(text, "##", "#"); }
        return StrReplaceAll(text, "# days", "# day");
    }

    // The recording of a text in one voice, or none.
    private static func Find(sys: ref<CrimeEmpireSystem>, m: ref<CEMessage>, who: String, voice: String) -> CName {
        let game = sys.GetGameInstance();
        let sound = CEVoices.Name(who, voice, StrLen(m.spoken) > 0 ? m.spoken : m.text);
        if CEVoices.Length(game, sound) > 0.0 { return sound; }
        sound = CEVoices.Name(who, voice, CEVoices.Plain(sys, m.text));
        return CEVoices.Length(game, sound) > 0.0 ? sound : n"";
    }

    // The same name in tools/voices.py: sound().
    public static func Name(who: String, voice: String, text: String) -> CName {
        return StringToName("ce_vo_" + who + "_" + voice + "_" + ToString(CEDialogue.IdOf(who, CEDialogue.Unmarked(text))));
    }

    // Gives the lines of a text its recording, and each its share of the time.
    public static func Fit(sys: ref<CrimeEmpireSystem>, m: ref<CEMessage>, lines: array<ref<CELine>>) -> Void {
        let who = CEVoices.Who(m.sender);
        if StrLen(who) == 0 || ArraySize(lines) == 0 { return; }
        if m.kind == CEPhoneFeature.Attack() && !sys.GetSettings().voiceAttacks { return; }
        let voice = CEVoices.Chosen(sys, who);
        if StrLen(voice) == 0 { return; }
        let sound = sys.GetSettings().voiceTakes ? CEVoices.Find(sys, m, who, "r") : n"";
        // Somebody with only a switch speaks as the person who recorded them, where the mod has that.
        if !IsNameValid(sound) && !Equals(who, "brick") && !Equals(who, "tyger") { sound = CEVoices.Find(sys, m, who, "h"); }
        if !IsNameValid(sound) { sound = CEVoices.Find(sys, m, who, voice); }
        if !IsNameValid(sound) && Equals(voice, "r") { sound = CEVoices.Find(sys, m, who, "h"); }
        if !IsNameValid(sound) && (Equals(voice, "r") || Equals(voice, "o")) { sound = CEVoices.Find(sys, m, who, "a"); }
        if !IsNameValid(sound) { return; }
        CEVoices.Share(lines, CEVoices.Length(sys.GetGameInstance(), sound));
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
