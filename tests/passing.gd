extends SceneTree

func _initialize(): run.call_deferred()

func add_car(g,slot,lane,distance,v):
	var ai=g.traffic
	var c=ai.fleet[slot]
	c.s=g.s+distance
	c.x=g.route.lane(c.s,lane)
	c.lane=lane
	c.target=lane
	c.dir=1
	c.enabled=true
	c.cruise=v
	c.speed=v
	c.dwell=0
	c.brake_time=0
	c.courtesy=0
	c.acceleration=0
	c.rethink=99
	c.scan_in=0
	ai.active.append(c)
	return c

func run():
	var g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.set_process(false)
	var ai=g.traffic
	for coastal in [false,true]:
		for side in [-1,1]:
			g.depart(true,3000,coastal)
			g.fast=false
			ai.clear()
			ai.spawn_timer=999
			ai.pace=1
			var lane=0 if side<0 else 1
			g.x=g.route.lane(g.s,lane)
			g.speed=7
			for j in 4:
				add_car(g,j*8,lane,35+j*14,0)
			var goal=side*(g.route.half(g.s)+1.7)
			for i in 475:
				g.controls.turn=clampf((goal-g.x)*0.6+g.yaw*1.9,-1,1)
				g.controls.accel=g.speed<8
				g.drive(0.03)
				ai.tick(0.03,i*0.03,g.s,g.x,g.speed,0,g.yaw)
				assert(ai.hit==0 and g.damage==0)
			assert(g.s>3090 and absf(goal-g.x)<0.25)
			print("Passed four stopped buses, coast=",coastal," side=",side)
	g.depart(true,3000)
	ai.clear()
	ai.spawn_timer=999
	var front=add_car(g,1,1,24,8)
	g.x=front.x
	ai.tick(0,0,g.s,g.x,6,0)
	assert(ai.hear_horn(g.s,g.x,2)==1 and front.target==0)
	for i in 130: ai.tick(0.03,i*0.03,g.s,g.x,6,0)
	assert(front.lane==0)
	ai.clear()
	ai.spawn_timer=999
	front=add_car(g,1,0,24,7)
	g.x=front.x
	ai.tick(0,0,g.s,g.x,6,0)
	assert(ai.hear_horn(g.s,g.x,1)==1 and front.target==1)
	ai.clear()
	ai.spawn_timer=999
	front=add_car(g,1,0,24,7)
	var blocked=add_car(g,2,1,22,8)
	assert(ai.hear_horn(g.s,g.x,1)==0 and front.target==0)
	print("Both horn directions and blocked lane passed")
	g.depart(true,143000)
	ai.clear()
	ai.spawn_timer=999
	front=add_car(g,1,0,23,6)
	g.x=front.x
	ai.tick(0,0,g.s,g.x,6,0)
	assert(ai.hear_horn(g.s,g.x)==1)
	for i in 155: ai.tick(0.03,i*0.03,g.s,g.x,6,0)
	assert(front.x< -2.5)
	assert(g.route.verge(107270)==0 and g.route.inner(107270)==0)
	print("Single lane courtesy and bridge restrictions passed")
	g.queue_free()
	for j in 12: await process_frame
	print("PASSING PASSED")
	quit()
