extends SceneTree
func _initialize():run.call_deferred()
func run():
	var g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.depart(false,3500)
	for limit in [30,60,90]:
		g.action("FrameRate")
		assert(g.fps_lock==limit and Engine.max_fps==limit)
		g.action("Quality")
		assert(Engine.max_fps==limit)
	g.protect()
	assert(Engine.max_fps==90)
	var store=g.checkpoint
	store.prefix="user://upgrade_test_"+str(Time.get_ticks_usec())
	store.enabled=true
	g.crash(14,1,5.1)
	var dents=g.bus.dents
	for i in 7: dents.impact(g.bus,11+i,-1 if i%2 else 1,0)
	dents.impact(g.bus,15,0,-5.1)
	assert(dents.hits.size()==6)
	assert(dents.hits.any(func(h):return h[2]>4.3))
	assert(dents.hits.any(func(h):return h[2]<-4.3))
	assert(dents.hits.any(func(h):return h[1]<0 and absf(h[2])<4))
	assert(store.save(g))
	g.fps_lock=0
	g.apply_frame_limit()
	dents.restore(g.bus,[])
	assert(store.restore(g))
	assert(Engine.max_fps==90 and g.fps_lock==90 and dents.hits.size()==6)
	assert(is_instance_valid(dents.fracture))
	for i in 2:
		var path=store.prefix+str(i)+".json"
		if FileAccess.file_exists(path): DirAccess.remove_absolute(path)
	var station=load("res://scripts/station.gd")
	for pair in [["north",56],["north-back",61],["airport",62],["airport-back",68],["savar",69],["savar-back",73]]:
		var r=load("res://scripts/route.gd").new(false,false,false,pair[0])
		assert(station.place_id(r,r.stops[0].s)==pair[1])
		var streets=load("res://scripts/streets.gd").new()
		streets.reserve_road(r,200,400)
		for i in range(200,400,5): assert(not streets.clear_of_road(r.center(i),4.0))
	g.queue_free()
	for j in 4:await process_frame
	print("CAB AND ROAD PASSED")
	quit()
