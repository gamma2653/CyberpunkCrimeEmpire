"""Plays Crime Empire's economy day by day, offline, with the numbers in the .reds files.

    python tools/simulate.py                      steady, by phone: 100 runs, report in markdown
    python tools/simulate.py --strategy greedy    never pays a gang, never bribes
    python tools/simulate.py --hands-on           V does a job a day and fights off half the attacks
    python tools/simulate.py --check              every number the model uses is still in the .reds files

Exact (same formulas, same order in the day): income and its bonuses, prices, wages, upkeep, loyalty from pay,
jobs and bonuses, heat, raids, pressure, hits, demands, attacks, the chance to hold, laundering, officials, the
headquarters, ranks, the job board, grudges, truces, vendettas, city power, trouble. Settings are at 100 percent.
Simplified: V acts once a day and collects every day. Fights are not simulated: V wins --fights percent of the attacks
and troubles, and the dice settle the rest. Crew do one job a day (the one offered by text) and nobody is posted as a
guard. Laundering starts once V controls a district and 20 days of it would pay for the first headquarters step; clean money
is then spent in the fixed order of CLEAN. Every racket has a spot. A greedy V wins a lost racket back in person after RETAKE days.
Left out: the story and its rewards, gang wars, strongholds, ordinary inbox offers, strikes, buying loyalty past the
warning, lieutenants in fights, check-ins (one line in the report), what shop discounts save, how each gang stands with V
(a friendly one gains pressure at half the pace) and alliances, V's lifepath and friends, the Relic, and lieutenants who
notice a heavy cut.
"""
import argparse, random, re, statistics, sys
from pathlib import Path
from types import SimpleNamespace as NS

SRC = Path(__file__).resolve().parent.parent / "mod/r6/scripts/CrimeEmpire"
RETAKE = 3          # days before a greedy V has won a lost racket back
START_CRED = 10     # Street Cred on day 0; --cred-per-day adds to it
# What V makes outside the empire in an hour of ordinary play, an estimate: gigs pay about the same all game,
# and what loot sells for steps up with its tier. The levels are CD Projekt's (tier 2 weapons drop from level 9,
# tier 3 from 17, tier 4 from 25, tier 5 from 33); the eddies are a guess from what players report, no more.
GIGS, LOOT, LOOT_STEP, TIER_LEVELS = 3000, 4000, 1.6, (9, 17, 25, 33)
USED = {            # every constant the model may touch; anything else is an error
    "CEConfig": """MaxLevel UpgradeCostFactor HeatMax HeatDecayPerDay HeatCollectBump RaidThreshold RaidBase RaidMaxChance RaidHeatDrop
        RaidSeizeShare BribeBase BribePerHeat BribeHeatDrop PressureMax PressurePerLevel PressureDecay GangHitThreshold GangHitBase
        GangHitMaxChance GangHitStealShare GangHitCloseDays GangHitPressureDrop StashHitPressureDrop MusclePressureDecay MuscleRepelChance
        WheelmanSeizeShare NetrunnerHeatDecay FixerIncomeBonus BaseJobsPerDay InjuryDays WashDays WashMin WashCut WashCutMin WashCap
        WashCapPerFront OfficialUnpaidHeat BaseCost LoyaltyStart LoyaltyPaidCap LoyaltyUnpaid LoyaltyWalk LoyaltyRestless LoyaltyLoyal
        LoyaltyWin LoyaltyHurt LoyaltyBonus BonusWages SkimShare BetrayChance LoyalSkill TakeoverThreshold CrewThreshold DemandDays SiegeDays
        DemandBase DemandPerPressure DemandPaidDrop DefenseBase DefensePerLevel WeakDays WeakDefense WeakThresholdDrop HeldPressurePerDay
        HeldAttackBonus HoldDropOnDefend HoldDropInPerson RetakePressureDrop FreezeHeat SecurityMask FailedJobHeat""",
    "CECrewConfig": "CheckIn CheckInCap WarnUnder",
    "CEScale": "First FirstCost Steepness EarnFirst Earning PocketWorth",
    "CECutConfig": "PayEvery",
    "CEBossConfig": """GrudgeMax DailyFall BeatenInPerson BeatenByGuards StashByV StashByCrew Retaken RefusedTruce DemandPaid TruceMade
        BloodMoneyPaid DemandCostDivisor AttackDivisor ThresholdDivisor FuriousGrudge TruceDays TruceMaxGrudge TruceMinPressure
        TruceMaxPressure TruceGap TruceChance TruceCost TrucePerPressure TrucePressure VendettaReset VendettaPressure BloodMoney
        BloodMoneyPerGrudge""",
    "CEPowerConfig": "Rank Control PrecinctPrice PrecinctDaily PrecinctHeatCut CrewPrice CrewDaily ShopPrice ShopDaily",
    "CETroubleConfig": """BaseChance QuietDays MinRackets WinPressure DriveByPressure DriveByDays DriveByCloseDays SabotageRackets SabotageDays
        SabotageCloseDays SabotageCut SabotageCutDays SendReach SendBase SendDays SendLoyalty KidnapRank KidnapDays RansomBase RansomWages
        PaidLoyalty RescueLoyalty RefusedDays RefusedLoyalty StashMin StashDays StashShare""",
}
# Numbers written inside a formula, not in a config function: --check wants these lines unchanged.
INLINE = ["income += base * 15 / 100;", "income += base / 10;", "income += base / 5;", "income += base / 20;",
          "income += base * 5 * this.BaseLevel() / 100;", "heat *= 0.6;", "this.PriceAt(b, u.price + b.cost / 10)", "FloorF(rest + 0.5) * unit", "(steps == 0 ? 1 : 2 * steps)",
          "CEConfig.WashCut() - 5 * this.WashFronts()", "decay += 3.0;", "chance *= 0.7;", "chance *= 0.6;", "share /= 2.0;", "cost * 7 / 10",
          "attack * 2 / 5", "attack * 7 / 10", "drop * 2 / 5", "drop * 7 / 10", "defense += 15 * this.BaseLevel();", "t += 5;",
          "j.payout = 3000 + scale * 1000;", "j.payout = 4000 + scale * 1200;", "j.payout = 5000 + scale * 1400;", "j.payout += j.payout / 4;",
          "(day * 7919 + salt * 6271 + 13) % 100003", "job.payout + job.payout / 2", "this.PriceOf(b) * (2 + this.GetLevel(b.id)) / 2",
          "Clamp(100 * defense / Max(defense + attack, 1), 5, 95)", "Clamp(100 - job.risk + this.SkillOf(crew) + bonus, 10, 95)",
          "this.GetPressure(worst.id) + 25", "if owned == total { return 3; }", "return owned * 3 >= total * 2 ? 2 : 1;",
          "Max(job.heat, CEConfig.FailedJobHeat())", "this.GiveBack(b, 8,", "this.GetPressure(b.gang) - 20", "Cast<Int32>(5.0 * this.HeatScale())",
          "~(CEConfig.Bit(3) | CEConfig.Bit(4))"]


