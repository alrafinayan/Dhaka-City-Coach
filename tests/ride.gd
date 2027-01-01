extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	game.depart(true,143000)
	assert(game.route.passing_space(game.s)==1)
	game.controls.turn=1
	for i in 90: game.drive(1.0/30)
	assert(game.yaw==0 and game.speed==0 and game.x==0)
	game.speed=14
	game.fast=false
	game.cruise=true
	game.controls.accel=true
	var car=game.traffic.fleet[1]
	car.s=game.s+30
	car.x=0
	car.dir=1
	car.lane=0
	car.target=0
	car.cruise=6
	car.speed=6
	car.enabled=true
	game.traffic.active.append(car)
	game.traffic.spawn_timer=99
	for i in 220:
		game.controls.turn=1 if i<36 else (-1 if i>=163 and game.x>0.85 else 0)
		game.drive(1.0/30)
		game.traffic.tick(1.0/30,i/30.0,game.s,game.x,game.speed,0)
		assert(game.traffic.hit==0)
		if i==90: assert(game.x>3.0)
	assert(not game.cruise and game.s>car.s+11 and game.x<0.85)
	print("Stationary steering and moving overtake passed ",game.x)
	game.depart(true,107270)
	game.speed=13
	game.controls.turn=1
	for i in 80:
		game.drive(1.0/30)
		assert(game.x<=game.route.half(game.s)-1.239 and game.speed>0)
	assert(game.damage>0 and game.speed<12 and game.camera.impact>0)
	assert(game.weather.sparks.position.distance_to(game.route.pose(107270).origin)<45)
	print("Raised divider retained, contact damage ",game.damage)
	var first_damage=game.damage
	for i in 75: game.drive(1.0/30)
	assert(game.damage==first_damage)
	game.controls.turn=-1
	for i in 16: game.drive(1.0/30)
	assert(not game.contact and game.clearance>0.28)
	game.depart(true,143000)
	car.s=game.s+1
	car.x=2.04
	car.dir=1
	car.speed=8
	car.lane=0
	car.target=0
	car.enabled=true
	game.traffic.active.append(car)
	game.traffic.spawn_timer=99
	game.traffic.tick(0.025,1,game.s,0,13,0)
	assert(game.traffic.hit>0 and game.traffic.hit_side>0)
	assert(car.s-game.s<2 and car.x>2.04)
	print("Sustained contact, disengagement and side collision passed")
	var wheel=game.controls
	wheel.reset()
	wheel.grab(3,"Wheel",wheel.wheel_pos+Vector2.RIGHT*100)
	for i in range(1,37):
		wheel.drag(3,wheel.wheel_pos+Vector2.RIGHT.rotated(i*PI/16)*100,Vector2.ZERO)
		wheel.tick(0.025)
	assert(is_equal_approx(wheel.turn,1.0) and wheel.wheel_delta>TAU)
	wheel.held.clear()
	for i in 30: wheel.tick(0.025)
	assert(is_equal_approx(wheel.turn,1.0))
	wheel.reset()
	assert(wheel.turn==0)
	game.depart(true,143000)
	game.clean_metres=999.9
	game.speed=10
	game.drive(0.025)
	assert(game.fare==50 and game.clean_metres<1)

	game.fast=true
	game.depart(true,60)
	game.speed=14
	var shocks := 0
	for i in 60:
		game.drive(0.025)
		if game.ride.strike: shocks+=1
	assert(shocks==2)
	print("Axle strikes ",shocks)
	game.depart(true,51000)
	for spec in [[60,true,30],[80,true,22.5],[60,false,60]]:
		game.s=51000
		game.reset_bus()
		game.fast=spec[1]
		var ticks := 0
		while game.s<52000 and ticks<2500:
			game.speed=spec[0]/3.6
			game.drive(0.025)
			ticks+=1
		print("1 km at ",spec[0]," km/h, fast=",game.fast," in ",ticks*0.025," seconds")
		assert(absf(ticks*0.025-spec[2])<0.16)
	var dry := 0.0
	for mode in [0,3]:
		game.s=51000
		game.reset_bus()
		game.weather.mode=mode
		game.speed=16.67
		game.controls.brake=true
		for i in 240:
			game.drive(0.025)
			if game.speed<0.02: break
		assert(game.speed<0.02)
		if mode==0: dry=game.s-51000
		else: assert(game.s-51000>dry*1.2)
		print("Braking distance ",game.s-51000)
	game.weather.mode=0
	var empty := 0.0
	for count in [0,42]:
		game.s=51000
		game.reset_bus()
		game.passengers=count
		game.bus.people(count,0.55)
		game.controls.accel=true
		for i in 400: game.drive(0.025)
		assert(game.ride.gear>=3)
		if count==0: empty=game.speed
		else: assert(game.speed<empty)
	game.queue_free()
	for i in 6: await process_frame
	print("RIDE PASSED")
	quit()
