import sys, collections, math
sys.path.insert(0, r'C:\Users\Chris\.claude\jobs\c399696b\tmp\gangs')
from lib import *
d = sys.argv[1]
rec = records(); spots, areas, sp, reg, st = load(d)
print('spots', len(spots), 'areas', len(areas), 'spawners', len(sp), 'registry', len(reg), dict(st))
c = collections.Counter()
for i, it in reg.items(): c['registry has area' if i in areas else 'registry without area'] += 1
for i in areas: c['area in registry' if i in reg else 'area without registry'] += 1
print(dict(c))
m = collections.Counter(); kinds = collections.Counter(); modes = collections.Counter()
for i, it in reg.items():
    a = areas.get(i); init = {x['e']: x for x in it['init']}
    for e in it['entries'] or []:
        r = rec.get(e['rec']); kinds[(r or {}).get('class', 'missing')] += 1
        x = init.get(e['n']); modes[('no init' if x is None else 'on' if x['on'] else 'off', len(e['phases']) > 1)] += 1
        if a:
            for ae in a['data']:
                if ae['n'] == e['n']:
                    for p in ae['ph']:
                        for t in p['tp']:
                            for s in t['ids']: m['spot found' if s in spots else 'spot missing'] += 1
print(dict(m), dict(kinds), dict(modes))
q = collections.Counter()
for s in sp: q[(rec.get(s['rec'], {}).get('class', 'missing'), s['vehicle'], s['start'])] += 1
print('spawners (class,isVehicle,onStart)', dict(q))
for nm, cx, cy, r0 in (('Lizzies', -1198, 1570, 60), ('All Foods', None, None, 0)):
    res = collections.Counter(); ex = []
    for i, it in reg.items():
        a = areas.get(i)
        if not a: continue
        near = (math.dist(a['pos'][:2], (cx, cy)) < r0) if cx else ('food' in (a['path'] + str(it['set'])).lower())
        if near:
            for e in it['entries'] or []:
                r = rec.get(e['rec'], {}); res[r.get('affiliation')] += 1; ex.append((it['set'], a['path'][-70:], r.get('name'), [round(v) for v in a['pos']]))
    print(nm, dict(res)); [print('   ', x) for x in ex[:25]]