def load():
    """The numbers, by class and name, and the tables. Returns (numbers, tables, problems)."""
    found, text, bad = {}, "", []
    for path in sorted(SRC.glob("*.reds")):
        cls = ""
        for line in path.read_text(encoding="utf-8").splitlines():
            text += line + "\n"
            if m := re.match(r"public (?:abstract )?class (\w+)", line):
                cls = m[1]
            if m := re.search(r"public static func (\w+)\(\) -> (Int32|Float) \{ return (-?[\d.]+); \}", line):
                found[cls, m[1]] = float(m[3]) if m[2] == "Float" else int(m[3])
    num = {}
    for cls, names in USED.items():
        bad += [f"missing: {cls}.{n}" for n in names.split() if (cls, n) not in found]
        num[cls] = NS(**{n: found.get((cls, n), 0) for n in names.split()})
    bad += [f"formula changed: {line}" for line in INLINE if line not in text]

    def rows(func, make, fields, expected):
        body = re.search(r"func " + func + r"\(\)[^\n]*\{\n(.*?)\n    \}", text, re.S)
        out = []
        for args in re.findall(make + r"\.Make\((.*)\)\);", body[1] if body else ""):
            parts = re.findall(r'"(?:[^"\\]|\\.)*"|[^,\s][^,]*', args)
            if len(parts) == len(fields):
                out.append(NS(**{f: p[1:-1].replace('\\"', '"') if p[0] == '"' else p == "true" if p in ("true", "false") else int(p) for f, p in zip(fields, parts)}))
        if len(out) != expected:
            bad.append(f"table {func}: {len(out)} of {expected} rows parse")
        return out
    upgrade = "bit name desc price defense upkeep".split()

    def by_level(func):
        m = re.search(func + r"\(level: Int32\) -> Float \{\s*if level >= 3 \{ return ([\d.]+); \}\s*if level == 2 \{ return ([\d.]+); \}\s*return ([\d.]+);", text)
        if not m:
            bad.append(f"table {func} does not parse")
        return [0.0, float(m[3]), float(m[2]), float(m[1])] if m else [0.0] * 4
    m = re.search(r"func RankThresholds\(\)[^\n]*\n\s*return \[([\d, ]+)\];", text)
    if not m:
        bad.append("table RankThresholds does not parse")
    g = re.search(r"func Ranks\(\)[^\n]*\n\s*return \[([\d., ]+)\];", text)
    if not g:
        bad.append("table CEScale.Ranks does not parse")
    # MakeJob, by kind: pay, step, heat, risk, days
    jobs = [tuple(int(x or 0) for x in row) for row in
            re.findall(r"j\.payout = (\d+)(?: \+ scale \* (\d+))?;\s*j\.heat = (-?\d+);\s*j\.risk = (\d+);\s*j\.days = (\d+);", text)]
    if len(jobs) != 4:
        bad.append(f"table MakeJob: {len(jobs)} of 4 kinds parse")
        jobs = [(0, 0, 0, 0, 1)] * 4
    tables = NS(jobs=jobs, rackets=rows("Businesses", "CEBusiness", "id name district gang cost income heat cred zone hack".split(), 24),
                gangs=rows("Gangs", "CEGang", "id name strength".split(), 12), racket_up=rows("RacketUpgrades", "CEUpgrade", upgrade, 10),
                empire_up=rows("EmpireUpgrades", "CEUpgrade", upgrade, 8), officials=rows("Officials", "CEUpgrade", upgrade, 3),
                crew=rows("Crew", "CECrew", "id name role perk hire wage cred skill".split(), 4),
                income=by_level("IncomeMult"), heat=by_level("HeatMult"), ranks=[int(x) for x in m[1].split(",")] if m else [0] * 5,
                rank_grow=[float(x) for x in g[1].split(",")] if g else [1.0] * 5)
    return num, tables, bad


NUM, T, PROBLEMS = load()
C, B, P, X, S = (NUM[k] for k in ("CEConfig", "CEBossConfig", "CEPowerConfig", "CETroubleConfig", "CEScale"))

FLAT = False        # --flat: the tables' own numbers, as the self-test plays them
R, G, CREW = ({r.id: r for r in t} for t in (T.rackets, T.gangs, T.crew))
RANKS = ["Street hustler", "Corner boss", "Block boss", "District kingpin", "Kingpin of Night City"]
CLEAN = {"Desk sergeant": (T.officials[0].price, T.officials[0].upkeep), "HQ step 1": (C.BaseCost, 0),   # in the order V buys them
         "Neighbourhood discount": (P.ShopPrice, P.ShopDaily), "Judge": (T.officials[1].price, T.officials[1].upkeep),
         "Councilwoman": (T.officials[2].price, T.officials[2].upkeep), "Crew on call": (P.CrewPrice, P.CrewDaily),
         "Friends at the precinct": (P.PrecinctPrice, P.PrecinctDaily), "HQ step 2": (2 * C.BaseCost, 0), "HQ step 3": (4 * C.BaseCost, 0)}
POWERS = ("Neighbourhood discount", "Crew on call", "Friends at the precinct")


# ---- what the tables' numbers grow into (CEScale) ----------------------------------------------------------------
def nice(x):                                                                 # CEScale.Round
    unit = 1
    while x >= 100: x, unit = x / 10, unit * 10
    return int(x + 0.5) * unit
def grow(base, k): return base if FLAT else nice(base * k)                   # CEScale.Grow
def grow_of(r): return 1 if FLAT else S.First * (R[r].cost / S.FirstCost) ** S.Steepness                # CEScale.Of
def earn_of(r): return 1 if FLAT else S.EarnFirst * (R[r].cost / S.FirstCost) ** S.Earning              # CEScale.Earns
def scale(s, gang=""):                                                       # EmpireScale, TurfScale
    mine = [r for r in s.own if not gang or R[r].gang == gang]
    if FLAT: return 1
    if mine: return sum(R[r].income * earn_of(r) for r in mine) / sum(R[r].income for r in mine)
    return scale(s) if gang else S.EarnFirst
