extends RefCounted

# Only a heavy impact calls the response unit. Speed signs remain advisory.
const CHECK_SECONDS:=4.0
const HEAVY_IMPACT:=8.0
var collision:=false
var stopped:=0.0
var check_time:=0.0
var retry:=0.0
var result_time:=0.0
var prior_signal:=-1
var crack_side:=1
var crack_time:=0.0

func active() -> bool:
	return collision

func impact(g,strength:float,side:float):
	if strength<HEAVY_IMPACT: return
	crack_side=-1 if side<0 else 1
	crack_time=6.0
	if collision: return
	collision=true
	result_time=0
	check_time=0
	stopped=0
	retry=0
	prior_signal=g.bus.signal_mode
	g.bus.signal_mode=3

func restore(g,data):
	# Releases up to 1.32 stored [speeding, collision, excess_kmh].
	# Discard old pursuit flags, including a combined pursuit and crash.
	if typeof(data)==TYPE_ARRAY and data.size()==3 and is_same(data[1],true):
		impact(g,HEAVY_IMPACT,1)

func save() -> Array:
	return [false,collision,0.0]

func finish(g):
	if prior_signal>=0 and g.bus.signal_mode==3: g.bus.signal_mode=prior_signal
	prior_signal=-1
	g.traffic.responding=false
	collision=false
	stopped=0
	check_time=0
	result_time=4
	g.checkpoint.save(g)

func tick(g,dt:float):
	crack_time=maxf(0,crack_time-dt)
	result_time=maxf(0,result_time-dt)
	if not active(): return
	var traffic=g.traffic
	traffic.responding=true
	retry-=dt
	if not traffic.unit.enabled and retry<=0:
		traffic.dispatch()
		retry=0.75
	var still:bool=absf(g.speed)<0.28
	stopped=stopped+dt if still else 0.0
	var arrived:bool=traffic.unit.enabled and absf(traffic.unit.s-g.s)<26 and traffic.unit.speed<2.0
	# A red light, closed rail gate or solid queue may block the unit. A
	# stationary driver can still finish by radio without moving the queue.
	check_time=check_time+dt if still and (arrived or stopped>=15) else 0.0
	if check_time>=CHECK_SECONDS: finish(g)

func message(_g) -> String:
	if result_time>0: return "Police check complete    •    Drive carefully"
	if not active(): return ""
	if check_time>0:
		return ("Radio check" if stopped>=15 else "Police check")+"    •    Stay stopped  %d s"%ceili(CHECK_SECONDS-check_time)
	if stopped>0: return "Police on the way    •    Wait here"
	return "Major crash    •    Stop safely"

func draw(h,g):
	var text:=message(g)
	if not text: return
	var start:=Vector2(h.ws.x/2-208,165)
	if h.zones.has("Tickets") or h.zones.has("Toll") or h.zones.has("Diesel") or h.zones.has("Hotel") or h.zones.has("Reserve"):
		start.y=296
	elif h.has_prompt: start.y=219
	if g.camera.rear: start.y=h.ws.y*0.58
	var flash:=int(g.clock*4)%2==0
	var red:=Color("ff5264")
	var blue:=Color("54afff")
	var tone:Color=h.LIME if result_time>0 else (Color.WHITE if active() else h.GOLD)
	h.panel(Rect2(start,Vector2(416,46)),Color("081a2af6"),13,blue if active() else tone)
	if active():
		for side in 2:
			h.panel(Rect2(start+Vector2(10+386*side,10),Vector2(10,26)),blue if flash==(side==0) else red,4)
	h.txt(start+Vector2(208,30),text,18,tone,1)

# A brief laminated-glass fracture at the edge of the windscreen keeps
# the driver's line of sight clear. The pattern is stable between frames.
func glass(h):
	if crack_time<=0: return
	var centre:=Vector2(h.ws.x*(0.5+0.24*crack_side),h.ws.y*0.414)
	var opacity:=smoothstep(0,1.4,crack_time)
	var light:=Color(0.93,0.98,1.0,0.74*opacity)
	var shade:=Color(0.04,0.09,0.12,0.47*opacity)
	var prev:=Vector2.ZERO
	for i in 14:
		var direction:=Vector2.from_angle(i*TAU/13+0.14*sin(i*2.9))
		var across:=direction.orthogonal()
		var knot:=centre+direction*(16+6*cos(1.4*i))
		if i>0 and i%5!=0: h.draw_line(prev,knot,light,1.1,true)
		prev=knot
		var bend:=knot+direction*18+across*(7*sin(i*1.6))
		var end:=bend+direction*(34+26*cos(i*2.31))
		var points:=PackedVector2Array([centre,knot,bend,end])
		h.draw_polyline(points,shade,2.6,true)
		h.draw_polyline(points,light,1.0,true)
		if i%2: h.draw_line(bend,bend+across*16+direction*23,light,1,true)
