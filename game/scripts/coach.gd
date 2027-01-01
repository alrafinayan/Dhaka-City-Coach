extends Node3D

const Batch = preload("res://scripts/mesh.gd")
const PAINT := [["c4d947","eec779","10352e"],["443595","ff5970","61d6e6"],["b93328","ffbf38","143e5b"]]
const NAMES := ["Meghchura","Ruposhi Dheu","Rodtori"]
const DARK := Color("071320")
const TIRE := Color("17202b")
const WHITE := Color("eee9dc")
const METAL := Color("becbd0")
const AMBER := Color("ffac1a")
const BUILTIN := [0,1,2,4,5,6,7,8,9,10,11]
const TITLES := {3:"Custom PNG",4:"Sunset Express",5:"Padma Wave",6:"Meghna Dusk",7:"BRTC Red",8:"Nagar Sathi",9:"City Express",10:"Dhaka Paribahan",11:"Metro Link"}
const URBAN := [["cb1e26","f6b219","9c121c"],["eff3ef","16935a","006235"],["215eae","e8f2fe","16407e"]]
var skin := 0
var west := false
var coast := false
var inbound := false
const EXPRESS := ["Desh Travels","National Travels","Grameen Travels"]
const COLORS := [["c4d947","ebc879","084c33"],["163760","fcba3a","ebf4fc"],["007554","f9cf36","f73728"]]
var paint: Node3D
var needles := []
var suburb:=-1
var mirror_side := 0
var mirror_warmup := 3
var wheels := []
var tags := []
var dents=preload("res://scripts/body_damage.gd").new()
var glass := []
var slide := [0.0,0.0]
var windows := [false,false]
var wipers := []
var mirrors := []
var blinkers := []
var door: MeshInstance3D
var brakes: MeshInstance3D
var front: MeshInstance3D
var beam: SpotLight3D
var steering: MeshInstance3D
var door_open := false
var door_slide := 0.0
var wiping := false
var phase := 0.0
var lamps := 0
var projector:ShaderMaterial
var last_beam:=-1
var standard_head:MeshInstance3D
var signal_mode := 0
var mirror_views := []
var mirror_clock := 0.0
var clock := 0.0
var wet_glow: MeshInstance3D
var ground: MeshInstance3D
var bounce := 0.0
var cabin := preload("res://scripts/cabin.gd").new()

