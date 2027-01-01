extends Node3D

const Vehicle = preload("res://scripts/vehicle.gd")
const Batch = preload("res://scripts/mesh.gd")
const Route = preload("res://scripts/route.gd")
const Stream = preload("res://scripts/stream.gd")
var ramp:=preload("res://scripts/ramp_traffic.gd").new()
var route: Route
var stream: Stream
var fleet := []
# One extra pooled unit is reserved for dispatch. Ordinary patrols remain on their own routes.
var unit:=Vehicle.new()
var responding:=false
var people := []
# Road-space coordinates of visible people, including passengers boarding.
var walkers := PackedVector2Array()
var crossing_phase := {}
var horn_cooldown := 0.0
var limbs := []
var rng := RandomNumberGenerator.new()
var spawn_timer := 0.0
var horn := false
var coach_frame := Transform3D.IDENTITY
var hit_side := 0.0
var hit_along := 5.2
var hit := 0.0
var clock := 0.0
var active := []
var eco := true
var safe := false
var queue_ahead := 0
var wet := false
var player_lamps:=false
var indicator := 0
var pace := 1.0
var player_s := 0.0
var lateral_speed:=0.0
var player_x := 0.0
var player_v := 0.0

func _ready():
	rng.seed=3971
	for i in 32:
		var car := Vehicle.new()
		add_child(car)
		car.build(i%8,i/8+1)
		fleet.append(car)
	add_child(ramp)
	add_child(unit)
	unit.build(2,2)
	unit.hide()
	for i in 24:
		var m := Batch.new()
		var cloth := Color(["2c687a","d3c4a4","8a3433","397b60","b28a42","e5dfd4","535577","932e5e"][i%8])
		var skin := Color(preload("res://scripts/cabin.gd").TONES[i%5])
		m.taper(Vector3(0,0.805,0),Vector3(0,1.06,0),Vector2(0.201,0.146),Vector2(0.174,0.124),cloth.darkened(0.08))
		m.taper(Vector3(0,1.05,0),Vector3(0,1.305,0),Vector2(0.176,0.123),Vector2(0.211,0.143),cloth)
		m.taper(Vector3(0,1.305,0),Vector3(0,1.403,0),Vector2(0.212,0.143),Vector2(0.092,0.095),cloth)
		m.oval(Vector3(0,1.311,0),Vector3(0.235,0.077,0.12),cloth)
		m.oval(Vector3(0,1.405,0),Vector3(0.079,0.112,0.084),skin)
		preload("res://scripts/cabin.gd").face_of(m,Vector3(0,1.59,0),i)
		if i%4==1:
			m.taper(Vector3(0,0.62,0),Vector3(0,0.94,0),Vector2(0.226,0.169),Vector2(0.187,0.133),cloth)
			m.oval(Vector3(0,1.71,0),Vector3(0.12,0.058,0.129),Color("eee8d9"))
		if i%4==3:
			m.beam(Vector3(-0.12,1.41,-0.075),Vector3(0.14,1,-0.15),0.108,cloth.lightened(0.35))
			m.beam(Vector3(0.14,1,-0.15),Vector3(0.17,0.69,-0.095),0.10,cloth.lightened(0.35))
		else:
			m.beam(Vector3(0,1.35,-0.103),Vector3(0,1,-0.15),0.015,cloth.darkened(0.36))
			for side in [-1,1]:
				m.beam(Vector3(side*0.09,1.39,-0.073),Vector3(side*0.047,1.278,-0.143),0.049,cloth.lightened(0.2))
		if i%3==0:
			m.beam(Vector3(-0.15,1.35,-0.14),Vector3(0.21,0.9,-0.14),0.041,Color("392822"))
			m.box(Vector3(0.21,0.85,-0.07),Vector3(0.138,0.29,0.31),Color("704226"))
		if i%4==3:
			for k in 4:
				m.beam(Vector3(-0.18,1.26-k*0.05,-0.121),Vector3(0.17,1.05-k*0.05,-0.166),0.019,Color("efbe78"))
			m.oval(Vector3(0,1.28,0.117),Vector3(0.197,0.29,0.091),cloth.lightened(0.18))
		elif i%4==2:
			m.rounded(Vector3(0,1.11,0.19),Vector3(0.37,0.45,0.21),0.056,Color("263344"))
			for j in [-1,1]:
				m.beam(Vector3(j*0.133,1.38,-0.083),Vector3(j*0.14,0.94,-0.121),0.038,Color("302926"))
		elif i%4==1:
			for k in 4: m.box(Vector3(0,1.295-0.068*k,-0.15),Vector3(0.019,0.019,0.017),Color("b98b4b"))
		var obj := m.finish(self,"solid",43)
		obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		# Distant figures need just one draw, also used by the mirror cameras.
		var silhouette:=Batch.new()
		silhouette.box(Vector3(0,0.44,0),Vector3(0.31,0.88,0.21),Color("343342"))
		silhouette.box(Vector3(0,1.09,0),Vector3(0.49,0.73,0.3),cloth)
		silhouette.box(Vector3(0,1.605,0),Vector3(0.26,0.35,0.26),skin)
		var distant:=silhouette.finish(obj,"solid",123)
		distant.visibility_range_begin=43
		obj.layers=16
		var pair := []
		for j in [-1,1]:
			var leg := Batch.new()
			var pants := Color(["283038","4b4036","293c4d"][i%3])
			leg.taper(Vector3(0,0.056,0),Vector3(0,-0.401,-0.024),Vector2(0.097,0.125),Vector2(0.071,0.085),pants)
			var thigh := leg.finish(obj,"solid",43)
			thigh.layers=16
			thigh.position=Vector3(j*0.098,0.81,0)
			var shin := Batch.new()
			shin.taper(Vector3(0,0.019,0),Vector3(0,-0.36,0.024),Vector2(0.075,0.087),Vector2(0.064,0.076),pants.darkened(0.04))
			shin.rounded(Vector3(0,-0.37,-0.04),Vector3(0.145,0.114,0.271),0.045,Color("302922"))
			var knee := shin.finish(thigh,"solid",43)
			thigh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			knee.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			knee.layers=16
			knee.position=Vector3(0,-0.377,-0.024)
			var sleeve := Batch.new()
			sleeve.taper(Vector3(0,0.025,0),Vector3(j*0.048,-0.25,0.042),Vector2(0.071,0.086),Vector2(0.062,0.076),cloth)
			sleeve.oval(Vector3(j*0.048,-0.26,0.032),Vector3(0.055,0.082,0.057),skin,6)
			sleeve.taper(Vector3(j*0.05,-0.275,0.038),Vector3(j*0.05,-0.532,-0.086),Vector2(0.054,0.057),Vector2(0.034,0.038),skin)
			sleeve.oval(Vector3(j*0.05,-0.555,-0.10),Vector3(0.054,0.083,0.056),skin,6)
			var arm := sleeve.finish(obj,"solid",43)
			arm.layers=16
			arm.position=Vector3(j*0.19,1.322,0)
			pair.append(thigh)
			pair.append(knee)
			pair.append(arm)
		obj.scale=Vector3.ONE*(0.92+0.035*(i%5))
		limbs.append(pair)
		obj.visible=false
		people.append(obj)

