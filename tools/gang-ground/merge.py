"""parts/*.tsv + locpart + records.tsv -> gang_npcs.csv (one row per placed gang-affiliated character) and stats."""
import sys, collections, re, math, csv, json
sys.path.insert(0, r'C:\Users\Chris\.claude\jobs\c399696b\tmp\gangs')
from lib import *
C = collections.Counter
rec = records(); spots, areas, sp, reg, st = load(B + r'\parts')
SKIP = {'', 'Unaffiliated', 'Civilian', 'Unknown', 'Invalid', 'Count', 'UnaffiliatedCorpo', 'CityCouncil', 'News54', '0'}
GANG = {'TygerClaws','Valentinos','SixthStreet','Animals','VoodooBoys','Barghest','Maelstrom','TheMox','Scavengers','Wraiths','Aldecaldos',
        'MaelstromAndroid','ScavengersAndroid','SixthStreetAndroid','WraithsAndroid'}

# Scrappers have no affiliation of their own in TweakDB (their records say Unaffiliated), so they are told by record name
for r in rec.values():
    if r['class'] == 'Character' and 'scrapper' in r['name'].lower(): r['affiliation'] = 'Scrappers'
GANG.add('Scrappers')
hidden = C()
# ---------- real district boundaries (worldLocationAreaNode outlines)
polys = []
for r in rows(B + r'\locpart\location_00.tsv'):
    if r[13] != 'worldLocationAreaNode': continue
    d = rec.get(r[12]); pts = [tuple(map(float, p.split(','))) for p in r[16].split()]
    if not d or len(pts) < 3: continue
    a = abs(sum(pts[i][0] * pts[i - 1][1] - pts[i - 1][0] * pts[i][1] for i in range(len(pts)))) / 2
    polys.append(dict(node=r[11].strip('{}'), name=d['name'].replace('Districts.', ''), parent=d['districtParent'], pts=pts, area=a))
OLD = {'combat_zone_loc_area', 'west_wind_estate_loc_area', 'coastview_loc_area', 'dogtown_loc_area_map'}   # pre-2.0 variants / map-only copy
HOOD = {'Northside','Kabuki','LittleChina','ArasakaWaterfront','JapanTown','CharterHill','NorthOaks','VistaDelRey','Glen','Wellsprings','RanchoCoronado','Arroyo','Coastview','WestWindEstate','Downtown','CorpoPlaza','Dogtown'}
def inside(p, pts):
    x, y = p[:2]; c = False
    for i in range(len(pts)):
        (x1, y1), (x2, y2) = pts[i][:2], pts[i - 1][:2]
        if (y1 > y) != (y2 > y) and x < (x2 - x1) * (y - y1) / (y2 - y1) + x1: c = not c
    return c
ovl = C()
def where(p):
    h = [q for q in polys if q['node'] not in OLD and inside(p, q['pts'])]
    city = sorted({(q['area'], q['name']) for q in h if q['name'] in HOOD})
    bad = sorted((q['area'], q['name']) for q in h if q['parent'] == 'Badlands')
    if len({n for _, n in city}) > 1: ovl[tuple(n for _, n in city)] += 1
    if city: return city[0][1], ''
    if bad: return 'Badlands', bad[0][1]
    if any(q['name'] == 'CityCenter' for q in h): return 'CityCenter (other)', ''
    return 'outside all areas', ''
PATHHOOD = [('kabuki','Kabuki'),('little_china','LittleChina'),('northside','Northside'),('arasaka_waterfront','ArasakaWaterfront'),('japan_town','JapanTown'),('charter_hill','CharterHill'),('north_oaks','NorthOaks'),('vista_del_rey','VistaDelRey'),('/glen','Glen'),('wellsprings','Wellsprings'),('rancho_coronado','RanchoCoronado'),('arroyo','Arroyo'),('coastview','Coastview'),('west_wind','WestWindEstate'),('downtown','Downtown'),('corpo_plaza','CorpoPlaza'),('combat_zone','Dogtown')]
def pathhood(q):
    for k, v in PATHHOOD:
        if k in q.split('/loc_')[0]: return v
    m = re.match(r'\$/03_night_city/#?(ne|nw|se|sw)\d*/', q)
    return 'Badlands-' + m.group(1) if m else ''

