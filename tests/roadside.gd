extends SceneTree
func _initialize(): run.call_deferred()

func run():
	var g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	for key in ["WestRest","CoastRest"]:
		g.action(key)
		assert(g.route.plazas.size()==(6 if key=="WestRest" else 7))
		var rest=g.roadside
		g.action("Hotel")
		assert(rest.activity=="")
		g.s=g.route.plazas[0]
		g.reset_bus()
		g.x=-g.route.half(g.s)-3
		g.action("Hotel")
		assert(g.bus.door_open and rest.time_left==7)
		g.controls.accel=true
		for i in 180: g.drive(1.0/30)
		assert(g.speed==0)
		g.controls.accel=false
		for i in 35: g.drive(1.0/30)
		assert(g.fare==150 and rest.rested==1 and not g.bus.door_open)
		g.action("Hotel")
		assert(rest.activity=="")
		g.fare=9000
		g.action("Diesel")
		for i in 121: g.drive(1.0/30)
		assert(g.fare==2000 and rest.fuel==180)
		rest.fuel=0
		g.action("Reserve")
		rest.tick(g,5.1,0)
		assert(rest.fuel==30 and g.fare==0)
		print(key," meal, single bonus, diesel and rescue passed")
	g.depart(true,143000)
	var traffic=g.traffic
	traffic.clear()
	traffic.spawn_timer=99
	var car=traffic.fleet[1]
	car.enabled=true
	car.scan_in=0 # Rescan this route on first tick, as spawn() does for pooled vehicles.
	car.acceleration=0
	car.speed=13.8 # below the upcoming 50 km/h limit
	car.cruise=15
	car.dir=-1
	car.lane=0
	car.target=0
	car.s=g.s+62
	car.x=g.route.lane(car.s,0,-1)
	traffic.active.append(car)
	traffic.tick(0.1,1,g.s,g.x,14,0)
	assert(car.speed>=13.8)
	for i in 8: traffic.tick(0.1,i*0.1+2,g.s,car.x,14,0)
	assert(car.speed<10 and car.tail.visible)
	print("Oncoming traffic slowed to ",car.speed," m/s")
	# At the nose of a turning coach, lane coordinates alone imply a
	# collision even though the rendered bodies diverge.
	var rival=traffic.fleet[0]
	traffic.coach_frame=Transform3D.IDENTITY.rotated_local(Vector3.UP,0.18)
	rival.transform=Transform3D(Basis(Vector3.UP,PI),Vector3(2.30,0,-rival.length*0.5-3.9))
	assert(traffic.body_contact(rival)==Vector2.ZERO)
	traffic.coach_frame=Transform3D.IDENTITY
	assert(traffic.body_contact(rival)!=Vector2.ZERO)
	rival.position=Vector3(1.29+rival.width*0.5+0.03,0,0)
	assert(traffic.body_contact(rival)==Vector2.ZERO)
	rival.position.x-=0.32
	assert(traffic.body_contact(rival)!=Vector2.ZERO)
	print("Turning clearance, parallel near miss and actual impacts passed")
	for side in [-1,1]:
		g.depart(true,143000)
		g.speed=12
		g.controls.turn=side
		g.controls.accel=true
		for j in 220: g.drive(0.025)
		if side<0: assert(g.x< -g.route.half(g.s))
		else: assert(g.x>3*g.route.half(g.s)+g.route.median(g.s))
		print(side," ",g.speed," ",g.x)
		assert(g.speed<10)
	g.depart(true,51000)
	g.controls.accel=true
	var peak := 0.0
	for i in 3600:
		g.drive(0.025)
		peak=maxf(peak,g.speed)
	print("Peak km/h ",peak*3.6)
	assert(absf(peak*3.6-200)<0.1 and g.ride.gear==9)
	assert(g.roadside.fuel<110)
	g.action("Coast")
	g.depart(true,g.route.stops[-1].s-9500,true)
	traffic.clear()
	traffic.spawn_timer=99
	rival.s=g.s+2
	rival.dir=-1
	rival.speed=0
	rival.lane=0
	rival.target=0
	rival.enabled=true
	rival.x=g.route.lane(rival.s,0,-1)
	traffic.active.append(rival)
	var lateral=rival.x-2.72
	for i in 10:
		traffic.tick(0.025,i*0.025,g.s,lateral,5,0)
		assert(traffic.hit==0)
	traffic.tick(0.025,0.3,g.s,rival.x-2.0,5,0)
	assert(traffic.hit>0)
	print("Inani approach 9.5 km out, coach clearance and contact passed")
	g.queue_free()
	for j in 12: await process_frame
	print("ROADSIDE PASSED")
	quit()
