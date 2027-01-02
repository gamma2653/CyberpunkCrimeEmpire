# Whose ground it is

Where the game itself puts each gang, read from the game files on 2027-01-01 (game 2.51 with
Phantom Liberty). This is the starting point the mod is meant to be true to.

## The vision

Set down by the owner on 2027-01-01:

- **Realism first.** The city the mod starts from is the one the game ships: each gang is where
  the designers put it, in the strength they gave it.
- **The empire evolves from that starting point.** What V and the gangs do changes the picture
  from there on; nothing starts from an invented map.
- **The game's own gang places come first, and ours work around them.** Where the game already
  has a gang's people standing, that is their place. What the mod adds fits round it.

The racket table, the neighbourhood table (`Ground.reds`) and any new racket are to be held
against the numbers below.

## What the game's records say

The district records in TweakDB name gangs for the seven top-level districts only. No
neighbourhood record names one.

| District | Gangs listed |
|---|---|
| Watson | Maelstrom |
| Westbrook | The Mox, Tyger Claws |
| Heywood | Valentinos |
| Santo Domingo | 6th Street |
| Pacifica | Voodoo Boys, Animals |
| Dogtown | Barghest |
| Badlands | Aldecaldos |
| City Center | none |

## Who is placed where

Placed gang characters per neighbourhood, from every active map sector (26,350 files), sorted
into neighbourhoods by the game's own area outlines. Each cell is **street + gig**: street is
encounters, street scenes, NCPD scanner spots and everyday crowds; gig is people who belong to
a fixer gig. Quest-only characters, courier ambushes, civilians, machines, captives, vendors
and the dead are left out.

These are places the designers gave a gang, not who stands there at any one moment: most are
off until a script switches them on.

| Neighbourhood | Tyger Claws | Valentinos | 6th Street | Animals | Voodoo Boys | Barghest | Maelstrom | Mox | Scavengers | Wraiths | Aldecaldos | Scrappers |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Northside | 59+26 | 1 | . | . | . | . | **360+49** | 2+2 | 105 | 7 | 0+3 | . |
| Kabuki | **153+31** | 6 | 6 | 4+9 | . | . | 12 | 51 | 31+14 | . | . | . |
| Little China | **201+29** | . | . | 7 | . | . | 39 | 4 | 21 | . | 3 | . |
| Arasaka Waterfront | . | . | . | . | . | . | . | . | . | . | . | . |
| Japantown | **275+52** | 4 | . | 5 | . | . | . | 9 | 12 | . | 1+2 | . |
| Charter Hill | 4+17 | 1 | **6+24** | . | . | . | 4 | . | . | . | . | . |
| North Oak | **15+17** | 1 | . | . | . | . | . | . | . | . | 3 | . |
| Vista del Rey | 4+1 | **218+49** | 7 | . | . | . | . | 2 | . | . | . | . |
| The Glen | 22 | **374+12** | 40+10 | . | . | . | . | . | . | . | . | . |
| Wellsprings | 4 | **125+32** | . | 22+4 | . | . | . | . | 10 | . | . | . |
| Rancho Coronado | 3 | 28 | **312+18** | 10+9 | 2 | . | . | . | 44 | 19 | 1+1 | . |
| Arroyo | 6 | 22 | **224+31** | 2 | . | . | . | . | 11 | . | . | . |
| Coastview | . | 7 | . | 37 | 48 | 16+17 | . | 1 | **172** | . | . | . |
| West Wind Estate | . | . | . | 11+11 | 45 | 21 | . | . | **95+18** | 3 | 5 | . |
| Downtown | **46** | 25 | . | 25+23 | . | . | 13 | . | 23 | . | . | . |
| Corpo Plaza | 2 | 5 | . | 12 | . | . | 11 | . | . | . | . | . |
| Dogtown | 6+7 | 0+5 | 2+5 | 11 | 49+37 | **436+57** | 10 | . | 123+76 | . | 4 | 194+4 |
| Northern Badlands | . | . | . | . | . | . | . | . | . | . | 5 | . |
| Southern Badlands | 5 | 9 | 0+6 | . | . | . | . | 4 | 5 | **234+40** | 62+4 | . |
| **All** | 805+180 | 826+98 | 597+94 | 146+58 | 149+37 | 477+74 | 449+49 | 74+2 | 658+108 | 267+40 | 84+10 | 194+4 |

