# crime-empire

## 0.3.0

### Minor Changes

- For mod authors: what another mod can ask of Crime Empire is now a module for each subject (`CrimeEmpire.Fights`, `Gangs`, `Districts`, `Rackets`, `Crew`), and a mod can be told when a fight starts or ends and when a racket is taken or lost (`CrimeEmpire.Events`). New: where a racket is, who holds it, whether it is under attack and where its people stand. `CrimeEmpireAPI` from 0.2.1 still answers as before. See "For other mods" in docs/DEVELOPMENT.md.

- With ArchiveXL installed, an attack on a racket, one to take back, your own job, trouble and errands are entries in the game's journal, and end there as succeeded or failed. Without ArchiveXL nothing changes. "Journal entries" in the settings turns them off.

- Every racket with a known place now has a pin on the map: blue-edged for yours, grey for a gang's, red where something is going on. The map's Custom filter list has a Crime Empire row that goes through all rackets, yours, the gangs' and hidden. "Rackets on the map" in the settings turns it off.

- Every racket can be switched off in the settings (category "Rackets"). One that is off is listed nowhere, has no pin, earns nothing, is not attacked and does not count in its district. What you had there is kept and comes back when you switch it on again.

- Every racket is now where the game itself puts that gang. There are 39, up from 24, and every gang has at least one: the Mox by Lizzie's, Maelstrom in Northside, the Scavengers in Pacifica. Five that stood on ground their gang is not on are replaced, and what you had at one of them moves to the racket in its place when you load an older save. A district takes two thirds of its rackets to control, whatever their number. A guard post keeps which way its guard faces.

- Six more gangs, and the Badlands:

  - **Maelstrom, the Mox, the Scavengers, the Wraiths, the Aldecaldos and the Scrappers** join the six there were. Each has a boss of its own with a voice (generated for now), a lieutenant, its own fighters and cars, a standing with V, wars with its neighbours, alliances and stashes. With CyberBane installed they are the same gangs over there.
  - **The Badlands are the eighth district**, with three rackets: a highway toll and a wreck yard on the Wraiths' roads, and a smuggling run on the Aldecaldos'. Dakota Smith is their fixer.
  - **Who holds what follows the city.** The waterfront skim in Watson is Maelstrom's, with Northside as their home ground. The Downtown members' club is the Animals', who work its door. Dogtown's airdrop salvage is the Scrappers'. The Mox and the Scavengers hold no racket yet. A save keeps its rackets; only the gang leaning on those three changes.
  - **Fixed:** ten of the tougher fighters and three bosses named for the story's fights were not in the game, so they never appeared. The self-test now asks the game for every fighter and car.

### Patch Changes

- Runs beside Night City Remembers and EDO, also together with CyberBane: the tests pass with all of them installed.

  - With Night City Remembers' spawn culling on, its culling went for the attackers of a gang V had bled as they appeared, and they came without their markers. The people of a Crime Empire fight are now left alone.
  - Where V runs a district, a gang Night City Remembers has hostile is no longer calmed: its grudge stands.

- Fixes to the CET window and the terminals:

  - A terminal's menu keeps up while you stand there: after skipping time, takings, prices and texts are today's.
  - A terminal you closed the menu of works again after loading a save.
  - A racket held by a gang is no longer offered for expansion at a terminal.
  - No prompts or terminal menus while you play as somebody other than V, and the CET window doesn't show the empire or spend that person's money.
  - The CET window shows what each racket really brings in, as the site does, and says when one is closed.
  - A damaged list of terminal spots is kept as `terminals.json.bad` instead of being overwritten, and you are told when a spot can't be saved.
  - With a save loaded, the CET window says what is wrong instead of asking you to load one.
  - "Yes, wipe it" no longer stays armed after the window is closed.
  - The CET window says where to pick a side in a gang war: on the site's War page.
  - The CET window's Home tab names the rackets that are under attack or about to be.
  - The CET window's People tab shows the fixers, with the ways to make amends.

