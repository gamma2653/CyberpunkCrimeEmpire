import csv, collections, math, re
B = r'C:\Users\Chris\.claude\jobs\c399696b\tmp\gangs'; C = collections.Counter
o = [x for x in csv.DictReader(open(B + r'\gang_npcs.csv', encoding='utf-8'))]
for x in o: x['p'] = (float(x['x']), float(x['y']), float(x['z']))
s = [x for x in o if x['counted'] == '1']
GS = ['TygerClaws','Valentinos','SixthStreet','Animals','VoodooBoys','Barghest','Maelstrom','TheMox','Scavengers','Wraiths','Aldecaldos','Scrappers']
def tab(rows, key):
    t = collections.defaultdict(C)
    for x in rows: t[key(x)][x['affiliation']] += 1
    return t
S = tab([x for x in s if x['kind'] != 'gig'], lambda x: x['neighbourhood']); K = tab([x for x in s if x['kind'] == 'gig'], lambda x: x['neighbourhood'])
print('street+scanner (+gig)'); print('hood|' + '|'.join(GS))
for h in sorted(set(S) | set(K)): print(h + '|' + '|'.join((str(S[h][g]) + (f'+{K[h][g]}' if K[h][g] else '')) if S[h][g] or K[h][g] else '.' for g in GS) + f'|{sum(S[h].values())}+{sum(K[h].values())}')
print('total', C(x['affiliation'] for x in s if x['kind'] != 'gig'), C(x['affiliation'] for x in s if x['kind'] == 'gig'))
B2 = tab([x for x in s if 'Badlands' in x['neighbourhood'] and x['kind'] != 'gig'], lambda x: (x['neighbourhood'], x['badlands_area'])); print('badlands areas'); [print('  ', k, dict(v)) for k, v in sorted(B2.items())]
L = []
for l in open(r'E:\Projects\Personal\CyberpunkCrimeEmpire\mod\r6\scripts\CrimeEmpire\Territory.reds', encoding='utf-8'):
    m = re.search(r'Equals\(id, "(\w+)"\) \{ return new Vector4\(([-\d.]+), ([-\d.]+), ([-\d.]+)', l)
    if m: L.append((m[1], float(m[2]), float(m[3]), float(m[4])))
print('addresses (horizontal distance; street+scanner / gigs)')
for n, x, y, z in L:
    r = []
    for R in (150, 300):
        v = [q for q in s if math.dist(q['p'][:2], (x, y)) <= R]
        r.append(' '.join(f'{a} {b}' for a, b in C(q['affiliation'] for q in v if q['kind'] != 'gig').most_common()) + ' / ' + (' '.join(f'{a} {b}' for a, b in C(q['affiliation'] for q in v if q['kind'] == 'gig').most_common()) or '-'))
    print(f'{n}|{r[0]}|{r[1]}')
for g in ('TheMox', 'Scavengers', 'Maelstrom', 'Scrappers'):
    v = [x for x in s if x['affiliation'] == g]; used = set(); print('==', g, len(v))
    for _ in range(9):
        best = max((x for i, x in enumerate(v) if i not in used), key=lambda a: sum(math.dist(a['p'], b['p']) < 75 for j, b in enumerate(v) if j not in used), default=None)
        if not best: break
        m = [j for j, b in enumerate(v) if j not in used and math.dist(best['p'], b['p']) < 75]; used |= set(m)
        oth = C(q['affiliation'] for q in s if math.dist(q['p'], best['p']) < 75)
        cx = sorted(v[j]['p'][0] for j in m)[len(m)//2]
        print('  ', len(m), best['p'], best['neighbourhood'], best['badlands_area'], dict(oth), dict(C(v[j]['kind'] for j in m)), C('/'.join(v[j]['path'].split('/')[2:6])[:100] for j in m).most_common(2))
for h, cx, cy in (('All Foods', -842, 2196), ('Lizzies', -1198, 1570), ('Totentanz', -1743, 2249)):
    print(h, C((x['affiliation'], x['kind'], x['counted']) for x in o if math.dist(x['p'][:2], (cx, cy)) < 110))
for g in ('Aldecaldos','Wraiths','TheMox'): print(g, C((x['kind'], x['neighbourhood']) for x in s if x['affiliation'] == g).most_common(8))
q = [x for x in s if x['path'] == '0']; print('counted without any path', len(q), C((x['neighbourhood'], x['affiliation']) for x in q).most_common(12))
print('counted at area centre', sum(x['position_from'] == 'area centre' for x in s))
f = [x for x in csv.DictReader(open(B + r'\other_faction_npcs.csv', encoding='utf-8')) if x['counted'] == '1']
t = tab(f, lambda x: x['neighbourhood']); print('other factions'); [print('  ', h, dict(c.most_common(5))) for h, c in sorted(t.items())]