def price_of(r): return grow(R[r].cost, grow_of(r))                          # PriceOf
def fit_price(r, u): return grow(u.price + R[r].cost // 10, grow_of(r))      # RacketUpgradePrice
def wage(s, c): return grow(CREW[c].wage, scale(s))                          # WageOf
def rank_at(i): return T.ranks[i] if FLAT else nice(T.ranks[i] * T.rank_grow[i])                        # RankAt
def clean(s, name): return tuple(grow(x, scale(s)) for x in CLEAN[name])     # what clean money buys, and its daily cost
def level(s): return min(s.args.level + s.args.level_per_day * s.day, 60)
def outside(s):                                                              # a day of V's own income: gigs and loot
    return int(s.args.hours * (GIGS + LOOT * LOOT_STEP ** sum(level(s) >= x for x in TIER_LEVELS))) + s.args.outside
def bank(s, amount):                                                         # BankWithCut, WalkOut: the outfit's part, and V's on the ledger
    taken = amount * s.args.cut // 100
    s.money += amount - taken
    s.due += taken if FLAT else min(taken, int(taken * S.PocketWorth / scale(s)))
def pay_out(s):                                                              # CECutFeature.RunDay, PayOut
    if s.day % NUM["CECutConfig"].PayEvery == 0: s.pocket += s.due; s.due = 0


# ---- the rules -------------------------------------------------------------------------------------------------
def new_empire(args):
    s = NS(day=0, money=price_of(T.rackets[0].id), pocket=0, due=0, pockets=[0], scales=[scale(NS(own={}))], takings=0, heat=0.0, earned=0, clean=0, wash=0, wash_end=0, own={}, hq=set(), power=set(), base="",
           press=dict.fromkeys(G, 0), grudge=dict.fromkeys(G, 0), truce=dict.fromkeys(G, 0), offer=dict.fromkeys(G, -99), vend=dict.fromkeys(G, 0),
           crew={}, trouble=None, quiet=0, cut=("", 0), when={}, losses=[], income=[], wages=[], count=[], loyalty=[], laundering=False, args=args)
    s.steady = args.strategy == "steady"
    return s

def lose(s, kind, cost): s.losses.append((s.day, kind, cost))
def held(s, r): return s.own[r].held > 0
def owned(s): return [r for r in s.own if not held(s, r)]
def is_open(s, r): return not held(s, r) and s.own[r].closed <= s.day       # OwnedOpen: closed holds the last day shut
def control(s, d):                                                          # GetControl
    n = sum(R[r].district == d for r in owned(s))
    return 0 if n == 0 else 3 if n == 3 else 2 if n == 2 else 1
def base_level(s): return sum(f"HQ step {n}" in s.power for n in (1, 2, 3)) if s.base and not held(s, s.base) else 0
def rank(s): return max(i for i in range(len(T.ranks)) if s.earned >= rank_at(i))
def loyal(s, c): return c in s.crew and s.crew[c].loyalty >= C.LoyaltyLoyal
def income_for(r, level): return grow(int(R[r].income * T.income[level]), earn_of(r))                   # IncomeFor
def upgrade_cost(r, level): return grow(int(R[r].cost * C.UpgradeCostFactor * level), grow_of(r))      # UpgradeCost
def fronts(s): return sum(6 in s.own[r].up for r in owned(s))
def wash_cut(n): return max(C.WashCut - 5 * n, C.WashCutMin)                 # WashCut
def wash_cap(n): return C.WashCap + C.WashCapPerFront * n                    # WashCap, in the table's numbers
def cap(s): return grow(wash_cap(fronts(s)), scale(s))
def in_truce(s, g): return s.truce[g] > s.day
def attacking(s, g): return any((s.own[r].threat or s.own[r].siege) and R[r].gang == g for r in owned(s))       # GangIsAttacking
def close(s, r, days, why):                                                  # CloseFor
    days -= 9 in s.own[r].up
    if days > 0: s.own[r].closed, s.own[r].why = max(s.own[r].closed, s.day + days), why
def move(s, g, delta): s.grudge[g] = min(max(s.grudge[g] + delta, 0), B.GrudgeMax)
def press(s, g, delta): s.press[g] = min(max(s.press[g] + delta, 0), C.PressureMax)

def day_income(s, r):                                                        # DayIncome, and trouble's cut
    base, up, c = income_for(r, s.own[r].level), s.own[r].up, control(s, R[r].district)
    total = base + (base * 15 // 100 if 7 in up else 0) + (base // 10 if 8 in up else 0) + (base // 5 if c == 3 else base // 10 if c == 2 else 0)
    total += (base // 20 if c >= 2 and "Councilwoman" in s.power else 0) + base * 5 * base_level(s) // 100
    return total - total * X.SabotageCut // 100 if s.cut[0] == r and s.day <= s.cut[1] else total

def fixer(s): return 1 + (C.FixerIncomeBonus + 0.05 * loyal(s, "june") if "june" in s.crew else 0)
def heat_today(s, r):                                                        # HeatToday, and the precinct's cut
    heat = R[r].heat * T.heat[s.own[r].level] * (0.6 if 6 in s.own[r].up else 1)
    return heat * (100 - P.PrecinctHeatCut) / 100 if POWERS[2] in s.power and control(s, R[r].district) >= P.Control else heat

def attack(s, g):                                                            # GetAttack
    return max(G[g].strength + s.press[g] // 2 + C.HeldAttackBonus * sum(held(s, r) and R[r].gang == g for r in s.own), 5) + s.grudge[g] // B.AttackDivisor
def hold_chance(s, r, force=3):                                              # GetDefense, GetAttackOn, HoldChance
    o, a = s.own[r], attack(s, R[r].gang)
    d = C.DefenseBase + C.DefensePerLevel * o.level + sum(u.defense for u in T.racket_up if u.bit in o.up) + (15 * base_level(s) if r == s.base else 0)
    d = max(d - (C.WeakDefense if o.weak > s.day else 0), 0)
    a = max(a * 2 // 5, 5) if force == 1 else max(a * 7 // 10, 5) if force == 2 else a
    return min(max(100 * d // max(d + a, 1), 5), 95) / 100
def threshold(s, r):                                                         # TakeoverThresholdFor
    if in_truce(s, R[r].gang): return 1000
    return C.TakeoverThreshold + 5 * (0 in s.own[r].up) - C.WeakThresholdDrop * (s.own[r].weak > s.day) - s.grudge[R[r].gang] // B.ThresholdDivisor
def anger(s, r):                                                             # AngerAt
    p = s.press[R[r].gang]
    return 3 if p >= threshold(s, r) else 2 if p >= C.CrewThreshold else 1 if p >= C.GangHitThreshold else 0
def demand_cost(pressure, grudge, chest=False, k=1):                         # GetDemandCost, dearer with a grudge
    cost = grow(C.DemandBase + C.DemandPerPressure * pressure, k)
    cost = cost * 7 // 10 if chest else cost
    return cost + cost * (grudge // B.DemandCostDivisor) // 100

def make_job(day, slot, fleet, k=1):                                         # Hash, MakeJob
    h = (day * 7919 + slot * 6271 + 13) % 100003
    pay, step, heat, risk, days = T.jobs[h % 4]
    pay = grow(pay + h // 31 % 6 * step, k)
    return NS(kind=h % 4, gang=T.gangs[h // 7 % len(T.gangs)].id if h % 4 == 0 else "", pay=pay + (pay // 4 if fleet and h % 4 in (1, 3) else 0), heat=heat, risk=risk, days=days)
def board(s):
    jobs = [make_job(s.day, n, 4 in s.hq, scale(s)) for n in range(C.BaseJobsPerDay + (rank(s) >= 2) + (rank(s) >= 4))]
    return sorted((j for j in jobs if not (j.gang and in_truce(s, j.gang))), key=lambda j: -j.pay)
def skill(s, c): return max(CREW[c].skill + C.LoyalSkill * (loyal(s, c) - (s.crew[c].loyalty < C.LoyaltyRestless)), 0)          # SkillOf
def feel(s, c, delta): s.crew[c].loyalty = min(max(s.crew[c].loyalty + delta, 0), 100)
def away(s, c, days, job=None): s.crew[c].back, s.crew[c].job = s.day + days, job
def free(s): return max((c for c in s.crew if not s.crew[c].back), key=lambda c: skill(s, c), default=None)                    # BestFreeCrew
def injury(s): return C.InjuryDays - (3 in s.hq)

def settle(s, r, won, person):                                               # SettleSiege, LoseRacket
    o, g, force = s.own[r], R[r].gang, s.own[r].force
    o.threat = o.siege = 0
    if won:
        drop = C.HoldDropInPerson if person else C.HoldDropOnDefend
        press(s, g, -(drop * 2 // 5 if force == 1 else drop * 7 // 10 if force == 2 else drop))
        move(s, g, B.BeatenInPerson if person else B.BeatenByGuards)
        s.heat = min(s.heat + 5 * person, C.HeatMax)
    elif force < 3:
        stolen = int(s.takings * C.GangHitStealShare / (2 if 5 in o.up else 1))      # Trash
        s.takings -= stolen
        close(s, r, C.GangHitCloseDays, "hit")
        press(s, g, -C.GangHitPressureDrop)
        lose(s, "hit", stolen)
    else:
        if r == s.base: s.power.discard(f"HQ step {base_level(s)}")
        lose(s, "takeover", sum(fit_price(r, u) for u in T.racket_up if u.bit in o.up and 1 << u.bit & C.SecurityMask))
        o.held, o.closed, o.weak, o.up = s.day, 0, 0, {b for b in o.up if not 1 << b & C.SecurityMask}

def run_gangs(s, rng):                                                       # RunGangs, RunTakeovers
    for g in G:
        turf = [r for r in s.own if R[r].gang == g]
        gain = sum(C.HeldPressurePerDay if held(s, r) else s.own[r].level * C.PressurePerLevel // (2 if control(s, R[r].district) >= 2 else 1) for r in turf)
        press(s, g, (0 if in_truce(s, g) else gain) - C.PressureDecay - (C.MusclePressureDecay + 2 * loyal(s, "brick") if "brick" in s.crew else 0))
        turf = [r for r in turf if is_open(s, r)]
        if s.press[g] < C.GangHitThreshold or not turf or in_truce(s, g): continue
        chance = min(C.GangHitMaxChance, (s.press[g] - C.GangHitBase) / 100) / (2 if all(control(s, R[r].district) >= 2 for r in turf) else 1)
        if rng.random() < chance:
            r = rng.choice(turf)
            if anger(s, r) >= 3 or attacking(s, g): continue
            if "brick" in s.crew and not s.crew["brick"].back and rng.random() < C.MuscleRepelChance: press(s, g, -C.GangHitPressureDrop)
            else: s.own[r].siege, s.own[r].force = s.day + C.SiegeDays, max(anger(s, r), 1)
    for r in owned(s):
        o = s.own[r]
        if o.siege and o.siege <= s.day:
            person = rng.random() * 100 < s.args.fights
            settle(s, r, person or rng.random() < hold_chance(s, r, o.force), person)
        elif o.threat and o.threat <= s.day:
            o.threat, o.force = 0, anger(s, r)
            if o.force: o.siege = s.day + C.SiegeDays
    for g in G:
        ripe = [r for r in owned(s) if R[r].gang == g and s.press[g] >= threshold(s, r)]
        if ripe and not attacking(s, g):
            r = min(ripe, key=lambda r: hold_chance(s, r))
            s.own[r].threat = s.day + C.DemandDays + (2 in s.own[r].up) + (7 in s.hq)

def run_raid(s, rng):                                                        # the raid in RunDays
    targets = [r for r in owned(s) if is_open(s, r)]
    if s.heat < C.RaidThreshold or not targets: return
    chance = min(C.RaidMaxChance, (s.heat - C.RaidBase) / 100) * (0.7 if 1 in s.hq else 1) * (0.6 if "Councilwoman" in s.power else 1)
    if rng.random() >= chance: return
    r = rng.choice(targets)
    share = C.WheelmanSeizeShare * (0.5 if loyal(s, "kenji") else 1) if "kenji" in s.crew else C.RaidSeizeShare
    share /= 2 ** ((0 in s.hq) + ("Judge" in s.power) + (base_level(s) >= 3) + (5 in s.own[r].up))
    lose(s, "raid", int(s.takings * share))
    s.takings -= int(s.takings * share)
    if s.heat >= C.FreezeHeat: close(s, r, 2, "raid")
    s.heat, s.own[r].weak = max(s.heat - C.RaidHeatDrop, 0), s.day + C.WeakDays

def run_trouble(s, rng):                                                     # CETroubleFeature.RunDay, Target, Lose
    for c in s.crew:
        if s.crew[c].sour and not s.crew[c].back:
            s.crew[c].sour = False
            feel(s, c, -X.RefusedLoyalty)
    t, mine = s.trouble, owned(s)
    if not t:
        ok = lambda g: not attacking(s, g)
        ripe = {1: [r for r in mine if is_open(s, r) and s.press[R[r].gang] >= X.DriveByPressure and ok(R[r].gang)],
                2: [r for r in mine if is_open(s, r) and s.own[r].up and ok(R[r].gang)] if len(mine) >= X.SabotageRackets else [],
                3: [c for c in s.crew if not s.crew[c].back] if rank(s) >= X.KidnapRank and any(ok(R[r].gang) for r in mine) else [], 4: []}
        room = s.base if s.base in mine else max(mine, key=lambda r: day_income(s, r), default="")
        if room and s.takings >= grow(X.StashMin, scale(s)) and ok(R[room].gang): ripe[4] = [room]
        kinds = [k for k in ripe if ripe[k]]
        if s.day >= s.quiet and len(mine) >= X.MinRackets and kinds and rng.random() * 10000 < X.BaseChance * s.args.trouble:
            k = rng.choice(kinds)
            at = rng.choice(ripe[k])
            gang = max((g for g in G if ok(g) and any(R[r].gang == g for r in mine)), key=lambda g: s.press[g]) if k == 3 else R[at].gang
            s.trouble = NS(kind=k, at=at, gang=gang, end=s.day + {1: X.DriveByDays, 2: X.SabotageDays, 3: X.KidnapDays, 4: X.StashDays}[k])
            if k == 3: away(s, at, 99)
        return
    if s.day < t.end and t.kind in (1, 4): return
    s.trouble, s.quiet = None, s.day + X.QuietDays + 1                       # Clear: every ending is followed by quiet days
    if t.kind != 3 and t.at not in mine or t.kind == 3 and t.at not in s.crew: return                   # IsMoot
    if rng.random() * 100 < s.args.fights:                                   # V goes and wins
        if t.kind != 2: press(s, t.gang, -X.WinPressure)
        if t.kind == 3: s.crew[t.at].back = 0; feel(s, t.at, X.RescueLoyalty)
        return
    if t.kind == 3:
        ransom = grow(X.RansomBase, scale(s)) + X.RansomWages * wage(s, t.at)
        if s.steady and s.money >= ransom: s.money -= ransom; lose(s, "trouble", ransom); away(s, t.at, 1); feel(s, t.at, X.PaidLoyalty)
        else: away(s, t.at, X.RefusedDays); s.crew[t.at].sour = True; lose(s, "trouble", 0)
        return
    o, c = s.own[t.at], free(s)
    if t.kind == 2 and len(s.crew) >= X.SendReach and c:
        away(s, c, X.SendDays)
        if rng.random() * 100 < min(max(X.SendBase + skill(s, c), 10), 95): return
        feel(s, c, -X.SendLoyalty)
    elif t.kind != 2 and rng.random() < hold_chance(s, t.at): return
    if t.kind == 1: close(s, t.at, X.DriveByCloseDays, "trouble"); lose(s, "trouble", 0)
    elif t.kind == 4:
        stolen = int(s.takings * X.StashShare / 100 / (2 if 5 in o.up else 1))
        s.takings -= stolen
        lose(s, "trouble", stolen)
    else:
        security = [u for u in T.racket_up if u.bit in o.up and 1 << u.bit & C.SecurityMask]
        s.cut = (t.at, s.day + X.SabotageCutDays)
        lose(s, "trouble", X.SabotageCutDays * day_income(s, t.at) * X.SabotageCut // 100)
        if security: u = rng.choice(security); o.up.discard(u.bit); lose(s, "trouble", fit_price(t.at, u))
        else: close(s, t.at, X.SabotageCloseDays, "trouble")

def run_crew(s, rng):                                                        # wages, RunRestless
    total = 0
    for c in list(s.crew):
        me, pay = s.crew[c], wage(s, c)
        if s.takings + s.money >= pay:
            total += pay
            s.money -= max(pay - s.takings, 0); s.takings = max(s.takings - pay, 0)
            if me.loyalty < (C.LoyaltyLoyal if base_level(s) >= 2 else C.LoyaltyPaidCap): feel(s, c, 1)
        else:
            feel(s, c, -C.LoyaltyUnpaid)
            if me.loyalty <= C.LoyaltyWalk: del s.crew[c]; continue
        if me.loyalty < C.LoyaltyRestless:
            lose(s, "skim", int(s.takings * C.SkimShare))
            s.takings -= int(s.takings * C.SkimShare)
            if not me.back and rng.random() < C.BetrayChance:
                g = max(G, key=lambda g: s.press[g])
                press(s, g, 25)
                for r in owned(s): s.own[r].weak = s.day + C.WeakDays if R[r].gang == g else s.own[r].weak
                del s.crew[c]
    s.wages.append(total)

def run_jobs(s, rng):                                                        # crew coming back
    for c, me in s.crew.items():
        if not me.back or me.back > s.day: continue
        job, me.back, me.job = me.job, 0, None
        if not job: continue
        if rng.random() * 100 < min(max(100 - job.risk + skill(s, c), 10), 95):
            bank(s, job.pay); s.earned += job.pay; feel(s, c, C.LoyaltyWin)
            s.heat = min(max(s.heat + job.heat, 0), C.HeatMax)
            if job.gang: press(s, job.gang, -C.StashHitPressureDrop); move(s, job.gang, B.StashByCrew)
        else:
            s.heat = min(s.heat + max(job.heat, C.FailedJobHeat), C.HeatMax)
            away(s, c, injury(s)); feel(s, c, -C.LoyaltyHurt)

def run_bosses(s, rng):                                                      # CEBossFeature.RunDay; V answers the same day
    for g in G:
        if s.grudge[g] < B.VendettaReset: s.vend[g] = 0
        elif s.grudge[g] >= B.FuriousGrudge and not s.vend[g] and not in_truce(s, g):
            s.vend[g], cost = 1, grow(B.BloodMoney + B.BloodMoneyPerGrudge * s.grudge[g], scale(s, g))
            if s.steady and s.money >= cost: s.money -= cost; lose(s, "paid", cost); move(s, g, -B.BloodMoneyPaid)
            else: press(s, g, B.VendettaPressure)
        ready = s.day - s.offer[g] >= B.TruceGap and not attacking(s, g) and not in_truce(s, g) and s.grudge[g] < B.TruceMaxGrudge
        if ready and B.TruceMinPressure <= s.press[g] <= B.TruceMaxPressure and rng.random() < B.TruceChance:
            s.offer[g], cost = s.day, grow(B.TruceCost + B.TrucePerPressure * s.press[g], scale(s, g))
            if s.steady and s.money >= cost:
                s.money -= cost; lose(s, "paid", cost); move(s, g, -B.TruceMade)
                s.truce[g], s.press[g] = s.day + B.TruceDays + 1, min(s.press[g], B.TrucePressure)
            else: move(s, g, B.RefusedTruce)
        move(s, g, -B.DailyFall)

def run_day(s, rng):                                                         # RunDays, one day
    s.day += 1
    paid = 0
    for r in s.own:
        got = day_income(s, r)
        if is_open(s, r): paid += got; s.heat += heat_today(s, r)
        else: lose(s, "takeover days" if held(s, r) else s.own[r].why + " days", int(got * fixer(s)))
    paid = int(paid * fixer(s))
    s.takings += paid; s.earned += paid
    s.income.append(paid); s.count.append(len(owned(s)))
    run_crew(s, rng)
    upkeep = sum(grow(u.upkeep, earn_of(r)) for r in owned(s) for u in T.racket_up if u.bit in s.own[r].up and u.upkeep)
    if s.takings + s.money >= upkeep: s.money -= max(upkeep - s.takings, 0); s.takings = max(s.takings - upkeep, 0)
    else:                                                                    # unpaid: the hired guns and turrets are gone
        for r in owned(s): s.own[r].up -= {3, 4}
    s.pocket += outside(s)                                                   # V's own, and what V puts into the outfit
    s.money += outside(s) * s.args.invest // 100; s.pocket -= outside(s) * s.args.invest // 100
    if s.wash and s.day >= s.wash_end: s.clean += s.wash; s.wash = 0; s.when.setdefault("First clean eddie", s.day)       # RunMoney
    for name in [n for n in CLEAN if n in s.power and CLEAN[n][1]]:          # officials and city powers, paid daily
        if s.clean >= clean(s, name)[1]: s.clean -= clean(s, name)[1]
        else: s.power.discard(name); s.heat += 0 if name in POWERS else C.OfficialUnpaidHeat
    decay = C.HeatDecayPerDay + 3 * ("Desk sergeant" in s.power) + (5 in s.hq) + (C.NetrunnerHeatDecay + loyal(s, "static") if "static" in s.crew else 0)
    s.heat = min(max(s.heat - decay, 0), C.HeatMax)
    run_gangs(s, rng); run_raid(s, rng); run_jobs(s, rng); run_bosses(s, rng); run_trouble(s, rng)
    pay_out(s)
    s.heat = int(s.heat + 0.5)                                               # a fact holds whole numbers
    s.loyalty.append(statistics.mean(c.loyalty for c in s.crew.values()) if s.crew else None)
    s.pockets.append(s.pocket); s.scales.append(scale(s))


# ---- what V does -----------------------------------------------------------------------------------------------
def job_worth(c):
    """What the job offered by text brings a crew member in a day, on average, time laid up included."""
    days = pay = 0
    for d in range(200):
        j = max((make_job(d, n, False) for n in range(C.BaseJobsPerDay)), key=lambda j: j.pay)
        win = min(max(100 - j.risk + CREW[c].skill, 10), 95) / 100
        pay, days = pay + win * j.pay, days + j.days + (1 - win) * C.InjuryDays
    return pay / days

WORTH = {c: job_worth(c) for c in CREW}

def options(s):
    """Everything on sale for eddies, as (payback days, price, name, buy). What earns nothing counts as a day's income a tenth."""
    out, cred, day = [], START_CRED + s.args.cred_per_day * s.day, max(sum(day_income(s, r) for r in owned(s)), 1)
    def add(price, gain, name, buy): out.append((price / gain if gain else 10 * price / day, price, name, buy))
    f = fixer(s)
    for r in T.rackets:
        if r.id not in s.own:
            if cred >= r.cred: add(price_of(r.id), income_for(r.id, 1) * f, r.name, lambda r=r: s.own.update({r.id: NS(level=1, up=set(), closed=0, held=0, weak=0, threat=0, siege=0, force=0, why="hit")}))
            continue
        o = s.own[r.id]
        if o.held: continue
        if o.level < C.MaxLevel:
            add(upgrade_cost(r.id, o.level), (income_for(r.id, o.level + 1) - income_for(r.id, o.level)) * f, f"{r.name} level {o.level + 1}", lambda o=o: setattr(o, "level", o.level + 1))
        base = income_for(r.id, o.level) * f
        for u in T.racket_up:
            if u.bit not in o.up: add(fit_price(r.id, u), {7: base * 0.15, 8: base * 0.10}.get(u.bit, 0), f"{r.name}: {u.name}", lambda o=o, u=u: o.up.add(u.bit))
    for u in T.empire_up:
        if u.bit not in s.hq: add(grow(u.price, scale(s)), 0, u.name, lambda u=u: s.hq.add(u.bit))
    wages = sum(wage(s, c) for c in s.crew)
    for c in T.crew:
        if c.id not in s.crew and cred >= c.cred and (wages + wage(s, c.id)) * 5 < day:
            add(grow(c.hire, scale(s)), WORTH[c.id] * scale(s) / (1 + len(s.crew)) - wage(s, c.id), c.name, lambda c=c: s.crew.update({c.id: NS(loyalty=C.LoyaltyStart, back=0, job=None, sour=False)}))
    return sorted(out, key=lambda x: x[:3])

def spend_clean(s):
    daily = sum(clean(s, n)[1] for n in s.power)
    flow = min(s.income[-1], cap(s)) * (100 - wash_cut(fronts(s))) / 100 / C.WashDays                   # what comes out a day
    for name in CLEAN:
        price, upkeep = clean(s, name)
        if name in s.power: continue
        best = max(T.rackets, key=lambda r: (r.id in owned(s) and control(s, r.district) >= 2, r.income)).id
        ready = control(s, R[best].district) >= P.Control if best in s.own else False
        if name in POWERS and (rank(s) < P.Rank or not ready) or name == "HQ step 1" and not ready: continue
        if name in ("HQ step 2", "HQ step 3") and base_level(s) != int(name[-1]) - 1: continue
        if s.clean < price + 4 * (daily + upkeep) or upkeep and daily + upkeep > flow / 2: return
        s.clean -= price
        s.power.add(name); s.when.setdefault(name, s.day)
        if name == "HQ step 1": s.base = best
        return

def act(s, rng):
    if s.args.jobs:                                                          # FinishMyJob: the best-paid ones, always won
        for job in board(s)[:s.args.jobs]:
            bank(s, job.pay + job.pay // 2); s.earned += job.pay + job.pay // 2
            s.heat = min(max(s.heat + job.heat, 0), C.HeatMax)
            if job.gang: press(s, job.gang, -C.StashHitPressureDrop); move(s, job.gang, B.StashByV)
    c, jobs = free(s), board(s)[s.args.jobs:]
    if c and jobs: away(s, c, jobs[0].days, jobs[0])                         # the job offered by text
    if any(control(s, r.district) >= 2 for r in T.rackets) and s.income[-1] * 0.75 / C.WashDays * 20 >= grow(C.BaseCost, scale(s)): s.laundering = True
    if s.laundering and not s.wash and s.takings >= grow(C.WashMin, scale(s)) and s.clean < 2 * max(clean(s, n)[0] for n in CLEAN):      # Wash
        amount = min(s.takings, cap(s))
        s.takings -= amount
        s.wash, s.wash_end = amount - amount * wash_cut(fronts(s)) // 100, s.day + C.WashDays
    if s.takings: bank(s, s.takings); s.takings = 0; s.heat = min(s.heat + C.HeatCollectBump, C.HeatMax)                   # Collect
    spend_clean(s)
    saving = False
    for r in [r for r in s.own if s.own[r].threat or s.own[r].siege and s.own[r].force == 3]:
        cost, g = demand_cost(s.press[R[r].gang], s.grudge[R[r].gang], 6 in s.hq, scale(s, R[r].gang)), R[r].gang
        if s.steady and not held(s, r):
            if s.money >= cost: s.money -= cost; lose(s, "paid", cost); s.own[r].threat = s.own[r].siege = 0; press(s, g, -C.DemandPaidDrop); move(s, g, -B.DemandPaid)
            else: saving = True
    for r in [r for r in s.own if held(s, r)]:
        cost = price_of(r) * (2 + s.own[r].level) // 2                       # BuyBackCost
        if s.steady and s.money >= cost: s.money -= cost; lose(s, "buyback", cost); s.own[r].held = 0; press(s, R[r].gang, -20)
        elif not s.steady and s.day - s.own[r].held >= RETAKE:               # GiveBack
            s.own[r].held = 0; close(s, r, 1, "takeover"); press(s, R[r].gang, -C.RetakePressureDrop); move(s, R[r].gang, B.Retaken)
            s.heat = min(s.heat + 8, C.HeatMax)                              # ReportRetake
        elif s.steady: saving = True
    for c in s.crew:
        if s.steady and s.crew[c].loyalty < NUM["CECrewConfig"].WarnUnder and s.money >= wage(s, c) * C.BonusWages: s.money -= wage(s, c) * C.BonusWages; feel(s, c, C.LoyaltyBonus)
    if s.steady and s.heat >= C.FreezeHeat:                                  # GetBribeCost: only when it is under a tenth of a day
        cost = grow(C.BribeBase + C.BribePerHeat * round(s.heat), scale(s))
        if s.own and s.money >= cost and s.income and cost * 10 < s.income[-1]: s.money -= cost; s.heat -= C.BribeHeatDrop; lose(s, "bribe", cost)
    while not saving:
        # The best that V can pay for now, unless something clearly better is a week's income away.
        shop = options(s)
        pick = next((x for x in shop if x[1] <= s.money), None)
        if not pick or any(x[0] * 1.25 < pick[0] and x[1] - s.money <= 7 * s.income[-1] for x in shop if x[1] > s.money): break
        s.money -= pick[1]; pick[3](); s.when.setdefault(pick[2], s.day)
    if len(s.own) == 21 and all(o.level == C.MaxLevel for o in s.own.values()): s.when.setdefault("Full set", s.day)
    if "Full set" in s.when and len(s.power) == len(CLEAN) and len(s.crew) == 4 and not options(s): s.when.setdefault("Everything", s.day)

def play(args, seed):
    s, rng = new_empire(args), random.Random(seed)
    s.income.append(0); s.wages.append(0); s.count.append(0); s.loyalty.append(None)
    act(s, rng)
    while s.day < args.days:
        run_day(s, rng); act(s, rng)
        s.when.setdefault(RANKS[rank(s)], s.day)
    return s


# ---- the report ------------------------------------------------------------------------------------------------
def spread(values, total):
    """Median (10th-90th percentile); runs that never got there count as later than any day."""
    v = sorted(values) + [None] * (total - len(values))
    show = lambda q: "never" if v[int(q * (total - 1))] is None else f"{v[int(q * (total - 1))]:,.0f}"
    return f"{show(.5)} ({show(.1)}-{show(.9)})"
def table(head, rows): return "\n".join(["| " + " | ".join(head) + " |", "|" + "---|" * len(head)] + ["| " + " | ".join(map(str, r)) + " |" for r in rows]) + "\n"
def when(runs, name): return spread([s.when[name] for s in runs if name in s.when], len(runs))
def stages(runs): return [(name, [(s, d) for s in runs for d in range(1, s.day + 1) if lo <= s.count[d] <= hi])
                          for name, lo, hi in (("1-2 rackets", 1, 2), ("3-7", 3, 7), ("8-14", 8, 14), ("15-21", 15, 21))]
def loss(s, d0, d1, *kinds): return sum(c for d, k, c in s.losses if d0 < d <= d1 and k in kinds)

def loyalty_paths(args, bonuses):
    """Brick on a job of middling risk whenever he is free, paid daily; bonuses: one when he texts that he is unhappy."""
    out, rng = [], random.Random(args.seed)
    for _ in range(args.runs * 5):
        level, back, path = C.LoyaltyStart, 0, []
        for day in range(91):
            level = min(level + 1, max(level, C.LoyaltyPaidCap))
            if day >= back:
                good = 1 if level >= C.LoyaltyLoyal else -1 if level < C.LoyaltyRestless else 0
                won = rng.random() * 100 < 100 - 40 + CREW["brick"].skill + good * C.LoyalSkill
                level, back = (level + C.LoyaltyWin, day + 1) if won else (max(level - C.LoyaltyHurt, 0), day + 1 + C.InjuryDays)
            if bonuses and level < NUM["CECrewConfig"].WarnUnder: level += C.LoyaltyBonus
            path.append(min(level, 100))
        out.append(path)
    return [spread([p[d] for p in out], len(out)) for d in (10, 30, 60, 90)]

def report(args):
    runs, out = [play(args, args.seed * 100003 + n) for n in range(args.runs)], []
    add, n = out.append, len(runs)
    add(f"# Crime Empire, simulated: {args.strategy}\n\n{n} runs of {args.days} days, seed {args.seed}. Street Cred {START_CRED} + {args.cred_per_day:g} a day; {args.jobs} jobs a day "
        f"and {args.fights}% of fights in person; trouble {args.trouble}%; V starts with E${price_of(T.rackets[0].id):,} and takes {args.cut}% of what comes in, paid out every {NUM['CECutConfig'].PayEvery} days. "
        + (f"Outside the empire V plays {args.hours:g} hour(s) a day from level {args.level} (+{args.level_per_day:g} a day), which is E${outside(NS(args=args, day=0)):,} on day 0 and "
           f"E${outside(NS(args=args, day=100)):,} on day 100, and puts {args.invest}% of it into the outfit. " if args.hours or args.outside else "V earns nothing outside the empire. ")
        + "Median (10th-90th percentile).\n")
    add("## Ranks and milestones\n\n" + table(["", "Day"], [(x, when(runs, x)) for x in RANKS[1:] + ["Full set", "Everything"]]))
    add("## Purchases, by day\n\n" + table(["Racket", "Bought", "Level 2", "Level 3"], [(r.name, *(when(runs, r.name + x) for x in ("", " level 2", " level 3"))) for r in T.rackets]))
    add(table(["Crew and empire upgrades", "Bought"], [(x.name, when(runs, x.name)) for x in T.crew + T.empire_up]))
    marks = [d for d in (10, 20, 30, 45, 60, 80, 100, 130, 160, 200, 250, 300) if d <= args.days]
    add("## Income per day\n\n" + table(["Day", "Rackets", "Income (E$)", "Wages (E$)", "The outfit's scale", "V's pocket so far (E$)"],
                                         [(d, *(spread([getattr(s, k)[d] for s in runs], n) for k in ("count", "income", "wages", "scales", "pockets"))) for d in marks]))
    add("## Payback in days\n\nPrice over the income it adds, with no bonus. Upgrades at level 2.\n")
    stock = [next(u for u in T.racket_up if u.bit == b) for b in (7, 8)]
    pay = [[price_of(r.id) / income_for(r.id, 1), *(upgrade_cost(r.id, k) / (income_for(r.id, k + 1) - income_for(r.id, k)) for k in (1, 2)),
            *(fit_price(r.id, u) / (income_for(r.id, 2) * share) for u, share in zip(stock, (0.15, 0.10)))] for r in T.rackets]
    add(table(["Racket", "Price (E$)", "A day at level 1 (E$)", "Buy", "Level 2", "Level 3", "Better stock", "Neon"],
              [(r.name, f"{price_of(r.id):,}", f"{income_for(r.id, 1):,}", *(f"{x:.1f}" for x in p)) for r, p in zip(T.rackets, pay)]
              + [("**Range**", "", "", *(f"{min(c):.1f}-{max(c):.1f}" for c in zip(*pay)))]))
    add("## Costs by stage\n\nShare of racket income. Trouble includes closed days, cut income and lost security; raids, hits and takeovers include closed or lost days.\n")
    rows = []
    for name, days in stages(runs):
        inc, on = sum(s.income[d] for s, d in days) or 1, {id(s): set() for s in runs}
        for s, d in days: on[id(s)].add(d)
        cost = lambda *k: sum(c for s in runs for d, kind, c in s.losses if d in on[id(s)] and kind in k)
        kinds = (("raid", "raid days"), ("hit", "hit days"), ("takeover", "takeover days", "buyback"), ("paid",), ("bribe",), ("trouble", "trouble days"))
        rows.append((name, f"{inc / max(len(days), 1):,.0f}", *(f"{100 * x / inc:.1f}%" for x in (sum(s.wages[d] for s, d in days), *(cost(*k) for k in kinds)))))
    add(table(["Stage", "Income a day", "Wages", "Raids", "Hits", "Takeovers", "Paid to gangs", "Bribes", "Trouble"], rows))
    add("## Raids, hits and takeovers per 30 days\n")
    spans = [(d, d + 30) for d in range(0, min(args.days, 180), 30)]
    add(table(["Days"] + [f"{x} {y}" for x in ("Raids", "Hits", "Takeovers") for y in ("(times)", "(cost, E$)")], [(f"{a + 1}-{b}", *(z for k in ("raid", "hit", "takeover") for z in (
        f"{statistics.mean(sum(kind == k and a < d <= b for d, kind, _ in s.losses) for s in runs):.1f}", spread([loss(s, a, b, k, k + " days", "buyback" if k == "takeover" else k) for s in runs], n)))) for a, b in spans]))
    add("## Loyalty\n\nCrew average in the runs, then one lieutenant on a job whenever free.\n")
    add(table(["", "Day 10", "Day 30", "Day 60", "Day 90"], [("Crew in the runs", *(spread(v, len(v)) if v else "nobody hired" for v in ([s.loyalty[d] for s in runs if s.loyalty[d]] for d in (10, 30, 60, 90)))),
        ("No bonuses", *loyalty_paths(args, False)), ("A bonus at each warning", *loyalty_paths(args, True))]))
    add("In the tables' numbers, which grow with the outfit:\n")
    add(table(["Lieutenant", "Wage", "Bonus", "E$ per loyalty point", "Days of wage for 10 loyalty"], [(c.name, c.wage, c.wage * C.BonusWages, f"{c.wage * C.BonusWages / C.LoyaltyBonus:.0f}", f"{10 * C.BonusWages / C.LoyaltyBonus:.1f}") for c in T.crew]))
    add(f"A check-in in person: +{NUM['CECrewConfig'].CheckIn} a day, free, to {NUM['CECrewConfig'].CheckInCap}.\n")
    add("## Laundering\n\nDays of full batches for each price, by laundering fronts, and when it was bought. Prices and batches in the tables' numbers: both grow with the outfit.\n")
    flows = [wash_cap(k) * (100 - wash_cut(k)) / 100 / C.WashDays for k in (0, 1, 3)]
    add(table(["", "Price", "A day", *(f"{k} fronts (E${f:,.0f} a day)" for k, f in zip((0, 1, 3), flows)), "Bought, day", "Days after the first clean eddie", "Daily cost, share of income then"],
              [(name, f"{p:,}", f"{u:,}", *(f"{p / f:.1f}" for f in flows), when(runs, name), spread([s.when[name] - s.when["First clean eddie"] for s in runs if name in s.when], n),
                f"{100 * statistics.median([u / max(s.income[s.when[name]], 1) for s in runs if name in s.when] or [0]):.1f}%") for name, (p, u) in CLEAN.items()]))
    first = [min(s.when[p] for p in POWERS if p in s.when) - s.when["HQ step 1"] for s in runs if any(p in s.when for p in POWERS) and "HQ step 1" in s.when]
    add(f"First clean eddie: day {when(runs, 'First clean eddie')}. First city power: {spread(first, n)} days after the headquarters' first step.\n")
    add("## Trouble, by its setting\n\nShare of racket income lost to it.\n")
    rows = []
    for percent in (50, 100, 200):
        more = runs if percent == args.trouble else [play(argparse.Namespace(**{**vars(args), "trouble": percent}), args.seed * 100003 + k) for k in range(n)]
        cells = []
        for _, days in stages(more):
            on, inc = {(id(s), d) for s, d in days}, sum(s.income[d] for s, d in days) or 1
            lost = sum(c for s in more for d, k, c in s.losses if k.startswith("trouble") and (id(s), d) in on)
            cells.append(f"{100 * lost / inc:.1f}% (E${lost / max(len(days), 1):,.0f} a day)")
        rows.append((f"{percent}%", *cells))
    add(table(["Setting", "1-2 rackets", "3-7", "8-14", "15-21"], rows))
    add("## Price of a demand (the tables' numbers)\n\n" + table(["Pressure", "Grudge 0", "Grudge 50", "Grudge 100"], [(p, *(f"{demand_cost(p, g):,}" for g in (0, 50, 100))) for p in (65, 75, 100)]))
    return "\n".join(out)


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--check", action="store_true", help="list the numbers the model uses; exit 1 if one is missing")
    ap.add_argument("--strategy", choices=("steady", "greedy"), default="steady")
    ap.add_argument("--runs", type=int, default=100)
    ap.add_argument("--seed", type=int, default=1)
    ap.add_argument("--days", type=int, default=300)
    ap.add_argument("--cred-per-day", type=float, default=1.0, help="the mod grants no Street Cred; this is an assumption")
    ap.add_argument("--outside", type=int, default=0, help="more eddies a day V earns elsewhere, the same every day")
    ap.add_argument("--hours", type=float, default=1.0, help="hours of ordinary play (gigs, loot) per day of the empire; 0: V lives off the empire")
    ap.add_argument("--level", type=int, default=10, help="V's level on day 0")
    ap.add_argument("--level-per-day", type=float, default=0.5)
    ap.add_argument("--invest", type=int, default=50, help="percent of that outside income V puts into the outfit")
    ap.add_argument("--jobs", type=int, default=0, help="jobs a day V does in person")
    ap.add_argument("--fights", type=int, default=0, help="percent of attacks and troubles V fights and wins in person")
    ap.add_argument("--hands-on", action="store_true", help="the same as --jobs 1 --fights 50")
    ap.add_argument("--trouble", type=int, default=100, help="the Trouble setting, percent")
    ap.add_argument("--cut", type=int, default=10, help="percent of what comes in that V takes (5, 10, 20 or 35 in the game)")
    ap.add_argument("--flat", action="store_true", help="the tables' own numbers, without what they grow into")
    ap.add_argument("--out", type=Path, help="write the report here instead of printing it")
    args = ap.parse_args()
    if args.hands_on: args.jobs, args.fights = 1, 50
    global FLAT
    FLAT = args.flat
    if args.days < 90: ap.error("--days: at least 90, the report looks that far")
    if args.check:
        for cls in USED: print("\n".join(f"{cls}.{n} = {v}" for n, v in vars(NUM[cls]).items()))
        for name, rows in vars(T).items(): print(f"table {name}: {len(rows)}")
    if PROBLEMS: sys.exit("\n".join(PROBLEMS))
    if args.check: return
    text = report(args)
    if args.out: args.out.write_text(text, encoding="utf-8")
    else: sys.stdout.reconfigure(encoding="utf-8"); print(text)


if __name__ == "__main__":
    main()
