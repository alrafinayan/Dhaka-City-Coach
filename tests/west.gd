extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	game.action("Routes")
	assert(game.select_route and game.paused)
	game.action("Chapai")
	var map=game.route
	assert(map.west and map.length>295000 and map.stops.size()==14)
	assert(map.center(108000).y>10)
	print("Highway loaded ",map.length," m")
	for i in range(0,int(map.length),40):
		var dir=map.center(i+4)-map.center(i)
		assert(dir.length()>0.4 and map.pose(i).is_finite())
	for key in ["Jamuna","Natore","Rajshahi","Chapai"]:
		game.action(key)
		game.action("Livery")
		game.action("Cruise")
		for i in 130: game._physics_process(0.025)
		assert(game.speed>0 and game.cruise)
		game.controls.held[0]="Brake"
		game._physics_process(0.025)
		assert(not game.cruise)
		game.controls.held.clear()
		print("Start ",key," position ",game.s)
	assert(map.open_center(76120) and map.open_center(143000))
	assert(not map.open_center(107270) and not map.open_center(105300))
	game.depart(true,105250)
	game.fare=1450
	game.speed=16
	game.controls.held[0]="Gas"
	game.action("Toll")
	assert(game.fare==1450)
	for i in 360: game._physics_process(0.025)
	assert(game.toll.payable(game) and game.speed==0)
	game.action("Toll")
	game.action("Toll")
	assert(game.fare==450 and game.toll.paid)
	for i in 240: game._physics_process(0.025)
	assert(game.toll.lift==1 and game.s>105300)
	game.depart(true,105286)
	game.action("Toll")
	assert(game.toll.paid and game.fare==0)
	game.action("Chapai")
	assert(not game.toll.paid)
	print("Jamuna toll and rural road tests passed")
	for stop in map.stops:
		game.s=stop.s-80
		game.reset_bus()
		game._physics_process(0.025)
		assert(game.sound.voices.Caller.stream.resource_path.contains("west"))
		game.s=stop.s
		game.x=map.lane(game.s,0)
		game.action("Door")
		for i in 175: game._physics_process(0.025)
		if not game.complete: game.action("Door")
		assert(game.stream.active.size()<=5)
	assert(game.served==14 and game.complete and game.fare>0)
	print("Highway service completed ",game.served," stops")
	game.action("Dhaka")
	assert(not game.route.west and game.next==0 and game.s==18)
	game.queue_free()
	for i in 6: await process_frame
	print("HIGHWAY PASSED")
	quit()