func _ready():
	var body := Batch.new()
	body.flexible=true
	var tint := Batch.new()
	var glazing := Batch.new()
	var chrome := Batch.new()
	var brake := Batch.new()
	var glow := Batch.new()
	var standard:=Batch.new()
	var shadow := Batch.new()
	var trim := Batch.new()
	shadow.patch(Vector3(0,0.046,0),Vector2(3.45,11.9),1.0)
	for side in [-1,1]:
		for axle in [-3.01,3.24]:
			shadow.patch(Vector3(side*1.24,0.051,axle),Vector2(1.04,1.84),0.98)
	shadow.patch(Vector3(0.42,0.043,0.76),Vector2(4.68,12.13),0.44)
	for rear_axle in [-3.01,3.24]:
		shadow.patch(Vector3(0,0.056,rear_axle),Vector2(3.52,2.65),0.68)
	ground=shadow.finish(self,"shadow")
	ground.top_level=true
	var reflected := Batch.new()
	for side in [-1,1]:
		var a:=Vector3(1.09*side,0.064,5.94)
		var u:=Vector3.RIGHT*0.71
		var v:=Vector3.BACK*1.65
		reflected.face(a-u+v,a+u+v,a+u-v,a-u-v,Color(1,0.03,0.01,0.54))
	wet_glow=reflected.finish(ground,"glow",46)
	wet_glow.hide()
	body.rounded(Vector3(0,0.51,0),Vector3(2.33,0.52,10.22),0.35,TIRE)
	body.rounded(Vector3(0,0.933,0),Vector3(2.57,1.075,10.53),0.24,WHITE)
	body.rounded(Vector3(0,1.619,1.195),Vector3(2.57,0.371,8.14),0.24,TIRE)
	for side in [-1,1]:
		body.box(Vector3(side*1.219,1.645,-4.017),Vector3(0.098,0.374,2.29),DARK)
	body.box(Vector3(0,1.651,-5.128),Vector3(2.433,0.346,0.135),DARK)
	body.box(Vector3(0,1.481,-3.875),Vector3(2.37,0.021,2.017),TIRE)
	body.rounded(Vector3(0,3.26,0),Vector3(2.59,0.33,10.49),0.27,WHITE,0.026)
	body.rounded(Vector3(0,3.47,0),Vector3(2.53,0.18,10.29),0.38,WHITE,0.06)
	body.rounded(Vector3(0,3.63,0.92),Vector3(1.87,0.18,4.7),0.25,METAL,0.07)
	trim.face(Vector3(-0.7,3.731,2.59),Vector3(0.7,3.731,2.59),Vector3(0.7,3.731,-0.21),Vector3(-0.7,3.731,-0.21),Color.WHITE,Rect2(0.502,0.005,0.494,0.488))
	for j in 6:
		body.box(Vector3(0,3.74,-0.34-j*0.093),Vector3(1.49,0.024,0.049),DARK)
	for side in [-1,1]:
		body.box(Vector3(side*1.084,3.56,0),Vector3(0.046,0.038,9.3),METAL)
		for i in 7:
			var z := 4.53-i*1.205
			var p := Vector3(side*1.29,2.42,z)
			var u := Vector3.UP*0.692
			var r := Vector3.BACK*0.602
			tint.face(p-r-u,p+r-u,p+r+u,p-r+u,Color(0.06,0.2,0.24,0.19))
			var pane_pos: Vector3= p+Vector3.RIGHT*side*0.03
			glazing.face(pane_pos-r-u,pane_pos+r-u,pane_pos+r+u,pane_pos-r+u,WHITE)
			body.box(p+Vector3(0.018*side,0.625,0),Vector3(0.03,0.13,1.19),DARK)
			body.box(p-Vector3.BACK*0.593,Vector3(0.073,1.41,0.065),DARK)
			trim.trim(Vector3(side*1.31,2.47,z-0.454),0.219,1.22,Rect2(0.005,0.003,0.127,0.486),side*PI/2)
			body.box(Vector3(side*1.32,2.86,z),Vector3(0.011,0.026,1.15),METAL)
			body.box(Vector3(side*1.328,2.01,z-0.5),Vector3(0.017,0.17,0.045),METAL)
		for z in [-5.21,-3.32,5.18]:
			body.box(Vector3(1.235*side,2.34,z),Vector3(0.12,1.68,0.12),DARK)
		body.box(Vector3(side*1.292,1.73,0),Vector3(0.04,0.09,10.5),DARK)
		for i in 3:
			body.box(Vector3(side*1.33,0.91,i*1.32-1.25),Vector3(0.045,0.08,0.27),METAL)
		chrome.box(Vector3(side*1.333,1.69,0),Vector3(0.024,0.028,10.18),METAL)
		body.box(Vector3(side*1.317,0.433,0),Vector3(0.042,0.112,10.22),TIRE)
		for j in 9:
			body.box(Vector3(side*1.329,0.805+j*0.061,4.34),Vector3(0.03,0.039,0.94),DARK)
		for j in 3:
			var latch := Vector3(side*1.356,1.04,j*1.24-1.18)
			body.box(latch,Vector3(0.016,0.088,0.198),TIRE)
			chrome.box(latch+Vector3(side*0.011,0.015,0),Vector3(0.018,0.028,0.126),METAL)
		# Exterior mirrors are separate so their angle responds to steering.
		body.beam(Vector3(side*1.22,3.22,-5.11),Vector3(side*1.64,2.98,-5.64),0.085,DARK)
		var mirror := Batch.new()
		mirror.rounded(Vector3.ZERO,Vector3(0.31,0.66,0.16),0.066,DARK)
		mirror.oval(Vector3(0,0,-0.056),Vector3(0.16,0.33,0.106),Color("1c282d"),16)
		mirror.box(Vector3(0,0.04,-0.163),Vector3(0.204,0.023,0.02),AMBER)
		mirror.box(Vector3(0,0,0.083),Vector3(0.255,0.55,0.025),Color("83adc1"))
		mirror.box(Vector3(0,-0.13,0.097),Vector3(0.255,0.25,0.018),Color("496070"))
		var obj := mirror.finish(self)
		obj.position=Vector3(side*1.63,2.74,-5.62)
		obj.layers=2
		mirrors.append(obj)
		var pane := Batch.new()
		pane.box(Vector3.ZERO,Vector3(0.023,1.39,1.73),Color(0.29,0.61,0.69,0.195))
		var window := pane.finish(self,"glass")
		window.position=Vector3(side*1.255,2.43,-4.26)
		glass.append(window)
		var flash := Batch.new()
		for z in [-5.31,5.33]:
			flash.box(Vector3(side*1.12,1.16,z),Vector3(0.22,0.19,0.06),AMBER)
		flash.box(Vector3(side*1.33,1.38,-2.15),Vector3(0.05,0.12,0.24),AMBER)
		blinkers.append(flash.finish(self,"light"))
		for z in [-3.01,3.24]:
			var tire := Node3D.new()
			add_child(tire)
			tire.position=Vector3(side*1.23,0.545,z)
			wheels.append(tire)
			for k in 3:
				var disc := MeshInstance3D.new()
				var cyl := CylinderMesh.new()
				cyl.top_radius=[0.554,0.35,0.19][k]
				cyl.bottom_radius=cyl.top_radius
				cyl.height=0.33+k*0.028
				cyl.radial_segments=36
				cyl.rings=1
				var mat := StandardMaterial3D.new()
				mat.albedo_color=[TIRE,METAL,DARK][k]
				mat.roughness=0.24 if k==1 else 0.47
				mat.metallic=0.78 if k==1 else 0.26
				cyl.material=Batch.material("rubber") if k==0 else mat
				disc.mesh=cyl
				disc.rotation.z=PI/2
				tire.add_child(disc)
			var bolts := Batch.new()
			for j in 10:
				var a := j*TAU/10
				bolts.box(Vector3(side*0.203,sin(a)*0.255,cos(a)*0.255),Vector3(0.018,0.066,0.069),DARK)
				bolts.box(Vector3(side*0.205,sin(a)*0.148,cos(a)*0.148),Vector3.ONE*0.035,METAL)
			for j in 15:
				var a := j*PI/15
				var b := (j+1)*PI/15
				var c := Vector3(1.365*side,0.54,z)
				body.beam(c+Vector3(0,sin(a),cos(a))*0.595,c+Vector3(0,sin(b),cos(b))*0.595,0.052,DARK)
			for j in 24:
				var a := j*TAU/24
				var b := (j+1)*TAU/24
				var rim := Vector3(side*0.196,0,0)
				bolts.beam(rim+Vector3(0,sin(a),cos(a))*0.34,rim+Vector3(0,sin(b),cos(b))*0.34,0.019,METAL)
			bolts.oval(Vector3(side*0.213,0,0),Vector3(0.035,0.103,0.103),METAL,12)
			bolts.finish(tire)
		# Recessed luggage doors, reflectors and high visibility rear chevrons.
		for j in 4:
			var latch := Vector3(side*1.343,0.92,-1.92+j*1.29)
			body.box(latch,Vector3(0.016,0.86,0.019),DARK)
			chrome.box(latch+Vector3(0,0.36,0.22),Vector3(0.027,0.05,0.23),METAL)
		for j in 6:
			var mark := Vector3(side*1.354,0.51,-4.66+j*1.87)
			body.box(mark,Vector3(0.023,0.095,0.206),DARK)
			glow.box(mark+Vector3.RIGHT*side*0.014,Vector3(0.021,0.054,0.151),AMBER)
			var stripe := Vector3(side*(0.16+j*0.126),1.215,5.39)
			body.beam(stripe,stripe+Vector3(side*0.071,0.107,0),0.022,METAL)
		body.box(Vector3(side*1.12,0.29,3.95),Vector3(0.409,0.41,0.048),TIRE)
		# Raised rear lamp clusters, trailing strips and stepped running lights.
		body.box(Vector3(side*1.05,1.17,5.303),Vector3(0.245,1.27,0.081),TIRE)
		for j in 4:
			var a := Vector3(side*1.124,0.801+j*0.18,5.369)
			var b := Vector3(side*0.97,0.738+j*0.18,5.369)
			body.beam(a,b,0.087,Color("cd1522"))
			brake.beam(a+Vector3.BACK*0.05,b+Vector3.BACK*0.05,0.072,Color("ff3926"))
		body.beam(Vector3(side*1.12,1.46,5.365),Vector3(side*1.12,1.76,5.365),0.082,Color("f92122"))
		glow.box(Vector3(side*1.12,1.606,5.41),Vector3(0.059,0.251,0.021),Color("ff2620"))
		var socket:=Vector3(side*0.82,0.91,-5.394)
		body.rounded(socket,Vector3(0.77,0.238,0.088),0.039,DARK)
		for k in 2:
			var bulb:=socket+Vector3(side*(k-0.5)*0.222,0.033*k,-0.05)
			chrome.oval(bulb,Vector3(0.093,0.083,0.022),METAL,12)
			body.oval(bulb+Vector3.FORWARD*0.014,Vector3(0.077,0.067,0.022),Color("204052"),12)
			standard.oval(bulb+Vector3.FORWARD*0.033,Vector3(0.057,0.055,0.009),Color("effaff"),10)
		var drl:=Vector3(side*0.48,0.817,-5.46)
		var corner:=Vector3(side*1.04,0.792,-5.46)
		chrome.beam(drl,corner,0.017,Color("d5eeff"))
		chrome.beam(corner,Vector3(side*1.207,1.18,-5.413),0.017,Color("d5eeff"))
		standard.beam(drl,corner,0.026,Color("f1faff"))
		standard.beam(corner,Vector3(side*1.207,1.18,-5.413),0.026,Color("edfaff"))
		body.box(Vector3(side*0.915,0.554,-5.388),Vector3(0.39,0.138,0.055),DARK)
		chrome.oval(Vector3(side*0.994,0.556,-5.429),Vector3(0.06,0.055,0.021),METAL)
		var arm := Batch.new()
		arm.beam(Vector3.ZERO,Vector3(0,0.666,0),0.016,TIRE)
		arm.beam(Vector3(0.063,0,0),Vector3(0.029,0.664,0),0.012,TIRE)
		arm.box(Vector3(0,0.746,0),Vector3(0.027,0.703,0.027),TIRE)
		var wiper := arm.finish(self)
		wiper.position=Vector3(side*0.58-0.18,1.845,-5.123)
		wipers.append(wiper)
	body.box(Vector3(0,3.071,-5.281),Vector3(2.23,0.391,0.024),DARK)
	body.rounded(Vector3(0,2.485,4.735),Vector3(2.58,1.535,1.155),0.196,DARK)
	body.box(Vector3(0,2.492,5.319),Vector3(2.3,1.338,0.018),Color("101b21"))
	glazing.trim(Vector3(0,2.49,5.333),2.28,1.32,Rect2(0,0,1,1))
	trim.trim(Vector3(0,2.62,5.34),2.02,0.505,Rect2(0.004,0.508,0.49,0.226))
	# Deep rubber window surround, a small rear washer and coach vents.
	for side in [-1,1]:
		body.box(Vector3(1.149*side,2.485,5.338),Vector3(0.039,1.33,0.024),TIRE)
		body.box(Vector3(side*0.74,1.524,5.371),Vector3(0.3,0.067,0.036),METAL)
	body.box(Vector3(0,3.247,5.28),Vector3(2.22,0.084,0.159),DARK)
	brake.box(Vector3(0,3.251,5.37),Vector3(1.24,0.056,0.044),Color("ff2025"))
	for side in [-1,1]:
		body.box(Vector3(side*1.06,3.226,5.385),Vector3(0.14,0.056,0.031),AMBER)
		body.beam(Vector3(side*1.2,1.89,5.325),Vector3(0,1.68,5.325),0.06,METAL)
		body.box(Vector3(side*1.069,0.45,5.319),Vector3(0.207,0.073,0.042),Color("e52425"))
	for j in 6:
		# Flush slats avoid subpixel glints from projecting chrome edges.
		var edge:=Vector3(0.86-j*0.026,0,0)
		var low:=Vector3(0,0.717+0.075*j,5.375)
		var top:=low+Vector3.UP*0.056
		body.face(low-edge,low+edge,top+edge,top-edge,Color("202d33"))
		body.box(Vector3(0,0.64+0.075*j,-5.325),Vector3(1.025,0.04,0.044),DARK)
	body.rounded(Vector3(0,0.509,0),Vector3(2.614,0.24,10.649),0.236,DARK)
	body.box(Vector3(0,0.42,5.329),Vector3(1.884,0.06,0.076),METAL)
	trim.trim(Vector3(0,0.607,5.404),0.737,0.239,Rect2(0.004,0.765,0.3,0.225))
	trim.trim(Vector3(0,0.52,-5.411),0.655,0.209,Rect2(0.004,0.765,0.3,0.225),PI)
	tint.box(Vector3(0,2.41,-5.239),Vector3(2.44,1.37,0.015),Color(0.24,0.54,0.68,0.085))
	# Recessed binnacle and continuous wrap-around crash pad.
	var pad := Color("22272c")
	var lip := Color("606369")
	body.rounded(Vector3(0,1.734,-4.919),Vector3(2.465,0.208,0.545),0.093,pad)
	body.rounded(Vector3(0.365,1.866,-4.842),Vector3(1.797,0.393,0.61),0.098,TIRE)
	body.rounded(Vector3(0.363,2.058,-4.771),Vector3(1.824,0.045,0.54),0.109,pad)
	body.box(Vector3(0.36,2.079,-4.585),Vector3(1.65,0.005,0.018),lip)
	body.box(Vector3(0,1.63,-4.515),Vector3(2.4,0.027,0.025),lip)
	var console := Batch.new()
	console.trim(Vector3(0.364,1.858,-4.524),1.72,0.37625,Rect2(0,0,1,1))
	console.finish(self,"console")
	for j in 2:
		var pointer := Batch.new()
		pointer.box(Vector3(0,0.051,0),Vector3(0.006,0.119,0.007),Color("ff6437"))
		pointer.oval(Vector3.BACK*0.005,Vector3(0.012,0.012,0.007),Color("555f66"))
		var needle := pointer.finish(self,"light")
		needle.position=Vector3(0.319+j*0.3527,1.872,-4.515)
		needles.append(needle)
	# Yellow passenger grab rail with return bends and a padded partition.
	var rail := Color("ffb60e")
	body.box(Vector3(-0.886,1.753,-4.38),Vector3(0.656,0.157,0.094),TIRE)
	for j in 2:
		var x := -1.163+j*0.562
		var sign_x := -1 if j==0 else 1
		body.box(Vector3(x,1.84,-4.375),Vector3(0.064,0.064,0.067),DARK)
		body.beam(Vector3(x,1.856,-4.375),Vector3(x,2.045,-4.375),0.033,rail)
		for k in 6:
			var a := k*PI/12
			var b := (k+1)*PI/12
			var c := Vector3(x-sign_x*0.06,2.045,-4.375)
			body.beam(c+Vector3(sign_x*cos(a),sin(a),0)*0.06,c+Vector3(sign_x*cos(b),sin(b),0)*0.06,0.033,rail)
	body.beam(Vector3(-1.103,2.105,-4.375),Vector3(-0.661,2.105,-4.375),0.033,rail)
	body.beam(Vector3(-1.163,1.97,-4.375),Vector3(-0.601,1.97,-4.375),0.026,rail)
	body.box(Vector3(1.172,1.815,-3.96),Vector3(0.185,0.135,1.059),pad)
	for j in 2:
		body.oval(Vector3(1.165,1.885,-4.18+j*0.21),Vector3(0.069,0.008,0.069),METAL)
		body.oval(Vector3(1.165,1.891,-4.18+j*0.21),Vector3(0.06,0.007,0.06),DARK)
	body.box(Vector3(0,3.027,-5.075),Vector3(2.52,0.192,0.23),pad)
	body.box(Vector3(0,2.932,-5.096),Vector3(2.48,0.032,0.098),DARK)
	body.box(Vector3(-0.278,2.38,-5.187),Vector3(0.034,1.169,0.043),DARK)
	body.box(Vector3(-0.278,2.38,-5.159),Vector3(0.014,1.169,0.016),lip)
	for side in [-1,1]:
		body.beam(Vector3(side*1.201,1.77,-5.11),Vector3(side*1.18,3.067,-5.11),0.084,pad)
		body.box(Vector3(side*1.202,2.45,-4.86),Vector3(0.028,1.24,0.029),DARK)
	var wheel := Batch.new()
	for j in 64:
		var a := j*TAU/64
		var b := (j+1)*TAU/64
		var va := Vector3(cos(a),sin(a),0)
		var vb := Vector3(cos(b),sin(b),0)
		for k in 8:
			var u := k*PI/4
			var v := (k+1)*PI/4
			var ru := 0.245+0.022*cos(u)
			var rv := 0.245+0.022*cos(v)
			var zu := Vector3.BACK*0.022*sin(u)
			var zv := Vector3.BACK*0.022*sin(v)
			wheel.face(va*ru+zu,vb*ru+zu,vb*rv+zv,va*rv+zv,Color("27282b"))
		wheel.beam(va*0.23+Vector3.BACK*0.017,vb*0.23+Vector3.BACK*0.017,0.003,lip)
	for j in [-1,1]:
		wheel.beam(Vector3(0,0.008,0),Vector3(j*0.232,0.044,0),0.061,pad)
		wheel.beam(Vector3(0,0.032,0.033),Vector3(j*0.219,0.066,0.033),0.009,METAL)
		wheel.beam(Vector3(j*0.036,0,0),Vector3(j*0.077,-0.222,0),0.046,TIRE)
		for k in 3:
			wheel.box(Vector3(j*(0.124+0.026*k),0.027,0.034),Vector3(0.021,0.031,0.011),DARK)
	wheel.rounded(Vector3.ZERO,Vector3(0.194,0.137,0.094),0.035,lip)
	wheel.rounded(Vector3.BACK*0.009,Vector3(0.185,0.126,0.093),0.037,pad)
	wheel.oval(Vector3.BACK*0.058,Vector3(0.031,0.022,0.006),METAL)
	wheel.oval(Vector3.BACK*0.063,Vector3(0.026,0.017,0.004),DARK)
	steering=wheel.finish(self)
	steering.position=Vector3(0.50,1.711,-4.322)
	steering.rotation.x=-0.37
	var leaf := Batch.new()
	leaf.box(Vector3(0,-0.691,0),Vector3(0.098,1.31,1.04),DARK)
	leaf.box(Vector3(0,1.277,0),Vector3(0.098,0.132,1.04),DARK)
	for dz in [-0.482,0.0,0.482]:
		leaf.box(Vector3(0,0.609,dz),Vector3(0.099,1.37,0.068),DARK)
	for dz in [-0.232,0.232]:
		leaf.box(Vector3(-0.059,-0.69,dz),Vector3(0.019,0.976,0.38),Color("253440"))
	leaf.box(Vector3(-0.059,0,0),Vector3(0.02,2.52,0.032),METAL)
	door=leaf.finish(self)
	var door_pane := Batch.new()
	door_pane.box(Vector3(0,0.595,0),Vector3(0.01,1.24,0.948),Color(0.1,0.22,0.25,0.19))
	door_pane.finish(door,"glass")
	door.position=Vector3(-1.343,1.79,-4.49)
	# Wrap the windscreen around the corners without obstructing the cockpit.
	for j in 20:
		var a := (j-10)*0.123
		var b := (j-9)*0.123
		var left := Vector3(a,1.744+0.069*a*a,-5.393+0.113*a*a)
		var right := Vector3(b,1.744+0.069*b*b,-5.393+0.113*b*b)
		var top := Vector3(0,1.152,0.068)
		var belt_a:=Vector3(a,1.227+0.284*a*a,-5.438+0.073*a*a)
		var belt_b:=Vector3(b,1.227+0.284*b*b,-5.438+0.073*b*b)
		body.face(belt_b,belt_a,left,right,Color("09151c"))
		var chin:=Vector3(0,-0.064,0.004)
		chrome.face(belt_a,belt_b,belt_b+chin,belt_a+chin,Color("ced9d6"))
		# Sweep the lower apron around the projector pods and tuck in the splitter.
		var lip_a:=Vector3(a,0.717+0.04*a*a,-5.419+0.031*a*a)
		var lip_b:=Vector3(b,0.717+0.04*b*b,-5.419+0.031*b*b)
		var low_a:=Vector3(a,0.376+0.036*a*a,-5.346+0.076*a*a)
		var low_b:=Vector3(b,0.376+0.036*b*b,-5.346+0.076*b*b)
		body.face(belt_b+chin,belt_a+chin,lip_a,lip_b,Color("0b151a"))
		body.face(lip_b,lip_a,low_a,low_b,Color("232e32"))
		chrome.beam(low_a,low_b,0.026,METAL)
		chrome.beam(lip_a,lip_b,0.015,Color("89979c"))
		glazing.face(right,left,left+top,right+top,WHITE)
		body.beam(left,right,0.064,DARK)
		chrome.beam(left-Vector3.UP*0.043,right-Vector3.UP*0.043,0.022,METAL)
		var bottom := Vector3(a,0.795+0.146*a*a,-5.392+0.036*a*a)
		chrome.beam(bottom,Vector3(b,0.795+0.146*b*b,-5.392+0.036*b*b),0.033,METAL)
	for j in 4:
		chrome.box(Vector3(0,0.88+j*0.062,-5.444),Vector3(0.88-j*0.066,0.013,0.023),METAL)
	var film := glazing.finish(self)
	film.layers=2
	var glass_mat:=Batch.material("glazing")
	film.material_override=glass_mat
	chrome.finish(self,"paint").set_meta("crumple",true)
	var shell=body.finish(self,"enamel")
	shell.set_meta("crumple",true)
	shell.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	trim.finish(self,"trim")
	tint.finish(self,"glass")
	brakes=brake.finish(self,"light")
	front=glow.finish(self,"light")
	standard_head=standard.finish(self,"light")
	for lights in [front,standard_head,brakes]: lights.set_meta("crumple",true)
	beam=SpotLight3D.new()
	add_child(beam)
	beam.position=Vector3(0,1.4,-5.46)
	beam.rotation.x=-0.17
	beam.spot_angle=54
	beam.spot_attenuation=0.54
	beam.light_specular=0.25
	beam.light_color=Color("e2eeff")
	add_child(cabin)
	people(0,0)
	livery(0)

