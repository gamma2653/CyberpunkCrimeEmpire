import sys,re,csv,math,collections
t=sys.argv[1]; G=sys.argv[2]
rows=[l.rstrip('\n').split('\t') for l in open(t+r'\areas.tsv',encoding='utf-8')]
on=collections.defaultdict(set)
for l in open(t+r'\qgraph.tsv',encoding='utf-8'):
    a=l.rstrip('\n').split('\t')
    if not('AddRestriction' in a[2] or 'WEAPONSTATE=SafeZone' in a[2] or '=on' in a[2]): continue
    for m in re.finditer(r'TRIG:(IsInside|Entered):(\w+):(\d+):([^; ]+)',a[3]): on[m.group(4)].add(a[0].rsplit('\\',1)[-1])
STAND=('lizzies_location','persistent_content_bugfixing','dlc6_apart','q306_spaceport','growl_stand','wat_lch_phase')
Z=[]
for r in rows:
    nm=r[1].rsplit('/',1)[-1]; dn=re.sub('[{}]','',r[3]); kind=None; src=''
    if 'NoCombat' in r[7]: kind='none'; src='interior notifier'; stand=r[8] in('Exterior','Interior')
    elif nm in on: kind='none'; src='quest:'+','.join(sorted(on[nm])); stand=any(s in src for s in STAND)
    elif 'tier2=True' in r[7]: kind='lowered'; src='interior notifier tier2'; stand=r[8] in('Exterior','Interior')
    if not kind or not r[6]: continue
    P=[tuple(map(float,p.split(','))) for p in r[6].split(' ')]
    z0=min(p[2] for p in P); z1=max(p[2] for p in P)+float(r[5])
    Z.append(dict(kind=kind,stand=stand,src=src,name=dn or nm,path=r[1],cat=r[8],P=P,z0=z0,z1=z1,var=r[7].rsplit('VAR=',1)[-1],en='enabled=False' not in r[7]))
def ins(x,y,P):
    c=False; j=len(P)-1
    for i in range(len(P)):
        xi,yi=P[i][:2]; xj,yj=P[j][:2]
        if (yi>y)!=(yj>y) and x<(xj-xi)*(y-yi)/(yj-yi)+xi: c=not c
        j=i
    return c
def edge(x,y,P):
    b=1e9
    for i in range(len(P)):
        ax,ay=P[i-1][:2]; bx,by=P[i][:2]; dx,dy=bx-ax,by-ay; L=dx*dx+dy*dy
        u=0 if L==0 else max(0,min(1,((x-ax)*dx+(y-ay)*dy)/L)); b=min(b,math.hypot(x-ax-u*dx,y-ay-u*dy))
    return b
def inside(z,p,tol=1.0): return ins(p[0],p[1],z['P']) and z['z0']-tol<=p[2]<=z['z1']+tol
cnt=collections.Counter((z['kind'],'standing' if z['stand'] else 'quest',z['src'].split(':')[0]) for z in Z); print(cnt)
print('disabled/variant:',[(z['name'],z['en'],z['var']) for z in Z if z['kind']=='none' and (not z['en'] or z['var']!='0')])
with open(t+r'\safe_zones.csv','w',newline='',encoding='utf-8') as f:
    w=csv.writer(f); w.writerow('effect,always_on,source,name,sector_category,z_bottom,z_top,outline_xy,path'.split(','))
    for z in Z: w.writerow([{'none':'no_weapon','lowered':'weapon_lowered'}[z['kind']],int(z['stand']),z['src'],z['name'],z['cat'],round(z['z0'],2),round(z['z1'],2),' '.join(f'{p[0]:.2f};{p[1]:.2f}' for p in z['P']),z['path']])
N=list(csv.DictReader(open(G,encoding='utf-8-sig')))
for n in N: n['p']=(float(n['x']),float(n['y']),float(n['z']))
def desc(p):
    return [f"{z['name']}[{z['kind']},{'always' if z['stand'] else 'quest'},z{z['z0']:.0f}..{z['z1']:.0f}]" for z in Z if inside(z,p)]
print('--known')
for k,p in {'Lizzie z17.7':(-1194.7,1563.5,17.7),'Lizzie z24':(-1194.7,1563.5,24),'Afterlife bar':(-1448,1012,17),'V H10 apt':(-1378.6,1273.2,123),'Viktor':(-1548,1237,12),'Misty':(-1545,1195,17),'nomad camp old':(3432,-407,135),'nomad camp new':(1846,2238,181),'stadium':(-1377,-2117,62),'El Coyote':(-1260,-988,13),'wat_nid ripper':(-1686,2381,19),'Totentanz':(-1743,2249,20),'street Kabuki':(-1124,1848,24.3),'street JPT':(-568,511,18.3)}.items(): print(k,desc(p))
g=collections.Counter()
for n in N:
    if n['counted']=='1' and any(z['stand'] and z['kind']=='none' and inside(z,n['p']) for z in Z): g[n['affiliation'],n['neighbourhood']]+=1
