extends SceneTree
func _initialize(): run.call_deferred()

func run():
	var g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	for wet in [false,true]:
		for fast in [false,true]:
			g.depart(true,143000)
			g.fast=fast
			g.set_weather(3 if wet else 0)
			g.traffic.clear()
			g.stream.signals.clear()
			g.stream.walks.clear()
			var stop=g.s+180
			g.stream.signals[0]=[[stop]]
			g.clock=32-fmod(floorf(stop*0.07),32)+1
			g.speed=18
			g.cruise=true
			for i in 630:
				g.drive(1.0/30)
				assert(g.s<stop-5.3)
			print("Signal gap ",stop-g.s," wet ",wet," fast ",fast," speed ",g.speed)
			assert(g.speed==0 and stop-g.s<9 and g.cruise)
			g.clock+=15
			for i in 40: g.drive(1.0/30)
			assert(g.speed>0.2)
			g.stream.signals.clear()
	g.depart(true,143000)
	g.set_weather(0)
	g.fast=true
	g.traffic.clear()
	g.stream.walks.clear()
	g.stream.signals.clear()
	g.speed=15
	g.cruise=true
	var car=g.traffic.fleet[1]
	car.s=g.s+65
	car.x=g.x
	car.dir=1
	car.speed=8
	g.traffic.active.append(car)
	for i in 500:
		car.s+=car.speed*(1+smoothstep(5,16.5,car.speed))/30
		g.drive(1.0/30)
		assert(car.s-g.s>10)
	print("Queue ",g.speed," gap ",car.s-g.s)
	assert(absf(g.speed-8)<1.0)
	car.speed=0
	for i in 260:
		g.drive(1.0/30)
		assert(car.s-g.s>7.5)
	assert(g.speed==0)
	g.traffic.clear()
	g.speed=14
	g.traffic.walkers.append(Vector2(g.s+21,g.x))
	g.drive(0.033)
	assert(g.aid.urgent and g.aid.reason=="Pedestrian")
	g.traffic.clear()
	g.speed=10
	car.x=g.x-3.55
	car.s=g.s+8
	car.dir=-1
	car.speed=12
	g.camera.change(1)
	g.traffic.active.append(car)
	g.place()
	car.position=g.route.pose(car.s,car.x).origin
	for i in 24: g.sound.surroundings(g,0.033)
	var left=g.sound.passing[0]
	var db=left.volume_db
	var pitch=left.pitch_scale
	assert(left.playing and not g.sound.passing[1].playing)
	g.bus.slide[0]=1
	car.s=g.s-8
	car.position=g.route.pose(car.s,car.x).origin
	for i in 10: g.sound.surroundings(g,0.033)
	assert(left.volume_db>db+8 and left.pitch_scale<pitch)
	g.bus.door_open=true
	g.bus.signal_mode=1
	g.bus.clock=0
	g.bus.tick(0.05,0,0,true)
	g.sound.surroundings(g,0.05)
	assert(g.sound.voices.Pneumatic.playing and g.sound.voices.Relay.playing)
	g.set_weather(3)
	g.ride.roll=0.04
	g.ride.height=0.07
	g.place()
	assert(g.bus.wet_glow.visible)
	assert(g.bus.ground.global_position.distance_to(g.route.pose(g.s,g.x).origin)<0.03)
	g.queue_free()
	for i in 12: await process_frame
	print("IMMERSION PASSED")
	quit()
