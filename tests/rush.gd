extends SceneTree

func _initialize(): run.call_deferred()
func run():
	var guard=load("res://scripts/session_guard.gd").new()
	guard.enabled=true
	guard.path="user://session_%d"%OS.get_process_id()
	guard.begin()
	assert(guard.conservative("Pixel 3 XL",0))
	assert(guard.conservative("Other",4*1024*1024*1024))
	assert(not guard.conservative("Other",8*1024*1024*1024))
	guard.mark("driving")
	var restart=guard.get_script().new()
	restart.path=guard.path
	restart.enabled=true
	restart.begin()
	assert(restart.last=="driving" and restart.conservative("Other",0))
	restart.mark("closed")
	DirAccess.remove_absolute(guard.path)
	var g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.set_process(false)
	g.protect()
	g.action("Routes")
	for i in 3: await process_frame
	assert(g.hud.zones.has("Rush"))
	g.action("Rush")
	assert(g.camera.wide and g.camera.view==1 and not g.paused)
	assert(g.stream.safe and g.traffic.safe)
	var waiting=[]
	var lanes={}
	var at=11000.18
	for tick in 660:
		g._physics_process(1.0/30)
		if tick==0:
			assert(g.route.red(at,g.clock))
			assert(g.traffic.queue_ahead>=10)
			for car in g.traffic.active:
				if car.dir>0 and car.s>g.s and car.s<at:
					lanes[car.lane]=true
					waiting.append(car)
			assert(lanes.size()==3)
		if tick<298:
			for car in waiting: assert(car.s+car.length*0.5<=at)
		assert(g.traffic.active.size()<=19 and g.damage==0)
		if tick%30==0: await process_frame
	var passed:=0
	for car in waiting:
		if car.s>at: passed+=1
	assert(passed>=6)
	print("Gulistan green light cleared ",passed," vehicles across ",lanes.size()," lanes")
	for n in [2,42,0,13,36,24,1]:
		g.bus.people(n,0)
		var count:=0
		for group in g.bus.cabin.riders: count+=group.multimesh.visible_instance_count
		assert(count==n and g.bus.cabin.riders.size()==6)
	g.action("Quality")
	assert(g.reduced and not g.protection and Engine.max_fps==30)
	g.queue_free()
	for i in 12: await process_frame
	print("RUSH PASSED")
	quit()
