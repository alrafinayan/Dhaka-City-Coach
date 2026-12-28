# Dhaka route data

© [OpenStreetMap contributors](https://www.openstreetmap.org/copyright). The bundled OSM-derived intercity data is available under the [Open Database License 1.0](https://opendatacommons.org/licenses/odbl/1-0/). Preserve attribution and respect the ODbL share-alike terms when redistributing or modifying the data.

## Active Mirpur 10 to Jatrabari service

The supplied Astra V3 game pack provides the 12 stop coordinates, fares and map lines. The game fits cubic curves through the stops and two additional control points near Motijheel. The centreline includes a short approach and exit. Road width, signals, bridges, roadside models and elevated metro are simulated. The seven background lines on the city map are illustrative. They do not add selectable services. The active city geometry is not a street survey. The former Airport railway file is excluded from the APK. Both highway maps and their return variants continue to use the intercity data below.

The converted resources are committed. To regenerate from the author's ZIP, install NumPy and Pillow with RAQM and run `python3 tools/astra.py path/to/dhaka-bus-game-astra-pack-v3.zip`. This rewrites the city GeoJSON, map lines, mesh library and two texture atlases. The matching stop signs and voice clips are already in the repository. Use `python3 tools/voices.py --city` with the speech dependencies to regenerate just the city announcements. Verify permission to distribute the pack before publishing.

## Historical Uttara extract, retired in 1.33.0

The source is the [Geofabrik Bangladesh extract](https://download.geofabrik.de/asia/bangladesh.html), OSM replication timestamp 2026-12-19T21:20:56Z. The country file is not needed to play or build. The URL below identifies the snapshot used. Geofabrik rotates extracts. If it has expired, use a retained copy with the same checksum to reproduce the exact data, or review changed anchors and service stops against a newer vintage.

```bash
python3 -m venv ../mapenv
source ../mapenv/bin/activate
python -m pip install -r tools/requirements.txt
curl -fL https://download.geofabrik.de/asia/bangladesh/bangladesh-261219.osm.pbf -o ../bangladesh.osm.pbf
echo '60aa845223b0ae9c59df0ddcd2d3e6d29aa7127bfc586e271cc25b12b7acb55d  ../bangladesh.osm.pbf' | sha256sum -c -
python tools/convert.py ../bangladesh.osm.pbf ../retired-uttara.geojson
```

The converter also reads OSM XML via libosmium. It filters Dhaka, builds a directed graph from highway ways and computes weighted paths between four OSM node anchors. It favours through roads and avoids the elevated toll expressway. The first GeoJSON feature contains the original longitude and latitude pairs, 316 edges from 19 ways, ordered node IDs, edge attributes and the service timetable. Distances are local planar metres. Remaining features preserve OSM references and their projected distance along the service. The file includes 899 building polygons, 74 stop features, 74 junctions, 13 fuel features, 10 signal nodes and individual footbridge and flyover segments. A segmented way may account for several features.

## Historical interpretation of the Uttara route

* Southbound is the playable direction. Each metre is sampled along the mapped carriageway. A short filter rounds joins. The opposite carriageway, dividers and pavement widths are generated. Side streets are visual branches. This is a corridor simulation with no free routing.
* The named pickup service is a game timetable. Stop nodes may represent opposite-side platforms or positions in a traffic lane. The stop distance is projected onto the service line, with a boarding bay on the left. Nearby roadside markers retain their mapped positions.
* OSM lacks lane tags on 35 edges. The converter marks those counts as inferred, defaults to two lanes and uses 50 or 60 km/h where speed tags are absent. The renderer tapers changing road width. Deck heights, gradients, signal timing and pedestrian schedules are simulated.
* The loader extrudes suitable footprint polygons with tagged or deterministic floor counts. Footprints that would overlap the generated road are skipped. Shop signs, architecture, utility lines, fields, the Farmgate metro approach, skyline and vehicle liveries are illustrative. A short straight road behind the start keeps rear views covered.
* Change `ANCHORS` and `TIMETABLE` in `tools/convert.py` to select a different service in the study area. Moving beyond Dhaka also requires adapting the bounding box, local metric projection, district hints and tests. No online map SDK, Google tiles or runtime requests are used.

Version 1.2 includes 506 elevated road segments, 86 pedestrian bridge segments and 13 metro segments. Adjacent pedestrian bridge segments are grouped into a single covered walkway across the simulated lanes with stairs and rails. Deck shapes, pier spacing and elevations are approximate. These segment counts include multiple parts of individual structures.

## Gabtoli to Chapai Nawabganj

The intercity service uses the same Geofabrik snapshot and ODbL terms. Its directed road graph uses mapped OSM node connections and one-way tags, with lower weights for main highways. The 3,269 coordinates in `game/data/chapai.geojson` cover about 295.45 km via N5, N540, N4, N405, N507 and the N6 corridor including bypasses. Longitude and latitude are scaled to a local plane. The playable route samples the path every five metres with curvature smoothing and an aligned departure lane in place of the initial terminal turn. Bridge heights are illustrative. Lane counts use OSM tags with a one or two lane limit per side. Speed limits, bay locations, pedestrian bridges, roadside markets, towns, orchards, toll plazas and the parallel rail crossing are game scenery and rules. The navigation route is continuous and fixed.

The intermediate cache includes OSM-derived highway data. Keep it outside the game directory. To regenerate using the same extract and the dependencies above, also install NumPy.

```bash
python -m pip install numpy
python tools/highways.py ../bangladesh.osm.pbf ../roads.jsonl
python tools/chapai.py ../roads.jsonl ../path.json
python tools/bake_highway.py ../path.json
```

`game/data/highway.bin` stores little-endian 32-bit floats. The first three fifths are XYZ triples, then the lane counts, then the speeds in metres per second. Both the GeoJSON and binary are packaged in the APK.

## Jatrabari to Inani Beach via Chattogram and Cox’s Bazar

The same Bangladesh snapshot and ODbL terms apply to coast.geojson and coast.bin. The LineString retains 6,151 coordinates selected by the directed road graph, through N1, the southbound carriageway of Shah Amanat Bridge, Kolatoli and Marine Drive. The polyline measures about 406.51 km using the game's planar projection. Each edge run includes the source OSM way ID. The 5 m render path smooths corners and junctions. Stop positions, lane transitions, speed restrictions, signals, bridge heights, buildings, shoreline offsets, hills and sea visuals are game approximations. The route is unsuitable for navigation.

Run these steps from the repository root with the dependencies listed above and NumPy installed.

```bash
python tools/highways.py ../bangladesh.osm.pbf ../east.jsonl --coast
python tools/chapai.py ../east.jsonl ../east-path.json --coast
python tools/bake_highway.py ../east-path.json --coast
```

Use Pillow with RAQM for the optional board atlas. Run `python tools/intercity_art.py --coast`. For the optional voice pack, use the local Bengali MMS model and dependencies described in README.md with `python tools/voices.py /path/to/mms-tts-ben --coast`.

## Historical Airport Road and rail corridor

The file game/data/rail.geojson is a derivative database © OpenStreetMap contributors, ODbL 1.0, from the Bangladesh snapshot listed above. Run `python3 tools/rail.py bangladesh.osm.pbf` after producing dhaka.geojson. Recreate the original sign artwork with `python3 tools/airport_art.py`.

The importer selects one connected rail path, samples it at 10 m intervals, combines adjacent crossing nodes and adds elevated service road segments around Terminal 3. Multiple tracks are simplified to one. The road crosses above the rail alignment near route kilometres 8.83 and 12.47. The model uses inferred heights. Gate arms, connecting side roads, station platforms, buildings, parked aircraft, the control tower and vehicle designs are artistic approximations. The terminal frontage is compressed toward the bus route for mobile visibility. There is no live train data or airport navigation.

## Intercity rail layer

`game/data/crossings.json` is derived from the same Bangladesh OSM extract © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright), available under ODbL 1.0. To regenerate, install the map requirements and NumPy and run `python3 tools/crossings.py ../bangladesh.osm.pbf` after creating the highway GeoJSON files.

The importer matches intersections to tagged level crossings within three metres, excludes bridge, tunnel and service ways, groups nearby tracks at a single barrier and stores the OSM IDs. It samples signed offsets at 20 m intervals along selected parallel stretches and simplifies each crossing locally to a tangent. Two gates are on the Chapai corridor and four are on the coastal route. Reverse trips use the same sites. This is selective coverage. Gatehouses, passenger services, ticket counters and the simulated train schedule are artistic or gameplay choices.
