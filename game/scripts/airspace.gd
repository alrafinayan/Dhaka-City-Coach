extends Node3D

const Batch=preload("res://scripts/mesh.gd")
const PAINT=Color("f4f4e9")
const INK=Color("1e3241")
const TEAL=Color("00776e")
const RED=Color("ef4937")
var models: Array[Node3D]=[]
var wings: Array[Node3D]=[]
var rotor: Node3D
var tail: Node3D
var audio := AudioStreamPlayer3D.new()
var sounds: Array[AudioStreamWAV]=[]
var rng := RandomNumberGenerator.new()
var kind := -1
var age := 0.0
var wait := 6.0
var duration := 0.0
var start := Vector3.ZERO
var velocity := Vector3.ZERO
var strobes:MeshInstance3D
var drift:=Vector3.ZERO
var previous_distance := 0.0

func _ready():
	rng.randomize()
	for i in 3:
		var holder := Node3D.new()
		add_child(holder)
		holder.hide()
		models.append(holder)
		sounds.append(clip(i))
	jet()
	helicopter()
	flock()
	audio.attenuation_model=AudioStreamPlayer3D.ATTENUATION_DISABLED
	audio.max_distance=370
	add_child(audio)

func jet():
	var b=Batch.new()
	# Tapered nose, pressurised barrel and raised tail cone.
	var rings:=[[ -18.7,0.08,-0.56],[-18,1.05,-0.38],[-16.6,1.68,-0.16],[-14.4,1.98,0],[-12,2,0],[10,2,0],[13,1.79,0.19],[16,1.08,0.66],[19,0.19,1.14]]
	for k in rings.size()-1:
		for i in 24:
			var corners:=[]
			for j in [0,1]:
				var row:Array=rings[k+j]
				for a in [i,i+1]:
					var angle:float=a*TAU/24
					corners.append(Vector3(cos(angle)*row[1],sin(angle)*row[1]+row[2],row[0]))
			b.face(corners[0],corners[1],corners[3],corners[2],TEAL if i in range(15,21) else PAINT)
	b.oval(Vector3(0,0.62,-16.34),Vector3(1.66,0.52,1.44),INK,16)
	var flash:=Batch.new()
	for side in [-1,1]:
		var x:float=side
		b.face(Vector3(x*0.09,1,8),Vector3(x*0.09,7.6,15),Vector3(x*0.09,7.6,17.5),Vector3(x*0.09,1,16),TEAL)
		b.oval(Vector3(x*0.11,4.5,14.25),Vector3(0.035,1.38,1.38),RED,14)
		b.face(Vector3(x,-0.58,-5.6),Vector3(17.3*x,1.34,3.5),Vector3(17.3*x,1.38,5.3),Vector3(x,-0.58,3.4),Color("c8d2d7"))
		b.beam(Vector3(x,-0.58,-5.6),Vector3(17.3*x,1.34,3.5),0.18,Color("899ca6"))
		b.face(Vector3(17.3*x,1.34,3.5),Vector3(18*x,3.4,5),Vector3(18*x,3.4,5.7),Vector3(17.3*x,1.38,5.3),TEAL)
		b.face(Vector3(0,1,10),Vector3(6.6*x,2,15),Vector3(6.6*x,2,16.8),Vector3(0,1,15),PAINT)
		var pod:=Vector3(x*6,-1.48,-2.9)
		b.beam(pod,Vector3(x*6,0,0.3),0.57,Color("879aa8"))
		b.oval(pod,Vector3(1.31,1.32,2.76),TEAL,16)
		b.oval(pod+Vector3.FORWARD*1.88,Vector3(1.12,1.12,0.89),Color("afc1c9"),16)
		b.oval(pod+Vector3.FORWARD*2.41,Vector3(1,1,0.48),INK,16)
		b.oval(pod+Vector3.FORWARD*2.88,Vector3(0.28,0.28,0.28),PAINT)
		for i in 32:
			b.box(Vector3(x*1.98,0.32,i*0.69-11.5),Vector3(0.08,0.41,0.26),INK)
		for z in [-12.4,10.6]:
			b.box(Vector3(x*1.99,0,z),Vector3(0.05,1.68,0.78),Color("c4d4d7"))
		flash.oval(Vector3(17.4*x,1.5,4),Vector3.ONE*0.28,RED if x<0 else Color("00ff91"))
	flash.oval(Vector3(0,-2.05,1),Vector3.ONE*0.22,RED)
	strobes=flash.finish(models[0],"light")
	b.finish(models[0])

func helicopter():
	var b=Batch.new()
	b.oval(Vector3(0,0,-0.45),Vector3(1.55,1.58,3.35),Color("ee9a29"),14)
	b.oval(Vector3(0,0.26,-1.7),Vector3(1.54,1.23,2.3),INK,14)
	b.beam(Vector3.ZERO,Vector3(0,1.13,8),0.57,RED)
	b.beam(Vector3(0,0.6,7.1),Vector3(0,3,8.3),0.56,INK)
	b.beam(Vector3.UP,Vector3.UP*2.32,0.19,INK)
	for side in [-1,1]:
		b.beam(Vector3(side*1.23,-1.97,-3),Vector3(side*1.23,-1.97,1.6),0.14,INK)
		for z in [-1.6,0.8]:
			b.beam(Vector3(0,-0.63,z),Vector3(1.23*side,-1.98,z),0.13,INK)
	b.finish(models[1])
	var blades=Batch.new()
	blades.box(Vector3.ZERO,Vector3(13,0.09,0.26),INK)
	blades.box(Vector3.ZERO,Vector3(0.26,0.09,13),INK)
	rotor=blades.finish(models[1])
	rotor.position.y=2.32
	var small=Batch.new()
	small.box(Vector3.ZERO,Vector3(0.1,2.35,0.17),PAINT)
	tail=small.finish(models[1])
	tail.position=Vector3(0.34,1.46,7.67)

