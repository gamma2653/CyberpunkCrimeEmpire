# Playtest before a release

[<< back to Playtesting](PLAYTEST.md)

The four slices of [Playtesting](PLAYTEST.md), cut down to one sitting of about an hour, with what has changed since they were last played. Tick a box when you see what it says; where you see something else, write it on the line under **Seen instead**. Copy this file for each run.

**Result:**
**Date:**
**Version:**
**Save slots:**

## 0. In any save

- [x] Mod Settings > Crime Empire > Voices: Brick and Akemi Kurosu show **Voice A**
- [x] A computer's NET tab, the browser's home page: Endersité has its own logo, an accented É over magenta towers pointing down, and it is not pale or blank
- [ ] A call or a spoken text from Brick is in the recorded voice
- [ ] A call or a spoken text from Akemi is in the recorded voice

**Seen instead:**

## 1. First hour (20 min)

**Before The Heist:** a save from before Konpeki, with no empire (`GetMod("CrimeEmpire").reset()` if it has one) and **Start the story early** off.

- [x] Endersité shows `NETdir://endersite.net`, "guest | not signed in", "Rare goods and services."
- [x] Under it: "ACCOUNT HOLDERS ONLY", and that accounts are opened by introduction
- [x] No tabs, no listings, no line with bankroll or heat, and nothing that can be pressed
- [x] No text, notice or offer from the mod arrives while days pass

**After Konpeki:** a save from after The Heist, with no empire (`reset()` if it has one).

- [x] Within a few seconds a text from Ines Varga: a secure wire, "I vouched", a handle and a key
- [x] The text has nothing to answer, and it is the only one of its kind
- [x] Endersité now opens signed in, on HOME > OVERVIEW, with all five tabs
- [x] HOME > STORY has chapter 1, "A foot in the door", asking for one racket
- [x] EMPIRE > RACKETS: taking over the Kabuki BD den gives "You now run..."
- [x] One job done in person: its pay is split as the Jobs page said it would be
- [x] After a skipped day, collecting puts eddies in the bankroll and adds to "waiting for you" on EMPIRE > BOOKS

**Seen instead:**

## 2. Under pressure (15 min)

A save from after The Heist, then `GetMod("CrimeEmpire").playtest("pressure")`.

- [x] The overview says what is most urgent
- [x] Within three skipped days the Tyger Claws make their move
- [x] At a fight V is at: the attackers arrive and none is stuck where V can't reach
- [x] The count of enemies left only goes down
- [x] The fight ends when the last enemy is down
- [x] V's own people have no marker over their heads and no green outline
- [x] One attack left to the guards: the text afterwards says how it went and why

**Seen instead:**

## 3. Kingpin (20 min)

A save from after The Heist with the city open, then `GetMod("CrimeEmpire").playtest("kingpin")`.

- [ ] Every tab and every page under it opens, and the mouse wheel scrolls the long ones
- [ ] EMPIRE > BOOKS: what waits for V and the days to the next payout; the dial; "Of every E$100..." with who is paid from what
- [ ] Moving the dial changes the "Of every E$100..." row to match
- [ ] PEOPLE > JOBS: the Cut -5 and Cut +5 buttons change V's cut of a job
- [ ] Skipping days until the day count passes a multiple of 7: what was waiting is paid to V with a message, and the row goes back to nothing
- [ ] A lieutenant's text about a higher cut talks of prep and costs, and both replies fit
- [ ] In a district V has locked down, its gang neither attacks V nor is marked friendly: they can be attacked
- [ ] Gang members inside a gig or a guarded place there are as the game made them

**Seen instead:**

## 4. Late story (10 min)

A late save, before Embers, then `GetMod("CrimeEmpire").playtest("late")`.

- [ ] Within two skipped days a lieutenant brings up what is wrong with V
- [ ] Telling one the truth and lying to another both get an answer that fits
- [ ] PEOPLE > FIXERS and EMPIRE > CITY POWER read right, and nothing is said twice

**Seen instead:**

## 5. With CyberBane, as it comes

These need luck, so they hold up no release. Tick them in a run where they happen.

- [ ] An enemy breaks and runs: "One of the ... lost their nerve. Let them run.", and the count goes down by one
- [ ] The fight then ends without V chasing the runner
- [ ] An enemy who can't be found is replaced after about 90 seconds
- [ ] The count never goes up (if it does, note the time: the log has a line for each change)

**Seen instead:**

## Anything else

-