func people(count: int,turn: float):
	cabin.pose(count,turn,steering)

const GREEN_PLATE := Color("009763")

func livery(id: int, texture: Texture2D = null):
	if paint:
		paint.free()
	paint=Node3D.new()
	add_child(paint)
	tags.clear()
	skin=id
	standard_head.visible=lamps>0 and id!=0
	projector=null
	last_beam=-1
	var idx := id%3
	var palette: Array=COLORS if west else PAINT
	var municipal := id in [7,8]
	var river := id in [5,6,7,8]
	if river:
		idx=0 if id==5 else 1
		palette=[["063e47","ffb633","009888"],["201e42","ff8443","953451"]]
	if municipal:
		idx=id-7
		palette=[["b31c26","ffda71","00634c"],["ffedbd","008785","113969"]]
	var urban := id in [9,10,11]
	if urban: palette=URBAN
	var art := Batch.new()
	var col := Color("ef680e") if id==4 else Color(palette[idx][0])
	var stripe := Color("ffc43c") if id==4 else Color(palette[idx][1])
	var band := Batch.new()
	var logos := Batch.new()
	for skin_mesh in [band,logos,art]: skin_mesh.flexible=true
	if id==0:
		var face=preload("res://scripts/frontage.gd").attach(paint,true)
		projector=ShaderMaterial.new()
		projector.shader=preload("res://scripts/projector.gdshader")
		projector.set_shader_parameter("atlas",preload("res://art/fronts.png"))
		projector.set_shader_parameter("beam_level",float(lamps))
		face.material_override=projector
		for side in [-1,1]:
			var axle=wheels[1 if side<0 else 3].duplicate()
			paint.add_child(axle)
			axle.position.z=2.01
			tags.append(axle)
			band.beam(Vector3(side*1.24,3.23,-5.14),Vector3(side*1.62,3.008,-5.65),0.074,col)
			band.oval(Vector3(side*1.63,2.74,-5.714),Vector3(0.154,0.332,0.111),col,16)
	if id in [0,1,2]:
		band.rounded(Vector3(0,3.48,0),Vector3(2.56,0.201,10.35),0.34,Color("e0e885") if id==0 else col,0.04)
		if id==0:
			band.rounded(Vector3(0,1.472,5.31),Vector3(1.879,0.55,0.162),0.071,col)
			band.box(Vector3(0,1.53,5.401),Vector3(1.59,0.04,0.02),stripe)
			for k in 3:
				band.box(Vector3(0,1.32+k*0.051,5.407),Vector3(1.18-k*0.07,0.018,0.012),DARK)
		band.rounded(Vector3(0,3.41,5.12),Vector3(2.57,0.142,0.6),0.14,DARK)
		band.box(Vector3(0,3.389,5.431),Vector3(1.39,0.04,0.024),Color("c32c2a"))
		for side in [-1,1]:
			var edge:float=side*1.335
			band.box(Vector3(edge,3.177,0.49),Vector3(0.015,0.115,9.22),DARK)
			band.box(Vector3(edge,1.73,0.46),Vector3(0.025,0.054,9.24),METAL)
			band.beam(Vector3(side*0.33,0.569,5.396),Vector3(side*0.939,0.876,5.396),0.072,stripe)
			band.beam(Vector3(side*0.939,0.876,5.396),Vector3(side*1.236,1.94,5.295),0.065,col)
			var base:=Vector3(side*1.347,1.285,2.11)
			for i in 3:
				var u:=base+Vector3(0,i*0.15,0.38*i)
				var v:=u+Vector3(0,0.396,1.51)
				band.face(u,v,v+Vector3.BACK*0.42,u+Vector3.BACK*0.58,stripe if i==1 else DARK)
	band.rounded(Vector3(0,1.003,0),Vector3(2.613,0.817,10.624),0.238,col)
	for side in [-1,1]:
		band.box(Vector3(1.291*side,1.545,0),Vector3(0.032,0.28,10.179),col)
	for side in [-1,1]:
		band.box(Vector3(side*1.303,3.247,0),Vector3(0.028,0.119,10.13),col)
		if urban:
			var panel:=Rect2(0.015,(771.0+84*idx)/1024.0,0.84,0.076)
			art.trim(Vector3(side*1.339,1.404,0),9.97,0.51,panel,side*PI/2)
			band.box(Vector3(side*1.32,0.805,0),Vector3(0.014,0.65,10.09),Color(palette[idx][2]))
			band.box(Vector3(side*1.329,1.114,0),Vector3(0.012,0.078,10.09),stripe)
			band.box(Vector3(side*1.319,3.304,0),Vector3(0.025,0.26,10.14),col)
			band.box(Vector3(side*1.326,3.221,0),Vector3(0.017,0.039,10.17),stripe)
			var x: float=side*1.337
			var a:=Vector3(x,0.55,3.42)
			var b:=Vector3(x,1.08,0.36)
			band.face(a,b,b+Vector3.BACK*4.62,Vector3(x,0.55,4.98),stripe)
			for z in [-2.62,0.0,2.66]:
				band.box(Vector3(side*1.34,2.37,z),Vector3(0.052,1.32,0.043),col)
		for j in (0 if urban else 3):
			var x: float = side*(1.32+0.002*j)
			var col2: Color=[WHITE,stripe,Color(palette[idx][2])][j]
			if id==4: col2=[Color("9c2718"),stripe,WHITE][j]
			for i in 18:
				var t := i/18.0
				var u := (i+1)/18.0
				var low := 0.631+j*0.115+0.634*pow(t,3)
				var high := 0.631+j*0.115+0.634*pow(u,3)
				if id==4:
					low+=0.21*sin(t*TAU*1.35)+0.11
					high+=0.21*sin(u*TAU*1.35)+0.11
				band.face(Vector3(x,low,t*10.12-5.06),Vector3(x,high,u*10.12-5.06),
					Vector3(x,high+0.102,u*10.12-5.06),Vector3(x,low+0.102,t*10.12-5.06),col2)
		for j in 4:
			band.box(Vector3(side*1.33,1.14,j*1.24-1.8),Vector3(0.011,1.02,0.017),DARK)
		for z in [-4.73,-2.1,2.2,4.77]:
			band.box(Vector3(side*1.337,0.58,z),Vector3(0.026,0.061,0.149),AMBER)
		if municipal:
			# Sliding panes and steel guard rails above the painted waist.
			for y in [1.87,2.02,2.68]:
				band.box(Vector3(side*1.342,y,0.42),Vector3(0.027,0.033,8.91),METAL)
			for j in 8:
				band.box(Vector3(side*1.34,2.34,-3.74+j*1.19),Vector3(0.04,1.22,0.052),col)
			band.box(Vector3(side*1.345,3.18,0),Vector3(0.04,0.19,10.05),Color(palette[idx][2]))
		if urban: continue
		if river:
			art.trim(Vector3(side*1.347,1.153,0),9.97,1.07,Rect2(0,idx*0.5+0.002,1,0.496),side*PI/2)
			for z in [-4.4,-2.2,0.0,2.2,4.4]:
				band.box(Vector3(side*1.354,0.633,z),Vector3(0.016,0.056,0.23),METAL)
			band.box(Vector3(side*1.32,3.31,0),Vector3(0.03,0.07,10.06),stripe)
		elif texture:
			var custom := Batch.new()
			var p := Vector3(side*1.34,1.09,0)
			var r := Vector3(0,0,-5.19*side)
			var u := Vector3.UP*0.61
			custom.face(p-r-u,p+r-u,p+r+u,p-r+u,Color.WHITE)
			var mesh := custom.finish(paint)
			var mat := StandardMaterial3D.new()
			mat.albedo_texture=texture
			mat.cull_mode=BaseMaterial3D.CULL_DISABLED
			mesh.material_override=mat
		elif id==0:
			var anchor:=Vector3(side*1.348,1.04,-2.63)
			var far:=Vector3(side*1.348,1.48,2.55)
			band.face(anchor,far,far+Vector3.UP*0.15,anchor+Vector3.UP*0.48,Color("47612b"))
			band.face(anchor,far,far-Vector3.UP*0.043,anchor-Vector3.UP*0.085,stripe)
		else:
			logos.board(Vector3(side*1.346,1.25,0),4.36 if west else 3.45,0.87,idx,side*PI/2)
	for z in [-5.312,5.325]:
		if id==0 or (z<0 and id in [1,2]):continue
		band.box(Vector3(0,1.452,z),Vector3(2.175,0.476,0.038),col)
		band.box(Vector3(0,1.686,z),Vector3(2.114,0.046,0.045),stripe)
		if urban:
			var margin: float=[0.245,0.17,0.26][idx]
			var panel:=Rect2(margin,(771.0+84*idx)/1024.0,0.84-2*margin,0.076)
			art.trim(Vector3(0,1.445,z*1.009),1.85,0.34,panel,0.0 if z>0 else PI)
			band.box(Vector3(0,3.312,signf(z)*5.274),Vector3(2.14,0.238,0.04),col)
		elif river:
			art.trim(Vector3(0,1.437,z*1.009),1.89,0.444,Rect2(0.262,idx*0.5+0.002,0.476,0.496),0.0 if z>0 else PI)
		else: logos.board(Vector3(0,1.437,z*1.008),1.72,0.41,idx,0.0 if z>0 else PI)
	if suburb>=0:
		var board:=Batch.new()
		var sign_script=preload("res://scripts/station.gd")
		sign_script.sign_face(board,Vector3(0,2.62,5.366),2.09,suburb)
		sign_script.sign_face(board,Vector3(0,3.115,-5.46 if id==0 else -5.366),1.31,suburb,PI)
		board.finish(paint,"wayfinding")
	elif not west:
		logos.board(Vector3(0,2.62,5.366),2.09,0.535,3)
		logos.board(Vector3(0,3.115,-5.458 if id==0 else -5.366),1.31 if id==0 else 1.86,0.208 if id==0 else 0.37,3,PI)
	if west:
		logos.board(Vector3(0,2.62,5.366),2.09,0.535,3)
		logos.board(Vector3(0,3.115,-5.458 if id==0 else -5.366),1.31 if id==0 else 1.86,0.208 if id==0 else 0.37,3,PI)
		for side in [-1,1]:
			for i in 5:
				band.box(Vector3(1.344*side,3.24,i*1.92-3.7),Vector3(0.02,0.041,0.163),AMBER)
	if not west and skin in [1,2,4]:
		var sash:=Batch.new()
		for side in [-1,1]:
			sash.board(Vector3(1.369*side,1.236,0),6.51,0.676,10+mini(3,skin),side*PI/2)
		sash.finish(paint,"astra")
	if urban: art.finish(paint,"district")
	if river: art.finish(paint,"local" if municipal else "delta")
	band.finish(paint,"paint").set_meta("crumple",true)
	logos.finish(paint,("cox_home" if coast else "chapai_home") if inbound else "coast" if coast else "west" if west else "sign")
	for surface in paint.get_children():
		if surface is MeshInstance3D and surface.mesh and surface.mesh.get_surface_count()>0 and surface not in tags:
			surface.set_meta("crumple",true)
	dents.refresh(self)

