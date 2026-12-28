extends MultiMeshInstance3D
const Batch=preload("res://scripts/mesh.gd")
var path:=Curve3D.new()
var elapsed:=0.0
var loaded:=false

func build(route):
	var pieces: Array=[]
	for group in route.chunks.values():
		for feature in group:
			if feature.kind=="metro": pieces.append(feature)
	pieces.sort_custom(func(a,b):return a.s<b.s)
	for f in pieces:
		var height:=Vector3.UP*(8.62+clampi(int(f.tags.get("layer","1")),1,4)*2.1)
		if path.point_count==0: path.add_point(route.local(f.geo.coordinates[0])+height)
		path.add_point(route.local(f.geo.coordinates[1])+height)
	var m:=Batch.new()
	var green:=Color("00604c")
	var white:=Color("eee8d9")
	var navy:=Color("142e3c")
	m.rounded(Vector3(0,1.91,0),Vector3(2.9,3.26,17.42),0.24,white)
	m.rounded(Vector3(0,3.52,0),Vector3(2.64,0.42,17.38),0.16,green)
	for side in [-1,1]:
		var end:=Vector3(0,1.94,8.72*side)
		m.box(end,Vector3(2.52,1.67,0.09),green)
		m.box(end+Vector3(0,0.34,0.055*side),Vector3(2.27,0.84,0.05),navy)
		m.box(Vector3(side*1.455,1.39,0),Vector3(0.035,0.31,17.04),green)
		m.box(Vector3(side*1.456,1.16,0),Vector3(0.039,0.107,17.04),Color("bc232b"))
		for j in 12:
			m.box(Vector3(side*1.46,2.36,j*1.39-7.68),Vector3(0.04,1.05,1.12 if j%3 else 0.78),navy)
	multimesh=MultiMesh.new()
	multimesh.transform_format=MultiMesh.TRANSFORM_3D
	multimesh.mesh=m.bake()
	multimesh.instance_count=5
	material_override=Batch.material("paint")
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	loaded=true

func update_train(g,dt:float):
	visible=g.route.city=="dhaka" and not g.route.west and g.s<8830
	if not visible: return
	if not loaded: build(g.route)
	if path.point_count<2:
		hide()
		return
	elapsed+=dt
	var length:=path.get_baked_length()
	# The next train in a 750 m headway, wrapping outside the visible range.
	var head:float=g.s-355+fposmod(elapsed*15+511-g.s,750)
	if head<0: head+=750
	var count:=0
	for i in 5:
		var at:=head-i*17.84
		if at<9 or at>=length-9: continue
		var a:=path.sample_baked(at-8)
		var b:=path.sample_baked(at+8)
		multimesh.set_instance_transform(count,Transform3D(Basis.looking_at(b-a,Vector3.UP),(a+b)/2))
		count+=1
	multimesh.visible_instance_count=count
