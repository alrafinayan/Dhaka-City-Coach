extends Node3D

const Batch=preload("res://scripts/mesh.gd")
const FABRICS := ["14605c","c75838","223857","ce9228","6e3569","4c796a","fff2db","278eb0"]
const TONES := ["b6744b","aa6744","ce8860","905335","c8875a"]
const NAVY := Color("123144")
const SKIN := Color("b57450")
var arms := []
var riders: Array[MultiMeshInstance3D]=[]
var seated := -1

static func face_of(m,p: Vector3,i: int):
	var tone := Color(TONES[i%5])
	var hair := Color("19171d") if i%4!=3 else Color(FABRICS[i%8])
	m.oval(p,Vector3(0.105,0.139,0.116),tone)
	m.oval(p+Vector3(0,0.081,0.024),Vector3(0.119,0.089,0.135),hair)
	m.box(p+Vector3(0,0.002,-0.113),Vector3(0.028,0.043,0.023),tone.darkened(0.1))
	for side in [-1,1]:
		m.box(p+Vector3(side*0.046,0.021,-0.102),Vector3(0.026,0.012,0.015),Color("251915"))
		m.box(p+Vector3(side*0.102,0,0),Vector3(0.024,0.051,0.034),tone)
	m.box(p+Vector3(0,-0.05,-0.107),Vector3(0.055,0.011,0.012),Color("773d36"))
	if i%4==3:
		m.oval(p+Vector3(0,-0.091,0.092),Vector3(0.144,0.215,0.115),hair)

func seat(i: int) -> Vector3:
	if i>=40: return Vector3(-0.55+(i-40)*0.55,1.94,3.97)
	return Vector3([-0.989,0.99,-0.535,0.535][i%4],1.94,-2.83+floori(i/4)*0.673)

var local_bus:=Node3D.new()
var tour_bus:=Node3D.new()

func set_service(intercity:bool):
	local_bus.visible=not intercity
	tour_bus.visible=intercity
	if intercity and not tour_bus.get_child_count(): build_tour()
	if not intercity and not local_bus.get_child_count(): build_local()

func build_local():
	var salon := Batch.new()
	var fabric:=Batch.new()
	salon.box(Vector3(0,1.813,0.14),Vector3(2.44,0.031,8.08),Color("3b4545"))
	for i in 42:
		var p := seat(i)
		salon.box(p+Vector3(0,0.31,0.224),Vector3(0.436,0.707,0.11),NAVY)
		salon.box(p+Vector3(0,0.602,0.21),Vector3(0.399,0.156,0.145),Color("dbddca"))
		salon.box(p,Vector3(0.451,0.15,0.475),Color("731c23"))
		var uv:=Rect2(0,0,1,1)
		fabric.trim(p+Vector3(0,0.282,0.161),0.415,0.47,uv,PI)
		fabric.trim(p+Vector3(0,0.282,0.284),0.415,0.47,uv)
		var w:=Vector3.RIGHT*0.215
		var d:=Vector3.BACK*0.211
		var c:=p+Vector3.UP*0.081
		fabric.face(c-w+d,c+w+d,c+w-d,c-w-d,Color.WHITE,uv)
	fabric.finish(local_bus,"fabric",40).layers=16
	for side in [-1,1]:
		var pole:=Vector3(0.302*side,1.812,-3.18)
		salon.beam(pole,pole+Vector3.UP*1.24,0.04,Color("fbb727"))
		var rail:=pole+Vector3.UP*1.187
		salon.beam(rail,rail+Vector3.BACK*7.51,0.035,Color("edb03d"))
		for n in 8:
			var handle:=rail+Vector3.BACK*(0.63+n*0.883)
			for k in [-1,1]:
				salon.beam(handle,handle+Vector3(k*0.065,-0.16,0),0.017,Color("64616c"))
			salon.box(handle-Vector3.UP*0.16,Vector3(0.148,0.031,0.028),Color("ffd066"))
	for side in [-1,1]:
		salon.box(Vector3(side*0.991,2.96,0.39),Vector3(0.55,0.105,7.62),NAVY)
		salon.box(Vector3(side*0.698,2.922,0.38),Vector3(0.037,0.055,7.69),Color("ffe1a9"))
		for i in 7:
			salon.box(Vector3(side*1.238,2.38,4.02-i*1.19),Vector3(0.072,1.17,0.135),Color("17596b"))
	for side in [-1,1]:
		salon.box(Vector3(side*.754,1.85,.52),Vector3(.72,.06,7.27),Color("313436"))
		salon.box(Vector3(side*1.201,2.03,.52),Vector3(.04,.43,7.81),Color("535f63"))
		salon.box(Vector3(side*1.175,2.253,.52),Vector3(.038,.029,7.81),Color("919da3"))
		for i in 6:
			salon.box(Vector3(side*.445,3.075,-2.83+i*1.23),Vector3(.073,.02,.94),Color("fff6cf"))
			salon.box(Vector3(0,3.079,-3+i*1.23),Vector3(1.54,.031,.031),Color("565756"))
	salon.finish(local_bus).layers=16

