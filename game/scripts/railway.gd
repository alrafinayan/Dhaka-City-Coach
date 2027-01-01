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
	fleet(false)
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

var coastal := false

func fleet(south:bool):
	coastal=south
	for i in cars.size():
		var unit=cars[i]
		for child in unit.get_children(): child.free()
		if i<2: model(unit,i==0)
		else:
			for mesh in cars[1].get_children(): unit.add_child(mesh.duplicate())

const IRON=Color("343337")
const STEEL=Color("777775")
const GOLD=Color("efb747")
const INK=Color("101921")

func model(unit:Node3D,engine:bool):
	var m=Batch.new()
	var d=Batch.new()
	m.box(Vector3(0,1.17,0),Vector3(2.79,.26,17.9),INK)
	m.rounded(Vector3(0,.75,0),Vector3(2.03,.77,5.65),.15,IRON)
	for k in [-1,1]:
		m.box(Vector3(0,.94,k*9),Vector3(.39,.29,.43),IRON)
		for b in [-5.61,5.61]:
			m.box(Vector3(k*1.13,.76,b),Vector3(.23,.31,3.88),IRON)
			for axle in ([-1.42,0,1.42] if engine else [-1.28,1.28]):
				var c=Vector3(0,.64,b+axle)
				m.oval(c+Vector3(k*.84,0,0),Vector3(.18,.47,.47),INK,12)
				m.box(c+Vector3(k*1.21,0,0),Vector3(.23,.35,.45),BLACK)
				d.oval(c+Vector3(k*1.35,0,0),Vector3(.06,.14,.14),STEEL)
			for a in [-.67,.67]:
				for j in 5:
					d.box(Vector3(k*1.25,.67+j*.071,b+a),Vector3(.16,.039,.33),STEEL)
	if engine: locomotive(m,d,unit)
	else: coach(m,d)
	m.finish(unit,"paint")
	d.finish(unit,"solid",95)

func locomotive(m,d,unit):
	var blue=Color("17519a") if coastal else Color("103f74")
	var rail=CREAM if coastal else Color("d6b669")
	var stripe=Color("f2d18c") if coastal else GOLD
	var nose=8.06 if coastal else 7.77
	var w=1.04 if coastal else .91
	var top=3.99 if coastal else 3.45
	var lamps=Batch.new()
	# Long machinery hood, inset running boards, projecting cab and short hood.
	m.rounded(Vector3(0,2.54,-1.94),Vector3(2.07,2.55,12.8),.15,blue)
	m.rounded(Vector3(0,3.85,-2),Vector3(2.14,.15,12.74),.14,STEEL)
	m.rounded(Vector3(0,2.67,5.03),Vector3(2.93,2.79,2.42),.16,blue)
	m.rounded(Vector3(0,4.09,5.04),Vector3(3.05,.15,2.68),.17,IRON)
	m.rounded(Vector3(0,(top+1.3)/2,nose-1),Vector3(w*2,top-1.3,2),.147,blue)
	m.rounded(Vector3(0,top,nose-1),Vector3(2*w+.04,.086,2.03),.15,blue.lightened(.06))
	m.box(Vector3(0,1.32,0),Vector3(3.07,.17,17.87),blue)
	m.rounded(Vector3(0,.71,8.77),Vector3(2.94,1.05,.34),.14,Color("ae241d"),-.024)
	m.box(Vector3(0,1.12,8.97),Vector3(3,.27,.19),IRON)
	m.box(Vector3(0,.97,9.18),Vector3(.43,.37,.63),BLACK)
	m.box(Vector3(.09,.95,9.46),Vector3(.36,.25,.18),Color("645348"))
	for j in 3:
		var z=-6.84+j*1.69
		m.oval(Vector3(0,3.94,z),Vector3(.75,.13,.75),IRON,16)
		for i in 11: d.box(Vector3(0,4.05,z+(i-5)*.1),Vector3(1.05,.026,.032),STEEL)
	m.box(Vector3(0,4,1.4),Vector3(.74,.41,.52),BLACK)
	for k in [-1,1]:
		var x=k*1.44
		m.box(Vector3(k*1.04,2.22,-2.2),Vector3(.04,.66,11.9),stripe)
		m.box(Vector3(k*1.466,2.22,5.04),Vector3(.028,.66,2.15),stripe)
		m.box(Vector3(k*w,2.22,(nose+6.23)/2),Vector3(.035,.66,nose-6.43),stripe)
		m.box(Vector3(k*1.47,3.36,5.14),Vector3(.045,.95,1.83),INK)
		for j in [-1,1]:
			d.box(Vector3(k*1.5,3.46,5.14+j*.435),Vector3(.02,.59,.78),Color("385669"))
		m.box(Vector3(k*1.13,3.4,6.25),Vector3(.45,.83,.06),INK)
		for i in 9:
			var z=-7.32+i*1.22
			m.box(Vector3(k*1.046,3.16,z),Vector3(.04,.95,1.09),INK)
			for l in 8: d.box(Vector3(k*1.078,2.76+.11*l,z),Vector3(.045,.042,1.07),Color("405978"))
			d.box(Vector3(k*1.064,1.98,z-.54),Vector3(.03,1.15,.021),IRON)
		for span in [[-8.58,3.53,10],[6.44,8.68,2]]:
			for j in span[2]+1:
				m.box(Vector3(x,1.94,lerpf(span[0],span[1],j/float(span[2]))),Vector3(.041,1.07,.041),rail)
			for y in [1.91,2.47]:
				m.beam(Vector3(x,y,span[0]),Vector3(x,y,span[1]),.044,rail)
		m.beam(Vector3(x,2.47,8.68),Vector3(k*.48,2.47,8.68),.047,rail)
		m.box(Vector3(k*.48,1.94,8.68),Vector3(.044,1.07,.044),rail)
		for j in 4: d.box(Vector3(x,.41+.24*j,8.24),Vector3(.21,.063,.68),STEEL)
		m.oval(Vector3(k*.94,1.09,9.12),Vector3(.24,.24,.157),INK,12)
		d.beam(Vector3(k*.32,1.17,9.13),Vector3(k*.48,.47,9.14),.065,INK)
		d.beam(Vector3(k*.48,.47,9.14),Vector3(k*.81,.69,9.12),.065,INK)
		var edge=k*(w-.12)
		var zf=nose+.015
		m.face(Vector3(0,1.55,zf),Vector3(edge,1.89,zf) if k>0 else Vector3(0,2.1,zf),Vector3(edge,2.55,zf),Vector3(0,2.1,zf) if k>0 else Vector3(edge,1.89,zf),stripe)
		m.box(Vector3(k*(w-.085),2.22,nose-.066),Vector3(.18,.66,.15),stripe)
		m.box(Vector3(k*.598,top-.209,nose+.04),Vector3(.47,.218,.08),INK)
		# Stencilled number plates
		var digits=[79,63,91,79] if coastal else [79,63,91,111]
		for n in 4:
			for bit in 7:
				if digits[n] & (1<<bit):
					var v=Vector3(k*.598+(n-1.5)*.094,top-.21,nose+.089)
					var ofs=[Vector2(0,.064),Vector2(.032,.032),Vector2(.032,-.032),Vector2(0,-.064),Vector2(-.032,-.032),Vector2(-.032,.032),Vector2.ZERO][bit]
					d.box(v+Vector3(ofs.x,ofs.y,0),Vector3(.068,.016,.012) if bit in [0,3,6] else Vector3(.016,.068,.012),CREAM)
		var p=Vector3(k*.133,top-.21,nose+.114)
		m.oval(p,Vector3(.151,.151,.105),IRON,12)
		lamps.oval(p+Vector3(0,0,.07),Vector3(.103,.103,.075),Color("fff2ca"),12)
		d.oval(Vector3(k*.66,top-.52,nose+.03),Vector3(.068,.068,.056),RED)
	m.oval(Vector3(0,2.65,nose+.052),Vector3(.239,.239,.065),CREAM,18)
	m.oval(Vector3(0,2.65,nose+.079),Vector3(.211,.211,.066),RED,18)
	for j in 5: d.box(Vector3((j-2)*.053,2.65,nose+.149),Vector3(.026,.29-.054*abs(j-2),.01),CREAM)
	lamps.finish(unit,"light")

