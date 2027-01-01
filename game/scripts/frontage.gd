extends RefCounted
const Batch=preload("res://scripts/mesh.gd")
# Each station is a transverse section: texture row, height, forward projection,
# half width, sweep toward the pillars. Dimensions in metres.
const COACH=[
	[23,3.57,5.14,1.12,0.16],[52,3.515,5.309,1.235,0.19],
	[150,3.25,5.417,1.287,0.22],[233,3.009,5.435,1.3,0.216],
	[735,1.76,5.5,1.31,0.234],[881,1.353,5.536,1.31,0.215],
	[910,1.265,5.557,1.318,0.201],[1026,0.947,5.567,1.319,0.185],
	[1094,0.777,5.579,1.317,0.197],[1217,0.449,5.53,1.31,0.179],
	[1241,0.348,5.509,1.297,0.175]]
const LORRY=[
	[66,2.811,0.185,1.195,0.018],[217,2.436,0.201,1.198,0.02],
	[307,2.194,0.191,1.178,0.02],[342,2.144,0.109,1.172,0.01],
	[550,1.521,0.123,1.173,0.012],[592,1.465,0.251,1.186,0.025],
	[721,1.332,0.421,1.185,0.03],[854,0.971,0.436,1.205,0.03],
	[994,0.651,0.426,1.205,0.024],[1023,0.622,0.501,1.216,0.027],
	[1236,0.353,0.506,1.22,0.033]]
static var meshes:={}
static var surface:StandardMaterial3D

static func point(row:Array,t:float,bus:bool)->Vector3:
	var y:float=row[1]
	var depth:float=row[2]
	if not bus and row[0]>=592 and row[0]<=994:
		var wing:=smoothstep(0.52,0.72,absf(t))
		if row[0]<=721:
			y-=wing*0.131
			depth-=wing*0.127
		else: depth-=wing*0.018
	if row[0]==66: y-=0.19*absf(t)
	return Vector3(-t*row[3],y,-depth+row[4]*(0.53*t*t+0.47*pow(absf(t),10)))

static func attach(parent:Node3D,bus:bool,offset:=0.0):
	if not meshes.has(bus):
		var shell:=Batch.new()
		var rows:=COACH if bus else LORRY
		var start:=10 if bus else 637
		for j in rows.size()-1:
			var a:Array=rows[j]
			var b:Array=rows[j+1]
			for i in 20:
				var l:=i*0.1-1
				var r:=l+0.1
				var bl:=point(b,l,bus)
				var br:=point(b,r,bus)
				var tr:=point(a,r,bus)
				var tl:=point(a,l,bus)
				var uv:=Rect2(start+607*i/20.0,a[0],607.0/20,b[0]-a[0])
				shell.face(bl,br,tr,tl,Color.WHITE,Rect2(uv.position/1254,uv.size/1254))
				if i==0 or i==19:
					var p:=bl if i==0 else br
					var q:=tl if i==0 else tr
					var back:=Vector3(-signf(p.x)*0.054,0,0.37 if bus else 0.52)
					var x:=start if i==0 else start+601
					shell.face(p,p+back,q+back,q,Color.WHITE,Rect2(x/1254.0,a[0]/1254.0,0.004,(b[0]-a[0])/1254.0))
		meshes[bus]=shell.bake()
	if not surface:
		surface=StandardMaterial3D.new()
		surface.albedo_texture=preload("res://art/fronts.png")
		surface.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		surface.vertex_color_use_as_albedo=true
		surface.roughness=0.32
		surface.metallic=0.055
		surface.cull_mode=BaseMaterial3D.CULL_DISABLED
	var panel:=MeshInstance3D.new()
	panel.mesh=meshes[bus]
	if bus: panel.set_meta("crumple",true)
	panel.material_override=surface
	panel.layers=2 if bus else 1
	panel.position.z=-offset
	panel.visibility_range_end=0 if bus else 100
	parent.add_child(panel)
	return panel
