extends Node3D
const Batch=preload("res://scripts/mesh.gd")
const Signs=preload("res://scripts/terminal.gd")
const CREAM=Color("f4e8c8")
const RED=Color("c22a24")
const BLACK=Color("192932")
const GREEN=Color("006149")
const PERIOD=5100.0
var cars := []
var barriers := []
var audio := AudioStreamPlayer3D.new()

func _ready():
	for i in 7:
		var unit := Node3D.new()
		add_child(unit)
		cars.append(unit)
		if i>1:
			for mesh in cars[1].get_children(): unit.add_child(mesh.duplicate())
		else: model(unit,i==0)
	for i in 6:
		var side := []
		for k in [-1,1]:
			var arm := Batch.new()
			for j in 12:
				arm.box(Vector3(0,0,(j+0.5)*0.55),Vector3(0.16,0.17,0.552),RED if j%2 else CREAM)
			var lamp := Batch.new()
			lamp.box(Vector3(0,1.25,0),Vector3(0.46,0.44,0.46),Color("ff291c"))
			side.append([arm.finish(self),lamp.finish(self,"light")])
		barriers.append(side)
	add_child(audio)
	audio.max_distance=205
	audio.unit_size=27
	audio.stream=clatter()
	hide()

func model(unit: Node3D,engine: bool):
	var m := Batch.new()
	var decals := Batch.new()
	var paint := Color("164370") if engine else GREEN
	m.rounded(Vector3(0,2.47,0),Vector3(2.92,2.75,17.63),0.24,paint)
	m.rounded(Vector3(0,3.93,0),Vector3(2.96,0.29,17.6),0.27,Color("b1b5b1"))
	m.box(Vector3(0,1.04,0),Vector3(2.66,0.32,18.1),BLACK)
	for k in [-1,1]:
		m.box(Vector3(0,0.82,k*5.6),Vector3(2.41,0.55,4.2),BLACK)
		m.box(Vector3(0,2.35,k*8.87),Vector3(1.2,2.46,0.26),BLACK)
		for z in [-7,-4.3,4.3,7]:
			m.oval(Vector3(k*0.96,0.7,z),Vector3(0.21,0.45,0.45),BLACK,8)
			m.oval(Vector3(k*1.21,0.7,z),Vector3(0.095,0.19,0.19),Color.GRAY,6)
		m.box(Vector3(k*1.47,2.84,0),Vector3(0.05,1.44,17.1),CREAM)
		m.box(Vector3(k*1.47,1.99,0),Vector3(0.05,0.26,17.1),Color("feb43d") if engine else RED)
		for j in 12:
			var z := j*1.27-7.0
			m.box(Vector3(k*1.51,2.87,z),Vector3(0.045,1,1.04),BLACK)
			m.box(Vector3(k*1.54,3.14,z),Vector3(0.02,0.32,0.96),Color("506775"))
			if engine and j<10:
				for h in 4: m.box(Vector3(k*1.56,2.54+h*0.21,z),Vector3(0.04,0.075,1.07),paint)
		m.box(Vector3(k*1.52,2.32,8.03),Vector3(0.05,2.41,0.81),paint)
		Signs.signboard(decals,Vector3(k*1.52,1.53,0),4.85,3,k*PI/2)
	if engine:
		m.box(Vector3(0,2.41,8.87),Vector3(2.77,2.68,0.39),paint)
		m.box(Vector3(0,1.07,8.97),Vector3(2.98,0.74,0.29),RED)
		var lights := Batch.new()
		for k in [-1,1]:
			m.box(Vector3(k*0.65,3.02,9.08),Vector3(1.13,0.96,0.12),BLACK)
			m.beam(Vector3(0,1.5,9.1),Vector3(k*1.37,2.32,9.1),0.21,Color("ffb72e"))
			lights.box(Vector3(k,1.6,9.13),Vector3(0.27,0.25,0.13),Color("fffabc"))
		lights.finish(unit,"light")
	decals.finish(unit,"airport",130)
	m.finish(unit,"paint")

