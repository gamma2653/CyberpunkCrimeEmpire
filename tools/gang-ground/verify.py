import csv, collections, re, sys, math, io, contextlib
B = r'C:\Users\Chris\.claude\jobs\c399696b\tmp\gangs'; sys.path.insert(0, B); C = collections.Counter
with contextlib.redirect_stdout(io.StringIO()): import merge
L = [(m[1], float(m[2]), float(m[3])) for l in open(r'E:\Projects\Personal\CyberpunkCrimeEmpire\mod\r6\scripts\CrimeEmpire\Territory.reds', encoding='utf-8') for m in [re.search(r'Equals\(id, "(\w+)"\) \{ return new Vector4\(([-\d.]+), ([-\d.]+)', l)] if m]
for n, x, y in L: print(n, merge.where((x, y))[0], [q['node'] for q in merge.polys if merge.inside((x, y), q['pts'])])
g = merge.g; print('waterfront, all gang rows', C((o['affiliation'], o['kind'], o['peak']) for o in g if o['neighbourhood'] == 'ArasakaWaterfront'))
W = {'tyger': 'TygerClaws', 'valentino': 'Valentinos', 'sixthstreet': 'SixthStreet', 'animals': 'Animals', 'voodoo': 'VoodooBoys', 'kurtz': 'Barghest', 'maelstrom': 'Maelstrom', 'mox': 'TheMox', 'scav': 'Scavengers', 'wraith': 'Wraiths', 'aldecaldo': 'Aldecaldos'}
mm = C(); ok = 0; none = C()
for o in merge.out:
    if o['counted'] != 1: continue
    w = {v for k, v in W.items() if k in o['record'].lower()}
    if not w: none[o['affiliation']] += o['affiliation'] in merge.GANG
    elif o['affiliation'] in w: ok += 1
    else: mm[(o['record'][10:60], o['affiliation'])] += 1
print('name agrees', ok, 'disagrees', sum(mm.values()), mm.most_common(12), 'no gang in name', none)
for a in ('73499247644', '67404662335', '67757323945', '100283955808', '74838576472'): print(a, [r['name'] for r in merge.rec.values() if r['affiliation'] == a][:5])
print('scrappers in record names/affiliations:', [r['name'] for r in merge.rec.values() if 'scrapper' in (r['name'] + r['affiliation']).lower()][:5])
print('missing records', C(e['rec'] for it in merge.reg.values() for e in it['entries'] or [] if e['rec'] not in merge.rec).most_common(5))
tot = C(o['kind'] for o in g); print(tot, 'rows', len(g), 'counted', sum(o['counted'] for o in g))
cr = sum(it['crowdEntries'] for it in merge.reg.values()); print('crowd entries', cr, 'crowd communities', sum(it['crowd'] for it in merge.reg.values()))
ex = C((o['neighbourhood'], o['affiliation']) for o in g if o['kind'] == 'courier_ambush'); print('courier', ex.most_common(8))
