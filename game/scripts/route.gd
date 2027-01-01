extends RefCounted

const SIZE := 200.0
const WIDTH := 3.55
var origin: Vector2
var length := 0.0
var edges: Array
var stops: Array
var chunks := {}
var road_events := {}
var city_lines:Dictionary={}
var path := PackedVector3Array()
var spans := PackedFloat32Array()
var lane_widths := PackedFloat32Array()
var limits := PackedFloat32Array()
var sections := PackedStringArray()
var district := PackedStringArray()

func local(ll: Array) -> Vector3:
	return Vector3((ll[0]-origin.x)*101880.0,0,(origin.y-ll[1])*110760.0)

# west retains its original meaning as the intercity data format.
var lines:=preload("res://scripts/lines.gd").new()
var west := false
var coast := false
var inbound := false
var toll_at := 105300.0
var boards := "west"

# Convert trip distance to the original highway's linear reference and back.
func station(s: float) -> float:
	return length-s if inbound else s

func reverse_service():
	# Depart from Cox's Bazar town, excluding the optional beach extension.
	# Roadsides are built every 20 m. Trim the unused terminal tail
	# so the mirrored toll booths and service bays fall on that grid.
	length=380480.0 if coast else floorf(length/20)*20
	var count := int(length/step)+1
	path.resize(count)
	lane_widths.resize(count)
	limits.resize(count)
	if coast: stops.resize(16)
	path.reverse()
	lane_widths.reverse()
	limits.reverse()
	stops.reverse()
	for stop in stops: stop.s=station(stop.s)
	plazas.reverse()
	for i in plazas.size(): plazas[i]=station(plazas[i])
	toll_at=station(112000)
	boards="cox_home" if coast else "chapai_home"

var plazas := PackedFloat32Array()

# A service remains reachable inside the parking bay. The wider scenery
# window used by bay_width must not keep a missed stop on the map.
const PARK_RANGE := 26.0
func next_service(s: float) -> int:
	for i in plazas.size():
		if plazas[i]-s> -PARK_RANGE: return i
	return -1

func near_plaza(s: float) -> int:
	for i in plazas.size():
		if s<=plazas[i]+90: return i
	return -1

var city:="dhaka"
var depot:=false

func garage_distance(s:float)->float:
	var gap:=INF
	for at in plazas: gap=minf(gap,absf(at-(32 if west else 0)-s))
	return gap

func bay_width(s: float) -> float:
	if depot and s<114: return 18.0*(1-smoothstep(62,114,s))
	var i := near_plaza(s)
	return 0.0 if i<0 else 6.4*(1-smoothstep(32,84,absf(s-plazas[i])))

# Intercity cross-section. Fade the passing strips out before narrow
# structures, rather than moving the bus sideways at a bridge boundary.
var outside := PackedFloat32Array()
var inside := PackedFloat32Array()

func bake_edges():
	outside.resize(path.size())
	inside.resize(path.size())
	for i in path.size():
		var at := station(i*step)
		var toll := not coast and (absf(at-105300)<14 or absf(at-112000)<14)
		if toll or river(i*step) or path[i].y>0.34: continue
		outside[i]=4.65
		if lane_widths[i]>1.83 and (coast or at<=15000 or (at>=104850 and at<=112400) or limits[i]<14):
			inside[i]=3.85
	for edge in [outside,inside]:
		for i in range(1,edge.size()):
			edge[i]=minf(edge[i],edge[i-1]+0.36)
		for i in range(edge.size()-2,-1,-1):
			edge[i]=minf(edge[i],edge[i+1]+0.36)

func verge(s: float) -> float:
	if not west: return 0
	var i := index(s)
	return lerpf(outside[i],outside[mini(i+1,outside.size()-1)],clampf(s/step-i,0,1))

func inner(s: float) -> float:
	if not west: return 0
	var i := index(s)
	return lerpf(inside[i],inside[mini(i+1,inside.size()-1)],clampf(s/step-i,0,1))

