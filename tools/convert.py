"""Create the offline Dhaka corridor from an OSM PBF or XML snapshot."""
import argparse
from collections import Counter, defaultdict
import json
import math
from pathlib import Path
import re

import networkx as nx
import osmium
from shapely.geometry import LineString, Point, Polygon

# East and north in metres in a local tangent plane at 23.82 N.
def xy(point):
    return ((point[0] - 90.4) * 101880, (point[1] - 23.82) * 110760)


def source_records(path):
    """Leave national node storage to libosmium. Retain only the Dhaka study area."""
    reader = osmium.FileProcessor(str(path), osmium.osm.NODE | osmium.osm.WAY)
    reader = reader.with_locations("flex_mem")
    reader = reader.with_filter(osmium.filter.KeyFilter(
        "highway", "building", "amenity", "railway", "public_transport", "traffic_calming"))
    for item in reader:
        tags = item.tags
        if item.is_node():
            if not (tags.get("highway") in ("bus_stop", "traffic_signals", "crossing")
                    or tags.get("public_transport") in ("platform", "stop_position")
                    or tags.get("amenity") in ("fuel", "bus_station") or "traffic_calming" in tags):
                continue
            pts = [[item.lon, item.lat]]
            refs = [item.id]
            typ = "node"
        else:
            if len(item.nodes) < 2 or not item.nodes[0].location.valid():
                continue
            a = item.nodes[0]
            if not (90.365 < a.lon < 90.44 and 23.74 < a.lat < 23.9):
                continue
            pts = [[n.lon, n.lat] for n in item.nodes if n.location.valid()]
            refs = [n.ref for n in item.nodes if n.location.valid()]
            typ = "way"
        if not pts or not (90.365 < pts[0][0] < 90.44 and 23.74 < pts[0][1] < 23.9):
            continue
        keep = ("name", "name:en", "name:bn", "highway", "building", "building:levels",
                "lanes", "lanes:forward", "lanes:backward", "maxspeed", "bridge",
                "tunnel", "layer", "railway", "oneway", "junction", "ref", "access",
                "traffic_calming", "public_transport", "amenity", "bus", "toll", "footway")
        yield typ, item.id, {k: tags[k] for k in keep if k in tags}, pts, refs


def graph_from(records):
    graph = nx.DiGraph()
    roads = defaultdict(set)
    # Prefer through arterials and avoid the elevated toll expressway.
    costs = {"trunk": 1, "primary": 1.08, "secondary": 1.35, "tertiary": 1.85,
             "residential": 4, "unclassified": 3, "motorway": 2}
    for typ, fid, tags, pts, refs in records:
        h = tags.get("highway", "")
        road = h.removesuffix("_link")
        if typ != "way" or road not in costs or tags.get("access") in ("no", "private"):
            continue
        oneway = tags.get("oneway", "yes" if tags.get("junction") == "roundabout" else "no")
        factor = costs[road] * (1.3 if h.endswith("_link") else 1)
        if tags.get("toll") == "yes" or "expressway" in str(tags).lower():
            factor *= 15
        for nid, pos in zip(refs, pts):
            graph.add_node(nid, pos=pos)
        for u, v, a, b in zip(refs, refs[1:], pts, pts[1:]):
            dist = math.dist(xy(a), xy(b))
            if dist < .01:
                continue
            roads[u].add(v)
            roads[v].add(u)
            data = dict(tags=tags, way=fid, weight=dist * factor, length=dist)
            if oneway != "-1":
                graph.add_edge(u, v, **data, reverse=False)
            if oneway not in ("yes", "1", "true"):
                graph.add_edge(v, u, **data, reverse=True)
    return graph, roads


def route_from(graph, anchors):
    ids = []
    for a, b in zip(anchors, anchors[1:]):
        leg = nx.shortest_path(graph, a, b, weight="weight")
        ids.extend(leg[:-1])
    ids.append(anchors[-1])
    if len(set(ids)) != len(ids):
        raise ValueError("Route doubles back. Check southbound via nodes.")
    return ids


