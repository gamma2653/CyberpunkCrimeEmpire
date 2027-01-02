// Crime Empire: rival bosses. Each gang has a boss who remembers what V did,
// taunts, offers truces and holds grudges. They speak through the phone and
// change how their gang behaves; nothing here spawns anybody. See "Rival bosses"
// in docs/GUIDE.md.

module CrimeEmpire

// Tuning, names and lines.
public abstract class CEBossConfig {
    public static func GrudgeMax() -> Int32 { return 100; }
    public static func DailyFall() -> Int32 { return 1; }

    // What raises it.
    public static func BeatenInPerson() -> Int32 { return 8; }
    public static func BeatenByGuards() -> Int32 { return 3; }
    public static func Struck() -> Int32 { return 10; }
    public static func StashByV() -> Int32 { return 10; }
    public static func StashByCrew() -> Int32 { return 6; }
    public static func Retaken() -> Int32 { return 10; }
    public static func BackedEnemy() -> Int32 { return 15; }
    public static func RefusedTruce() -> Int32 { return 10; }
    public static func BrokeTruce() -> Int32 { return 25; }
    public static func WonAgainstV() -> Int32 { return 20; }
    public static func BetrayedAlliance() -> Int32 { return 30; }

    // What lowers it.
    public static func TributePaid() -> Int32 { return 10; }
    public static func DemandPaid() -> Int32 { return 8; }
    public static func TruceMade() -> Int32 { return 20; }
    public static func WonWithV() -> Int32 { return 30; }
    public static func BloodMoneyPaid() -> Int32 { return 40; }

    // What it does.
    public static func DemandCostDivisor() -> Int32 { return 2; }    // percent dearer = grudge / this
    public static func AttackDivisor() -> Int32 { return 5; }
    public static func ThresholdDivisor() -> Int32 { return 10; }
    public static func AngryGrudge() -> Int32 { return 50; }         // one more attacker
    public static func FuriousGrudge() -> Int32 { return 80; }       // two more, and the vendetta
    public static func MaxAttackers() -> Int32 { return 12; }

    public static func TauntGap() -> Int32 { return 2; }             // days between taunts from one boss

    public static func TruceDays() -> Int32 { return 10; }
    public static func TruceMaxGrudge() -> Int32 { return 30; }      // offered below this
    public static func TruceMinPressure() -> Int32 { return 30; }
    public static func TruceMaxPressure() -> Int32 { return 70; }
    public static func TruceGap() -> Int32 { return 10; }            // days between offers from one boss
    public static func TruceChance() -> Float { return 0.25; }       // a day, inside the window
    public static func TruceWait() -> Int32 { return 3; }            // days V has to answer
    public static func TruceCost() -> Int32 { return 5000; }
    public static func TrucePerPressure() -> Int32 { return 60; }
    public static func TrucePressure() -> Int32 { return 30; }       // pressure falls to this at most
    public static func TruceThreshold() -> Int32 { return 1000; }    // no pressure reaches it

    public static func VendettaReset() -> Int32 { return 50; }       // it can come again after falling below this
    public static func VendettaWait() -> Int32 { return 3; }
    public static func VendettaPressure() -> Int32 { return 20; }
    public static func BloodMoney() -> Int32 { return 15000; }
    public static func BloodMoneyPerGrudge() -> Int32 { return 100; }

    // Invented characters, not the game's. The story's lieutenants work for them.
    public static func Boss(gang: String) -> String {
        if Equals(gang, "tyger") { return "Akemi Kurosu"; }                  // perfect manners, and every courtesy a threat; one boss of several (docs/STREETSLANG.md)
        if Equals(gang, "valentinos") { return "Don Evaristo Quiroga"; }     // family, saints and long memories
        if Equals(gang, "sixth") { return "Colonel Harlan Pruitt"; }         // talks like a parade ground
        if Equals(gang, "animals") { return "Ursula \"Anvil\" Krall"; }      // short words, gym talk
        if Equals(gang, "voodoo") { return "Anselme Dorvil"; }               // quiet, and always already knows
        if Equals(gang, "barghest") { return "Major Ilse Rademaker"; }       // a contract for everything
        if Equals(gang, "maelstrom") { return "Vesna \"Overclock\" Kade"; }   // chrome over meat, and no patience for either
        if Equals(gang, "mox") { return "Roxanne \"Mama Vex\" Duarte"; }   // looks after her own, and is tired of having to
        if Equals(gang, "scavengers") { return "Grigori \"Uncle Grisha\" Volkov"; }   // a butcher who keeps good books
        if Equals(gang, "wraiths") { return "Hollis \"Coyote\" Crane"; }   // a raider who finds all of it funny
        if Equals(gang, "aldecaldos") { return "Teodora \"Long Haul\" Marsh"; }   // the clan first, and a fair word for everyone else
        if Equals(gang, "scrappers") { return "Ferris \"Tinman\" Okoye"; }   // everything has a weight and a price
        return "";
    }

    // What a gang texts about a racket, V or a hostage, each in its boss's own words. The last is for a gang without a boss.
    public static func AtTheDoor(gang: String, racket: String) -> String {
        switch gang {
            case "tyger": return "Do look out the window of the " + racket + ". My people are admiring your door.";
            case "valentinos": return "Go to the window of the " + racket + ", amigo. La familia came to visit, and nobody brought flowers.";
            case "sixth": return "Be advised: the " + racket + " is surrounded. Look out the window and count rifles.";
            case "animals": return "Look outside the " + racket + ". Big meat at the door. Knock knock.";
            case "voodoo": return "Do not trust the cameras at the " + racket + ". I am showing you yesterday. We are at the door.";
            case "barghest": return "Notice of repossession: the " + racket + ". My unit is at the door to serve it.";
            case "maelstrom": return "Look at the " + racket + " through your cameras. Red optics at the door. Those are mine.";
            case "mox": return "Take a look out front of the " + racket + ", sweetheart. My girls brought bats, and they did not come to dance.";
            case "scavengers": return "Look outside the " + racket + ", friend. My boys brought the van. The big one, with the ice.";
            case "wraiths": return "Step outside the " + racket + " and listen. Hear those engines? That's us, circling.";
            case "aldecaldos": return "Look out the door of the " + racket + ". That dust is the clan, and we did not drive this far to talk.";
            case "scrappers": return "Have a look outside the " + racket + ". My crew brought cutters. We are here to take it apart.";
        }
        return "Look out the window of the " + racket + ". That's us at the door.";
    }

    public static func Dues(gang: String, racket: String, days: String) -> String {
        switch gang {
            case "tyger": return "The " + racket + " stands on my street, and the rent is overdue. Pay in eddies, or in " + days + " I send someone for the keys.";
            case "valentinos": return "The " + racket + " stands in our barrio, amigo, and the barrio tithes. Eddies in the plate, or in " + days + " my sons come for the keys.";
            case "sixth": return "The " + racket + " is in my area of operations. That carries a levy. Pay in eddies, or we take the position in " + days + ".";
            case "animals": return "The " + racket + ". Our turf. Pay eddies. You got " + days + ". Then we take it.";
            case "voodoo": return "The " + racket + " sits on our subnet, ranyon, and nothing there is free. Send eddies, or in " + days + " we take it. I have already seen which you choose.";
            case "barghest": return "The " + racket + " operates inside our jurisdiction. A fee applies. Pay in eddies, or the asset is seized in " + days + ".";
            case "maelstrom": return "The " + racket + " runs on our grid. The grid takes its cut. Eddies in " + days + ", or we strip the place for parts.";
            case "mox": return "The " + racket + " sits on a street we look after. Looking after costs. Eddies in " + days + ", or we look after it ourselves.";
            case "scavengers": return "The " + racket + " is on streets where we work. We take a share, like everybody. Eddies in " + days + ", or we take the place and whoever is inside.";
            case "wraiths": return "The " + racket + " sits on our road, and our road has a toll. Eddies in " + days + ", or we ride in and strip it to the frame.";
            case "aldecaldos": return "The " + racket + " stands on roads the clan keeps open. Everyone who uses them pays their share. Eddies in " + days + ", or the clan takes it over.";
            case "scrappers": return "The " + racket + " stands in our salvage yard, and everything in the yard has a price. Eddies in " + days + ", or we haul it off as scrap.";
        }
        return "The " + racket + " is on our turf. Pay your dues in eddies, or we come and take it in " + days + ".";
    }

    public static func Kept(gang: String, racket: String) -> String {
        switch gang {
            case "tyger": return "The " + racket + " is charming. We have decided to stay. Do visit, with eddies or with iron. I enjoy both.";
            case "valentinos": return "The " + racket + " looks good on us. Mi madre already picked new curtains. Bring eddies or bring iron, but bring something.";
            case "sixth": return "The " + racket + " is under new command. Good bones, sloppy perimeter. Buy it back or try to retake it. Your call, merc.";
            case "animals": return "We like the " + racket + ". Ours now. Want it back? Bring eddies. Or bring muscle. Muscle's more fun.";
            case "voodoo": return "The " + racket + " is ours now. I changed the door codes while you were reading this. Bring eddies or iron, ranyon. I will hear you coming.";
            case "barghest": return "The " + racket + " has been seized and is turning a profit under our management. Buy-back is available at market rate. Market rate is whatever I say.";
            case "maelstrom": return "The " + racket + " is wired into us now. Want it back? Bring eddies, or bring chrome. We collect both.";
            case "mox": return "The " + racket + " is ours now, and the people in it finally get paid on time. Buy it back or take it back. Knock first.";
            case "scavengers": return "The " + racket + " is ours now. Good freezers. Pay for it, or come and get it. We always have room on the table.";
            case "wraiths": return "The " + racket + " is ours now. Burns nice at night. Buy it back or come take it, road's open.";
            case "aldecaldos": return "The " + racket + " belongs to the clan now, and it feeds our kids. Buy it back fair, or come for it. We will be there.";
            case "scrappers": return "The " + racket + " is ours now. We have already weighed it. Buy it back by the kilo, or come and lift it yourself.";
        }
        return "We like what you did with the " + racket + ". We're keeping it. Come see us, if you've got the eddies or the iron.";
    }

