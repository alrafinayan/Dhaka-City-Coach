extends Node
const Batch=preload("res://scripts/mesh.gd")
const Streets=preload("res://scripts/streets.gd")
var grade:=ShaderMaterial.new()
var sky:=ShaderMaterial.new()
var overlay:ColorRect
var mirror:SubViewport
var reflected:Camera3D
var spots:Array[SpotLight3D]=[]
var cones:Array[MeshInstance3D]=[]
var economy:=0
var window_start:=0
var frame_count:=0
var fps:=0.0
var under:=0
var healthy:=0

func feedback(g,rate:float):
	if g.graphics_locked: return
	var goal:int=g.frame_target()
	under=under+1 if rate<goal*0.91 else 0
	healthy=healthy+1 if rate>=goal*0.98 else 0
	if (under>=2 and economy<2) or (healthy>=15 and economy>0):
		g.slow_time=0.0
		economy=clampi(economy+(1 if under>=2 else -1),0,2)
		under=0
		healthy=0
		settings(g)

func measure(g):
	var now:=Time.get_ticks_msec()
	if window_start==0 or now-window_start>2200:
		window_start=now
		frame_count=0
		return
	frame_count+=1
	if now-window_start<1000: return
	fps=frame_count*1000.0/(now-window_start)
	frame_count=0
	window_start=now
	if OS.has_feature("android") and level>0: feedback(g,fps)

var level:=1
var mirror_clock:=0.0
var spot_clock:=0.0
var last_view:=-1
var last_rear:=false

func setup(g):
	sky.shader=preload("res://scripts/atmosphere.gdshader")
	sky.set_shader_parameter("clouds",Batch.Finishes.SKY)
	if DisplayServer.get_name()=="headless": return
	var layer:=CanvasLayer.new()
	layer.layer=0
	add_child(layer)
	overlay=ColorRect.new()
	overlay.mouse_filter=Control.MOUSE_FILTER_IGNORE
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	grade.shader=preload("res://scripts/grade.gdshader")
	overlay.material=grade
	layer.add_child(overlay)
	for side in [-1,1]:
		var spot:=SpotLight3D.new()
		spot.spot_range=17
		spot.spot_angle=43
		spot.spot_attenuation=1.5
		spot.light_color=Color("ffad57")
		spot.light_energy=6.45
		spot.shadow_blur=1.35
		spot.shadow_normal_bias=1.8
		spot.rotation.x=-PI*0.5
		spot.hide()
		g.weather.add_child(spot)
		spots.append(spot)
		var cone:=MeshInstance3D.new()
		cone.mesh=Streets.prototype("shaft")
		cone.material_override=Batch.material("shaft")
		cone.layers=16
		cone.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.bus.add_child(cone)
		cone.position=Vector3(side*0.87,0.96,-5.46)
		cone.rotation.x=1.49
		cone.scale=Vector3(0.43,1.55,0.34)
		cone.hide()
		cones.append(cone)

func settings(g):
	level=0 if g.protection else 1 if g.reduced else 2
	var w=g.weather
	var mode:int=w.mode
	Batch.Finishes.economy=economy
	g.stream.set_detail(level)
	Batch.Finishes.apply(level,mode)
	w.budget(g.reduced)
	w.sun.shadow_enabled=level>0 and mode!=2 and not (g.compact_gpu and level==1)
	w.sun.shadow_blur=1.7
	w.sun.directional_shadow_max_distance=54 if level==2 else 34
	w.sun.directional_shadow_fade_start=0.72
	w.sun.shadow_opacity=0.68 if mode not in [3,4] else 0.31
	Batch.Finishes.bind_probe(sky,mode)
	w.env.sky.sky_material=sky
	w.sun.rotation_degrees=Vector3([-39,-11,-29,-47,-9][mode],[38,-13,-29,-45,114][mode],0)
	w.env.fog_density=[0.0034,0.0043,0.0079,0.0103,0.014][mode]
	if g.route.west:
		w.sun.rotation_degrees=Vector3([-38,-4,-29,-47,-3][mode],[-44,-154,-29,-45,-154][mode],0)
		w.env.fog_density=[0.0019,0.0034,0.0079,0.0103,0.014][mode]
	w.env.fog_sky_affect=0.29 if mode==4 else 0.09
	w.env.fog_sun_scatter=0.12 if mode==1 else 0.018 if mode==4 else 0.055
	w.env.ambient_light_energy=[0.59,0.58,0.46,0.54,0.56][mode]
	w.sun.light_energy=[0.79,0.70,0.18,0.19,0.20][mode]
	sky.set_shader_parameter("sun_dir",w.sun.global_basis.z.normalized())
	sky.set_shader_parameter("top",Color(["23629c","495d7b","051622","081b27","788598"][mode]))
	sky.set_shader_parameter("horizon",Color(["b9cfde","f9c392","0c2b3c","173944","bac1ca"][mode]))
	sky.set_shader_parameter("weather",mode)
	if not overlay: return
	overlay.visible=level>0
	grade.set_shader_parameter("budget",economy)
	grade.set_shader_parameter("high",level==2)
	grade.set_shader_parameter("lights",[0.0,0.56,1.0,0.95,0.82][mode])
	grade.set_shader_parameter("dusk",mode==1)
	grade.set_shader_parameter("noir",mode in [2,3])
	spot_clock=0
	mirror_clock=0
	if economy==2 or level==0 or mode not in [2,3]:
		if mirror:
			Batch.material("road").set_shader_parameter("reflection",null)
			mirror.queue_free()
			mirror=null
			reflected=null
		return
	if not mirror:
		mirror=SubViewport.new()
		mirror.world_3d=g.get_world_3d()
		mirror.render_target_update_mode=SubViewport.UPDATE_DISABLED
		mirror.disable_3d=false
		mirror.positional_shadow_atlas_size=0
		add_child(mirror)
		reflected=Camera3D.new()
		reflected.cull_mask=1|64
		reflected.near=0.32
		mirror.add_child(reflected)
		reflected.current=true
	var width:=480 if level==2 else (224 if g.compact_gpu else 320)
	if economy==1: width=roundi(width*0.65)
	var viewport:Vector2=g.get_viewport().get_visible_rect().size
	mirror.size=Vector2i(width,maxi(64,roundi(width*viewport.y/maxf(1,viewport.x))))
	reflected.far=78 if economy==1 else 156 if level==2 else 112
	Batch.material("road").set_shader_parameter("reflection",mirror.get_texture())

