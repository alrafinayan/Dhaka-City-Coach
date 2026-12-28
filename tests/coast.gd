extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.set_process(false)
	g.action("Coast")
	var road=g.route
	assert(road.coast and road.length>406000 and road.stops.size()==19)
	for s in range(0,int(road.length),20):
		assert(road.pose(s).is_finite() and road.center(s).distance_to(road.center(s+5))>1.0)
	for key in ["Chattogram","Beach","Marine"]:
		g.action(key)
		assert(g.route==road and g.s>230000)
		g._physics_process(0.025)
		if key=="Marine":
			assert(g.stream.active[g.stream.current].get_node("ocean").mesh!=null)
			assert(g.route.pose(g.s).basis.x.x<0)
	g.action("Restart")
	assert(g.route.coast and g.s==18)
	g.depart(true,105280,true)
	g.speed=16
	for i in 80: g.drive(0.025)
	assert(g.s>105300 and not g.toll.visible)
	g.action("Chattogram")
	var ai=g.traffic
	ai.clear()
	ai.spawn_timer=9999
	var car=ai.fleet[1]
	car.enabled=true
	car.s=g.s-5.3-car.length/2-1.8
	car.lane=0
	car.target=1
	car.dir=1
	car.x=road.lane(car.s,0)
	car.speed=0
	car.cruise=12
	car.warning=0
	var x0=car.x
	var s0=car.s
	ai.active.append(car)
	for i in 850:
		ai.tick(0.03,i*0.03,g.s,x0,0,0)
		assert(car.enabled and car.x==x0 and car.s==s0)
	ai.tick(0.1,26,g.s+40,x0,8,0)
	assert(car.s>s0)
	print("Stationary queue held for 25.5 seconds and restarted")
	var store=g.checkpoint
	store.prefix="user://coast_test_%d_"%OS.get_process_id()
	store.enabled=true
	store.save(g)
	g.switch_map(true)
	assert(store.restore(g) and g.route.coast and g.s==233130)
	store.enabled=false
	DirAccess.remove_absolute(store.prefix+"1.json")
	g.action("Coast")
	for stop in g.route.stops:
		g.s=stop.s-88
		g.reset_bus()
		g._physics_process(0.025)
		assert(g.sound.voices.Caller.stream.resource_path.contains("coast"))
		g.s=stop.s
		g.x=g.route.lane(g.s,0)
		g.bus.door_open=true
		g.bus.door_slide=1
		g.service(3.6)
		assert(g.stream.active.size()<=5)
	assert(g.served==19 and g.complete)
	g.action("Jamuna")
	assert(g.route.west and not g.route.coast)
	g.queue_free()
	for i in 12: await process_frame
	print("COAST PASSED")
	quit()
