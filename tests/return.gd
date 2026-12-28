extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	for coast in [false,true]:
		var out="Coast" if coast else "Chapai"
		g.action(out)
		var original=g.route
		g.action("Routes")
		g.action("CoxHome" if coast else "ChapaiHome")
		g.action("Restart")
		var road=g.route
		assert(road.inbound and not g.paused and road.coast==coast)
		assert(road.stops.size()==(16 if coast else 14))
		assert(road.stops[-1].name==("Jatrabari" if coast else "Gabtoli"))
		for s in range(0,int(road.length),200):
			assert(road.center(s).distance_to(original.center(road.station(s)))<0.1)
			assert(road.river(s)==original.river(road.station(s)))
			assert(road.pose(s).basis.z.dot(original.pose(road.station(s)).basis.z)<-0.99)
		for i in road.plazas.size():
			assert(fmod(road.plazas[i],20)==0)
			assert(road.next_service(road.plazas[i])==i and road.bay_width(road.plazas[i])>6)
		if not coast:
			assert(fmod(road.toll_at,20)==0)
			g.depart(true,road.toll_at-13,false,true)
			assert(g.toll.payable(g))
			g.action("Toll")
			assert(g.toll.paid)
		g.depart(true,500,coast,true)
		g.checkpoint.enabled=true
		g.checkpoint.prefix="user://test-return-%d-"%OS.get_process_id()
		g.checkpoint.save(g)
		g.checkpoint.enabled=false
		g.action(out)
		g.checkpoint.enabled=true
		assert(g.checkpoint.restore(g) and g.route.inbound and g.s==500)
		assert(g.route.coast==coast)
		for slot in 2:
			var file="%s%d.json"%[g.checkpoint.prefix,slot]
			if FileAccess.file_exists(file): DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
		g.checkpoint.enabled=false
		g.action("Restart")
		g.action("Map")
		assert(g.hud.trip_map.upcoming==0)
		g.action("Map")
		for i in road.stops.size():
			var stop=road.stops[i]
			var id=road.stops.size()-1-i
			assert(stop.name==original.stops[id].name)
			g.s=maxf(18,stop.s-80)
			g.reset_bus()
			g._physics_process(0.025)
			assert(g.sound.voices.Caller.stream.resource_path.contains(("coast%02d" if coast else "west%02d")%id))
			g.s=stop.s
			# Clear vehicles before teleporting into the boarding zone.
			g.traffic.clear()
			print(stop.name, " ",g.next," ",g.s," ",g.sound.voices.Caller.stream.resource_path)
			g.x=road.lane(stop.s,0)
			g.action("Door")
			for j in 175: g._physics_process(0.025)
			if not g.complete: g.action("Door")
			assert(g.served==i+1)
		assert(g.complete)
		print(road.stops[0].name," to ",road.stops[-1].name," served ",g.served)
		g.action(out)
		assert(not g.route.inbound and not g.complete)
	g.queue_free()
	for i in 5: await process_frame
	print("RETURN PASSED")
	quit()