func clatter() -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.mix_rate=16000
	wav.format=AudioStreamWAV.FORMAT_16_BITS
	wav.loop_mode=AudioStreamWAV.LOOP_FORWARD
	wav.loop_end=32000
	var bytes := PackedByteArray()
	bytes.resize(64000)
	var rng := RandomNumberGenerator.new()
	rng.seed=57
	for i in 32000:
		var t := i/16000.0
		var pulse := exp(-32*fposmod(t,0.5))+0.72*exp(-36*fposmod(t+0.36,0.5))
		var sample := 0.1*sin(TAU*52*t)+0.07*sin(TAU*87*t)+(0.025+0.34*pulse)*rng.randf_range(-1,1)+pulse*0.2*sin(TAU*241*t)
		bytes.encode_s16(i*2,int(30000*sample))
	wav.data=bytes
	return wav

func phase(at: float,time: float) -> float:
	return fposmod(1730-time*18-at+PERIOD/2,PERIOD)-PERIOD/2

func tick(g):
	if g.route.west:
		highway(g)
	else:
		# Dhaka now follows MRT-6. Surface rail remains on intercity routes.
		hide()
		if audio.playing: audio.stop()

func highway(g):
	var r=g.route
	var lines=r.lines
	var site: Dictionary=lines.active
	var level:bool=not site.is_empty() and absf(site.s-g.s)<410 and g.stream.active.has(floori(site.s/200))
	var section:Dictionary=lines.parallel(g.s)
	visible=level or not section.is_empty()
	for pair in barriers:
		for group in pair:
			group[0].hide()
			group[1].hide()
	for unit in cars: unit.hide()
	if not visible:
		audio.stop()
		return
	var closest:=INF
	if level:
		var t:float=lines.timer
		var raised:=1.0-smoothstep(1.5,4.7,t)+smoothstep(19.0,22.0,t)
		for i in 2:
			var side:=2*i-1
			var at:float=site.s+side*lines.STOP
			var w:float=r.half(at)
			var edge:float=-w-2 if side<0 else w*3+r.median(at)+2
			var frame:Transform3D=r.pose(at,edge)
			var arm:MeshInstance3D=barriers[0][i][0]
			arm.transform=frame*Transform3D(Basis(Vector3.UP,-side*PI/2)*Basis(Vector3.RIGHT,-1.525*raised),Vector3(0,1.23,0))
			arm.scale.z=(w*2+2.1)/6.6
			arm.show()
			for k in 2:
				var lamp:MeshInstance3D=barriers[k][i][1]
				lamp.transform=frame*Transform3D(Basis.IDENTITY,Vector3(k*0.72-0.36,1.36,-0.17*side))
				lamp.visible=lines.closed and int(g.clock*4)%2==k
		var axis:Vector3=lines.direction(r,site)
		var origin:Vector3=r.center(site.s)
		for i in cars.size():
			var distance:float=((t-lines.PERIOD if t>100 else t)-11)*18.0-i*18.3
			if absf(distance)>289: continue
			var p:=origin+axis*distance
			p.y-=0.15
			cars[i].transform=Transform3D(Basis.looking_at(-axis,Vector3.UP),p)
			cars[i].show()
			var gap:float=g.bus.position.distance_to(p)
			if gap<closest:
				closest=gap
				audio.position=p
	else:
		var head:float=g.s+fposmod(section.start+g.clock*19-g.s+1300,2600)-1300
		for i in cars.size():
			var at:=head-i*18.3
			if at<section.start+10 or at>section.end-10 or at<g.s-170 or at>g.s+365: continue
			var p:Vector3=lines.point(r,section,at)
			p.y-=0.15
			var axis:Vector3=lines.point(r,section,at+7)-lines.point(r,section,at-7)
			cars[i].transform=Transform3D(Basis.looking_at(-axis,Vector3.UP),p)
			cars[i].show()
			var gap:float=g.bus.position.distance_to(p)
			if gap<closest:
				closest=gap
				audio.position=p
	if closest<190:
		if not audio.playing: audio.play()
	elif audio.playing: audio.stop()