- Fixes on Endersité:

  - Without Codeware, the Crew page has its Bonus button again.
  - With NCPD raids turned off, Overview and Story no longer warn of raids.
  - Launder is only offered once there is enough to launder, and Books says how much that is.
  - Overview shows all of your uncollected takings, also past two billion.
  - A page left open while a new day begins no longer takes a job or an offer you haven't seen: it says so and shows the new ones.
  - A kidnapped lieutenant is shown as held by a gang, not as laid up, also after you refuse the ransom. One you lent to a fixer or sent on an errand is shown as away. The overlay says the same.
  - Your cut has its own heading on Books, offers read "from the Tyger Claws", and the Crew page says loyalty pays off at 80, not above it.

- In Debug > Spots, the people shown on a racket's posts are on V's side and stand alone there, facing as V's own guards do.

- **Debug > Spots** in the overlay can put somebody on every guard post of a racket to look at, says which posts nobody can walk from to the door, and keeps your verdict on each racket in `spots-review.txt`.

## 0.2.1

### Patch Changes

- The mod has a licence, and it comes with the download (`LICENSE.txt` in the mod's CrimeEmpire folder): play it, read it and show it freely; ask before giving out copies, publishing something built from it, or training a model on it. It is free and stays free.

## 0.2.0

### Minor Changes

- Akemi Kurosu is now spoken by a person, recorded for this mod, as Brick is. It is her Voice A and the default; her three generated voices stay as AI A, B and C. Brick's recordings keep the ends of their words: quiet last syllables were being trimmed.

- Eighteen rackets have an address of their own, picked by hand at the door, and six places each where their people stand. Your guards, and a gang that holds the racket, stand there instead of somewhere around a fast-travel point. A save from before moves its rackets to the new addresses, unless you marked a spot yourself or the racket is being fought over. Dogtown's three are still placed by themselves.
- **Debug > Spots** in the overlay goes through every racket: go there, say where it is, and mark where up to six of its people stand.

- Attackers drive in. Hotheads, a crew, the whole gang, a drive-by and a stash raid now come by car, pull up near you and get out, instead of appearing at the racket. Where no road leads they come on foot. "Attackers drive in" in the settings turns it off.
- Endersité starts higher on the screen, right under the computer's own tabs, so more fits on a page. The site no longer hides those tabs.

- Hired lieutenants are now contacts on V's phone. They ring about what matters, such as an attack or a problem of their own, and you hear them only once you pick up; a call you miss is kept as a text. You can call them too, and each has a picture of their own, which is how they look in person. With Phone Extension Framework installed (optional), their texts are threads in the phone's own Messages, and you can reply there.

- Prices are the size of what you buy. The first racket costs E$45,000 and the dearest E$72,000,000; Kingpin of Night City is E$1,000,000,000 of lifetime earnings. Takings, wages, bribes, tribute and everything else grew with them, and a racket pays for itself in 8 to 10 days.
- The outfit has its own money, the bankroll. It pays for everything the outfit buys; V's pocket only covers what the bankroll cannot. Wages and upkeep never touch the pocket.
- V's cut: Lean, Fair, Heavy or Greedy, of takings and job pay, with a cut of its own for any one job if you want. A lieutenant who ran the job or works the racket may notice a heavy cut and text about it; what you answer moves their loyalty.
- A save from before starts with an empty bankroll and the new prices. What V has earned so far is kept as it was, so the rank may drop.

- The fixers notice you. Each of the seven has an opinion of what your empire does to their district, on a new Fixers page. "The empire and the fixers" in the settings decides what it costs: nothing, better or worse pay for their gigs (default), being shut out of paid gigs, or being shut out of gigs and story. **Warning: with the last one, falling out with a fixer can stop the main story until you make amends.** There is always a way back, and turning the setting down opens every door at once.
- The Relic. As the main story goes on your lieutenants notice that V isn't well, and ask. Tell them, change the subject or lie. Loyal ones who know cover for you on the bad days; others may talk, or decide you're no longer fit to run things. Name who takes the chair before you go to Embers. Johnny has opinions. "The Relic" in the settings: off, flavor only or full.
- Something personal: each lieutenant has one thing to ask of you.
- Friends of V: Panam, Judy, River and Kerry can help the empire once their stories are told.
- Before Embers: clean money buys a lead on a cure, pressure on Hanako and a way into Arasaka Tower.
- Lifepaths give a small head start.

- Everybody who calls or texts V now has a voice, with Audioware installed (optional): the lieutenants, the gangs' bosses, the fixers, V's friends, Johnny and the lookout. Brick is spoken by a person, recorded for this mod. The other voices are generated and invented, also for the game's own characters. The subtitles stay and keep time with them. A new Voices page in the settings silences attack calls or any one of them, and Brick and Akemi Kurosu each have three generated ones (AI A, B and C) to choose from. "Your own recordings" plays lines you recorded yourself instead (how: the repository's development guide).

