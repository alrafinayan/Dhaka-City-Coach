extends SceneTree

func _initialize():
	run.call_deferred()

func prepare(ai, slot, at, lane, speed):
	var c=ai.fleet[slot]
	c.s=at
	c.lane=lane
	c.target=lane
	c.dir=1
	c.x=ai.route.lane(at,lane)
	c.speed=speed
	c.cruise=21
	c.rethink=0
	c.warning=0
	c.acceleration=0
	c.scan_in=0
	c.dwell=0
	c.brake_time=0
	c.patience=0.5
	c.enabled=true
	ai.active.append(c)
	return c

func run():
	var g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.set_process(false)
	g.action("WestRest")
	var ai=g.traffic
	var at=1900
	while at<30000 and (g.route.lanes(at)<2 or g.route.lanes(at+100)<2 or g.route.limits[g.route.index(at)]<15):
		at+=100
	assert(at<30000)
	g.depart(true,at)
	ai.clear()
	ai.spawn_timer=999
	ai.pace=1
	var car=prepare(ai,1,at,0,12)
	var truck=prepare(ai,6,at+28,0,5)
	var fast=prepare(ai,2,at-24,1,23)
	ai.player_s=at-80
	ai.player_x=0
	assert(ai.gap(car,g.route.lane(at,1),true)==0)
	ai.drive(car,0.05)
	assert(car.target==0)
	ai.active.erase(fast)
	car.rethink=0
	ai.drive(car,0.05)
	assert(car.target==1 and car.warning>0.5 and car.x==g.route.lane(at,0))
	print("Blind spot and advance indicator passed")
	ai.active.erase(truck)
	car.target=0
	car.rethink=9
	car.speed=11
	car.acceleration=0
	ai.player_s=at+24
	ai.player_x=g.route.lane(at,1)
	ai.player_v=7
	ai.indicator=1
	ai.drive(car,0.1)
	assert(car.speed<11)
	ai.indicator=0
	ai.drive(car,0.1)
	ai.drive(car,0.1)
	assert(car.acceleration>0)
	var dry=ai.plan_speed(car,0.03)
	ai.wet=true
	assert(ai.plan_speed(car,0.03)<dry)
	print("Courtesy gap and rain response passed")
	ai.wet=false
	for c in [car,truck]:
		c.speed=0
		c.acceleration=0
		c.leader_speed=INF
		for i in 40: ai.follow(c,19,100,0.05,false)
	assert(car.speed>truck.speed+1)
	var results=[]
	for patience in [0.0,1.0]:
		car.speed=14
		car.acceleration=0
		car.patience=patience
		car.leader_speed=8
		var gap=35.0
		for i in 700:
			ai.follow(car,19,gap,0.05,false)
			gap+=(8-car.speed)*0.05
			assert(gap>2)
		assert(absf(car.speed-8)<0.1)
		results.append(gap)
		car.leader_speed=0
		for i in 120:
			ai.follow(car,19,gap,0.05,false)
			gap-=car.speed*0.05
			assert(gap>0)
		assert(car.speed==0)
	assert(results[1]>results[0]+4)
	print("Moving queue gaps in metres ",results)
	g.queue_free()
	# Let the headless audio mixer retire the final playbacks before shutdown.
	await process_frame
	await create_timer(0.30).timeout
	await process_frame
	print("DRIVERS PASSED")
	quit()