func dispatch() -> bool:
	if unit.enabled: return true
	for distance in [63,79,95,49,116,135,155,35,24,15,11]:
		var at:float=player_s-distance
		if at<2 or not stream.active.has(floori(at/200)): continue
		if route.west and route.lines.near_gate(at,36): continue
		for lane in route.lanes(at):
			var x:=route.lane(at,lane)
			var clear_path:=true
			for c in active:
				if absf(c.x-x)<2.65 and absf(c.s-at)<c.length*0.5+7:
					clear_path=false
					break
			for person in walkers:
				if absf(person.x-at)<9 and absf(person.y-x)<1.9: clear_path=false
			if not clear_path: continue
			unit.x=x
			unit.s=at
			unit.dir=1
			unit.lane=lane
			unit.target=lane
			unit.speed=clampf(player_v+4,0,minf(49,distance*0.45))
			unit.cruise=21
			unit.scan_in=0
			unit.courtesy=0
			unit.warning=0
			unit.dwell=0
			unit.rethink=0
			unit.brake_time=0
			unit.restart_delay=0
			unit.reaction=0
			unit.stuck=0
			unit.acceleration=0
			unit.patience=0.08
			unit.transform=route.pose(at,x)
			unit.enabled=true
			unit.show()
			active.append(unit)
			return true
	return false

func clear():
	ramp.hide()
	unit.enabled=false
	unit.hide()
	responding=false
	walkers.clear()
	crossing_phase.clear()
	horn_cooldown=0
	for c in fleet:
		c.enabled=false
		c.visible=false
	active.clear()
	spawn_timer=0