def clean(p): return re.sub(r'_prefab[A-Z0-9]{7}', '', p).replace('#', '').replace('{', '').replace('}', '')
def kind(q, r, entry, apps):
    n = r['name'].replace('Character.', ''); last = q.rsplit('/', 1)[-1]; low = (n + ' ' + entry).lower()
    if r['charType'] != 'NPCType.Human': return 'machine'
    if 'citizen' in n.lower(): return 'nomad_civilian'
    if re.search(r'(^|[_ ])(dead|corpse)|_dead|corpse', low) or re.search(r'dead|corpse', ' '.join(apps).lower()): return 'dead'
    if re.search(r'handcuffed|hostage|prisoner|(^|[_ ])victim', low): return 'captive_or_victim'
    if 'service_points' in q or re.search(r'foodshop|ripdoc|gunsmith|_melee_\d+$|_guns_\d+$|cloth|junk|barman|bartender|vendor', low): return 'vendor'
    if 'holocall' in q: return 'quest'
    if re.search(r'/(loc_)?sa_', q) or n.startswith('sa_ep1'): return 'courier_ambush'
    if 'questdesign' in q or re.search(r'/(q|sq|mq)\d{3}\w*_pr(_|/|$)|_lizzies_q\d', q) or re.match(r'(q|sq|mq|ep1_mq)\d{3}', last): return 'quest'
    if re.search(r'/(loc_)?sts_|st?r?eetstory', q) or n.startswith('sts_'): return 'gig'
    if re.search(r'/(loc_)?(q|sq|mq)\d{3}', q): return 'street' if 'openworld' in q and not re.search('redalert|quest/', q) else 'quest'
    if re.match(r'(q|sq|mq)\d{3}', n): return 'quest'
    if re.search(r'/(loc_)?ma_', q) or n.startswith('ma_'): return 'scanner'
    return 'street'

H = {'Midnight': 0, 'Morning': 6, 'Day': 10, 'Evening': 18, 'Night': 22}
def hour(h):
    if h in H: return H[h]
    m = re.match(r'_?(\d+)', h); return int(m.group(1)) % 24 if m else 10

out = []; res = C(); off = default_off()
def add(pos, recid, r, k, hood, sub, src, **kw):
    out.append(dict(x=pos[0], y=pos[1], z=pos[2], record_hash=recid, record=r['name'], affiliation=r['affiliation'], kind=k, neighbourhood=hood, badlands_area=sub, source_file=src, **kw))
for i, it in reg.items():
    a = areas.get(i); es = []
    for e in it['entries'] or []:
        r = rec.get(e['rec'])
        if not r: res['entry with record not in TweakDB'] += 1; continue
        if r['class'] != 'Character': res['vehicle entries skipped'] += 1; continue
        if r['affiliation'] in SKIP and re.search('tyger|valentino|sixth|6th|animals|voodoo|kurtz|barghest|maelstrom|mox|scav|wraith|aldecaldo|gang|goon|thug', r['name'].lower()): hidden[(r['name'][10:], r['affiliation'])] += 1
        if r['affiliation'] in SKIP: res['entries of no faction skipped'] += 1; continue
        es.append((e, r))
    if not es: continue
    if not a:
        for e, r in es: res['gang entry without placed area' if r['affiliation'] in GANG else 'other faction entry without placed area'] += 1
        continue
    byname = {ae['n']: ae for ae in a['data']}; init = {x['e']: x for x in it['init']}
    allp = [spots[s][5] for ae in a['data'] for p in ae['ph'] for t in p['tp'] for s in t['ids'] if s in spots and spots[s][5] != '0']
    comm = []
    for e, r in es:
        want = init.get(e['n'], {}).get('p'); ph = next((p for p in e['phases'] if p['n'] == want and p['tps']), None)
        ph = ph if ph and max(t['q'] for t in ph['tps']) else max((p for p in e['phases'] if p['tps']), key=lambda p: max(t['q'] for t in p['tps']), default=None)
        if not ph or not max(t['q'] for t in ph['tps']): res['entry with quantity 0'] += 1; continue
        aph = next((p for p in byname.get(e['n'], {}).get('ph', []) if p['n'] == ph['n']), None)
        per = []
        for j, t in enumerate(ph['tps']):
            ids = aph['tp'][j]['ids'] if aph and j < len(aph['tp']) else []
            per.append((hour(t['h']), t['q'], [s for s in ids if s in spots], len(ids)))
        per.sort(key=lambda t: t[0]); comm.append((e, r, ph, per))
    def at(per, h):
        l = [t for t in per if t[0] <= h]; return l[-1] if l else per[-1]
    if not comm: continue
    best = max(range(24), key=lambda h: (sum(at(c[3], h)[1] for c in comm), h == 12))
    for e, r, ph, per in comm:
        cur = at(per, best); shown = cur[1] > 0; use = cur if shown else max(per, key=lambda t: t[1])
        ids = use[2]; path = next((spots[s][5] for s in ids if spots[s][5] != '0'), a['path'] if a['path'] != '0' else (allp[0] if allp else '0'))
        q = clean(path); k = kind(q, r, e['n'], ph['app'])
        for j in range(use[1]):
            if ids: s = spots[ids[j % len(ids)]]; pos, src, how, voff = s[:3], s[3], 'spot', s[4]
            elif a['pos'] != (0, 0, 0): pos, src, how, voff = a['pos'], a['sector'], 'area centre', a['off']
            else: res['gang person without position' if r['affiliation'] in GANG else 'other faction person without position'] += 1; continue
            hood, sub = where(pos)
            add(pos, e['rec'], r, k, hood, sub, src, peak=int(shown), position_from=how, default_off_variant=int(voff), community=i, entry=e['n'], path=q, path_hood=pathhood(q), shared_spot=int(j >= len(ids) > 0))
