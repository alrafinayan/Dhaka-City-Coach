"""Bake the Dhaka rail alignment and elevated terminal access roads from an OSM extract."""
import math
import json
import networkx as nx
import osmium
from shapely.geometry import LineString, Point
from convert import xy
import sys
def scan():
 p=osmium.FileProcessor(sys.argv[1],osmium.osm.NODE|osmium.osm.WAY).with_locations('flex_mem').with_filter(osmium.filter.KeyFilter('railway','bridge','aeroway','building','layer'))
 for a in p:
  if a.is_node():
   if a.tags.get('railway') not in ['level_crossing','station','crossing']:continue
   pts=[[a.lon,a.lat]]
  else:
   if not a.nodes or not a.nodes[0].location.valid():continue
   n=a.nodes[0]
   if not (90.37<n.lon<90.46 and 23.75<n.lat<23.91):continue
   pts=[[n.lon,n.lat] for n in a.nodes if n.location.valid()]
  if not pts or not (90.37<pts[0][0]<90.46 and 23.75<pts[0][1]<23.91):continue
  t=dict(a.tags)
  if t.get('railway') or t.get('aeroway') or (t.get('highway') and (t.get('bridge') or t.get('layer'))) or (t.get('building') and 23.835<pts[0][1]<23.861):yield [a.id,t,pts]

def bake(rows):
 data=json.load(open('game/data/dhaka.geojson'))['features']
 road=LineString([xy(q) for q in data[0]['geometry']['coordinates']])
 graph=nx.Graph()
 for i,t,p in rows:
  if t.get('railway')=='rail':
   for a,b in zip(p,p[1:]):
    graph.add_edge(tuple(a),tuple(b),weight=math.dist(xy(a),xy(b))*(1.5 if t.get('service') else 1))
 def near(x,y):return min(graph,key=lambda n:math.dist(n,(x,y)))
 path=nx.shortest_path(graph,near(90.4075,23.865),near(90.398,23.775),weight='weight')
 track=LineString([xy(q) for q in path])
 def ll(q):return [round(q.x/101880+90.4,7),round(q.y/110760+23.82,7)]
 points=[track.interpolate(m) for m in range(0,int(track.length),10)]
 marks=[round(road.project(q),1) for q in points]
 features=[dict(type='Feature',geometry=dict(type='LineString',coordinates=list(map(ll,points))),properties=dict(marks=marks,step=10))]
 gates=[]
 for i,t,p in rows:
  pt=Point(xy(p[0]))
  if t.get('railway')=='level_crossing' and pt.distance(track)<10 and pt.distance(road)<140:
   pos=track.project(pt)
   if all(abs(k-pos)>32 for k in gates):gates.append(round(pos,2))
  if t.get('bridge')=='yes' and t.get('highway')=='service' and 3300<road.project(pt)<4400 and pt.distance(road)<210:
   for a,b in zip(p,p[1:]):
    mid=LineString([xy(a),xy(b)]).centroid
    if mid.distance(road)<205:
     features.append(dict(type='Feature',geometry=dict(type='LineString',coordinates=[a,b]),properties=dict(kind='flyover',s=round(road.project(mid),1),tags={'layer':t.get('layer','1')},osm='way/'+str(i))))
 features[0]['properties']['gates']=sorted(gates)
 json.dump(dict(type='FeatureCollection',attribution='© OpenStreetMap contributors, ODbL 1.0',features=features),open('game/data/rail.geojson','w'),separators=(',',':'))
 print(len(features),sorted(gates))
if __name__=='__main__':bake(list(scan()))