# Only seed the scene when entering it. Subsequent traffic comes from
# beyond the near view so the driver never sees a queue appear.
func spawn():
	var busy := route.market_traffic(player_s)
	var entering:=stream.junction!=null and active.is_empty() and clock<1 and absf(stream.junction.site-player_s)<135
	var seeding:=busy and active.is_empty() and clock<1
	var lanes:=mini(4,mini(route.lanes(player_s+23),route.lanes(player_s+76)))
	var fronts: Array[float]=[]
	var line:=INF
	for group in stream.signals.values():
		for sig in group:
			if sig[0]-player_s>44 and sig[0]-player_s<93 and route.red(sig[0],clock):
				line=minf(line,sig[0])
	for j in lanes: fronts.append((line if is_finite(line) else player_s+72)-2.5-j*0.43)
	var quota:=19 if safe else 23 if eco else 32
	var rows:=0
	var alongside:=0
	var approaching:=0
	for other in active:
		if other.dir<0 and other.s>player_s: approaching+=1
	var lo := maxf(4,stream.first*200+4)
	var hi := minf(route.length-6,(stream.last+1)*200-5)
	for car: Vehicle in fleet:
		if active.size()>=quota: break
		if route.west and car.kind in [3,4] and route.limits[route.index(player_s)]>14: continue
		if car.enabled:
			continue
		for attempt in 5:
			var s := rng.randf_range(lo,hi)
			var dir := -1 if rng.randf()<0.31 else 1
			var packed:=seeding and not car.service and rows<mini(lanes*4,quota-6) and attempt==0
			if busy and clock>1:
				if approaching<4: dir=-1
				elif dir>0 and attempt<4:
					s=rng.randf_range(player_s+156,player_s+254)
			if clock>1 and dir<0 and hi>player_s+355:
				s=rng.randf_range(player_s+355,hi)
			var lane := rng.randi_range(0,(route.lanes(s) if dir==1 else (route.lanes(s) if route.west else 2))-1)
			var beside:=seeding and is_finite(line) and lanes>=3 and rows>=quota-6 and alongside<2 and not car.service and attempt==0
			if beside:
				lane=1+alongside
				s=player_s+5.5-alongside*8
				dir=1
				alongside+=1
				if lane>=route.lanes(s) or absf(route.lane(s,lane)-player_x)<3.4: continue
			elif packed:
				lane=rows%lanes
				rows+=1
				dir=1
				s=fronts[lane]-car.length*0.5
				if lane>=route.lanes(s): continue
			elif seeding:
				dir=-1 if approaching<4 else 1
				s=player_s+rng.randf_range(113,285)
				lane=0 if dir<0 else rng.randi_range(0,route.lanes(s)-1)
			elif clock<1 and car.get_index()<5:
				s=player_s+32+car.get_index()*23
				dir=-1 if car.get_index()==1 else 1
				lane=mini(1,route.lanes(s)-1) if car.get_index()==0 else 0
			if car.service and attempt==0 and clock<1:
				dir=1 if car.service==1 else -1
				lane=0
				s=player_s+(155 if dir>0 else 188)
			if entering and attempt==0 and not car.service:
				# Stagger through traffic behind and ahead for both travel directions.
				var id:=car.get_index()
				dir=-1 if (id/8+id%3)%2==0 else 1
				if id==0: dir=1
				lane=(id/8+id+1)%2
				s=player_s-23-(id/8)*39.0-id%4*12 if id%8 in [0,1,6,7] else player_s+54+(id/8)*22.0+id%2*15
			if clock<=1 and not entering and dir<0 and s-player_s<165:
				s=player_s+165+float(car.get_index()%7)*19
				lane=mini(lane,route.lanes(s)-1)
			if route.west and route.lines.near_gate(s,route.lines.STOP+car.length*0.5+2.0): continue
			var clearance:=16.0 if packed else 40.0 if route.west and s<player_s else 23.0
			if entering: clearance=16.0
			if clock>1: clearance=355.0 if dir<0 else 105.0
			if (not beside and absf(player_s-s)<clearance) or s>hi or s<lo or not stream.active.has(floori(s/200)):
				continue
			if route.west and not route.coast and dir==1 and s>route.toll_at-210 and s<route.toll_at+35: continue
			var x := route.lane(s,lane,dir)
			var free := true
			for other in active:
				var space: float=(other.length+car.length)*0.5+2.25 if packed else 18.0
				if absf(other.s-s)<space and absf(other.x-x)<3.15:
					free=false
					break
			if not free:
				continue
			car.dir=dir
			car.lane=lane
			car.target=lane
			car.s=s
			car.x=x
			car.patience=rng.randf()
			car.courtesy=0
			car.yield_side=0
			car.acceleration=0
			car.scan_in=0
			car.bend_limit=INF
			car.leader_speed=INF
			car.cruise=Vehicle.CRUISE[car.kind]*lerpf(1.15,0.85,car.patience)
			if route.west and car.kind not in [3,4]: car.cruise*=1.55
			if car.service==2: car.cruise=26
			car.speed=minf(car.cruise,route.limits[route.index(s)])
			car.restart_delay=0.0
			if beside: car.speed=1.65
			if packed:
				fronts[lane]=s-car.length*0.5-rng.randf_range(2.7,4.1)
				car.speed=0.0 if is_finite(line) else minf(car.speed,2.1+car.patience*2)
			if dir<0: approaching+=1
			car.last_stop=-1
			car.dwell=0
			car.stuck=0
			car.brake_time=0
			car.reaction=0
			car.rethink=0
			car.warning=0
			if car.city_logo:
				car.city_logo.visible=not route.west
				car.west_logo.visible=route.west
				car.west_logo.material_override=Batch.material(route.boards if dir==1 else ("coast" if route.coast else "west"))
			car.enabled=true
			car.visible=true
			active.append(car)
			break

# In route coordinates the forward detection box bends with the spline.
# Compare longitudinal extents as well as widths to account for coaches.
func gap(car: Vehicle, x: float, merging: bool) -> float:
	var nearest := 165.0
	if not merging: car.leader_speed=INF
	for other: Vehicle in active:
		if other==car or car.dir!=other.dir: continue
		var width := (car.width+other.width)*0.5+0.32
		if absf(other.x-x)>width:
			# Reserve space for another driver already signalling into this lane.
			if not merging or other.target==other.lane or absf(route.lane(other.s,other.target,other.dir)-x)>width: continue
		var ahead := (other.s-car.s)*car.dir
		var margin := (car.length+other.length)*0.5
		if merging and ahead<=0 and -ahead<margin+3+pace*(other.speed*0.7+maxf(0,other.speed-car.speed)*2):
			return 0.0
		if ahead>0 and ahead-margin<nearest:
			nearest=ahead-margin
			if not merging: car.leader_speed=other.speed
	if absf(player_x-x)<car.width*0.5+1.62:
		var ahead := (player_s-car.s)*car.dir
		var margin := 5.3+car.length*0.5
		if merging and ahead<=0 and -ahead<margin+3+pace*(absf(player_v)*0.7+maxf(0,player_v-car.speed)*2):
			return 0
		if ahead>0 and ahead-margin<nearest:
			nearest=ahead-margin
			if not merging: car.leader_speed=maxf(0,player_v*car.dir)
	return nearest

func plan_speed(c: Vehicle, dt: float) -> float:
	# Sample upcoming curvature at staggered intervals, not every frame.
	c.scan_in-=dt
	if c.scan_in<=0:
		c.scan_in=0.24+0.13*c.patience
		var look := c.dir*clampf(c.speed*pace*0.9,9,32)
		var mid := route.center(c.s+look)
		var bend := (mid-route.center(c.s)).angle_to(route.center(c.s+2*look)-mid)
		var lateral := 1.55 if c.kind in [0,5,6] else 2.3
		c.bend_limit=sqrt(lateral*absf(look)/maxf(0.001,bend))
		if c!=unit or not responding:
			c.bend_limit=minf(c.bend_limit,route.limits[route.index(clampf(c.s+look,0,route.length-1))])
	if c==unit and responding:
		var catchup:=clampf(player_v+(player_s-c.s-10)*0.45,0,57)
		return minf(catchup,c.bend_limit*1.55)*(0.9 if wet else 1.0)
	return minf(c.cruise,minf(c.bend_limit,route.limits[route.index(c.s)]))*(0.86 if wet else 1.0)