func reflected_view(g):
	var t:Transform3D=g.camera.global_transform
	# Reflect across the local road tangent, including bridge gradients.
	var deck:Transform3D=g.route.pose(g.s)
	var n:=deck.basis.y
	t.origin-=2.0*n*(t.origin-deck.origin).dot(n)
	t.basis=Basis(t.basis.x.bounce(n),-t.basis.y.bounce(n),t.basis.z.bounce(n))
	reflected.global_transform=t
	reflected.fov=g.camera.fov
	# Keep the last rendered projection for moving cameras between refreshes.
	var vp:=reflected.get_camera_projection()*Projection(t.affine_inverse())
	Batch.material("road").set_shader_parameter("last_projection",vp)
	# The mirror excludes the asphalt, water and all mirror surfaces.
	mirror.render_target_update_mode=SubViewport.UPDATE_DISABLED
	mirror.render_target_update_mode=SubViewport.UPDATE_ONCE
	Batch.material("road").set_shader_parameter("planar",true)
	last_view=g.camera.view
	last_rear=g.camera.rear

func tick(g,dt:float):
	if not overlay: return
	measure(g)
	var w=g.weather
	if mirror:
		mirror_clock-=dt
		if mirror_clock<=0 or g.camera.view!=last_view or g.camera.rear!=last_rear:
			mirror_clock=0.20 if economy==1 else 0.05 if level==2 else (0.145 if g.compact_gpu else 0.091)
			reflected_view(g)
	if w.mode==1 and level>0:
		var p:Vector3=g.camera.global_position+w.sun.global_basis.z*100
		var screen:=Vector2(-2,-2)
		if not g.camera.is_position_behind(p):
			screen=g.camera.unproject_position(p)/g.get_viewport().get_visible_rect().size
		grade.set_shader_parameter("sun_pos",screen)
	for cone in cones:
		cone.visible=economy<2 and level>0 and g.bus.lamps>0 and g.camera.view not in [1,3,6] and not g.camera.rear
	spot_clock-=dt
	if spot_clock>0: return
	spot_clock=0.26
	for i in 2:
		var spot:=spots[i]
		var at:float=floorf((g.s+9)/40)*40+i*40
		var use:bool=level>0 and w.mode!=0 and at<g.route.length and at>=0 and (level==2 or i==0)
		if use and g.route.west:
			use=g.route.limits[g.route.index(at)]<14 and g.route.has_divider(at) and not g.route.river(at) and not g.route.lines.near_gate(at,58)
		spot.visible=use
		if not use: continue
		spot.shadow_enabled=i==0 and (level==2 or (not g.compact_gpu and w.mode in [2,3]))
		spot.shadow_opacity=0.66
		spot.global_position=g.route.pose(at,g.route.half(at)-2.65+g.route.inner(at))*Vector3.UP*8.21

func _exit_tree():
	if mirror:
		var road:=Batch.material("road")
		road.set_shader_parameter("reflection",null)
		road.set_shader_parameter("planar",false)
