# Balance

[<< back to the front page](../README.md)

These are calculated results, not played ones. `tools/simulate.py` reads the numbers from the `.reds` files, copies the formulas and plays the economy day by day. Nobody has played these numbers in game yet. The tables on this page were run with 21 rackets and six gangs: the three Badlands rackets and the six newer gangs came after, so a full set now takes longer than the figures below say.

## At the size of a city

Prices were E$12,000 for a racket and E$750,000 for the top rank, less than a car. The tables below still hold those numbers, and the game grows them (`CEScale` in `Empire.reds`):

- a racket's price, expansions and fit-out by 3.75 x (table price / 12,000)^1.85: E$45,000 for the first, E$72,000,000 for the dearest;
- its takings and upkeep by 8.5 x the same power, so it pays for itself in 7.5 to 10.3 days (expansions 5.7 to 14.2), where the table alone gave 17 to 23. A playthrough now needs about 14 doublings of income where it needed 6, so each one has to come sooner;
- what the whole outfit pays (wages, hires, bribes, job pay, clean-money prices) by the average growth of its takings; what a gang asks by the same on that gang's ground;
- the ranks to E$25,000, E$1,000,000, E$60,000,000 and E$1,000,000,000.

**Assumptions.** V starts with E$45,000 and takes the Fair cut, 10%: the outfit keeps 90% of what comes in, and V's part waits on the ledger and is paid out every 7 days, so the pocket on any day is short of up to six days of cut. Outside the empire V plays an hour of the game per day of the empire, from level 10 and half a level a day, and puts half of what that makes into the outfit. That hour is worth E$7,000 on day 0 and E$29,200 from day 46: gigs at about E$3,000 an hour, and loot at E$4,000 that sells for 1.6 times more with each tier. The levels at which tiers drop are CD Projekt's; the eddies are an estimate from what players report, since no source gives sell prices by tier. Read them from the game's price curves before trusting them.

| 100 runs, seed 1, 300 days | Steady | Steady, nothing from outside | Greedy | Steady, Greedy cut (35%) | Hands-on |
|---|---|---|---|---|---|
| Corner boss | 4 | 5 | 4 | 4 | 1 |
| Block boss | 27 (24-30) | 40 (32-49) | 26 (24-29) | 29 (26-35) | 5 |
| District kingpin | 100 (93-108) | 117 (107-129) | 97 (90-107) | 121 (110-131) | 44 (42-46) |
| Kingpin of Night City | 177 (169-186) | 195 (184-209) | 177 (169-189) | 228 (216-240) | 99 (97-101) |
| Full set | 200 (191-209) | 218 (207-231) | 199 (190-211) | 266 (254-278) | 119 (117-120) |
| First clean eddie | 49 (44-56) | 66 (58-77) | 46 (42-51) | 63 (55-73) | 17 |
| In V's pocket on day 100 | E$1,360,000 | E$170,000 | E$1,380,000 | E$1,790,000 | E$2,180,000 |
| In V's pocket on day 300 | E$12,800,000 | E$7,400,000 | E$12,500,000 | E$19,700,000 | E$19,700,000 |

- **Kingpin takes about twice as long as before** (day 177 by phone, 99 hands-on; it was 93 and 29). That is the price of a billion. `Earning` and `EarnFirst` in `CEScale` move it: 2.0 in place of 1.85 brings the phone to about day 176 and hands-on to 90, and 10 in place of 8.5 to 166 and 88.
- **Outside income matters early and not late.** It brings Block boss forward 13 days and Kingpin 18.
- **A Greedy cut costs 51 days** to Kingpin and puts E$7,000,000 more in V's pocket by day 300.
- Costs as a share of takings, steady: wages 6.9% with 1 or 2 rackets and 0.5% with 15 or more; paid to gangs 10.3% down to 0.6%; trouble 1.4% at most.
- With every racket at level 3 the outfit takes in E$154,000,000 a day. The bankroll, takings, clean money and the ledger's totals are kept in two facts each and count past the E$2,147,483,647 one fact holds.

The self-test plays the tables' own numbers (`flat`), so the targets below are still what it checks. `python tools/simulate.py --flat --hours 0 --cut 0` gives the old economy back.

## In the tables' numbers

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

`--runs`, `--seed`, `--days`, `--cred-per-day`, `--hours`, `--level`, `--level-per-day` and `--invest` (V's own play), `--outside` (more eddies a day from elsewhere), `--cut`, `--flat`, `--jobs`, `--fights`, `--trouble` and `--out` change the rest. The same seed gives the same report.
