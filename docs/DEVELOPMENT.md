# Under the hood

[<< back to the front page](../README.md)

- [Development](#development) and [adding a feature](#adding-a-feature)
- [Other mods](#other-mods): what they may ask, and CyberBane
- [Releases](#releases)
- [Layout](#layout) of the repository
- [Testing](#testing) in game and [the automated test](#automated-test)
- [Console helpers](#console-helpers-cet-console)
- [SiteKit](#sitekit), the page builder

## Development

Scripts in `tools/` run in PowerShell 7 (`pwsh`) on the modding PC. Paths default to this PC's setup; each takes parameters to override them.

- `tools/check-redscript.ps1` compiles `mod/r6/scripts` offline with redscript's `scc.exe`, against the game's own script bundle plus the dependency mods' scripts (Browser Extension, Mod Settings, Codeware, Audioware). It prints errors and warnings and exits 1 on failure. On an error scc opens a message box and waits; the script closes its own scc about a second later. Add dependencies to the `$Dependencies` list at the top. `-KeepTemp` keeps the build folder. `-Without Codeware,Audioware` or `-Without BrowserExtension,ModSettings` leaves dependencies out, to compile the `@if(!ModuleExists(...))` paths (Audioware needs Codeware and Browser Extension needs Mod Settings, so each pair goes together).
- Redscript quirk, found in game: indexing or counting a function's result directly (`ArraySize(this.GetJobs())`, `this.GetList()[0]`) gives wrong values at runtime even though it compiles. So does reading a field off one (`w.GetScale().Y`). Put the result in a local first. `python tools/lint-redscript.py` finds these (arrays always; a struct's field only for `X`, `Y`, `Z`, `W`, since it cannot tell a struct from an object) and CI runs it. A line that is right as it stands ends with `// lint: ok`.
- `tools/deploy.ps1` mirrors `mod/` into the MO2 mod folder `Crime Empire (dev)`. It refuses to run while the game or MO2 is open. It keeps `meta.ini`, `terminals.json` and a damaged one set aside as `terminals.json.bad`, and replaces everything else. `-DryRun` shows what it would do. Since it empties the folder first, it refuses a whole drive, a folder that is a link or holds one, and any folder that does not look like an earlier copy of what it deploys.
- `tools/simulate.py` (Python 3, standard library only) calculates how the economy plays out. `python tools/simulate.py --check` lists every number it reads from the `.reds` files and exits 1 when one is missing or a formula it copies has changed. CI runs that too; run it before committing a change to a number or a rule. When a formula changes on purpose, change its copy in the script too.
- `tools/package.ps1` writes `dist/CrimeEmpire-<version>.zip` with `archive/`, `bin/` and `r6/` at the root. The version is the one in `release.json`; `-Version dev` gives another name. It leaves out what is written while playing or testing (terminal spots, logs, the automated test's files) and your own voice takes.

### Adding a feature

A feature is one class in its own `.reds` file (module `CrimeEmpire`) that extends `CEFeature` from `Features.reds`, plus one line in `CrimeEmpireSystem.Features()`:

```
ArrayPush(this.m_features, new CEPhoneFeature());
```

`@addMethod` on the mod's own classes does not compile (`UNRESOLVED_REF`, or `INVALID_ANN_USE` with the module name), so a feature is handed the system and calls its public helpers (`GetFact`, `SetFact`, `AddFact`, `Roll`, `TakeMoney`, `Notify` and so on). Every method of `CEFeature` does nothing until overridden:

| Method | For |
|---|---|
| `Owner()` | its number: 1 phone, 2 crew, 3 bosses, 4 city power, 5 trouble, 6 standing and alliances, 7 gang ground, 8 story ties, 10 the site, 11 fixers, 12 the Relic, 13 errands, 14 friends of V, 15 the endgame, 16 what people say, 17 calls, 18 CyberBane, 19 V's cut, 9 the self-test's double |
| `FactKeys(sys)` | every fact it uses, without the prefix. 0 must mean "nothing yet" |
| `RunDay(sys, day)` | once per simulated day, near its end |
| `Heard(sys, event, id, amount)` | the events below |
| `Modify(sys, what, id, value)` | the numbers below |
| `Rows(sys, page)` | lines with buttons for a page |
| `Alerts(sys)` | what needs V now: top of every site page, and the overlay |
| `Command(sys, command)` | a button was pressed: `""`, or why not |
| `CallOff(sys)` | testing: cancel whatever it has staged |
| `TestStage(sys, state)` | the site's formatting tests: set your facts so your lines are at their longest (`state` 2 everything V can have, 3 everything going wrong) |
| `Tests()` | the names and tags of its tests, `CETest.Of("feature.thing.rules", "tag tag")` |
| `SelfTest(sys, name)` | runs its rules test of that name, through `sys.Check()`, each feature on a blank empire (`sys.TestBlank()`, `sys.TestForce()`) |
| `WorldTick(world, sys, player, dt)` | every tick of the world layer, about 2 seconds |
| `FightBegan`, `FightEnded(world, sys, kind, id, ...)` | a fight; `id` is the racket, `"stronghold"`, `"job"` or `"trouble"`; `kind` as in `CrimeEmpireWorld.m_kind`. In `FightBegan`, `sys.RacketOf(id)` is the racket it is at, if any. Note it there: trouble that was settled is forgotten by the time of `FightEnded` |
| `AutoTest(t, name, player)` | its world tests for `tools/autotest.ps1`, one step per call |

**Pages** for `Rows`: the site's pages `ops` (Overview), `story`, `ledger`, `rackets`, `fitout`, `network`, `base`, `money` (City power), `crew`, `jobs`, `fixers`, `districts`, `turf` (Gangs), `war`, `inbox` (Texts) and `offers`; `books` (V's cut: on the site's Books page, and on the Money page of the overlay and the terminals); `testing` (the overlay's **Debug > Events** tab); `inbox_glance` (the rows of `inbox` for whoever collects them without showing them: asking for `inbox` marks every text read); and `prompt` (offered as a choice prompt wherever V stands, with "Later" to put it off until its text changes). The overlay also shows `ops`, `crew`, `turf`, `jobs`, `fixers`, `inbox` and `money`; a terminal shows `inbox`, `crew`, `turf` and `money`. Build a row with `CERow.Make(text, note, tone).Button(label, command, enabled)`.

**Events** (`Heard`):

| Event | id | amount |
|---|---|---|
| `demand` | racket | days until the attack |
| `demand_paid` | racket | eddies paid |
| `attack` | racket | force, 1 to 3 |
| `defended` | racket | 1 V in person, 0 guards |
| `trashed` | racket | eddies stolen |
| `lost` | racket | 0 |
| `retaken` | racket | 0 |
| `bought_back` | racket | cost |
| `strike` | gang | 1 worked, 0 failed |
| `stash_hit` | gang | 1 by V, 0 by crew |
| `tribute` | gang | cost |
| `truce` | gang | 1 accepted, 0 refused (the Inbox one) |
| `boss_truce` | gang | 1 accepted, 0 refused or left unanswered (a boss's text) |
| `truce_broken` | gang | 0 |
| `blood_money` | gang | eddies paid |
| `storm` | gang | 0; an assault on its stronghold was opened |
| `raid` | racket | eddies seized |
| `payday` | `""` | eddies earned over the days just run |
| `job_done` | crew | payout |
| `job_failed` | crew | 0 |
| `crew_gone` | crew | 0 let go, 1 walked unpaid, 2 sold V out (sent before their facts are wiped) |
| `rescued` | crew | 0; out of a gang's hands |
| `ally_signed` | gang | 0 |
| `ally_left` | gang | 1 V ended it, 2 a share was missed |
| `ally_betrayed` | gang | 3 |
| `war_start` | gang A | index of gang B in `GetGangs()` |
| `war_backed` | gang | index of the gang it was backed against in `GetGangs()`, plus 1 (`sys.BackedAgainst(id, amount)`) |
| `war_end` | winner | 1 V backed the winner, -1 the loser, 0 neither |
| `broken` | gang | 0; the rackets it held are V's again, without a `retaken` |
| `rank` | `""` | the new rank, 0 to 4 |

`Heard` runs in the middle of the day loop, where takings, heat and a gang's pressure are held in locals. A handler may send messages and set its own facts; it leaves takings, heat and pressure to its `RunDay`. Events also fire during the self-test (`sys.IsQuiet()`).

**Modifiers** (`Modify`; return `value` for anything else):

| What | id | Value |
|---|---|---|
| `income` | racket | what it earns today |
| `heat` | racket | heat it draws today, in hundredths |
| `defense` | racket | its defense |
| `attack` | gang | the gang's attack strength |
| `attackers` | racket | how many come |
| `threshold` | racket | pressure at which the gang demands it |
| `demand_cost` | gang | price of paying off a demand |
| `tribute_cost` | gang | price of tribute |
| `pressure_gain` | gang | pressure gained today, before it eases off |
| `hit_chance` | gang | chance of a gang hit today, percent |
| `raid_chance` | `""` | chance of an NCPD raid today, percent |
| `raid_share` | racket | share of the takings a raid seizes, percent |
| `wash_cut` | `""` | cut for laundering, percent (2 at least) |
| `wage` | crew | daily wage |
| `skill` | crew | skill |
| `street_guards` | racket | people standing outside |

The result is used as it is, so keep it in a sensible range. Do not ask the system for the same number inside `Modify`: that never ends.

Things to know:

- With its facts at 0 a feature must change nothing, or the rules' own self-test checks fail.
- The self-test puts back the settings it knows. A feature with settings of its own puts those back itself.
- Without Codeware, `CrimeEmpireWorld` is a stub and `CrimeEmpireTest` does not exist. Put `@if(ModuleExists("Codeware"))` on an override of `WorldTick`, `FightBegan` or `FightEnded` that uses more of the world than the stub has, and on every override of `AutoTest`. Check with `-Without Codeware,Audioware`.
- Spawn with `world.Spawn` or `world.SpawnLook` under a tag of your own and remove with `world.Despawn`. `world.AddGuard(id)` puts someone on V's side in the fight under way (not in a street fight between gangs); `world.AddEnemy(id)` on the other.
- `FightEnded` reports `won` for a fight won or played out, including a street fight between gangs, whoever won it. It is false when V left or died, the fight was called off or could not be staged, the charges of a sabotage went off, or the job's vehicle was wrecked. `world.Gang()` is the gang V is up against, which for the story's lieutenant need not be the one whose turf the racket is on. It only comes after a `FightBegan`.
- A test's name is `feature.thing.rules` or `feature.thing.world`, in lowercase letters and digits, and no two are the same. `tools/autotest.ps1` stops at one that is not.

CI (`.github/workflows/ci.yml`) runs on every push and pull request. It checks the changesets and versions, Lua syntax with `luac5.1 -p`, luacheck (settings in `.luacheckrc`), that the recordings match the lines (`voices.py check`), that `.reds` files are non-empty UTF-8, what compiles and then goes wrong (`lint-redscript.py`), and that the simulator still matches the rules (`simulate.py --check`). It cannot compile redscript, because that needs the game's copyrighted scripts; run `tools/check-redscript.ps1` before pushing.

## Other mods

**For other mods:** the files in `ForMods/` are what another mod may use. Each is a module of its own, named for what it is about, so a mod guards what it uses with `@if(ModuleExists("CrimeEmpire.Fights"))` and compiles to nothing without Crime Empire. redscript compiles all mods together and can only check for a module's name, which is why they are separate.

| Module | Class | What it answers |
|---|---|---|
| `CrimeEmpire.Fights` | `CrimeEmpireFights` | `IsOn`, `Gang`, `Racket`: a fight of ours is on around V, so send nobody else |
| `CrimeEmpire.Gangs` | `CrimeEmpireGangs` | `Standing` (-100 to 100), `IsAlly`, `IsBroken` |
| `CrimeEmpire.Districts` | `CrimeEmpireDistricts` | `Control` (0 to 3), `RacketsOwned` |
| `CrimeEmpire.Rackets` | `CrimeEmpireRackets` | `HasAny`, `All`, `District`, `Gang`, `IsOwned`, `IsHeld`, `IsUnderAttack`, `HasPlace`, `Place`, `GuardPosts` |
| `CrimeEmpire.Crew` | `CrimeEmpireCrew` | `IsHired` |
| `CrimeEmpire.Events` | `CrimeEmpireListener`, `CrimeEmpireEvents` | being told: `OnFightStarted`, `OnFightEnded`, `OnRacketTaken`, `OnRacketLost` |

The rules for changing them:

- They only answer and tell. Nothing in them changes the empire.
- A file's functions keep their names and arguments. Do not add a function to a file that has been released: a mod calling it would stop every script from compiling for a player with the older Crime Empire. Something new to ask gets a new file and module, named for what it is about.
- `CrimeEmpireListener` is the exception: a new `On...` with an empty body may be added, because a mod that writes one the installed version lacks still compiles and is simply not told.
- Listeners are told from `CrimeEmpireSystem.TellListeners`, which compares with what it last saw every tick (about two seconds). So whatever way a racket becomes V's or a gang takes it, they hear of it, a little late. One that V sells is not told. What it last saw is kept by racket id, never by a place in `GetBusinesses()`: a racket that comes into that list is only noted, and one that leaves it is forgotten, without telling anybody. The first tick after a listener is added only takes note, so it is not told of what came before it. During the self-test they are put aside and hear nothing.

`Api.reds` (`CrimeEmpire.Api`, `CrimeEmpireAPI`) is what 0.2.0 and 0.2.1 offered. It stays as it is and passes every question on to the files above.

**CyberBane:** `Bane.reds` is the feature that works with [CyberBane](https://github.com/tfthushaar/CyberBane), through its extension API alone (`CyberbaneAPI`, its README's "For mod authors"). Every call sits in a function of `CEBane` that exists twice, with `@if(ModuleExists("Cyberbane.Api6"))` and without, so the rest of the feature is plain code. `BaneTexts.reds` holds the lines CyberBane shows (keys `CrimeEmpire-...`, with a dash, as it asks). What is shared is listed at the top of `Bane.reds` and in the guide. Each event about a gang or a racket is also sent on as the signal `CrimeEmpire/<event>` (CyberBane's faction id, the event's amount) for whoever listens there. Nothing of CyberBane's is copied into this repository.

To compile against it, clone CyberBane somewhere outside this repository and pass its scripts: `pwsh tools/check-redscript.ps1 -Extra <clone>\src\r6\scripts`. That is a fifth set beside the usual ones; all must pass.

## Releases

Versions and the changelog come from small files in `.changeset/`, in the format of [Changesets](https://changesets.dev) but without Node or a `package.json`. The workflow and its tools are shared: [gamma2653/workflows](https://github.com/gamma2653/workflows#without-a-packagejson).

1. A pull request that players would notice adds a file to `.changeset/`. [Its README](../.changeset/README.md) shows how and says which step to take. CI fails on one that is not well formed.
2. Once that is on `main`, `.github/workflows/release.yml` opens the pull request **Version Crime Empire**, or updates it. It uses up the files, raises the version in `release.json` and `config.lua` and writes `CHANGELOG.md`. Do not edit any of those by hand.
3. Merging it runs CI, tags `v<version>` and makes a GitHub release with `CrimeEmpire-<version>.zip` and the add-on's `ShiftingWars-<version>.zip` attached, and how to install the mod in the notes.

**Development builds:** every push to `main` also makes a numbered pre-release of what is on `main`, such as `v0.2.0-dev.3` with `CrimeEmpire-0.2.0-dev.3.zip`: the version is the one the waiting changesets will make, and their texts are its notes. The ten newest are kept, and *latest* stays the last version. It is the `dev-version` and `dev` actions of [workflows](https://github.com/gamma2653/workflows#development-builds). Versions are what goes to Nexus; the development build stays on GitHub.

Neither CI nor the release can compile redscript. Before merging the version pull request, run `tools/check-redscript.ps1` and the [automated test](#automated-test) on what is on `main`.

GitHub starts no CI for a pull request that a workflow opened; the release runs it after the merge. The repository needs one setting: *Settings > Actions > General > Allow GitHub Actions to create and approve pull requests*.

The CET log says which version is loaded.

## Layout

```
mod/r6/scripts/CrimeEmpire/
  Empire.reds          the rules: CrimeEmpireSystem (businesses, takings, heat, raids, buy, expand, collect, bribe)
  Site.reds            joins the Endersité site to Browser Extension: which page, and what its buttons do
  Settings.reds        Mod Settings options
  SitePages.reds       what each page of the site says, as blocks
  SiteTest.reds        the site's formatting tests
  Features.reds        plug-in points: the base class for a feature in a file of its own
  Cut.reds             V's cut of what comes in, and who notices
  Phone.reds           texts with replies, and the prompt to answer from anywhere
  Dialogue.reds        what people say, as subtitles, one text after another
  Calls.reds           lieutenants as contacts: when they ring, the call itself, and V calling them
  PhoneApp.reds        their texts as threads in the phone's Messages, with Phone Extension Framework
  Voices.reds          the recordings of what people say, played by Audioware
  ForMods/             what other mods may ask and be told, a module for each subject
  Api.reds             the same as 0.2.1 had it (CrimeEmpire.Api); kept, and nothing is added
  Bane.reds            working with CyberBane, through its API
  BaneTexts.reds       the lines CyberBane shows for us
  Crew.reds            lieutenants in person: standing, coming along, turning on V
  Bosses.reds          rival bosses: grudges, truces, vendettas
  Standing.reds        how each gang stands with V, and alliances
  Power.reds           city power: the precinct, the crew on call, the discount
  Pins.reds            our map pins: badge, name, never hidden behind another icon
  Ground.reds          the ground each gang holds, and its guards
  Trouble.reds         drive-bys, sabotage, kidnappings, stash raids
  Ties.reds            what V did in the game's own quests, and what the gangs make of it
  Fixers.reds          what the city's fixers think of V, and what it costs
  Relic.reds           lieutenants noticing the Relic: confiding, covering, rumours, disputes, succession
  Errands.reds         something personal, one errand per lieutenant
  Friends.reds         Panam, Judy, River and Kerry helping the empire
  Endgame.reds         what clean money arranges before Embers, and lifepath starts
  Territory.reds       fast-travel spots, war and story data and text
  Arrivals.reds        attackers in cars: whose, how many to one, when they get out
  World.reds           hostile turf, and every street fight (Codeware spawning, map pins)
  AutoTest.reds        the automated test, game side (see Automated test)
mod/r6/scripts/SiteKit/  the page builder (see SiteKit)
mod/bin/x64/plugins/cyber_engine_tweaks/mods/CrimeEmpire/
  init.lua             CET events, day clock, overlay
  modules/config.lua   Lua-side settings (tick interval, terminal range)
  modules/gameapi.lua  player, session check, on-screen messages
  modules/empire.lua   thin layer over CrimeEmpireSystem for the overlay and terminal
  modules/playtest.lua      setups for playtesting, part of the way up (see docs/PLAYTEST.md)
  modules/autotest.lua      the automated test, Lua side: loads the test save, writes the results, quits
  modules/ui.lua       ImGui window; draws a snapshot and returns the clicked action
  modules/terminals.lua     terminal spots, saved to terminals.json
  modules/terminalmenu.lua  the menu at a terminal (operations, rackets, texts, crew, turf, money), and the prompts away from one
  modules/choicemenu.lua    native-looking choice list driven from Lua
addons/ShiftingWars/   a small mod of its own for CyberBane, packed beside this one
tools/
  check-redscript.ps1  compiles the scripts offline (see Development)
  lint-redscript.py    finds redscript that compiles and then goes wrong
  deploy.ps1           copies the mod into Mod Organizer
  package.ps1          makes the zip
  autotest.ps1         plays the tests in the game (see Automated test)
  simulate.py          plays the economy offline with the numbers in the .reds files (see Balance)
  voices.py            checks, lists and makes the recordings (see Voices)
  record.py            a page for recording the lines yourself (record.html)
  portraits.py         draws and packs the lieutenants' pictures (see Portraits)
  journal.py           makes the mod's journal entries from the racket table (see Journal entries)
voice/                 the lines that are spoken, and a clip of each voice
art/portraits/         the lieutenants' pictures, one file each
mod/archive/pc/mod/    CrimeEmpire.archive: those pictures, as the game reads them
```

## Voices

What people say follows [How people talk](STREETSLANG.md): the glossary, and who uses which words.

`voice/lines.json` holds who speaks, how each voice was described, and every line with a recording. The files are in `mod/r6/audioware/CrimeEmpire/<who>/<voice>/`, listed for Audioware in `manifest.yml` there. A file's name holds a number made from who says the line and its exact words, so **a line that is reworded in the scripts loses its recording** until it is changed in `lines.json` too and made again. `python tools/voices.py check` finds that, and CI runs it.

**Recording them yourself:** `python tools/record.py` (or `--who brick,kenji`) opens a page with every line of everybody's, one at a time. It carries on where you stopped. Space starts and stops, Enter goes to the next, N to the next without a take, E plays the generated example, T your own take, Delete clears it (the recording is set aside as `.before.wav` and the line counts as not recorded). W changes the wording: that is only noted in `voice/takes/edits.json`, with the line it was, and the take stays with the line. To apply one, change the scripts and `lines.json`, rename its take in `voice/takes` to the line's new number, make the generated voices again and drop it from `edits.json`. Leave a short breath after pressing Space: the first moment is cut, with the sound of the key. Each take is kept as recorded in `voice/takes` of the main checkout, also from a worktree (the one before it stays as `.before.wav`), and goes into the mod trimmed, levelled and with the phone effect, as voice `r` in `mod/r6/audioware/CrimeEmpireTakes`. Then deploy, and turn on **Your own recordings** in the settings; lines without a take keep the chosen voice. Takes are private: git ignores both folders and `package.ps1` leaves them out of the zip.

**Recordings that come with the mod:** Brick's and Akemi Kurosu's **Voice A** is a person, and their default voice. To add or update somebody's, and only with a yes from whoever recorded them: `python tools/record.py --ship brick,tyger`. It makes all their finished takes anew from the recordings, gives the person `recorded` in `lines.json`, copies the takes to voice `h` in `mod/r6/audioware/CrimeEmpire/<who>/`, which is in git and in the zip, drops those of reworded lines, writes the list and runs the check. The raw ones stay private. A line without one plays the generated voice A. Somebody with only a switch in the settings speaks with the recorded voice wherever there is one; a choice of voices, as Brick and Akemi have it, has to be added in `Settings.reds` and `CEVoices.Chosen`.

**A generated voice from your own:** put a clean clip of 10 to 15 seconds in `voice/own/brick.wav` and its exact words in `voice/own/brick.txt`, then `tools/voices.py own --who brick --models <folder>`. It says every line in that voice, as voice `o`. Nothing of it goes into this mod or into git: `voice/own/mod` is a mod by itself, to be installed beside Crime Empire. Choose **Own voice** in the settings; without that mod it is AI A. Only use your own voice, or that of somebody who agreed to it.

- Another line: add it to `lines.json` (`say` is for what is spoken differently from how it is written), then `tools/voices.py make --models <folder>`. It makes only what is missing; `--redo "some words"` makes a line again.
- A text with something in it that changes has one recording for all its forms. `CEVoices.Plain()` turns a racket's, gang's or lieutenant's name into `{racket}`, `{gang}` or `{crew}`, an amount into `#` and a number of days into `# day`, and drops what is in brackets. Write the line in `lines.json` that way, and put what is spoken instead in `say`. If too much changes, as with a job's title, the text's `Write()` sets `m.spoken` to the words that were recorded. A recording of the exact text goes first.
- To stress a word, put it in asterisks in the script: `until *someone* shows me`. It is bold in the subtitles and plain everywhere else (`CEDialogue.Unmark()`, `Styled()`). In `lines.json` it stays plain, and its recording stays the same. On the recording page, W takes asterisks too.
- `voice/romaji.json` says how a word sounds with a Japanese accent, in Latin letters. The recording page shows it under each word (R hides it) for whoever has `romaji` in `lines.json`: Akemi Kurosu. A word that isn't in it has nothing under it.
- `parts` in `lines.json` is for a line the scripts put together from several strings: `check` looks for each of them.
- Another person: also a clip per voice in `voice/refs`, and an entry in `CEVoices.People()` (at the end), `SenderOf()` and `IsHeard()` (`Voices.reds`), with a setting.
- Never make a voice from a recording of the game or of its actors, or describe one as sounding like them.
- Making them needs [Qwen3-TTS](https://github.com/QwenLM/Qwen3-TTS) (Apache 2.0) and ffmpeg. The clips were invented by its VoiceDesign model from the descriptions; the Base model then speaks every line in the clip's voice.

## Journal entries

The game shows only journal entries that ship in a journal file, so `tools/journal.py pack --wolvenkit <WolvenKit.CLI>` makes every one there can be: for each racket a defence and a retake, for each kind of job and trouble one, and one for an errand (`tools/journal.py list`). It writes `CrimeEmpireJournal.archive` and the `.archive.xl` that has [ArchiveXL](https://github.com/psiberx/cp2077-archive-xl) add them to the game's journal, with their English text. **After a new racket, run it again**, or that racket has no entries; `journal.entries.world` fails on one that is missing. `Journal.reds` finds them by name (`quests/minor_quest/ce_<what>`) and switches them between active, succeeded and failed. An entry has no marker of its own: a journal's marker is a fixed place in the file, and ours move.

## Portraits

A lieutenant's picture on V's phone is a screenshot of them as they stand in the game, redrawn in the two colours of the game's own by `tools/portraits.py draw`. `tools/portraits.py pack` puts all four in `CrimeEmpire.archive` with [WolvenKit](https://github.com/WolvenKit/WolvenKit)'s console. `init.lua` gives each a `PhoneAvatars.CrimeEmpire_<id>` record, and `CECalls.Avatar()` falls back to the game's "unknown" picture without one. How they look is fixed in `CECrewConfig.Look()`: change that and the picture has to be made again.

## Testing

The CET overlay window has a **Debug** tab; its parts are listed under "In the CET overlay" in the guide. A feature's rows for the page `testing` appear under **Events**. An attack is as angry as the gang is, or picked as hotheads, a crew or in force. Calling off a fight despawns everyone it spawned and cancels every demand, attack and retake; a wear-down stays off until V walks away. **Take V there** holds V at the spot for four seconds, until the ground is loaded. Marking a racket's spot checks that V is in its district; with Ignore Street Cred on, it marks anywhere. Numbers go through `CrimeEmpireSystem.DebugSet(what, id, value)`: add a case there and a button in `modules/ui.lua`.

The self-test runs the rules on a blank empire (buying, expanding, income, collecting, bribes, crew and wages, jobs, gang pressure and tribute, closures, offers, demands, attacks, guards, losing and retaking a racket, buying back, wearing a gang down, striking first, upgrades, rank, district control, gang wars, the story, jobs in person, loyalty, clean money, the headquarters, the plug-in points; each later feature lists its own checks in its own section, and ends by checking that a blank empire holds none of its facts) and prints one PASS or FAIL line per check to the CET console. Afterwards it puts back every Crime Empire fact, V's eddies and the settings, so it is safe to run on a real save. Save first anyway.

## Automated test

`tools/autotest.ps1` launches the game and runs the mod's tests by itself. It moves V around, checks who spawned, whether they stand on the ground, are marked and come for V, finishes each fight, takes screenshots and quits. Results go to `test-results/` (not committed); `summary.txt` there has one line per test.

Every test is named `feature.thing.kind`, and some have tags for the other features they touch:

- `rules` tests check the numbers on a blank empire of their own (the self-test, in pieces). They are over at once.
- `world` tests are played out in the street, about half a minute each.

```
pwsh tools/autotest.ps1 -Setup -FromSave ManualSave-12       # once
pwsh tools/autotest.ps1 -List                                # what there is; starts nothing
pwsh tools/autotest.ps1                                      # everything
pwsh tools/autotest.ps1 -Tests rules                         # one kind
pwsh tools/autotest.ps1 -Tests trouble                       # one feature
pwsh tools/autotest.ps1 -Tests trouble.driveby,jobs+world    # one thing, and the jobs in the street
pwsh tools/autotest.ps1 -Tests fight -Skip car               # by tag, less another
pwsh tools/autotest.ps1 -Playtest                            # the playtest setups, three days of each
pwsh tools/autotest.ps1 -TestProfile "Crime Empire Test - NCR EDO" -Enable "Night City Remembers,Street Sense" -Disable "DigitalVixen Core"
```

**Beside other mods** (the last line): `-TestProfile` names another test profile, a copy of "Crime Empire Test" made in MO2, and `-Enable` and `-Disable` switch mods on and off in it whatever the normal profile says. The test profile's mod list is written again from the normal one at every run, so a list changed by hand does not last. Look in the compile log of the run for the other mod's files: a run without them passes just as well. `tools/check-redscript.ps1` does not have the other mod, so a mistake in a part that only compiles beside it (`@if(ModuleExists(...))`) shows only in the game, as RedRequire's "versions that do not match"; `-Extra` with a folder holding a stand-in for the classes used catches it earlier.

**The site's formatting** (`-Tests site`): the rules tests build every page with four empires behind it (blank, a first racket, everything V can have, everything going wrong) in every district, and fail when a text or button does not fit its column, the page's edge or the screen, or when a button does nothing. They go by an estimate of the font's widths. `site.look.world` draws each page over the screen, compares the estimate with the width the game reports, and takes a picture of every screen. `site.computer.world` opens the site on up to four real computers in and around V's home, checks that the page begins right under the computer's tabs, and takes a picture of each. The size of the browser's own frame is written to the log each time V opens the site.

A word matches a tag or any whole part of a name; `a+b` needs both. A word that matches nothing stops the script before the game starts. After a failure or a crash it prints the command that runs only what failed or was not reached.

- It uses its own save, `ManualSave-900`, in its own MO2 profile, "Crime Empire Test". The profile follows the mod list of "Default Modified" on each run.
- Some tests say more on a save further into the story (the Relic, the fixers' calls, friends of V). Make others once with `-Setup -FromSave <save> -TestSave ManualSave-901` and pick them with `-TestSave`.
- Side jobs, tutorials and other pop-ups that open by themselves during a test are closed for V. If the game loads a save in the middle of a test, the run stops.
- The test starts once the loading screen is gone. The script presses its key, and brings the game to the front for that and for pictures, unless somebody has used the PC in the last minute.
- `INFO scene tier` lines say when the game has V in a scene (above 1). Some places count as one, the Kabuki BD shop among them.
- MO2 only lays a profile's saves over the real ones, so the mod loads the test save by exact name, stops if saving cannot be blocked, and the script backs up the real saves first and compares them by hash afterwards.
- The mod only does any of this when `autotest.json` is in its folder. The script puts it there for one run, in a mod only the test profile enables.
- It drives nothing: job vehicles are set down at the drop. Feel and balance still need a person: see [Playtesting](PLAYTEST.md).

## Console helpers (CET console)

```lua
GetMod("CrimeEmpire").advance(3)  -- simulate 3 days now
GetMod("CrimeEmpire").reset()     -- wipe this save's empire
GetMod("CrimeEmpire").placeTerminal()  -- make V's current spot a terminal
GetMod("CrimeEmpire").selftest()  -- check the rules; results in the console
GetMod("CrimeEmpire").money(50000)  -- add eddies to the bankroll, for testing
GetMod("CrimeEmpire").district()  -- print the district names where V stands
GetMod("CrimeEmpire").playtest()  -- list the playtest setups; playtest("pressure") wipes this save's empire and builds one
GetMod("CrimeEmpire").notes()     -- one line of numbers for the playtest notes
GetMod("CrimeEmpire").bane()      -- print how things stand with CyberBane
GetMod("CrimeEmpire").anger("tyger")  -- lower that gang's standing in CyberBane, for a playtest beside it
```

## SiteKit

`mod/r6/scripts/SiteKit/` draws pages for the computers in the game. It uses nothing of Crime Empire, so it can become a mod of its own; for now it ships inside this one and may still change.

- `Layout.reds` measures. A `SiteLayout` is a list of `SiteBlock` rows made of texts, buttons and bars. Sizes are estimated before anything is drawn, so a test can ask `Faults(room)` whether something is too wide or too tall.
- `View.reds` draws. Extend `SiteView`, return a layout from `Header()`, `Body()` and `Footer(long)`, and act on a button in `Pressed(action)`. The header and footer stay in place and the body scrolls: mouse wheel, W and S, the arrows, or buttons with the actions `SiteView.Up()` and `SiteView.Down()`. `Tone`, `Dark` and `Font` can be overridden for another look.
- `BuildToFit(game, width, zoom)` returns the widget to hand to Browser Extension, for a page made for this width. It reads the browser window's size a moment later and draws the page again to fit; a zoom above 1 makes everything larger on a narrower page, so lay pages out for `m_width` and not for a fixed one. `SiteFit` has the numbers, and the CET log says what each window came to. The page also begins above the place the browser gives it, over the address bar, right under the computer's own tabs. The test `site.computer.world` opens the site on the real computers in V's home and takes pictures.
- `Build(game, width, height, scale)` does the same at a fixed size. It returns the widget to hand to Browser Extension. Call `Close()` when the page goes away, or it keeps listening to the wheel.

```swift
public class MyPage extends SiteView {
    public func Body() -> ref<SiteLayout> {
        let page = SiteLayout.Of(this.m_width);
        page.Head("HELLO", "a note on the right");
        page.Add(SiteBlock.Row(0).Text("Something for sale", 34, 0, 0.0).Button("Buy", "buy", true, false));
        return page;
    }
    public func Pressed(action: String) -> Void { /* "buy" */ }
}
```
