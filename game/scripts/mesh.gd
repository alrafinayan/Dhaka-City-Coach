extends RefCounted

# A single indexed surface per material and LOD. The frame lets callers work in
# local metres even when hundreds of props share one chunk mesh.
var frame := Transform3D.IDENTITY
var flexible:=false
var verts := PackedVector3Array()
var normals := PackedVector3Array()
var uv := PackedVector2Array()
var colors := PackedColorArray()
var indices := PackedInt32Array()
static var materials := {}
const Finishes=preload("res://scripts/finishes.gd")
const TEXTURES := {
	"verandas":preload("res://art/verandas.png"),
	"leaf_shadow":preload("res://art/canopy-shade.png"),
	"astra":preload("res://art/astra.png"),
	"street_walls":preload("res://art/astra-walls.png"),
	"avenue":preload("res://art/building-facade-1.png"),
	"store":preload("res://art/shopfront-row.png"),
	"concrete":preload("res://art/metro-concrete.png"),
	"fabric":preload("res://art/bus-seat-fabric-red.png"),
	"ornaments":preload("res://art/ornaments.png"),
	"flats":preload("res://art/flats.png"),
	"liners":preload("res://art/liners.png"),
	"saloons":preload("res://art/saloons.png"),
	"district":preload("res://art/district.png"),
	"dhaka":preload("res://art/dhaka.png"),
	"delta":preload("res://art/delta.png"),
	"local":preload("res://art/local.png"),
	"airport":preload("res://art/airport.png"),
	"wayfinding":preload("res://art/wayfinding.png"),
	"station":preload("res://art/station.png"),
	"coast":preload("res://art/coast.png"),
	"cox_home":preload("res://art/cox_home.png"),
	"chapai_home":preload("res://art/chapai_home.png"),
	"west":preload("res://art/intercity.png"),
	"console":preload("res://art/console.png"),
	"road":preload("res://art/tarmac.png"), "tiles":preload("res://art/paving.png"),
	"walls":preload("res://art/facade.png"), "shops":preload("res://art/shops.png"),
	"trees":preload("res://art/leaves.png"), "palm":preload("res://art/fronds.png"),
	"crops":preload("res://art/bengal.png"),"terrain":preload("res://art/grass.png"), "shadow":preload("res://art/contact.png"),
	"trim":preload("res://art/trim.png"), "sign":preload("res://art/signs.png")
}

static func material(kind: String) -> Material:
	if kind in Finishes.TYPES: return Finishes.get_surface(kind,TEXTURES.get(kind))
	if materials.has(kind):
		return materials[kind]
	if kind=="trees":
		var canopy:=ShaderMaterial.new()
		canopy.shader=preload("res://scripts/canopy.gdshader")
		canopy.set_shader_parameter("leaves",TEXTURES.trees)
		canopy.set_shader_parameter("raintree",preload("res://art/rain_tree.png"))
		materials[kind]=canopy
		return canopy
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.3 if kind in ["liners","saloons"] else 0.85
	if TEXTURES.has(kind):
		m.albedo_texture=TEXTURES[kind]
		m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		if kind in ["crops","district","dhaka","road","tiles","walls","sign","station","wayfinding","delta","local","airport","west","coast","cox_home","chapai_home","shops"]:
			m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		m.texture_repeat=kind in ["road","tiles","walls","shops","terrain","crops"]
	if kind=="palm":
		m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold=0.36
	if kind=="trim":
		m.roughness=0.31
		m.metallic=0.12
	if kind in ["glass", "shadow", "glow", "leaf_shadow"]:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if kind in ["light", "glow", "shadow","leaf_shadow","console","station","wayfinding"]:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if kind=="glow":
		var g := Gradient.new()
		g.colors=PackedColorArray([Color.WHITE,Color(1,1,1,0)])
		var texture := GradientTexture2D.new()
		texture.gradient=g
		texture.width=64
		texture.height=64
		texture.fill=GradientTexture2D.FILL_RADIAL
		texture.fill_from=Vector2(0.5,0.5)
		texture.fill_to=Vector2(0.5,1)
		m.albedo_texture=texture
		m.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
	materials[kind] = m
	return m

func face(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, rect := Rect2(0,0,1,1)):
	# Only player body panels need intermediate vertices to dent between corners.
	if flexible and minf(a.y,d.y)<1.9 and maxf(a.y,d.y)>.3 and (absf(a.x)>1.18 or absf(a.z)>5):
		var along:=a.distance_to(b)
		var height:=a.distance_to(d)
		if along>1.08 and height>.05 and absf(a.y-b.y)<.12 and absf(a.y-d.y)>.04:
			var nx:=ceili(along/.35)
			var ny:=ceili(height/.42)
			flexible=false
			for j in ny:
				var v:=float(j)/ny
				var t:=float(j+1)/ny
				for k in nx:
					var l:=float(k)/nx
					var r:=float(k+1)/nx
					face(a.lerp(d,v).lerp(b.lerp(c,v),l),a.lerp(d,v).lerp(b.lerp(c,v),r),
						a.lerp(d,t).lerp(b.lerp(c,t),r),a.lerp(d,t).lerp(b.lerp(c,t),l),col,
						Rect2(rect.position+rect.size*Vector2(l,1-t),rect.size/Vector2(nx,ny)))
			flexible=true
			return
	var i := verts.size()
	var normal := (frame.basis * (b-a).cross(d-a)).normalized()
	verts.append_array(PackedVector3Array([frame*a,frame*b,frame*c,frame*d]))
	normals.append_array(PackedVector3Array([normal,normal,normal,normal]))
	colors.append_array(PackedColorArray([col,col,col,col]))
	uv.append_array(PackedVector2Array([Vector2(rect.position.x, rect.end.y), rect.end,
		Vector2(rect.end.x, rect.position.y), rect.position]))
	indices.append_array(PackedInt32Array([i,i+2,i+1,i,i+3,i+2]))