    public static func Rumour(gang: String) -> String {
        switch gang {
            case "tyger": return "I am told you speak to guests nobody else can see, and that you fall like a cut flower. I am a patient woman, V. I am told you cannot afford to be.";
            case "valentinos": return "They say you talk to the dead, amigo, and fall down like a man with the saints in him. La familia can wait. We are good at funerals.";
            case "sixth": return "Intel says you talk to thin air and drop mid-stride like a conscript in the sun. We'll hold position, V. Time is on our side, not yours.";
            case "animals": return "Heard you talk to nobody. Heard you drop mid-rep, no warning. We wait. Weak meat goes down by itself.";
            case "voodoo": return "I hear two voices on your line, ranyon, and only one of them is yours. I see you fall where nothing has touched you. We can wait. Can you?";
            case "barghest": return "Our file says you converse with no one and lose consciousness without cause. That is a depreciating asset, V. We can afford to wait.";
            case "maelstrom": return "They say the meat is failing you, and something else talks through your mouth. Good. Meat always fails. We will watch what is left.";
            case "mox": return "Word is you talk to the air and drop without a hand on you. I have seen that look on dolls who were run too long. We can wait, sweetheart.";
            case "scavengers": return "I hear you speak to nobody, and fall down with no reason. Sick meat sells cheap, friend. But the chrome keeps. We wait.";
            case "wraiths": return "Heard you jaw at thin air and fall over with nobody near you. Out here we leave the lame ones for the sun. We'll wait, city rat.";
            case "aldecaldos": return "Folks say you talk to someone who isn't there, and go down with no hand on you. The clan doesn't kick a sick dog. We can wait you out.";
            case "scrappers": return "I hear you talk to nobody and fall over for no reason. Broken goods, then. We don't rush broken goods. They come to the yard on their own.";
        }
        return "Word is you talk to people who aren't there. Word is you drop like somebody cut your power. We can wait, V. Can you?";
    }

    public static func Ransom(gang: String, who: String, eddies: String, days: String) -> String {
        switch gang {
            case "tyger": return who + " is my guest. E$" + eddies + " in " + days + ", or I return them to you in several small, well-wrapped boxes.";
            case "valentinos": return who + " is eating at my table tonight. E$" + eddies + " in " + days + ", or it is their last supper. We will light a candle.";
            case "sixth": return "We're holding " + who + " as a prisoner of war. E$" + eddies + " in " + days + " buys a release. After that, we stop feeding prisoners.";
            case "animals": return "Got " + who + ". E$" + eddies + " in " + days + ". Or we use them for the heavy bag.";
            case "voodoo": return who + " is with us. E$" + eddies + " in " + days + ", or I wipe what is in their head and send you what is left.";
            case "barghest": return who + " is in our custody. Release fee: E$" + eddies + " within " + days + ". After that, the asset is liquidated for parts.";
            case "maelstrom": return "We have " + who + ". E$" + eddies + " in " + days + ". After that we start the upgrades, and we are not gentle surgeons.";
            case "mox": return who + " is sitting in my back room. E$" + eddies + " in " + days + ". After that I stop being a good hostess.";
            case "scavengers": return "We have " + who + ". E$" + eddies + " in " + days + ", and they go home whole. Later than that, they go home in boxes, and not all the boxes.";
            case "wraiths": return "Got " + who + " tied to a bumper. E$" + eddies + " in " + days + ", or we see how far they drag.";
            case "aldecaldos": return who + " is with the clan. E$" + eddies + " in " + days + " and they ride home. After that we leave them in the desert with one bottle of water.";
            case "scrappers": return "We pulled " + who + " out of the wreckage. E$" + eddies + " in " + days + ", finder's fee. After that we sell the chrome and bin the rest.";
        }
        return "We've got " + who + ". E$" + eddies + " in " + days + ", or we part them out: chrome to the scavs, meat to the landfill.";
    }

