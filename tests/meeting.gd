extends SceneTree
func _initialize(): run.call_deferred()
func run():
	var g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.depart(true,143000)
	var ai=g.traffic
	var c=ai.fleet[0]
	ai.clear()
	ai.spawn_timer=99
	c.enabled=true
	c.s=g.s+128
	c.dir=-1
	c.lane=0
	c.target=0
	c.speed=16
	c.cruise=17
	c.x=g.route.lane(c.s,0,-1)
	ai.active.append(c)
	var x=c.x
	ai.player_s=g.s
	ai.player_v=15
	ai.player_x=x
	ai.walkers.append(Vector2(c.s-6,x+3))
	assert(not is_finite(ai.meeting_line(c,x)))
	ai.walkers.clear()
	var blocker=ai.fleet[1]
	blocker.s=c.s
	blocker.x=x+3
	ai.active.append(blocker)
	assert(not is_finite(ai.meeting_line(c,x)))
	ai.active.erase(blocker)
	var slow=16.0
	var passed=false
	var time=0.0
	for i in 460:
		time+=0.025
		var old=c.x
		ai.tick(0.025,time,g.s,x,15,0)
		assert(ai.hit==0 and absf(c.x-old)<0.05 and c.speed>1)
		slow=minf(slow,c.speed)
		if absf(c.s-g.s)<5:
			passed=true
			assert(c.x-x>3.0)
		g.s+=15*0.025
	print("Minimum speed ",slow," final offset ",c.x-x)
	assert(passed and slow<12 and absf(c.x-g.route.lane(c.s,0,-1))<0.25)
	g.queue_free()
	for i in 12: await process_frame
	print("MEETING PASSED")
	quit()
