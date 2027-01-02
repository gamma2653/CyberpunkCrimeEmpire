"""Joins the scanner's TSV parts into placed people. Used by merge.py and check.py."""
import csv, json, glob, os, collections
B = r'C:\Users\Chris\.claude\jobs\c399696b\tmp\gangs'

def rows(path):
    with open(path, encoding='utf-8-sig', newline='') as f:
        for l in f:
            yield l.rstrip('\r\n').split('\t')

def parts(d, name):
    for p in sorted(glob.glob(os.path.join(d, name + '_*.tsv'))):
        yield from rows(p)

def records():
    it = rows(B + r'\records.tsv'); h = next(it)
    return {r[0]: dict(zip(h, r)) for r in it}

def default_off():
    """(sector, variant range index) -> variant names, for variants the game leaves off until something enables them."""
    off = collections.defaultdict(list)
    for sec, j in rows(B + r'\blocks.tsv.variants'):
        v = json.loads(j)
        if v['EnabledByDefault'] != 'True':
            off[(short(sec), int(v['RangeIndex']))].append(v['Name'])
    return off

def short(n): return n.replace('base\\worlds\\03_night_city\\_compiled\\default\\', '')

def active():
    return {short(r[2]) for r in rows(B + r'\blocks.tsv')}

# columns shared by spawner/commarea/spot/location: sector idx variant category id q u qname x y z name ...
def load(d):
    act = active(); off = default_off(); stats = collections.Counter()
    spots = {}; areas = {}; spawners = []; reg = {}
    for r in parts(d, 'spot'):
        if r[0] not in act: stats['spot in sector not in block list'] += 1; continue
        if r[5] == '0': stats['spot without global id'] += 1; continue
        if r[5] in spots: stats['spot id seen twice'] += 1; continue
        spots[r[5]] = (float(r[8]), float(r[9]), float(r[10]), r[0], (r[0], int(r[2])) in off, r[7], r[3])
    for r in parts(d, 'commarea'):
        if r[0] not in act: stats['area in sector not in block list'] += 1; continue
        if r[12] in areas: stats['area id seen twice'] += 1; continue
        areas[r[12]] = dict(pos=(float(r[8]), float(r[9]), float(r[10])), sector=r[0], off=(r[0], int(r[2])) in off, path=r[7], name=r[11], cat=r[3], data=json.loads(r[14]) or [])
    for r in parts(d, 'spawner'):
        if r[0] not in act: stats['spawner in sector not in block list'] += 1; continue
        spawners.append(dict(pos=(float(r[8]), float(r[9]), float(r[10])), sector=r[0], off=(r[0], int(r[2])) in off, path=r[7], name=r[11], cat=r[3], rec=r[12], app=r[13], start=r[14] == 'True', vehicle=r[16] == 'True', gid=r[5]))
    for sec, j in parts(d, 'registry'):
        it = json.loads(j)
        if it['id'] in reg: stats['community id seen twice'] += 1; continue
        it['sector'] = sec; reg[it['id']] = it
    return spots, areas, spawners, reg, stats