func upholstery():
	# One shared seat shell with a separate moulded headrest and aisle arm.
	var m=Batch.new()
	var leather=Color("782b2c")
	var piping=Color("cd9264")
	m.rounded(Vector3(0,0,0),Vector3(.445,.15,.473),.066,leather)
	m.rounded(Vector3(0,.346,.222),Vector3(.44,.708,.125),.058,leather,.05)
	m.rounded(Vector3(0,.612,.174),Vector3(.355,.196,.151),.072,Color("44272a"),.07)
	m.rounded(Vector3(0,.647,.154),Vector3(.302,.137,.124),.056,Color("dec9ad"))
	for k in [-1,1]:
		m.oval(Vector3(k*.182,.336,.155),Vector3(.041,.31,.07),leather)
		m.beam(Vector3(k*.15,.088,.127),Vector3(k*.15,.54,.127),.006,piping)
	m.rounded(Vector3(.214,.208,-.023),Vector3(.043,.056,.396),.02,Color("28242a"))
	m.box(Vector3(.214,.13,.087),Vector3(.026,.122,.05),Color("6c6660"))
	var seats=MultiMesh.new()
	seats.transform_format=MultiMesh.TRANSFORM_3D
	seats.mesh=m.bake()
	seats.instance_count=42
	for i in 42:
		var p=seat(i)
		seats.set_instance_transform(i,Transform3D(Basis.IDENTITY,p))
	var group=MultiMeshInstance3D.new()
	group.multimesh=seats
	group.layers=16
	group.visibility_range_end=48
	group.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	group.material_override=Batch.material("solid")
	tour_bus.add_child(group)

func build_tour():
	var salon := Batch.new()
	var fabric:=Batch.new()
	var lamps:=Batch.new()
	upholstery()
	salon.box(Vector3(0,1.813,.14),Vector3(2.44,.031,8.08),Color("34272a"))
	salon.box(Vector3(0,1.837,.31),Vector3(.568,.015,7.96),Color("67212b"))
	salon.box(Vector3(0,3.074,.4),Vector3(2.49,.058,8.2),Color("ccbda8"))
	salon.box(Vector3(0,3.025,.4),Vector3(.52,.052,8.2),Color("432627"))
	for i in 42:
		var p:=seat(i)
		fabric.trim(p+Vector3(0,.308,.153),.308,.434,Rect2(0,0,1,1),PI)
		fabric.trim(p+Vector3(0,.315,.291),.369,.494,Rect2(0,0,1,1))
		var w:=Vector3.RIGHT*.177
		var d:=Vector3.BACK*.181
		var c:=p+Vector3.UP*.081
		fabric.face(c-w+d,c+w+d,c+w-d,c-w-d,Color.WHITE)
	fabric.finish(tour_bus,"fabric",40).layers=16
	for side in [-1,1]:
		salon.box(Vector3(side*.286,1.843,.28),Vector3(.018,.014,8),Color("c09869"))
		salon.box(Vector3(side*.923,2.961,.49),Vector3(.651,.154,7.89),Color("633536"))
		salon.box(Vector3(side*.598,2.994,.49),Vector3(.044,.087,7.89),Color("c4986f"))
		salon.box(Vector3(side*.902,2.883,.49),Vector3(.568,.024,7.89),Color("c6b5a2"))
		lamps.box(Vector3(side*.273,3.013,.43),Vector3(.026,.016,7.93),Color("ffe3b6"))
		lamps.box(Vector3(side*.604,2.911,.49),Vector3(.025,.017,7.89),Color("ffb77a"))
		for n in 10:
			var z=-2.83+.673*n
			salon.box(Vector3(side*.804,2.864,z),Vector3(.288,.023,.174),Color("665954"))
			for j in [-1,1]:
				salon.oval(Vector3(side*.804+.069*j,2.85,z),Vector3(.045,.012,.045),Color("221f25"))
			lamps.box(Vector3(.12*side,2.994,z),Vector3(.044,.015,.43),Color("ffdab1"))
		for i in 7:
			var z=4.02-i*1.19
			salon.box(Vector3(side*1.238,2.38,z),Vector3(.072,1.17,.135),Color("41272c"))
			for j in 8:
				var q=Vector3(side*(1.174+.014*(j%2)),2.234,z+(j-3.5)*.019)
				var col=Color("902331") if j%2 else Color("541a28")
				salon.beam(q,q+Vector3(side*.02,.65,(j-3.5)*.089),.055,col)
				salon.beam(q,q+Vector3(0,-.27,(j-3.5)*.021),.042,col)
			salon.box(Vector3(side*1.152,2.234,z),Vector3(.041,.055,.188),Color("cf9554"))
	lamps.finish(tour_bus,"light",38).layers=16
	salon.finish(tour_bus).layers=16

