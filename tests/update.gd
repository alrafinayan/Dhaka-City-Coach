extends SceneTree

func _initialize(): run.call_deferred()

func run():
	var g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.set_process(false)
	g.action("RailRun")
	g.clock=11.0
	var line=g.route.lines
	line.advance(g,0)
	g.railway.tick(g)
	assert(line.closed and not line.active.is_empty())
	assert(g.railway.cars[0].visible and g.railway.barriers[0][0][0].visible)
	var crossing:float=line.active.s
	g.traffic.tick(0,0,g.s,g.x,0,0)
	for v in g.traffic.active:
		assert(absf(v.s-crossing)>line.STOP+v.length*0.5)
	g.traffic.clear()
	g.controls.accel=true
	g.speed=21
	for j in 210: g.drive(1.0/30)
	assert(g.speed==0 and absf(crossing-g.s-line.STOP-line.COACH_BUFFER)<0.2)
	g.clock=23
	line.advance(g,0)
	assert(not line.closed)
	for j in 90: g.drive(1.0/30)
	assert(g.speed>0.5)
	print("Train passed, coach held behind barrier and released")
	for coast in [false,true]:
		for back in [false,true]:
			g.depart(true,80,coast,back)
			line=g.route.lines
			line.advance(g,0)
			g.railway.tick(g)
			assert(not g.railway.visible)
			assert(line.sites.size()==(4 if coast else 2))
			assert(not line.stretches.is_empty())
			for site in line.sites:
				g.s=site.s-90
				g.reset_bus()
				line.reset(true)
				g.clock=11.5
				line.advance(g,0)
				g.railway.tick(g)
				assert(g.railway.cars[0].visible and line.closed)
				assert(is_equal_approx(line.room(site.s+90,-1,5.5),57.5))
				assert(is_equal_approx(line.room(g.s,1,5.5),57.5))
			var section=line.stretches[0]
			g.s=section.start+215
			g.reset_bus()
			g.clock=215.0/19
			line.advance(g,0)
			g.railway.tick(g)
			assert(g.railway.cars[0].visible)
	print("Both directions passed for 6 crossings and parallel track")
	g.depart(false,125)
	g.action("Missions")
	assert(g.paused and g.missions.opened)
	g.action("Pause")
	assert(not g.paused and not g.missions.opened)
	g.missions.boarding(g,true,true,8)
	g.missions.boarding(g,false,true,10)
	g.missions.boarding(g,false,true,7)
	g.missions.add(g,3,1900)
	g.missions.fault()
	assert(g.missions.count()==3 and g.missions.values[3]==0 and g.fare==450)
	g.missions.add(g,3,2001)
	assert(g.fare==700)
	var store=preload("res://scripts/trip_store.gd").new()
	store.prefix="user://mission-test-%d-"%Time.get_ticks_usec()
	store.enabled=true
	assert(store.save(g))
	g.depart(false,100)
	assert(g.missions.count()==0 and g.fare==0)
	assert(store.restore(g))
	g.missions.boarding(g,true,true,8)
	g.missions.add(g,3,3000)
	assert(g.fare==700 and g.missions.count()==4)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(store.prefix+"1.json"))
	g.queue_free()
	for j in 5: await process_frame
	print("MISSIONS AND RAIL PASSED")
	quit()
