# Playtesting

[<< back to the front page](../README.md)

The automated tests check the rules and the simulation checks the economy. Neither can say whether it is any fun. This is how to find that out in about three hours instead of a whole playthrough: four short slices, each from its own save. Take one an evening, slice 1 first. Has quest spoilers.

| Slice | Save | Setup | Time |
|---|---|---|---|
| [1. First hour](#1-first-hour) | early, before you own anything | none | 60 min |
| [2. Under pressure](#2-under-pressure) | after The Heist, well before the end | `playtest("pressure")` | 45 min |
| [3. Kingpin](#3-kingpin) | any after The Heist, the city open | `playtest("kingpin")` | 45 min |
| [4. Late story](#4-late-story) | late, before Embers | `playtest("late")` | 30 min |

## Before each slice

1. Load the save. **The setups wipe that save's empire, bankroll included** (V's own eddies stay), so keep the original. Autosaves made from here on hold the new empire too.
2. In the CET console, run the slice's setup:
   ```lua
   GetMod("CrimeEmpire").playtest("pressure")
   ```
   It says "is ready" on screen, or that it has problems. In the console it lists anything that did not take, rackets without a spot (no fights happen there: on a save from before The Heist that is most of them), and most settings that aren't the default. Check by hand that **The empire and the fixers** is on *Affects pay* and **The Relic** on *Full*.
3. **Save to a new slot**, named after the slice. After tuning, the same slice can be played again from there.
4. Run `GetMod("CrimeEmpire").notes()` and copy the line it prints to a copy of the [note sheet](PLAYTEST-NOTES.md).

**Beside CyberBane:** `playtest("cyberbane")` builds the kingpin empire for a game with [CyberBane](GUIDE.md#with-cyberbane) installed: Watson and Heywood locked down, the Valentinos friendly and the Animals angry. Things to try: the Gangs page (each gang's standing on the street, and the districts that are yours there too), CyberBane's Streets and History pages after paying a gang tribute, the Crew page's **Send them**, and an attack on a racket while a gang's crew is after you. The steps, as a list to tick off: [Playtest beside CyberBane](PLAYTEST-CYBERBANE.md).

## While playing

- **Let the days pass.** The empire moves once per game day, so a slice played in real time would see hardly any of it. When nothing is left that you want to do, use the game's own **Skip time** for 24 hours, as a player would.
- **No Debug tab and no console** once the slice has begun. They take away what things cost.
- **Play as you would.** Take a gig, drive around, ignore a text if you feel like it.
- **One line in the notes whenever you are bored, confused or annoyed**, or enjoyed something. Don't stop to fix it.
- A bug that blocks you: note it, load the slice's save and go on.

At the end, run `notes()` again, then answer the sheet's questions before doing anything else.

## 1. First hour

**Question:** is it clear what to do, and do you want a second racket?

**Save:** the first racket, the Kabuki BD den, takes E$12,000 and Street Cred 5. If the save already has an empire, run `GetMod("CrimeEmpire").reset()` first.

1. **0-10 min.** Find Endersité on a computer, with only what the game shows you. Note where you hesitate.
2. **10-20 min.** Take over the first racket. Go and look at it.
3. **20-45 min.** Do one job in person. Skip a day, collect, and spend the money on whatever seems best.
4. **45-60 min.** Skip days until you can afford something that matters, or until you stop caring. Note which came first, and how many days it took.

**Watch for:** words nobody explained; street money against clean money; not knowing what the next goal is; waiting with nothing to do.

**Good sign:** you want to go on when the hour is over.

## 2. Under pressure

**Question:** are attacks exciting or a chore, and are there too many texts?

**You start with** four rackets, Brick and Kenji, E$12,000, and the Tyger Claws about a day from a demand. You can't afford everything: that is the point.

1. **0-5 min.** Read the overview. Can you tell what is most urgent?
2. **5-15 min.** Skip a day. When the Tyger Claws make their move, decide as you would: pay, guard or fight. If nothing has come after three days, note that and go on.
3. **15-35 min.** Be there in person for at least one attack. Then leave one to the guards.
4. **35-45 min.** Skip two or three days and handle what comes, by phone where you can.

**Watch for:** attackers who arrive badly or get stuck; not finding the fight; losing without seeing why; texts that interrupt something better; a choice where one answer is always right.

**Also look at:** gang guards standing on the pavement and not in the road (an open question in [Status](STATUS.md)).

**Good sign:** you hesitated before at least one decision.

## 3. Kingpin

**Question:** is there still something worth deciding?

**You start with** twelve rackets, all four lieutenants, a headquarters in the Japantown pachinko parlour, E$150,000 clean, and a desk sergeant and the neighbourhood discount to pay for in clean money. The top rank is about four days off. Static is close to turning on you, and the Animals are about to move on Pacifica.

1. **0-10 min.** Go through every tab once. Which pages do you never want to open again?
2. **10-20 min.** Spend the clean money. Was there a real choice?
3. **20-35 min.** Skip a day at a time, about five in all. Each day, do only what seems worth it.
4. **35-45 min.** At the top rank, see what the story asks next. Would you do it?

**Watch for:** clicking through chores; money that no longer means anything; going in person never being worth it; lieutenants feeling alike.

**Also check:** the mouse wheel scrolls Endersité on a real computer. Take the picture for `site-districts.jpg` here: the Districts page, not cut off at the top.

**Good sign:** you lost something and minded.

## 4. Late story

**Question:** do the Relic, V's friends and the fixers land, and do they fit the story around them?

**Save:** as late as you have, before V leaves for Embers. The more of Panam's, Judy's, River's and Kerry's stories are done, the more there is to see.

**You start with** the empire of slice 3 and a crew that has begun to notice something is wrong with V.

1. **0-5 min.** Read the overview and the Crew page.
2. **5-20 min.** Skip a day at a time, about four in all. A lieutenant should bring it up on the first or second. Tell one the truth and lie to another.
3. **20-25 min.** Read the Fixers and City power pages. Would you let V's friends in?
4. **25-30 min.** Optional, the one use of the Debug tab: **Events > The Relic > Next stage** up to stage 4, then skip a day. Someone should ask who takes the chair.

**Watch for:** lines out of character; texts arriving during a serious scene; the same thing said twice; Johnny too often or too seldom.

**Good sign:** you thought about an answer instead of its numbers.

## After a slice

Put the filled-in sheet in `test-results/` (not in git). Fix what blocked you first, then what you noted in more than one slice, then the rest. Change few numbers at a time and play the same slice again from its save.

Before a release, when the slices have been played once already: the [release checklist](PLAYTEST-RELEASE.md) is all four cut down to one sitting.

What the slices can't show is how it wears over weeks. For that, leave the mod on in your own playthrough.
