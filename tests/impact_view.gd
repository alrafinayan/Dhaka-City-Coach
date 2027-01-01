extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.set_process(false)
	for west in [false,true,false]:
		g.depart(west,3500)
		assert(g.bus.cabin.tour_bus.visible==west)
		assert(g.bus.cabin.local_bus.visible!=west)
	for mode in g.camera.MODES.size():
		g.camera.change(mode)
		g.penalty_delay=0
		g.crash(3,-1,4.7)
		assert(g.camera.inspect_left>0 and g.camera.added_damage==6)
		g.camera.tick(.05,g.bus,g.controls,0)
		var t=g.camera.inspect_left
		g.camera.show_hit(1,-5,7)
		assert(g.camera.hit_side<0 and g.camera.inspect_left==t)
		for i in 46: g.camera.tick(.05,g.bus,g.controls,0)
		assert(g.camera.inspect_left==0 and g.camera.view==mode and g.camera.global_position.is_finite())
	g.queue_free()
	for i in 5: await process_frame
	print("IMPACT VIEWS PASSED")
	quit()