var step := 1.0

func _init(intercity := false, southeast := false, returning := false, area := "dhaka", yard := false):
	city=area
	depot=yard
	inbound=intercity and returning
	boards="coast" if southeast else "west"
	coast=southeast
	west=intercity
	if west:
		plazas=PackedFloat32Array([1600,65200,132000,211000,275100,338000,372000] if coast else [1900,46000,96000,151000,220000,267000])
		step=5
		var geo=JSON.parse_string(FileAccess.get_file_as_string("res://data/coast.geojson" if coast else "res://data/chapai.geojson"))
		stops=geo.features[0].properties.service
		edges=geo.features[0].properties.edges
		var raw := FileAccess.get_file_as_bytes("res://data/coast.bin" if coast else "res://data/highway.bin")
		var part := int(raw.size()/5)
		path=raw.slice(0,part*3).to_vector3_array()
		lane_widths=raw.slice(part*3,part*4).to_float32_array()
		limits=raw.slice(part*4).to_float32_array()
		length=(path.size()-1)*step
		if inbound: reverse_service()
		if depot: stops[0].s=maxf(180,stops[0].s)
		bake_edges()
		for i in ([1,3,4,6,7,8,9,11,12,13,15] if coast else [1,2,3,4,5,6,8,9,10,11,12]):
			var at: float=stops[stops.size()-1-i if inbound else i].s+(-156 if inbound else 156)
			var k := floori(at/SIZE)
			chunks[k]=[{"s":at,"kind":"footbridge"}]
		if coast:
			# Simulated busy crossings in the city and market approaches.
			for marker in [328,86500,149120,233256,234020,236460,238260,241640,243580,323000,380170,381240]:
				var at := station(marker)
				if at<0 or at>length: continue
				var key := floori(at/SIZE)
				if not chunks.has(key): chunks[key]=[]
				chunks[key].append({"kind":"signal","s":at})
		lines.load_data(self)
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.geojson"%city))
	assert(data != null, "Missing bundled GeoJSON")
	var route = data.features[0]
	var points: Array = route.geometry.coordinates
	origin = Vector2(points[0][0],points[0][1])
	edges = route.properties.edges
	stops = route.properties.service
	var poly := PackedVector3Array()
	var arc := PackedFloat32Array()
	for i in points.size():
		poly.push_back(local(points[i]))
		if i>0:
			length += poly[i].distance_to(poly[i-1])
		arc.push_back(length)
	var idx := 0
	var elevation := 0.0
	var widths := PackedFloat32Array()
	for metre in ceili(length)+1:
		while idx < edges.size()-1 and arc[idx+1] <= metre:
			idx += 1
		var edge = edges[idx]
		var t := clampf((metre-arc[idx]) / maxf(arc[idx+1]-arc[idx],0.001),0,1)
		path.append(poly[idx].lerp(poly[idx+1],t))
		widths.append(clampi(int(edge.lanes),1,5))
		limits.append(edge.speed / 3.6)
		sections.append(edge.road)
		district.append(edge.area)
		spans.append(float(edge.deck))
	# A short moving average rounds sharp joins. The wider filters taper
	# lane changes and infer approach gradients where OSM lacks elevations.
	var raw := path.duplicate()
	for i in path.size():
		var end := mini(path.size()-1,i+22)
		var start := maxi(0,i-22)
		var sum := 0.0
		for j in range(start,end+1):
			sum += widths[j]
		lane_widths.append(sum / (end-start+1))
		var p := Vector3.ZERO
		var k := mini(6,mini(i,path.size()-1-i))
		for j in range(i-k,i+k+1):
			p += raw[j]
		path[i] = p / (2*k+1)
		elevation = maxf(spans[i],elevation-0.06)
		path[i].y = elevation
	elevation = 0
	for i in range(path.size()-1,-1,-1):
		elevation = maxf(path[i].y,elevation-0.06)
		path[i].y = elevation
	city_lines={"roads":[]} if city!="dhaka" else JSON.parse_string(FileAccess.get_file_as_string("res://data/city-lines.json"))
	# Flat service lay-bys away from stops, junctions and raised decks.
	var due:=600
	for at in range(600,int(length)-100,20):
		if at<due or center(at).y>0.1 or absf(half(at-20)-half(at+20))>0.1: continue
		var clear:=true
		for st in stops:
			if absf(st.s-at)<100: clear=false
		if not clear: continue
		for f in data.features.slice(1):
			if f.properties.kind in ["junction","crossing","signal","level","fuel","footbridge"] and absf(f.properties.s-at)<64:
				clear=false
				break
		if clear:
			plazas.append(at)
			due=at+3000
	var previous_bridge := -100.0
	for i in range(1,data.features.size()):
		var feature = data.features[i]
		var f: Dictionary = feature.properties
		f.geo = feature.geometry
		if f.kind=="footbridge":
			# Several OSM segments often describe stairs and one shared span.
			if f.s-previous_bridge<47: continue
			previous_bridge=f.s
		var key := floori(f.s / SIZE)
		if not chunks.has(key):
			chunks[key] = []
		chunks[key].append(f)
		if f.kind in ["junction","signal","crossing","bump"]:
			if not road_events.has(key): road_events[key]=[]
			road_events[key].append(f)

