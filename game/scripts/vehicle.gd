extends Node3D

const Batch = preload("res://scripts/mesh.gd")
const TYPES := ["Coach","Sedan","SUV","CNG","Rickshaw","Minibus","Truck","Compact"]
const LENGTHS := [10.4,4.2,4.65,2.75,2.6,6.3,6.4,3.7]
const WIDTHS := [2.52,1.8,1.95,1.43,1.32,2.31,2.34,1.7]
const CRUISE := [13.0,16.5,16.0,9.4,5.2,12.1,11.3,15.2]
const PALETTE := ["e8a531","a5343b","397ba5","0c9668","d83f76","17a6a4","f3bd32","e3e4d9"]
const INK := Color("132635")
var shell:MeshInstance3D
var west_logo: MeshInstance3D
var city_logo: MeshInstance3D
var kind: int
var s: float
var x: float
var dir: int
var lane: int
var target: int
var speed: float
var cruise: float
var length: float
var width: float
var dwell := 0.0
var restart_delay := 0.0
var last_stop := -1.0
var stuck := 0.0
var warning := 0.0
var reaction := 0.0
var brake_time := 0.0
# Individual driver and vehicle dynamics. Reset whenever the pool slot is reused.
var courtesy := 0.0
var yield_side := 0
var patience := 0.5
var acceleration := 0.0
var leader_speed := INF
var scan_in := 0.0
var bend_limit := INF
var rethink := 0.0
var enabled := false
var blink: MeshInstance3D
var tail: MeshInstance3D
var headlights: MeshInstance3D
var detail: MeshInstance3D
var tint: Color
var axles: Array[MeshInstance3D]=[]
var service := 0
var beacons := []
var radius := 0.31

func roll_wheels(travel: float):
	if travel<=0 or not visible: return
	for axle in axles:
		axle.rotation.x=wrapf(axle.rotation.x-travel/radius,-PI,PI)