def number(s, fallback):
    m = re.search(r"\d+", str(s))
    return int(m[0]) if m else fallback


def lane_count(tags, backwards):
    key = "lanes:backward" if backwards else "lanes:forward"
    if key in tags:
        return number(tags[key], 2)
    if "lanes" not in tags:
        return 2
    lanes = number(tags["lanes"], 2)
    if tags.get("oneway", "no") in ("no", "0", "false"):
        lanes = max(1, lanes // 2)
    return lanes


ANCHORS = [3572394507, 98768729, 1581127323, 386845417]


def convert(records, anchors=ANCHORS):
    graph, roads = graph_from(records)
    ids = route_from(graph, anchors)
    points = [graph.nodes[i]["pos"] for i in ids]
    line = LineString(list(map(xy, points)))
    chain = [0.]
    edges = []
    junctions = []
    for i, (u, v) in enumerate(zip(ids, ids[1:])):
        edge = graph[u][v]
        tags = edge["tags"]
        road = tags.get("name:en", tags.get("name", tags["highway"].title()))
        bridge = tags.get("bridge", "no") != "no"
        area = ("Uttara" if points[i][1] > 23.859 else "Airport" if points[i][1] > 23.83
                else "Khilkhet" if points[i][1] > 23.82 else "Kuril" if points[i][1] > 23.805
                else "Banani" if points[i][1] > 23.783 else "Mohakhali" if points[i][1] > 23.766
                else "Farmgate")
        edges.append(dict(osm_way=edge["way"], road=road, area=area,
                          lanes=lane_count(tags, edge["reverse"]), lanes_inferred="lanes" not in tags,
                          speed=number(tags.get("maxspeed"), 50 if area != "Airport" else 60),
                          deck=5.6 if bridge else 0, bridge=bridge))
        if len(roads[u]) >= 3 and not bridge:
            other = roads[u] - {v, ids[i-1]}
            if other:
                branches = [graph.nodes[k]["pos"] for k in sorted(other)]
                junctions.append((u, points[i], chain[-1], branches))
        chain.append(chain[-1]+edge["length"])
    route_ways = {edge["osm_way"] for edge in edges}
    features = []
    service = []
    by_type = Counter()

    def add(kind, obj, geometry, coords, s, **more):
        features.append(dict(type="Feature", geometry=dict(type=geometry, coordinates=coords),
                             properties=dict(kind=kind, osm=obj, s=round(s, 2), **more)))
        by_type[kind] += 1

    # Reject distant records before constructing geometry.
    corridor = line.buffer(115)
    from shapely import prepare, intersects_xy
    prepare(corridor)
    control = []
    for typ, fid, t, pts, refs in records:
        if not intersects_xy(corridor, *xy(pts[0])) and t.get("bridge","no") == "no":
            continue
        h = t.get("highway")
        if h == "bus_stop" or t.get("bus") == "yes" and t.get("public_transport") == "platform":
            kind = "stop"
        elif t.get("amenity") == "fuel":
            kind = "fuel"
        elif h in ("footway", "pedestrian", "path", "steps") and t.get("bridge", "no") != "no":
            kind = "footbridge"
        elif "building" in t and len(pts) >= 4 and pts[0] == pts[-1]:
            kind = "building"
        elif h in ("traffic_signals", "crossing") or "traffic_calming" in t:
            kind = "signal" if h == "traffic_signals" else "crossing" if h == "crossing" else "bump"
        elif t.get("railway") in ("subway", "light_rail", "monorail") and typ == "way":
            kind = "metro"
        elif h in ("trunk", "primary", "motorway", "trunk_link", "primary_link", "motorway_link", "secondary", "secondary_link") and t.get("bridge") == "yes":
            if fid in route_ways:
                continue
            kind = "flyover"
        else:
            continue
        obj = f"{typ}/{fid}"
        loc = Point(xy(pts[0]))
        kwargs = {"tags": t}
        geom, coords = "Point", pts[0]
        if kind == "building":
            shape = Polygon(list(map(xy, pts)))
            if not shape.is_valid or shape.area < 30 or shape.distance(line) < 10:
                continue
            loc = shape.centroid
            if loc.distance(line) > 72:
                continue
            kwargs["levels"] = min(28, number(t.get("building:levels"), 2+fid % 7))
            geom, coords = "Polygon", [pts]
        elif kind in ("footbridge", "metro", "flyover"):
            if len(pts) < 2:
                continue
            way = LineString(list(map(xy, pts)))
            if way.distance(line) > (12 if kind == "footbridge" else 115):
                continue
            # Subdivide long elevated ways at chunk scale for streaming.
            for a, b in zip(pts, pts[1:]):
                mid = LineString([xy(a), xy(b)]).centroid
                if mid.distance(line) < 120:
                    add(kind, obj, "LineString", [a, b], line.project(mid), **kwargs)
            continue
        elif kind in ("signal", "crossing", "bump"):
            if loc.distance(line) > 6:
                continue
        elif kind == "stop" and loc.distance(line) > 50:
            continue
        elif kind == "fuel" and len(pts) > 1:
            coords = pts[0]
        s = line.project(loc)
        here = line.interpolate(s)
        ahead = line.interpolate(min(s+3, line.length))
        lateral = ((loc.x-here.x)*(ahead.y-here.y)-(loc.y-here.y)*(ahead.x-here.x))/3
        if kind in ("crossing", "signal"):
            control.append(s)
        add(kind, obj, geom, coords, s, x=round(lateral, 2), **kwargs)

    for u, pt, s, branches in junctions:
        add("junction", f"node/{u}", "Point", pt, s, branches=branches,
            controlled=any(abs(s-c) < 22 for c in control))
    stops = [f["properties"] for f in features if f["properties"]["kind"] == "stop"]
    for bus_id, name in TIMETABLE:
        f = next((p for p in stops if p["osm"] == f"node/{bus_id}"), None)
        if not f:
            raise ValueError(f"Missing stop {bus_id} near {name}")
        service.append(dict(s=f["s"], name=name, osm=f["osm"]))
    service.sort(key=lambda p: p["s"])
    if not service or service[-1]["name"] != "Farmgate":
        raise ValueError("Missing terminus. Check OSM IDs and update TIMETABLE.")
    main = dict(type="Feature", geometry=dict(type="LineString", coordinates=points),
                properties=dict(kind="route", edges=edges, service=service, nodes=ids,
                                length_m=round(line.length, 2)))
    print(f"{line.length:.1f} m", by_type, service)
    return dict(type="FeatureCollection", attribution="© OpenStreetMap contributors, ODbL 1.0",
                license="https://opendatacommons.org/licenses/odbl/1-0/",
                features=[main]+sorted(features, key=lambda f: f["properties"]["s"]))


TIMETABLE = [
    (5146833065, "House Building"), (12086922775, "Azampur"), (5134451465, "Rajlakshmi"),
    (4737734596, "Jashimuddin"), (3572490148, "Airport"), (12082231857, "Kawlar"),
    (12079844924, "Le Meridien"), (3556399555, "Khilkhet"), (3498521660, "Kuril"),
    (3556407246, "Shewra"), (12078060832, "MES"), (12073101669, "Navy Mor"),
    (12073100375, "Banani"), (12073086780, "Chairman Bari"),
    (12009429417, "Jahangir Gate"), (11934785542, "Bijoy Sarani"), (2320379589, "Farmgate"),
]


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("osm", type=Path)
    parser.add_argument("destination", type=Path)
    args = parser.parse_args()
    result = convert(list(source_records(args.osm)))
    args.destination.write_text(json.dumps(result, separators=(",", ":"), ensure_ascii=False)+"\n", encoding="utf8")
