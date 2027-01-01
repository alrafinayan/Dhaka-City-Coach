extends Camera3D

const Controls = preload("res://scripts/controls.gd")
const MODES := ["Chase","Cockpit","Orbit","Bumper","Wheel cam","Overview","Passenger cabin","Cinema","Flyover"]
var view := 0
const FLYOVER:=8
var road
var station:=0.0
var yaw := 0.68
var pitch := 0.31
var reset := true
var city_cab := true
var wide := false
var seaside := false
var rear := false
var rear_lock := false
var auto_rear := false

func reverse_view(reversing: bool):
	if not reversing:
		if auto_rear: rear=false
		auto_rear=false
		rear_lock=false
	elif not rear_lock and not rear:
		rear=true
		auto_rear=true
	if rear: reset=true

var hands := false
var seat_pitch := 0.0
var seat_roll := 0.0
var lean := 0.0
var kick := 0.0
var impact := 0.0

func _ready():
	current=true
	near=0.16
	far=375
	fov=62

# A temporary exterior shot leaves the selected view and orbit angles intact.
const INSPECT_SECONDS=2.2
var inspect_left:=0.0
var hit_side:=1.0
var hit_z:=0.0
var added_damage:=0

func show_hit(side:float,along:float,delta_damage:int):
	if inspect_left>0: return
	inspect_left=INSPECT_SECONDS
	hit_side=-1.0 if side<0 else 1.0
	hit_z=clampf(-along,-5.2,5.2)
	added_damage=delta_damage

func inspect_hit(frame:Transform3D):
	var u:=smoothstep(0,1,1.0-inspect_left/INSPECT_SECONDS)
	var angle:=lerpf(.35,1.32,u) if absf(hit_z)>3 else lerpf(1.0,2.12,u)
	var focus:=Vector3(.71*hit_side,1.38,hit_z*.78)
	var offset:=Vector3(hit_side*sin(angle)*5.8,2.1+sin(u*PI)*1.65,cos(angle)*signf(hit_z if hit_z!=0 else 1.0)*6)
	global_position=frame*(focus+offset)
	look_at(frame*focus)
	fov=lerpf(56,47,u)
	reset=true

func change(idx: int):
	inspect_left=0
	view=idx%MODES.size()
	if view==7: film_time=0
	near=0.10 if view in [1,6] else 0.35
	reset=true

