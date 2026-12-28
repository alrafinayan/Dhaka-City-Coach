extends SceneTree
const Finishes=preload("res://scripts/finishes.gd")
func _initialize(): run.call_deferred()

func run():
	var g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.set_process(false)
	g.depart(false,3500)
	var w=g.weather
	var road=Finishes.get_surface("road")
	var rubber=Finishes.get_surface("rubber")
	var glass=Finishes.get_surface("glazing")
	assert(g.bus.wheels.size()==4 and g.bus.wheels[0].get_child(0).mesh.material==rubber)
	for tex in [Finishes.DAY,Finishes.NIGHT]:
		var im=tex.get_image()
		assert(im.get_width()==512 and im.get_height()==256 and im.has_mipmaps())
		var peak:=0.0
		for x in im.get_width():
			for y in im.get_height(): peak=maxf(peak,im.get_pixel(x,y).get_luminance())
		print("Radiance peak ",peak)
		assert(peak>1.0)
	for level in [1,2,0,1]:
		if level!=1 or g.optics.level==0: g.action("Quality")
		assert(g.optics.level==level)
		assert(w.spray.multimesh.visible_instance_count==(440 if level==2 else 220))
		var view=g.camera.view
		for mode in [2,3,0,1,4]:
			g.set_weather(mode)
			assert(w.rain.emitting==(mode==3) and g.bus.wiping==(mode==3))
			assert(glass.get_shader_parameter("radiance_map") == (Finishes.NIGHT if mode in [2,3] else Finishes.DAY))
			assert(road.get_shader_parameter("wet")==(mode in [2,3]))
			assert(road.get_shader_parameter("rain")==(mode==3))
			assert(rubber.get_shader_parameter("wet")==(mode==3))
			for speed in [0.0,0.25,14.0,-3.0,51.0]:
				g.speed=speed
				g.place()
				assert(w.spray.visible==(mode==3 and absf(speed)>0.4))
				if w.spray.visible:
					assert(w.water.get_shader_parameter("reverse")==signf(speed))
					assert(w.spray.global_position.is_equal_approx(g.bus.ground.global_position))
					assert(w.water.get_shader_parameter("motion")<=1.5)
			assert(g.camera.view==view and g.s==3500)
	g.queue_free()
	for i in 6: await process_frame
	print("MONSOON PASSED")
	quit()