for s in sp:
    r = rec.get(s['rec'])
    if not r: res['spawner record not in TweakDB'] += 1; continue
    if r['class'] != 'Character' or r['affiliation'] in SKIP: res['spawner vehicles/no faction skipped'] += 1; continue
    q = clean(s['path']); hood, sub = where(s['pos'])
    add(s['pos'], s['rec'], r, 'quest' if s['cat'] == 'Quest' else kind(q, r, s['name'], [s['app']]), hood, sub, s['sector'], peak=1, position_from='spawner', default_off_variant=int(s['off']), community='', entry=s['name'], path=q, path_hood=pathhood(q), shared_spot=0)

# northern / southern Badlands: by the map tile the designers filed the place under, else by the nearest placed person that has one
ref = [(o['x'], o['y'], o['path_hood'][-2:]) for o in out if o['path_hood'].startswith('Badlands')]
for o in out:
    if o['neighbourhood'] in ('Badlands', 'outside all areas'):
        t = o['path_hood'][-2:] if o['path_hood'].startswith('Badlands') else (min(ref, key=lambda p: (p[0] - o['x'])**2 + (p[1] - o['y'])**2)[2] if o['neighbourhood'] == 'Badlands' else '')
        if t and o['neighbourhood'] == 'outside all areas': o['badlands_area'] = 'outside drawn areas'
        if t: o['neighbourhood'] = 'NorthBadlands' if t[0] == 'n' else 'SouthBadlands'
# several communities can share the very same spots: before/after-quest versions of one place. Of each such group count, per gang, only the largest.
CNT = ('street', 'scanner', 'gig'); par = {}
def find(x):
    while par.setdefault(x, x) != x: x = par[x]
    return x
byspot = collections.defaultdict(set)
for o in out:
    if o['kind'] in CNT and o['position_from'] == 'spot': byspot[(o['x'], o['y'], o['z'])].add(o['community'])
for v in byspot.values():
    v = sorted(v)
    for x in v[1:]: par[find(x)] = find(v[0])
size = C((o['community'], o['affiliation']) for o in out if o['kind'] in CNT and o['peak'])
bestc = {}
for (c, af), n in sorted(size.items()):
    k = (find(c), af)
    if c and (k not in bestc or n > size[(bestc[k], af)]): bestc[k] = c
for o in out:
    alt = o['default_off_variant'] or re.search('loc_quest_totentanz|post_quest', o['path'] + o['entry']) or (o['community'] and bestc.get((find(o['community']), o['affiliation']), o['community']) != o['community'])
    o['alternate'] = int(bool(alt)); o['counted'] = int(o['kind'] in CNT and o['peak'] == 1 and not alt)
F = ['counted','alternate','x','y','z','record_hash','record','affiliation','kind','neighbourhood','badlands_area','peak','position_from','default_off_variant','shared_spot','path_hood','community','entry','path','source_file']
for fn, sel in (('gang_npcs.csv', lambda o: o['affiliation'] in GANG), ('other_faction_npcs.csv', lambda o: o['affiliation'] not in GANG)):
    with open(B + '\\' + fn, 'w', newline='', encoding='utf-8') as f:
        w = csv.DictWriter(f, F); w.writeheader(); [w.writerow(o) for o in out if sel(o)]
g = [o for o in out if o['affiliation'] in GANG]
print('load', dict(st)); print('unresolved', dict(res)); print('gang rows', len(g), 'other', len(out) - len(g))
print('kinds', C(o['kind'] for o in g)); print('peak', C(o['peak'] for o in g), 'pos', C(o['position_from'] for o in g), 'varoff', C(o['default_off_variant'] for o in g), 'shared', C(o['shared_spot'] for o in g))
print('counted', C((o['kind'], o['counted']) for o in g if o['kind'] in CNT), 'alternates dropped', C(o['affiliation'] for o in g if o['kind'] in CNT and o['alternate']))
print('overlaps', ovl.most_common(12))
m = C(); mm = C()
for o in g:
    if o['path_hood'] and o['kind'] in ('street', 'scanner', 'gig'):
        ok = o['path_hood'] == o['neighbourhood'] or (o['path_hood'].startswith('Badlands') and 'Badlands' in o['neighbourhood']); m[ok] += 1
        if not ok: mm[(o['path_hood'], o['neighbourhood'])] += 1
print('boundary vs designer folder', dict(m), mm.most_common(25))
ys = collections.defaultdict(list); [ys[p[2]].append(p[1]) for p in ref]; print({k: (min(v), sorted(v)[len(v) // 2], max(v)) for k, v in ys.items()})
print('same spot used twice (street+scanner, peak):', sum(n - 1 for n in C((o['x'], o['y'], o['z']) for o in g if o['kind'] in ('street', 'scanner') and o['peak']).values() if n > 1))


print('no-faction records with a gang-like name', sum(hidden.values()), hidden.most_common(25))

