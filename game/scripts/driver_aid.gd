extends RefCounted

# All speeds are m/s. The highway clock can advance the route twice as
# fast, so braking distances and following gaps must use route metres.
var reason := ""
var distance := INF
var target := INF
var warning := ""
var urgent := false
var command := 0.0
var curve_timer := 0.0
var curve_limit := INF
var braking := false

func constraint(limit: float, label: String, gap: float):
	if limit<target:
		target=limit
		reason=label
		distance=gap

func scan(g,dt: float,wet: bool,load_ratio: float):
	var road=g.route
	var speed := maxf(0,g.speed)
	var pace := 1.0+smoothstep(5,16.5,speed) if g.fast else 1.0
	var comfort := (1.85 if wet else 2.45)/(1+load_ratio*0.14)
	var headway := (2.1 if wet else 1.5)+load_ratio*0.25
	reason=""
	warning=""
	urgent=false
	distance=INF
	target=INF
	curve_timer-=dt
	if curve_timer<=0:
		curve_timer=0.16
		curve_limit=INF
		# Anticipate curves over the next two seconds without steering for the player.
		var span := clampf(speed*pace,12,42)
		var a: Vector3=road.center(g.s)
		var b: Vector3=road.center(g.s+span)
		var c: Vector3=road.center(g.s+2*span)
		var bend := (b-a).angle_to(c-b)
		curve_limit=sqrt((1.58 if wet else 2.12)*span/maxf(0.001,bend))
	if curve_limit<22.22: constraint(curve_limit,"Bend",INF)
	var stop: float=road.stops[g.next].s-g.s
	if not g.free_drive and stop>=-11:
		constraint(sqrt(maxf(0,stop-0.75)*2*comfort/pace),"Bus stop",stop)
	for car in g.traffic.active:
		if car.dir<0 or car.s<=g.s or absf(car.x-g.x)>1.29+car.width*0.5+0.12: continue
		var gap: float=car.s-g.s-5.32-car.length*0.5
		var free := maxf(0,gap-3.0)/pace
		var lead: float=car.speed
		var match_speed := (free+lead*1.4)/(1.4+headway)
		if lead<0.2: match_speed=sqrt(2*comfort*free)
		constraint(minf(match_speed,sqrt(lead*lead+2*comfort*free)),"Traffic",gap)
	for key in g.stream.signals:
		for sig in g.stream.signals[key]:
			var gap: float=sig[0]-g.s
			if gap>0 and road.red(sig[0],g.clock):
				constraint(sqrt(2*comfort*maxf(0,gap-7.0)/pace),"Red light",gap)
	for point in g.traffic.walkers:
		var gap: float=point.x-g.s
		if gap>0 and absf(point.y-g.x)<1.89:
			constraint(sqrt(2*comfort*maxf(0,gap-8.0)/pace),"Pedestrian",gap)
	for key in g.stream.walks:
		for at in g.stream.walks[key]:
			if at>g.s and g.traffic.crossing(at) and g.x<road.half(at)+road.inner(at):
				constraint(sqrt(2*comfort*maxf(0,at-g.s-8.0)/pace),"Crossing",at-g.s)
	if target<0.6: target=0
	urgent=speed>3 and speed>target+2.6 and reason!="Bend"
	if speed>2 and (speed>target+0.3 or (g.cruise and target<speed+0.45)):
		warning=reason+("   /   %d m"%ceili(distance) if is_finite(distance) else "   /   Slow down")
	elif g.cruise and target==0:
		warning=reason+"   /   Holding"

func control(g,dt: float,pull: float,wet: bool,load_ratio: float) -> float:
	var limit := minf(22.22,g.route.limits[g.route.index(g.s)])
	var wanted := minf(target,limit)
	var brake := (4.85 if wet else 7.05)/(1+load_ratio*0.12)
	var demand := clampf((wanted-g.speed)*2.0,-brake,maxf(0.18,pull))
	if target<g.speed+0.12 and target>0 and reason not in ["Bend","Traffic"]:
		demand=minf(demand,-minf(g.speed,1.9 if wet else 2.45))
	command=move_toward(command,demand,dt*(8 if demand<command else 3))
	if urgent or target==0: command=minf(command,demand)
	braking=command< -0.55 and g.speed>0.15
	var v := maxf(0,g.speed+command*dt)
	if wanted==0 and v<0.26:
		command=0
		return 0
	return v