    // What a boss says, by what it is about (the numbers in CEBossFeature.LineFor).
    public static func Lines(gang: String) -> array<String> {
        if Equals(gang, "tyger") {
            return [
                "Forgive the mess. I asked my people to be thorough, and they brought katanas.",
                "Your racket is in better hands now. Do send flowers. Real ones, not synthetic.",
                "Your eddies arrived. How refreshing, a guest who understands giri.",
                "You came to the door yourself, iron in hand. I shall remember your face with great care.",
                "A small discourtesy. I have put it on your ledger, with the others.",
                "You gave me your word and then you spent it like loose eddies. I will not ask for it twice.",
                "You stood beside us while the street was betting on our funeral. That is giri. I do not forget it.",
                "You backed the losing guest at my table. They have left. Their bill has not, and it has your name on it.",
                "This quarrel is bad for biz. Shall we be civil for ten days? There is a small fee, for the tea.",
                "I have run out of polite words. Settle your ledger in eddies, or I will send people who take it in chrome.",
                "The {enemy} have forgotten whose streets these are. I would be grateful for your iron, and I am generous when grateful.",
                "So the house is yours. Keep the neon lit, and please do not touch the garden. Sayonara."
            ];
        }
        if Equals(gang, "valentinos") {
            return [
                "My boys broke some things, amigo. Things can be fixed. Remember that while it is still only things.",
                "That place belongs to la familia now. We lit a candle to Santa Muerte for you.",
                "Bueno. Eddies on the table, and we both sleep tonight.",
                "You flatlined my sons with your own hands. Their mothers know your name, cabrón.",
                "One more scar for la familia. We count them every Sunday.",
                "We shook hands, pendejo. My abuelo buried men for less, and he was the gentle one.",
                "You stood with us like blood, hermano. My table has a chair for you.",
                "You carried iron for the people who shot at my familia. The saints forgive. I am not a saint.",
                "Too many funerals, amigo. Ten days of peace, some eddies for the widows, and nobody touches what is yours.",
                "Every candle in my church has your name on it. Put eddies in the plate, or I come to collect the rest.",
                "The {enemy} came for la familia. Stand with us, hermano, and you will never eat alone in Heywood.",
                "You took my house, not my name. Bury us properly, with music. It is all I ask."
            ];
        }
        if Equals(gang, "sixth") {
            return [
                "Be advised: your joint has been inspected. It failed. So did the gonks guarding it.",
                "Position taken and held. Your people can collect their boots. The iron stays here.",
                "Eddies received and logged. That's how a decent street runs.",
                "You led from the front. Noted. Next time I send vets who can shoot.",
                "Minor losses on our side. The after-action report has your name in it, punk. Twice.",
                "We had terms. You broke them. In my outfit there's a wall for that.",
                "You held the line with us, merc. That buys you a salute, and I don't hand those out.",
                "You ran iron to the other side of my war. I keep a list. Congratulations on your promotion.",
                "Proposal: ten-day ceasefire. You cover our ammo, my people stand down. Answer yes or no.",
                "Final notice. Pay up in eddies, or every rifle I've got gets your address.",
                "We're in the field against the {enemy}. I need shooters, not spectators. You in or not?",
                "Command post lost. Colors struck. You fought a clean war, merc. Dismissed."
            ];
        }
        if Equals(gang, "animals") {
            return [
                "Smashed your place. Good warm-up. Didn't even need the juice.",
                "Yours was weak meat. Ours now. That's how it works.",
                "You paid. Smart. Weak, but smart, little gonk.",
                "You hit hard. Good meat, good chrome. Still gonna fold you.",
                "That stung. Stings make you bigger. So does juice.",
                "You said truce. Then you swung. Okay, gonk. No more talking.",
                "You lifted with us. Heavy stuff. Preem form. Respect.",
                "You spotted for the other side. We flatlined them anyway. You're next set.",
                "Everybody's sore. Rest ten days. You buy the juice, we stay home.",
                "I see your face on the bag. Every night. Pay up, or I quit hitting the bag.",
                "Big fight. Us and the {enemy}. Wanna run with the big meat, yeah?",
                "Huh. Didn't think any gonk could. Go on, then. You're the big one now."
            ];
        }
        if Equals(gang, "voodoo") {
            return [
                "Your cameras went dark a minute before we came. Check your ICE, ranyon. What is left of it.",
                "Our daemons were inside that place long before we walked in. Now you see them too.",
                "The eddies cleared. I knew the amount before you did.",
                "I watched you do it, through eleven different eyes. You favor your left, ranyon.",
                "A small loss. I had already moved the data that mattered.",
                "I heard you decide to break it. I was hoping the signal lied.",
                "You were a clean signal in a great deal of noise. We will keep your line open, zanmi.",
                "I read every message you sent them. We zeroed them. Now I am reading the rest.",
                "Your people are tired, I hear them say so. Ten quiet days, for some eddies. I will know your answer first.",
                "I have your voice, your routes and your door codes. Buy them back, or I drop them all on the open Net.",
                "The {enemy} are scratching at our ICE. Help us burn them out, and I will stop listening to your calls.",
                "You found the one room I could not see. Byen jwe, ranyon. I am going off the grid now."
            ];
        }
        if Equals(gang, "maelstrom") {
            return [
                "We opened your place up to see how it works. It does not work now.",
                "That racket is ours. We bolted it to the rest. It hums better already.",
                "Eddies received. Sensible. Meat that pays keeps its shape.",
                "You came yourself and broke my borgs. Fine chrome you carry. I want to see it from the inside.",
                "A few units lost. They were mostly meat anyway.",
                "You agreed, then you glitched. We do not patch a faulty part. We pull it.",
                "You fought on our side and did not flinch. Rare, for meat. Your signal is marked friendly.",
                "You armed the ones who came at us. We scrapped them. You are next in the queue.",
                "Too much noise, too few parts. Ten days of quiet. You pay for the coolant.",
                "Every optic I own has your face burned in. Pay in eddies, or we take it out of you in chrome.",
                "The {enemy} are on our grid. Plug in beside us, and you get a share of what we strip.",
                "All my units are dark. So this is the off switch. You found it, meat. Keep the noise down."
            ];
        }
        if Equals(gang, "mox") {
            return [
                "Sorry about the furniture, sweetheart. My girls get carried away when somebody forgets to pay.",
                "That place is under Mox protection now. Funny how fast the staff stopped flinching.",
                "Eddies came through. See? Nobody got hurt, and everybody keeps their teeth.",
                "You walked in and put my people on the floor yourself. I patch up everyone you break. I keep count, too.",
                "We took a knock. We have taken worse from better-dressed gonks.",
                "You gave your word and broke it. I hear that from clients every night. You know what we do with those clients.",
                "You stood up for us when nobody was paying you to. That makes you family, and family drinks free.",
                "You paid the ones who came for my people. They are gone. Your tab is still open.",
                "Everybody is tired and bleeding. Ten days, no trouble, a few eddies for the doc. Deal?",
                "I have run out of warnings, sweetheart. Pay what you owe, or every bat in Kabuki learns your name.",
                "The {enemy} are leaning on my people. Stand with us, and the Mox will not forget it.",
                "So that is it. You beat the ones nobody else bothered to protect. Be kinder to them than we had to be."
            ];
        }
        if Equals(gang, "scavengers") {
            return [
                "We visited your place. Nothing personal, friend. We took what was loose and broke what was not.",
                "That racket is ours. We measured it first. It will part out nicely.",
                "The eddies came. Good. Paying customers we do not cut.",
                "You killed my boys with your own hands. Good hands. I have a buyer for hands like that.",
                "We lost a few. There are always more. That is the good thing about our business.",
                "We had a deal, friend. You broke it. Now I do not need to be polite about your kidneys.",
                "You helped us when the others spat. Uncle Grisha remembers. For you, family prices.",
                "You bought guns for people who hunt us. They are on ice now. You I am saving.",
                "Too much blood on the floor, and none of it for sale. Ten days of quiet. You pay for the ice.",
                "I have your price written down, friend, part by part. Pay me in eddies, or I collect it the long way.",
                "The {enemy} are cutting into our trade. Help us cut back, and you get a share of what is left of them.",
                "No boys left, no vans, no ice. You are thorough, friend. I would have hired you."
            ];
        }
        if Equals(gang, "wraiths") {
            return [
                "Rode through your place last night. Took the good stuff, torched the rest. Fine evening.",
                "That racket's ours now. Finders keepers. That's the whole law out here.",
                "Toll's paid. Drive on, city rat. This time.",
                "You came out yourself and dropped my riders. Not bad for somebody who sleeps under a roof.",
                "Lost a couple wheels. We've got more wheels.",
                "We shook on it and you spat in my hand. Out here a liar gets left where the road ends.",
                "You rode with us when the odds were ugly. You've got a seat at our fire, and that's not nothing.",
                "You fuelled up the ones hunting us. They're buzzard feed. Guess who's on the menu next.",
                "Too many wrecks, not enough loot. Ten days, nobody shoots. You cover the fuel.",
                "I've got your name scratched on every hood we own. Pay the toll, or we run you down in the dirt.",
                "The {enemy} are on our road. Ride with us and you get a cut of the wreckage.",
                "No riders, no wheels, no fire. Road's yours, city rat. It eats everybody in the end."
            ];
        }
        if Equals(gang, "aldecaldos") {
            return [
                "The clan paid your place a visit. We took what we were owed and broke what stood in the way.",
                "That racket is the clan's now. It will put food in the camp. Don't take it personal.",
                "Your eddies came. The clan says thanks, and we mean it.",
                "You put my people down with your own hands. I'll be the one telling their families. They'll want your name.",
                "We took a loss. The family closes up and rolls on. It always has.",
                "You gave the clan your word and broke it. We don't do business twice with that kind.",
                "You stood with the family when it cost you. Out here that makes you one of ours.",
                "You put iron in the hands of people shooting at my family. They're gone. We haven't forgotten who paid.",
                "Both sides are burying people. Ten days of peace, and you cover our fuel and meds. What do you say?",
                "The whole clan knows your name now, and none of them say it kindly. Pay what you owe, or the family comes to collect.",
                "The {enemy} are hitting our convoys. Ride with the family on this, and the clan will owe you.",
                "The camp is empty and the rigs are cold. You broke a family, outsider. Live with it."
            ];
        }
        if Equals(gang, "scrappers") {
            return [
                "We went through your place. Most of it was junk. We took the copper and left you the walls.",
                "That racket is in our yard now. Good steel in it. We will get a fair price.",
                "Eddies counted. All there. Pleasure doing salvage with you.",
                "You dropped my crew yourself. Shame. Good workers are hard to find in the ruins.",
                "Some losses. We will strip their gear and carry on. Nothing goes to waste here.",
                "We had a deal and you scrapped it. Fine. I know what to do with scrap.",
                "You pulled us out when we were buried. I owe you, and a scrapper always pays by weight.",
                "You sold iron to the ones who raided us. They are parts now. I am still pricing you.",
                "This fight is costing more than it brings in. Ten days, nobody touches anybody. You pay the haulage.",
                "I have an offer on everything you own, and on you. Pay up, or I start accepting it.",
                "The {enemy} are picking over our yard. Help us run them off, and you get first pick of what they leave.",
                "Yard is empty. Crew is gone. You took us apart clean. I could not have done it better."
            ];
        }
        return [
            "Damage was inflicted on your premises under standing orders. Dogtown does not do refunds.",
            "The asset has changed ownership. Dispute it in person. Bring iron, and a will.",
            "Eddies received. Your account is in good standing, for now.",
            "You zeroed my unit personally. Your file has been moved to a shorter list.",
            "Losses are inside the margin. The margin is getting thinner, merc, and so is my patience.",
            "You were under contract. Breach has one penalty clause: flatline. I wrote it.",
            "Your support was effective. I have logged it as a favor owed. Unlike the corpos, I pay those.",
            "You bankrolled the other party. We flatlined them, and the costs are being passed on to you.",
            "Terms: ten days without hostilities, one payment in eddies, no extension. Sign or decline.",
            "Your balance with us is past due. Settle it in eddies, or we repo it in chrome.",
            "Operations have begun against the {enemy}. I am hiring mercs. You know the terms.",
            "All contracts are void. That includes mine. You were an expensive merc to fight."
        ];
    }
}

// Codes for what V did last (bosslast_<gang>), kept in saves, so never renumber:
//  1 beat them in person   2 guards beat them    3 struck them        4 hit a stash
//  5 took a racket back    6 backed their enemy  7 refused a truce    8 broke a truce
//  9 paid tribute         10 paid a demand      11 made a truce      12 backed them and won
// 13 paid blood money     14 refused to         15 bought a racket back
// 16 backed the losers against them   17 betrayed an alliance (Standing.reds)
// Taunts also use 20 (they trashed a racket) and 21 (they took one).
public class CEBossFeature extends CEFeature {
    private let m_testing: Bool;

    public static func Taunt() -> Int32 { return 300; }
    public static func Truce() -> Int32 { return 301; }
    public static func Vendetta() -> Int32 { return 302; }
    public static func War() -> Int32 { return 303; }
    public static func Farewell() -> Int32 { return 304; }

    public func Owner() -> Int32 { return 3; }

    public func FactKeys(sys: ref<CrimeEmpireSystem>) -> array<String> {
        let keys: array<String>;
        let gangs = sys.GetGangs();
        for g in gangs {
            // The day facts hold day + 1. bossdue: pressure to add on the next day.
            for prefix in ["grudge_", "bosslast_", "bossday_", "truce_", "bosstaunt_", "bossoffer_", "bossvend_", "bossdue_", "bossgone_"] {
                ArrayPush(keys, prefix + g.id);
            }
        }
        return keys;
    }

    // The rest of the self-test checks the plain rules, so the bosses sit it out.
    private func IsOn(sys: ref<CrimeEmpireSystem>) -> Bool {
        return sys.GetSettings().rivalBosses && (this.m_testing || !sys.IsQuiet());
    }

    private func IsAlive(sys: ref<CrimeEmpireSystem>, gang: String) -> Bool { return IsDefined(sys.FindGang(gang)) && !sys.IsBroken(gang); }

    private func GangAt(sys: ref<CrimeEmpireSystem>, index: Int32) -> String {
        let gangs = sys.GetGangs();
        return index >= 0 && index < ArraySize(gangs) ? gangs[index].id : "";
    }

    private func GangOf(sys: ref<CrimeEmpireSystem>, racket: String) -> String {
        let b = sys.FindBusiness(racket);
        return IsDefined(b) ? b.gang : "";
    }

    public func GetGrudge(sys: ref<CrimeEmpireSystem>, gang: String) -> Int32 { return sys.GetFact("grudge_" + gang); }

    // The last day of a truce still counts.
    public func InTruce(sys: ref<CrimeEmpireSystem>, gang: String) -> Bool { return sys.GetFact("truce_" + gang) > sys.GetDay(); }

    // ---- the grudge ----------------------------------------------------------

