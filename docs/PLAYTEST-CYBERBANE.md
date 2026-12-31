# Playtest beside CyberBane

[<< back to Playtesting](PLAYTEST.md)

A checklist for trying Crime Empire with [CyberBane](GUIDE.md#with-cyberbane) installed. Tick a box when you see what it says; where you see something else, write it on the line under **Seen instead**. Copy this file for each run.

**Result:** complete. Every box in every section was seen in game.
**Date:** 2026-12-30 (started 2026-12-29)
**CyberBane version:** 3.1.0
**Save slot:**

## Setup

- [ x ] MO2 profile with CyberBane switched on, NumLock on (the CET key needs it)
- [ x ] Loaded a save from after The Heist with the city open
- [ x ] Ran `GetMod("CrimeEmpire").playtest("cyberbane")` in the CET console
- [ x ] The message on screen said the setup **is ready** (not "has problems")
- [ x ] Saved to a **new** slot

## 1. Your districts on the street

- [ x ] Endersité, CITY > GANGS: "Watson is yours on the street too"
- [ x ] Endersité, CITY > GANGS: "Heywood is yours on the street too"
- [ x ] CyberBane's Hub, Streets page: Watson is held by "Your rackets"
- [ x ] CyberBane's Hub, Streets page: Heywood is held by "Your rackets"

Seen instead:

## 2. A deal counts over there

- [ x ] Paid the Valentinos tribute in Endersité (CITY > GANGS)
- [ x ] CyberBane's History has a line about the tribute to the Valentinos
- [ x ] The Valentinos' standing in CyberBane's Gangs list went up

Seen instead:

## 3. A lieutenant in your street crew

- [ x ] Endersité, PEOPLE > CREW: each lieutenant has "... can run with your street crew" and a **Send them** button
- [ x ] Pressed **Send them** for Brick (if it is greyed out, write the reason it gives below)
- [ x ] Notice: "Brick runs with your street crew now."
- [ x ] Brick is listed in CyberBane's crew
- [ x ] PEOPLE > CREW now says "Brick runs with your street crew"

Seen instead:

## 4. Their grudge reaches your rackets

- [ x ] Ran `GetMod("CrimeEmpire").anger("animals")` in the CET console until it says posture 3 (or shot them until CyberBane calls that gang hostile)
- [ x ] Endersité, CITY > GANGS: "On the street the ... are hostile"
- [ x ] The line says their pressure grows faster

Seen instead:

## 5. One fight at a time

- [ x ] Started an attack on a racket (CET overlay, Crime Empire, Debug > Events)
- [ x ] Defended it; no crew of that gang came from CyberBane while it lasted
- [ x ] CyberBane's History has a line about holding a racket against that gang

Seen instead:

## 6. The off switch

- [ x ] Mod Settings, Crime Empire, The city and V: turned off **Work with CyberBane**
- [ x ] The CITY > GANGS lines from 1 and 4 are gone
- [ x ] The Crew lines from 3 are gone
- [ x ] Turned it back on; the lines are back

Seen instead:

## Anything else

Errors on screen, anything odd in either mod, anything that felt wrong:

- V's own people had a marker reading INVALID over their heads and a green outline. Fixed in #65: both are now the testing setting **Mark your own people**, off by default.
- In Heywood, locked down, the Valentinos of a Padre gig were friendly and could not be attacked. Fixed in #65: gangs on V's turf are neutral at most, and a gig's people are left as the game made them. Seen working afterwards in the log (`turf: left as the game made them`).
- Section 5 took two tries. The first time the count of enemies left went from 3 to 5 and the last one could not be found; CyberBane had logged "An enemy broke and ran". Reloaded. Fixed in #66: an enemy whose nerve CyberBane breaks counts as beaten. Why the count went up is not known; the log now records every change of it.

