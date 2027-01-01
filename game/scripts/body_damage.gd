extends RefCounted
const Batch=preload("res://scripts/mesh.gd")
var hits:Array=[]
var fracture:MeshInstance3D

func impact(bus,force:float,side:float,along:float):
	var hit:=[clampf(force,0.5,25),clampf(side,-1,1),clampf(along,-5.3,5.3)]
	if hits.size()>=6:
		# Reserve one persistent glass impact per surface until workshop repair.
		var keep:={}
		for i in hits.size():
			var old:Array=hits[i]
			var zone:=signf(old[2])*2 if absf(old[2])>4.3 else signf(old[1])
			if old[0]>=8 and (not keep.has(zone) or hits[keep[zone]][0]<old[0]): keep[zone]=i
		var weakest:=-1
		for i in hits.size():
			if i not in keep.values() and (weakest<0 or hits[i][0]<hits[weakest][0]): weakest=i
		if weakest<0: return
		hits.remove_at(weakest)
	hits.append(hit)
	refresh(bus)

func restore(bus,data):
	hits.clear()
	if data is Array:
		for h in data.slice(0,6):
			if h is Array and h.size()==3 and h.all(func(v):return typeof(v) in [TYPE_FLOAT,TYPE_INT] and is_finite(v)):
				hits.append([clampf(h[0],0.5,25),clampf(h[1],-1,1),clampf(h[2],-5.3,5.3)])
	refresh(bus)

func deform(node:MeshInstance3D):
	if hits.is_empty():
		if node.has_meta("factory_mesh"):
			node.mesh=node.get_meta("factory_mesh")
			node.remove_meta("factory_mesh")
		return
	if not node.has_meta("factory_mesh"): node.set_meta("factory_mesh",node.mesh)
	var arrays:Array=node.get_meta("factory_mesh").surface_get_arrays(0)
	var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var colors:PackedColorArray=arrays[Mesh.ARRAY_COLOR]
	for i in vertices.size():
		var p:=vertices[i]
		if p.y>2.3 or (absf(p.x)<1 and absf(p.z)<4.75): continue
		var shift:=Vector3.ZERO
		for h in hits:
			var end:=absf(h[2])>4.3
			var centre:=Vector3(h[1]*(0.94 if end else 1.31),1.04,-signf(h[2])*5.39 if end else -h[2])
			var dist:=p.distance_to(centre)
			var scale:=clampf(h[0]/17.0,0.055,1)
			var weight:=1.0-smoothstep(0,0.56+scale*1.01,dist)
			if weight<=0: continue
			var normal:=Vector3.BACK*signf(h[2]) if end else Vector3.LEFT*signf(h[1])
			var crease:=sin(19*p.y+7*p.x+4*p.z)
			shift+=(normal*(0.43+0.12*crease)+Vector3.UP*(0.077*crease))*weight*scale
			colors[i]=colors[i].darkened(0.56*weight*scale)
		vertices[i]=p+shift.limit_length(0.57)
	arrays[Mesh.ARRAY_VERTEX]=vertices
	arrays[Mesh.ARRAY_COLOR]=colors
	var dent:=ArrayMesh.new()
	dent.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	node.mesh=dent

func refresh(bus):
	if is_instance_valid(fracture): fracture.free()
	for parent in [bus,bus.paint]:
		for obj in parent.get_children():
			if obj is MeshInstance3D and obj.has_meta("crumple"): deform(obj)
	var lines:=Batch.new()
	var rng:=RandomNumberGenerator.new()
	for h in hits:
		if h[0]<8: continue
		var end:=absf(h[2])>4.3
		var front:bool=end and h[2]>0
		var side:=signf(h[1]) if h[1]!=0 else 1.0
		rng.seed=int(480+h[2]*57+h[0]*11)
		var centre:=Vector3(h[1]*0.73,2.23,-5.56 if front else 5.385) if end else Vector3(1.374*side,2.28,-h[2])
		var axis:=Vector3.RIGHT if end else Vector3.BACK
		var radius:=clampf(h[0]*0.036,0.27,0.83)
		var previous:Array=[]
		for j in 16:
			var points:Array=[centre]
			var angle:=j*TAU/16+rng.randf_range(-0.09,0.09)
			var size:=rng.randf_range(0.48,1.22)*radius
			for k in range(1,9):
				var t:=angle+rng.randf_range(-0.074,0.074)
				var p:=centre+(axis*cos(t)+Vector3.UP*sin(t))*size*k/8
				if p.y<1.86 or p.y>2.93 or (end and absf(p.x)>1.16) or absf(p.z)>5.6: break
				if front: p.z+=0.085*p.x*p.x+0.043*(p.y-2.23)
				lines.beam(points[-1],p,0.011 if k<3 else 0.005,Color("c7d8dd"))
				if k<5 and previous.size()>k and rng.randf()<0.62:
					lines.beam(previous[k],p,0.004,Color("acbec7"))
				points.append(p)
			previous=points
	if not lines.verts.is_empty(): fracture=lines.finish(bus,"solid",48)