func build(type: int, variant: int):
	kind=type
	if kind==2 and variant in [2,3]: service=variant-1
	length=5.4 if service==2 else 9.64 if kind==6 and variant%2==0 else LENGTHS[kind]
	width=WIDTHS[kind]
	var w := width*0.5
	var l := length*0.5
	tint=Color(PALETTE[kind])
	if variant%3 and kind!=3:
		tint=Color(PALETTE[(kind+variant)%8])
	if kind in [1,2,7]:
		# More frequent pearl, graphite and silver saloons in civilian traffic.
		tint=Color(["76838b","cfc7b8","314252","e0ded0","613436","94999c","30494f","b3b8b9"][(variant*5+kind)%8])
	if service: tint=Color("f3f5e9") if service==2 else Color("132b52")
	var rims := [Batch.new(),Batch.new()]
	var m := Batch.new()
	var d := Batch.new()
	var logo := Batch.new()
	var flash := Batch.new()
	var red := Batch.new()
	var lamps := Batch.new()
	var glass := Color("203849")
	var bus := kind in [0,5]
	var local := (kind==0 and variant in [1,2]) or (kind==5 and variant!=4)
	var deck := kind==0 and variant==1
	var panels := Batch.new()
	if local: tint=Color(["ae2226","1d775b","ffedbd","387d95"][(variant+kind-1)%4])
	if kind==6: tint=Color(["dc8215","e5a133","e3ad31","cc7521"][variant-1])
	if kind==0 and not local: tint=Color("f3e7c9") if variant==3 else Color("263848")
	if service==0 and not deck and kind in [0,1,2,5,7]:
		preload("res://scripts/traffic_panels.gd").attach(self,local,deck)
		if bus: tint=Color("14654c") if local else Color("efe0cc")
		if not bus: tint=Color("444856") if kind==2 else Color("b9b9bb") if variant%2 else Color("d6d6d0")
	if service==2:
		m.rounded(Vector3(0,0.71,0),Vector3(width,0.89,length),0.16,tint)
		m.rounded(Vector3(0,1.58,0.17),Vector3(width,1.45,length-0.34),0.16,tint)
		m.box(Vector3(0,1.55,-l+0.28),Vector3(width-0.23,0.84,0.15),glass)
		m.rounded(Vector3(0,2.31,1.04),Vector3(1.31,0.15,1.27),0.09,Color("d4dedf"))
		for j in 4:
			d.box(Vector3(0,0.48+j*0.079,-l-0.044),Vector3(0.89,0.038,0.079),INK)
		for k in [-1,1]:
			d.beam(Vector3(k*0.69,1.22,-l+0.184),Vector3(k*0.09,1.33,-l+0.184),0.027,INK)
			d.box(Vector3(k*0.825,1.41,l+0.039),Vector3(0.126,0.61,0.046),Color("ad2920"))
			d.box(Vector3(k*w,1.58,0.729),Vector3(0.086,0.81,0.075),tint)
			d.box(Vector3(k*w,1.58,-0.52),Vector3(0.086,0.81,0.075),tint)
			d.box(Vector3(k*(w+0.041),1.39,1.89),Vector3(0.065,0.096,0.33),Color("83b4c2"))
		for side in [-1,1]:
			m.box(Vector3(side*w,1.56,-1.62),Vector3(0.04,0.79,1.27),glass)
			m.box(Vector3(side*w,1.58,0.86),Vector3(0.04,0.76,2.91),Color("416475"))
			m.box(Vector3(side*w*0.46,1.54,l),Vector3(0.8,0.76,0.05),glass)
			d.box(Vector3(side*(w+0.17),1.37,-2.04),Vector3(0.25,0.3,0.19),INK)
		d.box(Vector3(0,1.32,l+0.04),Vector3(0.04,1.76,0.04),INK)
	elif bus:
		if local:
			var row := 0.5
			for side in [-1,1]:
				if not deck: panels.trim(Vector3(side*(w+0.066),1.105,0),length-0.42,0.83,Rect2(0,row+0.002,1,0.496),side*PI/2)
				for y in [1.8,1.94,2.35]:
					d.box(Vector3(side*(w+0.066),y,0),Vector3(0.024,0.032,length-0.52),METAL)
				m.box(Vector3(side*w,2.67 if kind==5 else 2.96,0),Vector3(0.05,0.17,length-0.44),tint)
				if deck: m.box(Vector3(0,3.11,side*(l+0.026)),Vector3(width-.24,.19,.05),tint)
			if deck:
				m.rounded(Vector3(0,3.64,0),Vector3(width,1.46,length),0.17,tint)
				m.rounded(Vector3(0,4.395,0),Vector3(width,0.12,length),0.14,tint)
				# Both decks and both faces share the same body paint.
				m.rounded(Vector3(0,2.21,0),Vector3(width,1.41,length),.14,tint)
				m.box(Vector3(0,2.18,l),Vector3(width-.29,.94,.06),glass)
				m.box(Vector3(0,2.18,l+.044),Vector3(.038,.945,.018),INK)
				m.box(Vector3(0,1.1,l+.024),Vector3(1.39,.49,.052),INK)
				for j in 7:
					d.box(Vector3(0,.9+j*.068,l+.062),Vector3(1.36,.027,.031),Color("515559"))
				for end in [-1,1]:
					var label=Label3D.new()
					label.font=preload("res://art/bangla.ttf")
					label.text="বিআরটিসি"
					label.pixel_size=.0045
					label.font_size=58
					label.outline_size=3
					label.position=Vector3(0,2.978,end*(l+.081))
					label.rotation.y=PI if end<0 else 0.
					label.visibility_range_end=80
					add_child(label)
				for side in [-1,1]:
					m.box(Vector3(0,3.72,side*l),Vector3(width-0.29,0.91,0.045),glass)
					for j in 9:
						m.box(Vector3(side*w,3.74,(j-4)*1.11),Vector3(0.05,0.86,1.015),glass)
					for y in [3.42,3.95]:
						d.box(Vector3(side*(w+0.042),y,0),Vector3(0.026,0.04,length-0.5),METAL)
					d.box(Vector3(0,3.72,side*(l+0.04)),Vector3(0.062,0.91,0.05),INK)
					m.box(Vector3(side*w,3.16,0),Vector3(0.05,0.095,length-0.2),tint)
			if not deck: panels.finish(self,"local",109).layers=16
		var panes:=Batch.new()
		for side in [-1,1]:
			for j in (8 if kind==0 else 5):
				panes.trim(Vector3(side*(w+0.118),2.169,l-0.7-j*1.24),1.11,0.919,Rect2(0,0,1,1),side*PI/2)
		var windows:=panes.finish(self,"glazing",65)
		windows.layers=16
		var accent := Color(["eabc46","f58040","50c6aa","f8e6ba"][variant%4])
		var h := 3.32 if kind==0 else 2.76
		m.rounded(Vector3(0,0.98,0),Vector3(width,1.36,length),0.165,tint)
		m.rounded(Vector3(0,2.02,0),Vector3(width*0.99,h-1.58,length*0.99),0.172,tint if deck else INK)
		m.rounded(Vector3(0,h-0.24,0),Vector3(width,0.43,length),0.21,tint if local else Color("fbf7df"),0.046)
		if not deck: m.box(Vector3(0,h-0.05,0.51),Vector3(1.65,0.31,2.68),METAL)
		m.box(Vector3(0,h-0.97,-l),Vector3(width*0.92,1.09,0.063),glass)
		d.box(Vector3(0,h-0.99,-l-0.045),Vector3(0.052,1.06,0.025),INK)
		for side in [-1,1]:
			var joint := Vector3(side*0.34,h-1.47,-l-0.075)
			d.beam(joint,joint+Vector3(0.29,0.52,0),0.032,INK)
			d.beam(joint+Vector3(0.28,0.32,0),joint+Vector3(0.28,0.79,0),0.032,INK)
			for j in (0 if local else 9):
				var z0 := length*(j/9.0-0.48)
				var z1 := z0+length/9.0
				var p0 := Vector3(side*(w+0.038),0.76+0.39*sin(j*0.64+variant),z0)
				var p1 := Vector3(p0.x,0.76+0.39*sin((j+1)*0.64+variant),z1)
				d.face(p0,p1,p1+Vector3.UP*0.145,p0+Vector3.UP*0.145,accent)
			var shoulder := Vector3(side*(w+0.045),1.38,l*0.72)
			if not local: d.beam(shoulder,shoulder+Vector3(0,-0.55,-length*0.59),0.105,Color("eee4ce"))
			for k in 4:
				d.box(Vector3(side*(w+0.046),0.57,(k-1.5)*length*0.29),Vector3(0.018,0.064,0.16),Color("f4a22b"))
		if not deck: logo.board(Vector3(0,h-0.49,-l-0.043),width*0.82,0.437,3,PI)
		for j in 4:
			d.box(Vector3(0,0.71+0.064*j,l+0.04),Vector3(width*0.44,0.038,0.026),INK)
		for side in [-1,1]:
			d.beam(Vector3(side*(w-0.1),h-0.41,-l),Vector3(side*(w+0.31),h-0.61,-l-0.36),0.076,INK)
			d.rounded(Vector3(side*(w+0.31),h-0.81,-l-0.36),Vector3(0.224,0.452,0.141),0.066,INK,0.022)
			d.box(Vector3(side*(w+0.31),h-0.81,-l-0.283),Vector3(0.183,0.386,0.018),METAL)
			d.box(Vector3(side*(w-0.19),1.24,l+0.051),Vector3(0.134,0.68,0.035),Color("ae1827"))
			d.box(Vector3(side*(w+0.013),0.48,0),Vector3(0.028,0.074,length-0.18),INK)
			for j in 4:
				d.box(Vector3(side*(w+0.028),0.87,j*0.83-1.24),Vector3(0.027,0.79,0.017),INK)
			m.box(Vector3(side*(w+0.009),1.31,0),Vector3(0.035,0.18,length),tint if deck else Color("ffdd58"))
			for j in (8 if kind==0 else 5):
				d.box(Vector3(side*w,2.15,l-0.7-j*1.24),Vector3(0.075,0.95,1.09),glass)
				d.box(Vector3(side*(w+0.042),2.4,l-0.7-j*1.24),Vector3(0.015,0.076,1.08),Color("577280"))
				if j%2==variant%2:
					d.box(Vector3(side*(w+0.046),2.06,l-0.27-j*1.24),Vector3(0.025,0.79,0.13),accent.darkened(0.41))
			if not local:
				m.box(Vector3(side*w,0.587,0),Vector3(0.028,0.18,length-0.28),INK)
				m.box(Vector3(side*w,1.14,0),Vector3(0.034,0.075,length-0.18),accent)
			if not local: logo.board(Vector3(side*(w+0.054),1.07,0),3.1,0.74,variant%3,side*PI/2)
		for j in 5:
			d.box(Vector3(0,0.61+j*0.083,-l-0.052),Vector3(1.05-j*0.046,0.054,0.05),INK)
		d.box(Vector3(0,1.25,-l-0.059),Vector3(width*0.86,0.048,0.034),METAL)
		if deck:
			for side in [-1,1]:
				logo.board(Vector3(side*(w+.063),2.96,0),1.36,.24,3,side*PI/2)
		else: logo.board(Vector3(0,2.17,l+0.01),2.06,0.53,3)
		logo.board(Vector3(0,1.02,l+0.02),1.34,0.39,15)
	elif kind==6:
		m.rounded(Vector3(0,1.27,-l+1.02),Vector3(width,1.86,2),0.116,tint)
		m.box(Vector3(0,1.83,-l+0.98),Vector3(width+0.01,0.61,2.02),glass)
		var covered:=variant%2==0
		var cargo:=Color("204c94") if variant==2 else Color("236785") if covered else Color("50792b") if variant==3 else Color("16836a")
		var stripe:=Color("e9781c") if covered else Color("eab128")
		var roof:=3.51 if covered else 2.16
		if not covered:
			preload("res://scripts/frontage.gd").attach(self,false,l)
			# Bonnet cab, raised painted headboard and freight bed rails.
			var pine:=Color("086448")
			var gold:=Color("efa920")
			var vermilion:=Color("b62b21")
			var nose:=-l-0.137
			m.rounded(Vector3(0,1.13,nose+0.084),Vector3(1.49,0.671,0.54),0.137,gold,0.09)
			m.rounded(Vector3(0,1.057,nose-0.196),Vector3(1.17,0.649,0.057),0.024,INK)
			for j in 9:
				d.box(Vector3(0,0.789+j*0.067,nose-0.229),Vector3(1.048,0.014,0.02),Color("836442"))
			var top:=Vector3(0,1.234,nose-0.251)
			for side in [-1,1]:
				d.beam(top,Vector3(side*0.205,0.886,nose-0.251),0.038,vermilion)
				m.rounded(Vector3(side*0.944,0.912,nose+0.032),Vector3(0.49,0.57,0.47),0.086,gold,0.081)
				m.box(Vector3(side*0.944,0.862,nose-0.219),Vector3(0.375,0.25,0.041),INK)
				m.box(Vector3(side*0.944,0.862,nose-0.247),Vector3(0.285,0.165,0.02),Color("f1eacd"))
				d.beam(Vector3(side*1.13,2.08,-l+0.49),Vector3(side*1.226,2.011,-l-0.04),0.042,INK)
				for k in 3:
					m.box(Vector3(side*(w+0.03),1.03+k*0.509,1.064),Vector3(0.045,0.058,length-2.04),[vermilion,gold,vermilion][k])
				for k in 9:
					var pt:=Vector3(side*(w+0.063),1.786,2.364-l+k*(length-2.245)/9)
					d.box(pt,Vector3(0.039,0.219,0.226),vermilion)
					d.oval(pt+Vector3(side*0.026,0,0),Vector3(0.024,0.085,0.086),gold,6)
			d.box(Vector3(0,0.889,nose-0.251),Vector3(0.438,0.035,0.035),vermilion)
			m.box(Vector3(0,0.537,nose-0.25),Vector3(width+0.07,0.201,0.167),pine)
			m.box(Vector3(0,0.536,nose-0.344),Vector3(0.43,0.142,0.028),Color("d9dfca"))
			m.box(Vector3(0,2.345,nose+0.11),Vector3(width,0.369,0.198),pine)
		m.box(Vector3(0,0.69,0),Vector3(1.81,0.31,length-0.11),INK)
		m.box(Vector3(0,(roof+0.88)*0.5,1.07),Vector3(width,roof-0.88,length-2.1),cargo)
		if covered:
			for j in 12:
				var z:=1.08+(j-5.5)*0.593
				for side in [-1,1]:
					m.box(Vector3(side*w,2.52,z),Vector3(0.042,1.75,0.055),cargo.lightened(0.077))
			for side in [-1,1]:
				m.box(Vector3(side*(w+0.009),1.15,-l+1.09),Vector3(0.04,0.44,1.49),tint.darkened(0.14))
				m.box(Vector3(side*(w+0.023),1.82,-l+1.02),Vector3(0.04,0.63,1.37),INK)
				m.box(Vector3(side*w*0.58,2.36,l+0.034),Vector3(0.053,2.0,0.034),METAL)
				m.box(Vector3(side*(w+0.07),1.94,-l+0.11),Vector3(0.13,0.32,0.13),INK)
		m.box(Vector3(0,roof,1.07),Vector3(width+0.045,0.09,length-2.06),cargo.lightened(0.18))
		for side in [-1,1]:
			m.box(Vector3(side*w,1.35,1.07),Vector3(0.026,0.52,length-2.04),stripe)
			m.box(Vector3(side*w,0.93,1.07),Vector3(0.048,0.145,length-2.04),Color("2b3337"))
			for j in (24 if covered else 10):
				var z:float=2.14-l+(length-2.23)*j/(23 if covered else 9)
				d.box(Vector3(side*(w+0.014),0.5*(roof+1),z),Vector3(0.044,roof-1,0.048),cargo.darkened(0.08) if covered else cargo.lightened(0.21))
			if covered:
				m.oval(Vector3(side*(w-0.14),0.45,l*0.62-1.01),Vector3(0.203,0.451,0.46),INK,8)
				d.oval(Vector3(side*(w+0.055),0.45,l*0.62-1.01),Vector3(0.036,0.24,0.24),METAL,8)
		m.box(Vector3(0,1.38,l+0.046),Vector3(width,0.47,0.06),stripe)
		for j in 3:
			m.box(Vector3(0,0.83+j*0.17,-l-0.015),Vector3(1.45,0.069,0.071),INK)
		m.box(Vector3(0,1.82,-l-0.046),Vector3(2.07,0.62,0.044),INK)
		m.box(Vector3(0,1.82,-l-0.076),Vector3(0.041,0.62,0.036),METAL)
		m.box(Vector3(0,0.47,-l-0.075),Vector3(2.29,0.161,0.055),Color("505457"))
		m.box(Vector3(0,0.48,-l-0.11),Vector3(0.45,0.135,0.034),Color("278357"))
		m.box(Vector3(0,0.66,l+0.081),Vector3(2.28,0.124,0.103),INK)
		for side in [-1,1]:
			m.box(Vector3(side*0.936,0.8,-l-0.066),Vector3(0.31,0.18,0.08),Color("dfdfca"))
			m.box(Vector3(side*1.075,1.08,-l-0.062),Vector3(0.104,0.184,0.057),Color("fb8b23"))
			m.box(Vector3(side*1.21,1.93,-l-0.031),Vector3(0.127,0.378,0.13),INK)
			m.box(Vector3(side*0.91,0.91,l+0.065),Vector3(0.36,0.142,0.044),Color("b02316"))
			m.box(Vector3(side*(w-0.022),1.47,-l-0.03),Vector3(0.12,1.314,0.089),tint)
			for z in [-l*0.62,l*0.62]:
				for j in 16:
					var a:=Vector3(0,sin(j*TAU/16),cos(j*TAU/16))
					var b:=Vector3(0,sin((j+1)*TAU/16),cos((j+1)*TAU/16))
					var hub:=Vector3(side*(w+0.092),0.45,z)
					d.face(hub+a*0.45,hub+b*0.45,hub+b*0.255,hub+a*0.255,Color("181921"))
					d.face(hub+a*0.255,hub+b*0.255,hub,hub,METAL)
					if j%2==0: d.box(hub+a*0.166,Vector3(0.03,0.052,0.052),INK)
	elif kind in [3,4]:
		var pedal := kind==4
		m.rounded(Vector3(0,0.71,0.37),Vector3(width,0.67,length-0.74),0.172,tint)
		m.box(Vector3(0,1.29,l-0.23),Vector3(width,0.91,0.34),tint)
		m.rounded(Vector3(0,1.9,0.43 if pedal else 0.08),Vector3(width,0.31,1.36 if pedal else 2.48),0.205,Color("dc3937") if pedal else INK,0.165)
		m.box(Vector3(0,1.46,l-0.038),Vector3(width*0.81,0.419,0.083),glass)
		for k in 3:
			d.box(Vector3(0,0.74+0.064*k,l+0.014),Vector3(width*0.43,0.035,0.026),INK)
		for side in [-1,1]:
			m.beam(Vector3(side*w,0.79,0),Vector3(side*w,1.89,-0.06),0.056,Color.GOLD)
			d.box(Vector3(side*w,1.13,0.68),Vector3(0.075,0.16,1.13),Color.GOLD)
		if pedal:
			m.beam(Vector3(0,0.3,-1),Vector3(0,0.89,-0.4),0.1,INK)
			m.rounded(Vector3(0,1.14,-0.53),Vector3(0.41,0.67,0.32),0.119,Color("1b99ba"))
			m.oval(Vector3(0,1.624,-0.59),Vector3(0.139,0.177,0.149),Color("934c29"))
			d.oval(Vector3(0,1.737,-0.585),Vector3(0.142,0.084,0.152),INK)
		else:
			m.box(Vector3(0,1.28,-0.86),Vector3(width*0.86,1.08,0.27),glass)
			m.rounded(Vector3(0,0.79,-0.97),Vector3(width*0.86,0.51,0.61),0.195,tint)
		d.box(Vector3(0,1.12,l-0.023),Vector3(1.03,0.12,0.12),Color.GOLD)
	else:
		var suv := kind==2 and service!=1
		var roof := 1.66 if suv else 1.47
		var dz := 0.294 if kind==1 else 0.405
		m.rounded(Vector3(0,0.635,0),Vector3(width,0.683,length),0.23,tint,0.042)
		m.rounded(Vector3(0,0.369,0),Vector3(width,0.172,length+0.032),0.216,INK)
		# Inclined windscreen, back glass, B pillars and the roof rails.
		# Crown the bonnet, with a recessed intake and swept lamp brows.
		m.rounded(Vector3(0,0.941,-l*0.692),Vector3(width*0.88,0.115,l*0.52),0.13,tint,0.054)
		m.rounded(Vector3(0,0.56,-l-0.018),Vector3(width*0.59,0.235,0.064),0.021,INK)
		for flank in [-1,1]:
			d.beam(Vector3(flank*0.27,0.887,-l-0.018),Vector3(flank*w*0.84,0.914,-l*0.94),0.032,METAL)
			d.beam(Vector3(flank*0.24,0.806,l+0.064),Vector3(flank*w*0.91,0.885,l+0.011),0.045,Color("be2522"))
		var upper := Vector3(0,roof,0.18)
		var top_front := upper+Vector3.FORWARD*l*0.32
		var top_back := upper+Vector3.BACK*l*dz
		for side in [-1,1]:
			var a := Vector3(side*w*0.938,0.966,-l*0.584)
			var b := Vector3(side*w*0.938,0.966,l*0.714)
			var c: Vector3=top_back+Vector3.RIGHT*side*w*0.787
			var e: Vector3=top_front+Vector3.RIGHT*side*w*0.787
			m.face(a,b,c,e,glass)
			var offset := Vector3(side*0.009,0,0)
			d.face(e+offset,c+offset,c.lerp(b,0.32)+offset,e.lerp(a,0.32)+offset,Color("506e80"))
			var seam := Vector3(side*w,0.61,(a.z+b.z)*0.5)
			d.box(seam,Vector3(0.016,0.57,0.022),INK)
			d.box(Vector3(side*w,0.421,0),Vector3(0.026,0.039,l*1.19),METAL)
			d.box(Vector3(side*0.19,0.82,l+0.047),Vector3(0.39,0.049,0.034),Color("9e2130"))
			d.beam(Vector3(side*0.32,0.731,-l-0.063),Vector3(side*(w-0.12),0.845,-l-0.063),0.046,Color("f4f6e8"))
			if suv:
				d.beam(e+Vector3(0,0.081,0),c+Vector3(0,0.081,0),0.061,INK)
			m.beam(a,e,0.066,tint)
			m.beam(b,c,0.147,tint)
			m.beam(a,b,0.038,METAL)
			d.beam(a.lerp(b,0.52),e.lerp(c,0.52),0.078,INK)
			d.rounded(a+Vector3(0.143*side,0.129,0.221),Vector3(0.219,0.123,0.161),0.056,tint,0.022)
			for z in [-0.039,0.713]:
				d.box(Vector3(side*w*0.977,0.831,z),Vector3(0.047,0.039,0.186),METAL)
			if side<0:
				var flip := Vector3(-1,1,1)
				m.face(a,a*flip,e*flip,e,Color("3f6378"))
				m.face(b,b*flip,c*flip,c,glass)
		m.rounded(top_front.lerp(top_back,0.5),Vector3(width*0.803,0.096,top_back.z-top_front.z+0.09),0.114,tint,0.013)
		for k in 3:
			d.box(Vector3(0,0.59+k*0.05,-l-0.012),Vector3(0.638,0.025,0.068),METAL)
		d.box(Vector3(0,0.484,-l-0.046),Vector3(0.462,0.151,0.026),Color("e4e3da"))
	for side in [-1,1]:
		var p := Vector3(side*(w-0.24),0.8,l+0.03)
		if kind not in [3,4] and (kind==6 or service!=0):
			m.box(Vector3(p.x,0.793,-l-0.025),Vector3(0.398,0.171,0.08),Color("bbd6db"))
		if kind in [3,4,6] or service!=0: m.box(p,Vector3(0.37,0.21,0.08),Color("9f202b"))
		if deck:
			var stack:=Vector3(side*(w-.19),.985,l+.097)
			m.box(stack,Vector3(.186,.473,.045),INK)
			for n in 2:
				red.box(stack+Vector3(0,.115*n-.075,.033),Vector3(.134,.064,.016),Color("ff3829"))
			m.box(Vector3(p.x,p.y,-l-.031),Vector3(.425,.197,.052),INK)
		else: red.box(p+Vector3.BACK*0.06,Vector3(0.34,0.17,0.05),Color("ff4531"))
		if deck:
			for lens in [-1,1]:
				lamps.oval(Vector3(p.x+lens*.091,p.y,-l-.066),Vector3(.071,.062,.016),Color("fff2db"),10)
		elif kind not in [3,4]:
			lamps.box(Vector3(side*0.944,0.806,-l-0.417) if kind==6 and variant%2 else Vector3(p.x,p.y,-l-0.04),Vector3(0.366,0.133,0.08),Color("fffbd1"))
		elif side==1:
			lamps.box(Vector3(0,0.82,-1.416) if kind==3 else Vector3(0,1.128,-0.98),Vector3(0.119,0.08,0.031),Color("fffbd1"))
		for z in [l*0.62,-l*0.62]:
			if z<0 and kind in [3,4] and side==1:
				continue
			var x: float = 0.0 if z<0 and kind in [3,4] else side*(w-0.09)
			var r := 0.45 if bus or kind==6 else 0.31
			radius=r
			var centre := Vector3(x,r,z)
			var axle := Vector3.RIGHT*(0.032 if kind==4 else 0.108 if kind==3 else 0.155)
			if x!=0 and kind!=4:
				var disc: Vector3=Vector3.RIGHT*x+axle*side+Vector3.RIGHT*side*0.02
				for j in 5:
					var spoke := Vector3(0,sin(j*TAU/5),cos(j*TAU/5))*r
					rims[0 if z<0 else 1].beam(disc+spoke*0.22,disc+spoke*0.49,0.058,INK)
			var segments:=18 if kind in [0,1,2,5,7] else 10
			for j in segments:
				var a := Vector3(0,sin(j*TAU/segments),cos(j*TAU/segments))*r
				var b := Vector3(0,sin((j+1)*TAU/segments),cos((j+1)*TAU/segments))*r
				m.face(centre+a-axle,centre+b-axle,centre+b+axle,centre+a+axle,INK)
				if kind==4:
					for k in [-1,1]:
						var edge:Vector3=centre+axle*k
						m.face(edge+a,edge+b,edge+b*0.865,edge+a*0.865,INK)
					var spoke:=Vector3.RIGHT*x
					rims[0 if z<0 else 1].face(spoke,spoke+a*0.94,spoke+a*0.88+b*0.06,spoke,METAL)
					continue
				for k in [-1,1]:
					var hub: Vector3=centre+axle*k
					m.face(hub+a,hub+b,hub,hub,INK)
					if k==side or x==0:
						hub.x+=k*0.009
						d.face(hub+a*0.59,hub+b*0.59,hub,hub,METAL)
	for index in 2:
		if rims[index].verts.is_empty(): continue
		var hub: MeshInstance3D=rims[index].finish(self,"solid",48)
		hub.position=Vector3(0,radius,l*0.62*(index*2-1))
		hub.layers=16
		axles.append(hub)
	if bus or kind==6:
		for side in [-1,1]:
			d.box(Vector3(side*(w-0.2),0.34,l*0.62+0.51),Vector3(0.37,0.44,0.065),INK)
			for j in 3:
				d.box(Vector3(side*(w-0.19),0.94+j*0.13,l+0.078),Vector3(0.116,0.065,0.023),Color("f57838") if j==2 else Color("df3530"))
		if kind==6 and variant%2==0:
			for side in [-1,1]:
				d.box(Vector3(side*w*0.5,2.52,l+0.045),Vector3(w-0.085,1.64,0.064),Color("274f87"))
				d.box(Vector3(side*w*0.27,1.97,l+0.09),Vector3(0.051,2.33,0.04),METAL)
				d.box(Vector3(side*w*0.27,1.48,l+0.12),Vector3(0.32,0.07,0.068),INK)
	elif kind in [1,2,7]:
		d.box(Vector3(0,0.59,l+0.046),Vector3(width*0.87,0.083,0.058),METAL)
		d.box(Vector3(0,0.978,l*0.82),Vector3(width*0.83,0.049,0.071),tint)
		for side in [-1,1]:
			d.box(Vector3(side*w*0.73,0.41,l+0.057),Vector3(0.173,0.072,0.075),INK)
			d.box(Vector3(side*w*0.67,0.52,-l-0.051),Vector3(0.205,0.078,0.033),Color("b4cdd3"))
	if service:
		var h := 2.35 if service==2 else 1.60
		var col := Color("d03832") if service==2 else Color("f3f0df")
		var plate := Batch.new()
		m.box(Vector3(0,h,-0.38),Vector3(1.48,0.11,0.34),INK)
		for side in [-1,1]:
			var lamp := Batch.new()
			lamp.box(Vector3(side*0.36,h+0.116,-0.38),Vector3(0.67,0.156,0.33),Color("ff362d") if side<0 else Color("257cff"))
			beacons.append(lamp.finish(self,"light",210))
			m.box(Vector3(side*(w+0.03),0.77,0),Vector3(0.022,0.21,length-0.31),col)
			plate.board(Vector3(side*(w+0.06),0.84 if service==2 else 0.71,0.28 if service==2 else -0.39),2.13 if service==2 else 1.07,0.47 if service==2 else 0.29,8+service,side*PI/2)
		plate.board(Vector3(0,1.58 if service==2 else 0.84,l+0.091),1.41,0.345,8+service)
		if service==2: plate.board(Vector3(0,1.012,-l-0.09),1.24,0.29,8+service,PI)
		plate.finish(self,"station",118)
	if deck:
		flash.box(Vector3(0,1.16,l+.13),Vector3(.116,.065,.02),Color.ORANGE)
	else: flash.box(Vector3(0,1.04,l+0.074),Vector3(0.21,0.14,0.07),Color.ORANGE)
	flash.box(Vector3(0,1.04,-l-0.074),Vector3(0.21,0.14,0.07),Color.ORANGE)
	d.box(Vector3(0,0.64,l+0.065),Vector3(0.41,0.16,0.055),Color("f5f3db"))
	preload("res://scripts/coachwork.gd").fittings(self,m,d,variant,local)
	var shade := Batch.new()
	shade.patch(Vector3.UP*0.035,Vector2(width*1.49,length*1.26),0.97)
	shade.patch(Vector3.UP*0.042,Vector2(width*1.02,length*1.03),0.65)
	shade.finish(self,"shadow",82).layers=16
	shell=m.finish(self,"paint",342)
	shell.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	detail=d.finish(self,"enamel",71)
	detail.layers=16
	if bus:
		city_logo=logo.finish(self,"sign",125)
		west_logo=MeshInstance3D.new()
		west_logo.mesh=city_logo.mesh
		west_logo.material_override=Batch.material("west")
		west_logo.visibility_range_end=125
		add_child(west_logo)
		west_logo.visible=false
	tail=red.finish(self,"light",145)
	blink=flash.finish(self,"light",126)
	blink.hide()
	headlights=lamps.finish(self,"light",339)
	if service==0 and not deck and kind in [0,1,2,5,7]:
		headlights.position=Vector3(0,(0.39 if kind==0 else 0.21) if bus else -0.043,-0.11)
		tail.position=Vector3(0,0.105 if bus else -0.022,0.059)
		blink.position.z=-0.074
	visible=false

const METAL := Color("b4bcc7")