func index(s: float) -> int:
	return clampi(floori(s/step),0,path.size()-1)

func center(s: float) -> Vector3:
	if s<0:
		return path[0]+(path[1]-path[0])*s/step
	if s>=length:
		return path[-1]+(path[-1]-path[-2]).normalized()*(s-length)
	var i := index(s)
	return path[i].lerp(path[i+1],s/step-i)

func pose(s: float, x := 0.0) -> Transform3D:
	var basis := Basis.looking_at((center(s+3)-center(s-3)).normalized(),Vector3.UP)
	return Transform3D(basis,center(s)+basis.x*x)

func half(s: float) -> float:
	var i := index(s)
	return lerpf(lane_widths[i],lane_widths[mini(i+1,path.size()-1)],clampf(s/step-i,0,1))*WIDTH*0.5

# Project both ends of a roadside object's footprint into its placement
# frame. Include the usable dirt shoulder, widening lanes and hotel pull-ins.
func outside_road(s:float,side:int,reach:float,depth:float,gap:=0.85) -> float:
	var t:=pose(s)
	var farthest:=0.0
	var steps:=maxi(1,ceili(reach/3.0))
	for k in range(-steps,steps+1):
		var at:=s+reach*k/steps
		var width:=half(at)
		var edge:=width+maxf(verge(at),bay_width(at)) if side<0 else (3*width+median(at)+verge(at) if west else width+8.2)
		var v:=pose(at,edge*side).origin-t.origin
		farthest=maxf(farthest,v.dot(t.basis.x)*side)
	return side*(farthest+depth+gap)

func river(s: float) -> bool:
	s=station(s)
	if coast:
		return (s>=244140 and s<245100) or (s>=24520 and s<25440) or (s>=37080 and s<38720)
	return s>=106000 and s<111360

func open_center(s: float) -> bool:
	if not west or center(s).y>=0.4: return false
	if coast: return half(s)<1.81
	if half(s)<1.81: return true
	# Country-road adaptation. Keep the mapped lane count and buffer width.
	var at := station(s)
	return at>15000 and (at<104850 or at>112400) and limits[index(s)]>=14

func has_divider(s: float) -> bool:
	var segment := floorf(s/4)*4
	if west: return half(segment)>3.14 and not open_center(segment) and not lines.near_gate(segment+2,23)
	for event in road_events.get(floori(segment/SIZE),[]):
		if event.kind=="junction" and absf(event.s-segment-2)<5.5: return false
	return true