func follow(c: Vehicle, desired: float, room: float, dt: float, obstacle: bool, danger := false):
	var heavy := c.kind in [0,5,6]
	var headway := 0.92+c.patience*0.72+(0.32 if heavy else 0.0)+(0.52 if wet else 0.0)
	var lead := 0.0 if obstacle else c.leader_speed
	var free := maxf(0,room-2.35)/pace
	var braking := 2.3 if wet else 3.45
	if lead<INF:
		# Match a moving leader, while reserving space to stop if it brakes.
		var match_speed := (free+lead*1.4)/(headway+1.4)
		if lead<0.15: match_speed=0.0 if free<0.18 else sqrt(3.6*free)
		desired=minf(desired,minf(match_speed,sqrt(lead*lead+2*braking*free)))
		if free<=0: desired=0
	var urgent := (lead<INF and c.speed>lead and free<(c.speed*c.speed-lead*lead)/(2*braking)+c.speed*0.35) or c.brake_time>0
	var power := (1.55 if heavy else 2.85)*(1.1-0.32*c.patience)
	var demand := clampf((desired-c.speed)*1.65,-braking,power)
	if urgent or danger:
		c.acceleration=-8.2
	else:
		c.acceleration=move_toward(c.acceleration,demand,dt*(3.4 if heavy else 5.6))
	if desired==0 and c.speed<0.18:
		c.speed=0
		c.acceleration=0
	elif c.speed>desired and c.acceleration<0:
		c.speed=maxf(desired,c.speed+c.acceleration*dt)
	elif c.speed<desired and c.acceleration>0:
		c.speed=minf(desired,c.speed+c.acceleration*dt)

# Test the actual horizontal body frames on both sets of axes. Mirrors
# and trim do not count. Allow a few cm for rounded corners and lean.
func body_contact(c: Vehicle) -> Vector2:
	var delta := c.position-coach_frame.origin
	var offset := Vector2(delta.x,delta.z)
	var a := Vector2(coach_frame.basis.x.x,coach_frame.basis.x.z).normalized()
	var b := Vector2(c.transform.basis.x.x,c.transform.basis.x.z).normalized()
	var depth := INF
	var normal := Vector2.ZERO
	for axis: Vector2 in [a,b,a.orthogonal(),b.orthogonal()]:
		var ra := 1.22*absf(axis.dot(a))+5.17*absf(axis.cross(a))
		var rb := (c.width*0.5-0.055)*absf(axis.dot(b))+(c.length*0.5-0.075)*absf(axis.cross(b))
		var separation := offset.dot(axis)
		var overlap := ra+rb-absf(separation)
		if overlap<=0: return Vector2.ZERO
		if overlap<depth:
			depth=overlap
			normal=-axis if separation<0 else axis
	return normal*depth

# Measure free space over the entire sweep, including the tail and the
# distance travelled while indicating. A pedestrian can enter after a beep.
func walking_gap(c: Vehicle, target_x: float) -> float:
	var margin := c.width*0.5+0.65
	if absf(target_x-c.x)>0.1: margin+=0.09*c.length
	var lo := minf(c.x,target_x)-margin
	var hi := maxf(c.x,target_x)+margin
	var nearest := INF
	for point in walkers:
		if point.y<lo or point.y>hi: continue
		var ds := (point.x-c.s)*c.dir
		if ds>=-c.length*0.5-0.6:
			nearest=minf(nearest,maxf(0,ds-c.length*0.5-0.6))
	return nearest

func room_to_move(c: Vehicle, target_x: float) -> bool:
	var look := maxf(16,c.speed*pace*2.6)
	if walking_gap(c,target_x)<look: return false
	for key in stream.walks:
		for walk in stream.walks[key]:
			if absf(walk-c.s)<look+c.length*0.5 and crossing(walk): return false
	return gap(c,target_x,true)>maxf(7,c.speed*pace)

func pull_target(c: Vehicle, side: int) -> float:
	if not route.west: return INF
	var reach := maxf(22,c.speed*pace*3)
	for fraction in [0.0,0.5,1.0]:
		var at: float=c.s+fraction*reach
		var available := route.verge(at) if side<0 else route.inner(at)
		if available<2.95 or route.bay_width(at)>0 or route.lanes(at)!=route.lanes(c.s):
			return INF
	return route.lane(c.s,c.lane)+side*2.85

# Oncoming drivers' left is positive road x. Check the entire swept strip,
# including the shoulder at the meeting point and the space behind a merge.
func meeting_line(c: Vehicle, home: float) -> float:
	var target := maxf(home,player_x+1.99+c.width*0.5)
	if target-home>3.75: return INF
	var reach := clampf((c.s-player_s)*c.speed/maxf(c.speed+player_v,1)+c.length,15,100)
	for i in 6:
		var at := c.s-reach*i/5
		if not route.open_center(at) or route.river(at): return INF
		var edge := 3*route.half(at)+route.median(at)+route.verge(at)
		if target+c.width*0.5+0.42>edge: return INF
	var lo := minf(c.x,target)-c.width*0.5-0.35
	var hi := maxf(c.x,target)+c.width*0.5+0.35
	for other: Vehicle in active:
		if other==c: continue
		var delta := c.s-other.s
		var buffer := (c.length+other.length)*0.5+2
		if delta>buffer+maxf(10,c.speed*pace*1.6) or delta< -buffer-pace*maxf(4,other.speed-c.speed)*1.8: continue
		if other.x+other.width*0.5>lo and other.x-other.width*0.5<hi: return INF
	if not room_to_move(c,target): return INF
	return target