func coach(m,d):
	var green=Color("096449") if coastal else Color("006040")
	var trim=CREAM if coastal else Color("f0efdf")
	m.rounded(Vector3(0,2.5,0),Vector3(2.94,2.55,17.62),.15,green)
	for i in 8:
		var a=PI*i/8
		var b=PI*(i+1)/8
		var p=Vector3(1.505*cos(a),3.73+.36*sin(a),8.79)
		var q=Vector3(1.505*cos(b),3.73+.36*sin(b),8.79)
		m.face(p,q,q-Vector3(0,0,17.58),p-Vector3(0,0,17.58),Color("bdbeb7"))
	for k in [-1,1]:
		m.box(Vector3(0,2.44,k*8.98),Vector3(1.29,2.36,.36),INK)
		for i in 4: d.box(Vector3(0,2.5,k*(8.84+i*.08)),Vector3(1.4,2.33,.04),IRON)
		m.box(Vector3(k*1.474,3.65,0),Vector3(.034,.132,17.34),RED)
		m.box(Vector3(k*1.475,1.56,0),Vector3(.04,.41,17.34),trim)
		m.box(Vector3(k*1.48,1.81,0),Vector3(.05,.106,17.34),RED)
		if coastal: m.box(Vector3(k*1.478,2.77,0),Vector3(.035,1.24,14.95),Color("123933"))
		for j in (10 if coastal else 12):
			var pitch=1.46 if coastal else 1.22
			var z=-7.32+pitch*(j+.5)
			m.box(Vector3(k*1.5,2.79,z),Vector3(.032,.94,pitch-.15),STEEL if coastal else trim)
			m.box(Vector3(k*1.526,2.79,z),Vector3(.027,.802,pitch-.28),INK)
			d.box(Vector3(k*1.545,2.99,z),Vector3(.01,.312,pitch-.326),Color("344b54"))
			if not coastal: d.box(Vector3(k*1.56,2.79,z),Vector3(.014,.796,.031),STEEL)
		for end in [-8.06,8.06]:
			m.box(Vector3(k*1.513,2.39,end),Vector3(.042,2.32,.89),RED if coastal else GREEN)
			m.box(Vector3(k*1.545,2.85,end),Vector3(.025,.72,.49),INK)
			d.box(Vector3(k*1.57,2.07,end+.36),Vector3(.036,.5,.038),trim)
			for i in 3: d.box(Vector3(k*1.42,.64+.22*i,end),Vector3(.28,.065,.84),STEEL)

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
	if coastal!=r.coast: fleet(r.coast)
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