- Everything that comes in is split as it arrives. You set what the outfit keeps (95, 90, 80 or 65%); your cut is what is left. It waits on the ledger, out of reach of anything the outfit buys or loses, and is paid into your pocket by itself every 7 days. Books shows what is waiting, the days left, and who is paid from what.
- A job you do yourself uses the cut that job had on the board.
- A lieutenant who notices a heavy cut has added up what prep really cost. "You're seeing things" is now "Prep ran over".

- Gang wars no longer come one at a time. Up to three run side by side, a gang fights in two at most, and you pick a side (or arm both) in each one separately. Old enemies, such as the Valentinos and 6th Street, go to war most often and for longer; any two neighbours still can, and a gang that just lost is picked on.
- Shifting Wars, a small separate add-on for CyberBane (`ShiftingWars-<version>.zip`): with it, two gangs at war in Crime Empire are rivals in CyberBane while the war lasts. CyberBane's own rivalries stay. It changes CyberBane in a way its author does not support, so it is optional. Without it, a war is a line in CyberBane's History.

- Brick and Akemi Kurosu can speak in a voice generated from your own: `tools/voices.py own` makes it, as a separate mod, and "Own voice" in the settings plays it.

- Fewer people say the same sentence. Each gang boss now threatens, gloats and asks for ransom in their own words, each fixer has their own way of calling V a colleague, and Kenji, Static and June report on gigs and complain about pay like themselves. A few lines that were unclear or wrong are fixed: Kurt Hansen died at the Black Sapphire, not at the stadium.

- Endersité fits itself to the computer it is opened on, instead of running past the edge of the window. The old "Site size" setting is replaced by "Endersité text size".
- The CET window has tabs, and a Debug tab with many more options: money, heat, gang pressure, loyalty, any racket, going to a racket's spot, and the self-test by group.
- Street money and clean money are explained where you use them, and takings can be laundered straight from the overview.

- Everybody who texts V now talks like Night City: the crew, the bosses, the fixers, V's friends and Johnny, each in their own way.

- "Say that again" beside a text's replies now reads it aloud: played as subtitles, with the speaker's name, in short lines that no longer run off the screen. "Read texts aloud" in the settings (off by default) does that for every text, when nobody else is talking.

- Endersit� is by introduction only. Before The Heist you are a guest of a site that sells "rare goods and services" and shows you nothing: no listings, no account. After Konpeki, Ines Varga vouches for you and texts you the key over a secure line, and the site opens. A save that already had rackets keeps its account; "Start the story early" opens it at once.
- No offers arrive before you have an account.
- Endersit� has a logo of its own in the browser, in place of the borrowed one.

- Crime Empire works with CyberBane (2.9.0 or newer) when both are installed. Neither starts a fight while the other has one going. Tribute, truces, alliances and what your lieutenants do count for that gang's standing on the street, and a gang's grudge there brings it to your rackets sooner (or later, if they like you). A district where you own every racket is yours on CyberBane's streets, and a hired lieutenant can join your crew there. "Work with CyberBane" in the settings turns it off. Other mods can now ask Crime Empire what it is doing (`CrimeEmpire.Api`).

### Patch Changes

- A lieutenant's text about a job now says how its pay is split and has the Cut -5 and Cut +5 buttons on the Messages page, as the Jobs page does. Both are the same buttons, so they always agree.