func drive(c: Vehicle, dt: float):
	var dir := c.dir
	var s := c.s
	var lanes := route.lanes(s+dir*12) if dir==1 else (route.lanes(s) if route.west else 2)
	c.rethink=maxf(0,c.rethink-dt)
	c.dwell=maxf(0,c.dwell-dt)
	c.brake_time=maxf(0,c.brake_time-dt)
	c.reaction=maxf(0,c.reaction-dt)
	var desire := plan_speed(c,dt)
	var room := gap(c,c.x,false)
	var busy := route.market_traffic(s)
	if c!=unit and busy and (not route.west or route.limits[route.index(s)]<14):
		desire=minf(desire,10.8-1.9*c.patience)
	# Leave a gap for a signalling coach in the adjoining lane.
	var side := c.x-player_x
	var invited := dir>0 and player_s>s+7 and player_s-s<45 and absf(side)>2.35 and absf(side)<5.1 and ((indicator==1 and side<0) or (indicator==2 and side>0))
	if invited:
		desire=minf(desire,maxf(0,player_v-1.5+c.patience))
		c.rethink=maxf(c.rethink,1.2)
	var aim := c.x
	if c==unit and responding:
		# Even when the bus is on the shoulder, hold a full car gap behind it.
		var buffer:=maxf(0,player_s-c.s-7.8)
		if buffer<=room:
			room=buffer
			c.leader_speed=maxf(0,player_v)
	# Anticipate a cut-in even without an indicator. A slow drift far away
	# does not block the lane. Only react to a closing gap.
	var clearance_time:=absf(side)/maxf(0.01,absf(lateral_speed))
	var closing_rate:=c.speed-player_v*dir
	var ahead:=(player_s-s)*dir-5.3-c.length*0.5
	if side*lateral_speed>0 and clearance_time<2.2 and closing_rate>0 and ahead>0 and ahead<closing_rate*pace*2.5+6:
		desire=minf(desire,maxf(0,player_v*dir)+ahead/(3.2*pace))
		c.rethink=maxf(c.rethink,0.75)
		if ahead<closing_rate*pace and horn_cooldown<=0 and ahead<28:
			horn=true
			c.reaction=1.65
			horn_cooldown=3
	var behind_bus := dir==1 and player_s>s and player_s-s<24 and absf(player_x-c.x)<1.65+c.width*0.5
	# Anticipate a coach passing across the painted centre before bumper contact.
	var home := route.lane(s,c.lane,dir)
	var separation := s-player_s
	var approach_speed := maxf(1,player_v+c.speed)*pace
	var yielding := dir<0 and player_v>0 and separation> -10-c.length*0.5 and separation<clampf(approach_speed*5.4,100,245) and route.open_center(player_s) and player_x>route.half(player_s)-1.32 and absf(player_x-home)<c.width*0.5+1.98
	var refuge := INF
	if yielding:
		var distance := separation-5.4-c.length*0.5
		refuge=meeting_line(c,home)
		c.target=c.lane
		if is_finite(refuge):
			# Keep rolling while steering clear. The normal following controller
			# still enforces the actual bumper gap until the bodies separate.
			desire=minf(desire,6.6+3.2*smoothstep(12,100,distance))
		elif distance>0:
			var margin := maxf(6,player_v*pace*0.68)
			desire=minf(desire,minf(6.6,sqrt(maxf(0,distance-margin)*7.5/pace)))
		if distance<approach_speed*3.4: c.reaction=maxf(c.reaction,1.3)
	var serving := false
	if dir==1 and c.kind in [0,5]:
		for stop in route.stops:
			var dist: float = stop.s-s
			if dist< -2 or stop.s==c.last_stop:
				continue
			if dist<85:
				serving=true
				if c.lane==0:
					desire=minf(desire,sqrt(maxf(0,4.8*(dist-0.45)/pace)))
					if dist<0.95 and c.speed<1:
						c.dwell=3.3+c.patience*3.2
						c.last_stop=stop.s
			break
	c.courtesy=maxf(0,c.courtesy-dt)
	if c.courtesy>0:
		c.rethink=maxf(c.rethink,0.8)
		if player_s>c.s+12: c.courtesy=0
	if c.target>=lanes:
		c.target=lanes-1
		c.warning=0.44
	if c.lane==c.target and lanes>1 and c.rethink<=0 and not yielding and not behind_bus and c.speed>2 and room>5:
		var candidate := c.lane
		if serving and c.lane>0:
			candidate-=1
		elif not serving and c.leader_speed+1.1<desire and room<maxf(18,c.speed*pace*(2.65-c.patience*0.52)):
			candidate+=1 if c.lane+1<lanes else -1
		elif not serving and c.lane>0 and room>52:
			candidate-=1
		var required := maxf(10,c.speed*pace*0.92+5)
		if not serving and candidate<c.lane: required=maxf(required,c.speed*pace*2.75)
		if candidate>c.lane: required=maxf(required,room+7)
		if candidate!=c.lane and gap(c,route.lane(s,candidate,dir),true)>required and room_to_move(c,route.lane(s,candidate,dir)):
			c.target=candidate
			c.warning=0.75+c.patience*0.55
		c.rethink=0.72+c.patience*0.93
	if c.target!=c.lane:
		c.warning-=dt
		var target_x := route.lane(s,c.target,dir)
		c.blink.position.x=signf(target_x-c.x)*dir*(c.width*0.5-0.16)
		if c.warning<=0:
			var distance := gap(c,target_x,true)
			if room_to_move(c,target_x) and (not behind_bus or c.lane>=lanes):
				aim=target_x
				if distance<room:
					room=distance
					c.leader_speed=0
				if absf(c.x-target_x)<0.08:
					c.lane=c.target
			else:
				c.target=c.lane
	else:
		aim=route.lane(s,c.lane,dir)
	var pulling_over := false
	if c.courtesy>0 and c.yield_side!=0 and c.target==c.lane and not serving and not behind_bus:
		var pull_side := c.yield_side
		var pull := pull_target(c,pull_side)
		if is_finite(pull) and room_to_move(c,pull):
			c.warning=maxf(0,c.warning-dt)
			c.blink.position.x=pull_side*(c.width*0.5-0.16)
			pulling_over=true
			if c.warning<=0:
				aim=pull
				desire=minf(desire,7.5)
		else:
			c.courtesy=0
			c.yield_side=0
			aim=c.x
	if yielding:
		if is_finite(refuge):
			aim=refuge
			pulling_over=true
			c.blink.position.x=-(c.width*0.5-0.16)
		else:
			aim=c.x
	elif dir<0 and c.lane==c.target and c.x>home+0.15:
		if (absf(separation)<10+c.length*0.5 and absf(home-player_x)<1.96+c.width*0.5) or not room_to_move(c,home):
			aim=c.x
	# Check the return too. A bus or pedestrian can now occupy the old lane.
	if absf(aim-c.x)>0.1 and walking_gap(c,aim)<maxf(10,c.speed*pace*1.6):
		aim=c.x
	if c.lane==c.target and not pulling_over and absf(aim-c.x)>1.0 and gap(c,aim,true)<6:
		aim=c.x
	# Never steer back into an overtaking coach as the horn timer expires.
	if dir>0 and c.lane==c.target and absf(s-player_s)<7+c.length*0.5 and absf(c.x-player_x)>absf(aim-player_x) and absf(aim-player_x)<1.55+c.width*0.5:
		aim=c.x
	var waiting := false
	var at_light:=false
	var leader_gap := room
	if route.west and route.lines.closed:
		var clearance:float=route.lines.room(s,dir,c.length*0.5)
		if clearance<115:
			room=minf(room,clearance)
			at_light=true
			waiting=true
	for key in stream.signals:
		for sig in stream.signals[key]:
			var dist: float = (sig[0]-s)*dir-c.length*0.5
			if dist>=0 and dist<65 and route.red(sig[0],clock):
				room=minf(room,dist)
				at_light=true
				waiting=true
	for f in route.road_events.get(floori(s/200),[]):
		if f.kind=="junction" and (f.s-s)*dir>0 and (f.s-s)*dir<17:
			desire=minf(desire,6.2)
	for key in stream.walks:
		for walk in stream.walks[key]:
			var dist: float = (walk-s)*dir-c.length*0.5
			if dist>=0 and dist<42 and crossing(walk):
				room=minf(room,dist)
				waiting=true
	var person_gap := walking_gap(c,c.x)
	if person_gap<55:
		room=minf(room,person_gap)
		waiting=true
		if person_gap<9 and absf(c.s-player_s)<38 and horn_cooldown<=0 and c.reaction<=0:
			horn=true
			horn_cooldown=5.0
			c.reaction=1.7
	if room<3.5 and c.speed>3 and c.reaction<=0 and not waiting:
		c.reaction=1.8
		horn=horn or absf(player_s-s)<36
	# Brake lights in a queue clear a driver at a time after a green.
	if not busy or (room>14 and not at_light):
		c.restart_delay=0.0
	elif c.speed<0.18:
		if (at_light and room<3.2) or (c.leader_speed<0.25 and room<4.0):
			c.restart_delay=0.24+c.patience*0.45
		elif c.restart_delay>0:
			c.restart_delay=maxf(0,c.restart_delay-dt)
	if c.dwell>0 or c.brake_time>0 or (busy and c.restart_delay>0):
		desire=0
	var before_brake := c.speed
	follow(c,desire,room,dt,room<leader_gap,yielding and desire<c.speed-3)
	c.tail.visible=c.speed<before_brake-dt*0.38 or desire<c.speed-0.2 or c.speed<0.35
	c.headlights.visible=stream.night or c.reaction>1.21
	c.blink.visible=(c.target!=c.lane or pulling_over) and fmod(clock,0.74)<0.37

	# A stopped vehicle has zero lateral travel, including a pending merge.
	var travel := minf(c.speed*dt*pace,maxf(0,room-0.32))
	var dx := clampf(aim-c.x,-minf(1.6*dt,travel*0.17),minf(1.6*dt,travel*0.17))
	# Preserve distance to the outer lane when road width changes. Bound
	# shoulders using the actual carriageway, including oncoming vehicles.
	var next_s:=c.s+travel*dir
	var half:=route.half(next_s)
	var body_margin:=c.width*0.5+0.16
	var outer:=3*half+route.median(next_s)+route.verge(next_s) if route.west else half+8.2
	var outer_left:=-half-route.verge(next_s)+body_margin
	var outer_right:=outer-body_margin
	if dir>0: outer_right=half+route.inner(next_s)-body_margin
	else: outer_left=half+body_margin
	if travel>0:
		var shift:=route.lane(next_s,c.lane,dir)-route.lane(s,c.lane,dir)
		if absf(shift)<travel*0.5: c.x+=shift
		c.x=clampf(c.x+dx,outer_left,outer_right)
	c.s=next_s
	c.roll_wheels(travel)
	c.stuck=c.stuck+dt if (c.speed<0.4 or room<1) and not waiting and c.dwell<=0 else 0.0
	c.visible=absf(c.s-player_s)<(338 if dir<0 and c.s>player_s else (215 if stream.junction else 149 if eco else 228))
	if c==unit:
		c.visible=absf(player_s-c.s)<208
		c.headlights.visible=responding or stream.night
	if c.service:
		var left_flash := fmod(clock,0.64)<0.32
		var flashing:=c.service==2 or (c==unit and responding)
		c.beacons[0].visible=flashing and left_flash
		c.beacons[1].visible=flashing and not left_flash
	c.transform=route.pose(c.s,c.x)
	if dir<0:
		c.rotate_object_local(Vector3.UP,PI)
	if travel>0.001:
		c.rotate_object_local(Vector3.UP,-atan2(dx*dir,travel))
	if absf(c.s-player_s)<16 and (absf(player_v)>0.04 or travel>0.001):
		var push := body_contact(c)
		if push!=Vector2.ZERO:
			var local_right := route.pose(c.s,c.x).basis.x
			var normal := push.normalized()
			var across := normal.dot(Vector2(local_right.x,local_right.z))
			var along := normal.dot(Vector2(local_right.z,-local_right.x))
			var closing := -coach_frame.basis.z*player_v+c.transform.basis.z*c.speed
			var strength := maxf(1.5,Vector2(closing.x,closing.z).dot(normal))
			if strength>hit:
				hit=strength
				# Resolve the contact in the player's rotated frame, including reversing.
				var local:=coach_frame.affine_inverse()*c.position
				var right:=Vector2(coach_frame.basis.x.x,coach_frame.basis.x.z)
				var forward:=Vector2(-coach_frame.basis.z.x,-coach_frame.basis.z.z)
				if absf(normal.dot(right))>absf(normal.dot(forward)):
					hit_side=signf(normal.dot(right))
					hit_along=clampf(-local.z,-4.27,4.27)
				else:
					hit_side=clampf(local.x/1.3,-1,1)
					hit_along=5.2*signf(normal.dot(forward))
			c.reaction=1.6
			horn=true
			c.brake_time=6.0 if strength>=preload("res://scripts/patrol.gd").HEAVY_IMPACT else 0.64
			c.x+=across*(push.length()+0.035)
			c.s+=along*(push.length()+0.035)
			c.position=route.pose(c.s,c.x).origin
	if (c==unit and responding and c.s>player_s+32) or (c.dir<0 and c.s<player_s-152) or (c.stuck>19 and absf(c.s-player_s)>155) or not stream.active.has(floori(c.s/200)) or c.s>=route.length:
		c.enabled=false
		c.visible=false

