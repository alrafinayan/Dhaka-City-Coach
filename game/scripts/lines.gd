extends RefCounted
# Road chainage in this file is always local to the active direction.
const PERIOD:=121.0
const STOP:=27.0
const COACH_BUFFER:=8.5 # Nose plus a 3 m gap for sight of the barrier.
var sites: Array=[]
var stretches: Array=[]
var active: Dictionary={}
var closed:=false
var timer:=0.0
var delay:=0.0
var demo:=false
var offset:=0.0

func load_data(r):
	var data=JSON.parse_string(FileAccess.get_file_as_string("res://data/crossings.json"))
	var line: Dictionary=data.coast if r.coast else data.chapai
	for gate in line.gates:
		gate.s=r.station(gate.s)
		if gate.s<0 or gate.s>=r.length: continue
		sites.append(gate)
		var key:=floori(gate.s/200.0)
		if not r.chunks.has(key): r.chunks[key]=[]
		r.chunks[key].append({"kind":"level","s":gate.s,"slope":gate.slope})
	for stretch in line.parallel:
		var points:=PackedFloat32Array(stretch.x)
		var start: float=stretch.s
		if r.inbound:
			start=r.station(start+20*(points.size()-1))
			points.reverse()
			for i in points.size(): points[i]*=-1
		stretches.append({"start":start,"end":start+20*(points.size()-1),"x":points})

func reset(training:=false):
	demo=training
	active={}
	closed=false
	timer=0
	delay=0

func near_gate(s:float,extent:float) -> bool:
	for crossing in sites:
		if absf(s-crossing.s)<extent: return true
	return false

func parallel(s:float) -> Dictionary:
	for section in stretches:
		if s>=section.start and s<section.end: return section
	return {}

func point(r,section:Dictionary,s:float) -> Vector3:
	var u:=clampf((s-section.start)/20.0,0,section.x.size()-1.001)
	var k:=floori(u)
	var p:Vector3=r.pose(s,lerpf(section.x[k],section.x[k+1],u-k)).origin
	p.y=0.18
	return p

func advance(g,dt:float):
	if active.is_empty() or absf(g.s-active.s)>800:
		active={}
		closed=false
		for site in sites:
			if absf(g.s-site.s)<800:
				active=site
				offset=0.0 if demo else fposmod(site.s*0.01,PERIOD)
				if absf(g.s-site.s)<STOP+COACH_BUFFER: offset=40.0-g.clock
				delay=0
				break
	if active.is_empty(): return
	timer=fposmod(g.clock+offset-delay,PERIOD)
	# Let vehicles already past the stop line clear the tracks before the
	# locomotive enters. New arrivals wait behind the two approaching gates.
	if timer>=3.0 and timer<4.0:
		var occupied:bool=absf(g.s-active.s)<STOP-0.5
		for c in g.traffic.active:
			if absf(c.s-active.s)<STOP-0.5: occupied=true
		if occupied:
			delay+=dt
			timer-=dt
	closed=timer<22.0

func room(s:float,dir:int,half_length:float) -> float:
	if not closed or active.is_empty(): return INF
	var distance:float=(active.s-s)*dir-STOP-half_length
	return maxf(0,distance) if distance>=-0.5 else INF

func direction(r,site:Dictionary) -> Vector3:
	var axis:Vector3=r.pose(site.s).basis*Vector3(1,0,-site.slope).normalized()
	axis.y=0
	return axis.normalized()

func tracks(c,a:Vector3,b:Vector3,flush:bool):
	var length:=a.distance_to(b)
	var frame:=Transform3D(Basis.looking_at(b-a,Vector3.UP),(a+b)/2)
	for m in [c.blocks,c.detail]: m.frame=frame
	c.blocks.box(Vector3(0,-0.32,0),Vector3(4.5,0.42,length+0.12),Color("796c59"))
	var count:=ceili(length/0.82)
	if not flush:
		c.crops.frame=frame
		for side in [-1,1]:
			var edge:=Vector3(side*2.22,-0.094,-length*0.5)
			var toe:=edge+Vector3(0.8*side,-0.53,0)
			var run:=Vector3.BACK*length
			c.crops.face(edge,toe,toe+run,edge+run,Color("85847b"),Rect2(0.51,0.508,0.09,0.48))
		var step:=length/5
		for n in 5:
			var z:=step*n-length/2
			var a0:=Vector3(-2.26,-0.098,z)
			var a1:=Vector3(2.26,-0.098,z)
			var delta:=Vector3.BACK*step
			c.crops.face(a0+delta,a1+delta,a1,a0,Color("bcb4aa"),Rect2(0.506,0.507,0.487,0.485))
		c.crops.frame=Transform3D.IDENTITY
		for k in count:
			var pos:=length*((k+0.5)/count-0.5)
			for side in [-1,1]:
				c.detail.box(Vector3(side*0.84,0.007,pos),Vector3(0.38,0.05,0.18),Color("513d33"))
			c.detail.box(Vector3(0,-0.064,length*((k+0.5)/count-0.5)),Vector3(2.65,0.13,0.24),Color("9d9588"))
	else:
		c.blocks.box(Vector3(0,0.012,0),Vector3(4.48,0.063,length+0.02),Color("675f59"))
		for k in count:
			c.detail.box(Vector3(0,0.045,length*((k+0.5)/count-0.5)),Vector3(4.35,0.006,0.027),Color("403e38"))
	for side in [-1,1]:
		c.blocks.box(Vector3(side*0.84,0.026,0),Vector3(0.14,0.113,length+0.03),Color("4a3933"))
		c.detail.box(Vector3(side*0.84,0.087,0),Vector3(0.115,0.019,length+0.025),Color("d6d6c8"))
	for m in [c.blocks,c.detail]: m.frame=Transform3D.IDENTITY

