# Crime Empire (Cyberpunk 2077 mod, prototype)

Build a criminal empire in Night City: take over rackets in each district, collect their takings, and keep NCPD heat under control.

The rules run in redscript. You run the empire from a dark-net site on V's computer, from a terminal spot you place in the world, or from the CET overlay.

## Requirements

- Cyberpunk 2077 2.51
- redscript
- Cyber Engine Tweaks 1.39 or newer (day clock, terminal spots, overlay)
- Browser Extension (for the computer site; the rest works without it)
- Codeware (for everything that happens in the street: fights, guards, lieutenants in person and the crew on call; without it everything else still works)
- Mod Settings (optional, for the settings page; Browser Extension needs it)

## Install (MO2)

The mod lives in `mod/`, laid out like the game folder. In Mod Organizer 2, create an empty mod (for example "Crime Empire (dev)") and copy the contents of `mod/` into it, or link it there so edits show up without copying. Enable it in the profile you play.

## Playing

### On V's computer

Use any computer with a NET tab (the one in V's apartment works) and open **Endersité** on the browser's home page (`NETdir://endersite.net`). The name is "Undercity" said with an accent. It looks like the dark markets it is modelled on: plain listings, black background, a session line and a motto of the day, with some neon. The five tabs each have a second row of pages:

| Tab | Pages |
|---|---|
| **HOME** | Overview, Story, Ledger |
| **EMPIRE** | Rackets, Fit-out, Network, Books, Headquarters, City power |
| **PEOPLE** | Crew, Jobs |
| **CITY** | Districts, Gangs, War |
| **MESSAGES** | Texts, Offers (each tab counts what waits) |

A page too long for the screen is split: **More** and **Back** at the bottom. Anything that needs you now (a gang's demand, an attack under way) is listed in full on the overview, and the two worst at the top of every other page. The latest events are in the feed on the overview. What the pages do:


- **Overview**: eddies, Street Cred, income per day, uncollected takings, a heat bar, and buttons to collect takings and pay off NCPD.
- **Rackets**: pick a district (each shows how many of its three rackets are yours), then every business there with its income, district and gang, and a button to take it over or expand it, or the Street Cred it needs. A business hit by a gang shows as closed. For each of yours: its defense against its gang, who guards it, a button to post your best free crew member there, and **Mark it where I stand** (where fights happen). A racket a gang took shows as held, with **Buy back** and **Take it back**.
- **Fit-out** and **Network**: fit out each racket (cameras, reinforced doors, lookouts, hired guns, an auto-turret, a vault, a laundering front, better stock, a neon fit-out, a bolt-hole) and, on the second page, buy empire-wide upgrades (safehouse, police scanner, armory, ripperdoc on call, getaway fleet, netrunner den, war chest, informants). A gang that takes a racket tears out its security (the first six).
- **Crew**: four lieutenants to hire, each with a daily wage, a Street Cred requirement and a perk. Wages come out of the takings, then out of V's eddies. See [Loyalty](#loyalty) for what happens when they don't.
  - Dex "Brick" Alvarez, Muscle: gangs ease off faster, and he may fight off a gang hit while he is free.
  - Kenji Mori, Wheelman: NCPD raids seize 10% instead of 25%.
  - Mara "Static" Okafor, Netrunner: heat falls 2 a day faster.
  - Juniper Hale, Fixer: rackets earn 15% more.
- **Gangs**: each gang's pressure on you. Running rackets on a gang's turf raises it every day (more for expanded rackets; a single one that was never expanded is beneath their notice). From 50 on, the gang may come for one of them (see [How angry they are](#how-angry-they-are)). Pay tribute to cut pressure by 30, or **Strike first**: send your best free crew member after them (back the next day; success cuts pressure by 40 and calls off any move they are making, but draws heat). What each gang is doing to you (demands, attacks, rackets they hold) is listed under it. A gang war under way and strongholds you can storm are on **War**; **Districts** shows who runs what.
- **Jobs**: three contracts a day (stash hits on a gang, shipments, leaning on a witness, car boosts). **Do it yourself** (see [Jobs in person](#jobs-in-person)), or send the free crew member with the best odds; they come back in a day or two with the payout added to the takings, or botch it, which adds heat and puts them out for 2 days (1 with a ripperdoc on call). A stash hit also cuts that gang's pressure by 30.
- **Offers**: what turns up as the days go by (35% a day by default, up to three waiting, each expires after 3 days). Accept, often for a price, or pass:
  - a gang offers a truce (pressure to 0; refusing adds 10)
  - an NCPD sergeant loses your file (heat -40)
  - a supplier sells cheap product (one racket earns 50% more for 3 days)
  - a kid wants in (+20% odds on your next job)
  - a runner is talking to NCPD (pay them to leave, or take +20 heat)
  - a corpo fixer wants to buy one of your rackets
  - a street clinic asks for a donation (every gang -15 pressure, heat -5)
  - hot Militech cargo needs moving (eddies to the takings, heat +15)
- **Story**: the current chapter, its goal and the fixer's message. See [The story](#the-story).
- **Books**, **Headquarters** and **City power**: launder takings, pay officials, build a headquarters and buy power over the city. See [Clean money](#clean-money).
- **Ledger**: your rank, lifetime earnings and totals for jobs, raids, gang hits, bribes and tribute. Rank rises with lifetime earnings (Street hustler, Corner boss at E$25,000, Block boss at E$100,000, District kingpin at E$300,000, Kingpin of Night City at E$750,000); Block boss and Kingpin of Night City each add a job to the daily board.

The rest of this text calls some pages by their older names, which the overlay and the terminals still use: Operations is Overview, Turf is Gangs and War, Upgrades is Fit-out and Network, Inbox is Texts and Offers, and Money is Books, Headquarters and City power.

### How angry they are

A gang's pressure decides whether it comes at all, and how hard:

| Pressure | What comes | If nobody stops them |
|---|---|---|
| under 50 | nobody | |
| 50-64 | 2 or 3 hotheads | the place is trashed: a fifth of the takings gone, closed for 2 days |
| 65-74 | a crew of 3 or 4 | the same |
| 75 and up | in force: 4 or more, growing with pressure, the gang's strength and rackets it holds | the gang takes the racket |

The lighter two come without a demand (chance per day: pressure minus 40, in percent, halved where V controls the district) and leave a day to run them off, in person or with the racket's guards. They are easier on the guards (40% and 70% of the gang's attack), settle less pressure when beaten, and don't turn the neighbourhood hostile. With Gang takeovers off, the place is simply trashed.

After a demand they come as angry as they are *when time runs out*: pay tribute or hit a stash first and fewer turn up, or nobody.

### Takeovers

From 75 pressure a gang comes to take one of your rackets on its turf (the worst defended):

1. **Demand.** It lands in the Inbox and at the top of every page: pay (pressure -50), or they attack in 2 days (3 with lookouts at that racket, one more with informants).
2. **Attack.** When time runs out they storm it. You have one in-game day to get there. If you marked the racket's spot, it is pinned on your map; within 120 m the attackers appear, with your posted guards (and two hired guns, if you bought them) fighting beside you. Kill them all and the racket holds (pressure -50, a little heat). Walk away (300 m) and it is called off.
3. **The dice.** If nobody fights it out by the end of that day, the racket's defense (base, level, upgrades, guards, Brick +20, armory +10 a guard; -25 while weak after a raid) is rolled against the gang's strength (their base, half their pressure, +10 per racket they already hold). Holding cuts pressure by 30.
4. **Lost.** The gang holds it: no income, its security torn out, guards posted there laid up, the gang's pressure rising faster, and **every member of that gang in that district shoots on sight**. Buy it back at a markup, or **Take it back**: a mission at the marked spot. Most places: clear out every gang member inside (6 to 12 of them). The Arroyo clinic, the City Center data broker and the Dogtown market: stand at the access point (within 6 m) for 90 seconds while the upload runs (54 with a netrunner den) and they keep coming.
5. **Wear them down.** The long way back, for a strong V. While a gang holds a marked racket and no retake is open, its soldiers come at V whenever V is within 60 m of the spot, a few at a time (3 + strength/20 + one per racket they hold, at most 8), topped up every 25 seconds. Each one killed there counts: 30 + half the gang's strength + 10 for each other racket it holds (45 for the Tyger Claws holding one). Reach it and they walk away from the place (it reopens after a day). The tally carries over between visits but fades by 3 a day. The overlay and the Rackets page show it. Leave (150 m) to stop.

Where fighters appear: fights wait until the walkable ground (navmesh) around the mark has loaded. Each spawn point must sit on that ground within 4 m of the mark's height and have a walking route to the mark (`CalculatePathOnlyHumanNavmesh`), which keeps them out of sealed rooms. Anyone who still has not come within 30 m of V after 60 seconds is assumed stuck and replaced; a replaced one does not count as a kill.

In a fight that ends when nobody is left, the last two get a red outline that shows through walls (not in plain view), and are set on V again every 15 seconds. At a racket, one that is still more than 20 m from V after 90 seconds without a kill is replaced.

NCPD feeds into it: a raid leaves the racket weak for 3 days (rivals need 15 less pressure to come for it), and above 80 heat a raid also closes the place for 2 days.

### More trouble

Besides demands and attacks, four smaller things can go wrong, one at a time. None of them can take a racket or touch clean money.

**When.** With at least two rackets, 12% a day, times **Trouble (%)** in the settings (0 to 300; 0 turns it off, and an open one then goes away without harm). The kind is drawn from those possible that day. A broken gang, one at war and one already demanding or attacking stay out of it. After any trouble there are 3 quiet days.

| Trouble | Needs | Text from | Replies | Time |
|---|---|---|---|---|
| **Drive-by** at a racket | an open racket whose gang has 30 pressure | your lookout | **On my way**, **The guards can handle it** | 1 day |
| **Sabotage** at a racket | four rackets, and an open one with an upgrade | your lookout | **I'll handle it**, **Send (best free crew)** with two hired, **Leave it** | 1 day |
| **Kidnapped lieutenant** | rank 2 (Block boss), a lieutenant who is not away | the gang | **Pay** (E$5,000 and ten days of their wage), **I'm coming for them**, **They knew the risks** | 2 days |
| **Raid on the stash** | E$20,000 of uncollected takings | your lookout | **On my way**, **Lock it down** | 1 day |

**How each one ends:**

- **Drive-by.** Four of them come, five from a gang of strength 45. Beat them and the gang's pressure drops by 10. Otherwise the racket's usual chance to hold is rolled at the deadline: held, nothing happens; failed, the place is shut for a day (not with a bolt-hole), and every lieutenant posted there is laid up and loses 8 loyalty.
- **Sabotage.** Three saboteurs, and 120 seconds from the moment V takes it on: by replying **I'll handle it**, or by coming within 40 m. Until then driving past costs nothing. All down in time and nothing is lost. Send crew instead and it is settled at once (50% plus their skill): they are away a day, and failing costs them 8 loyalty. Too late, V took it on and walked away, or nobody went: the racket loses one security upgrade (or is shut for 2 days if it has none), and earns 30% less for 3 days.
- **Kidnapping.** Never the one who is with V. The lieutenant is away and off their guard post. Paid, they are back the next day (loyalty +5). **I'm coming** pins a fast-travel point at least 150 m from V's rackets: a random one of the gang's districts (Dogtown only if V has a racket there), a random point in it, and never the last hideout again while there is another, with six of them there (eight from strength 45). Win and the lieutenant is back at once (loyalty +15) and the gang's pressure drops by 10. Refused, or out of time: they come back after 5 more days with 40 less loyalty.
- **Stash raid.** At the headquarters, or without one at V's best earner that has a spot. Five come, up to eight from a stronger gang. Win and nothing is lost (pressure -10). Otherwise the place's chance to hold is rolled; failed, they take 35% of the takings, half of that with a back-room vault there. Collecting or laundering the takings first leaves them little to take.

At a racket V can simply turn up: it is on the map until V leaves it to somebody else, so nobody needs a computer to answer first. A rescue only starts with the reply. While V is fighting, the deadline waits. A racket without a spot cannot be defended in person, so the dice settle it at the deadline, and the text says so; with no place to hold a rescue, the lieutenant has a 25% chance to slip away. The open trouble and its time left are listed with the alerts and on the Turf page. If the racket is lost, the lieutenant leaves the crew or the gang is broken, the matter is simply over.

**On the street** it is a fight like the others: within 120 m (80 m for a rescue) they appear on walkable ground, with the racket's posted guards, hired guns and whoever is standing outside on V's side. The last two get the red outline. The drive-by crew comes on foot; no car is staged.

**Testing buttons:** a drive-by or sabotage at the nearest racket, a kidnapping, a stash raid, and **Settle the open trouble by the dice**. They skip the requirements, but not the need for a racket (with a spot, for the first two) or a lieutenant. Calling off a fight ends the trouble without an outcome, and whoever was held walks free.

**Automated scenarios:** `trouble.driveby.world`, `trouble.sabotage.world`, `trouble.kidnap.world` and `trouble.stash.world`: V says V is coming, the right number appear on the ground, the last two are marked, and winning brings what it should.

**Self-test:** the setting, the roll, the number of rackets and the quiet days; what each kind needs; one at a time; each text and its replies; the drive-by won, held and failed; sabotage stopped, lost, ignored and left to crew both ways, and the income cut for exactly 3 days; the lieutenant held, paid for, rescued, refused, forgotten and slipping away; the stash held, robbed, and robbed with a vault; clean money untouched; the text and the place gone once it is over; and no fight for V where there should be none.

### Territory

- **Spots.** Every racket gets a place in the world by itself: a shop or service of the right kind in its neighbourhood, from the game's own map pins (a clinic goes to a ripperdoc, a gun table to a gun shop, a card room to a bar), or failing that a fast-travel point there (metro stations are skipped). The Kabuki BD den has its real address. V hears when one of V's own rackets moves, and the Rackets page shows how far each one is. **Mark it where I stand** overrides it; **Use the default spot** goes back. Only places within 500 m of a fast-travel point V has found count, so spots improve as V explores. If the neighbourhood has no known point, one elsewhere in the district stands in until there is.
- **Control.** Each of the seven districts has three rackets. Two make it **yours**: +10% income there, half the gang pressure from it, and the local gangs are neutral to V. All three **lock it down**: +20% income, and they are friendly. That ends while one of them holds or attacks a racket of yours there.
- **Turf wars.** If a gang attacks a racket in a district you control while V is in it, the fight breaks out at the fast-travel point nearest V instead of at the racket.
- **Strongholds.** Lock a district down and (from chapter 5) storm its gang's stronghold, at the point farthest from your rackets: three waves, the last with a boss, with any hired crew who are free beside you. Win and that gang is **broken**: no pressure, demands, hits or wars from it again.

### Gang ground

Each gang holds certain neighbourhoods from the start, with more of its people standing there:

| Gang | Home | Theirs | A presence |
|---|---|---|---|
| Tyger Claws | Japantown | Kabuki | Little China, Arasaka Waterfront, Charter Hill |
| Valentinos | Vista del Rey | The Glen | Wellsprings |
| 6th Street | Rancho Coronado | Arroyo | |
| Voodoo Boys | Coastview | | |
| Animals | | West Wind Estate | |
| Barghest | Dogtown | | |

The rest of the city is nobody's: Northside belongs to Maelstrom and City Center to the corporations, and neither is in this mod. A gang can run a racket on another's ground, as in Pacifica. The Turf page says whose ground V is on.

**Off the road.** The navmesh includes roads, so a place is only used when the ground between it and the fast-travel point, measured by rays every 0.4 m, does not step down a kerb (7 to 35 cm) without coming up again. The log says what it measured. **Not yet run in game.**

**Posts.** A home has four guarded places of five people, a neighbourhood that is theirs three of four, a presence two of three. Each is a few steps from a fast-travel point V has found, always the same ones, at least 60 m from V's rackets and 120 m from anywhere a fight may start. One post is out at a time: it appears when V comes within 80 m (never closer than 30 m) and leaves beyond 120 m. Whoever falls stays gone for the rest of the day. A fight of the mod's own within 150 m sends the others home.

**How they take V** depends on how the gang stands with V:

- **No racket yet:** they are only more people in the street, and fight when provoked.
- **Neutral:** they watch V. Hang around within 6 m of a post and they warn V off; 12 seconds later they attack. Walking off resets it.
- **Enemy:** they shoot on sight (with **Hostile turf** off, they only watch).
- **Friendly:** they leave V be. The gang's other people keep the peace on that ground too.
- **Ally:** they are on V's side, and join in when V is fighting within 50 m, unless it is against their own gang.

Attack one and the whole post fights. Each guard V kills costs 3 standing with the gang and, once V owns a racket, adds 2 pressure. Not when they shot on sight: then V only defends. An ally's guard costs 15 standing and no pressure, and once that brings V's standing with them below 0, it counts as betrayal. Get away from them and the next time they start afresh.

**V's ground.** In a district V controls nobody else posts guards; with a foothold there each gang neighbourhood has one post fewer. A broken gang has none anywhere.

**Testing:** the overlay's Testing section puts a post beside V as passers-by, enemies, neutral, friends or allies, whoever's ground it is, and sends it away again. Killing those has no consequences. `ground.*.rules` check the map, control, how they take V, the warning's clock, the choice of posts, the fallen and the setting. `ground.passive.world` walks up to a real post without a racket and stands among them; `ground.enemy.world`, `ground.linger.world`, `ground.friend.world` and `ground.ally.world` check the rest on a staged one. The other automated tests run with gang guards off.

### Rival bosses

Each gang has a boss, who remembers what V did to them. All six are invented for this mod:

| Gang | Boss | How they talk |
|---|---|---|
| Tyger Claws | Akemi Kurosu | perfect manners, and every courtesy a threat |
| Valentinos | Don Evaristo Quiroga | family, saints and long memories |
| 6th Street | Colonel Harlan Pruitt | like a parade ground |
| Animals | Ursula "Anvil" Krall | short words, gym talk |
| Voodoo Boys | Anselme Dorvil | quiet, and always already knows |
| Barghest | Major Ilse Rademaker | a contract for everything |

They speak through the phone, and every text from a gang is signed by its boss. The Turf page has a row for each: the grudge, the last thing they remember, and how long a truce has left.

**The grudge** runs from 0 to 100 and fades by 1 a day:

| Raises it | | Lowers it | |
|---|---|---|---|
| V beats their attack in person | +8 | Tribute | -10 |
| Guards beat it alone | +3 | A demand paid | -8 |
| A strike that worked | +10 | A truce accepted (theirs or the Inbox one) | -20 |
| A stash hit by the crew / by V | +6 / +10 | V backed them in a war and they won | -30 |
| A racket taken back | +10 | Blood money | -40 |
| V backed their enemy in a war | +15 | | |
| They won a war with V on the other side | +20 | | |
| A truce refused or left unanswered | +10 | | |
| A truce broken | +25 | | |

**What it does:** demands cost half the grudge in percent more, attack strength rises by a fifth of it, and they make demands a tenth of it in pressure sooner. From 50 one more attacker comes, from 80 two more (never above twelve).

**What they text:**

- *Taunts*, after they trash or take a racket, after V pays them, and after V beats them: at most one every two days from each boss.
- *A truce*, when the grudge is under 30 and their pressure between 30 and 70, unless they are attacking, at war or already keeping one. At most once every ten days. **Agreed (E$x)** brings their pressure down to 30 at most, and for ten days they build no pressure, make no hits and make no demands. V breaks it by striking them (even if the strike fails), hitting their stash, or backing their enemy in a war. That costs the +25 on top of what the act itself does. It cannot be agreed while crew are already on the way to hit them.
- *A vendetta*, once, when the grudge reaches 80: **Blood money (E$x)**, or **Come and get me** (their pressure +20). Not answering within three days counts as the second. It can come again only after the grudge has been under 50.
- *A call for help* when a war starts, from each side whose grudge is under 80: **I'm with you (E$x)** is the same as backing them on the Turf page. When it ends, a winner V backed says thanks, and a winner V stood against makes a promise.
- *A last message* when the gang is broken. After that nobody speaks for it.

**Rival bosses** in the settings (Danger) turns all of it off: no texts from them, no change to any number, and grudges stay where they are.

**Testing:** the overlay's Testing section has a row for the angriest gang: **Grudge +30**, **Send a truce offer** and **Send a taunt**. A vendetta follows on the next simulated day once the grudge is at 80.

**Self-test:** each event's effect on the grudge and the memory; the limits and the daily fall; every number at a grudge of 0, 50 and 80; taunts and their gap; when a truce is offered, its price, ten days at 100 pressure without a demand, its end, each way to break it, refusing and ignoring it; the vendetta, once, with both replies and none; war texts, backing by text, thanks and the promise; the goodbye; names; and everything with the setting off. The bosses sit out the rest of the self-test, which checks the plain rules. They put nothing in the world, so there is no automated-test scenario.

### Friends and allies

Each gang has a **standing** with V, from -100 to 100, shown on its row on the Turf page. The grudge is the boss's own memory of harm: it only holds what V did wrong, and drives their threats and prices. Standing is the relation between V and the whole gang: it goes both ways, and decides who is an enemy, neutral, friendly or an ally.

Standing moves by itself, and drifts back to 0 by 1 a day:

| Raises it | | Lowers it | |
|---|---|---|---|
| V backed them in a war | +10 | V beats their attack in person / guards do | -8 / -3 |
| and they won it | +15 | A racket taken back | -8 |
| A truce made (theirs or the Inbox one) | +10 | A strike that worked / that failed | -10 / -5 |
| Blood money | +10 | A stash hit by V / by the crew | -10 / -6 |
| Tribute | +6 | A truce refused / broken | -8 / -15 |
| A demand paid, a racket bought back | +3 | V backed their enemy in a war | -10 |
| | | They won a war with V on the other side | -10 |

When V beats, strikes or robs a gang, or takes a racket back, each gang whose turf borders theirs gains a quarter of what they lose.

**Friendly** is a standing of 40 or more, unless they are angry (pressure at 75, a grudge of 50, or holding or storming a racket). Their pressure grows at half rate and tribute costs a quarter less.

**An alliance** is a deal with a friendly gang's boss, whose grudge must be under 20. After three friendly days in a row the boss may offer it by text (25% a day, at most once every ten days), or V proposes it with the button on the gang's row. It costs E$20,000, then 8% of a day's racket income every day (at least E$500), out of the takings and then V's own eddies. Turning an offer down costs nothing. At most two allies at once, never two whose turf borders, and not while that gang is attacking, at war or about to be hit by V's crew.

While it lasts:

- their pressure drops to 0 and stays there: no demands, no hits, no trouble (drive-bys and the rest);
- rackets on their ground earn 10% more;
- two of their people join V in the mod's fights against their enemies, and in any district where they have ground (needs Codeware; not in street fights between gangs, nor against themselves);
- their standing does not drift. Signing costs 10 standing with each gang that borders them.

How it ends:

- **End the alliance** on the Turf page: standing -20, and ten days before they sign again.
- A daily share V can't pay: standing -25, and the same ten days.
- Betrayal: striking them (even if it fails), hitting their stash, backing their enemy in a war, or opening an assault on their stronghold. Standing falls to -60, the grudge rises by 30 on top of what the act itself does, their enemies think 5 less of V, and it is 30 days before they sign again. Arming both sides of a war does not count.

**Alliances** in the settings (Danger) turns the deals off; standing still moves, and being friendly still helps. An alliance is made with a boss, so turning **Rival bosses** off does the same. Either way an alliance already made is on hold: no share, no benefits, and it goes on when the switch is back on.

**Testing:** the overlay's Testing section has a row with **Least +40** (standing with the gang that likes V least) and **Alliance offer from the most**.

**Tests:** `standing.*.rules` cover what each event does, the drift, the levels and the friendly numbers. `ally.*.rules` cover everything that stands in the way of signing, the price and what signing does, offers accepted, refused, ignored and too late, ten days of peace at full pressure, the share, a missed one, leaving, each betrayal, and both switches. `ally.fight.world` has the Tyger Claws attack a racket while V is allied with the Valentinos, and checks that two Valentinos turn up on V's side and leave afterwards.

### Gang wars

Now and then (10% a day, at least 5 days apart) two neighbouring gangs go to war for 4 days. Both put half the usual pressure on you and make no demands meanwhile. On the Turf page you can:
- **Back one** (E$8,000): they ease off, the other side leans on you. If they win you get E$15,000 and their pressure drops 40; if they lose, the winners' pressure rises 30.
- **Arm both**: E$2,500 a day, with a 40% chance at the end that both find out.
- Stay out of it.

Each war day has one street fight, pinned on your map: five of each gang. Every one who falls moves the war score by one. The losers are weak (attack -20) for 5 days.

### The story

Five chapters from a fixer, Ines Varga, starting after The Heist (or at once, with the setting). Each opens at the next rank:
1. **A foot in the door**: take over a racket.
2. **Somebody noticed** (Corner boss): a gang lieutenant comes for you at one of your rackets. Beat them twice.
3. **Two dogs, one bone** (Block boss): a gang war starts; back the winner. Lose, and another follows.
4. **Heat wave** (District kingpin): +30 heat and a 7-day crackdown (raids 1.5 times as likely; at 90 heat a raid is MaxTac, taking double and closing the place for 4 days). Get heat under 20 while controlling a district.
5. **The house always falls** (Kingpin of Night City): lock down a district and storm the stronghold there.

### What the streets remember

What V does in the game's own quests changes how the gangs stand with V. Each row below counts once per playthrough, when the quest records it. (Spoilers.)

| V did this | Where | Standing | Comes with | Evidence |
|---|---|---|---|---|
| Took down the Tyger Claw bosses over Clouds | Pisces | Tyger Claws -20 | an apology, E$8,000 for +10 | confirmed |
| Let Maiko's deal for Clouds stand | Pisces | Tyger Claws +15 | their pressure -15 | supported |
| Dealt with Jotaro Shobo | Monster Hunt | Tyger Claws -8 | | confirmed |
| Delivered the peace offering, trunk and all | Olive Branch | Tyger Claws +10 | next job +10% | supported |
| Let the man out of the trunk | Olive Branch | Tyger Claws -6 | | confirmed |
| Left Placide or Brigitte dead | Transmission | Voodoo Boys -35 | | confirmed |
| Did their job, kept away from NetWatch's deal and left both alive | Transmission | Voodoo Boys +15 | their pressure -15 | confirmed |
| Brought down Sasquatch | I Walk the Line | Animals -20 | an apology, E$6,000 for +10 | confirmed |
| Won the fight at the Animals' club | Beat on the Brat | Animals +10 | next job +10% | confirmed |
| Stood at Jackie's ofrenda | Heroes | Valentinos +20 | their pressure -20 | confirmed |
| Killed Gustavo Orta | Bring Me the Head of Gustavo Orta | Valentinos -20, 6th Street +10 | an apology, E$7,000 for +10 | confirmed |
| Talked Orta into leaving | the same | Valentinos +10, 6th Street -5 | their pressure -10 | supported |
| Won the shooting contest | Stadium Love | 6th Street +15 | next job +10% | confirmed |
| Killed the host of the party | Stadium Love | 6th Street -20 | an apology, E$6,000 for +10 | confirmed |
| Put a virus in the Arroyo hideout | Hacking the Hacker | 6th Street -12 | | confirmed |
| Was there when Hansen fell | Firestarter (Phantom Liberty) | Barghest -20 | | confirmed |
| Helped settle who leads Barghest | Run This Town (Phantom Liberty) | Barghest +30 | E$5,000, if V says yes | confirmed for Bennett, supported for Jago |

- *Confirmed*: the game's quest files set this source at that point, and saves on the modding PC in which V did it hold it. *Supported*: only the quest files say so; no save here has that outcome. Nothing weaker is in the table.
- For any one gang the rows add up to less than 40 either way, so the story alone makes nobody a friend or an enemy.
- V doing one of these while in business gets a text from that gang's boss (one of this mod's own characters), with whatever comes with it. An apology or a gift waits three days for an answer.
- Whatever V did before the mod was there, or before owning a first racket, moves the standing at once and silently. One text sums it up once V owns a racket, without the extras.
- A broken gang neither texts nor gives anything.
- The Story page lists the latest five.
- A game started straight in Phantom Liberty comes with several of the quest facts already set (Brigitte's death among them), so those rows count.

**Story ties** in the settings (Story and territory) turns it off: nothing new counts, no texts, no list. What already counted stays. Turned on again, it catches up as above.

**Under the hood.** One table, `CETies.Table()` in `Ties.reds`. A source is a quest fact (above 0) or the path of a quest or objective in the game's journal (succeeded). They are read about every ten seconds, or once a day without Codeware, and never written.

**Self-test:** the table's fields and gangs; each row with exactly its sources, with one missing and with each thing that rules it out; once only; the catch-up; nothing said before the first racket; gifts and apologies; the setting off and on again. It pretends what the game says and never reads it. **Automated test:** `ties.sources.world` checks on the loaded save that every journal path exists and logs the state of every source, changing nothing. Ties are off during the automated tests otherwise, so that what the test save's V did cannot move the other tests' numbers.

### Clean money

Late-game uses for eddies, on the Money page. Collecting takings in cash works as before.
- **Laundering**: up to E$40,000 of takings per batch, one batch at a time, clean after 2 days, for a 25% cut. Each laundering front you own (a racket upgrade) takes 5% off the cut (10% at least) and adds E$30,000 to the batch. Money in the books is out of reach of raids and gangs. Clean money can be drawn as eddies.
- **Officials**, paid from clean money, a first envelope and then daily. Miss a day and they leave and talk (heat +15).
  - Desk sergeant (E$10,000, then E$1,500): heat falls 3 a day faster.
  - Judge (E$25,000, then E$2,500): raids seize half as much.
  - Councilwoman (E$60,000, then E$5,000): raids 40% less likely, controlled districts earn 5% more.
- **Headquarters**: one racket in a district you control, in three steps (E$75,000, E$150,000, E$300,000 clean). Each step gives every racket 5% more income and the place 15 more defense; two more people stand outside. Step 2 lets steady pay alone bring crew loyalty to 80; step 3 halves what raids seize. A gang that takes the place wrecks a step, and nothing works until it is yours again.

### City power

Late in the game clean money buys power over the city, on the Money page. Each power has a price and a daily cost, both in clean money only, and takes the rank of District kingpin and at least one district you control (two of its three rackets). A day you can't pay ends that power; it can be bought again. **Drop** gives one up, without a refund. The Prices setting scales the prices, the Crew wages setting the daily costs.

- **Friends at the precinct** (E$150,000, then E$4,000 a day): NCPD does not react to what V does while V stands in a district V controls, and your rackets there draw 20% less heat. The overlay and every site page say so while it applies where V is. It does not call off a chase: while V is wanted, crimes count as usual, there too.
- **A crew on call** (E$120,000, then E$2,500 a day; needs Codeware, and is not sold without it): three hired guns.
  - They join V at the start of every Crime Empire fight, except a street fight between two gangs.
  - **Call the crew** (Operations page, overlay): three come to where V stands, anywhere in the city, once a day. V's friends and enemies are theirs, and they are outlined in green within 40 m (the Guard markers setting). They don't follow V around. They go home after 5 minutes, or once V is more than 150 m away, but see a fight through first. If a Crime Empire fight starts within 60 m of them they join it, and only the missing ones are sent for. Called during one, they fight in it as guards and leave when it ends.
- **The neighbourhood discount** (E$80,000, then E$1,200 a day): shops and vending machines charge V 15% less in a district V controls, 25% less in one V has locked down. What V gets for selling is unchanged.

Two settings under **Story and territory**, both on by default: **NCPD looks away** and **Shop discounts**. Switched off, that power does nothing (the first also stops the 20% less heat), but you keep it and go on paying for it.

How the two engine effects work. Both hooks call the game's own method first and hand back its answer unless the power is held, its setting is on and V is in a controlled district. The signatures were confirmed by compile probe, and what each method decides by reading its code and its callers in the game's compiled scripts (2.51):

- `PreventionSystem.CanPreventionReactToInput() -> Bool` is the check the handlers for damage, a witnessed crime, a fight with police and a stolen police car make before anything else, and officers' reactions ask it too. It says no while NCPD looks away. A chase asks it before sending reinforcements, so while `IsChasingPlayer()` is true the hook changes nothing.
- `MarketSystem.GetBuyPrice(wref<GameObject>, ItemID) -> Int32` is the price the vendor screen shows and `Vendor.BuyItemsFromVendor` charges. Selling uses another method (`RPGManager.CalculateSellPrice`).

Left out:

- Wrecked civilian vehicles. Blowing up several in a short time still brings NCPD: `PreventionSystem.OnVehicleExplosion` raises the wanted level without that check, and it returns nothing, so there is no answer to change, only a call to suppress.
- Wanted levels set by quests. They are set directly, and stay as the game wants them.
- `SetVendorPriceMultiplierRequest`. It changes the multiplier a vendor keeps, so a discount would have to be undone again; changing the answer to `GetBuyPrice` leaves nothing behind.

Testing: **Grant every city power** and **Call the crew (no limit)** in the overlay's Testing section. The automated test `power.oncall.world` calls the crew at a racket, checks that three appear, stand on the ground and are friendly, then has the racket attacked and checks that they fight beside its own guards. The self-test covers rank, district and clean money as requirements, the price and the daily cost, a day that can't be paid, where NCPD looks away and where shops charge less, both settings, the heat of rackets in and out of controlled districts, and one call a day.

### Loyalty

Each crew member has loyalty from 0 to 100, starting at 50.
- **Up:** a paid day (+1, to 60 at most), a job or strike pulled off (+4), holding a racket they guard (+4, or +8 with V there), a **Bonus** on the Crew page (+15 for five days' wages, once a day).
- **Down:** a missed payday (-30), getting hurt on a job, a strike or a lost racket (-8).
- **80 and up, loyal:** +10 skill, and a better perk (Brick -2 more pressure a day, Kenji halves what raids seize again, Mara -1 more heat a day, Juniper +5% more income).
- **Under 30, restless:** -10 skill, and they skim 5% of the takings each day. Each day there is a 10% chance they sell you out: the gang leaning on you hardest gains 25 pressure, your rackets on its turf are weak for 3 days, and they are gone.
- Unpaid and at 20 or less, they walk.

### Your people on the street

Come within 70 m of a racket you run and its people are outside: a lookout, whoever is posted there, and its hired guns (five at most). They are on V's side, with a green outline when they are behind something and V is within 40 m (**Guard markers** in the settings). If the place is attacked, or the lieutenant turns up, while they are there, they fight; anyone killed is not replaced until V has been 120 m away. Turn it off with **Guards on the street** in the settings.

### Crew in person

Hired lieutenants are people you can meet. One who is not on a job, striking or laid up stands at the racket they guard; without a post, at your headquarters; without that, at one of your rackets that has a spot (always the same one while you own the same rackets). They appear when V is within 70 m, on V's side and with the same green outline as your other people, and take the place of the generic guard who used to stand in for them. The Crew page says where each one is, how far away and in what mood.

**Talking to them.** Within 4 m of a lieutenant a choice prompt offers the same buttons as the Crew page (one who is following you has to be looked at first):
- **Come with me** / **Stay here**: bring them along, or send them back to where they were.
- **Check in**: +2 loyalty, once a day each, up to 70. V has to be there (10 m).
- **Bonus**: the usual one.

**Bringing one along.** One at a time. In person within 10 m; with two or more on the crew, **Come with me** on the Crew page works from anywhere and they meet V at the next fight. They leave their guard post for as long as they are with V, and go off if you send them on a job or post them. Left more than 150 m behind, they turn up again at the next fight. Win with them and they gain 4 loyalty. If they go down they are laid up (2 days, 1 with a ripperdoc on call), lose 8 loyalty, and nobody is with V. Lieutenants standing at a racket that is attacked fight for it too, with the same risk. In a street fight between two gangs the one with you takes no part.

**What loyalty does there**, settled as the fight begins:

| Loyalty | In a fight V brings them to |
|---|---|
| 80 and up | they fight, and shrug off the first time they go down each day |
| 30 to 79 | they fight |
| under 30 | 40%: they hold back. Otherwise they fight, and 30% walk off once half the enemies are down (-5 loyalty) |

**Fair warning.** The first time their loyalty is under 40 at the start of a day, a lieutenant texts V: **Bonus (E$x)** or **Later**. It is said once, until loyalty is back at 50. Only if that text is at least a day old, no bonus has been paid since (by reply or on the Crew page), and loyalty is under 15 may they **turn on V**: 25% each time they are brought to a fight. It is announced on screen at least five seconds before it happens. Then they are an enemy with a red outline, and off the crew whatever becomes of them. A lieutenant selling you out behind your back works as before (see [Loyalty](#loyalty)).

Turn all of it off with **Lieutenants in person** in the settings (Story and territory); generic guards then stand in for posted crew again. It needs Codeware and does nothing without it.

**Under the hood** (checked on disk on 2026-12-22, nothing seen in game):

- *Who they are.* Four records of the Afterlife mercenary family the generic guards also come from, each found in the base game's `tweakdb.bin`: Brick `afterlife_merc_fast_melee_m_hard`, Kenji `afterlife_merc_generic_medium_range_m_hard`, Mara `afterlife_merc_netrunner_w_hard`, Juniper `afterlife_merc_generic_medium_range_w_hard`. Kenji and Juniper have a fixed look; its name comes from the list of appearances Appearance Menu Mod keeps for those two records. No appearance name for the other two records was found on disk, so Brick and Mara may look different from one visit to the next.
- *Following* gives them the game's own follower role: `AIHumanComponent.SetCurrentRole` with an `AIFollowerRole` aimed at V, and an `AINoRole` to end it. Names and arguments were confirmed by compiling; how well they keep up is unknown. Nothing depends on it: when a fight begins, one who is not within 25 m is put beside V.
- *Left out:* one who walks off does not run anywhere; they stop following and are gone six seconds later. Their post is still theirs, but they do not stand there again until V has left the place. One who holds back stops following for the length of the fight; whether they then really keep out of it has to be seen in game.

**Testing:** the overlay's Testing section has **Hire Brick and post him at the nearest racket**, **Brick comes with V**, **Make Brick restless (loyalty 10, warned yesterday)** and **Brick turns on V now** (no warning, no roll). The automated test has two scenarios: `crew.company.world` (Brick at his post, on the ground and outlined; he comes along, fights beside V, survives and is more loyal) and `crew.betrayal.world` (a warned, restless Brick is announced, turns hostile, dies and is off the crew; his red outline is in the picture, not checked).

**Self-test:** where they are (posted, headquarters, a racket with a spot, nowhere while away); coming and staying, one at a time, not while away, by phone only from two hired; checking in once a day and its cap; what loyal, steady and restless ones do in a fight, with rolls forced both ways; walking off; going down, and a loyal one getting up; winning together; the warning, sent once and forgotten at 50; turning only with low loyalty, a day-old warning and the roll, and not after a bonus; the generic guards they replace; the setting off.

### Jobs in person

Any job on the board can be done by V: 1.5 times the pay, straight into V's pocket, one job at a time, 2 days to finish. It is pinned on the map at a fast-travel point and starts when V is within 80 m.
- **Stash hit**: clear out the gang's guards. The gang's pressure still drops by 30.
- **Shipment**: get in the truck and drive it to the drop. The local gang ambushes you there.
- **Witness**: three hired guards. Stay within 5 m of the witness for 8 seconds (or knock them out) and heat drops 15. Kill them and it rises 20 instead.
- **Car**: four corpo guards. Take the car to your nearest racket in that district, or a drop if you have none there.

Wreck the vehicle and the job is blown (heat +5). Walk away from it for a minute and it starts over from the pick-up. **Drop it** on the Jobs page costs nothing.

### The phone

Lieutenants and gangs text V, and V can answer from the text:

| Text | From | Replies |
|---|---|---|
| A gang demands a racket | the gang | **Pay E$x**, **Post (best free crew) there**, **Strike back**, **Let them come** |
| Trouble at the door | whoever is posted there, else your lookout | none |
| An NCPD raid and what they seized | Kenji if hired, else your lookout | none |
| What the rackets brought in | Juniper if hired, else your best crew member | **Bring it over** (collects the takings) |
| The best-paying job left on the day's board, with the odds | the free crew member who would go | **Do it**, **I'll do it myself**, **Pass**; it waits a day |
| How a job went | whoever did it | none |
| A gang took a racket | the gang | **Buy it back (E$x)**, **I'm coming for it** (opens the retake) |

The replies do exactly what the buttons on the site do, at the same price. A demand is still an offer in the Inbox too: settling one settles the other, and **Let them come** leaves the offer there in case V thinks again. A text goes away when its matter is over.

**Where:** the Inbox page (its tab counts offers and texts waiting for an answer), **Messages** at a terminal, and the overlay. With one lieutenant hired, the newest text that waits for an answer is also offered as a choice prompt wherever V stands (**Answer texts from anywhere** in the settings, and **Phone messages on screen** for the notice when one arrives). Events the rules already announce on screen arrive without a second notice, so for now only job offers show one.

**It grows with the crew.** V starts out doing everything on foot and ends up running it by phone:

| Hired | By phone |
|---|---|
| nobody | news, demands and taunts, answered at a computer or terminal |
| 1 | job offers and the takings reported; answers from anywhere |
| 2 | guards and strikes sent by reply |
| 3 | the takings brought over |

There is room for twelve texts. A new one pushes out the oldest that needs no answer, and only then the oldest that does, which counts as ignoring it.

**What the game allows** (read from the game's 2.51 script bundle, compile probes and the frameworks on disk, 2026-12-22; nothing here has been seen in game):

- *The game's own Messages app* shows journal entries that ship in the game's journal files. `JournalManager` can find entries and change their state, and can create a scripted quest from a template, but has no function that adds a contact or a message. Codeware adds `GetEntries` and makes the fields of `JournalPhoneMessage`, `JournalPhoneConversation` and `JournalPhoneChoiceEntry` writable, including a container's list of entries, but nothing that registers a new one with the manager. Putting texts there would take an archive and ArchiveXL, which this mod does not rely on, so it is left out and the mod keeps its own threads.
- *The notice* is the game's own notification: a `CustomNotificationEvent` (`header`, `description`, both strings) sent with `UISystem.QueueEvent`. `JournalNotificationQueue.OnCustomNotification` hands both to its `PushNotification`. No game script sends this event, but the game sends that same queue `HackingRewardNotificationEvent` and `NCPDJobDoneEvent` in just this way. **Not seen in game yet.**
- *The phone's own message pop-up* (`NewHudPhoneGameController.PushSMSNotification`) wants a `JournalPhoneMessage` from the journal, so it is no use here.
- *Phone Extension Framework* is not installed and its scripts are not on this PC. The only trace is another mod calling it, which does not confirm how it works, so there is no adapter for it. `CEPhone.Deliver` is the one place a text leaves for the screen, if one is written later.

**Sending texts from a feature:** call `CEPhone.Send(sys, kind, a, b)` (`SendSilently` without the notice), with `kind` = `Owner() * 100` + a number of your own from 0 to 99. Only numbers are stored, so your `Write(sys, m)` fills in the sender, text, days and replies (`m.Reply(label, cost)`) again on every read, and returns false once the matter is over. `Answered(sys, m, choice)` acts on a reply; return a reason to refuse it and its cost is paid back. `Ignored(sys, m)` is called when it runs out of days or is pushed out. `SenderName` gives a sender another name. `CEPhone` also has `Find`, `Drop`, `Forget`, `Messages`, `Waiting`, `Answer`, `SenderName` and `Reach`. Things to know:

- A reply that calls an action which charges by itself (`AcceptOffer`, `BuyBack`) has cost 0 and its price in the label.
- Once `m.answered` is above 0, the reply V chose must still be at its place in the list to be shown; `m.Chosen(label)` puts it there. `Answered` may keep what it needs for that in the message's `b`: `sys.SetFact(CEPhone.Key("b", m.slot), ...)`.
- The list of replies is written again just before `Answered`, so work out what `choice` means from the same list.
- Anything sent from `Ignored` should be news without replies, or a full inbox could keep pushing itself out.

**Self-test:** the empty inbox; sending, reading back, order and the read mark; finding and withdrawing; who is waiting; an answer's cost, refusal and refund, and no second answer; a stale button; running out of days once; a full inbox; a matter that is over; sender names; a demand with nobody, one and two hired (paying, posting, striking); attack, raid and lost-racket texts; the prompt and its setting; takings and job texts with and without crew; doing a job and collecting by reply. It cannot check the on-screen notice. The phone puts nothing in the world, so it has no automated-test scenario; **Send a test message** and **Clear messages** are in the overlay's Testing section.

### In the world (terminals)

Pick where your operation is run from, for example the desk in V's apartment:

1. Stand on the spot, open the CET overlay and press **Make this spot a terminal** in the "Crime Empire" window (or run `GetMod("CrimeEmpire").placeTerminal()` in the CET console).
2. Close the overlay. Whenever V stands within 1.5 m of the spot, the empire's choices appear like any other interaction: scroll to pick, use key to confirm.

- **Operations** shows income per day and heat, with Collect takings, Pay off NCPD, Rackets and Close.
- **Rackets** lists every business: take it over, expand it, or see what Street Cred it needs.
- **Close** hides the menu until V steps away and comes back.
- The menu steps aside whenever the game shows its own prompt (looking at a door, a computer or a person), so the two never fight over the scroll wheel. Place the spot where nothing else is in reach, a step back from the desk rather than right at the computer.

Terminal spots are saved in `terminals.json` in the mod folder and shared by all saves. Remove them from the overlay window.

### In the CET overlay

Open the CET overlay with a save loaded and the "Crime Empire" window appears. It has every action the terminal has, plus terminal placement.

- **Take over** a business for a one-off price. Each needs some Street Cred.
- Every in-game day, each business adds its income to your **uncollected takings** and adds **heat**.
- **Collect takings** to turn them into eddies. Moving cash adds a little heat.
- Heat falls by 4 a day on its own. Above 40, NCPD may **raid** you: they seize a quarter of the uncollected takings, and heat drops.
- **Bribe NCPD** to cut heat by 25. It costs more the hotter you are.
- **Expand** a business (up to level 3) for more income and more heat.

State is stored in quest facts (`crimeempire_*`), which are written into the save, so each playthrough has its own empire and loading an older save rolls it back with everything else. Days missed while sleeping or skipping time are caught up, up to 14 at once.

### Settings

With Mod Settings installed, **Settings > Mods > Crime Empire** has:
- **Economy:** racket income, prices and crew wages, as percentages.
- **Danger:** heat gain and gang aggression as percentages; NCPD raids, gang hits, takeovers, hostile turf, held rackets fighting back, rival bosses, alliances and gang wars on or off; **Trouble (%)**, the chance of the smaller troubles (0 turns them off).
- **Story and territory:** the story on or off, starting it before The Heist, **Story ties** (what V did in the game's own quests), rackets finding their own spots, guards on the street, **Gang guards** (each gang's posts on its own ground), **Guard markers** (their outlines), **Lieutenants in person**, **NCPD looks away** and **Shop discounts** (the last two switch off a city power you hold).
- **Messages:** on-screen notices on or off; **Phone messages on screen** and **Answer texts from anywhere**; the daily chance of a new offer; the site's size (lower it if the page runs off the edge on V's laptops).
- **Testing:** ignore Street Cred requirements.

### Testing

The CET overlay window has a **Testing** section: advance 1, 3 or 7 days, give E$50,000, run the self-test, see the district names the game reports where V stands, make a gang attack one of your rackets now (as angry as it is, or as hotheads, a crew or in force) or take it, give back one a gang holds, and call off a fight (despawns everyone it spawned, cancels every demand, attack and retake; a wear-down stays off until V walks away). It can also start or end a gang war, move the story on a step, and open a stronghold in the district V is in. The features add rows of their own: test texts, Brick at a racket, with V, restless or turning, a boss's grudge, truce and taunt, standing and an alliance offer, every city power and the crew, and each kind of trouble (each is described in its feature's section). Each racket also has **Mark its spot here**. Marking checks that V is in the racket's district; with Ignore Street Cred on, it marks anywhere.

The self-test runs the rules on a blank empire (buying, expanding, income, collecting, bribes, crew and wages, jobs, gang pressure and tribute, closures, offers, demands, attacks, guards, losing and retaking a racket, buying back, wearing a gang down, striking first, upgrades, rank, district control, gang wars, the story, jobs in person, loyalty, clean money, the headquarters, the plug-in points; each later feature lists its own checks in its own section, and ends by checking that a blank empire holds none of its facts) and prints one PASS or FAIL line per check to the CET console. Afterwards it puts back every Crime Empire fact, V's eddies and the settings, so it is safe to run on a real save. Save first anyway.

### Automated test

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
```

**The site's formatting** (`-Tests site`): the rules tests build every page with four empires behind it (blank, a first racket, everything V can have, everything going wrong) in every district, and fail when a text or button does not fit its column, the page's edge or the screen, when a heading is left alone at the foot of a screen, or when a button does nothing. They go by an estimate of the font's widths. `site.look.world` draws each page over the screen, compares the estimate with the width the game reports, and takes a picture of every screen. It does not open a real computer, so the browser's own frame is not covered; its size is written to the log each time V opens the site.

A word matches a tag or any whole part of a name; `a+b` needs both. A word that matches nothing stops the script before the game starts. After a failure or a crash it prints the command that runs only what failed or was not reached.

- It uses its own save, `ManualSave-900`, in its own MO2 profile, "Crime Empire Test". The profile follows the mod list of "Default Modified" on each run.
- MO2 only lays a profile's saves over the real ones, so the mod loads the test save by exact name, stops if saving cannot be blocked, and the script backs up the real saves first and compares them by hash afterwards.
- The mod only does any of this when `autotest.json` is in its folder. The script puts it there for one run, in a mod only the test profile enables.
- It drives nothing: job vehicles are set down at the drop. Feel and balance still need a person.

## Balance

These are calculated results, not played ones. `tools/simulate.py` reads the numbers from the `.reds` files, copies the formulas and plays the economy day by day. Nobody has played these numbers in game yet.

**Targets**

| Target | Result |
|---|---|
| A racket, an expansion or an income upgrade pays for itself in 10 to 30 days | met: 12.0 to 29.9 |
| Wages under a quarter of income once three rackets run | met: 4.3% with 3 to 7 rackets |
| By phone, paying the gangs: Kingpin of Night City on day 60 to 100 | met in the median: day 93, but 103 in a slow run |
| First city power 10 to 25 days after the headquarters' first step, its daily cost under a tenth of income | met: 12 days, 8.0% |
| Trouble at 100% costs under a tenth of income | met: 1.2% at most |
| 10 loyalty costs less than a week of that lieutenant's wage | met: 3.3 days |
| A grudge of 100 raises a demand by no more than half | met: exactly half |
| No clean-money purchase needs more than 20 days of full batches | met: 20.0 for the headquarters' third step without a laundering front, 10.7 with one |
| About two raids a week at most (added in this pass) | met: 9.0 in the worst 30 days |

**Assumptions.** Street Cred starts at 10 and rises by 1 a day (the mod grants none). V starts with E$12,000 and earns nothing outside the empire. Every setting is at 100%. V collects every day. By phone V does no job and no fight in person. Hands-on (`--hands-on`) V does one job a day and wins half of all attacks and troubles in person; that share is an assumption, because fights are not simulated. V starts laundering on controlling a district, once 20 days of it would pay for the first headquarters step, and buys the clean-money things in a fixed order, so the first clean eddie could come sooner than the table says. *Steady* pays demands, truces, blood money and ransoms. *Greedy* never pays a gang and never bribes, and is assumed to win a lost racket back in person after 3 days. The story and its rewards, gang wars, strongholds, strikes, Inbox offers and posted guards are left out.

**What changed**

| Number | Before | After | Why |
|---|---|---|---|
| Expansion price, share of the racket's price per level (`UpgradeCostFactor`) | 0.75 | 0.45 | level 3 took 37 to 50 days to pay back; now 22 to 30 |
| Better stock | E$9,000 | E$3,800 | up to 61 days on a small racket; now 30 at most |
| Neon and a fresh fit-out | E$5,000 | E$2,000 | up to 55 days; now 29 at most |
| Pressure a day per racket level (`PressurePerLevel`) | 4 | 3 | demands came faster than one or two rackets could pay them: in 15 of 100 steady runs a gang ended up holding every racket V had, now in none |
| Price of a demand (`DemandBase` + `DemandPerPressure` x pressure) | 5,000 + 120 | 2,500 + 100 | at 75 pressure E$14,000 is now E$10,000, about six days of the first racket at level 3 |
| Highest chance of a raid a day (`RaidMaxChance`) | 60% | 30% | with 3 to 7 rackets heat sits at 85 to 100, and a raid came every other day |
| Headquarters, first step (`BaseCost`; the others are 2 and 4 times it) | E$100,000 | E$75,000 | the third step needed 26.7 days of full batches; now 20 |
| Neighbourhood discount, daily (`ShopDaily`) | E$1,500 | E$1,200 | it now comes earlier, when E$1,500 was a full tenth of income |

**Results** (100 runs, seed 1, both columns from the same script; the median day, with the 10th and 90th percentile):

| | Steady, before | Steady, after | Greedy, before | Greedy, after | Hands-on, after |
|---|---|---|---|---|---|
| Corner boss | 28 (28-29) | 24 (24-25) | 28 (28-29) | 24 (24-24) | 1 (1-1) |
| Block boss | 56 (48-never) | 46 (41-54) | 49 (45-53) | 40 (36-45) | 6 (6-6) |
| District kingpin | 76 (68-never) | 64 (57-74) | 68 (62-73) | 57 (52-62) | 14 (13-15) |
| Kingpin of Night City | 106 (95-never) | 93 (84-103) | 98 (91-104) | 84 (79-92) | 29 (29-31) |
| Full set (21 rackets at level 3) | 291 (274-never) | 236 (224-250) | never (292-never) | 237 (229-249) | 121 (119-123) |
| Everything bought | 291 (274-never) | 236 (224-250) | never (293-never) | 238 (229-249) | 121 (119-123) |
| First clean eddie | 119 (107-never) | 83 (75-95) | 108 (101-117) | 73 (68-79) | 24 (23-26) |
| Headquarters, first step | 133 (123-never) | 97 (90-110) | 122 (115-133) | 88 (80-96) | 38 (37-40) |
| First city power (the discount) | 144 (132-never) | 110 (102-122) | 135 (126-148) | 100 (92-109) | 48 (45-50) |
| Headquarters, third step | 239 (222-never) | 199 (187-212) | 262 (241-288) | 198 (188-208) | 97 (95-98) |

"Never" means not within 300 days.

Payback in days, after: rackets 17.1-23.2, level 2 12.9-17.4, level 3 22.1-29.9, better stock 12.0-29.8, neon 16.1-28.6 (the last two on a level 2 racket).

Costs as a share of racket income, after:

| Rackets | Strategy | Income a day | Wages | Raids | Hits | Takeovers | Paid to gangs | Bribes | Trouble |
|---|---|---|---|---|---|---|---|---|---|
| 1-2 | steady | 1,903 | 8.6% | 5.2% | 1.3% | 0.0% | 15.0% | 0.0% | 1.2% |
| 3-7 | steady | 15,252 | 4.3% | 0.5% | 0.1% | 0.0% | 1.9% | 0.0% | 1.0% |
| 8-14 | steady | 56,745 | 1.1% | 0.1% | 0.2% | 0.0% | 2.9% | 0.0% | 0.3% |
| 15-21 | steady | 259,502 | 0.5% | 0.0% | 0.1% | 0.0% | 1.1% | 3.9% | 0.2% |
| 1-2 | greedy | 1,885 | 9.6% | 5.1% | 2.5% | 1.5% | 0.0% | 0.0% | 0.0% |
| 3-7 | greedy | 15,740 | 4.1% | 0.5% | 0.2% | 6.3% | 0.0% | 0.0% | 0.3% |
| 8-14 | greedy | 57,760 | 1.1% | 0.1% | 0.4% | 11.8% | 0.0% | 0.0% | 0.2% |
| 15-21 | greedy | 252,724 | 0.5% | 0.0% | 0.6% | 6.6% | 0.0% | 0.0% | 0.1% |

Trouble at 50%, 100% and 200% costs a steady V with 3 to 7 rackets E$82, E$157 and E$224 a day. A demand at 75 pressure costs E$10,000 at a grudge of 0, E$12,500 at 50 and E$15,000 at 100.

```
python tools/simulate.py                      # steady, by phone
python tools/simulate.py --strategy greedy
python tools/simulate.py --hands-on
python tools/simulate.py --check              # are the numbers it reads still there?
```

`--runs`, `--seed`, `--days`, `--cred-per-day`, `--outside` (eddies a day from elsewhere), `--jobs`, `--fights`, `--trouble` and `--out` change the rest. The same seed gives the same report.

## Console helpers (CET console)

```lua
GetMod("CrimeEmpire").advance(3)  -- simulate 3 days now
GetMod("CrimeEmpire").reset()     -- wipe this save's empire
GetMod("CrimeEmpire").placeTerminal()  -- make V's current spot a terminal
GetMod("CrimeEmpire").selftest()  -- check the rules; results in the console
GetMod("CrimeEmpire").money(50000)  -- add eddies, for testing
GetMod("CrimeEmpire").district()  -- print the district names where V stands
```

## Layout

```
mod/r6/scripts/CrimeEmpire/
  Empire.reds          the rules: CrimeEmpireSystem (businesses, takings, heat, raids, buy, expand, collect, bribe)
  Site.reds            joins the Endersité site to Browser Extension: which page, and what its buttons do
  Settings.reds        Mod Settings options
  SitePages.reds       what each page of the site says, as blocks
  SiteTest.reds        the site's formatting tests
  Features.reds        plug-in points: the base class for a feature in a file of its own
  Phone.reds           texts with replies, and the prompt to answer from anywhere
  Crew.reds            lieutenants in person: standing, coming along, turning on V
  Bosses.reds          rival bosses: grudges, truces, vendettas
  Standing.reds        how each gang stands with V, and alliances
  Power.reds           city power: the precinct, the crew on call, the discount
  Pins.reds            our map pins: badge, name, never hidden behind another icon
  Ground.reds          the ground each gang holds, and its guards
  Trouble.reds         drive-bys, sabotage, kidnappings, stash raids
  Ties.reds            what V did in the game's own quests, and what the gangs make of it
  Territory.reds       fast-travel spots, war and story data and text
  World.reds           hostile turf, and every street fight (Codeware spawning, map pins)
mod/bin/x64/plugins/cyber_engine_tweaks/mods/CrimeEmpire/
  init.lua             CET events, day clock, overlay
  modules/config.lua   Lua-side settings (tick interval, terminal range)
  modules/gameapi.lua  player, session check, on-screen messages
  modules/empire.lua   thin layer over CrimeEmpireSystem for the overlay and terminal
  modules/ui.lua       ImGui window; draws a snapshot and returns the clicked action
  modules/terminals.lua     terminal spots, saved to terminals.json
  modules/terminalmenu.lua  the Operations and Rackets pages shown at a terminal
  modules/choicemenu.lua    native-looking choice list driven from Lua
tools/
  simulate.py          plays the economy offline with the numbers in the .reds files (see Balance)
```

## SiteKit

`mod/r6/scripts/SiteKit/` draws pages for the computers in the game. It uses nothing of Crime Empire, so it can become a mod of its own; for now it ships inside this one and may still change.

- `Layout.reds` measures. A `SiteLayout` is a list of `SiteBlock` rows made of texts, buttons and bars. Sizes are estimated before anything is drawn, so a test can ask `Faults(room)` whether something is too wide or too tall.
- `View.reds` draws. Extend `SiteView`, return a layout from `Header()`, `Body()` and `Footer(long)`, and act on a button in `Pressed(action)`. The header and footer stay in place and the body scrolls: mouse wheel, W and S, the arrows, or buttons with the actions `SiteView.Up()` and `SiteView.Down()`. `Tone`, `Dark` and `Font` can be overridden for another look.
- `Build(game, width, height, scale)` returns the widget to hand to Browser Extension. Call `Close()` when the page goes away, or it keeps listening to the wheel.

```swift
public class MyPage extends SiteView {
    public func Body() -> ref<SiteLayout> {
        let page = SiteLayout.Of(2500.0);
        page.Head("HELLO", "a note on the right");
        page.Add(SiteBlock.Row(0).Text("Something for sale", 34, 0, 0.0).Button("Buy", "buy", true, false));
        return page;
    }
    public func Pressed(action: String) -> Void { /* "buy" */ }
}
```

## Status

- 2026-12-23: the site scrolls with the mouse wheel, is drawn smaller (140% instead of 160%), and is built on `SiteKit`; guards are kept off the road by looking for kerbs. Compiles with all three dependency sets. **Not yet run in game.** Unverified until then: the wheel on a real laptop, the kerb check, and allied fighters in one of V's fights (`ally.fight.world`). The page does not adapt to each laptop's screen yet: opening it logs the sizes of the browser's frame, which are needed for that.
- 2026-12-23: the lines below dated 2026-12-23 ran in game: 786 checks passed and 2 failed, both in the tests themselves and fixed since, no crash. This replaces "not yet run in game" there. The pictures showed guards standing in a street.
- 2026-12-23: the site has five tabs with sub-pages, a new look, and formatting tests (`SitePages.reds`, `SiteKit/Layout.reds`, `SiteTest.reds`). **Not yet run in game.**
- 2026-12-23: a kidnapping's hideout can be in any of the gang's districts and never twice running in the same place. **Not yet run in game.**
- 2026-12-23: gang ground (`Ground.reds`): who holds which neighbourhood, and guards posted there who treat V as their gang does. Compiles with all three dependency sets, without Codeware, and without Browser Extension and Mod Settings. **Not yet run in game**, its tests included. Unverified until then: where the posts end up standing, how they look at V, and allies joining a fight. The numbers are first guesses.
- 2026-12-23: story ties (`Ties.reds`): what V did in the game's own quests moves the gangs' standing. Compiles with all three dependency sets, without Codeware, and without Browser Extension and Mod Settings. **Not yet run in game**, the self-test checks included. Unverified until then: that the game's journal answers to these paths from a script, the texts, and the list on the Story page. The numbers are first guesses.
- 2026-12-23: standing and alliances (`Standing.reds`, see [Friends and allies](#friends-and-allies)). Compiles with all three dependency sets, without Codeware, and without Browser Extension and Mod Settings. **Not yet run in game**, the self-test checks and `ally.fight.world` included. The numbers are first guesses.
- 2026-12-23: map pins (`Pins.reds`) have their own badge (a dark diamond with a red edge) and name, and stay visible next to a fast-travel point, where the map used to hide them. A right click on one sets a route instead of removing it. Seen in game on the kidnapping.
- 2026-12-23: the whole stack (phone, crew in person, rival bosses, city power, more trouble, balance) ran in game: all 98 automated tests passed, 598 checks, no crash. This replaces "not yet run in game" in the lines below. The tests do not cover whether NCPD ignores V, prices on the vendor screen, how the phone notices and pages look, or how hard and how much fun it is.
- 2026-12-22: balance pass from a simulation (`tools/simulate.py`, see [Balance](#balance)); it replaces the first guesses named below. Compiles with all three dependency sets, without Codeware, and without Browser Extension and Mod Settings. **Nothing in this stack (phone, crew in person, rival bosses, city power, more trouble, balance) has been run in game.**
- 2026-12-22: crew in person (`Crew.reds`): lieutenants at your rackets, bringing one along, and loyalty deciding what they do in a fight. Compiles with all three dependency sets, without Codeware, and without Browser Extension and Mod Settings. **Not yet run in game.** Unverified until then: the character records chosen, their looks, following V, and the prompt beside a lieutenant.
- 2026-12-22: rival bosses (`Bosses.reds`): a named boss per gang with a grudge and a memory, taunts, truces, vendettas and calls for help in wars, all by phone. Compiles with all three dependency sets, without Codeware, and without Browser Extension and Mod Settings. **Not yet run in game**, the self-test checks included. The numbers are first guesses.
- 2026-12-22: more trouble (`Trouble.reds`): drive-bys, sabotage, a kidnapped lieutenant and raids on the stash. Compiles with all three dependency sets, without Codeware, and without Browser Extension and Mod Settings. **Not yet run in game.** Unverified until then: the new fight kind in the world, the sabotage clock, the rescue's spot, and the self-test checks. The numbers are first guesses.
- 2026-12-22: the phone (`Phone.reds`): texts from lieutenants and gangs with replies, and a prompt to answer from anywhere. Compiles with all three dependency sets, without Codeware, and without Browser Extension and Mod Settings. **Not yet run in game.** Unverified until then: the on-screen notice, the prompt, and that object fields (rows, buttons) reach the Lua side as expected.
- 2026-12-22: city power (`Power.reds`): friends at the precinct, a crew on call, the neighbourhood discount. Compiles with all three dependency sets, without Codeware, and without Browser Extension and Mod Settings. **Not yet run in game.** Unverified until then: that NCPD ignores V, that prices fall on the vendor screen, and that the called crew fights V's enemies outside the mod's own fights. The prices are first guesses.
- 2026-12-22: plug-in points for features (`Features.reds`): events, number modifiers, rows and buttons on the site, the overlay and the terminal menu, world and automated-test hooks. They change nothing in play by themselves. Compiles with all three dependency sets, without Codeware, and without Browser Extension and Mod Settings. **Not yet run in game.**
- 2026-12-20: CET prototype. Overlay confirmed in game on 2026-12-21 (eddies, Street Cred and the business list read correctly).
- 2026-12-21: standing terminals. Confirmed in game (menu shows, scrolls, switches pages, greys out locked rows).
- 2026-12-21: crew, gang turf, the jobs board, inbox offers, ranks, Mod Settings options and an in-game self-test added. Compiles; not yet run in game, and the numbers are first guesses.
- 2026-12-22: laundering, officials and a headquarters. **Not yet run in game.**
- 2026-12-22: crew loyalty. **Not yet run in game.** The numbers are first guesses.
- 2026-12-22: guards standing at V's rackets. **Not yet run in game.**
- 2026-12-22: jobs V does in person. **Not yet run in game.** Unverified: that the car spawns on clear ground and its doors open for V, and how the witness behaves under fire.
- 2026-12-22: territory (21 rackets, spots from fast-travel points, district control, turf wars, strongholds), gang wars and the story. Compiles against 2.51. **Not yet run in game.** Unverified until then: how many fast-travel points report a position (the CET log says), the two gangs actually fighting each other, neutral and friendly gang members on controlled turf, that `q005_done` is set after The Heist, and the balance.
- 2026-12-22: rival takeovers (demands, attacks, fights at the racket with your guards, held rackets, retakes, buy-backs, striking first), hostile turf, racket and empire upgrades, the site renamed Endersité with an Upgrades page and a size setting. Compiles against 2.51 with Codeware; the rules self-test covers the takeover cycle. **Not yet run in game.** Unverified until then: the district names the game reports for Watson, Westbrook, Santo Domingo and Dogtown (the overlay shows them), the gang and guard character records, guards actually fighting the attackers, and the map pin.
- 2026-12-21: rules moved to redscript and the Endersité computer site added. Both scripts compile against the game's 2.51 scripts with Browser Extension and Mod Settings (`tools/check-redscript.ps1`). The site loaded in game on 2026-12-21 and showed the right numbers, with Collect and Pay off NCPD greyed out at zero takings and heat. **Not yet confirmed**: mouse clicks (tab switching, actions), buying, payouts and raids. After that run the page was scaled up 1.6x and its backdrop made opaque; that change is untested.

## Development

Scripts in `tools/` run in PowerShell 7 (`pwsh`) on the modding PC. Paths default to this PC's setup; each takes parameters to override them.

- `tools/check-redscript.ps1` compiles `mod/r6/scripts` offline with redscript's `scc.exe`, against the game's own script bundle plus the dependency mods' scripts (Browser Extension, Mod Settings, Codeware). It prints errors and warnings and exits 1 on failure. On an error scc opens a message box and waits; the script closes its own scc about a second later. Add dependencies to the `$Dependencies` list at the top. `-KeepTemp` keeps the build folder. `-Without Codeware` or `-Without BrowserExtension,ModSettings` leaves dependencies out, to compile the `@if(!ModuleExists(...))` paths (Browser Extension needs Mod Settings, so those two go together).
- Redscript quirk, found in game: indexing or counting a function's result directly (`ArraySize(this.GetJobs())`, `this.GetList()[0]`) gives wrong values at runtime even though it compiles. Put the result in a local first.
- `tools/deploy.ps1` mirrors `mod/` into the MO2 mod folder `Crime Empire (dev)`. It refuses to run while the game or MO2 is open. It keeps `meta.ini` and `terminals.json` and replaces everything else. `-DryRun` shows what it would do.
- `tools/simulate.py` (Python 3, standard library only) calculates how the economy plays out. `python tools/simulate.py --check` lists every number it reads from the `.reds` files and exits 1 when one is missing or a formula it copies has changed; run it before committing a change to a number or a rule. When a formula changes on purpose, change its copy in the script too.
- `tools/package.ps1 -Version 0.1.0` writes `dist/CrimeEmpire-0.1.0.zip` with `bin/` and `r6/` at the root.

### Adding a feature

A feature is one class in its own `.reds` file (module `CrimeEmpire`) that extends `CEFeature` from `Features.reds`, plus one line in `CrimeEmpireSystem.Features()`:

```
ArrayPush(this.m_features, new CEPhoneFeature());
```

`@addMethod` on the mod's own classes does not compile (`UNRESOLVED_REF`, or `INVALID_ANN_USE` with the module name), so a feature is handed the system and calls its public helpers (`GetFact`, `SetFact`, `AddFact`, `Roll`, `TakeMoney`, `Notify` and so on). Every method of `CEFeature` does nothing until overridden:

| Method | For |
|---|---|
| `Owner()` | its number: 1 phone, 2 crew, 3 bosses, 4 city power, 5 trouble, 6 standing and alliances, 7 gang ground, 8 story ties, 10 the site, 9 the self-test's double |
| `FactKeys(sys)` | every fact it uses, without the prefix. 0 must mean "nothing yet" |
| `RunDay(sys, day)` | once per simulated day, near its end |
| `Heard(sys, event, id, amount)` | the events below |
| `Modify(sys, what, id, value)` | the numbers below |
| `Rows(sys, page)` | lines with buttons for a page |
| `Alerts(sys)` | what needs V now: top of every site page, and the overlay |
| `Command(sys, command)` | a button was pressed: `""`, or why not |
| `CallOff(sys)` | testing: cancel whatever it has staged |
| `Tests()` | the names and tags of its tests, `CETest.Of("feature.thing.rules", "tag tag")` |
| `SelfTest(sys, name)` | runs its rules test of that name, through `sys.Check()`, each feature on a blank empire (`sys.TestBlank()`, `sys.TestForce()`) |
| `WorldTick(world, sys, player, dt)` | every tick of the world layer, about 2 seconds |
| `FightBegan`, `FightEnded(world, sys, kind, id, ...)` | a fight at a racket, `"stronghold"` or `"job"`; `kind` as in `CrimeEmpireWorld.m_kind` |
| `AutoTest(t, name, player)` | its world tests for `tools/autotest.ps1`, one step per call |

**Pages** for `Rows`: the site's tabs `ops`, `rackets`, `upgrades`, `crew`, `turf`, `jobs`, `inbox`, `story`, `money`, `ledger`; `testing` (the overlay's Testing section); and `prompt` (offered as a choice prompt wherever V stands, with "Later" to put it off until its text changes). The overlay also shows `ops`, `crew`, `turf`, `jobs`, `inbox` and `money`; a terminal shows `inbox`, `crew`, `turf` and `money`. Build a row with `CERow.Make(text, note, tone).Button(label, command, enabled)`.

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
| `war_start` | gang A | index of gang B in `GetGangs()` |
| `war_backed` | gang | 0 |
| `war_end` | winner | 1 V backed the winner, -1 the loser, 0 neither |
| `broken` | gang | 0 |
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
| `wage` | crew | daily wage |
| `skill` | crew | skill |
| `street_guards` | racket | people standing outside |

The result is used as it is, so keep it in a sensible range. Do not ask the system for the same number inside `Modify`: that never ends.

Things to know:

- With its facts at 0 a feature must change nothing, or the rules' own self-test checks fail.
- The self-test puts back the settings it knows. A feature with settings of its own puts those back itself.
- Without Codeware, `CrimeEmpireWorld` is a stub and `CrimeEmpireTest` does not exist. Put `@if(ModuleExists("Codeware"))` on an override of `WorldTick`, `FightBegan` or `FightEnded` that uses more of the world than the stub has, and on every override of `AutoTest`. Check with `-Without Codeware`.
- Spawn with `world.Spawn` or `world.SpawnLook` under a tag of your own and remove with `world.Despawn`. `world.AddGuard(id)` puts someone on V's side in the fight under way (not in a street fight between gangs); `world.AddEnemy(id)` on the other.
- `FightEnded` reports `won` for a fight won or played out, including a street fight between gangs, whoever won it. It is false when V left or died, the fight was called off or could not be staged, or the job's vehicle was wrecked. It only comes after a `FightBegan`.
- Automated-test names must not start with `attack` or `job`, or hold a comma.

CI (`.github/workflows/ci.yml`) runs on every push and pull request. It checks Lua syntax with `luac5.1 -p`, runs luacheck (settings in `.luacheckrc`) and checks that `.reds` files are non-empty UTF-8. It cannot compile redscript, because that needs the game's copyrighted scripts; run `tools/check-redscript.ps1` before pushing.

## Roadmap

1. **Prototype (this).** Numbers tuned by simulation. Still open: playing it, and tuning by feel from first purchase to the full set.
2. **In-world access.** Done: player-placed terminal spots with a native choice menu, and the Endersité site on V's computer. Also done, not yet run in game: the phone, with texts for demands, raids, payouts and jobs. The mod keeps its own threads; Phone Extension Framework is not installed here and how it works is unconfirmed, so nothing depends on it.
3. **Turf.** Done: gang pressure and hits, tribute, lieutenants with perks, takeovers with fights at player-marked racket spots, hostile turf, upgrades. Also done: default spots, district control, gang wars, strongholds, the story. Also done: crew loyalty, laundering, officials, a headquarters. Also done, not yet run in game: crew in person, rival bosses, more trouble, city power.
4. **Jobs.** Done: a jobs board resolved by crew. Also done, not yet run in game: jobs V plays in person, and jobs offered by phone.

## Design questions, settled

- **Is V a kingpin who delegates, or still out running the jobs?** V starts hands-on and gradually becomes a kingpin who runs things by phone as the crew grows. Going in person always stays possible, and pays better.
- **What does the money buy once eddies stop mattering?** Power over the city, bought with clean money, and not only more income.

## Design questions still open

- How fast should a hands-on V rise? One job a day in person makes V Kingpin of Night City in about a month in the simulation, three times as fast as by phone (see [Balance](#balance)).
- Should paying a gang be worth it? In the simulation a V who never pays, and wins every lost racket back in person, does about as well as one who always pays.