func crossing(s: float) -> bool:
	return fmod(clock+floorf(s),26.0)<10.0

func stride(index: int, angle: float):
	var joints: Array=limbs[index]
	for k in 2:
		var swing := angle if k==0 else -angle
		joints[3*k].rotation.x=swing
		joints[3*k+1].rotation.x=minf(0,swing)*0.58
		joints[3*k+2].rotation.x=-swing*0.76


func occupied(at: float, lateral: float) -> bool:
	for c: Vehicle in active:
		if absf(c.s-at)<c.length*0.5+0.75 and absf(c.x-lateral)<c.width*0.5+0.68:
			return true
	return false

# Wait for traffic already between the shelter and the door to clear.
func boarding_clear(stop: float, door_s: float, door_x: float) -> bool:
	for c: Vehicle in active:
		if c.s+c.length*0.5<minf(stop-2,door_s)-1: continue
		if c.s-c.length*0.5>maxf(stop+2,door_s)+1: continue
		if c.x-c.width*0.5<door_x+0.35: return false
	return true

func pedestrians(boarding: float, dt := 0.0):
	walkers.clear()
	for key in crossing_phase.keys():
		if absf(key-player_s)>120 or not crossing(key): crossing_phase.erase(key)
	var count := 0
	var shown := 0
	for st in route.stops:
		if absf(st.s-player_s)>124:
			continue
		if boarding>0 and absf(player_s-st.s)<12:
			# Keep the boarding path clear between successive passengers.
			var edge := -route.half(st.s)-route.verge(st.s)-1.6
			for j in 7:
				walkers.append(Vector2(minf(st.s-2,player_s+4.45),lerpf(edge,player_x-1.35,j/6.0)))
		for j in 4:
			if count>=9:
				break
			var amount := clampf(boarding*4-j,0,1) if absf(player_s-st.s)<12 else 0.0
			var p: MeshInstance3D=people[count]
			var pos := lerpf(st.s+j-1.5,player_s+4.45,amount)
			var lateral := lerpf(-route.half(st.s)-1.6-route.verge(st.s),player_x-1.35,amount)
			if amount<1: walkers.append(Vector2(pos,lateral))
			p.transform=route.pose(pos,lateral)
			p.rotate_object_local(Vector3.UP,-1.52)
			p.position.y+=0.16+amount*0.51
			if amount<1: shown|=1<<count
			stride(count,sin(clock*7)*0.29 if amount>0 else 0.0)
			count+=1
	for key in stream.walks:
		for walk in stream.walks[key]:
			if absf(walk-player_s)>120 or count>=9 or not crossing(walk):
				continue
			var t: float=crossing_phase.get(walk,0.0)
			var start := -route.half(walk)-1-route.verge(walk)
			var finish := route.half(walk)+route.inner(walk)+0.12
			var next_t := minf(1,t+dt*0.105)
			var blocked := occupied(walk,lerpf(start,finish,next_t))
			if not blocked: t=next_t
			crossing_phase[walk]=t
			var x := lerpf(start,finish,t)
			walkers.append(Vector2(walk,x))
			var ped: MeshInstance3D=people[count]
			ped.transform=route.pose(walk,x)
			ped.rotate_object_local(Vector3.UP,-1.57)
			ped.position.y+=absf(sin(clock*7))*0.084
			shown|=1<<count
			stride(count,0 if blocked else sin(clock*7)*0.37)
			count+=1
			if absf(walk-player_s)<5.55 and absf(x-player_x)<1.51 and player_v>0.8:
				hit=maxf(hit,player_v)
	# Stable roadside groups walk between fixed points independent of the bus.
	# Fill spare pedestrian slots with shoppers. Keep crossing and
	# boarding priority without allocating new articulated meshes.
	if not route.west and route.market_traffic(player_s):
		var start_block:=floori(player_s/40)
		for block in range(start_block,start_block+3):
			var shop:=block*40.0+12.0
			if route.depot and shop<122: continue
			if not route.market_traffic(shop) or route.garage_distance(shop)<65 or block%3!=0: continue
			if shop<player_s-8 or shop>route.length-10 or route.center(shop).y>0.2: continue
			for j in 2:
				if count>=9: break
				var pos:=shop+j*1.12
				var x:=-route.half(pos)-1.27
				var customer: MeshInstance3D=people[count]
				customer.transform=route.pose(pos,x)
				customer.position.y+=0.17
				customer.rotate_object_local(Vector3.UP,(-0.47 if j==0 else -2.47)+0.18*sin(clock+block))
				stride(count,0.08*sin(clock*2+j))
				limbs[count][2].rotation.x=0.5+0.34*sin(clock*1.8+block)
				walkers.append(Vector2(pos,x))
				shown|=1<<count
				count+=1
	var section := floori(player_s/32)
	for k in range(section-1,section+4):
		var at := k*32.0+16
		if at<0 or at>route.length-15 or route.center(at).y>0.28: continue
		var sand:bool=route.coast and route.station(at)>=383200
		var town:bool=route.market_traffic(at) and (not route.west or route.limits[route.index(at)]<14)
		if not town and not sand: continue
		if route.garage_distance(at)<70 or (route.west and route.river(at)): continue
		if k%5 not in [0,3]: continue
		for j in (3 if sand else 1+posmod(k,2)):
			var slot := 9+posmod(k,5)*3+j
			var phase := fposmod(clock*(1.12+j*0.072)+k*8.39+j*14.7,48)
			var pos := at+12-absf(phase-24)
			if absf(pos-player_s)>118 or route.center(pos).y>0.28: continue
			var side := -1 if j!=1 else 1
			var width := route.half(pos)
			var right := 3*width+route.median(pos) if route.west else width+8.2
			var offset := (1.15 if route.open_center(pos) else 1.76)+0.26*j
			if not route.west and side<0: offset=1.88+0.18*j
			var lateral := -width-offset if side<0 else right+offset
			if route.depot and pos<120 and side<0: continue
			var beach := sand
			if beach and j==2: lateral=right+11.7
			if route.west and (not beach or j!=2):
				if side<0: lateral=-width-maxf(route.verge(pos)+0.64,route.bay_width(pos)+0.7)
				else: lateral=right+route.verge(pos)+0.62
			walkers.append(Vector2(pos,lateral))
			var person: MeshInstance3D=people[slot]
			person.transform=route.pose(pos,lateral)
			if phase>24: person.rotate_object_local(Vector3.UP,PI)
			var swing := sin(clock*(4.9+j*0.32)+k)
			person.position.y+=(-1.06 if beach and j==2 else (0.164 if town else 0.0))+0.029*absf(swing)
			stride(slot,swing*0.42)
			shown|=1<<slot
	for i in people.size(): people[i].visible=(shown&(1<<i))!=0