func crossing(c,site:Dictionary):
	var r=c.route
	var axis:=direction(r,site)
	var p:Vector3=r.center(site.s)
	# Crown the ballast bed and line the rail reserve beyond the gates.
	var verge:=axis.cross(Vector3.UP)
	for batch in [c.trees,c.blocks,c.detail,c.shade]: batch.frame=Transform3D.IDENTITY
	for side in [-1,1]:
		for j in 14:
			var centre:Vector3=p+axis*side*(39+13*j)
			for k in [-1,1]:
				var root:Vector3=centre+verge*k*(14+4*sin(j+side))
				root.y=-0.62
				c.rain_tree(root,9.2+2*sin(j*1.21),14.0,j+k*2.63)
				c.leaf_card(centre+verge*k*6.2,11.0,2.1,Color("859647"))
			if j%3==0:
				var foot:=centre+verge*5.6
				c.blocks.beam(foot-Vector3.UP,foot+Vector3.UP*6.75,0.16,Color("958f82"))
				c.blocks.beam(foot+Vector3.UP*6.4-verge,foot+Vector3.UP*6.4+verge,0.11,c.INK)
				if j<12: c.detail.beam(foot+Vector3.UP*6.42,foot+Vector3.UP*6.42+axis*side*39,0.039,c.INK)
	for i in range(-16,16):
		tracks(c,p+axis*i*20,p+axis*(i+1)*20,i in [-1,0])
	for side in [-1,1]:
		var at:float=site.s+side*STOP
		var w:float=r.half(at)
		var x:float=-w-2 if side<0 else w*3+r.median(at)+2
		var t:Transform3D=r.pose(at,x)
		for batch in [c.blocks,c.detail]: batch.frame=t
		c.blocks.box(Vector3(0,1.12,0),Vector3(0.47,2.32,0.53),c.INK)
		for i in 5:
			c.blocks.box(Vector3(0,0.25+i*0.38,0),Vector3(0.53,0.19,0.56),c.GOLD)
		c.blocks.box(Vector3(0,2.6,0),Vector3(1.48,0.86,0.28),c.INK)
		for k in [-1,1]:
			c.detail.beam(Vector3(0.86*k,3.07,0),Vector3(-0.86*k,4.47,0),0.23,c.LINE)
			c.detail.beam(Vector3(0.44*k,3.42,-0.13*side),Vector3(-0.44*k,4.12,-0.13*side),0.16,Color("bb3030"))
		# Small gateman's cabin set back from the dirt shoulder.
		if side<0:
			c.blocks.box(Vector3(-6,1.22,-3.4),Vector3(3.56,3.3,3.31),Color("efcc84"))
			c.blocks.box(Vector3(-6,0.14,-3.4),Vector3(3.64,1.18,3.4),Color("9e4d34"))
			c.blocks.box(Vector3(-6,2.98,-3.4),Vector3(4.22,0.28,4.13),Color("91362e"))
			for k in [-1,1]:
				c.blocks.box(Vector3(-6+k*0.8,1.84,-1.72),Vector3(1.24,1.1,0.11),c.INK)
				c.blocks.box(Vector3(-6+k*0.8,1.84,-1.65),Vector3(0.055,1.12,0.05),c.LINE)
			c.blocks.box(Vector3(-4.18,1.82,-3.38),Vector3(0.11,1.25,2.02),c.INK)
			for i in 8:
				c.blocks.box(Vector3(-3.72,0.51,-0.7*i),Vector3(0.13,1.28,0.13),c.LINE)
			c.blocks.box(Vector3(-3.72,0.93,-2.43),Vector3(0.14,0.134,5.1),Color("ae3524"))
		var line:Transform3D=r.pose(at+1.25*side)
		c.blocks.frame=line
		c.blocks.box(Vector3(0 if side<0 else 2*w+r.median(at),0.049,0),Vector3(2*w,0.02,0.38),c.LINE)
		for batch in [c.blocks,c.detail]: batch.frame=Transform3D.IDENTITY
	preload("res://scripts/station.gd").advance_sign(c,site.s-58,52)
