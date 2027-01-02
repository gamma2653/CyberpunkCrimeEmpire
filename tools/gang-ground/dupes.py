import sys, collections, csv, re
B = r'C:\Users\Chris\.claude\jobs\c399696b\tmp\gangs'
C = collections.Counter
o = list(csv.DictReader(open(B + r'\gang_npcs.csv', encoding='utf-8')))
s = [x for x in o if x['kind'] in ('street', 'scanner') and x['peak'] == '1']
by = collections.defaultdict(list); [by[(x['x'], x['y'], x['z'])].append(x) for x in s]
d = [v for v in by.values() if len(v) > 1]
print('people on shared positions', sum(map(len, d)), 'extra', sum(len(v) - 1 for v in d))
print('by source', C((v[0]['position_from'], 'same community' if len({x['community'] for x in v}) == 1 else 'different communities', 'same gang' if len({x['affiliation'] for x in v}) == 1 else 'different gangs') for v in d for _ in v[1:]))
for v in [v for v in d if len({x['community'] for x in v}) > 1][:12]: print([(x['community'][-5:], x['entry'], x['affiliation'], x['path'][-60:]) for x in v][:4])
print('--- same community, spot');
for v in [v for v in d if len({x['community'] for x in v}) == 1 and v[0]['position_from'] == 'spot'][::40]: print([(x['entry'], x['record'][10:], x['path'][-60:]) for x in v][:5])
print('community sizes', sorted(C(x['community'] for x in s).values())[-15:])
big = C(x['community'] for x in s).most_common(6)
for c, n in big: v = [x for x in s if x['community'] == c]; print(n, C(x['affiliation'] for x in v), v[0]['path'][-90:], v[0]['neighbourhood'])
fam = C();
for x in s:
    t = re.findall(r'/(ce|de|cs|ma|cz|we|wst|mws|dt)_', x['path']); fam[(t[0] if t else re.sub(r'\d+', 'N', '/'.join(x['path'].split('/')[-3:-1])))] += 1
print(fam.most_common(45))
ev = C()
for x in s:
    m = re.search(r'/(ce_\w+?)/', x['path'] + '/'); t = re.search(r'(easy|medium|hard)', x['path'])
    if m and t: ev[(m.group(1), t.group(1))] += 1
k = collections.defaultdict(dict); [k[a].__setitem__(b, n) for (a, b), n in ev.items()]
print('encounters with several difficulty tiers:', sum(len(v) > 1 for v in k.values()), 'of', len(k), list((a, v) for a, v in k.items() if len(v) > 1)[:8])
print('variant off', C((x['kind'], x['path'].split('/')[2] if x['path'].count('/') > 2 else '') for x in o if x['default_off_variant'] == '1'))