    // code: what V did, or 0 when it is nothing to remember.
    private func Move(sys: ref<CrimeEmpireSystem>, gang: String, delta: Int32, code: Int32) -> Void {
        if !this.IsAlive(sys, gang) { return; }
        sys.SetFact("grudge_" + gang, Clamp(this.GetGrudge(sys, gang) + delta, 0, CEBossConfig.GrudgeMax()));
        if code > 0 {
            sys.SetFact("bosslast_" + gang, code);
            sys.SetFact("bossday_" + gang, sys.GetDay() + 1);
        }
    }

    // Pressure is never touched here: this can be the middle of the day loop.
    public func Heard(sys: ref<CrimeEmpireSystem>, event: String, id: String, amount: Int32) -> Void {
        if !this.IsOn(sys) { return; }
        if Equals(event, "defended") {
            this.Did(sys, this.GangOf(sys, id), amount == 1 ? CEBossConfig.BeatenInPerson() : CEBossConfig.BeatenByGuards(), amount == 1 ? 1 : 2);
        } else if Equals(event, "retaken") {
            this.Did(sys, this.GangOf(sys, id), CEBossConfig.Retaken(), 5);
        } else if Equals(event, "bought_back") {
            this.Did(sys, this.GangOf(sys, id), 0, 15);
        } else if Equals(event, "demand_paid") {
            this.Did(sys, this.GangOf(sys, id), -CEBossConfig.DemandPaid(), 10);
        } else if Equals(event, "tribute") {
            this.Did(sys, id, -CEBossConfig.TributePaid(), 9);
        } else if Equals(event, "strike") {
            // Even one that failed breaks a truce.
            if amount == 1 { this.Move(sys, id, CEBossConfig.Struck(), 3); }
            if !this.BreakTruce(sys, id) && amount == 1 { this.TauntAbout(sys, id, 3); }
        } else if Equals(event, "stash_hit") {
            this.Move(sys, id, amount == 1 ? CEBossConfig.StashByV() : CEBossConfig.StashByCrew(), 4);
            if !this.BreakTruce(sys, id) { this.TauntAbout(sys, id, 4); }
        } else if Equals(event, "truce") {
            this.Move(sys, id, amount == 1 ? -CEBossConfig.TruceMade() : CEBossConfig.RefusedTruce(), amount == 1 ? 11 : 7);
        } else if Equals(event, "trashed") {
            this.TauntAbout(sys, this.GangOf(sys, id), 20);
        } else if Equals(event, "lost") {
            this.TauntAbout(sys, this.GangOf(sys, id), 21);
        } else if Equals(event, "war_start") {
            this.AskForHelp(sys, id, this.GangAt(sys, amount));
            this.AskForHelp(sys, this.GangAt(sys, amount), id);
        } else if Equals(event, "war_backed") {
            if !sys.IsAtWar(id) { return; }
            let enemy = sys.BackedAgainst(id, amount);
            this.Move(sys, enemy, CEBossConfig.BackedEnemy(), 6);
            this.BreakTruce(sys, enemy);
        } else if Equals(event, "war_end") && amount != 0 {
            this.Move(sys, id, amount > 0 ? -CEBossConfig.WonWithV() : CEBossConfig.WonAgainstV(), amount > 0 ? 12 : 16);
            this.Say(sys, id, amount > 0 ? 12 : 16);
        } else if Equals(event, "broken") {
            this.SayGoodbye(sys, id);
        }
    }

    private func Did(sys: ref<CrimeEmpireSystem>, gang: String, delta: Int32, code: Int32) -> Void {
        this.Move(sys, gang, delta, code);
        this.TauntAbout(sys, gang, code);
    }

    // True when there was one to break. The boss always says so.
    private func BreakTruce(sys: ref<CrimeEmpireSystem>, gang: String) -> Bool {
        if !this.IsAlive(sys, gang) || !this.InTruce(sys, gang) { return false; }
        sys.SetFact("truce_" + gang, 0);
        this.Move(sys, gang, CEBossConfig.BrokeTruce(), 8);
        sys.Emit("truce_broken", gang, 0);
        this.Say(sys, gang, 8);
        return true;
    }

    // V turned on them while they were allies.
    public func Betrayed(sys: ref<CrimeEmpireSystem>, gang: String) -> Void { this.Move(sys, gang, CEBossConfig.BetrayedAlliance(), 17); }

    private func AskForHelp(sys: ref<CrimeEmpireSystem>, gang: String, enemy: String) -> Void {
        if this.IsAlive(sys, gang) && this.GetGrudge(sys, gang) < CEBossConfig.FuriousGrudge() {
            CEPhone.Send(sys, CEBossFeature.War(), sys.GangIndex(gang), sys.GangIndex(enemy));
        }
    }

    // The gang is finished: one last message, and everything about it is forgotten.
    private func SayGoodbye(sys: ref<CrimeEmpireSystem>, gang: String) -> Void {
        if !sys.IsBroken(gang) || sys.GetFact("bossgone_" + gang) > 0 { return; }
        let index = sys.GangIndex(gang);
        for prefix in ["grudge_", "bosslast_", "bossday_", "truce_", "bosstaunt_", "bossoffer_", "bossvend_", "bossdue_"] { sys.SetFact(prefix + gang, 0); }
        for kind in [300, 301, 302, 303] { CEPhone.Forget(sys, kind, index); }
        sys.SetFact("bossgone_" + gang, 1);
        CEPhone.Send(sys, CEBossFeature.Farewell(), index, 0);
    }

    // ---- taunts --------------------------------------------------------------

    private func TauntAbout(sys: ref<CrimeEmpireSystem>, gang: String, code: Int32) -> Void {
        let last = sys.GetFact("bosstaunt_" + gang);
        if last == 0 || sys.GetDay() + 1 - last >= CEBossConfig.TauntGap() { this.Say(sys, gang, code); }
    }

    // Replaces what that boss said before, so the inbox holds one of these per gang.
    private func Say(sys: ref<CrimeEmpireSystem>, gang: String, code: Int32) -> Int32 {
        if !this.IsAlive(sys, gang) { return -1; }
        let index = sys.GangIndex(gang);
        CEPhone.Forget(sys, CEBossFeature.Taunt(), index);
        sys.SetFact("bosstaunt_" + gang, sys.GetDay() + 1);
        return CEPhone.Send(sys, CEBossFeature.Taunt(), index, code);
    }

    // Which of the boss's lines goes with a code.
    private func LineFor(code: Int32) -> Int32 {
        switch code {
            case 1: return 3;
            case 8: return 5;
            case 9: return 2;
            case 10: return 2;
            case 11: return 2;
            case 12: return 6;
            case 13: return 2;
            case 15: return 2;
            case 16: return 7;
            case 20: return 0;
            case 21: return 1;
        }
        return 4;
    }

    private func Line(gang: String, n: Int32) -> String {
        let lines = CEBossConfig.Lines(gang);
        return lines[n];
    }

    // ---- the day -------------------------------------------------------------

    public func RunDay(sys: ref<CrimeEmpireSystem>, day: Int32) -> Void {
        if !this.IsOn(sys) { return; }
        let gangs = sys.GetGangs();
        for g in gangs {
            if !sys.IsBroken(g.id) {
                let due = sys.GetFact("bossdue_" + g.id);
                if due > 0 {
                    sys.SetPressure(g.id, sys.GetPressure(g.id) + due);
                    sys.SetFact("bossdue_" + g.id, 0);
                }
                let grudge = this.GetGrudge(sys, g.id);
                if grudge < CEBossConfig.VendettaReset() {
                    sys.SetFact("bossvend_" + g.id, 0);
                } else if grudge >= CEBossConfig.FuriousGrudge() && sys.GetFact("bossvend_" + g.id) == 0 && !this.InTruce(sys, g.id) {
                    sys.SetFact("bossvend_" + g.id, 1);
                    CEPhone.Send(sys, CEBossFeature.Vendetta(), sys.GangIndex(g.id), sys.PriceOn(g.id, CEBossConfig.BloodMoney() + CEBossConfig.BloodMoneyPerGrudge() * grudge));
                }
                if this.WantsTruce(sys, g.id, day) && sys.Happens(CEBossConfig.TruceChance()) { this.OfferTruce(sys, g.id); }
                this.Move(sys, g.id, -CEBossConfig.DailyFall(), 0);
            }
        }
    }

    private func WantsTruce(sys: ref<CrimeEmpireSystem>, gang: String, day: Int32) -> Bool {
        let last = sys.GetFact("bossoffer_" + gang);
        let pressure = sys.GetPressure(gang);
        return this.GetGrudge(sys, gang) < CEBossConfig.TruceMaxGrudge()
            && pressure >= CEBossConfig.TruceMinPressure() && pressure <= CEBossConfig.TruceMaxPressure()
            && (last == 0 || day + 1 - last >= CEBossConfig.TruceGap())
            && this.CanOffer(sys, gang);
    }

    // No truce while they are attacking, at war, already keeping one, or allies.
    private func CanOffer(sys: ref<CrimeEmpireSystem>, gang: String) -> Bool {
        return !sys.GangIsAttacking(gang) && !sys.IsAtWar(gang) && !this.InTruce(sys, gang) && !CEStanding.IsAlly(sys, gang);
    }

    // The price is set when the offer is made.
    private func OfferTruce(sys: ref<CrimeEmpireSystem>, gang: String) -> Int32 {
        CEPhone.Forget(sys, CEBossFeature.Truce(), sys.GangIndex(gang));
        let cost = sys.PriceOn(gang, CEBossConfig.TruceCost() + CEBossConfig.TrucePerPressure() * sys.GetPressure(gang));
        let slot = CEPhone.Send(sys, CEBossFeature.Truce(), sys.GangIndex(gang), cost);
        if slot >= 0 { sys.SetFact("bossoffer_" + gang, sys.GetDay() + 1); }
        return slot;
    }

