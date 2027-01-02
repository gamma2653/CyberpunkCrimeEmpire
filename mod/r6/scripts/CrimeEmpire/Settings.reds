// Crime Empire: player settings, shown in the game's Mod Settings menu when the
// Mod Settings mod is installed. Without it the defaults below apply.

module CrimeEmpire

public class CESettings extends IScriptable {
    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Economy")
    @runtimeProperty("ModSettings.category.order", "0")
    @runtimeProperty("ModSettings.displayName", "Racket income (%)")
    @runtimeProperty("ModSettings.description", "Scales what every racket earns per day.")
    @runtimeProperty("ModSettings.step", "10")
    @runtimeProperty("ModSettings.min", "10")
    @runtimeProperty("ModSettings.max", "500")
    public let incomePercent: Int32 = 100;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Economy")
    @runtimeProperty("ModSettings.category.order", "0")
    @runtimeProperty("ModSettings.displayName", "Prices (%)")
    @runtimeProperty("ModSettings.description", "Scales takeover, expansion and hiring prices.")
    @runtimeProperty("ModSettings.step", "10")
    @runtimeProperty("ModSettings.min", "10")
    @runtimeProperty("ModSettings.max", "300")
    public let pricePercent: Int32 = 100;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Economy")
    @runtimeProperty("ModSettings.category.order", "0")
    @runtimeProperty("ModSettings.displayName", "Crew wages (%)")
    @runtimeProperty("ModSettings.description", "Scales what the crew costs per day.")
    @runtimeProperty("ModSettings.step", "10")
    @runtimeProperty("ModSettings.min", "0")
    @runtimeProperty("ModSettings.max", "300")
    public let wagePercent: Int32 = 100;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Danger")
    @runtimeProperty("ModSettings.category.order", "1")
    @runtimeProperty("ModSettings.displayName", "Heat gain (%)")
    @runtimeProperty("ModSettings.description", "Scales how much heat rackets and jobs draw from NCPD.")
    @runtimeProperty("ModSettings.step", "10")
    @runtimeProperty("ModSettings.min", "0")
    @runtimeProperty("ModSettings.max", "300")
    public let heatPercent: Int32 = 100;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Danger")
    @runtimeProperty("ModSettings.category.order", "1")
    @runtimeProperty("ModSettings.displayName", "Gang aggression (%)")
    @runtimeProperty("ModSettings.description", "Scales how fast gang pressure builds on their turf.")
    @runtimeProperty("ModSettings.step", "10")
    @runtimeProperty("ModSettings.min", "0")
    @runtimeProperty("ModSettings.max", "300")
    public let gangPercent: Int32 = 100;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Danger")
    @runtimeProperty("ModSettings.category.order", "1")
    @runtimeProperty("ModSettings.displayName", "NCPD raids")
    @runtimeProperty("ModSettings.description", "Turn off to stop NCPD raiding your rackets.")
    public let raidsEnabled: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Danger")
    @runtimeProperty("ModSettings.category.order", "1")
    @runtimeProperty("ModSettings.displayName", "Gang hits")
    @runtimeProperty("ModSettings.description", "Turn off to stop gangs hitting your rackets. Pressure still builds.")
    public let gangHitsEnabled: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Danger")
    @runtimeProperty("ModSettings.category.order", "1")
    @runtimeProperty("ModSettings.displayName", "Gang takeovers")
    @runtimeProperty("ModSettings.description", "Gangs past 75 pressure demand a racket, then attack it. Turn off to keep them to hits.")
    public let takeoversEnabled: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Danger")
    @runtimeProperty("ModSettings.category.order", "1")
    @runtimeProperty("ModSettings.displayName", "Hostile turf")
    @runtimeProperty("ModSettings.description", "Gang members turn on V in a neighbourhood where their gang holds one of V's rackets, or is there to take one.")
    public let hostileTurf: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Danger")
    @runtimeProperty("ModSettings.category.order", "1")
    @runtimeProperty("ModSettings.displayName", "Held rackets fight back")
    @runtimeProperty("ModSettings.description", "While a gang holds one of your marked rackets, its soldiers keep coming at V there. Take out enough of them and they give it up.")
    public let heldFightBack: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Danger")
    @runtimeProperty("ModSettings.category.order", "1")
    @runtimeProperty("ModSettings.displayName", "Rival bosses")
    @runtimeProperty("ModSettings.description", "Each gang's boss texts V, offers truces and holds grudges that make demands dearer and attacks harder. Turn off to leave the gangs faceless.")
    public let rivalBosses: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Danger")
    @runtimeProperty("ModSettings.category.order", "1")
    @runtimeProperty("ModSettings.displayName", "Alliances")
    @runtimeProperty("ModSettings.description", "A gang that likes V can become an ally: no trouble from them and fighters at V's side, for a price and a daily share. Needs Rival bosses. Turn off to put any alliance on hold.")
    public let alliances: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Danger")
    @runtimeProperty("ModSettings.category.order", "1")
    @runtimeProperty("ModSettings.displayName", "Gang wars")
    @runtimeProperty("ModSettings.description", "Neighbouring gangs go to war now and then. Back one, arm both, or stay out of it.")
    public let gangWars: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Danger")
    @runtimeProperty("ModSettings.category.order", "1")
    @runtimeProperty("ModSettings.displayName", "Trouble (%)")
    @runtimeProperty("ModSettings.description", "How often drive-bys, sabotage, kidnappings and stash raids come. 0 turns them off.")
    @runtimeProperty("ModSettings.step", "10")
    @runtimeProperty("ModSettings.min", "0")
    @runtimeProperty("ModSettings.max", "300")
    public let troublePercent: Int32 = 100;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Story and territory")
    @runtimeProperty("ModSettings.category.order", "2")
    @runtimeProperty("ModSettings.displayName", "Story")
    @runtimeProperty("ModSettings.description", "Five chapters from a fixer, one per rank, starting after The Heist.")
    public let storyEnabled: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Story and territory")
    @runtimeProperty("ModSettings.category.order", "2")
    @runtimeProperty("ModSettings.displayName", "Start the story early")
    @runtimeProperty("ModSettings.description", "Start the story without finishing The Heist first.")
    public let storyAnytime: Bool = false;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Story and territory")
    @runtimeProperty("ModSettings.category.order", "2")
    @runtimeProperty("ModSettings.displayName", "Story ties")
    @runtimeProperty("ModSettings.description", "What you did in the game's own quests changes how the gangs see you. Turning it off keeps what already counted.")
    public let storyTies: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Story and territory")
    @runtimeProperty("ModSettings.category.order", "2")
    @runtimeProperty("ModSettings.displayName", "Rackets find their own spots")
    @runtimeProperty("ModSettings.description", "Places each racket at a fast-travel point in its neighbourhood. Spots you mark yourself are kept.")
    public let autoSpots: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Story and territory")
    @runtimeProperty("ModSettings.category.order", "2")
    @runtimeProperty("ModSettings.displayName", "Rackets on the map")
    @runtimeProperty("ModSettings.description", "A pin for every racket with a known place: yours, a gang's, and red where something is going on. The map's filter list has a row for them.")
    public let racketPins: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Story and territory")
    @runtimeProperty("ModSettings.category.order", "2")
    @runtimeProperty("ModSettings.displayName", "Journal entries")
    @runtimeProperty("ModSettings.description", "An attack on a racket, one to take back, your own job, trouble and errands appear in the journal, and end there as succeeded or failed. Needs ArchiveXL; without it nothing changes.")
    public let journalEntries: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Story and territory")
    @runtimeProperty("ModSettings.category.order", "2")
    @runtimeProperty("ModSettings.displayName", "Guards on the street")
    @runtimeProperty("ModSettings.description", "Your lookouts, posted crew and hired guns stand at your rackets when V is near.")
    public let guardsOnStreet: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Story and territory")
    @runtimeProperty("ModSettings.category.order", "2")
    @runtimeProperty("ModSettings.displayName", "Gang guards")
    @runtimeProperty("ModSettings.description", "Each gang posts guards in the neighbourhoods it holds. Until you own a racket they are only more people in the street. Needs Codeware.")
    public let gangGuards: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Story and territory")
    @runtimeProperty("ModSettings.category.order", "2")
    @runtimeProperty("ModSettings.displayName", "Attackers drive in")
    @runtimeProperty("ModSettings.description", "Gangs who attack a racket, do a drive-by or raid your stash come by car. Where no road leads they come on foot. Off: they appear at the fight. Needs Codeware.")
    public let driveIn: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Story and territory")
    @runtimeProperty("ModSettings.category.order", "2")
    @runtimeProperty("ModSettings.displayName", "Lieutenants in person")
    @runtimeProperty("ModSettings.description", "Hired lieutenants stand at your rackets or headquarters, and one can come along to a fight. Needs Codeware.")
    public let crewInPerson: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Messages")
    @runtimeProperty("ModSettings.category.order", "3")
    @runtimeProperty("ModSettings.displayName", "On-screen notices")
    @runtimeProperty("ModSettings.description", "Show payouts, raids and crew news as on-screen messages. They are always listed on the Endersité site.")
    public let notices: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Messages")
    @runtimeProperty("ModSettings.category.order", "3")
    @runtimeProperty("ModSettings.displayName", "Offers per day (%)")
    @runtimeProperty("ModSettings.description", "Chance each day of a new offer arriving in the Endersité inbox.")
    @runtimeProperty("ModSettings.step", "5")
    @runtimeProperty("ModSettings.min", "0")
    @runtimeProperty("ModSettings.max", "100")
    public let offerChance: Int32 = 35;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Messages")
    @runtimeProperty("ModSettings.category.order", "3")
    @runtimeProperty("ModSettings.displayName", "Phone messages on screen")
    @runtimeProperty("ModSettings.description", "Show a notice when a lieutenant or a gang texts V. Every text is kept in the inbox either way.")
    public let phonePopups: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Messages")
    @runtimeProperty("ModSettings.category.order", "3")
    @runtimeProperty("ModSettings.displayName", "Calls from lieutenants")
    @runtimeProperty("ModSettings.description", "Lieutenants ring V about what matters: an attack, or a problem of their own. A call V doesn't take is kept as a text. Off: they text. V can call them either way. Needs Codeware, and cinematic subtitles on in the game's settings.")
    public let phoneCalls: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Messages")
    @runtimeProperty("ModSettings.category.order", "3")
    @runtimeProperty("ModSettings.displayName", "Read texts aloud")
    @runtimeProperty("ModSettings.description", "What people text V is also played as subtitles, and spoken, when nobody else is talking. Who is heard is set under Voices. Off: texts arrive silently, and only calls are heard. 'Say that again' beside the replies reads one aloud either way.")
    public let spokenTexts: Bool = false;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Voices")
    @runtimeProperty("ModSettings.category.order", "4")
    @runtimeProperty("ModSettings.displayName", "Your own recordings")
    @runtimeProperty("ModSettings.description", "Lines you recorded yourself (tools/record.py in the mod's repository) are played for everybody who isn't silenced, and the voice chosen below for the rest. Makes no difference without recordings.")
    public let voiceTakes: Bool = false;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Voices")
    @runtimeProperty("ModSettings.category.order", "4")
    @runtimeProperty("ModSettings.displayName", "Voice: Brick")
    @runtimeProperty("ModSettings.description", "Which voice Brick speaks with. Needs Audioware. Heard in calls, and in texts with 'Read texts aloud'. A changing name or amount is only in the subtitles. Voice A is a person, recorded for this mod. The AI voices are generated. Own voice: generated from a clip of yours, in a separate mod (tools/voices.py own), or AI A without it.")
    @runtimeProperty("ModSettings.displayValues.Recorded", "Voice A")
    @runtimeProperty("ModSettings.displayValues.A", "AI A: gravelly")
    @runtimeProperty("ModSettings.displayValues.B", "AI B: blunt")
    @runtimeProperty("ModSettings.displayValues.C", "AI C: soft-spoken")
    @runtimeProperty("ModSettings.displayValues.Off", "Silent")
    @runtimeProperty("ModSettings.displayValues.Own", "Own voice")
    public let voiceBrick: CEVoice = CEVoice.Recorded;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Voices")
    @runtimeProperty("ModSettings.category.order", "4")
    @runtimeProperty("ModSettings.displayName", "Voice: Akemi Kurosu")
    @runtimeProperty("ModSettings.description", "Which voice the boss of the Tyger Claws speaks with. Needs Audioware. Heard in texts with 'Read texts aloud'. A changing name or amount is only in the subtitles. Voice A is a person, recorded for this mod. The AI voices are generated. Own voice: generated from a clip of yours, in a separate mod (tools/voices.py own), or AI A without it.")
    @runtimeProperty("ModSettings.displayValues.Recorded", "Voice A")
    @runtimeProperty("ModSettings.displayValues.A", "AI A: velvety")
    @runtimeProperty("ModSettings.displayValues.B", "AI B: icy")
    @runtimeProperty("ModSettings.displayValues.C", "AI C: older, dry")
    @runtimeProperty("ModSettings.displayValues.Off", "Silent")
    @runtimeProperty("ModSettings.displayValues.Own", "Own voice")
    public let voiceTyger: CEVoice = CEVoice.Recorded;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Voices")
    @runtimeProperty("ModSettings.category.order", "4")
    @runtimeProperty("ModSettings.displayName", "Attack calls")
    @runtimeProperty("ModSettings.description", "Whether lieutenants, or your lookout, are heard when they report an attack. Off: the subtitles stay, without a voice.")
    public let voiceAttacks: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Voices")
    @runtimeProperty("ModSettings.category.order", "4")
    @runtimeProperty("ModSettings.displayName", "Voice: Kenji Mori")
    @runtimeProperty("ModSettings.description", "Whether Kenji Mori is heard. Off: the subtitles stay, without a voice.")
    public let voiceKenji: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Voices")
    @runtimeProperty("ModSettings.category.order", "4")
    @runtimeProperty("ModSettings.displayName", "Voice: Static")
    @runtimeProperty("ModSettings.description", "Whether Static is heard. Off: the subtitles stay, without a voice.")
    public let voiceStatic: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Voices")
    @runtimeProperty("ModSettings.category.order", "4")
    @runtimeProperty("ModSettings.displayName", "Voice: Juniper Hale")
    @runtimeProperty("ModSettings.description", "Whether Juniper Hale is heard. Off: the subtitles stay, without a voice.")
    public let voiceJune: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Voices")
    @runtimeProperty("ModSettings.category.order", "4")
    @runtimeProperty("ModSettings.displayName", "Voice: your lookout")
    @runtimeProperty("ModSettings.description", "Whether your lookout is heard. Off: the subtitles stay, without a voice.")
    public let voiceLookout: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Voices")
    @runtimeProperty("ModSettings.category.order", "4")
    @runtimeProperty("ModSettings.displayName", "Voice: Don Evaristo Quiroga")
    @runtimeProperty("ModSettings.description", "Whether the boss of the Valentinos is heard. Off: the subtitles stay, without a voice.")
    public let voiceValentinos: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Voices")
    @runtimeProperty("ModSettings.category.order", "4")
    @runtimeProperty("ModSettings.displayName", "Voice: Colonel Harlan Pruitt")
    @runtimeProperty("ModSettings.description", "Whether the boss of 6th Street is heard. Off: the subtitles stay, without a voice.")
    public let voiceSixth: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Voices")
    @runtimeProperty("ModSettings.category.order", "4")
    @runtimeProperty("ModSettings.displayName", "Voice: Ursula Krall")
    @runtimeProperty("ModSettings.description", "Whether the boss of the Animals is heard. Off: the subtitles stay, without a voice.")
    public let voiceAnimals: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Voices")
    @runtimeProperty("ModSettings.category.order", "4")
    @runtimeProperty("ModSettings.displayName", "Voice: Anselme Dorvil")
    @runtimeProperty("ModSettings.description", "Whether the boss of the Voodoo Boys is heard. Off: the subtitles stay, without a voice.")
    public let voiceVoodoo: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Voices")
    @runtimeProperty("ModSettings.category.order", "4")
    @runtimeProperty("ModSettings.displayName", "Voice: Major Ilse Rademaker")
    @runtimeProperty("ModSettings.description", "Whether the boss of Barghest is heard. Off: the subtitles stay, without a voice.")
    public let voiceBarghest: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Voices")
    @runtimeProperty("ModSettings.category.order", "4")
    @runtimeProperty("ModSettings.displayName", "Voice: Vesna Kade")
    @runtimeProperty("ModSettings.description", "Whether the boss of Maelstrom is heard. Off: the subtitles stay, without a voice.")
    public let voiceMaelstrom: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Voices")
    @runtimeProperty("ModSettings.category.order", "4")
    @runtimeProperty("ModSettings.displayName", "Voice: Roxanne Duarte")
    @runtimeProperty("ModSettings.description", "Whether the boss of the Mox is heard. Off: the subtitles stay, without a voice.")
    public let voiceMox: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Voices")
    @runtimeProperty("ModSettings.category.order", "4")
    @runtimeProperty("ModSettings.displayName", "Voice: Grigori Volkov")
    @runtimeProperty("ModSettings.description", "Whether the boss of the Scavengers is heard. Off: the subtitles stay, without a voice.")
    public let voiceScavengers: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Voices")
    @runtimeProperty("ModSettings.category.order", "4")
    @runtimeProperty("ModSettings.displayName", "Voice: Hollis Crane")
    @runtimeProperty("ModSettings.description", "Whether the boss of the Wraiths is heard. Off: the subtitles stay, without a voice.")
    public let voiceWraiths: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Voices")
    @runtimeProperty("ModSettings.category.order", "4")
    @runtimeProperty("ModSettings.displayName", "Voice: Teodora Marsh")
    @runtimeProperty("ModSettings.description", "Whether the boss of the Aldecaldos is heard. Off: the subtitles stay, without a voice.")
    public let voiceAldecaldos: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Voices")
    @runtimeProperty("ModSettings.category.order", "4")
    @runtimeProperty("ModSettings.displayName", "Voice: Ferris Okoye")
    @runtimeProperty("ModSettings.description", "Whether the boss of the Scrappers is heard. Off: the subtitles stay, without a voice.")
    public let voiceScrappers: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Voices")
    @runtimeProperty("ModSettings.category.order", "4")
    @runtimeProperty("ModSettings.displayName", "Voice: Johnny")
    @runtimeProperty("ModSettings.description", "Whether Johnny is heard. The voice is an invented one, not the game's. Off: the subtitles stay, without a voice.")
    public let voiceJohnny: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Voices")
    @runtimeProperty("ModSettings.category.order", "4")
    @runtimeProperty("ModSettings.displayName", "Voice: Regina Jones")
    @runtimeProperty("ModSettings.description", "Whether Regina Jones is heard in this mod's texts. The voice is an invented one, not the game's. Off: the subtitles stay, without a voice.")
    public let voiceRegina: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Voices")
    @runtimeProperty("ModSettings.category.order", "4")
    @runtimeProperty("ModSettings.displayName", "Voice: Wakako Okada")
    @runtimeProperty("ModSettings.description", "Whether Wakako Okada is heard in this mod's texts. The voice is an invented one, not the game's. Off: the subtitles stay, without a voice.")
    public let voiceWakako: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Voices")
    @runtimeProperty("ModSettings.category.order", "4")
    @runtimeProperty("ModSettings.displayName", "Voice: Padre")
    @runtimeProperty("ModSettings.description", "Whether Padre is heard in this mod's texts. The voice is an invented one, not the game's. Off: the subtitles stay, without a voice.")
    public let voicePadre: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Voices")
    @runtimeProperty("ModSettings.category.order", "4")
    @runtimeProperty("ModSettings.displayName", "Voice: El Capitan")
    @runtimeProperty("ModSettings.description", "Whether El Capitan is heard in this mod's texts. The voice is an invented one, not the game's. Off: the subtitles stay, without a voice.")
    public let voiceCapitan: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Voices")
    @runtimeProperty("ModSettings.category.order", "4")
    @runtimeProperty("ModSettings.displayName", "Voice: Mr. Hands")
    @runtimeProperty("ModSettings.description", "Whether Mr. Hands is heard in this mod's texts. The voice is an invented one, not the game's. Off: the subtitles stay, without a voice.")
    public let voiceHands: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Voices")
    @runtimeProperty("ModSettings.category.order", "4")
    @runtimeProperty("ModSettings.displayName", "Voice: Dino Dinovic")
    @runtimeProperty("ModSettings.description", "Whether Dino Dinovic is heard in this mod's texts. The voice is an invented one, not the game's. Off: the subtitles stay, without a voice.")
    public let voiceDino: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Voices")
    @runtimeProperty("ModSettings.category.order", "4")
    @runtimeProperty("ModSettings.displayName", "Voice: Dakota Smith")
    @runtimeProperty("ModSettings.description", "Whether Dakota Smith is heard in this mod's texts. The voice is an invented one, not the game's. Off: the subtitles stay, without a voice.")
    public let voiceDakota: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Voices")
    @runtimeProperty("ModSettings.category.order", "4")
    @runtimeProperty("ModSettings.displayName", "Voice: Panam Palmer")
    @runtimeProperty("ModSettings.description", "Whether Panam Palmer is heard in this mod's texts. The voice is an invented one, not the game's. Off: the subtitles stay, without a voice.")
    public let voicePanam: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Voices")
    @runtimeProperty("ModSettings.category.order", "4")
    @runtimeProperty("ModSettings.displayName", "Voice: Judy Alvarez")
    @runtimeProperty("ModSettings.description", "Whether Judy Alvarez is heard in this mod's texts. The voice is an invented one, not the game's. Off: the subtitles stay, without a voice.")
    public let voiceJudy: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Voices")
    @runtimeProperty("ModSettings.category.order", "4")
    @runtimeProperty("ModSettings.displayName", "Voice: River Ward")
    @runtimeProperty("ModSettings.description", "Whether River Ward is heard in this mod's texts. The voice is an invented one, not the game's. Off: the subtitles stay, without a voice.")
    public let voiceRiver: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Voices")
    @runtimeProperty("ModSettings.category.order", "4")
    @runtimeProperty("ModSettings.displayName", "Voice: Kerry Eurodyne")
    @runtimeProperty("ModSettings.description", "Whether Kerry Eurodyne is heard in this mod's texts. The voice is an invented one, not the game's. Off: the subtitles stay, without a voice.")
    public let voiceKerry: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Messages")
    @runtimeProperty("ModSettings.category.order", "3")
    @runtimeProperty("ModSettings.displayName", "Answer texts from anywhere")
    @runtimeProperty("ModSettings.description", "With at least one lieutenant hired, offer the replies to the newest text wherever V stands. Off: answer at a computer or terminal.")
    public let phoneAnywhere: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Messages")
    @runtimeProperty("ModSettings.category.order", "3")
    @runtimeProperty("ModSettings.displayName", "Endersité text size (%)")
    @runtimeProperty("ModSettings.description", "The site fits itself to every computer's window. Higher makes everything on it larger and shows less at once; lower shows more. Reopen the site to apply.")
    @runtimeProperty("ModSettings.step", "5")
    @runtimeProperty("ModSettings.min", "70")
    @runtimeProperty("ModSettings.max", "115")
    public let siteZoom: Int32 = 100;   // not siteScale: Mod Settings keeps old values, and those were of a fixed size

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Story and territory")
    @runtimeProperty("ModSettings.category.order", "2")
    @runtimeProperty("ModSettings.displayName", "NCPD looks away")
    @runtimeProperty("ModSettings.description", "What the 'Friends at the precinct' city power does. Turn off to have NCPD react as usual in your districts; you keep the power and go on paying for it.")
    public let policeLookAway: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Story and territory")
    @runtimeProperty("ModSettings.category.order", "2")
    @runtimeProperty("ModSettings.displayName", "Shop discounts")
    @runtimeProperty("ModSettings.description", "What the 'Neighbourhood discount' city power does. Turn off to pay full price; you keep the power and go on paying for it.")
    public let shopDiscounts: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "The city and V")
    @runtimeProperty("ModSettings.category.order", "5")
    @runtimeProperty("ModSettings.displayName", "The empire and the fixers")
    @runtimeProperty("ModSettings.description", "What a falling out with a fixer costs. Pay: better or worse pay for gigs. Gigs: one who has had enough also pays nothing and takes no calls. Gigs and story: Warning: falling out with a fixer can stop the main story until you make amends.")
    @runtimeProperty("ModSettings.displayValues.Off", "Off")
    @runtimeProperty("ModSettings.displayValues.Payout", "Affects pay")
    @runtimeProperty("ModSettings.displayValues.Gigs", "Blocks gigs")
    @runtimeProperty("ModSettings.displayValues.Story", "Blocks gigs and story (!)")
    public let fixerMode: CEFixerMode = CEFixerMode.Payout;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "The city and V")
    @runtimeProperty("ModSettings.category.order", "5")
    @runtimeProperty("ModSettings.displayName", "Work with CyberBane")
    @runtimeProperty("ModSettings.description", "Only with the mod CyberBane (2.9.0 or newer) installed. The two share what they know: deals with a gang here count there, a gang's grudge there brings it to your rackets sooner, a district where you own every racket is yours on its streets, your lieutenants can join your crew there, and neither starts a fight while the other has one going. Off: the two run side by side and know nothing of each other.")
    public let baneLink: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "The city and V")
    @runtimeProperty("ModSettings.category.order", "5")
    @runtimeProperty("ModSettings.displayName", "The Relic")
    @runtimeProperty("ModSettings.description", "Your lieutenants notice what the Relic does to V as the main story goes on. Flavor only: texts and brief episodes, nothing that costs or earns. Full: trust, bad days, covering, rumours and disputes.")
    @runtimeProperty("ModSettings.displayValues.Off", "Off")
    @runtimeProperty("ModSettings.displayValues.Flavor", "Flavor only")
    @runtimeProperty("ModSettings.displayValues.Full", "Full")
    public let relicMode: CERelicMode = CERelicMode.Full;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "The city and V")
    @runtimeProperty("ModSettings.category.order", "5")
    @runtimeProperty("ModSettings.displayName", "Something personal")
    @runtimeProperty("ModSettings.description", "Lieutenants who trust V ask for one thing of their own. Being there for them is part of what makes them cover for V.")
    public let crewErrands: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "The city and V")
    @runtimeProperty("ModSettings.category.order", "5")
    @runtimeProperty("ModSettings.displayName", "Friends of V")
    @runtimeProperty("ModSettings.description", "Panam, Judy, River and Kerry can help the empire once their own stories are told. V decides who gets involved.")
    public let friendsOfV: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "The city and V")
    @runtimeProperty("ModSettings.category.order", "5")
    @runtimeProperty("ModSettings.displayName", "Lifepath matters")
    @runtimeProperty("ModSettings.description", "A small head start: a corpo launders cheaper, a nomad pays lower wages, a streetkid pays the gangs less.")
    public let lifepathStart: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Testing")
    @runtimeProperty("ModSettings.category.order", "6")
    @runtimeProperty("ModSettings.displayName", "Ignore Street Cred")
    @runtimeProperty("ModSettings.description", "Unlock every racket and crew member regardless of Street Cred. For testing.")
    public let ignoreStreetCred: Bool = false;

    // Off for players: the marker has no picture of its own and reads INVALID over their heads.
    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Testing")
    @runtimeProperty("ModSettings.category.order", "6")
    @runtimeProperty("ModSettings.displayName", "Mark your own people")
    @runtimeProperty("ModSettings.description", "A marker and a green outline on your own people, through walls, when V is close. For testing.")
    public let markOwnPeople: Bool = false;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Rackets")
    @runtimeProperty("ModSettings.category.order", "7")
    @runtimeProperty("ModSettings.displayName", "Kabuki BD den")
    @runtimeProperty("ModSettings.description", "Watson. Off, this racket is out of the game: not listed anywhere, no pin, no income, no fights, and it does not count in its district. What you had there is kept and comes back when you switch it on.")
    public let onKabukiBd: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Rackets")
    @runtimeProperty("ModSettings.category.order", "7")
    @runtimeProperty("ModSettings.displayName", "Heywood chop shop")
    @runtimeProperty("ModSettings.description", "Heywood. Off, this racket is out of the game: not listed anywhere, no pin, no income, no fights, and it does not count in its district. What you had there is kept and comes back when you switch it on.")
    public let onHeywoodChop: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Rackets")
    @runtimeProperty("ModSettings.category.order", "7")
    @runtimeProperty("ModSettings.displayName", "Japantown pachinko parlour")
    @runtimeProperty("ModSettings.description", "Westbrook. Off, this racket is out of the game: not listed anywhere, no pin, no income, no fights, and it does not count in its district. What you had there is kept and comes back when you switch it on.")
    public let onJptPachinko: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Rackets")
    @runtimeProperty("ModSettings.category.order", "7")
    @runtimeProperty("ModSettings.displayName", "Arroyo back-alley clinic")
    @runtimeProperty("ModSettings.description", "Santo Domingo. Off, this racket is out of the game: not listed anywhere, no pin, no income, no fights, and it does not count in its district. What you had there is kept and comes back when you switch it on.")
    public let onArroyoClinic: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Rackets")
    @runtimeProperty("ModSettings.category.order", "7")
    @runtimeProperty("ModSettings.displayName", "Pacifica arms cache")
    @runtimeProperty("ModSettings.description", "Pacifica. Off, this racket is out of the game: not listed anywhere, no pin, no income, no fights, and it does not count in its district. What you had there is kept and comes back when you switch it on.")
    public let onPacificaArms: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Rackets")
    @runtimeProperty("ModSettings.category.order", "7")
    @runtimeProperty("ModSettings.displayName", "Coastview net relay")
    @runtimeProperty("ModSettings.description", "Pacifica. Off, this racket is out of the game: not listed anywhere, no pin, no income, no fights, and it does not count in its district. What you had there is kept and comes back when you switch it on.")
    public let onCviRelay: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Rackets")
    @runtimeProperty("ModSettings.category.order", "7")
    @runtimeProperty("ModSettings.displayName", "Dogtown black market")
    @runtimeProperty("ModSettings.description", "Dogtown. Off, this racket is out of the game: not listed anywhere, no pin, no income, no fights, and it does not count in its district. What you had there is kept and comes back when you switch it on.")
    public let onDogtownMarket: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Rackets")
    @runtimeProperty("ModSettings.category.order", "7")
    @runtimeProperty("ModSettings.displayName", "Little China chrome clinic")
    @runtimeProperty("ModSettings.description", "Watson. Off, this racket is out of the game: not listed anywhere, no pin, no income, no fights, and it does not count in its district. What you had there is kept and comes back when you switch it on.")
    public let onLcClinic: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Rackets")
    @runtimeProperty("ModSettings.category.order", "7")
    @runtimeProperty("ModSettings.displayName", "Northside chrome foundry")
    @runtimeProperty("ModSettings.description", "Watson. Off, this racket is out of the game: not listed anywhere, no pin, no income, no fights, and it does not count in its district. What you had there is kept and comes back when you switch it on.")
    public let onNidFoundry: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Rackets")
    @runtimeProperty("ModSettings.category.order", "7")
    @runtimeProperty("ModSettings.displayName", "Glen lowrider garage")
    @runtimeProperty("ModSettings.description", "Heywood. Off, this racket is out of the game: not listed anywhere, no pin, no income, no fights, and it does not count in its district. What you had there is kept and comes back when you switch it on.")
    public let onGlenGarage: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Rackets")
    @runtimeProperty("ModSettings.category.order", "7")
    @runtimeProperty("ModSettings.displayName", "Wellsprings card room")
    @runtimeProperty("ModSettings.description", "Heywood. Off, this racket is out of the game: not listed anywhere, no pin, no income, no fights, and it does not count in its district. What you had there is kept and comes back when you switch it on.")
    public let onWellsCards: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Rackets")
    @runtimeProperty("ModSettings.category.order", "7")
    @runtimeProperty("ModSettings.displayName", "Japantown karaoke lounge")
    @runtimeProperty("ModSettings.description", "Westbrook. Off, this racket is out of the game: not listed anywhere, no pin, no income, no fights, and it does not count in its district. What you had there is kept and comes back when you switch it on.")
    public let onJptKaraoke: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Rackets")
    @runtimeProperty("ModSettings.category.order", "7")
    @runtimeProperty("ModSettings.displayName", "North Oak private casino")
    @runtimeProperty("ModSettings.description", "Westbrook. Off, this racket is out of the game: not listed anywhere, no pin, no income, no fights, and it does not count in its district. What you had there is kept and comes back when you switch it on.")
    public let onNokCasino: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Rackets")
    @runtimeProperty("ModSettings.category.order", "7")
    @runtimeProperty("ModSettings.displayName", "Arroyo scrapyard")
    @runtimeProperty("ModSettings.description", "Santo Domingo. Off, this racket is out of the game: not listed anywhere, no pin, no income, no fights, and it does not count in its district. What you had there is kept and comes back when you switch it on.")
    public let onArroyoScrap: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Rackets")
    @runtimeProperty("ModSettings.category.order", "7")
    @runtimeProperty("ModSettings.displayName", "Rancho Coronado gun table")
    @runtimeProperty("ModSettings.description", "Santo Domingo. Off, this racket is out of the game: not listed anywhere, no pin, no income, no fights, and it does not count in its district. What you had there is kept and comes back when you switch it on.")
    public let onRanchoGuns: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Rackets")
    @runtimeProperty("ModSettings.category.order", "7")
    @runtimeProperty("ModSettings.displayName", "Wellsprings fight gym")
    @runtimeProperty("ModSettings.description", "Heywood. Off, this racket is out of the game: not listed anywhere, no pin, no income, no fights, and it does not count in its district. What you had there is kept and comes back when you switch it on.")
    public let onWellsGym: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Rackets")
    @runtimeProperty("ModSettings.category.order", "7")
    @runtimeProperty("ModSettings.displayName", "West Wind stim lab")
    @runtimeProperty("ModSettings.description", "Pacifica. Off, this racket is out of the game: not listed anywhere, no pin, no income, no fights, and it does not count in its district. What you had there is kept and comes back when you switch it on.")
    public let onWestwindLab: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Rackets")
    @runtimeProperty("ModSettings.category.order", "7")
    @runtimeProperty("ModSettings.displayName", "Downtown members' club")
    @runtimeProperty("ModSettings.description", "City Center. Off, this racket is out of the game: not listed anywhere, no pin, no income, no fights, and it does not count in its district. What you had there is kept and comes back when you switch it on.")
    public let onDowntownClub: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Rackets")
    @runtimeProperty("ModSettings.category.order", "7")
    @runtimeProperty("ModSettings.displayName", "Downtown loan book")
    @runtimeProperty("ModSettings.description", "City Center. Off, this racket is out of the game: not listed anywhere, no pin, no income, no fights, and it does not count in its district. What you had there is kept and comes back when you switch it on.")
    public let onDtnLoans: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Rackets")
    @runtimeProperty("ModSettings.category.order", "7")
    @runtimeProperty("ModSettings.displayName", "Dogtown airdrop salvage")
    @runtimeProperty("ModSettings.description", "Dogtown. Off, this racket is out of the game: not listed anywhere, no pin, no income, no fights, and it does not count in its district. What you had there is kept and comes back when you switch it on.")
    public let onDogtownSalvage: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Rackets")
    @runtimeProperty("ModSettings.category.order", "7")
    @runtimeProperty("ModSettings.displayName", "Dogtown fight arena")
    @runtimeProperty("ModSettings.description", "Dogtown. Off, this racket is out of the game: not listed anywhere, no pin, no income, no fights, and it does not count in its district. What you had there is kept and comes back when you switch it on.")
    public let onDogtownArena: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Rackets")
    @runtimeProperty("ModSettings.category.order", "7")
    @runtimeProperty("ModSettings.displayName", "Badlands highway toll")
    @runtimeProperty("ModSettings.description", "Badlands. Off, this racket is out of the game: not listed anywhere, no pin, no income, no fights, and it does not count in its district. What you had there is kept and comes back when you switch it on.")
    public let onBadToll: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Rackets")
    @runtimeProperty("ModSettings.category.order", "7")
    @runtimeProperty("ModSettings.displayName", "Border smuggling run")
    @runtimeProperty("ModSettings.description", "Badlands. Off, this racket is out of the game: not listed anywhere, no pin, no income, no fights, and it does not count in its district. What you had there is kept and comes back when you switch it on.")
    public let onBadRun: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Rackets")
    @runtimeProperty("ModSettings.category.order", "7")
    @runtimeProperty("ModSettings.displayName", "Badlands wreck yard")
    @runtimeProperty("ModSettings.description", "Badlands. Off, this racket is out of the game: not listed anywhere, no pin, no income, no fights, and it does not count in its district. What you had there is kept and comes back when you switch it on.")
    public let onBadWrecks: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Rackets")
    @runtimeProperty("ModSettings.category.order", "7")
    @runtimeProperty("ModSettings.displayName", "Northside chop clinic")
    @runtimeProperty("ModSettings.description", "Watson. Off, this racket is out of the game: not listed anywhere, no pin, no income, no fights, and it does not count in its district. What you had there is kept and comes back when you switch it on.")
    public let onNidClinic: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Rackets")
    @runtimeProperty("ModSettings.category.order", "7")
    @runtimeProperty("ModSettings.displayName", "Northside scrap press")
    @runtimeProperty("ModSettings.description", "Watson. Off, this racket is out of the game: not listed anywhere, no pin, no income, no fights, and it does not count in its district. What you had there is kept and comes back when you switch it on.")
    public let onNidPress: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Rackets")
    @runtimeProperty("ModSettings.category.order", "7")
    @runtimeProperty("ModSettings.displayName", "Kabuki joytoy co-op")
    @runtimeProperty("ModSettings.description", "Watson. Off, this racket is out of the game: not listed anywhere, no pin, no income, no fights, and it does not count in its district. What you had there is kept and comes back when you switch it on.")
    public let onKabCoop: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Rackets")
    @runtimeProperty("ModSettings.category.order", "7")
    @runtimeProperty("ModSettings.displayName", "Northside harvest den")
    @runtimeProperty("ModSettings.description", "Watson. Off, this racket is out of the game: not listed anywhere, no pin, no income, no fights, and it does not count in its district. What you had there is kept and comes back when you switch it on.")
    public let onNidHarvest: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Rackets")
    @runtimeProperty("ModSettings.category.order", "7")
    @runtimeProperty("ModSettings.displayName", "Little China mahjong house")
    @runtimeProperty("ModSettings.description", "Watson. Off, this racket is out of the game: not listed anywhere, no pin, no income, no fights, and it does not count in its district. What you had there is kept and comes back when you switch it on.")
    public let onLcMahjong: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Rackets")
    @runtimeProperty("ModSettings.category.order", "7")
    @runtimeProperty("ModSettings.displayName", "Vista del Rey bookmaker")
    @runtimeProperty("ModSettings.description", "Heywood. Off, this racket is out of the game: not listed anywhere, no pin, no income, no fights, and it does not count in its district. What you had there is kept and comes back when you switch it on.")
    public let onReyBookie: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Rackets")
    @runtimeProperty("ModSettings.category.order", "7")
    @runtimeProperty("ModSettings.displayName", "Vista del Rey body shop")
    @runtimeProperty("ModSettings.description", "Heywood. Off, this racket is out of the game: not listed anywhere, no pin, no income, no fights, and it does not count in its district. What you had there is kept and comes back when you switch it on.")
    public let onReyBodyshop: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Rackets")
    @runtimeProperty("ModSettings.category.order", "7")
    @runtimeProperty("ModSettings.displayName", "Rancho Coronado still")
    @runtimeProperty("ModSettings.description", "Santo Domingo. Off, this racket is out of the game: not listed anywhere, no pin, no income, no fights, and it does not count in its district. What you had there is kept and comes back when you switch it on.")
    public let onRanchoStill: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Rackets")
    @runtimeProperty("ModSettings.category.order", "7")
    @runtimeProperty("ModSettings.displayName", "Coastview cold storage")
    @runtimeProperty("ModSettings.description", "Pacifica. Off, this racket is out of the game: not listed anywhere, no pin, no income, no fights, and it does not count in its district. What you had there is kept and comes back when you switch it on.")
    public let onCviFreezer: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Rackets")
    @runtimeProperty("ModSettings.category.order", "7")
    @runtimeProperty("ModSettings.displayName", "Coastview harvest den")
    @runtimeProperty("ModSettings.description", "Pacifica. Off, this racket is out of the game: not listed anywhere, no pin, no income, no fights, and it does not count in its district. What you had there is kept and comes back when you switch it on.")
    public let onCviHarvest: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Rackets")
    @runtimeProperty("ModSettings.category.order", "7")
    @runtimeProperty("ModSettings.displayName", "West Wind strip-out crew")
    @runtimeProperty("ModSettings.description", "Pacifica. Off, this racket is out of the game: not listed anywhere, no pin, no income, no fights, and it does not count in its district. What you had there is kept and comes back when you switch it on.")
    public let onWwdStrip: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Rackets")
    @runtimeProperty("ModSettings.category.order", "7")
    @runtimeProperty("ModSettings.displayName", "Dogtown parts freezer")
    @runtimeProperty("ModSettings.description", "Dogtown. Off, this racket is out of the game: not listed anywhere, no pin, no income, no fights, and it does not count in its district. What you had there is kept and comes back when you switch it on.")
    public let onDogtownParts: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Rackets")
    @runtimeProperty("ModSettings.category.order", "7")
    @runtimeProperty("ModSettings.displayName", "Dogtown breakers' yard")
    @runtimeProperty("ModSettings.description", "Dogtown. Off, this racket is out of the game: not listed anywhere, no pin, no income, no fights, and it does not count in its district. What you had there is kept and comes back when you switch it on.")
    public let onDogtownBreakers: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Rackets")
    @runtimeProperty("ModSettings.category.order", "7")
    @runtimeProperty("ModSettings.displayName", "Badlands raider camp")
    @runtimeProperty("ModSettings.description", "Badlands. Off, this racket is out of the game: not listed anywhere, no pin, no income, no fights, and it does not count in its district. What you had there is kept and comes back when you switch it on.")
    public let onBadCamp: Bool = true;

    @runtimeProperty("ModSettings.mod", "Crime Empire")
    @runtimeProperty("ModSettings.category", "Rackets")
    @runtimeProperty("ModSettings.category.order", "7")
    @runtimeProperty("ModSettings.displayName", "Corpo Plaza chrome drop")
    @runtimeProperty("ModSettings.description", "City Center. Off, this racket is out of the game: not listed anywhere, no pin, no income, no fights, and it does not count in its district. What you had there is kept and comes back when you switch it on.")
    public let onCpzDrop: Bool = true;

    // One switch for each racket in CEConfig.Businesses(); one without is on.
    public func RacketOn(id: String) -> Bool {
        switch id {
            case "kabuki_bd": return this.onKabukiBd;
            case "heywood_chop": return this.onHeywoodChop;
            case "jpt_pachinko": return this.onJptPachinko;
            case "arroyo_clinic": return this.onArroyoClinic;
            case "pacifica_arms": return this.onPacificaArms;
            case "cvi_relay": return this.onCviRelay;
            case "dogtown_market": return this.onDogtownMarket;
            case "lc_clinic": return this.onLcClinic;
            case "nid_foundry": return this.onNidFoundry;
            case "glen_garage": return this.onGlenGarage;
            case "wells_cards": return this.onWellsCards;
            case "jpt_karaoke": return this.onJptKaraoke;
            case "nok_casino": return this.onNokCasino;
            case "arroyo_scrap": return this.onArroyoScrap;
            case "rancho_guns": return this.onRanchoGuns;
            case "wells_gym": return this.onWellsGym;
            case "westwind_lab": return this.onWestwindLab;
            case "downtown_club": return this.onDowntownClub;
            case "dtn_loans": return this.onDtnLoans;
            case "dogtown_salvage": return this.onDogtownSalvage;
            case "dogtown_arena": return this.onDogtownArena;
            case "bad_toll": return this.onBadToll;
            case "bad_run": return this.onBadRun;
            case "bad_wrecks": return this.onBadWrecks;
            case "nid_clinic": return this.onNidClinic;
            case "nid_press": return this.onNidPress;
            case "kab_coop": return this.onKabCoop;
            case "nid_harvest": return this.onNidHarvest;
            case "lc_mahjong": return this.onLcMahjong;
            case "rey_bookie": return this.onReyBookie;
            case "rey_bodyshop": return this.onReyBodyshop;
            case "rancho_still": return this.onRanchoStill;
            case "cvi_freezer": return this.onCviFreezer;
            case "cvi_harvest": return this.onCviHarvest;
            case "wwd_strip": return this.onWwdStrip;
            case "dogtown_parts": return this.onDogtownParts;
            case "dogtown_breakers": return this.onDogtownBreakers;
            case "bad_camp": return this.onBadCamp;
            case "cpz_drop": return this.onCpzDrop;
        }
        return true;
    }

    public func HasRacketSwitch(id: String) -> Bool {
        switch id {
            case "kabuki_bd": return true;
            case "heywood_chop": return true;
            case "jpt_pachinko": return true;
            case "arroyo_clinic": return true;
            case "pacifica_arms": return true;
            case "cvi_relay": return true;
            case "dogtown_market": return true;
            case "lc_clinic": return true;
            case "nid_foundry": return true;
            case "glen_garage": return true;
            case "wells_cards": return true;
            case "jpt_karaoke": return true;
            case "nok_casino": return true;
            case "arroyo_scrap": return true;
            case "rancho_guns": return true;
            case "wells_gym": return true;
            case "westwind_lab": return true;
            case "downtown_club": return true;
            case "dtn_loans": return true;
            case "dogtown_salvage": return true;
            case "dogtown_arena": return true;
            case "bad_toll": return true;
            case "bad_run": return true;
            case "bad_wrecks": return true;
            case "nid_clinic": return true;
            case "nid_press": return true;
            case "kab_coop": return true;
            case "nid_harvest": return true;
            case "lc_mahjong": return true;
            case "rey_bookie": return true;
            case "rey_bodyshop": return true;
            case "rancho_still": return true;
            case "cvi_freezer": return true;
            case "cvi_harvest": return true;
            case "wwd_strip": return true;
            case "dogtown_parts": return true;
            case "dogtown_breakers": return true;
            case "bad_camp": return true;
            case "cpz_drop": return true;
        }
        return false;
    }

    // For the tests.
    public func SetRacketOn(id: String, on: Bool) -> Void {
        switch id {
            case "kabuki_bd": this.onKabukiBd = on; break;
            case "heywood_chop": this.onHeywoodChop = on; break;
            case "jpt_pachinko": this.onJptPachinko = on; break;
            case "arroyo_clinic": this.onArroyoClinic = on; break;
            case "pacifica_arms": this.onPacificaArms = on; break;
            case "cvi_relay": this.onCviRelay = on; break;
            case "dogtown_market": this.onDogtownMarket = on; break;
            case "lc_clinic": this.onLcClinic = on; break;
            case "nid_foundry": this.onNidFoundry = on; break;
            case "glen_garage": this.onGlenGarage = on; break;
            case "wells_cards": this.onWellsCards = on; break;
            case "jpt_karaoke": this.onJptKaraoke = on; break;
            case "nok_casino": this.onNokCasino = on; break;
            case "arroyo_scrap": this.onArroyoScrap = on; break;
            case "rancho_guns": this.onRanchoGuns = on; break;
            case "wells_gym": this.onWellsGym = on; break;
            case "westwind_lab": this.onWestwindLab = on; break;
            case "downtown_club": this.onDowntownClub = on; break;
            case "dtn_loans": this.onDtnLoans = on; break;
            case "dogtown_salvage": this.onDogtownSalvage = on; break;
            case "dogtown_arena": this.onDogtownArena = on; break;
            case "bad_toll": this.onBadToll = on; break;
            case "bad_run": this.onBadRun = on; break;
            case "bad_wrecks": this.onBadWrecks = on; break;
            case "nid_clinic": this.onNidClinic = on; break;
            case "nid_press": this.onNidPress = on; break;
            case "kab_coop": this.onKabCoop = on; break;
            case "nid_harvest": this.onNidHarvest = on; break;
            case "lc_mahjong": this.onLcMahjong = on; break;
            case "rey_bookie": this.onReyBookie = on; break;
            case "rey_bodyshop": this.onReyBodyshop = on; break;
            case "rancho_still": this.onRanchoStill = on; break;
            case "cvi_freezer": this.onCviFreezer = on; break;
            case "cvi_harvest": this.onCviHarvest = on; break;
            case "wwd_strip": this.onWwdStrip = on; break;
            case "dogtown_parts": this.onDogtownParts = on; break;
            case "dogtown_breakers": this.onDogtownBreakers = on; break;
            case "bad_camp": this.onBadCamp = on; break;
            case "cpz_drop": this.onCpzDrop = on; break;
        }
    }

    public func Register() -> Void {
        CESettings.Listen(this);
    }

    public func Unregister() -> Void {
        CESettings.Unlisten(this);
    }

    @if(ModuleExists("ModSettingsModule"))
    private static func Listen(s: ref<CESettings>) -> Void {
        ModSettings.RegisterListenerToClass(s);
    }

    @if(!ModuleExists("ModSettingsModule"))
    private static func Listen(s: ref<CESettings>) -> Void {}

    @if(ModuleExists("ModSettingsModule"))
    private static func Unlisten(s: ref<CESettings>) -> Void {
        ModSettings.UnregisterListenerToClass(s);
    }

    @if(!ModuleExists("ModSettingsModule"))
    private static func Unlisten(s: ref<CESettings>) -> Void {}
}