func _ready():
	add_child(local_bus)
	add_child(tour_bus)
	set_service(false)
	var driver := Batch.new()
	driver.box(Vector3(0.53,2.036,-3.362),Vector3(0.54,0.811,0.128),NAVY)
	driver.oval(Vector3(0.53,2.02,-3.577),Vector3(0.257,0.322,0.181),NAVY)
	driver.box(Vector3(0.53,2.286,-3.6),Vector3(0.145,0.208,0.14),SKIN)
	face_of(driver,Vector3(0.53,2.427,-3.63),0)
	driver.beam(Vector3(0.74,2.21,-3.706),Vector3(0.311,1.858,-3.73),0.046,Color("262c33"))
	driver.finish(self).layers=4
	for side in [-1,1]:
		var hand := Batch.new()
		hand.oval(Vector3.ZERO,Vector3(0.055,0.076,0.056),SKIN)
		for i in 4:
			var y := 0.046-i*0.029
			hand.oval(Vector3(-side*0.03,y,-0.031),Vector3(0.052,0.016,0.023),SKIN.lightened(0.045))
		hand.oval(Vector3(-side*0.049,0.026,0.026),Vector3(0.045,0.027,0.022),SKIN.lightened(0.12))
		var parts := [hand.finish(self)]
		for k in 2:
			var limb := Batch.new()
			var r := 0.071 if k==0 else 0.056
			limb.oval(Vector3.ZERO,Vector3(r,r,0.605),NAVY if k==0 else SKIN)
			if k==1:
				limb.oval(Vector3(0,0,0.278),Vector3(0.069,0.069,0.33),Color("184359"))
				if side<0:
					limb.box(Vector3(0,0,-0.24),Vector3(0.1,0.1,0.09),Color("251e19"))
					limb.box(Vector3(0,0.055,-0.24),Vector3(0.08,0.018,0.14),Color("c6d3da"))
			parts.append(limb.finish(self))
		for part in parts: part.layers=8
		parts[1].layers=4
		arms.append(parts)

func pose(count: int,turn: float,wheel: Node3D):
	for i in 2:
		var side := 2*i-1
		var a := side*1.14+turn*0.91
		var grip := wheel.position+Basis(Vector3.RIGHT,-0.37)*Vector3(sin(a)*0.245,cos(a)*0.245,0.021)
		var hand: Node3D=arms[i][0]
		hand.position=grip
		hand.rotation.z=side*PI/2-a
		var shoulder := Vector3(0.53+side*0.203,2.165,-3.665)
		var elbow := Vector3(0.53+side*0.307,1.715+0.19*(grip.y-1.93),-3.88)
		link(arms[i][1],shoulder,elbow)
		link(arms[i][2],elbow,grip)
	if seated==count: return
	seated=count
	if count>0 and riders.is_empty(): build_riders()
	for j in riders.size():
		# Seat order is interleaved across the six clothing variants.
		riders[j].multimesh.visible_instance_count=clampi(ceili((count-j)/6.0),0,7)

func build_riders():
	# Retain six small meshes instead of rebuilding the entire cabin each stop.
	for j in 6:
		var crowd:=Batch.new()
		var cloth:=Color(FABRICS[j])
		var high:=0.315+0.016*(j%4)
		crowd.oval(Vector3.UP*high,Vector3(0.193,0.28,0.138),cloth)
		face_of(crowd,Vector3(0,high+0.324,-0.038),j)
		for side in [-1,1]:
			crowd.beam(Vector3(0.17*side,0.48,0),Vector3(0.187*side,0.187,-0.105),0.084,cloth)
			crowd.beam(Vector3(0.185*side,0.189,-0.109),Vector3(0.1*side,0.155,-0.28),0.066,Color(TONES[j%5]))
		var row:=MultiMesh.new()
		row.transform_format=MultiMesh.TRANSFORM_3D
		row.mesh=crowd.bake()
		row.instance_count=7
		for k in 7: row.set_instance_transform(k,Transform3D(Basis.IDENTITY,seat(((j+k*6)*13)%42)))
		var group:=MultiMeshInstance3D.new()
		group.multimesh=row
		group.layers=16
		group.visibility_range_end=62
		group.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		group.material_override=Batch.material("solid")
		add_child(group)
		riders.append(group)

func link(obj: Node3D,a: Vector3,b: Vector3):
	obj.transform=Transform3D(Basis.looking_at(b-a,Vector3.UP).scaled_local(Vector3(1,1,a.distance_to(b))),(a+b)*0.5)