func flock():
	var body=Batch.new()
	for j in 7:
		var offset := Vector3((1 if j%2 else -1)*ceilf(j/2.0)*2.35,sin(j)*0.7,j*1.3)
		body.oval(offset,Vector3(0.14,0.14,0.49),INK)
		for side in [-1,1]:
			var wing=Batch.new()
			wing.face(Vector3(0,0,-0.22),Vector3(side*0.49,0.13,-0.15),Vector3(side*1.08,0,0.25),Vector3(0,0,0.17),INK)
			var node := wing.finish(models[2])
			node.position=offset
			wings.append(node)
	body.finish(models[2])

# Locally generated mono loops. Position, fade and pitch follow each pass.
func clip(id: int) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.mix_rate=16000
	wav.format=AudioStreamWAV.FORMAT_16_BITS
	var bytes := PackedByteArray()
	bytes.resize(64000)
	var rumble := 0.0
	for i in 32000:
		var t := i/16000.0
		var u := TAU*t
		var noise := rng.randf_range(-1,1)
		rumble=lerpf(rumble,noise,0.074)
		var sample := 0.0
		if id==0:
			sample=rumble*1.12+0.12*noise+0.1*sin(183*u)+0.07*sin(764*u+sin(3*u))
		elif id==1:
			var beat := pow(0.5+0.5*cos(18*u),4)
			sample=(0.36*sin(72*u)+rumble+0.18*noise)*(0.22+beat)+0.13*sin(144*u)+0.05*sin(351*u)
		else:
			var k := fposmod(t,0.5)
			if k<0.19 and t<1.45:
				sample=0.58*sin(PI*k/0.19)*sin(TAU*k*(1850+3100*k)+2*sin(27*u))
		bytes.encode_s16(i*2,roundi(clampf(sample,-1,1)*31000))
	wav.data=bytes
	wav.loop_mode=AudioStreamWAV.LOOP_FORWARD
	wav.loop_end=32000
	return wav

func clear():
	audio.stream_paused=false
	audio.stop()
	for m in models: m.hide()
	kind=-1
	wait=rng.randf_range(5,10)

func launch(id: int, frame: Transform3D, speed: float):
	clear()
	kind=id
	age=0
	duration=[9.0,13.0,10.0][id]
	var side := -1 if rng.randf()<0.5 else 1
	var size := 1.0 if id!=2 else 0.48
	var axis := frame.basis.x*side
	var lead := minf(245,(125 if id==0 else 88*size)+absf(speed)*duration*0.32)
	var height: float=[32.0,24.0,13.0][id]
	start=frame.origin-frame.basis.z*lead+Vector3.UP*height-axis*245*size
	velocity=axis*(490*size/duration)-frame.basis.z*4
	if id==0:
		# Enter beyond the far clip and bank gently through a climbing turn.
		start-=axis*101
		start.y+=rng.randf_range(26,52)
		velocity+=axis*(202/duration)+Vector3.UP*3.2
		drift=frame.basis.z*rng.randf_range(-42,42)
	models[id].position=start
	models[id].look_at(start+velocity)
	models[id].show()
	audio.stream=sounds[id]
	audio.position=start
	audio.volume_db=-70
	previous_distance=start.distance_to(frame.origin)
	audio.play()

func tick(dt: float,g):
	if kind<0:
		wait-=dt
		if wait<=0:
			var id := rng.randi_range(0,1 if g.weather.mode>=2 else 2)
			launch(id,g.route.pose(g.s),g.speed*g.travel_scale)
		return
	age+=dt
	if age>=duration:
		clear()
		wait=rng.randf_range(26,61)
		return
	var model := models[kind]
	model.position=start+velocity*age
	if kind==0:
		var phase:=PI*age/duration
		model.position+=drift*sin(phase)
		model.look_at(model.position+velocity+drift*(PI/duration)*cos(phase))
		model.rotate_object_local(Vector3.BACK,0.15*sin(phase)*signf(drift.dot(model.basis.x)))
		strobes.visible=fmod(age,1.15)<0.17
	elif kind==1:
		rotor.rotation.y=age*22
		tail.rotation.x=age*36
		model.position.y+=0.48*sin(age*1.45)
	elif kind==2:
		for j in wings.size():
			wings[j].rotation.z=(1 if j%2 else -1)*sin(age*11+floori(j/2.0)*1.8)*0.61
	var distance := model.position.distance_to(g.bus.position)
	var fade := smoothstep(0,1.6,minf(age,duration-age))
	audio.position=model.position
	audio.volume_db=-7+linear_to_db(maxf(0.0005,fade*minf(1,70/maxf(1,distance))))-(5 if g.camera.view==1 else 0)
	audio.pitch_scale=clampf(1+(previous_distance-distance)/maxf(dt,0.001)/343,0.79,1.21)
	previous_distance=distance