    // ---- what a grudge does --------------------------------------------------

    public func Modify(sys: ref<CrimeEmpireSystem>, what: String, id: String, value: Int32) -> Int32 {
        if !this.IsOn(sys) { return value; }
        let byRacket = Equals(what, "attackers") || Equals(what, "threshold");
        if !byRacket && !Equals(what, "demand_cost") && !Equals(what, "attack") && !Equals(what, "pressure_gain") && !Equals(what, "hit_chance") { return value; }
        let gang = byRacket ? this.GangOf(sys, id) : id;
        if !this.IsAlive(sys, gang) { return value; }
        let grudge = this.GetGrudge(sys, gang);
        if Equals(what, "demand_cost") { return value + value * (grudge / CEBossConfig.DemandCostDivisor()) / 100; }
        if Equals(what, "attack") { return value + grudge / CEBossConfig.AttackDivisor(); }
        if Equals(what, "attackers") {
            let extra = grudge >= CEBossConfig.FuriousGrudge() ? 2 : (grudge >= CEBossConfig.AngryGrudge() ? 1 : 0);
            return Max(value, Min(value + extra, CEBossConfig.MaxAttackers()));
        }
        let truce = this.InTruce(sys, gang);
        if Equals(what, "threshold") { return truce ? CEBossConfig.TruceThreshold() : value - grudge / CEBossConfig.ThresholdDivisor(); }
        return truce ? 0 : value;   // pressure_gain and hit_chance
    }

    // ---- the phone -----------------------------------------------------------

    public func SenderName(sys: ref<CrimeEmpireSystem>, sender: String) -> String {
        if !StrBeginsWith(sender, "gang:") || !this.IsOn(sys) { return ""; }
        let gang = StrAfterFirst(sender, ":");
        return this.IsAlive(sys, gang) ? this.Signature(sys, gang) : "";
    }

    private func Signature(sys: ref<CrimeEmpireSystem>, gang: String) -> String { return CEBossConfig.Boss(gang) + ", " + sys.FindGang(gang).name; }

    public func Write(sys: ref<CrimeEmpireSystem>, m: ref<CEMessage>) -> Bool {
        let gang = this.GangAt(sys, m.a);
        if StrLen(gang) == 0 || !this.IsOn(sys) { return false; }
        if m.kind == CEBossFeature.Farewell() {
            if !sys.IsBroken(gang) { return false; }
            m.sender = this.Signature(sys, gang);   // by name: nobody answers for the gang any more
            m.text = this.Line(gang, 11);
            return true;
        }
        if sys.IsBroken(gang) { return false; }
        m.sender = "gang:" + gang;
        if m.kind == CEBossFeature.Taunt() {
            m.text = this.Line(gang, this.LineFor(m.b));
            return true;
        }
        if m.kind == CEBossFeature.Truce() {
            if m.answered == 0 && !this.CanOffer(sys, gang) { return false; }
            m.text = this.Line(gang, 8);
            m.days = CEBossConfig.TruceWait();
            m.Reply("Agreed", m.b);
            m.Reply("No", 0);
            // Trouble.reds does not ask about a truce. With the setting at 0 there is none to warn of.
            m.hint = "Agreed: for " + CEFormat.Days(CEBossConfig.TruceDays()) + " they make no demands and don't come to trash or take a racket, unless you hit them or back their enemy in a war." + (sys.GetSettings().troublePercent > 0 ? " A drive-by, sabotage, a kidnapping or a raid on the takings can still come." : "") + " No, or no answer: they hold it against you.";
            return true;
        }
        if m.kind == CEBossFeature.Vendetta() {
            if m.answered == 0 && this.GetGrudge(sys, gang) < CEBossConfig.VendettaReset() { return false; }
            m.text = this.Line(gang, 9);
            m.days = CEBossConfig.VendettaWait();
            m.Reply("Blood money", m.b);
            m.Reply("Come and get me", 0);
            m.hint = "Blood money: their grudge drops by " + IntToString(CEBossConfig.BloodMoneyPaid()) + ". Come and get me, or no answer: their pressure goes up by " + IntToString(CEBossConfig.VendettaPressure()) + ", so an attack is closer.";
            return true;
        }
        if m.kind == CEBossFeature.War() {
            let enemy = sys.FindGang(this.GangAt(sys, m.b));
            if !IsDefined(enemy) { return false; }
            if m.answered == 0 && (sys.WarBetween(gang, enemy.id) < 0 || sys.GetWarSide(sys.WarBetween(gang, enemy.id)) != 0) { return false; }
            m.text = StrReplace(this.Line(gang, 10), "{enemy}", enemy.name);
            m.days = CETerritory.WarDays();
            m.Reply("I'm chippin' in (E$" + CEFormat.Eddies(sys.GetWarBackCost()) + ")", 0);   // BackGang takes it
            m.Reply("Stay out of it", 0);
            if m.answered == 0 { m.hint = "Chip in: you are on their side, the " + enemy.name + " turn on you, and the war's fights go on your map. Stay out: nothing changes."; }
            return true;
        }
        return false;
    }

    public func Answered(sys: ref<CrimeEmpireSystem>, m: ref<CEMessage>, choice: Int32) -> String {
        let gang = this.GangAt(sys, m.a);
        if m.kind == CEBossFeature.War() { return choice == 0 ? sys.BackGangAgainst(gang, this.GangAt(sys, m.b)) : ""; }
        if m.kind == CEBossFeature.Truce() {
            if choice == 1 {
                this.Move(sys, gang, CEBossConfig.RefusedTruce(), 7);
                sys.Emit("boss_truce", gang, 0);
                return "";
            }
            if this.IsCrewComing(sys, gang) { return "Your crew is already on the way to hit them"; }
            sys.SetFact("truce_" + gang, sys.GetDay() + CEBossConfig.TruceDays() + 1);
            sys.SetPressure(gang, Min(sys.GetPressure(gang), CEBossConfig.TrucePressure()));
            this.Move(sys, gang, -CEBossConfig.TruceMade(), 11);
            sys.Emit("boss_truce", gang, 1);
        } else if m.kind == CEBossFeature.Vendetta() {
            if choice == 0 {
                this.Move(sys, gang, -CEBossConfig.BloodMoneyPaid(), 13);
                sys.Emit("blood_money", gang, m.b);
            } else {
                this.Move(sys, gang, 0, 14);
                sys.SetPressure(gang, sys.GetPressure(gang) + CEBossConfig.VendettaPressure());
            }
        }
        return "";
    }

    // This can be the middle of the day loop, so the pressure waits for RunDay.
    public func Ignored(sys: ref<CrimeEmpireSystem>, m: ref<CEMessage>) -> Void {
        let gang = this.GangAt(sys, m.a);
        if !this.IsOn(sys) || !this.IsAlive(sys, gang) { return; }
        if m.kind == CEBossFeature.Truce() {
            this.Move(sys, gang, CEBossConfig.RefusedTruce(), 7);
            sys.Emit("boss_truce", gang, 0);
        } else if m.kind == CEBossFeature.Vendetta() {
            this.Move(sys, gang, 0, 14);
            sys.AddFact("bossdue_" + gang, CEBossConfig.VendettaPressure());
        }
    }

    // A strike or a stash job against them is under way and would break the truce.
    public func IsCrewComing(sys: ref<CrimeEmpireSystem>, gang: String) -> Bool {
        let crew = sys.GetCrew();
        for c in crew {
            if sys.GetFact("strike_" + c.id) == sys.GangIndex(gang) + 1 { return true; }
            let code = sys.GetFact("crewjob_" + c.id) - 1;
            if code >= 0 {
                let job = sys.MakeJob(code / 10, code % 10);
                if Equals(job.gang, gang) { return true; }
            }
        }
        return false;
    }

    // ---- pages ---------------------------------------------------------------

    private func Mood(grudge: Int32) -> String {
        if grudge >= CEBossConfig.FuriousGrudge() { return "Out for blood"; }
        if grudge >= CEBossConfig.AngryGrudge() { return "Angry"; }
        if grudge >= CEBossConfig.TruceMaxGrudge() { return "Sore"; }
        return grudge > 0 ? "Wary" : "No grudge";
    }

    private func Memory(code: Int32) -> String {
        switch code {
            case 1: return "you beat their attack in person";
            case 2: return "your guards beat them";
            case 3: return "your crew struck them";
            case 4: return "their stash was hit";
            case 5: return "you took a racket back";
            case 6: return "you backed their enemy";
            case 7: return "you turned down a truce";
            case 8: return "you broke a truce";
            case 9: return "you paid tribute";
            case 10: return "you paid what they demanded";
            case 11: return "you made a truce";
            case 12: return "you stood with them and they won";
            case 13: return "you paid blood money";
            case 14: return "you dared them to come";
            case 15: return "you bought a racket back";
            case 16: return "you backed the losing side against them";
            case 17: return "you betrayed your alliance";
        }
        return "";
    }

    public func Rows(sys: ref<CrimeEmpireSystem>, page: String) -> array<ref<CERow>> {
        let rows: array<ref<CERow>>;
        // Not IsOn(): the self-test reads the pages too.
        if !sys.GetSettings().rivalBosses { return rows; }
        if Equals(page, "turf") {
            let gangs = sys.GetGangs();
            for g in gangs {
                if !sys.IsBroken(g.id) { ArrayPush(rows, this.MakeRow(sys, g.id)); }
            }
        } else if Equals(page, "testing") {
            let gang = this.Angriest(sys);
            if StrLen(gang) > 0 {
                ArrayPush(rows, CERow.Make(this.Signature(sys, gang) + ": grudge " + IntToString(this.GetGrudge(sys, gang)), "", 0)
                    .Button("Grudge +30", "grudge:" + gang, true)
                    .Button("Send a truce offer", "truce:" + gang, this.CanOffer(sys, gang))
                    .Button("Send a taunt", "taunt:" + gang, true));
            }
        }
        return rows;
    }

