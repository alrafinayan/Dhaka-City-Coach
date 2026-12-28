extends RefCounted

var seconds := 0.0
var metres := 0.0
var comfort := 100.0
var boarded := 0
var toll := 0
var fuel := 0
var fines := 0
var impacts := 0

func tick(g,dt: float,travel: float):
	seconds+=dt
	metres+=absf(travel)
	if g.passengers<=0: return
	var braking := maxf(0,-g.ride.acceleration-3.6)
	var corner := maxf(0,absf(g.controls.turn)*minf(absf(g.speed),23)-10)
	var stress := 2.2*braking+0.42*corner
	comfort=clampf(comfort+dt*((0.42 if absf(g.speed)>2 else 0.0)-stress),0,100)

func time_label() -> String:
	var minutes := (630+floori(seconds/20.0))%1440
	return "%02d:%02d"%[floori(minutes/60.0),minutes%60]

func mood() -> String:
	return "Calm" if comfort>=80 else "Uneasy" if comfort>=50 else "Upset"

func save() -> Array:
	return [seconds,metres,comfort,boarded,toll,fuel,fines,impacts]

func restore(values):
	if typeof(values)!=TYPE_ARRAY or values.size()!=8: return
	for n in values:
		if typeof(n) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(n) or n<0 or n>1e8: return
	seconds=values[0]
	metres=values[1]
	comfort=minf(values[2],100)
	boarded=int(values[3])
	toll=int(values[4])
	fuel=int(values[5])
	fines=int(values[6])
	impacts=int(values[7])