var priority_clock := 0.0
func clear_for_ambulance(van: Vehicle):
	for c: Vehicle in active:
		var lead := (c.s-van.s)*van.dir
		if c.dir!=van.dir or c.service or lead<8 or lead>55 or absf(c.x-van.x)>2.55: continue
		if c.lane!=c.target or c.courtesy>0 or c.dwell>0 or c.speed<1: continue
		var neighbour := c.lane+1 if c.lane==0 else c.lane-1
		if neighbour<route.lanes(c.s) and room_to_move(c,route.lane(c.s,neighbour,c.dir)):
			c.target=neighbour
			c.warning=0.54
			c.rethink=3
		elif van.dir==1 and c.lane==0:
			var shoulder := pull_target(c,-1)
			if is_finite(shoulder) and room_to_move(c,shoulder):
				c.courtesy=5
				c.yield_side=-1
				c.warning=0.44

func hear_horn(s: float, x: float, signal_mode := 0) -> int:
	var heard := 0
	for c: Vehicle in active:
		if c==unit or c.dir<0 or c.s<=s or c.s-s>62 or absf(x-c.x)>3.25: continue
		if c.dwell>0 or c.lane!=c.target or c.courtesy>0 or c.speed<0.35 or c.brake_time>0: continue
		# Signal which side the player intends to use. Without a signal,
		# favour a right-hand pass unless the player is already on the left.
		var side := 1 if signal_mode==1 or (signal_mode!=2 and x<c.x-0.65) else -1
		var adjacent := c.lane+side
		var lanes := route.lanes(c.s)
		c.yield_side=0
		if adjacent>=0 and adjacent<lanes:
			if not room_to_move(c,route.lane(c.s,adjacent)): continue
			c.target=adjacent
		else:
			var pull := pull_target(c,side)
			if not is_finite(pull) or not room_to_move(c,pull): continue
			c.yield_side=side
		c.courtesy=7.0+2*c.patience
		c.reaction=1.55
		c.warning=0.38+0.36*c.patience
		heard+=1
	return heard

func tick(dt: float, time: float, s: float, x: float, v: float, boarding: float, yaw := 0.0):
	coach_frame=route.pose(s,x).rotated_local(Vector3.UP,yaw)
	player_s=s
	player_x=x
	lateral_speed=-sin(yaw)*v
	player_v=v
	horn=false
	horn_cooldown=maxf(0,horn_cooldown-dt)
	hit=0
	hit_side=0
	hit_along=5.2
	clock=time
	spawn_timer-=dt
	if spawn_timer<=0:
		spawn()
		spawn_timer=0.82
	pedestrians(boarding,dt)
	priority_clock-=dt
	if priority_clock<=0:
		priority_clock=0.58
		for car in active:
			if car.service==2 or (car==unit and responding): clear_for_ambulance(car)
	queue_ahead=0
	for car in active:
		drive(car,dt)
		if car.enabled and car.dir>0 and car.s>s and car.s-s<96 and car.speed<4.4: queue_ahead+=1
	for i in range(active.size()-1,-1,-1):
		if not active[i].enabled:
			active.remove_at(i)
	ramp.animate(self)