    private func MakeRow(sys: ref<CrimeEmpireSystem>, gang: String) -> ref<CERow> {
        let grudge = this.GetGrudge(sys, gang);
        let note = this.Mood(grudge) + " (" + IntToString(grudge) + " of " + IntToString(CEBossConfig.GrudgeMax()) + ").";
        let last = this.Memory(sys.GetFact("bosslast_" + gang));
        if StrLen(last) > 0 { note += " Remembers day " + IntToString(sys.GetFact("bossday_" + gang) - 1) + ": " + last + "."; }
        let truce = this.InTruce(sys, gang);
        if truce {
            let left = sys.GetFact("truce_" + gang) - 1 - sys.GetDay();
            note += left > 0 ? " Truce: " + CEFormat.Days(left) + " left." : " Truce: ends today.";
        }
        let tone = grudge >= CEBossConfig.FuriousGrudge() ? 3 : (grudge >= CEBossConfig.AngryGrudge() ? 2 : (truce ? 1 : 0));
        let row = CERow.Make(this.Signature(sys, gang), note, tone);
        CEAlliance.AddTo(sys, gang, row);
        return row;
    }

    // The biggest grudge, and between equals the most pressure.
    private func Angriest(sys: ref<CrimeEmpireSystem>) -> String {
        let best = "";
        let most = -1;
        let gangs = sys.GetGangs();
        for g in gangs {
            let anger = this.GetGrudge(sys, g.id) * 1000 + sys.GetPressure(g.id);
            if !sys.IsBroken(g.id) && anger > most {
                best = g.id;
                most = anger;
            }
        }
        return best;
    }

    public func Command(sys: ref<CrimeEmpireSystem>, command: String) -> String {
        let act = StrBeforeFirst(command, ":");
        let gang = StrAfterFirst(command, ":");
        if !this.IsOn(sys) { return "Rival bosses are turned off"; }
        if !this.IsAlive(sys, gang) { return "Nobody speaks for that gang"; }
        // The alliance's buttons sit on this feature's rows.
        if Equals(act, "propose") || Equals(act, "unally") {
            let standing = sys.FindFeature(6);
            return standing.Command(sys, command);
        }
        if Equals(act, "grudge") {
            this.Move(sys, gang, 30, 0);
            return "";
        }
        if Equals(act, "truce") { return this.OfferTruce(sys, gang) >= 0 ? "" : "Not while they are attacking, at war or keeping a truce"; }
        if Equals(act, "taunt") {
            let last = sys.GetFact("bosslast_" + gang);
            return this.Say(sys, gang, last > 0 ? last : 20) >= 0 ? "" : "It would not send";
        }
        return "Unknown command";
    }

    // ---- self-test -----------------------------------------------------------

    public func Tests() -> array<ref<CETest>> {
        return [
            CETest.Of("bosses.grudge.rules", ""),
            CETest.Of("bosses.numbers.rules", "takeover"),
            CETest.Of("bosses.taunts.rules", "phone"),
            CETest.Of("bosses.truce.rules", "phone"),
            CETest.Of("bosses.vendetta.rules", "phone"),
            CETest.Of("bosses.war.rules", "phone"),
            CETest.Of("bosses.end.rules", "phone"),
            CETest.Of("bosses.cast.rules", ""),
            CETest.Of("bosses.blank.rules", "")
        ];
    }

    public func SelfTest(sys: ref<CrimeEmpireSystem>, name: String) -> Void {
        let s = sys.GetSettings();
        let bosses = s.rivalBosses;
        let takeovers = s.takeoversEnabled;
        let hits = s.gangHitsEnabled;
        let wars = s.gangWars;
        s.rivalBosses = true;
        this.m_testing = true;
        if Equals(name, "bosses.grudge.rules") { this.TestGrudge(sys); }
        else if Equals(name, "bosses.numbers.rules") { this.TestNumbers(sys); }
        else if Equals(name, "bosses.cast.rules") { this.TestCast(sys); }
        else if Equals(name, "bosses.taunts.rules") { this.TestTaunts(sys); }
        else if Equals(name, "bosses.truce.rules") { this.TestTruce(sys); }
        else if Equals(name, "bosses.vendetta.rules") { this.TestVendetta(sys); }
        else if Equals(name, "bosses.war.rules") { this.TestWar(sys); }
        else if Equals(name, "bosses.end.rules") { this.TestEnd(sys); }
        else if Equals(name, "bosses.blank.rules") { this.CheckBlank(sys, "bosses"); }
        this.m_testing = false;
        s.rivalBosses = bosses;
        s.takeoversEnabled = takeovers;
        s.gangHitsEnabled = hits;
        s.gangWars = wars;
    }

    // One event, from a grudge of 40.
    private func Expect(sys: ref<CrimeEmpireSystem>, event: String, id: String, amount: Int32, delta: Int32, code: Int32, label: String) -> Void {
        sys.SetFact("grudge_tyger", 40);
        sys.SetFact("bosslast_tyger", 0);
        sys.SetFact("bossday_tyger", 0);
        sys.SetPressure("tyger", 44);
        sys.Emit(event, id, amount);
        sys.Check(this.GetGrudge(sys, "tyger") == 40 + delta && sys.GetFact("bosslast_tyger") == code && sys.GetFact("bossday_tyger") == (code > 0 ? sys.GetDay() + 1 : 0) && sys.GetPressure("tyger") == 44, "bosses: " + label);
    }

    private func TestGrudge(sys: ref<CrimeEmpireSystem>) -> Void {
        sys.TestBlank();
        sys.TestForce(1);
        sys.Check(this.GetGrudge(sys, "tyger") == 0 && !this.InTruce(sys, "tyger") && sys.GetFact("bosslast_tyger") == 0, "bosses: a new empire has no grudge, truce or memory");
        this.Expect(sys, "defended", "kabuki_bd", 1, CEBossConfig.BeatenInPerson(), 1, "beating their attack in person angers them");
        this.Expect(sys, "defended", "kabuki_bd", 0, CEBossConfig.BeatenByGuards(), 2, "guards doing it angers them less");
        this.Expect(sys, "strike", "tyger", 1, CEBossConfig.Struck(), 3, "so does a strike that worked");
        this.Expect(sys, "strike", "tyger", 0, 0, 0, "but not one that failed");
        this.Expect(sys, "stash_hit", "tyger", 1, CEBossConfig.StashByV(), 4, "a stash hit by V");
        this.Expect(sys, "stash_hit", "tyger", 0, CEBossConfig.StashByCrew(), 4, "a stash hit by the crew");
        this.Expect(sys, "retaken", "kabuki_bd", 0, CEBossConfig.Retaken(), 5, "a racket taken back");
        this.Expect(sys, "truce", "tyger", 0, CEBossConfig.RefusedTruce(), 7, "an Inbox truce refused");
        this.Expect(sys, "war_end", "tyger", -1, CEBossConfig.WonAgainstV(), 16, "a war won with V on the other side");
        this.Expect(sys, "truce", "tyger", 1, -CEBossConfig.TruceMade(), 11, "an Inbox truce calms them");
        this.Expect(sys, "tribute", "tyger", 100, -CEBossConfig.TributePaid(), 9, "tribute calms them");
        this.Expect(sys, "demand_paid", "kabuki_bd", 100, -CEBossConfig.DemandPaid(), 10, "a demand paid calms them");
        this.Expect(sys, "bought_back", "kabuki_bd", 100, 0, 15, "buying back is only remembered");
        this.Expect(sys, "war_end", "tyger", 1, -CEBossConfig.WonWithV(), 12, "a war won with V calms them most");
        sys.Check(this.GetGrudge(sys, "valentinos") == 0, "bosses: other gangs don't care");
        sys.SetFact("grudge_tyger", 98);
        sys.Emit("strike", "tyger", 1);
        let top = this.GetGrudge(sys, "tyger");
        sys.SetFact("grudge_tyger", 3);
        sys.Emit("tribute", "tyger", 1);
        sys.Check(top == CEBossConfig.GrudgeMax() && this.GetGrudge(sys, "tyger") == 0, "bosses: a grudge stays between 0 and 100");
        sys.SetFact("grudge_tyger", 20);
        sys.RunDays(3);
        sys.Check(this.GetGrudge(sys, "tyger") == 20 - 3 * CEBossConfig.DailyFall() && this.GetGrudge(sys, "valentinos") == 0, "bosses: it fades a little every day");
    }

