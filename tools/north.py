"""Build the northern network from a Bangladesh OpenStreetMap PBF (ODbL)."""
import sys, json
from pathlib import Path
import networkx as nx
import numpy as np
import osmium
cache=Path(sys.argv[2])
if not cache.exists():
    out=[]
    roads='trunk primary secondary tertiary motorway'.split()
    tags=[('highway',r+s) for r in roads for s in ('','_link')]
    for w in osmium.FileProcessor(sys.argv[1]).with_locations().with_filter(osmium.filter.EntityFilter(osmium.osm.WAY)).with_filter(osmium.filter.TagFilter(*tags)):
        if not w.nodes or not w.nodes[0].location.valid(): continue
        if not (90.18<w.nodes[0].lon<90.48 and 23.68<w.nodes[0].lat<24.06):continue
        out.append([dict(w.tags),[(n.ref,n.lon,n.lat) for n in w.nodes if n.location.valid()]])
    cache.write_text(json.dumps(out))
graph=nx.Graph()
loc={}
scale=np.array([101880,110760])
for tags,nodes in json.loads(cache.read_text()):
    for i,x,y in nodes:loc[i]=np.array([x,y])
    for (i,*_),(j,*_) in zip(nodes,nodes[1:]):
        length=np.linalg.norm((loc[i]-loc[j])*scale)
        graph.add_edge(i,j,w=length*({'secondary':1.4,'tertiary':2}.get(tags['highway'],1)),tags=tags)
ids=list(max(nx.connected_components(graph),key=len))
pts=np.array([loc[i] for i in ids])
def snap(x,y):return ids[np.argmin(np.linalg.norm((pts-[x,y])*scale,axis=1))]
routes={
'north':[('Uttara House Building',90.400,23.874),('Abdullahpur',90.4012,23.880),('Tongi Station Road',90.405,23.89),('College Gate',90.3975,23.91),('Board Bazar',90.382,23.945),('Gazipur Chowrasta',90.382,23.99)],
'airport':[('Uttara',90.4,23.874),('Azampur',90.4,23.866),('Airport',90.408,23.851),('Khilkhet',90.422,23.831),('Banani',90.4005,23.794),('Mohakhali',90.398,23.78),('Farmgate',90.39,23.757)],
'savar':[('Gabtoli',90.345,23.783),('Aminbazar',90.333,23.79),('Hemayetpur',90.271,23.793),('Savar',90.257,23.848),('Nabinagar',90.257,23.913)]}
def unit(p):
    return p/np.linalg.norm(p)
def feature(coords,**props):
    return dict(type='Feature',geometry=dict(type='LineString' if isinstance(coords[0],list) else 'Point',coordinates=coords),properties=props)
for name,stops in routes.items():
    path=nx.shortest_path(graph,snap(*stops[0][1:]),snap(*stops[-1][1:]),'w')
    raw=np.array([loc[p] for p in path])*scale
    dist=np.r_[0,np.cumsum(np.linalg.norm(np.diff(raw,axis=0),axis=1))]
    # Smooth the dual carriageway alignment and extend the two terminal aprons.
    u=np.arange(0,dist[-1],5)
    road=np.stack([np.interp(u,dist,col) for col in raw.T],axis=1)
    for _ in range(8):
        road[5:-5]=(road[:-10]+2*road[5:-5]+road[10:])/4
    for back in [False,True]:
        points=road[::-1] if back else road
        linear=np.arange(180,0,-5)[:,None]
        points=np.vstack([points[0]+linear*unit(points[0]-points[1]),points,points[-1]+linear[::-1]*unit(points[-1]-points[-2])])
        arc=np.r_[0,np.cumsum(np.linalg.norm(np.diff(points,axis=0),axis=1))]
        service=[]
        features=[]
        def ll(p):return (p/scale).round(7).tolist()
        for label,x,y in (stops[::-1] if back else stops):
            j=np.argmin(np.linalg.norm(points-[x,y]*scale,axis=1))
            s=round(arc[j],2)
            coord=ll(points[j])
            print(label,int(s),int(np.linalg.norm(points[j]-[x,y]*scale)))
            service.append(dict(name=label,lon=coord[0],lat=coord[1],fare=20,s=s))
            features.append(feature(coord,kind='stop',s=s,x=0))
            if j+43<len(points):
                features.append(feature(ll(points[j+19]),kind='signal',s=round(arc[j+19],2)))
                features.append(feature(ll(points[j+42]),kind='footbridge',s=round(arc[j+42],2)))
        assert min(np.diff([st['s'] for st in service]))>300
        edges=[]
        for i,d in enumerate(arc[:-1]):
            k=min(len(path)-2,max(0,int(np.searchsorted(dist,(u[-1]-5*(i-36)) if back else 5*(i-36)))-1))
            tags=graph[path[k]][path[k+1]]['tags']
            area=next((st['name'] for st in service if st['s']>d),service[-1]['name'])
            edges.append(dict(lanes=min(3,max(2,int(tags.get('lanes','2').split(';')[0]))),road=tags.get('name:en',area),area=area,speed=50,deck=0))
        line=feature(list(map(ll,points)),service=service,edges=edges,source='OpenStreetMap contributors, ODbL. Smoothed axis, simulated terminals and signals.')
        key=name+('-back' if back else '')
        (Path(__file__).resolve().parents[1]/'game/data'/(key+'.geojson')).write_text(json.dumps(dict(type='FeatureCollection',features=[line,*features]),separators=(',',':')))
