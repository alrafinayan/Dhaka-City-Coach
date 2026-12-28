extends SceneTree
const Road=preload("res://scripts/route.gd")
const Junction=preload("res://scripts/interchange.gd")
func _initialize(): exercise.call_deferred()

func exercise():
	var sites:=0
	for coast in [false,true]:
		for inbound in [false,true]:
			var r:=Road.new(true,coast,inbound)
			for raw in (Junction.COAST if coast else Junction.WEST):
				var ref:=r.station(raw)
				assert(Junction.nearest(r,ref,1)==ref)
				var j:=Junction.new()
				j.setup(r,ref)
				assert(j.path.size()==204)
				for i in j.path.size():
					var gap:=j.path[i].distance_to(j.path[(i+1)%j.path.size()])
					assert(gap>1.0 and gap<13.0)
				for u in range(-56,57,4):
					assert(absf(r.half(ref+u)-3.55)<0.01)
					assert(r.inner(ref+u)<0.001 and r.verge(ref+u)<0.001)
					assert(r.center(ref+u).y>4.4 and r.has_divider(ref+u))
					if abs(u)<=9: assert(r.center(ref+u).y>4.84)
				sites+=1
	print("Deck alignment, feeder continuity and lower crossing clearance on ",sites," directional approaches")
	var g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.set_process(false)
	g.action("Routes")
	for i in 3: await process_frame
	assert(g.hud.zones.has("Flyover"))
	g.action("Flyover")
	var ramp=g.traffic.ramp
	assert(g.camera.view==8 and g.route.coast and not g.paused)
	g.set_weather(0)
	for level in 3:
		g._physics_process(0.033)
		g._process(0.033)
		assert(g.camera.global_transform.is_finite())
		assert(g.camera.is_position_in_frustum(g.bus.position+1.8*Vector3.UP))
		assert(ramp.count==[24,39,44][g.optics.level])
		assert(g.stream.active.size()<=5)
		var p=ramp.sample_path(0)
		assert(p.distance_to(ramp.sample_path(0.5))>4)
		for bank in ramp.groups:
			assert(bank.multimesh.visible_instance_count<=bank.multimesh.instance_count)
		for mode in 5:
			g.action("Weather")
			g._physics_process(0.033)
			if mode==3:
				assert(g.weather.mode==4 and g.bus.lamps==1 and not g.bus.wiping)
				assert(g.stream.night and ramp.beams>10)
				g.camera.change(1)
				for wide in [true,false]:
					g.camera.wide=wide
					g.hud.queue_redraw()
					await process_frame
				g.camera.change(8)
		assert(g.weather.mode==0)
		g.action("Quality")
	for step in 450:
		g._physics_process(1.0/30)
		assert(g.traffic.hit==0 and g.damage==0)
	g.action("Camera")
	assert(g.camera.view==0)
	for d in [420,175,0,-175,-420]:
		g.s=Junction.DEMO+d
		g.stream.update_window(g.s,true)
		g._physics_process(0.033)
		assert(g.stream.active.size()<=5)
		if d==0: assert(ramp.count>0)
		if abs(d)>400: assert(ramp.count==0)
	g.action("Dhaka")
	g._physics_process(0.033)
	assert(not ramp.visible and not g.stream.junction and not ramp.layout)
	g.queue_free()
	for i in 7: await process_frame
	print("FLYOVER PASSED")
	quit()
