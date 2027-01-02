// usage: scan list-blocks <out.tsv>            sector list from the streaming blocks (ep1 version)
//        scan slice <i> <n> <outDir> [maxFiles] reads every n-th effective sector, offset i
//        scan dump <substring>                  prints node data of one sector
using System.Collections.Concurrent; using System.Globalization; using System.Text; using System.Text.Json;
using WolvenKit.RED4.Archive; using WolvenKit.RED4.Archive.Buffer; using WolvenKit.RED4.CR2W; using WolvenKit.RED4.Archive.CR2W; using WolvenKit.Common.Services; using WolvenKit.RED4.Types;
CultureInfo.DefaultThreadCurrentCulture=CultureInfo.InvariantCulture; CultureInfo.CurrentCulture=CultureInfo.InvariantCulture;
var hs=new HashService(); var ps=new Red4ParserService(hs,System.Reflection.DispatchProxy.Create<WolvenKit.Core.Interfaces.ILoggerService,LogP>(),new HookService());
var g=@"E:\Steam\steamapps\common\Cyberpunk 2077\archive\pc\";
string[] arcs={ @"ep1\ep1_1_nightcity.archive", @"ep1\ep1_2_gamedata.archive", @"content\basegame_3_nightcity.archive" };
var eff=new SortedDictionary<ulong,(Archive a,FileEntry f,string arc)>();
foreach(var n in arcs){ var a=ps.ReadRed4Archive(g+n,hs); foreach(var kv in a.Files) if(!eff.ContainsKey(kv.Key)) eff[kv.Key]=(a,(FileEntry)kv.Value,Path.GetFileName(n)); }
string Nm(ulong k)=> string.IsNullOrEmpty(hs.Get(k))? k.ToString() : hs.Get(k);
CR2WFile Read(ulong k){ var e=eff[k]; var ms=new MemoryStream(); e.a.ExtractFile(e.f,ms); ms.Position=0; return ps.ReadRed4File(ms); }
string S(CName c){ var s=c.GetResolvedText(); return s??((ulong)c).ToString(); }
string R(NodeRef c){ var s=c.GetResolvedText(); return s??((ulong)c).ToString(); }
string F(float v)=>v.ToString("0.###",CultureInfo.InvariantCulture);
bool IsNight(string n)=> !n.Contains("04_main_menu");
foreach(var ty in new[]{typeof(worldCookedStaticMeshNode),typeof(worldCookedCollisionNode),typeof(worldCookedStaticDecalNode),typeof(worldCookedAcousticSectorNode),typeof(worldCookedGenericProxyMeshNode),typeof(worldCookedFoliageDestructionNode),typeof(worldCookedBendedMeshNode),typeof(worldCookedCableMeshNode)}) RedReflection.AddRedType(ty);
// Node data is read raw: patch 2.51 has the node index at byte 112 of each 144-byte record; WolvenKit 8.16.1 looks for it at 120.
List<ND> Data(ulong k,out worldStreamingSector s){ var e=eff[k]; var ms=new MemoryStream(); e.a.ExtractFile(e.f,ms); ms.Position=0; if(!ps.TryReadRed4File(new BinaryReader(ms,Encoding.UTF8,true),false,out var cf)||cf.RootChunk is not worldStreamingSector ss) throw new Exception("parse failed"); s=ss; ms.Position=0; var inf=ps.ReadRed4FileHeaders(ms); var l=new List<ND>(); if(inf.BufferInfo.Length==0) return l; var bi=inf.BufferInfo[0]; ms.Position=bi.offset; var r=new byte[bi.diskSize]; ms.Read(r); if(bi.diskSize!=bi.memSize) WolvenKit.Core.Compression.Oodle.DecompressBuffer(r,out r); if(r.Length%144!=0) throw new Exception("bad node data size");
  for(int i=0;i<r.Length;i+=144){ float f(int o)=>BitConverter.ToSingle(r,i+o); l.Add(new ND(BitConverter.ToUInt16(r,i+112),new(f(0),f(4),f(8)),new(f(16),f(20),f(24),f(28)),new(f(32),f(36),f(40)),BitConverter.ToUInt64(r,i+80),BitConverter.ToUInt64(r,i+88),BitConverter.ToUInt64(r,i+96))); } return l; }
