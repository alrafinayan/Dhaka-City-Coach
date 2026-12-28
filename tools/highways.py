"""Extract major Bangladesh highways to a local cache for intercity routing."""
import osmium, json, sys
types='motorway trunk primary secondary tertiary'.split()
roads=types+[t+'_link' for t in types]
reader=osmium.FileProcessor(sys.argv[1]).with_locations("flex_mem").with_filter(osmium.filter.EntityFilter(osmium.osm.WAY)).with_filter(osmium.filter.TagFilter(*[('highway',r) for r in roads]))
with open(sys.argv[2],'w') as out:
    for w in reader:
        if len(w.nodes)<2 or not w.nodes[0].location.valid():continue
        n=w.nodes[0]
        if '--coast' in sys.argv:
            if not (90.31<n.lon<92.39 and 20.78<n.lat<23.81):continue
        elif not (88.15<n.lon<90.53 and 23.68<n.lat<24.7):continue
        tags={t.k:t.v for t in w.tags if t.k in ['highway','ref','name:en','name','oneway','lanes','bridge','junction','maxspeed','access']}
        out.write(json.dumps([w.id,tags,[(n.ref,n.lon,n.lat) for n in w.nodes if n.location.valid()]],ensure_ascii=False)+'\n')