var distance_scale := 1.0

func tick(dt: float, speed: float, turn: float, braking: bool):
	clock+=dt
	needles[0].rotation.z=2.21-absf(speed)*0.07956
	needles[1].rotation.z=1.71-fmod(absf(speed),5.6)*0.37
	if wiping:
		phase=fmod(phase+dt*5.6,TAU)
	else:
		phase=move_toward(phase,0,dt*7)
	for i in 2:
		slide[i]=move_toward(slide[i],1 if windows[i] else 0,dt*1.12)
		glass[i].position.y=2.43-slide[i]*1.43
		wipers[i].rotation.z=lerpf(-1.18,0.37,(1-cos(phase))*0.5)
		mirrors[i].rotation.y=(1 if i==0 else -1)*0.43+turn*0.07
		blinkers[i].visible=fmod(clock,0.84)<0.42 and signal_mode in [i+1,3]
	for tag in tags: tag.rotation.x=wheels[1].rotation.x
	for wheel in wheels:
		wheel.rotation.x=wrapf(wheel.rotation.x-speed*distance_scale*dt/0.55,-PI,PI)
		if wheel.position.z<0:
			wheel.rotation.y=-turn*0.39
	steering.rotation.z=-turn*preload("res://scripts/controls.gd").LOCK
	door_slide=move_toward(door_slide,1 if door_open else 0,dt*1.1)
	door.position.z=-4.49+door_slide*1.32
	door.position.x=-1.343-0.15*sin(door_slide*PI*0.5)
	brakes.visible=braking
	front.visible=lamps>0
	standard_head.visible=lamps>0 and skin!=0
	if projector and last_beam!=lamps:
		projector.set_shader_parameter("beam_level",float(lamps))
		last_beam=lamps
	beam.visible=lamps>0
	beam.spot_range=69 if lamps==2 else 38
	beam.spot_angle=29 if lamps==2 else 39
	beam.rotation.x=-0.095 if lamps==2 else -0.136
	beam.light_energy=13 if lamps==2 else 8
	bounce=move_toward(bounce,0,dt*1.7)