var mode=args[0];
if(mode=="outline"){ foreach(var k2 in eff.Keys.Where(k=>Nm(k).Contains(args[1]))){ Data(k2,out var s2); foreach(var n in s2.Nodes.Select(h=>h.Chunk).OfType<worldTriggerAreaNode>().Where(n=>n.Notifiers.Any(x=>x?.Chunk is worldLocationAreaNotifier)).Take(3)){ var o=n.Outline?.Chunk; byte[] by=o?.Buffer==null?null:(byte[])o.Buffer; Console.WriteLine($"{S(n.DebugName)} pts {o?.Points.Count} h {o?.Height} buf {by?.Length} {(by==null?"":Convert.ToHexString(by.Take(64).ToArray()))}"); foreach(var q in o.Points.Take(5)) Console.WriteLine($"   {q.X},{q.Y},{q.Z}"); } } return; }
if(mode=="chars"){ var sv=new TweakDBService(); using var fs=File.OpenRead(@"E:\Steam\steamapps\common\Cyberpunk 2077\r6\cache\tweakdb_ep1.bin"); var rd=new WolvenKit.RED4.TweakDB.TweakDBReader(fs); Console.WriteLine(rd.ReadFile(out var db));
  var tab=new uint[256]; for(uint i=0;i<256;i++){ uint c=i; for(int j=0;j<8;j++) c=(c&1)!=0?0xEDB88320u^(c>>1):c>>1; tab[i]=c; }
  ulong Ext(ulong id,string sfx){ uint c=~(uint)id; ulong len=(id>>32)&255; foreach(var b in Encoding.ASCII.GetBytes(sfx)) c=tab[(c^b)&255]^(c>>8); return (ulong)(~c)+((len+(ulong)sfx.Length)<<32); }
  Console.WriteLine("self-check "+(Ext((ulong)TweakDBID.CalculateHash("Districts.Watson"),".gangs")==(ulong)TweakDBID.CalculateHash("Districts.Watson.gangs")));
  var nm=new Dictionary<ulong,string>(); foreach(var e in Enum.GetNames(typeof(Enums.gamedataAffiliation))) nm[(ulong)TweakDBID.CalculateHash("Factions."+e)]=e; foreach(var e in Enum.GetNames(typeof(Enums.gamedataDistrict))) nm[(ulong)TweakDBID.CalculateHash("Districts."+e)]=e;
  string St(ulong u){ if(nm.TryGetValue(u,out var s)) return s; s=((TweakDBID)u).GetResolvedText()??sv.GetString(u); return string.IsNullOrEmpty(s)?u.ToString():s; }
  object V(ulong id,string f)=>db.Flats.GetValue(Ext(id,"."+f)); string VS(ulong id,string f){ var v=V(id,f); return v is TweakDBID x?((ulong)x==0?"":St((ulong)x)):v is CName c?S(c):v?.ToString()??""; }
  using var o=new StreamWriter(args[1]); o.WriteLine("id\tclass\tname\taffiliation\tcharType\tisCrowd\tisChild\tarchetype\tattitude\trarity\tdistrictParent\tdistrictEnum"); int n=0;
  foreach(var r in db.Records){ var c=r.Item2.Name.Replace("gamedata","").Replace("_Record",""); if(c is not("Character" or "Vehicle" or "District")) continue; ulong id=(ulong)r.Item1; n++;
    o.WriteLine($"{id}\t{c}\t{St(id)}\t{VS(id,"affiliation")}\t{VS(id,"characterType")}\t{VS(id,"isCrowd")}\t{VS(id,"isChild")}\t{VS(id,"archetypeName")}\t{VS(id,"baseAttitudeGroup")}\t{VS(id,"rarity")}\t{VS(id,"parentDistrict")}\t{VS(id,"enumName")}"); }
  Console.WriteLine("records "+n); return; }