func passing_space(s: float) -> float:
	# Reserve room to merge before a raised divider or bridge begins.
	if not open_center(s): return 0.0
	for j in range(1,22):
		if not open_center(s+5*j):
			return smoothstep(10.0,100.0,5*j-fposmod(s,5))
	return 1.0

func lanes(s: float) -> int:
	return maxi(1,floori(lane_widths[index(s)]+0.05))

func lane(s: float, number: int, direction := 1) -> float:
	var left := -half(s)
	if direction < 0:
		return half(s)+median(s)+WIDTH*(mini(number,lanes(s)-1) +0.5) if west else half(s)+1.1+WIDTH*(number+0.5)
	return minf(half(s)-WIDTH*0.5,left+WIDTH*(number+0.5))

func median(s: float) -> float:
	return inner(s)+0.2+0.9*(half(s)*2.0/WIDTH-1.0) if west else 1.1

func destination(s: float) -> int:
	if inbound:
		var at := station(s)
		var targets := [323100,243810,233420,149250,86620,39160,8950] if coast else [244631,203990,184800,134169,111360,81241,14863]
		for i in targets.size():
			if at>targets[i]: return 4+i
		return 11
	if coast:
		for tile in range(4,11):
			if s<stops[[4,6,9,10,13,15,17][tile-4]].s: return tile
		return 11
	if s<15000: return 4
	if s<81500: return 5
	if s<106000: return 6
	if s<134500: return 7
	if s<185000: return 8
	if s<204000: return 9
	if s<245000: return 10
	return 11

# Town traffic pockets are simulation zones, separate from the OSM geometry.
func market_traffic(s: float) -> bool:
	if west:
		return station(s)<3400 or (limits[index(s)]<14 and not river(s) and station(s)<383200)
	return s<2000 or (s>3120 and s<4170) or (s>5400 and s<8660) or (s>9950 and s<12150) or s>13750

func red_time(s: float,clock: float) -> float:
	return maxf(0,12.0-fposmod(clock+floorf(s*0.07),32.0))

func red(s: float, clock: float) -> bool:
	return red_time(s,clock)>0.0

# Identical seeded wheel-track locations in the road mesh and suspension model.
func pothole(key: int) -> Vector3:
	if key<0 or (key%7 not in [0,3] and key%11!=5): return Vector3.ZERO
	var at := key*SIZE+((74.0 if west else 98.0) if key==0 else 38.0+fposmod(key*61.0,119))
	if at>=length or center(at).y>0.3: return Vector3.ZERO
	var side := 1 if key%2==0 else -1
	return Vector3(lane(at,0)+side*1.07,at,0.48+0.12*(key%3))

var tracks := PackedVector3Array()
var marks := PackedFloat32Array()
var gates := PackedFloat32Array()
func load_rail():
	var features: Array=JSON.parse_string(FileAccess.get_file_as_string("res://data/rail.geojson")).features
	var rail: Dictionary=features.pop_front()
	marks=PackedFloat32Array(rail.properties.marks)
	gates=PackedFloat32Array(rail.properties.gates)
	for ll in rail.geometry.coordinates:
		tracks.append(local(ll))
	for i in range(1,tracks.size()):
		var key := floori(marks[i]/SIZE)
		if not chunks.has(key): chunks[key]=[]
		chunks[key].append({"kind":"rail","s":marks[i],"idx":i})
	for part in features:
		var f: Dictionary=part.properties
		f.geo=part.geometry
		var key := floori(f.s/SIZE)
		if not chunks.has(key): chunks[key]=[]
		chunks[key].append(f)

func track_pose(at: float) -> Transform3D:
	var u := clampf(at/10,0,tracks.size()-1.001)
	var i := floori(u)
	var axis := (tracks[i+1]-tracks[i]).normalized()
	return Transform3D(Basis.looking_at(axis,Vector3.UP),tracks[i].lerp(tracks[i+1],u-i))