The Badlands "north/south" split follows the designers' map tiles; the game's named areas all
sit under plain "Badlands". Street counts by area:

| Area | Wraiths | Aldecaldos |
|---|---|---|
| Rocky Ridge | 81 | 42 |
| Jackson Plains | 69 | 8 |
| Red Peaks | 30 | 11 |
| Rattlesnake Creek | 19 | 4 |
| Biotechnica Flats | 16 | 2 |
| Sierra Sonora | 14 | 0 |
| Laguna Bend | 5 | 0 |

## What stands out

- **Arasaka Waterfront has no gang people at all**, not even quest ones.
- **Maelstrom is Northside.** Little China and Kabuki are Tyger Claws by count, though the
  Watson record names only Maelstrom.
- **The Mox have one real home, Lizzie's in Kabuki** (51). Everywhere else is a handful.
- **Scavengers lead both Pacifica neighbourhoods**, ahead of the Voodoo Boys and the Animals,
  and are strong in Northside, Rancho Coronado, Kabuki and Dogtown. They are the third largest
  gang by placed people.
- **City Center is mixed and thin**; with gigs counted, Downtown is Animals 48 against Tyger
  Claws 46. No Voodoo Boys are placed there.
- **Charter Hill and North Oak are very thin**, and most of Charter Hill's are gig-only.
- **The Badlands are Wraith country** by nearly four to one.
- **The Scrappers are real in Dogtown** (194), but the game gives them no affiliation of their
  own: they are told apart by record name.

## Around the mod's 0.2 addresses

Horizontal distance; street / gigs. "Falls in" is by the game's own outlines.

| Racket | Falls in | Within 150 m | Within 300 m |
|---|---|---|---|
| kabuki_bd | Kabuki | Tyger Claws 24, Scavengers 9, Maelstrom 3 / Tyger Claws 9, Scavengers 6 | Tyger Claws 74, Maelstrom 49, Scavengers 30, Mox 1 / Tyger Claws 18, Scavengers 6, Animals 3, Mox 2 |
| heywood_chop | The Glen | Valentinos 7, 6th Street 3 | Valentinos 40, 6th Street 3 |
| jpt_pachinko | Japantown | Tyger Claws 31, Mox 6, Scavengers 1, Aldecaldos 1 / Tyger Claws 7 | Tyger Claws 73, Mox 6, Scavengers 3, Valentinos 3, Aldecaldos 1 / Tyger Claws 9 |
| arroyo_clinic | Arroyo | 6th Street 8 | **Valentinos 56**, 6th Street 28 / 6th Street 2 |
| pacifica_arms | Coastview | Voodoo Boys 15, Scavengers 3, Animals 2 | Scavengers 31, Barghest 23, Voodoo Boys 22, Animals 10, Mox 1 |
| cc_databroker | Corpo Plaza | Maelstrom 5, Tyger Claws 2 | Maelstrom 11, Animals 7, Tyger Claws 3 |
| lc_clinic | Little China | Tyger Claws 35, Animals 2, Mox 1 | Tyger Claws 108, Maelstrom 5, Animals 4, Mox 2 |
| waterfront_skim | Arasaka Waterfront | none | none |
| glen_garage | The Glen | Valentinos 22, 6th Street 9 | Valentinos 160, 6th Street 22, Tyger Claws 14 / Valentinos 12 |
| wells_cards | Wellsprings | Valentinos 18, Animals 1 / Valentinos 9 | Valentinos 71, Animals 19 / Valentinos 20 |
| jpt_karaoke | Japantown | Tyger Claws 21, Mox 6 / Tyger Claws 6 | Tyger Claws 71, Mox 6, Scavengers 3, Aldecaldos 1 / Tyger Claws 9 |
| charter_escort | Charter Hill | Maelstrom 4 | Tyger Claws 16, Valentinos 7, Maelstrom 4 / Tyger Claws 10 |
| arroyo_scrap | **Rancho Coronado** | 6th Street 12 / Aldecaldos 1 | 6th Street 54, Valentinos 2 / Aldecaldos 1 |
| rancho_guns | Rancho Coronado | 6th Street 21, Valentinos 6, Animals 1 | 6th Street 33, Valentinos 6, Scavengers 3, Animals 1 |
| coast_pit | Coastview | Animals 14, Voodoo Boys 2, 6th Street 1 | Animals 27, Valentinos 5, Barghest 5, Voodoo Boys 4, 6th Street 3, Scavengers 2 / Barghest 17, 6th Street 5 |
| westwind_lab | **Coastview** | Voodoo Boys 4, Animals 3 | Animals 27, Scavengers 7, Barghest 7, Valentinos 5, Voodoo Boys 4, 6th Street 3 / Barghest 20, 6th Street 5 |
| downtown_club | Downtown | Animals 4, Scavengers 3 | Animals 12, Tyger Claws 3, Scavengers 3 / Animals 14 |
| corpo_skim | Corpo Plaza | none | Valentinos 6 / Valentinos 12 |