    // Every gang has people of its own: a boss with words of their own for everything, a lieutenant,
    // a name over at CyberBane, and fighters and cars the game really has.
    private func TestCast(sys: ref<CrimeEmpireSystem>) -> Void {
        let gangs = sys.GetGangs();
        let names: array<String>;
        let said: array<String>;
        let people = CEVoices.People();
        let odd = "";
        let missing = "";
        for g in gangs {
            let boss = CEBossConfig.Boss(g.id);
            let second = CEStory.Lieutenant(g.id);
            if StrLen(boss) == 0 || ArrayContains(names, boss) || ArrayContains(names, second) || !ArrayContains(people, g.id) { odd += " " + g.id + ":name"; }
            ArrayPush(names, boss);
            ArrayPush(names, second);
            let texts: array<String> = [CEBossConfig.AtTheDoor(g.id, "X"), CEBossConfig.Dues(g.id, "X", "2 days"), CEBossConfig.Kept(g.id, "X"), CEBossConfig.Rumour(g.id), CEBossConfig.Ransom(g.id, "X", "1", "2 days")];
            let n = 0;
            while n < 4 {
                ArrayPush(texts, CEAllyConfig.Line(g.id, n));
                n += 1;
            }
            for text in texts {
                if StrLen(text) == 0 || ArrayContains(said, text) { odd += " " + g.id + ":text"; }
                ArrayPush(said, text);
            }
            if !IsNameValid(CEBane.Faction(g.id)) { odd += " " + g.id + ":cyberbane"; }
            let records = CEWorldConfig.GangRecords(g.id);
            let elite = CEWorldConfig.EliteRecords(g.id);
            for r in elite { ArrayPush(records, r); }
            ArrayPush(records, CEWorldConfig.BossRecord(g.id));
            if ArraySize(records) < 4 { odd += " " + g.id + ":few"; }
            for r in records {
                if !IsDefined(TweakDBInterface.GetCharacterRecord(TDBID.Create(r))) { missing += " " + r; }
            }
            let cars = CEArrivalConfig.Cars(g.id);
            for car in cars {
                if !IsDefined(TweakDBInterface.GetVehicleRecord(TDBID.Create(car))) { missing += " " + car; }
            }
        }
        sys.Check(ArraySize(gangs) == 12, "cast: twelve gangs");
        sys.Check(Equals(odd, ""), "cast: each has a boss, a lieutenant and words of its own" + odd);
        sys.Check(Equals(missing, ""), "cast: the game has every fighter and car" + missing);
        let rackets = sys.GetBusinesses();
        let homeless = "";
        for g in gangs {
            let has = false;
            for b in rackets { if Equals(b.gang, g.id) { has = true; } }
            if !has && !Equals(g.id, "mox") && !Equals(g.id, "scavengers") { homeless += " " + g.id; }
        }
        sys.Check(Equals(homeless, ""), "cast: every gang but the Mox and the Scavengers has a racket on its turf" + homeless);
    }

    private func TestNumbers(sys: ref<CrimeEmpireSystem>) -> Void {
        sys.TestBlank();
        sys.SetFact("lvl_kabuki_bd", 1);
        sys.SetPressure("tyger", 60);
        let cost = sys.GetDemandCost("tyger");
        let attack = sys.GetAttack("tyger");
        let count = sys.AttackerCount("kabuki_bd");
        let line = sys.TakeoverThresholdFor("kabuki_bd");
        sys.GetSettings().rivalBosses = false;
        sys.Check(cost == sys.GetDemandCost("tyger") && attack == sys.GetAttack("tyger") && count == sys.AttackerCount("kabuki_bd") && line == sys.TakeoverThresholdFor("kabuki_bd"), "bosses: without a grudge no number changes");
        sys.GetSettings().rivalBosses = true;
        for grudge in [50, 80] {
            sys.SetFact("grudge_tyger", grudge);
            let label = " at a grudge of " + IntToString(grudge);
            sys.Check(sys.GetDemandCost("tyger") == cost + cost * (grudge / 2) / 100, "bosses: demands cost more" + label);
            sys.Check(sys.GetAttack("tyger") == attack + grudge / 5, "bosses: attacks are stronger" + label);
            sys.Check(sys.AttackerCount("kabuki_bd") == count + (grudge == 80 ? 2 : 1), "bosses: more of them come" + label);
            sys.Check(sys.TakeoverThresholdFor("kabuki_bd") == line - grudge / 10, "bosses: they demand sooner" + label);
        }
        sys.Check(sys.Modify("attackers", "kabuki_bd", 11) == CEBossConfig.MaxAttackers(), "bosses: never more than twelve");
        sys.Check(sys.Modify("pressure_gain", "tyger", 7) == 7 && sys.Modify("hit_chance", "tyger", 7) == 7 && sys.GetAttack("valentinos") == sys.FindGang("valentinos").strength, "bosses: a grudge changes nothing else");
    }

    private func Count(sys: ref<CrimeEmpireSystem>, kind: Int32) -> Int32 {
        let n = 0;
        let list = CEPhone.Messages(sys);
        for m in list {
            if m.kind == kind { n += 1; }
        }
        return n;
    }

    private func TestTaunts(sys: ref<CrimeEmpireSystem>) -> Void {
        sys.TestBlank();
        sys.TestForce(1);
        let tyger = sys.GangIndex("tyger");
        sys.Emit("trashed", "kabuki_bd", 100);
        let m = CEPhone.Find(sys, CEBossFeature.Taunt(), tyger);
        sys.Check(IsDefined(m) && m.b == 20 && StrLen(m.text) > 0 && ArraySize(m.replies) == 0 && Equals(m.sender, "gang:tyger"), "bosses: a trashed racket gets a taunt");
        sys.Emit("tribute", "tyger", 100);
        m = CEPhone.Find(sys, CEBossFeature.Taunt(), tyger);
        sys.Check(IsDefined(m) && m.b == 20, "bosses: no second taunt the same day");
        sys.RunDays(CEBossConfig.TauntGap());
        sys.Emit("tribute", "tyger", 100);
        m = CEPhone.Find(sys, CEBossFeature.Taunt(), tyger);
        sys.Check(IsDefined(m) && m.b == 9 && this.Count(sys, CEBossFeature.Taunt()) == 1, "bosses: two days later a new one replaces it");
        let texts: array<String>;
        let same = false;
        let gangs = sys.GetGangs();
        for g in gangs {
            let lines = CEBossConfig.Lines(g.id);
            if ArraySize(lines) != 12 || StrLen(CEBossConfig.Boss(g.id)) == 0 { same = true; }
            for line in lines {
                if ArrayContains(texts, line) { same = true; }
                ArrayPush(texts, line);
            }
        }
        sys.Check(!same, "bosses: a name for each gang, and a voice for each");
        let turf = this.Rows(sys, "turf");
        let testing = this.Rows(sys, "testing");
        sys.Check(ArraySize(turf) == ArraySize(gangs) && ArraySize(testing) == 1, "bosses: a row for each on the Turf page, one for testing");
    }

    // Whether the Tyger Claws offer a truce after a day with these numbers.
    private func IsOffered(sys: ref<CrimeEmpireSystem>, pressure: Int32, grudge: Int32, war: Bool, attack: Bool) -> Bool {
        sys.TestBlank();
        sys.SetFact("lvl_kabuki_bd", 1);
        sys.SetPressure("tyger", pressure);
        sys.SetFact("grudge_tyger", grudge);
        if war {
            sys.SetFact("war_a", sys.GangIndex("tyger") + 1);
            sys.SetFact("war_b", sys.GangIndex("valentinos") + 1);
            sys.SetFact("war_end", 10);
        }
        if attack {
            sys.GetSettings().takeoversEnabled = true;   // turned off, the day would call it off
            sys.SetFact("threat_kabuki_bd", 10);
        }
        sys.TestForce(2);
        sys.RunDays(1);
        return IsDefined(CEPhone.Find(sys, CEBossFeature.Truce(), sys.GangIndex("tyger")));
    }

    private func TestTruce(sys: ref<CrimeEmpireSystem>) -> Void {
        let s = sys.GetSettings();
        let tyger = sys.GangIndex("tyger");
        let truce = CEBossFeature.Truce();
        sys.Check(!this.IsOffered(sys, 20, 0, false, false) && !this.IsOffered(sys, 80, 0, false, false) && !this.IsOffered(sys, 50, 30, false, false), "bosses: no truce offer outside its window");
        sys.Check(!this.IsOffered(sys, 50, 0, true, false) && !this.IsOffered(sys, 50, 0, false, true), "bosses: nor at war or with a demand out");
        sys.Check(this.IsOffered(sys, 50, 21, false, false), "bosses: inside it they offer one");

        let m = CEPhone.Find(sys, truce, tyger);
        if !IsDefined(m) { return; }
        let percent = s.troublePercent;
        s.troublePercent = 100;
        let told = CEPhone.Find(sys, truce, tyger);
        s.troublePercent = 0;
        let calm = CEPhone.Find(sys, truce, tyger);
        s.troublePercent = percent;
        sys.Check(IsDefined(told) && IsDefined(calm) && StrContains(told.hint, "can still come") && !StrContains(calm.hint, "can still come"), "bosses: the offer says what a truce does not cover, unless trouble is turned off");
        sys.SetFact("crew_brick", 1);
        sys.SetFact("strike_brick", tyger + 1);
        let money = sys.GetMoney();
        let why = CEPhone.Answer(sys, m.slot, 0);
        sys.Check(!Equals(why, "") && sys.GetMoney() == money && !this.InTruce(sys, "tyger"), "bosses: no truce with a strike on the way");
        sys.SetFact("crew_brick", 0);
        sys.SetFact("strike_brick", 0);
        why = CEPhone.Answer(sys, m.slot, 0);
        sys.Check(Equals(why, "") && m.costs[0] > 0 && sys.GetMoney() == money - m.costs[0], "bosses: agreeing costs what it says");
        sys.Check(this.InTruce(sys, "tyger") && sys.GetPressure("tyger") == CEBossConfig.TrucePressure() && this.GetGrudge(sys, "tyger") == 0 && sys.GetFact("bosslast_tyger") == 11, "bosses: and lowers pressure and grudge");

        // Real dice: the chance of a hit has to be nothing at all.
        s.takeoversEnabled = true;
        s.gangHitsEnabled = true;
        sys.TestForce(0);
        let quiet = true;
        let day = 0;
        while day < CEBossConfig.TruceDays() {
            sys.SetPressure("tyger", 100);
            sys.RunDays(1);
            if sys.GangIsAttacking("tyger") || sys.GetPressure("tyger") >= 100 { quiet = false; }
            day += 1;
        }
        sys.Check(quiet && this.Count(sys, truce) <= 1, "bosses: ten days without a demand, a hit or more pressure");
        s.gangHitsEnabled = false;
        sys.TestForce(1);
        sys.SetPressure("tyger", 100);
        sys.RunDays(1);
        sys.Check(!this.InTruce(sys, "tyger") && sys.IsThreatened("kabuki_bd"), "bosses: then it is over");

        for event in ["strike", "failed", "stash_hit"] {
            sys.TestBlank();
            sys.SetFact("truce_tyger", sys.GetDay() + 5);
            sys.Emit(Equals(event, "failed") ? "strike" : event, "tyger", Equals(event, "failed") ? 0 : 1);
            m = CEPhone.Find(sys, CEBossFeature.Taunt(), tyger);
            sys.Check(!this.InTruce(sys, "tyger") && this.GetGrudge(sys, "tyger") == CEBossConfig.BrokeTruce() + (Equals(event, "failed") ? 0 : 10) && sys.GetFact("bosslast_tyger") == 8 && IsDefined(m) && m.b == 8, "bosses: a truce is broken by a " + event);
        }

        sys.TestBlank();
        sys.TestForce(1);
        let slot = this.OfferTruce(sys, "tyger");
        why = CEPhone.Answer(sys, slot, 1);
        sys.Check(Equals(why, "") && !this.InTruce(sys, "tyger") && this.GetGrudge(sys, "tyger") == CEBossConfig.RefusedTruce() && sys.GetFact("bosslast_tyger") == 7, "bosses: refusing a truce angers them");
        sys.SetFact("grudge_tyger", 0);
        this.OfferTruce(sys, "tyger");
        sys.RunDays(CEBossConfig.TruceWait());
        sys.Check(this.GetGrudge(sys, "tyger") == CEBossConfig.RefusedTruce() - CEBossConfig.DailyFall(), "bosses: so does not answering");
        sys.SetPressure("tyger", 50);
        sys.TestForce(2);
        sys.RunDays(1);
        sys.Check(!IsDefined(CEPhone.Find(sys, truce, tyger)), "bosses: they don't ask again for ten days");
    }

