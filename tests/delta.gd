extends SceneTree
func _initialize(): run.call_deferred()
func run():
	var g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.action("Chapai")
	for i in 5: g.action("Livery")
	assert(g.bus.skin==6 and g.bus.paint.has_node("delta"))
	for id in [7,8]:
		g.action("Livery")
		assert(g.bus.skin==id and g.bus.paint.has_node("local"))
	g.controls.turn=0.25
	assert(g.controls.road_input(30)<g.controls.road_input(3))
	g.controls.turn=1.0
	assert(g.controls.road_input(30)==1.0)
	g.controls.reset()
	for id in [9,10,11]:
		g.action("Livery")
		assert(g.bus.skin==id and g.bus.paint.has_node("district"))
		assert(g.bus.paint.get_node("district").material_override.get_shader_parameter("albedo_tex").get_width()==1024)
		assert(g.bus.wheels.size()==4 and g.bus.glass.size()==2)
	g.action("Livery")
	assert(g.bus.skin==0)
	var s=g.sound
	assert(s.voices.Air.stream.resource_path.ends_with("express.wav"))
	s.cabin(1,0,0.1,false,true,5)
	assert(s.voices.Rider.stream.resource_path.ends_with("rider3.wav"))
	s.cabin(2,0,0.1,false,false,39)
	assert(s.voices.Rider.stream.resource_path.ends_with("rider0.wav"))
	s.cabin(3,0,0.1,false,false,21)
	assert(s.voices.Rider.stream.resource_path.ends_with("rider4.wav"))
	s.cabin(5,160,0,false,false,8)
	s.voices.Caller.stop()
	s.cabin(5,41,0,false,false,8)
	assert(s.last_request==5 and s.voices.Rider.stream.resource_path.ends_with("rider2.wav"))
	s.voices.Rider.stop()
	s.cabin(5,33,0,false,false,8)
	assert(not s.voices.Rider.playing)
	g.queue_free()
	for i in 5: await process_frame
	print("DELTA PASSED")
	quit()
