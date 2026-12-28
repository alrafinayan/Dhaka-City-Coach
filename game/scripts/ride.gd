extends RefCounted

# Damped chassis movement around a sprung neutral position, in SI units.
var pitch := 0.0
var roll := 0.0
var height := 0.0
var pitch_rate := 0.0
var roll_rate := 0.0
var vertical_rate := 0.0
var acceleration := 0.0
var gear := 1
var shift := 0.0
var brake_line := 0.0
var last_strike := -1
var strike := false
var rpm := 650.0
const UP := [4.5,8.0,12.3,16.9,21.2,27.0,34.0,43.0,100.0]
const RATIOS := [342,201,141,104,83,69,54,43,35]

func power(v: float,dt: float,load_ratio: float) -> float:
	shift=maxf(0,shift-dt)
	if shift<=0:
		if gear<UP.size() and v>UP[gear-1]:
			gear+=1
			shift=0.35
		elif gear>1 and v<UP[gear-2]*0.74:
			gear-=1
			shift=0.19
	rpm=lerpf(rpm,clampf(absf(v)*RATIOS[gear-1]+210.0,650,2250),1-exp(-dt*9))
	var pull := (1.68-0.45*smoothstep(12,55,v))/(1+0.22*load_ratio)
	return pull*(0.08 if shift>0 else 1.0)

func spring(dt: float,road,old: float,s: float,x: float,v: float,turn: float,load_ratio: float):
	strike=false
	for axle in [3.01,-3.24]:
		var at: float=s+axle
		var key := floori(at/200)
		var hole: Vector3=road.pothole(key)
		if hole.z<=0 or absf(x-hole.x)>2.13: continue
		if (old+axle-hole.y)*(at-hole.y)>0 or absf(v)<0.2: continue
		var lateral := absf(absf(x-hole.x)-1.11)
		if lateral>hole.z+0.19: continue
		var id := 2*key+int(axle>0)
		if id==last_strike: continue
		last_strike=id
		strike=true
		var shock := clampf(absf(v)*0.043,0.08,0.86)*(1.0-0.35*lateral)
		vertical_rate-=shock
		pitch_rate-=signf(axle)*shock*0.23
		roll_rate-=signf(hole.x-x)*shock*0.25
	var curve: float=road.pose(s-6).basis.z.cross(road.pose(s+6).basis.z).y/12
	var lateral_g := clampf(curve*v*v+turn*absf(v)*0.19,-4,4)
	var wave := (sin(s*0.81)+0.43*sin(s*1.84))*0.0038*minf(1,absf(v)/9)
	var stiffness := 75.0-load_ratio*12
	vertical_rate+=((wave-height)*stiffness-9*vertical_rate)*dt
	height=clampf(height+vertical_rate*dt,-0.098,0.089)
	pitch_rate+=((clampf(acceleration,-6,3)*0.0042-pitch)*51-9*pitch_rate)*dt
	pitch=clampf(pitch+pitch_rate*dt,-0.039,0.039)
	roll_rate+=((lateral_g*0.012-roll)*47-8.6*roll_rate)*dt
	roll=clampf(roll+roll_rate*dt,-0.065,0.065)