func box(p: Vector3, size: Vector3, col: Color, rect:=Rect2(0,0,1,1)):
	var a := p - size * 0.5
	var b := p + size * 0.5
	var l := Vector3(a.x,a.y,b.z)
	var r := Vector3(b.x,a.y,b.z)
	var t := Vector3(a.x,b.y,b.z)
	var h := Vector3(b.x,a.y,a.z)
	var k := Vector3(b.x,b.y,a.z)
	var q := Vector3(a.x,b.y,a.z)
	face(l,r,b,t,col,rect)
	face(h,a,q,k,col,rect)
	face(r,h,k,b,col,rect)
	face(a,l,t,q,col,rect)
	face(t,b,k,q,col,rect)
	face(a,h,r,l,col,rect)

func beam(a: Vector3, b: Vector3, width: float, col: Color, depth := -1.0):
	var saved := frame
	var v := b-a
	var axis := Vector3.UP if absf(v.normalized().y) < 0.98 else Vector3.RIGHT
	frame *= Transform3D(Basis.looking_at(v.normalized(),axis),(a+b)*0.5)
	box(Vector3.ZERO,Vector3(width,depth if depth>0 else width,v.length()),col)
	frame = saved

# Facing +Z at angle 0. Sign tiles are inset to avoid neighbouring mip bleed.
func board(p: Vector3, w: float, h: float, tile: int, angle := 0.0):
	var x := Vector3(cos(angle),0,-sin(angle))*w*0.5
	var y := Vector3.UP*h*0.5
	face(p-x-y,p+x-y,p+x+y,p-x+y,Color.WHITE,
		Rect2((tile%2)*0.5+0.004,floorf(tile/2.0)*0.125+0.004,0.492,0.117))

func trim(p: Vector3, w: float, h: float, area: Rect2, angle := 0.0):
	var x := Vector3(cos(angle),0,-sin(angle))*w*0.5
	var y := Vector3.UP*h*0.5
	face(p-x-y,p+x-y,p+x+y,p-x+y,Color.WHITE,area)

func patch(p: Vector3, size: Vector2, strength: float):
	var x := Vector3.RIGHT*size.x*0.5
	var z := Vector3.BACK*size.y*0.5
	face(p-x+z,p+x+z,p+x-z,p-x-z,Color(1,1,1,strength))

func rounded(p: Vector3, size: Vector3, radius: float, col: Color, taper := 0.0):
	# Horizontal contours with rounded bumper/roof corners and a lofted waist.
	var rim := PackedVector3Array()
	for n in 4:
		var sign_x := 1 if n in [0,3] else -1
		var sign_z := 1 if n<2 else -1
		for j in 5:
			var a := n*PI/2+j*PI/8
			rim.append(Vector3(sign_x*(size.x*0.5-radius)+radius*cos(a),0,
				sign_z*(size.z*0.5-radius)+radius*sin(a)))
	var down := p-Vector3.UP*size.y*0.5
	var top := p+Vector3.UP*size.y*0.5
	for i in rim.size():
		var a := rim[i]
		var b := rim[(i+1)%rim.size()]
		var c := b*(1-taper)
		var d := a*(1-taper)
		face(down+b,down+a,top+d,top+c,col)
		face(top+d,top+c,top,top,col)
		face(down+b,down+a,down,down,col.darkened(0.21))

func bake() -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_INDEX] = indices
	var built := ArrayMesh.new()
	built.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return built

func finish(parent: Node3D, kind := "solid", distance := 0.0, slot := "") -> MeshInstance3D:
	var obj: MeshInstance3D=parent.get_node_or_null(NodePath(slot)) if slot else null
	if obj==null:
		obj=MeshInstance3D.new()
		obj.name=slot if slot else kind
		parent.add_child(obj)
	obj.visible=true
	obj.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if slot in ["blocks","facades","trees","palms"] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if not verts.is_empty():
		obj.mesh=bake()
		obj.material_override = material(kind)
	obj.visibility_range_end = distance
	return obj

# Low-poly ellipsoids are batched with clothes and seats.
func oval(p: Vector3, radii: Vector3, col: Color, sides := 8):
	var last := PackedVector3Array()
	for row in 6:
		var lat := -1.56+row*3.12/5
		var ring := PackedVector3Array()
		for i in sides:
			var a := TAU*i/sides
			ring.append(p+radii*Vector3(cos(a)*cos(lat),sin(lat),sin(a)*cos(lat)))
		if row:
			for i in sides:
				face(last[i-1],last[i],ring[i],ring[i-1],col)
		last=ring

# Elliptical rings use shared vertices and smooth normals. These replace
# box-shaped limbs without creating a new material or skeleton per person.
func taper(a:Vector3,b:Vector3,lo:Vector2,hi:Vector2,col:Color):
	var start:=verts.size()
	var axis:=(b-a).normalized()
	var z:=axis.cross(Vector3.RIGHT).normalized()
	var x:=z.cross(axis)
	for i in 8:
		var u:=i*TAU/8.0
		var v:=x*cos(u)
		var w:=z*sin(u)
		for row in 2:
			var size:=hi if row else lo
			var point:Vector3=(b if row else a)+v*size.x+w*size.y
			verts.append(frame*point)
			normals.append((frame.basis*(v/size.x+w/size.y)).normalized())
			colors.append(col if row else col.darkened(0.052))
			uv.append(Vector2(i/8.0,row))
		var p:=start+2*i
		var q:=start+2*((i+1)%8)
		indices.append_array(PackedInt32Array([p,q+1,q,p,p+1,q+1]))
