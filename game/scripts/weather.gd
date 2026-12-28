extends Node3D

const Batch = preload("res://scripts/mesh.gd")
const MODES := ["Morning","Dusk","Night","Rain","Winter fog"]
var mode := 0
var env := Environment.new()
var sky_mat := ProceduralSkyMaterial.new()
var morning := PanoramaSkyMaterial.new()
var sun := DirectionalLight3D.new()
var rain := CPUParticles3D.new()
var debris:=CPUParticles3D.new()
var sparks := CPUParticles3D.new()
var spray:=MultiMeshInstance3D.new()
var water:=ShaderMaterial.new()

func tire_spray():
	var pool:=MultiMesh.new()
	pool.transform_format=MultiMesh.TRANSFORM_3D
	pool.use_custom_data=true
	pool.mesh=QuadMesh.new()
	pool.instance_count=440
	var rng:=RandomNumberGenerator.new()
	rng.seed=737
	for i in pool.instance_count:
		var side:=1.0 if i%2 else -1.0
		var axle:=0.25 if i%4<2 else 0.75
		pool.set_instance_transform(i,Transform3D.IDENTITY)
		pool.set_instance_custom_data(i,Color(rng.randf(),rng.randf(),rng.randf(),side*axle))
	pool.custom_aabb=AABB(Vector3(-4,-1,-12),Vector3(8,4,24))
	water.shader=preload("res://scripts/spray.gdshader")
	spray.multimesh=pool
	spray.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	spray.material_override=water
	spray.layers=16
	add_child(spray)
	spray.hide()

func on_road(frame:Transform3D,speed:float,clock:float):
	spray.visible=mode==3 and absf(speed)>0.4
	if not spray.visible: return
	spray.global_transform=frame
	water.set_shader_parameter("elapsed",fmod(clock,7200.0))
	water.set_shader_parameter("motion",sqrt(minf(2.25,absf(speed)/16)))
	water.set_shader_parameter("reverse",signf(speed))

func _ready():
	var world := WorldEnvironment.new()
	env.background_mode=Environment.BG_SKY
	env.sky=Sky.new()
	morning.panorama=preload("res://art/sky.png")
	env.sky.radiance_size=Sky.RADIANCE_SIZE_64
	env.fog_enabled=true
	env.fog_sky_affect=0.09
	env.ambient_light_source=Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution=0.21
	world.environment=env
	add_child(world)
	sun.rotation_degrees=Vector3(-32,132,0)
	sun.shadow_enabled=false
	add_child(sun)
	tire_spray()
	var streak := QuadMesh.new()
	streak.size=Vector2(0.016,0.46)
	var mat := StandardMaterial3D.new()
	mat.albedo_color=Color(0.65,0.84,1.0,0.48)
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.billboard_mode=BaseMaterial3D.BILLBOARD_FIXED_Y
	mat.billboard_keep_scale=true
	mat.distance_fade_mode=BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	mat.distance_fade_min_distance=1.24
	mat.distance_fade_max_distance=3.15
	rain.scale_amount_min=0.56
	rain.scale_amount_max=1.19
	rain.layers=16
	rain.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	streak.material=mat
	rain.mesh=streak
	rain.amount=228
	rain.lifetime=0.68
	rain.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
	rain.emission_box_extents=Vector3(11,2,17)
	rain.direction=Vector3(0.11,-1,0)
	rain.spread=5
	rain.initial_velocity_min=19
	rain.initial_velocity_max=24
	add_child(rain)
	var ember := BoxMesh.new()
	ember.size=Vector3(0.059,0.065,0.25)
	var hot := StandardMaterial3D.new()
	hot.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	hot.albedo_color=Color("ffba2f")
	ember.material=hot
	sparks.mesh=ember
	sparks.amount=29
	sparks.lifetime=0.64
	sparks.one_shot=true
	sparks.explosiveness=1
	sparks.direction=Vector3.UP
	sparks.initial_velocity_min=3
	sparks.initial_velocity_max=7
	sparks.spread=79
	sparks.emitting=false
	add_child(sparks)
	var chip:=BoxMesh.new()
	chip.size=Vector3(0.13,0.046,0.085)
	var finish:=StandardMaterial3D.new()
	finish.albedo_color=Color("484e52")
	finish.metallic=0.55
	chip.material=finish
	debris.mesh=chip
	debris.emitting=false
	debris.one_shot=true
	debris.explosiveness=0.96
	debris.amount=18
	debris.lifetime=0.92
	debris.gravity=Vector3.DOWN*11
	debris.spread=68
	debris.angular_velocity_min=-600
	debris.angular_velocity_max=600
	debris.initial_velocity_min=1.6
	add_child(debris)
	set_mode(0)

func set_mode(id: int):
	mode=id
	env.sky.sky_material=morning if mode==0 else sky_mat
	var tint := Color(["bccdd2","d69874","0e2939","153340","8594a9"][id])
	sky_mat.sky_top_color=Color(["2575bb","514c91","081322","0b1d29","77869a"][id])
	sky_mat.sky_horizon_color=tint
	sky_mat.ground_horizon_color=tint
	sky_mat.ground_bottom_color=tint.darkened(0.47)
	sky_mat.sky_curve=0.33
	env.fog_light_color=tint
	env.fog_density=[0.0033,0.0048,0.009,0.011,0.012][id]
	env.ambient_light_color=Color(["d0e0ef","dbd8e3","8fb9d4","9dcbd8","c7d3e5"][id])
	env.ambient_light_energy=[0.69,0.69,0.49,0.7,0.64][id]
	sun.rotation_degrees=Vector3([-37,-12,-24,-49,-9][id],[135,102,194,148,114][id],0)
	sky_mat.sun_angle_max=7.0 if id==1 else 3.0
	sky_mat.sun_curve=0.12
	sun.light_color=Color(["ffebce","ffb473","b3d8ff","acd4ed","ffe3bd"][id])
	sun.light_energy=[1.12,1.15,0.28,0.59,0.27][id]
	rain.emitting=id==3
	if id!=3: spray.hide()
	Batch.Finishes.apply(Batch.Finishes.tier,id)

func budget(eco: bool):
	var amount:=348 if eco else 620
	if rain.amount!=amount: rain.amount=amount
	spray.multimesh.visible_instance_count=220 if eco else 440
	sun.shadow_enabled=not eco and mode!=2
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance=52
	sun.shadow_opacity=0.68