if(mode=="raw"){ var k1=eff.Keys.First(k=>Nm(k).Contains(args[1])); var ms1=new MemoryStream(); eff[k1].a.ExtractFile(eff[k1].f,ms1); ms1.Position=0; var inf=ps.ReadRed4FileHeaders(ms1); foreach(var b in inf.BufferInfo) Console.WriteLine($"buf off {b.offset} disk {b.diskSize} mem {b.memSize}"); var bi=inf.BufferInfo[0]; ms1.Position=bi.offset; var raw=new byte[bi.diskSize]; ms1.Read(raw); if(bi.diskSize!=bi.memSize||Encoding.ASCII.GetString(raw,0,4)=="KARK"){ byte[] o=null; var ok=WolvenKit.Core.Compression.Oodle.DecompressBuffer(raw,out o); Console.WriteLine("dec "+ok+" "+o?.Length); raw=o; } for(int i=0;i<Math.Min(raw.Length,480);i+=16) Console.WriteLine($"{i,4}: "+string.Join(" ",Enumerable.Range(0,4).Select(z=>BitConverter.ToUInt32(raw,i+z*4).ToString("x8")))+"   "+string.Join(" ",Enumerable.Range(0,4).Select(z=>F(BitConverter.ToSingle(raw,i+z*4))))); return; }
if(mode=="census"){ var TT=RedReflection.GetTypes(); var ks=eff.Keys.Where(k=>eff[k].f.Extension==".streamingsector"&&IsNight(Nm(k))).ToList(); var cls=new ConcurrentDictionary<string,int>(); var lay=new ConcurrentDictionary<string,int>(); var ex=new ConcurrentDictionary<string,string>();
  Parallel.ForEach(ks,new ParallelOptions{MaxDegreeOfParallelism=6},k=>{ try{ var ms=new MemoryStream(); eff[k].a.ExtractFile(eff[k].f,ms); ms.Position=0; var inf=ps.ReadRed4FileHeaders(ms); int wn=0; foreach(var e in inf.ExportInfo){ var c=inf.StringDict[inf.NameInfo[e.className].offset].ToString(); if(TT.TryGetValue(c,out var ty)){ if(typeof(worldNode).IsAssignableFrom(ty)) wn++; cls.AddOrUpdate("K "+c,1,(a,b)=>b+1);} else { if(c.StartsWith("world")&&c.EndsWith("Node")) wn++; cls.AddOrUpdate("UNKNOWN "+c,1,(a,b)=>b+1); ex.TryAdd(c,Nm(k)); } }
    string L="nobuf"; if(inf.BufferInfo.Length>0){ var bi=inf.BufferInfo[0]; ms.Position=bi.offset; var raw=new byte[bi.diskSize]; ms.Read(raw); if(bi.diskSize!=bi.memSize) WolvenKit.Core.Compression.Oodle.DecompressBuffer(raw,out raw); int n=raw.Length/144; bool nw=raw.Length%144==0, old=nw; for(int i=0;i<n;i++){ if(BitConverter.ToUInt16(raw,i*144+112)>=wn) nw=false; if(BitConverter.ToUInt16(raw,i*144+120)>=wn) old=false; } L=$"mod144={raw.Length%144==0} idx@112ok={nw} idx@120ok={old} empty={n==0}"; }
    lay.AddOrUpdate(L,1,(a,b)=>b+1); ex.TryAdd(L,Nm(k)); }catch(Exception e){ lay.AddOrUpdate("ERR "+e.GetType().Name,1,(a,b)=>b+1); ex.TryAdd("ERR "+e.GetType().Name,Nm(k)+" "+e); } });
  foreach(var x in lay) Console.WriteLine(x.Key+" = "+x.Value+"  e.g. "+ex.GetValueOrDefault(x.Key)); foreach(var x in cls.OrderByDescending(x=>x.Value).Where(x=>x.Key.StartsWith("UNK")||System.Text.RegularExpressions.Regex.IsMatch(x.Key,"Node$|Notifier$"))) Console.WriteLine(x.Key+" "+x.Value+"  "+ex.GetValueOrDefault(x.Key.Replace("UNKNOWN ",""))); return; }
