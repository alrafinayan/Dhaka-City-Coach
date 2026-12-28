"""Build the intercity route from the cache written by highways.py."""
import sys,json,math,collections
import networkx as nx
from shapely.geometry import LineString,Point
def xy(x,y): return ((x-90.35)*101620,(23.78-y)*110780)
G=nx.DiGraph()
pos={}
for record in open(sys.argv[1]):
    wid,t,nodes=json.loads(record)
    if t.get("access") in ("private","no"):continue
    h=t['highway'].split('_')[0]
    cost=dict(motorway=1,trunk=1,primary=1.22,secondary=1.65,tertiary=2.8)[h]
    oneway=t.get('oneway','yes' if t.get('junction')=='roundabout' else 'no')
    for n,x,y in nodes: pos[n]=(x,y)
    for (a,x,y),(b,u,v) in zip(nodes,nodes[1:]):
        d=math.dist(xy(x,y),xy(u,v))
        kw=dict(w=d*cost,t=t,id=wid,d=d,one=oneway in ('yes','1','-1'))
        if oneway!='-1':G.add_edge(a,b,**kw)
        if oneway not in ('yes','1'):G.add_edge(b,a,**kw)
def closest(x,y):
    return min((n for n in G if any(e['t']['highway'] in ('trunk','primary','motorway') for e in G[n].values())),key=lambda n:math.dist(pos[n],(x,y)))
if '--coast' in sys.argv:
    def anchor(x,y,ref):
        return min((n for n in G if any(e['t'].get('ref')==ref or e['t'].get('name:en')==ref for e in G[n].values())),key=lambda n: math.dist(pos[n],(x,y)))
    anchors=[anchor(90.436,23.709,'N1'),anchor(91.85366,22.32131,'N1'),
             anchor(91.9845,21.416,'Marine Drive'),anchor(92.048,21.224,'Marine Drive')]
else:
    anchors=[closest(90.3468,23.783),closest(88.274,24.594)]
print([pos[n] for n in anchors])
path=[anchors[0]]
for a,b in zip(anchors,anchors[1:]):
    path.extend(nx.shortest_path(G,a,b,weight='w')[1:])
coords=[pos[n] for n in path]
line=LineString([xy(*p) for p in coords])
print(line.length,len(path))
counter=collections.Counter()
s=0
spans=[]
edges=[]
for a,b in zip(path,path[1:]):
    e=G[a][b];t=e['t']
    ref=t.get('ref','?')
    counter[ref]+=int(e['d'])
    if len(edges)==0 or edges[-1]['osm']!=e['id']:
        edges.append(dict(s=round(s,2),osm=e['id'],ref=ref,dual=e['one'],bridge=t.get('bridge','no')!='no',lanes=t.get('lanes','2')))
    s+=e['d']
print(counter.most_common(16))
json.dump([coords,edges],open(sys.argv[2],'w'))