    private func TestVendetta(sys: ref<CrimeEmpireSystem>) -> Void {
        let tyger = sys.GangIndex("tyger");
        let kind = CEBossFeature.Vendetta();
        sys.TestBlank();
        sys.TestForce(1);
        sys.SetFact("grudge_tyger", 79);
        sys.RunDays(1);
        let early = this.Count(sys, kind);
        sys.SetFact("grudge_tyger", 80);
        sys.RunDays(1);
        sys.SetFact("grudge_tyger", 90);
        sys.RunDays(1);
        sys.Check(early == 0 && this.Count(sys, kind) == 1, "bosses: a vendetta is declared once, at 80");
        let m = CEPhone.Find(sys, kind, tyger);
        if !IsDefined(m) { return; }
        sys.Check(StrContains(m.hint, "drops by " + IntToString(CEBossConfig.BloodMoneyPaid())), "bosses: the text says how much blood money settles");
        sys.SetFact("grudge_tyger", 90);
        let money = sys.GetMoney();
        let why = CEPhone.Answer(sys, m.slot, 0);
        sys.Check(Equals(why, "") && m.costs[0] > 0 && sys.GetMoney() == money - m.costs[0] && this.GetGrudge(sys, "tyger") == 90 - CEBossConfig.BloodMoneyPaid(), "bosses: blood money settles much of it");
        sys.SetFact("grudge_tyger", 85);
        sys.RunDays(1);
        let again = IsDefined(CEPhone.Find(sys, kind, tyger));
        sys.SetFact("grudge_tyger", 49);
        sys.RunDays(1);
        sys.SetFact("grudge_tyger", 85);
        sys.RunDays(1);
        m = CEPhone.Find(sys, kind, tyger);
        sys.Check(!again && IsDefined(m), "bosses: another only after they have calmed down");
        if !IsDefined(m) { return; }
        sys.SetPressure("tyger", 10);
        why = CEPhone.Answer(sys, m.slot, 1);
        sys.Check(Equals(why, "") && sys.GetPressure("tyger") == 10 + CEBossConfig.VendettaPressure(), "bosses: 'Come and get me' brings pressure");
        CEPhone.Send(sys, kind, tyger, 100);
        sys.SetPressure("tyger", 0);
        sys.RunDays(CEBossConfig.VendettaWait());
        sys.Check(sys.GetPressure("tyger") == CEBossConfig.VendettaPressure() && sys.GetFact("bossdue_tyger") == 0, "bosses: so does not answering it");
    }

    private func TestWar(sys: ref<CrimeEmpireSystem>) -> Void {
        let war = CEBossFeature.War();
        let gangs = sys.GetGangs();
        sys.TestBlank();
        sys.TestForce(1);
        for g in gangs { sys.SetFact("grudge_" + g.id, 80); }
        sys.DebugWar();
        sys.Check(sys.IsWarOn() && this.Count(sys, war) == 0, "bosses: nobody out for blood asks V for help");

        sys.TestBlank();
        sys.TestForce(1);
        sys.DebugWar();
        let a = sys.GetWarA(0);
        let b = sys.GetWarB(0);
        sys.SetFact("war_cool", 9999);   // no second war while this one is counted
        let m = CEPhone.Find(sys, war, sys.GangIndex(a));
        let other = CEPhone.Find(sys, war, sys.GangIndex(b));
        sys.Check(IsDefined(m) && IsDefined(other) && !StrContains(m.text, "{") && StrContains(m.text, sys.FindGang(b).name), "bosses: both sides of a war ask V for help");
        if !IsDefined(m) || !IsDefined(other) { return; }
        sys.SetFact("truce_" + b, sys.GetDay() + 5);
        let money = sys.GetMoney();
        let why = CEPhone.Answer(sys, m.slot, 0);
        sys.Check(Equals(why, "") && sys.GetWarSide(0) == 1 && sys.GetMoney() == money - sys.GetWarBackCost(), "bosses: 'I'm with you' backs them, paid once");
        sys.Check(!IsDefined(CEPhone.Find(sys, war, sys.GangIndex(b))), "bosses: and the other side stops asking");
        sys.Check(!this.InTruce(sys, b) && this.GetGrudge(sys, b) == CEBossConfig.BackedEnemy() + CEBossConfig.BrokeTruce(), "bosses: and holds it against V, more so in a truce");
        sys.AddWarScore(0, 50);
        sys.SetFact("grudge_" + a, 60);
        sys.SetFact("war_end", sys.GetDay() + CETerritory.WarDays() + 1);   // old enemies or not, it ends then
        sys.RunDays(CETerritory.WarDays());
        m = CEPhone.Find(sys, CEBossFeature.Taunt(), sys.GangIndex(a));
        sys.Check(!sys.IsWarOn() && this.GetGrudge(sys, a) == 60 - CEBossConfig.WonWithV() - CETerritory.WarDays() * CEBossConfig.DailyFall() && IsDefined(m) && m.b == 12, "bosses: the winner thanks V");
        sys.Emit("war_end", b, -1);
        m = CEPhone.Find(sys, CEBossFeature.Taunt(), sys.GangIndex(b));
        sys.Check(IsDefined(m) && m.b == 16, "bosses: a winner V stood against makes a promise");
    }

    private func TestEnd(sys: ref<CrimeEmpireSystem>) -> Void {
        sys.TestBlank();
        sys.TestForce(1);
        let tyger = sys.GangIndex("tyger");
        sys.Check(Equals(CEPhone.SenderName(sys, "gang:tyger"), CEBossConfig.Boss("tyger") + ", Tyger Claws") && Equals(this.SenderName(sys, "fixer"), ""), "bosses: a gang's texts are signed by its boss");
        sys.Emit("strike", "tyger", 1);
        sys.SetFact("truce_tyger", 5);
        sys.SetFact("broken_tyger", 1);
        sys.Emit("broken", "tyger", 0);
        sys.Emit("broken", "tyger", 0);
        sys.Emit("strike", "tyger", 1);
        sys.RunDays(1);
        let bye = this.Count(sys, CEBossFeature.Farewell());
        sys.Check(bye == 1 && !IsDefined(CEPhone.Find(sys, CEBossFeature.Taunt(), tyger)), "bosses: a broken gang's boss says goodbye once");
        sys.Check(this.GetGrudge(sys, "tyger") == 0 && !this.InTruce(sys, "tyger") && Equals(this.SenderName(sys, "gang:tyger"), ""), "bosses: and is heard from no more");

        sys.TestBlank();
        sys.TestForce(2);
        sys.SetFact("lvl_kabuki_bd", 1);
        sys.SetPressure("tyger", 50);
        sys.SetFact("grudge_tyger", 85);
        sys.SetFact("truce_tyger", 20);
        sys.GetSettings().rivalBosses = false;
        let same = true;
        for what in ["demand_cost", "attack", "pressure_gain", "hit_chance"] {
            if sys.Modify(what, "tyger", 7) != 7 { same = false; }
        }
        for what in ["attackers", "threshold"] {
            if sys.Modify(what, "kabuki_bd", 7) != 7 { same = false; }
        }
        sys.Emit("strike", "tyger", 1);
        sys.RunDays(1);
        sys.Check(same && this.GetGrudge(sys, "tyger") == 85 && sys.GetFact("bosslast_tyger") == 0, "bosses: turned off, nothing moves and every number is as it was");
        let texts = 0;
        let list = CEPhone.Messages(sys);
        for m in list {
            if m.kind / 100 == this.Owner() { texts += 1; }
        }
        let rows = this.Rows(sys, "turf");
        sys.Check(texts == 0 && ArraySize(rows) == 0 && CEPhone.Send(sys, CEBossFeature.Taunt(), tyger, 1) == -1 && Equals(this.SenderName(sys, "gang:tyger"), ""), "bosses: and nobody texts");
        sys.GetSettings().rivalBosses = true;
    }
}
