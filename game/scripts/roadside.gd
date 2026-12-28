extends RefCounted

const CAPACITY := 180.0
var fuel := 110.0
var rested := 0
var activity := ""
var time_left := 0.0
var station := -1

func cancel():
	activity=""
	time_left=0
	station=-1

func parked(g, index: int) -> bool:
	return index>=0 and absf(g.route.plazas[index]-g.s)<g.route.PARK_RANGE and g.x< -g.route.half(g.s)-0.7 and absf(g.speed)<0.15

func start(g, kind: String):
	if not activity.is_empty() or not g.route.west: return
	var i: int=g.route.near_plaza(g.s)
	if kind=="Reserve":
		if fuel>0 or absf(g.speed)>0.15: return
		time_left=5
	elif not parked(g,i): return
	elif kind=="Hotel":
		if rested & (1<<i): return
		g.bus.door_open=true
		time_left=7
	elif kind=="Diesel":
		if fuel>=CAPACITY-0.1: return
		g.bus.door_open=false
		time_left=4
	else: return
	station=i
	activity=kind
	g.speed=0
	g.cruise=false

func tick(g,dt: float,travel: float):
	if not g.route.west: return
	if not g.free_drive: fuel=maxf(0,fuel-absf(travel)*(0.00032+0.00006*g.passengers/42.0))
	if activity.is_empty(): return
	time_left-=dt
	if time_left>0: return
	if activity=="Hotel":
		rested|=1<<station
		g.bus.door_open=false
		g.fare+=150
		g.notify_driver("Passengers back   /   Rest bonus +150 Tk",4)
	else:
		var litres := 30.0 if activity=="Reserve" else CAPACITY-fuel
		var cost := mini(g.fare,roundi(litres*(130 if activity=="Reserve" else 100)))
		g.fare-=cost
		g.journey.fuel+=cost
		fuel+=litres
		g.notify_driver("Diesel +%.1f L   /   Paid %d Tk   /   Company covers balance"%[litres,cost],5)
	g.sound.voices.Fare.play()
	cancel()
	g.checkpoint.save(g)