print('counted people inside standing no-weapon zones',g.most_common(20))
S='''kabuki_bd -1124.0 1848.2 24.3 TygerClaws;heywood_chop -1616.9 -1210.5 24.8 Valentinos;jpt_pachinko -793.4 1294.8 39.7 TygerClaws;arroyo_clinic -607.7 -1523.1 9.0 SixthStreet;pacifica_arms -1125.6 -1790.2 44.8 Animals;cvi_relay -2416.9 -1800.4 11.6 VoodooBoys;dogtown_market -1801.6 -2315.7 39.5 Barghest;lc_clinic -1578.2 1525.6 18.1 TygerClaws;nid_foundry -1847.8 2521.8 18.2 Maelstrom;glen_garage -1195.8 -1026.7 12.9 Valentinos;wells_cards -2104.6 -1113.5 8.5 Valentinos;jpt_karaoke -568.2 510.9 18.3 TygerClaws;nok_casino -94.9 1973.3 100.9 TygerClaws;arroyo_scrap 4.0 -1061.3 7.3 SixthStreet;rancho_guns 450.1 -724.8 15.3 SixthStreet;wells_gym -2046.9 -1312.5 7.4 Animals;westwind_lab -2577.1 -2484.8 23.0 VoodooBoys;downtown_club -1726.5 504.5 7.5 Animals;dtn_loans -2000.9 501.3 14.6 TygerClaws;dogtown_salvage -1600.9 -2622.7 78.5 Scrappers;dogtown_arena -1395.8 -2038.0 70.4 Barghest;bad_toll 1890.3 -551.7 54.8 Wraiths;bad_run 3430.5 -357.1 134.0 Aldecaldos;bad_wrecks 2877.8 -1023.5 68.4 Wraiths;nid_clinic -1339.6 2755.7 7.2 Maelstrom;nid_press -708.6 1973.8 40.3 Maelstrom;kab_coop -1194.7 1563.5 17.7 TheMox;kab_harvest -1117.6 2145.7 13.4 Scavengers;lc_mahjong -1353.0 1139.0 17.1 TygerClaws;rey_bookie -828.8 -266.7 7.5 Valentinos;rey_bodyshop -1076.0 -185.1 7.5 Valentinos;rancho_still 1099.8 -998.0 29.6 SixthStreet;cvi_freezer -2348.7 -2269.1 11.4 Scavengers;cvi_harvest -2108.2 -1899.5 7.6 Scavengers;wwd_strip -2749.6 -2718.1 22.6 Scavengers;dogtown_parts -2266.7 -2928.0 111.5 Scavengers;dogtown_breakers -2108.7 -2966.6 108.0 Scrappers;bad_camp -1495.0 -4688.2 68.6 Wraiths'''
print('--sites')
for s in S.split(';'):
    i,x,y,z,a=s.split(); p=(float(x),float(y),float(z))
    IN=desc(p)
    near=sorted((edge(p[0],p[1],q['P']),q) if not ins(p[0],p[1],q['P']) else (-edge(p[0],p[1],q['P']),q) for q in Z if q['kind']=='none' ) if False else sorted([((-1 if ins(p[0],p[1],q['P']) else 1)*edge(p[0],p[1],q['P']),q['name'],'always' if q['stand'] else 'quest',f"z{q['z0']:.0f}..{q['z1']:.0f}") for q in Z if q['kind']=='none'])
    nn=[(round(d),n,w,zz) for d,n,w,zz in near if d<=150]
    gq=collections.Counter()
    gd={}
    for n in N:
        if n['kind'] in('gig','quest'):
            d=math.dist(p,n['p'])
            if d<=60: k=(n['kind'],n['affiliation'],n['community'][-45:] or n['path'][-45:]); gq[k]+=1; gd[k]=min(d,gd.get(k,99))
    print(i,'| IN',IN,'|',[x for x in nn if x[2]=='always'][:3],[x for x in nn if x[2]=='quest'][:3],'|',[(k,c,round(gd[k])) for k,c in gq.most_common(4)])
    if any('none' in q for q in IN):
        c=sorted((math.dist(p,n['p']),n['p'],n['kind'],n['affiliation'],n['neighbourhood']) for n in N if n['counted']=='1' and a in n['affiliation'] and not any(q['kind']=='none' and (q['stand'] or inside(q,p)) and (inside(q,n['p'],3) or edge(n['p'][0],n['p'][1],q['P'])<5) for q in Z))
        print('    ALT',[(round(d),pp,k) for d,pp,k,_,_ in c[:6]])