- Turning Gang takeovers off calls off a demand or an attack that is still open. It used to stay open for ever.
- Cheap product pays for all three days it promises, not two.
- The truce in the Inbox really calls off that gang's soldiers, and its price follows what you hold on that gang's ground, like tribute and demands.
- Selling the racket your headquarters is in gives up the headquarters. Buying the racket again no longer brings it back.
- The notice about a trashed racket counts a bolt-hole when it says how long the place is closed.
- Two gangs that just stopped fighting leave each other alone for 5 days, also when another war ends in the meantime.
- An attack you are fighting off in person is no longer settled by the dice when its day runs out. The deadline waits until the fight is over.

- Fights hold together. A stronghold no longer hangs when a wave fails to appear, a fight isn't won while a car is still arriving, and people you shot in their car no longer come back on foot.
- Your guards stay in a fight when you step back from the racket, and no longer turn up twice when you arrive by fast travel.
- After taking a racket back by upload, whoever is left there is gone once you have moved off.
- The story's lieutenant always comes with their own gang, and is never swapped for a common soldier.
- When a second lieutenant turns on you, the first is still marked, and still gone once you have left them behind.
- The last two in a shipment's ambush are marked, and one who is stuck somewhere is replaced.
- A racket's pin follows when you mark a new spot during an attack.
- With CyberBane: an enemy who runs also counts when you wear a gang down and in street fights between gangs, and is no longer replaced. While you fight the story's lieutenant, it is their gang's crews that CyberBane holds back.
- Your guards and lieutenants stay out of Johnny's flashbacks.

- Gangs that attack a racket find it. Their cars set out once you are near and drive to the racket, not to where you happened to be, and a car that gets no nearer is given up sooner. Whoever comes on foot starts further off, out of your sight.
- An attack is easier to find: its red diamond on the map is no longer hidden by a shop's icon, and everybody who comes to your racket is marked from the start.
- Texts say what they are about (threat, offer, job and so on), with a legend, and what each answer does. A gang's demand is one text, no longer a text and an offer. "Post ... there" sends your best guard, which is Brick if he is free.
- Gang members who came by car stand down when an attack is over or called off. They used to stay hostile, and kept V in combat.

- In a district you control, the gang's people are neutral at most, never friendly, so you can always start the fight. The people of a quest or a gig, and anyone guarding a place with its own security, are left as the game made them: a gig that sends you to rob a gang on your own turf plays as it should.

- A job's own cut is set with Cut -5 and Cut +5 buttons, up to 25 points either side of your usual cut. The more you take, the likelier the one who ran it notices. The send button says what its percentage is: "95% chance to pull off".

- The map pin of a job you are doing yourself says which job it is. It used to say "job".

- Your own people no longer have a marker reading INVALID over their heads or a green outline. **Guard markers** is now **Mark your own people**, under Testing in the settings, and it is off unless you turn it on. Enemies are marked as before.

- Phone fixes:

  - Opening the overlay or a terminal no longer marks every text read, which also made waiting calls disappear.
  - When a reply you paid for is refused, what came out of your own pocket goes back there.
  - The daily count no longer says job pay came from the rackets, and says where the takings go.
  - "Do it" is only offered when somebody is free to go.
  - A lieutenant asking about your cut is marked CREW, and Ines Varga's welcome is no longer marked THREAT.
  - "Phone messages on screen" off now stops every notice of a text, and texts can still be read aloud without them.
  - Trying out the voices no longer pushes real texts out of the inbox.

- Johnny's flashbacks are left alone: while you play as somebody other than V, no Crime Empire notices or texts come up, and nothing new comes at you (demands, attacks, raids, trouble, offers). The empire still earns meanwhile, and new texts wait under Messages.

- With CyberBane: an enemy who loses their nerve and runs or gives up counts as beaten. The fight no longer waits for V to hunt them down, and they are not marked or replaced.

## 0.1.0

### Minor Changes

- The first release: 21 rackets across Night City to take, run, guard and lose.

  - Rival gangs who demand, attack and take over, each with a boss who remembers. Gangs hold their own ground, go to war with each other, and can be won over as allies.
  - Lieutenants who text, stand at your rackets, come along on jobs and may turn on you.
  - Heat, raids, laundering, officials to buy and a precinct that looks the other way.
  - What you did in the game's own quests changes how the gangs see you.
  - The Endersité, a scrolling site on every computer in the city, to run it all from.
