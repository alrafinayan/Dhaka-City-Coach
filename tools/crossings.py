import osmium,json,sys
def extract(pbf):
    railways=[]
    crossings=[]
    for o in osmium.FileProcessor(pbf,osmium.osm.NODE|osmium.osm.WAY).with_locations('flex_mem').with_filter(osmium.filter.KeyFilter('railway')):
        if o.is_node():
            if o.tags.get('railway')=='level_crossing':
                crossings.append([o.id,o.lon,o.lat])
        elif o.tags.get('railway')=='rail' and not o.tags.get('service') and len(o.nodes)>1:
            pts=[[n.lon,n.lat] for n in o.nodes if n.location.valid()]
            if len(pts)>1: railways.append([o.id,dict(o.tags),pts])
    return railways,crossings

# Match only an at-grade crossing on the actual road, never an overpass
# a few metres away. Consolidate adjacent tracks into one gated approach.
import numpy as np
from pathlib import Path
from shapely.geometry import LineString,Point
from shapely.strtree import STRtree

DATA=Path(__file__).resolve().parents[1]/'game/data'
def xy(pts):
    return np.asarray(pts)*[101620,-110780]

def bake(ways,nodes):
    gates=STRtree([Point(xy([x,y])) for _,x,y in nodes])
    out={'attribution':'© OpenStreetMap contributors, ODbL 1.0'}
    for key in ('chapai','coast'):
        road=LineString(xy(json.loads((DATA/(key+'.geojson')).read_text())['features'][0]['geometry']['coordinates']))
        groups=[]
        lines=[]
        for osm,t,pts in ways:
            rail=LineString(xy(pts))
            if rail.distance(road)>140 or t.get('bridge') or t.get('tunnel'): continue
            lines.append((osm,rail))
            cut=road.intersection(rail)
            if cut.is_empty: continue
            for q in ([cut] if cut.geom_type=='Point' else getattr(cut,'geoms',[])):
                if q.geom_type!='Point': continue
                node=gates.nearest(q)
                if gates.geometries[node].distance(q)>3: continue
                s=road.project(q)
                tangent=lambda line,d: np.array(line.interpolate(d+8).coords[0])-np.array(line.interpolate(max(0,d-8)).coords[0])
                x,z=tangent(road,s)
                rail_v=tangent(rail,rail.project(q))
                slope=np.dot(rail_v,[x,z])/np.dot(rail_v,[-z,x])
                group=next((row for row in groups if abs(row['s']-s)<26),None)
                if group is None:
                    group=dict(s=round(s,1),slope=round(float(slope),4),ways=[],nodes=[])
                    groups.append(group)
                group['ways'].append(osm)
                group['nodes'].append(nodes[node][0])
        out[key]=dict(gates=sorted(groups,key=lambda g:g['s']),parallel=[])
        # Signed 20 m offsets for long stretches with a railway parallel to the
        # road. Thin double tracks and keep the clearest mapped track in view.
        candidates=STRtree([l for _,l in lines])
        for start,end in ([(89000,104000),(113600,116940)] if key=='chapai' else [(158600,170600),(202700,205900),(262500,265200),(309800,317500),(336220,339980)]):
            run=[]
            for m in range(start,end+20,20):
                pt=road.interpolate(m)
                i=candidates.nearest(pt)
                osm,line=lines[i]
                rail_pt=line.interpolate(line.project(pt))
                x,z=np.array(road.interpolate(m+5).coords[0])-road.interpolate(m-5).coords[0]
                rel=np.array(rail_pt.coords[0])-pt.coords[0]
                offset=float(np.dot(rel,[-z,x])/np.hypot(x,z))
                if m==end or not 23<abs(offset)<152 or (run and abs(offset-run[-1])>14):
                    if len(run)>=35: out[key]['parallel'].append(dict(s=m-20*len(run),x=run,ways=sorted(ids)))
                    run=[]
                    continue
                if not run: ids=set()
                run.append(round(offset,1))
                ids.add(osm)
        print(key,out[key]['gates'],[(p['s'],len(p['x'])) for p in out[key]['parallel']])
    (DATA/'crossings.json').write_text(json.dumps(out,separators=(',',':'))+'\n')

if __name__=='__main__':
    bake(*extract(sys.argv[1]))
