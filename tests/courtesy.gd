extends SceneTree

func _initialize(): run.call_deferred()

func run():
	var g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.set_process(false)
	g.depart(true,3000)
	var ai=g.traffic
	ai.clear()
	ai.spawn_timer=999
	ai.player_s=g.s
	ai.player_x=g.x
	ai.pace=1
	var car=ai.fleet[1]
	car.enabled=true
	car.s=g.s+23
	car.dir=1
	car.lane=0
	car.target=0
	car.x=g.x
	car.speed=7
	car.cruise=9
	car.rethink=99
	ai.active.append(car)
	var shoulder=car.x-2.85
	ai.walkers.append(Vector2(car.s+9,shoulder))
	assert(ai.hear_horn(g.s,g.x,2)==0 and car.courtesy==0)
	ai.walkers.clear()
	assert(ai.hear_horn(g.s,g.x,2)==1)
	ai.walkers.append(Vector2(car.s+6,shoulder))
	ai.drive(car,0.04)
	assert(car.courtesy==0 and car.x==g.x)
	var right=g.route.lane(car.s,1)
	ai.walkers[0]=Vector2(car.s+6,right)
	assert(ai.hear_horn(g.s,g.x,1)==0)
	ai.walkers.clear()
	assert(ai.hear_horn(g.s,g.x,1)==1)
	ai.walkers.append(Vector2(car.s+10,right))
	for i in 25: ai.drive(car,0.04)
	assert(car.x==g.x and car.target==car.lane)
	print("Pedestrian before and after signal blocked both manoeuvres")
	var at=car.s+10
	ai.walkers[0]=Vector2(at,car.x)
	for i in 120:
		ai.drive(car,0.04)
		assert(car.s+car.length/2<at)
	assert(car.speed==0 and ai.horn)
	ai.walkers.clear()
	ai.drive(car,0.05)
	assert(car.speed>0)
	car.x=g.x-2.6
	assert(not ai.boarding_clear(car.s,car.s+4,g.x-1.35))
	ai.clear()
	assert(ai.boarding_clear(car.s,car.s+4,g.x-1.35))
	print("Foot traffic stop, warning horn, restart and boarding path passed")
	var sound=g.sound
	sound.voices.Rider.stream=null
	g.passengers=9
	for i in 3000: sound.cabin(1,1000,0)
	assert(sound.voices.Rider.stream==null)
	sound.cabin(1,100,0)
	assert(sound.last_call==1)
	sound.cabin(1,2,0.02)
	assert(sound.voices.Rider.stream.resource_path.ends_with("rider1.wav"))
	sound.voices.Rider.stop()
	sound.cabin(1,2,0.3)
	assert(not sound.voices.Rider.playing)
	sound.cabin(2,2,0.1,true)
	assert(not sound.voices.Rider.playing)
	sound.departure_pending=true
	sound.door_closed()
	assert(sound.voices.Caller.stream.resource_path.ends_with("go.wav") and not sound.departure_pending)
	print("No timed chatter, single boarding cue, terminus and departure passed")
	g.queue_free()
	# Let the headless audio mixer retire the final playbacks before shutdown.
	await process_frame
	await create_timer(0.30).timeout
	await process_frame
	print("COURTESY PASSED")
	quit()
