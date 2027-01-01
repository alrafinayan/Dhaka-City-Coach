extends RefCounted

const LOCK := 1.5*TAU
const MODES := ["Wheel","Arrows","Tilt"]
var mode := 0
var sensitivity := 1.45
var zero := 0.0
var turn := 0.0
var rebase:=false
var drag_angle := 0.0
var wheel_delta := 0.0
var held := {}
var wheel_pos: Vector2
var cab_pos: Vector2
var drag_origin: Vector2
var steering_finger := -1
var wheel_held_angle:=false
var accel := false
var brake := false
var horn := false
var orbit_delta := Vector2.ZERO

func sensor() -> float:
	var v := Input.get_gravity()
	if v.length_squared()<1.0:
		v=Input.get_accelerometer()
	return v.x / 9.81

func calibrate():
	zero=sensor()

func grab(id: int, what: String, p: Vector2):
	if what in ["Wheel","CabWheel"]:
		if down("Wheel") and steering_finger!=id: return
		wheel_held_angle=true
		steering_finger=id
		drag_origin=cab_pos if what=="CabWheel" else wheel_pos
		held[id]="Wheel"
		rebase=false
		drag_angle=(p-drag_origin).angle()
		wheel_delta=turn*LOCK
	else:
		held[id]=what

func drag(id: int, p: Vector2, delta: Vector2):
	if held.get(id)=="Wheel":
		if p.distance_to(drag_origin)<28:
			rebase=true
			return
		var angle := (p-drag_origin).angle()
		if rebase or absf(angle_difference(drag_angle,angle))>2.6:
			rebase=false
			drag_angle=angle
			return
		wheel_delta=clampf(wheel_delta+1.8*angle_difference(drag_angle,angle),-LOCK,LOCK)
		drag_angle=angle
	elif held.get(id)=="Orbit":
		orbit_delta+=delta

func reset():
	held.clear()
	wheel_held_angle=false
	wheel_delta=0
	steering_finger=-1
	turn=0
	accel=false
	brake=false
	horn=false
	orbit_delta=Vector2.ZERO

func down(name: String) -> bool:
	return name in held.values()

# Preserve full lock but soften tiny corrections at motorway speeds.
func road_input(speed: float) -> float:
	var blend := 0.12+0.39*smoothstep(5,29,absf(speed))
	return turn*lerpf(1.0,absf(turn),blend)

func tick(dt: float, speed := 0.0):
	accel=down("Gas") or Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)
	brake=down("Brake") or Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)
	horn=down("Horn") or Input.is_key_pressed(KEY_SPACE)
	var desired := 0.0
	if mode==0 and down("Wheel"):
		desired=wheel_delta/LOCK
	if mode==2:
		desired=clampf((sensor()-zero)*sensitivity,-1,1)
		desired=signf(desired)*maxf(0,absf(desired)-0.045)/0.955
		desired=lerpf(turn,desired,1-exp(-dt*12))
	if down("Left") or Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		wheel_held_angle=false
		desired=-1
	if down("Right") or Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		wheel_held_angle=false
		desired=1
	if mode==0 and wheel_held_angle and not down("Wheel"):
		# Freeze the displayed angle even when the drag target was still moving.
		return
	var pace := smoothstep(4,25,absf(speed))
	var rate := 3.2 if down("Wheel") else 1.85-0.43*pace
	if desired==0 or desired*turn<0: rate=2.18+0.85*pace
	turn=move_toward(turn,desired,dt*rate)
