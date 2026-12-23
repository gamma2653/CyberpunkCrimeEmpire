# Status and roadmap

[<< back to the front page](../README.md)

## Status

- 2026-12-23: the site scrolls with the mouse wheel, is drawn smaller (140% instead of 160%), and is built on `SiteKit`; guards are kept off the road by looking for kerbs. Compiles with all three dependency sets. **Not yet run in game.** Unverified until then: the wheel on a real laptop, the kerb check, and allied fighters in one of V's fights (`ally.fight.world`). The page does not adapt to each laptop's screen yet: opening it logs the sizes of the browser's frame, which are needed for that.
- 2026-12-23: the lines below dated 2026-12-23 ran in game: 786 checks passed and 2 failed, both in the tests themselves and fixed since, no crash. This replaces "not yet run in game" there. The pictures showed guards standing in a street.
- 2026-12-23: the site has five tabs with sub-pages, a new look, and formatting tests (`SitePages.reds`, `SiteKit/Layout.reds`, `SiteTest.reds`). **Not yet run in game.**
- 2026-12-23: a kidnapping's hideout can be in any of the gang's districts and never twice running in the same place. **Not yet run in game.**
- 2026-12-23: gang ground (`Ground.reds`): who holds which neighbourhood, and guards posted there who treat V as their gang does. Compiles with all three dependency sets, without Codeware, and without Browser Extension and Mod Settings. **Not yet run in game**, its tests included. Unverified until then: where the posts end up standing, how they look at V, and allies joining a fight. The numbers are first guesses.
- 2026-12-23: story ties (`Ties.reds`): what V did in the game's own quests moves the gangs' standing. Compiles with all three dependency sets, without Codeware, and without Browser Extension and Mod Settings. **Not yet run in game**, the self-test checks included. Unverified until then: that the game's journal answers to these paths from a script, the texts, and the list on the Story page. The numbers are first guesses.
- 2026-12-23: standing and alliances (`Standing.reds`, see [Friends and allies](GUIDE.md#friends-and-allies)). Compiles with all three dependency sets, without Codeware, and without Browser Extension and Mod Settings. **Not yet run in game**, the self-test checks and `ally.fight.world` included. The numbers are first guesses.
- 2026-12-23: map pins (`Pins.reds`) have their own badge (a dark diamond with a red edge) and name, and stay visible next to a fast-travel point, where the map used to hide them. A right click on one sets a route instead of removing it. Seen in game on the kidnapping.
- 2026-12-23: the whole stack (phone, crew in person, rival bosses, city power, more trouble, balance) ran in game: all 98 automated tests passed, 598 checks, no crash. This replaces "not yet run in game" in the lines below. The tests do not cover whether NCPD ignores V, prices on the vendor screen, how the phone notices and pages look, or how hard and how much fun it is.
- 2026-12-22: balance pass from a simulation (`tools/simulate.py`, see [Balance](BALANCE.md#balance)); it replaces the first guesses named below. Compiles with all three dependency sets, without Codeware, and without Browser Extension and Mod Settings. **Nothing in this stack (phone, crew in person, rival bosses, city power, more trouble, balance) has been run in game.**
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

## Roadmap

1. **Prototype (this).** Numbers tuned by simulation. Still open: playing it, and tuning by feel from first purchase to the full set.
2. **In-world access.** Done: player-placed terminal spots with a native choice menu, and the Endersité site on V's computer. Also done, not yet run in game: the phone, with texts for demands, raids, payouts and jobs. The mod keeps its own threads; Phone Extension Framework is not installed here and how it works is unconfirmed, so nothing depends on it.
3. **Turf.** Done: gang pressure and hits, tribute, lieutenants with perks, takeovers with fights at player-marked racket spots, hostile turf, upgrades. Also done: default spots, district control, gang wars, strongholds, the story. Also done: crew loyalty, laundering, officials, a headquarters. Also done, not yet run in game: crew in person, rival bosses, more trouble, city power.
4. **Jobs.** Done: a jobs board resolved by crew. Also done, not yet run in game: jobs V plays in person, and jobs offered by phone.

## Design questions, settled

- **Is V a kingpin who delegates, or still out running the jobs?** V starts hands-on and gradually becomes a kingpin who runs things by phone as the crew grows. Going in person always stays possible, and pays better.
- **What does the money buy once eddies stop mattering?** Power over the city, bought with clean money, and not only more income.

## Design questions still open

- How fast should a hands-on V rise? One job a day in person makes V Kingpin of Night City in about a month in the simulation, three times as fast as by phone (see [Balance](BALANCE.md#balance)).
- Should paying a gang be worth it? In the simulation a V who never pays, and wins every lost racket back in person, does about as well as one who always pays.