func tick(dt: float, bus: Node3D, controls: Controls, speed: float):
	var frame := bus.global_transform
	var target := frame*Vector3(0.42,1.15,-4.15)
	var eye := frame*Vector3(2.6,4.78,15.38)
	fov=54.0+minf(4,absf(speed)*0.18)
	inspect_left=maxf(0,inspect_left-dt)
	if inspect_left>0:
		for layer in [2,3,4]: set_cull_mask_value(layer,true)
		inspect_hit(frame)
		controls.orbit_delta=Vector2.ZERO
		return
	set_cull_mask_value(2,view!=1)
	set_cull_mask_value(3,view!=1)
	set_cull_mask_value(4,view!=1 or hands)
	lean=lerpf(lean,controls.turn*minf(1,absf(speed)/8),1-exp(-dt*4.3))
	impact=maxf(0,impact-dt*1.75)
	if rear:
		fov=71.0
		global_position=frame*Vector3(0,3.15,5.52)
		look_at(frame*Vector3(0,0.05,11.7),frame.basis.y)
		reset=true
		return
	match view:
		0:
			if road and road.depot and station<74:
				var lift:=1-smoothstep(24,44,station)
				eye=frame*Vector3(0.65,4.1+3.4*lift,14.7+2.2*lift)
				target=frame*Vector3(0,1.35,-5)
			global_position=eye if reset else global_position.lerp(eye,1-exp(-dt*6.5))
			look_at(target)
		1:
			# Stabilise the driver's gaze without removing chassis movement.
			frame=frame.rotated_local(Vector3.RIGHT,-seat_pitch*0.42)
			frame=frame.rotated_local(Vector3.BACK,-seat_roll*0.55)
			if wide:
				fov=60.0
				global_transform=frame*Transform3D(Basis(Vector3.UP,0.018-lean*0.032)*Basis(Vector3.RIGHT,-0.071),Vector3(0.47,2.48,-5.46))
			elif city_cab:
				fov=56.5
				global_transform=frame*Transform3D(Basis(Vector3.UP,-lean*0.021)*Basis(Vector3.RIGHT,-0.058),Vector3(0,2.39,-5.46))
			else:
				fov=58.0
				global_transform=frame*Transform3D(Basis(Vector3.UP,0.114-lean*0.026)*Basis(Vector3.RIGHT,-0.129),Vector3(0.337-lean*0.022,2.373,-3.271))
		2:
			yaw-=controls.orbit_delta.x*0.008
			pitch=clampf(pitch+controls.orbit_delta.y*0.007,-0.055,1.38)
			target=frame*(Vector3.UP*1.56)
			var radius := 12.42
			if seaside:
				# Stay inside the treeline on the hill side when circling the coach.
				radius-=6.42*smoothstep(0.41,0.92,-sin(yaw)*cos(pitch))
			global_position=target+frame.basis*Vector3(sin(yaw)*cos(pitch),sin(pitch),cos(yaw)*cos(pitch))*radius
			look_at(target)
		3:
			global_transform=frame*Transform3D(Basis.IDENTITY,Vector3(-0.57,0.79,-5.53))
		4:
			global_position=frame*Vector3(-2.47,0.77,4.12)
			look_at(frame*Vector3(-1.09,0.86,-3.97))
		5:
			global_position=frame*Vector3(0,27,0)
			look_at(frame*Vector3(0,0,-5),-frame.basis.z)
		6:
			fov=75
			global_position=frame*Vector3(0,2.643,-3.29)
			look_at(frame*Vector3(0,2.26,0.45),frame.basis.y)
		7:
			film(dt,frame)
		FLYOVER:
			# Look back from an elevated road-aligned rig. Suspension, steering
			# and lane changes stay visible on the coach without shaking the view.
			fov=36.5
			if road and road.west:
				var ahead:=station+42
				var x:float=road.half(ahead)+road.median(ahead)*0.5
				var deck:=maxf(frame.origin.y,road.center(ahead).y)
				global_position=road.pose(ahead,x-2.35).origin
				global_position.y=deck+12.1
				var focal:Vector3=road.pose(station-16,x-0.22).origin
				focal.y=deck+1.32
				look_at(focal)
			else:
				global_position=frame*Vector3(1,10.5,-31)
				look_at(frame.origin+Vector3.UP*1.54)
	controls.orbit_delta=Vector2.ZERO
	if impact>0:
		translate_object_local(Vector3(kick*sin(impact*32),sin(impact*49),cos(impact*28))*impact*0.19)
		rotate_object_local(Vector3.BACK,kick*impact*0.043*sin(impact*23))
	reset=false

# Slow tracking shots with deliberate cuts. Use a level tracking frame so
# suspension bounce and steering inputs do not whip the camera around.
var film_time := 0.0
var film_basis := Basis.IDENTITY
var film_height := 0.0
const SHOT := 5.4
const CUTS := 6

func film(dt: float, frame: Transform3D):
	var level := frame.basis.z
	level.y=0
	var heading := Basis.looking_at(-level.normalized(),Vector3.UP)
	if reset:
		film_basis=heading
		film_height=frame.origin.y
	else:
		film_basis=film_basis.slerp(heading,1-exp(-dt*4.8))
		film_height=lerpf(film_height,frame.origin.y,1-exp(-dt*6.0))
	var centre := frame.origin
	centre.y=film_height
	var rig := Transform3D(film_basis,centre)
	var shot := floori(film_time/SHOT)%CUTS
	var u := fmod(film_time,SHOT)/SHOT
	var t := smoothstep(0,1,u)
	var eye := Vector3.ZERO
	var focus := Vector3(0,1.7,0)
	match shot:
		0:
			eye=Vector3(lerpf(3.2,6.6,t),lerpf(2.15,4.7,t),lerpf(-16,-12,t))
			fov=lerpf(36,43,t)
		1:
			eye=Vector3(-6.45 if seaside else -8.5,3.8+1.1*t,lerpf(-7,6,t))
			fov=59 if seaside else 51
		2:
			eye=Vector3(-4+8*t,6.5+6*t,14+3*t)
			focus.z=-2.6
			fov=48
		3:
			eye=Vector3(4.6,1.25+1.1*t,lerpf(8,2,t))
			focus=Vector3(0.6,1.5,-1.55)
			fov=58
		4:
			eye=Vector3(7.6-10*t,19+6*t,6-3*t)
			focus.z=-3
			fov=46
		5:
			var angle := lerpf(0.36,2.86,u)
			eye=Vector3(sin(angle)*11,5.6+2.7*sin(angle),cos(angle)*13)
			fov=45
	global_position=rig*eye
	look_at(rig*focus)
	film_time=fmod(film_time+dt,SHOT*CUTS)
