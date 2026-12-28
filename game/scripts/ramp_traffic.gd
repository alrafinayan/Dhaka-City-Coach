extends Node3D

# Feeder traffic has a separate, grade-separated right of way. Only the
# ordinary AI in the two through lanes participates in driving and contacts.
const Batch=preload("res://scripts/mesh.gd")
const Junction=preload("res://scripts/interchange.gd")
const SLOT:=[14,22,30,16,24,9,23]
var groups:Array[MultiMeshInstance3D]=[]
var lamps:MultiMeshInstance3D
var shade:MultiMeshInstance3D
var clock_map:=PackedFloat32Array()
var layout:Junction
var counts:=PackedInt32Array()
var beams:=0
var shadows:=0
var count:=0


func bank(surface:Mesh,mat:Material,limit:int)->MultiMeshInstance3D:
	var inst:=MultiMeshInstance3D.new()
	inst.multimesh=MultiMesh.new()
	inst.multimesh.mesh=surface
	inst.multimesh.transform_format=MultiMesh.TRANSFORM_3D
	inst.multimesh.instance_count=limit
	inst.multimesh.visible_instance_count=0
	inst.material_override=mat
	inst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	inst.layers=16
	add_child(inst)
	return inst

func _ready():
	var quad:=Batch.new()
	for side in [-1,1]:
		for face in [-1,1]:
			var p:=Vector3(side*0.5,0,face*0.5)
			var w:=Vector3.RIGHT*0.65
			var h:=Vector3.UP*0.96
			quad.face(p-w-h,p+w-h,p+w+h,p-w+h,Color("fffce5") if face<0 else Color("fd351a"))
	var beam:=ShaderMaterial.new()
	beam.shader=preload("res://scripts/traffic_lights.gdshader")
	lamps=bank(quad.bake(),beam,83)
	var patch:=Batch.new()
	patch.patch(Vector3.ZERO,Vector2.ONE,1.0)
	var contact:=ShaderMaterial.new()
	contact.shader=preload("res://scripts/road_shadow.gdshader")
	shade=bank(patch.bake(),contact,83)

func switch_site(site:Junction,fleet:Array):
	layout=site
	for m in groups: m.hide()
	clock_map.clear()
	if not layout: return
	if groups.is_empty():
		for idx in SLOT:
			# Reuse the moving traffic's distant mesh. No high-detail doors,
			# extra viewports, wheel nodes or per-vehicle lights on the ramps.
			var vehicle=fleet[idx]
			groups.append(bank(vehicle.shell.mesh,Batch.material("paint"),9))
		counts.resize(groups.size())
	for m in groups: m.show()
	var path:=layout.path
	var total:=0.0
	clock_map.append(total)
	for i in path.size():
		var a:=path[i]
		var b:=path[(i+1)%path.size()]
		var tangent:=(b-a).normalized()
		var next:=(path[(i+2)%path.size()]-b).normalized()
		var bend:=absf(tangent.angle_to(next))/a.distance_to(b)
		total+=a.distance_to(b)/clampf(sqrt(3.2/maxf(0.001,bend)),9.6,17.4)
		clock_map.append(total)

func sample_path(at:float)->Vector3:
	var t:=fposmod(at,clock_map[-1])
	var i:=maxi(0,clock_map.bsearch(t)-1)
	return layout.path[i].lerp(layout.path[(i+1)%layout.path.size()],inverse_lerp(clock_map[i],clock_map[i+1],t))

func effects(t:Transform3D,w:float,l:float,h:float,lit:bool):
	if lit and beams<83:
		var origin:=t*Vector3(0,0.82,0)
		lamps.multimesh.set_instance_transform(beams,Transform3D(t.basis.scaled_local(Vector3(w-0.47,1.0,l+0.36)),origin))
		beams+=1
	if shadows<83:
		# Work in the lane frame so the shadow stays on the road on inclines.
		var drift:=Vector3(0.92,0,-0.94) if Batch.Finishes.mode==0 else Vector3(0.83,0,1.65) if Batch.Finishes.mode==1 else Vector3.ZERO
		var dx:=t.basis.x.dot(drift)*h
		var dz:=t.basis.z.dot(drift)*h
		var span:=Vector3(w*1.09+absf(dx),1.0,l*1.04+absf(dz))
		var footprint:=Transform3D(t.basis.scaled_local(span),t*Vector3(dx*0.48,0.065,dz*0.48))
		shade.multimesh.set_instance_transform(shadows,footprint)
		shadows+=1

func put(fleet:Array,model:int,t:Transform3D,lit:bool):
	var car=fleet[SLOT[model]]
	var i:=counts[model]
	groups[model].multimesh.set_instance_transform(i,t)
	counts[model]+=1
	effects(t,car.width,car.length,1.47 if model>=5 else 3.25,lit)
	count+=1

func animate(flow):
	var site:Junction=flow.stream.junction
	if site and absf(site.site-flow.player_s)>360: site=null
	if layout!=site: switch_site(site,flow.fleet)
	var mode:=Batch.Finishes.mode
	var lit:=mode!=0
	var fog:=mode==4
	var time:float=flow.clock
	var low:bool=flow.safe
	var active:bool=flow.route.west or lit
	visible=active
	if not active:
		count=0
		return
	lamps.material_override.set_shader_parameter("mist",fog)
	shade.material_override.set_shader_parameter("evening",mode)
	count=0
	shadows=0
	beams=0
	if site:
		counts.fill(0)
		var limit:=14 if low else (23 if flow.eco else 28)
		for j in limit:
			var stamp:=time+0.69+clock_map[-1]*(j+0.106*sin(11*j))/limit
			var center:=sample_path(stamp)
			var frame:=Transform3D(Basis.looking_at((sample_path(stamp+0.15)-sample_path(stamp-0.15)).normalized()),center)
			put(flow.fleet,j%SLOT.size(),frame,lit)
		var rows:=5 if low else 8
		for k in [-1,1]:
			for j in rows:
				var x:float=fposmod(time*(12.5+k)+j*480.0/rows+12*sin(3.54*j)+k*13,480)-240
				var center:=site.point(k*x,k*2.1,0.062)
				var t:=Transform3D(Basis.looking_at(site.cross_frame.basis.x*k),center)
				put(flow.fleet,posmod(j*3+k,SLOT.size()),t,lit)
		for i in groups.size(): groups[i].multimesh.visible_instance_count=counts[i]
	for car in flow.active:
		if not car.visible or not car.enabled or car.kind in [3,4]: continue
		if absf(car.s-flow.player_s)>196: continue
		effects(car.transform,car.width,car.length,3.25 if car.kind in [0,5,6] else 1.52,lit)
	if flow.route.west:
		effects(flow.coach_frame,2.57,10.64,3.43,lit and flow.player_lamps)
	lamps.multimesh.visible_instance_count=beams
	shade.multimesh.visible_instance_count=shadows
	lamps.visible=beams>0
	shade.visible=shadows>0 and flow.route.west
