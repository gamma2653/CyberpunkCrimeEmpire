import re,json,collections,csv,math,sys
t=sys.argv[1];G=sys.argv[2]
src=open(t+r'\sites.py').read().split("print('--known')")[0]
sys.argv=[t,t,G]; exec(src)
V=collections.defaultdict(dict)
for l in open(t+r'\blocks.tsv.variants',encoding='utf-8'):
    a,b=l.rstrip('\n').split('\t'); j=json.loads(b); V[a.replace('base\\worlds\\03_night_city\\_compiled\\default\\','')].setdefault(j['RangeIndex'],[]).append((j['Name'],j['EnabledByDefault'],j['NodeRef'].rsplit('/',1)[-1]))
sec=[r for r in rows]
i=0
byk={}
for r in rows: byk[(r[1],r[4],re.sub('[{}]','',r[3]))]=r[9]
# zones carry path,name; recover sector through first point match
def secof(z):
    for r in rows:
        if r[6] and r[1]==z['path'] and re.sub('[{}]','',r[3]) in(z['name'],) and r[6].startswith(','.join(('%.3f'%z['P'][0][0]).rstrip('0').rstrip('.').split())): return r[9]
for z in Z:
    z['sec']=secof(z); z['v']=V.get(z['sec'] or '',{}).get(z['var'],[]) if z['var']!='0' else []
    z['off']=any(x[1]=='False' for x in z['v'])
    if not z['en'] or z['off']: z['stand']=False
print('variant zones'); 
for z in Z:
    if z['v'] and z['kind']=='none': print('  ',z['name'],z['cat'],z['v'])
print(collections.Counter((z['kind'],z['stand']) for z in Z))
print('STANDING',sorted(f"{z['name']}@{z['P'][0][0]:.0f},{z['P'][0][1]:.0f}" for z in Z if z['stand'] and z['kind']=='none'))
with open(t+r'\safe_zones.csv','w',newline='',encoding='utf-8') as f:
    w=csv.writer(f); w.writerow('effect,on_by_default,source,name,sector_category,z_bottom,z_top,outline_xy,variant,path'.split(','))
    for z in Z: w.writerow([{'none':'no_weapon','lowered':'weapon_lowered'}[z['kind']],int(z['stand']),z['src'],z['name'],z['cat'],round(z['z0'],2),round(z['z1'],2),' '.join(f'{p[0]:.2f};{p[1]:.2f}' for p in z['P']),z['v'],z['path']])
# ripperdocs
rip=collections.OrderedDict()
for r in rows:
    if re.search(r'rip(p|d)',r[1]) and 'worldInteriorAreaNotifier' in r[7]:
        rip[r[1].split('/')[-3][:40]+'/'+r[1].rsplit('/',1)[-1]]=('NoCombat' in r[7],'tier2=True' in r[7])
print('RIPPER',len(rip)); 
for k,v in rip.items(): print('  ',k,v)
S=open(t+r'\sites.py').read().split("S='''")[1].split("'''")[0]
def flag(p):
    d=collections.defaultdict(list)
    for n in N:
        if n['kind'] in('gig','quest') and math.dist(p,n['p'])<=60: d[n['kind'],n['affiliation'],n['counted']].append((math.dist(p,n['p']),n['path'].split('/')[-3:] if n['path'] else n['community']))
    return [(k,len(v),round(min(v)[0]),min(v)[1]) for k,v in sorted(d.items(),key=lambda q:min(q[1])[0])]
def zd(p,kind='none',st=None):
    l=sorted(((-1 if ins(p[0],p[1],z['P']) else 1)*edge(p[0],p[1],z['P']),z['name'],z['stand'],round(z['z0']),round(z['z1'])) for z in Z if z['kind']==kind and (st is None or z['stand']==st)); return [(round(a),*b) for a,*b in l if a<=150][:2]
for s in S.split(';'):
    i,x,y,z,a=s.split(); p=(float(x),float(y),float(z)); fl=flag(p); lo=zd(p,'lowered')
    if fl or lo: print(i,'FLAG',fl[:5],'| LOWERED',lo[:1])
print('CAND stadium')
st=[z for z in Z if z['name']=='stadium_interior_area'][0]
c=sorted({(round(edge(*n['p'][:2],st['P']),1),n['p'],n['kind'],n['affiliation']) for n in N if n['counted']=='1' and n['kind'] in('street','scanner') and not ins(*n['p'][:2],st['P']) and edge(*n['p'][:2],st['P'])<70})
for q in c[:24]: print('  ',q,'zones',zd(q[1])[:1],'flags',[(k[0],c2,d) for k,c2,d,_ in flag(q[1])])
for nm,p in {'kab front':(-1208.8,1560.5,22.4),'kab street':(-1214.2,1559.1,22.9),'kab N':(-1216.9,1592.8,23.0),'camp veh':(3352.4,-429.6,129.9),'camp2':(3355.5,-440.7,128.8)}.items(): print(nm,zd(p),flag(p))
