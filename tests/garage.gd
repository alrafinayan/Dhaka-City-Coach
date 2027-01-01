extends SceneTree
func _initialize(): run.call_deferred()

func run():
	var g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.set_process(false)
	for key in ["Dhaka","Chapai","CoxHome"]:
		g.action(key)
		assert(not g.route.plazas.is_empty())
		g.s=g.route.stops[0].s
		g.reset_bus()
		for j in 265: g._physics_process(0.025)
		print(key," automatic passengers ",g.passengers," fare ",g.fare)
		assert(g.passengers>0 and g.fare>g.stop_bonus and g.next==1)
		var subtotal=g.fare
		g.service(1.0)
		assert(g.fare==subtotal)
		g.bus.door_open=false
		g.crash(2,0.4,5)
		assert(g.damage>0 and not is_instance_valid(g.bus.dents.fracture))
		g.penalty_delay=0
		g.crash(17,0.6,5)
		assert(is_instance_valid(g.bus.dents.fracture))
		var booked=g.bus.dents.hits.duplicate(true)
		g.bus.dents.restore(g.bus,[])
		g.bus.dents.restore(g.bus,booked)
		assert(g.bus.dents.hits.size()==2)
		g.action("Repair")
		assert(g.roadside.time_left==0)
		g.s=g.route.plazas[0]-(32 if g.route.west else 0)
		g.x=-g.route.half(g.s)-3.32
		g.speed=0
		g.fare=0
		g.action("Repair")
		assert(g.roadside.time_left==0 and g.damage>0)
		g.fare=800
		var expected=800-g.damage*5
		g.action("Repair")
		assert(g.roadside.time_left>=4)
		g.roadside.tick(g,11,0)
		assert(g.fare==expected)
		g.roadside.tick(g,1,0)
		assert(g.fare==expected)
		assert(g.damage==0 and g.bus.dents.hits.is_empty() and not is_instance_valid(g.bus.dents.fracture))
	var c=g.controls
	c.mode=0
	for key in ["Wheel","CabWheel"]:
		c.reset()
		var pos=c.wheel_pos if key=="Wheel" else c.cab_pos
		c.grab(7,key,pos+Vector2.RIGHT*60)
		c.drag(7,pos+Vector2.DOWN*60,Vector2.ZERO)
		c.tick(0.08,12)
		var angle=c.turn
		c.held.erase(7)
		for i in 100: c.tick(0.03,12)
		assert(angle>0 and c.turn==angle)
	g.action("Chapai")
	g.traffic.player_s=73240
	g.traffic.pedestrians(0,0.1)
	assert(g.traffic.walkers.is_empty())
	print("GARAGE PASSED")
	g.queue_free()
	await process_frame
	quit()