func make_reflection(mirror: Node3D, side: int):
	# Separate render layer prevents the rear cameras seeing their own texture.
	if DisplayServer.get_name()=="headless":
		return
	var vp := SubViewport.new()
	vp.size=Vector2i(256,72) if side==0 else Vector2i(112,176)
	vp.render_target_update_mode=SubViewport.UPDATE_DISABLED
	vp.world_3d=get_world_3d()
	add_child(vp)
	var rear := Camera3D.new()
	rear.cull_mask=1|32|64
	rear.fov=32 if side==0 else 64
	rear.far=90 if side==0 else 72
	vp.add_child(rear)
	rear.make_current()
	mirror_views.append([vp,rear,side])
	if side==0: return
	var panel := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size=Vector2(0.255,0.55)
	panel.mesh=quad
	panel.position.z=0.116
	panel.layers=2
	var mat := StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture=vp.get_texture()
	mat.uv1_scale=Vector3(-1,1,1)
	mat.uv1_offset=Vector3(1,0,0)
	panel.material_override=mat
	mirror.add_child(panel)

func prime_mirrors():
	mirror_warmup=3
	mirror_clock=0
	mirror_side=0

func reflect_road(dt: float, eco: bool, safe := false):
	if DisplayServer.get_name()=="headless": return
	if mirror_views.is_empty():
		make_reflection(self,0)
		for i in mirrors.size():
			make_reflection(mirrors[i],-1 if i==0 else 1)
	# Populate all three on consecutive frames after entry or recovery.
	# Thereafter stagger the draws, at most one rear pass per game frame.
	var interval:=1.0/(15.0 if safe else 21.0 if eco else 30.0)
	if mirror_warmup>0:
		mirror_warmup-=1
		mirror_clock=interval
	else:
		mirror_clock-=dt
		if mirror_clock>0.00001: return
		mirror_clock=maxf(0.0,mirror_clock+interval)
	mirror_side=(mirror_side+1)%mirror_views.size()
	var entry: Array=mirror_views[mirror_side]
	var vp: SubViewport=entry[0]
	var rear: Camera3D=entry[1]
	var side: int=entry[2]
	if side==0:
		rear.global_transform=global_transform*Transform3D(Basis(Vector3.UP,PI)*Basis(Vector3.RIGHT,-0.18),Vector3(0,3.19,5.54))
	else:
		rear.global_transform=global_transform*Transform3D(Basis(Vector3.UP,PI+side*0.208)*
			Basis(Vector3.RIGHT,-0.14),Vector3(side*1.88,2.78,-4.85))
	# RenderingServer consumes UPDATE_ONCE but the SubViewport property can
	# still report ONCE. Always re-arm, including after Android resumes.
	vp.render_target_update_mode=SubViewport.UPDATE_DISABLED
	vp.render_target_update_mode=SubViewport.UPDATE_ONCE
