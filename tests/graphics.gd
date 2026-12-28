extends SceneTree
func _initialize(): run.call_deferred()

func run():
	var g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.set_process(false)
	g.depart(false,10300)
	g.stream.update_window(g.s,true)
	assert(g.optics.level==1)
	var total:=0
	var types:={}
	for chunk in g.stream.active.values():
		for node in chunk.get_children():
			if node is MultiMeshInstance3D and node.multimesh:
				types[node.name]=true
				total+=node.multimesh.instance_count
	assert(total>400 and types.has("kerb") and types.has("grove") and types.has("tower") and types.has("heritage") and types.has("parking"))
	assert(types.has("cones") and types.has("shutter") and types.has("shaft"))
	g.set_weather(3)
	for step in [1,2]:
		for i in 2: g.optics.feedback(g,21.0)
		assert(g.optics.economy==step and g.optics.level==1 and not g.protection)
		for chunk in g.stream.active.values():
			var beam=chunk.get_node_or_null("shaft")
			if beam and beam.multimesh: assert(beam.visible==(step==1))
	for step in [1,0]:
		for i in 15: g.optics.feedback(g,30.0)
		assert(g.optics.economy==step and g.optics.level==1)
	assert(g.s==10300 and g.weather.mode==3)
	print("Adaptive effects reduction and recovery passed")
	print("Instances ",total," in ",g.stream.active.size()," chunks ",types.keys())
	for level in [2,0,1]:
		g.action("Quality")
		assert(g.optics.level==level and g.stream.level==level)
		for mode in 4:
			g.set_weather(mode)
			assert(g.weather.sun.shadow_enabled==(level>0 and mode!=2))
			assert(g.s==10300)
	g.depart(false,3500)
	g.metro.update_train(g,0.2)
	assert(g.metro.visible and g.metro.multimesh.visible_instance_count==5)
	for start in [2400,2860,6310,14400,14900]:
		g.stream.update_window(start,true)
		assert(g.stream.active.size()<=5)
	for at in [1900,267000,273700,293000,385000]:
		g.depart(true,at,at>300000)
		g.stream.update_window(at,true)
		g.metro.update_train(g,0.1)
		assert(not g.metro.visible)
	g.queue_free()
	for i in 6: await process_frame
	print("GRAPHICS PASSED")
	quit()