Two are not in the neighbourhood their name says: the West Wind stim lab is in Coastview, about
107 m from the pit fights, and the Arroyo scrapyard is inside Rancho Coronado.

## Where the three without a racket of their own are densest

People of that gang within 75 m, street and gigs together. Each point is a real placed
person's position; none has been looked at in game.

| Gang | Where | x, y, z | People |
|---|---|---|---|
| Mox | Lizzie's Bar, Kabuki | -1194.7, 1563.5, 17.7 | 51 (7 Tyger Claws near) |
| Mox | Japantown | -718.5, 866.3, 20.3 | 3 |
| Mox | Japantown | -607.6, 891.4, 20.0 | 3 |
| Scavengers | Coastview | -2334.1, -2255.8, 12.3 | 23, no other gang |
| Scavengers | Coastview | -2107.7, -1901.9, 7.7 | 21 |
| Scavengers | Kabuki | -1134.0, 2159.4, 13.3 | 20, no other gang |
| Scavengers | West Wind Estate | -2542.0, -2388.2, 16.2 | 37, about half from a gig |
| Scavengers | Dogtown | -2250.5, -2960.2, 111.1 | 26 |
| Maelstrom | Northside | -1824.3, 2540.3, 26.0 | 23, no other gang |
| Maelstrom | Northside | -735.3, 1962.3, 48.6 | 21 |
| Maelstrom | Northside, near Kabuki | -1279.0, 2164.4, 15.8 | 20 |
| Maelstrom | Northside | -1362.7, 2763.2, 17.2 | 22, 10 from a gig |

## How it was read, and how far to trust it

The scripts and the raw tables (`results.txt`) are in `tools/gang-ground/`. The row-by-row
data is not in the repository: `gang_npcs.csv`, one row per placed gang character (11,067)
with position, record, affiliation, kind, neighbourhood and source file, is kept out of git in
`.cache/gang-ground/` on the machine that read it. Filter `counted` = 1 for the tables above.

- **People:** the world's community registry (10,324 communities, each listing character
  records and head counts), with area nodes giving each entry's standing spots. A few hundred
  come from spawner nodes.
- **Gang:** the character record's `affiliation` in TweakDB (`tweakdb_ep1.bin`).
- **Neighbourhood:** the game's `worldLocationAreaNode` outlines.
- **Checked:** 51 Mox at Lizzie's; only Maelstrom at All Foods and at Totentanz. The outlines
  agree with the designers' folder names for 97% of people.
- **Assumed:** a day and night shift is counted at its busiest hour, and the clock hours behind
  "Morning", "Evening" and so on are a guess. Sorting into quest, gig and street goes by folder
  and record names.
- **Not resolved:** 32 gang entries with no placed area, 4 people with no position, 104
  community entries and 51 spawners whose records are not in TweakDB, 285 crowd templates not
  checked for gang pedestrians, and three unnamed factions (87 people, all in Arroyo).
- **A trap for next time:** WolvenKit 8.16.1 misreads sector node data on game 2.51 (the node
  index is at byte 112, not 120), so `convert serialize` gives wrong node indexes for sectors.
  The scanner in `tools/gang-ground/tool/` reads them itself.

A full read takes a minute or two. `report.py` and `merge.py` need intermediate files that were
not kept, so a new cut of the numbers starts from the CSV, and a new read from the scanner.
