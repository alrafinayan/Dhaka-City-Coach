extends SceneTree

func _initialize(): run.call_deferred()

func tap(h,at):
	var ev=InputEventScreenTouch.new()
	ev.position=at
	ev.index=7
	ev.pressed=true
	h._input(ev)
	ev.pressed=false
	h._input(ev)

func run():
	var g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	var h=g.hud
	for key in ["Dhaka","Rajshahi","Chattogram"]:
		g.action(key)
		for i in 4: await process_frame
		var initial=g.s
		tap(h,h.zones.Map.get_center())
		assert(g.paused and g.map_open)
		g._physics_process(0.7)
		assert(g.s==initial)
		for i in 4: await process_frame
		var chart=h.trip_map
		assert(chart.here.distance_to(chart.project(g.s))<0.1)
		assert(chart.line.size()==902)
		for st in g.route.stops:
			assert(Rect2(16,82,606,514).has_point(chart.project(st.s)))
		assert(chart.pins.size()==g.route.plazas.size())
		assert(chart.selected==g.route.next_service(g.s))
		for i in chart.pins.size():
			var pin=chart.pins[i]
			assert(Rect2(42,108,554,464).has_point(pin))
			for j in i: assert(pin.distance_to(chart.pins[j])>52)
			if i!=chart.selected:
				tap(h,pin+(h.ws-Vector2(1070,634))/2)
				assert(g.map_open and chart.selected==i)
			var delta=g.route.plazas[i]-g.s
			assert(chart.service_distance(g.s)==chart.distance_label(absf(delta))+(" ahead" if delta>0 else " behind"))
		tap(h,h.zones.Map.get_center())
		assert(not g.paused and not g.map_open)
	for key in ["WestRest","CoastRest"]:
		g.action(key)
		h.trip_map.prepare(g)
		assert(h.trip_map.service_distance(g.s)=="160 m ahead")
		for i in g.route.plazas.size():
			g.s=g.route.plazas[i]+15
			h.trip_map.prepare(g)
			assert(h.trip_map.selected==i and h.trip_map.service_distance(g.s).begins_with("Here"))
			g.s+=11
			h.trip_map.prepare(g)
			assert(h.trip_map.selected==(i+1 if i+1<g.route.plazas.size() else -1))
		assert(h.trip_map.service_distance(g.s).begins_with("No more"))
	print("13 hotel and diesel pins, marker taps, distances and passed bays verified")
	g.action("Chattogram")
	print("Three routes, stops, location and pause passed")
	g.camera.change(1)
	for i in 4: await process_frame
	tap(h,h.size*Vector2(850.0/1280,520.0/720))
	assert(g.map_open)
	g.action("Pause")
	for i in 4: await process_frame
	tap(h,h.zones.Cinema.get_center())
	assert(g.camera.view==7)
	var shots={}
	for j in 670:
		g.camera.tick(0.05,g.bus,g.controls,10)
		shots[floori(g.camera.film_time/5.4)]=true
		assert(g.camera.global_transform.is_finite())
		if not g.camera.is_position_in_frustum(g.bus.position+Vector3.UP*1.8): print("Framing failed ",j," ",g.camera.film_time," ",g.camera.to_local(g.bus.position+Vector3.UP*1.8))
		assert(g.camera.is_position_in_frustum(g.bus.position+Vector3.UP*1.8))
	assert(shots.size()==6 and g.camera.film_time<2)
	g.action("Cinema")
	assert(g.camera.view==1)
	print("Dashboard, six shots, loop and previous view passed")
	var ai=g.traffic
	ai.clear()
	g.stream.update_window(g.s,true)
	ai.spawn_timer=99
	var car=ai.fleet[1]
	car.s=g.s+302
	car.lane=0
	car.target=0
	car.dir=-1
	car.x=g.route.lane(car.s,0,-1)
	car.enabled=true
	car.cruise=12
	car.speed=11
	ai.active.append(car)
	ai.tick(0.03,2,g.s,g.x,12,0)
	h.queue_redraw()
	for i in 3: await process_frame
	assert(car.visible and car.enabled and absf(h.wide.nearest_oncoming-302)<1)
	var inv: Transform3D=g.route.pose(g.s).affine_inverse()
	var origin: Vector2=h.zones.Map.position+Vector2(116,142)
	assert(h.zones.Map.has_point(h.wide.point(g,origin,inv,350,car.x)))
	print("302 m oncoming vehicle and 350 m radar passed")
	var sky=g.airspace
	for i in 3:
		sky.launch(i,g.route.pose(g.s),9)
		var start=sky.models[i].position
		sky.tick(0.1,g)
		await physics_frame
		await physics_frame
		assert(sky.audio.stream==sky.sounds[i] and sky.audio.playing)
		g.action("Pause")
		assert(sky.audio.stream_paused)
		g.action("Pause")
		sky.tick(2,g)
		assert(sky.audio.volume_db> -40 and start.distance_to(sky.models[i].position)>20)
		sky.tick(20,g)
		assert(sky.kind==-1 and not sky.audio.playing)
	print("Plane, helicopter, flock, audio and pause passed")
	g.queue_free()
	for j in 12: await process_frame
	print("FEATURES PASSED")
	quit()
