extends RefCounted
const SKY=preload("res://art/sky.png")
const DAY=preload("res://art/urban_street_01_1k.hdr")
const NIGHT=preload("res://art/shanghai_bund_1k.hdr")
const PATINA=preload("res://art/patina.png")
const TYPES:=["fixture","light","shutter","rubber","verandas","astra","street_walls","shaft","avenue","store","road","walls","dhaka","flats","district","shops","sign","concrete","paint","enamel","glazing"]
static var cache:={}
static var economy:=0
static var tier:=1
static var mode:=0

static func configure(m: ShaderMaterial,kind:String):
	if kind in ["fixture","light"]:
		m.set_shader_parameter("fixture",kind=="fixture")
		m.set_shader_parameter("evening",[0.09,0.68,1.0,1.0,0.53][mode])
		return
	if kind=="shaft":
		m.set_shader_parameter("dense",mode in [3,4])
		m.set_shader_parameter("morning",mode==0)
		m.set_shader_parameter("samples",2 if economy>0 else 7 if tier==2 else 4)
		return
	if kind=="glazing":m.set_shader_parameter("branches",preload("res://art/rain_tree.png"))
	if kind in ["enamel","paint","glazing","road"]:
		bind_probe(m,mode)
	if kind in ["enamel","paint","glazing","rubber"]:
		m.set_shader_parameter("wet",mode==3)
	if kind!="glazing": m.set_shader_parameter("tier",tier)
	if kind=="road":
		m.set_shader_parameter("wet",mode in [2,3])
		m.set_shader_parameter("rain",mode==3)
		m.set_shader_parameter("planar",false)
	elif kind!="rubber":
		m.set_shader_parameter("evening",[0.0,0.48,1.0,0.96,0.33][mode])

static func bind_probe(m:ShaderMaterial,id:int):
	m.set_shader_parameter("delta",preload("res://art/delta_sky.png"))
	var night:=id in [2,3]
	m.set_shader_parameter("radiance_map",NIGHT if night else DAY)
	m.set_shader_parameter("after_dark",night)

static func apply(level:int,weather:int):
	tier=level
	mode=weather
	for key in cache: configure(cache[key],key)

static func get_surface(kind:String,texture:Texture2D=null) -> ShaderMaterial:
	if cache.has(kind): return cache[kind]
	var mat:=ShaderMaterial.new()
	match kind:
		"fixture","light": mat.shader=preload("res://scripts/luminous.gdshader")
		"rubber": mat.shader=preload("res://scripts/rubber.gdshader")
		"shaft": mat.shader=preload("res://scripts/beam.gdshader")
		"road":
			mat.shader=preload("res://scripts/tarmac.gdshader")
			mat.set_shader_parameter("packed_map",preload("res://art/grit.png"))
		"enamel","paint":
			mat.shader=preload("res://scripts/enamel.gdshader")
			mat.set_shader_parameter("packed_map",preload("res://art/lacquer.png"))
		"glazing":
			mat.shader=preload("res://scripts/glazing.gdshader")
		_:
			mat.shader=preload("res://scripts/masonry.gdshader")
			mat.set_shader_parameter("packed_map",preload("res://art/mortar.png"))
			mat.set_shader_parameter("storefront",kind=="store")
			mat.set_shader_parameter("signage",kind in ["astra","shops","sign","store"])
			mat.set_shader_parameter("concrete",kind=="concrete")
			mat.set_shader_parameter("shutter",kind=="shutter")
	if kind in ["shutter","road","concrete","walls","verandas","avenue","flats","district","street_walls","shops","sign","dhaka","astra","store"]:
		mat.set_shader_parameter("patina",PATINA)
	if texture: mat.set_shader_parameter("albedo_tex",texture)
	configure(mat,kind)
	cache[kind]=mat
	return mat