if(mode=="types"){ foreach(var q in new[]{"worldNode","worldWaterPatchNode","worldStreamingSector"}){ Console.WriteLine(RedReflection.GetTypes().Count+" "+q+" "+(RedReflection.GetTypes().TryGetValue(q,out var qq)?qq.FullName:"-")+" -> "+RedReflection.GetCSTypeFromRedType(q).Item1); try{ Console.WriteLine(RedTypeManager.Create(q)); }catch(Exception e){Console.WriteLine(e);} } var k0=eff.Keys.First(k=>Nm(k).Contains(args[1])); var ms=new MemoryStream(); eff[k0].a.ExtractFile(eff[k0].f,ms); ms.Position=0; Console.WriteLine($"{ms.Length} bytes, expected {eff[k0].f.Size}"); var info=ps.ReadRed4FileHeaders(ms); Console.WriteLine(string.Join(", ",info.StringDict.Values.Select(v=>v.ToString()).Take(80))); return; }
if(mode=="list-blocks"){
  using var o=new StreamWriter(args[1]);
  foreach(var k in eff.Keys.Where(k=>Nm(k).EndsWith(".streamingblock"))){
    var b=(worldStreamingBlock)Read(k).RootChunk; int have=0,miss=0;
    foreach(var d in b.Descriptors){ ulong h=d.Data.DepotPath.GetRedHash(); bool x=eff.ContainsKey(h); if(x)have++;else miss++; 
      o.WriteLine($"{Nm(k)}\t{h}\t{Nm(h)}\t{x}\t{(x?eff[h].arc:"")}\t{d.Category}\t{d.Level}\t{d.Variants.Count}\t{R(d.QuestPrefabNodeRef)}\t{F(d.StreamingBox.Min.X)},{F(d.StreamingBox.Min.Y)},{F(d.StreamingBox.Max.X)},{F(d.StreamingBox.Max.Y)}"); }
    Console.WriteLine($"{Nm(k)} from {eff[k].arc}: descriptors {b.Descriptors.Count} present {have} missing {miss}"); }
  Console.WriteLine("effective streamingsector files: "+eff.Count(e=>e.Value.f.Extension==".streamingsector"));
  foreach(var k in eff.Keys.Where(k=>Nm(k).EndsWith(".streamingblock"))) foreach(var d in ((worldStreamingBlock)Read(k).RootChunk).Descriptors) foreach(var v in d.Variants) File.AppendAllText(args[1]+".variants",Nm(d.Data.DepotPath.GetRedHash())+"\t"+JsonSerializer.Serialize(v.GetType().GetProperties().Where(q=>typeof(IRedType).IsAssignableFrom(q.PropertyType)&&q.GetIndexParameters().Length==0).ToDictionary(q=>q.Name,q=>q.GetValue(v)is NodeRef nr?R(nr):q.GetValue(v)?.ToString()))+"\n");
  return;
}
var all=eff.Where(e=>e.Value.f.Extension==".streamingsector"&&IsNight(Nm(e.Key))).Select(e=>e.Key).ToList();
if(mode=="dump"){
  foreach(var k in all.Where(k=>Nm(k).Contains(args[1])).Take(1)){ var b=Data(k,out var s); Console.WriteLine($"{Nm(k)} nodes {s.Nodes.Count}");
    foreach(var nd in b.Take(40)){ var node=s.Nodes[nd.NodeIndex].Chunk; Console.WriteLine($"{node.GetType().Name} {S(node.DebugName)} id={nd.Id} q={R((NodeRef)nd.Q)} uk={R((NodeRef)nd.U)} pos={F(nd.Position.X)},{F(nd.Position.Y)},{F(nd.Position.Z)}"); } }
  return;
}
int si=int.Parse(args[1]), sn=int.Parse(args[2]); var od=args[3]; Directory.CreateDirectory(od);
var flt=Environment.GetEnvironmentVariable("SCAN_FILTER"); var mine=all.Where((k,i)=>i%sn==si).Where(k=>string.IsNullOrEmpty(flt)||System.Text.RegularExpressions.Regex.IsMatch(Nm(k),flt)).ToList(); if(args.Length>4) mine=mine.Take(int.Parse(args[4])).ToList();
StreamWriter W(string n)=>new StreamWriter(Path.Combine(od,$"{n}_{si:00}.tsv"),false,new UTF8Encoding(false));
using var wSp=W("spawner"); using var wLoc=W("location"); using var wReg=W("registry"); using var wArea=W("commarea"); using var wSpot=W("spot"); using var wErr=W("errors"); using var wHist=W("nodetypes");
var hist=new ConcurrentDictionary<string,int>(); int done=0,err=0,noData=0; long nSp=0,nLoc=0,nReg=0,nArea=0,nSpot=0;
Parallel.ForEach(mine,new ParallelOptions{MaxDegreeOfParallelism=args.Length>5?int.Parse(args[5]):2},k=>{
  try{
    var b=Data(k,out var s); var nm=Nm(k); var short_=nm.Replace(@"base\worlds\03_night_city\_compiled\default\","");
    if(b.Count==0){ Interlocked.Increment(ref noData); lock(wErr) wErr.WriteLine($"{short_}\tno node data ({s.Nodes.Count} nodes)"); return; }
    // persistent-node variants: which node-data index range belongs to a variant is kept so non-default variants can be told apart
    var vi=s.VariantIndices.Select(x=>(int)x).ToArray();
    int idx=-1; var seen=new HashSet<int>();
    foreach(var nd in b){ idx++; var node=s.Nodes[nd.NodeIndex].Chunk; var t=node.GetType().Name; hist.AddOrUpdate(t,1,(a,c)=>c+1);
      int variant=0; for(int q=0;q<vi.Length;q++) if(idx>=vi[q]) variant=q;
      string P=$"{F(nd.Position.X)}\t{F(nd.Position.Y)}\t{F(nd.Position.Z)}"; string Id=$"{nd.Id}\t{nd.Q}\t{nd.U}\t{R((NodeRef)nd.Q)}";
      string head=$"{short_}\t{idx}\t{variant}\t{s.Category}\t{Id}\t{P}\t{S(node.DebugName)}";
      switch(node){
        case worldPopulationSpawnerNode n: lock(wSp) wSp.WriteLine($"{head}\t{(ulong)n.ObjectRecordId}\t{S(n.AppearanceName)}\t{n.SpawnOnStart}\t{n.AlwaysSpawned}\t{n.IsVehicle}"); Interlocked.Increment(ref nSp); break;
        case worldTriggerAreaNode n when n.Notifiers.Any(x=>x?.Chunk is worldLocationAreaNotifier): {
          var o=n.Outline?.Chunk; var q=nd.Orientation; byte[] by=o?.Buffer==null?new byte[4]:(byte[])o.Buffer; int pc=BitConverter.ToInt32(by,0); float oh=pc>0?BitConverter.ToSingle(by,4+16*pc):0; var pts=string.Join(" ",Enumerable.Range(0,pc).Select(z=>new System.Numerics.Vector3(BitConverter.ToSingle(by,4+16*z),BitConverter.ToSingle(by,8+16*z),BitConverter.ToSingle(by,12+16*z))).Select(p=>{ var v=System.Numerics.Vector3.Transform(new System.Numerics.Vector3(p.X*nd.Scale.X,p.Y*nd.Scale.Y,p.Z*nd.Scale.Z),q); return F(v.X+nd.Position.X)+","+F(v.Y+nd.Position.Y)+","+F(v.Z+nd.Position.Z); }));
          foreach(var x in n.Notifiers.Select(x=>x?.Chunk).OfType<worldLocationAreaNotifier>()) lock(wLoc){ wLoc.WriteLine($"{head}\t{(ulong)x.DistrictID}\t{t}\t{(n is worldLocationAreaNode la?(string)la.LocationName:"")}\t{F(oh*nd.Scale.Z)}\t{pts}"); nLoc++; } break; }
        case worldCommunityRegistryNode n:
          foreach(var it in n.CommunitiesData){ var tp=it.Template?.Chunk; var j=JsonSerializer.Serialize(new{ id=((ulong)it.CommunityId.EntityId.Hash).ToString(), type=it.CommunityAreaType.ToString(), crowd=(bool)n.RepresentsCrowd, set=tp==null?null:S(tp.SpawnSetReference), crowdEntries=tp?.CrowdEntries.Count??0,
              init=it.EntriesInitialState.Select(e=>new{e=S(e.EntryName),p=S(e.InitialPhaseName),on=(bool)e.EntryActiveOnStart}),
              entries=tp?.Entries.Select(h=>h.Chunk).Where(e=>e!=null).Select(e=>new{ n=S(e.EntryName), rec=((ulong)e.CharacterRecordId).ToString(), phases=e.Phases.Select(h=>h.Chunk).Where(p=>p!=null).Select(p=>new{ n=S(p.PhaseName), app=p.Appearances.Select(a=>S(a)), always=p.AlwaysSpawned.ToString(), tps=p.TimePeriods.Select(z=>new{h=z.Hour.ToString(), q=(int)z.Quantity, seq=(bool)z.IsSequence, mk=z.Markings.Select(m=>S(m)), sp=z.SpotNodeRefs.Select(r=>((ulong)r).ToString()), nr=z.SpotNodeRefs.Select(r=>R(r)).Take(1)}) }) }) });
            lock(wReg){ wReg.WriteLine(short_+"\t"+j); nReg++; } } break;
        case worldCompiledCommunityAreaNode n: { var a=n.Area?.Chunk; var j=JsonSerializer.Serialize(a?.EntriesData.Select(e=>new{n=S(e.EntryName),ph=e.PhasesData.Select(p=>new{n=S(p.EntryPhaseName),tp=p.TimePeriodsData.Select(z=>new{h=S(z.PeriodName),seq=(bool)z.IsSequence,ids=z.SpotNodeIds.Select(i=>((ulong)i.Hash).ToString())})})}));
          lock(wArea){ wArea.WriteLine($"{head}\t{(ulong)n.SourceObjectId.Hash}\t{t}\t{j}"); nArea++; } break; }
        case worldAISpotNode n: lock(wSpot){ wSpot.WriteLine($"{head}\t{string.Join(",",n.Markings.Select(m=>S(m)))}"); nSpot++; } break;
      } }
    Interlocked.Increment(ref done);
  }catch(Exception e){ Interlocked.Increment(ref err); lock(wErr) wErr.WriteLine(Nm(k)+"\t"+e.GetType().Name+": "+e.ToString().Replace("\n"," | ").Replace("\r","")); }
});
foreach(var h in hist.OrderByDescending(x=>x.Value)) wHist.WriteLine(h.Key+"\t"+h.Value);
Console.WriteLine($"slice {si}/{sn}: files {mine.Count} read {done} errors {err} noNodeData {noData} | spawner {nSp} location {nLoc} registry {nReg} commarea {nArea} spot {nSpot}");
public class LogP:System.Reflection.DispatchProxy{ public static int N; protected override object Invoke(System.Reflection.MethodInfo m,object[] a){ if(!m.Name.StartsWith("get_") && Interlocked.Increment(ref N)<=12) Console.Error.WriteLine("[log] "+m.Name+" "+string.Join(" ",a??new object[0])); return m.ReturnType==typeof(void)||!m.ReturnType.IsValueType?null:System.Activator.CreateInstance(m.ReturnType); } }
public record ND(int NodeIndex,System.Numerics.Vector3 Position,System.Numerics.Quaternion Orientation,System.Numerics.Vector3 Scale,ulong Id,ulong Q,ulong U);
public class worldCookedStaticMeshNode:worldNode{} public class worldCookedCollisionNode:worldNode{} public class worldCookedStaticDecalNode:worldNode{} public class worldCookedAcousticSectorNode:worldNode{} public class worldCookedGenericProxyMeshNode:worldNode{} public class worldCookedFoliageDestructionNode:worldNode{} public class worldCookedBendedMeshNode:worldNode{} public class worldCookedCableMeshNode:worldNode{}




