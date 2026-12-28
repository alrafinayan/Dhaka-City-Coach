extends SceneTree

var failures := 0
var checks := 0

func _initialize():
	run.call_deferred()

func check(ok: bool, label: String):
	checks+=1
	if not ok:
		failures+=1
		print("CHECK FAILED   ",label)

func run():
	var game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.set_process(false)
	await process_frame
	var road=game.route
	check(absf(road.length-15153)<5,"Mirpur corridor length")
	check(road.stops.size()==12 and road.stops[4].name=="Farmgate" and road.stops[9].name=="Motijheel","service")
	check(road.center(14500).y>5,"Jatrabari approach")
	check(road.lanes(2500)==3 and road.lanes(8900)==2,"lane transitions")
	check(road.pose(3300).basis.is_orthonormal(),"orthogonal route frame")
	check(game.traffic.active.size()>10,"traffic spawn")
	var sound=game.sound
	for i in 12: sound.tick(12,false,true,true,false,false,0,1)
	check(sound.pressure>0.99 and sound.voices.Air.playing,"sustained horn")
	check(sound.voices.Air.stream.loop_end==64000,"two second trumpet loop")
	check(sound.voices.Air.stream.loop_begin==15270,"recorded horn skips initial attack on repeat")
	game.camera.change(1)
	game.camera.tick(0.016,game.bus,game.controls,0)
	check(not game.camera.get_cull_mask_value(4),"unobstructed steering wheel")
	game.action("Hands")
	game.camera.tick(0.016,game.bus,game.controls,0)
	check(game.camera.get_cull_mask_value(4),"optional driver arms")
	game.action("Hands")
	game.camera.change(0)
	check(sound.brake_pressure>0.5 and sound.voices.Hiss.playing,"brake charge")
	sound.tick(0,false,false,false,false,false,0,1)
	check(sound.brake_pressure==0 and sound.voices.Exhaust.playing,"brake vent")
	for i in 18: sound.tick(0,false,false,false,false,false,0,1)
	check(sound.pressure==0 and not sound.voices.Air.playing,"horn fades")
	var moving := 0
	for i in 24:
		if game.traffic.people[i].visible and absf(game.traffic.limbs[i][0].rotation.x)>0.001:
			moving+=1
	check(moving>=2,"animated pavement pedestrians")
	game.controls.grab(0,"Gas",Vector2.ZERO)
	game.controls.grab(1,"Wheel",game.controls.wheel_pos+Vector2.RIGHT*70)
	game.controls.drag(1,game.controls.wheel_pos+Vector2.DOWN*70,Vector2.ZERO)
	for i in 12:
		game._physics_process(0.025)
	check(game.speed>0 and game.controls.turn>0,"multi-touch gas plus wheel")
	game.controls.reset()
	game.controls.mode=1
	game.controls.grab(2,"Left",Vector2.ZERO)
	game.controls.tick(0.1)
	check(game.controls.turn<0,"left button")
	game.action("Mode")
	game.action("Calibrate")
	game.controls.tick(0.1)
	check(game.controls.mode==2 and is_zero_approx(game.controls.turn),"tilt centre")
	game.action("Mode")
	game.speed=0
	game.controls.grab(0,"Brake",Vector2.ZERO)
	for i in 50:
		game._physics_process(0.025)
	check(game.speed<0,"hold brake to reverse")
	game.controls.reset()
	game.action("L glass")
	game.action("R glass")
	game.action("Hazard")
	for i in 60:
		game.bus.tick(0.025,10,0.5,false)
	check(game.bus.slide.min()==1 and game.bus.signal_mode==3,"glass and hazard")
	game.action("Livery")
	check(game.bus.skin==1,"change livery")
	game.load_skin("res://art/icon.png",true)
	check(game.bus.skin==3 and game.custom!=null,"PNG livery")
	for i in 7:
		game.camera.change(i)
		game.camera.tick(0.025,game.bus,game.controls,0)
		check(game.camera.global_transform.is_finite(),"camera %d"%i)
	for i in [1,2,3,0]:
		game.set_weather(i)
		game.bus.tick(0.025,0,0,false)
		check(game.weather.rain.emitting==(i==3) and game.bus.beam.visible==(i>0),"weather %d"%i)
	game.action("Pause")
	var before: float=game.s
	game._physics_process(0.5)
	check(game.s==before and game.paused,"pause")
	game.action("Recover")
	game.fare=200
	game.speed=11
	game.traffic.tick(0.025,0.3,game.s,game.x,game.speed,0)
	var npc=game.traffic.active[0]
	npc.dir=1
	npc.s=game.s+4
	npc.x=game.x
	npc.speed=0
	game._physics_process(0.025)
	check(game.damage>0 and game.fare<200 and game.camera.impact>0,"collision response")
	game.action("Restart")
	for key in ["Agargaon","Shahbagh","Sayedabad"]:
		game.action(key)
		check(game.stream.current==floori(game.s/200) and road.stops[game.next].s>game.s,"city restart "+key)
	for i in road.stops.size():
		game.sound.cabin(i,80,0)
		check(game.sound.voices.Caller.stream.get_length()>1,"Bengali announcement %d"%i)
	game.action("Restart")
	game.sound.cabin(0,0,0.005)
	check(game.sound.voices.Rider.stream.get_length()>0.3,"passenger audio")
	# Service the first stop by actuating the real door and dwell loop.
	game.s=road.stops[0].s
	game.x=road.lane(game.s,0)
	game.action("Door")
	for i in 188:
		game._physics_process(0.025)
	check(game.next==1 and game.fare>0 and game.passengers>0,"fare and boarding")
	check(game.streak==1 and game.stop_bonus==10,"first precision bonus")
	game.action("Door")
	var window=game.stream
	var max_nodes := 0
	for i in ceili(road.length/200):
		var s := i*200.0+19
		window.update_window(s,true)
		window.tick(i)
		game.traffic.tick(0.025,20+i,s,road.lane(s,0),8,0)
		check(window.active.size()+window.pool.size()==5,"chunk pool %d"%i)
		check(window.active.size()==window.last-window.first+1,"window %d"%i)
		for idx in window.active:
			check(idx>=i-1 and idx<=i+3,"chunk bounds")
			check(window.active[idx].get_child(0).mesh!=null,"road mesh %d"%idx)
		for car in game.traffic.active:
			check(car.s>=window.first*200 and car.s<(window.last+1)*200,"AI bounds")
		max_nodes=maxi(max_nodes,int(get_node_count()))
		if i%10==0:
			await process_frame
	check(game.traffic.fleet.size()==32 and game.traffic.people.size()==24,"fixed NPC pools")
	print("Traversed 76 chunks, peak live nodes ",max_nodes)
	for i in range(1,road.stops.size()):
		game.s=road.stops[i].s
		game.x=road.lane(game.s,0)
		game.speed=0
		game.bus.door_slide=1
		game.service(3.5)
	check(game.complete and game.served==12 and game.passengers==0,"Jatrabari terminal")
	check(game.best_streak==12 and game.stop_bonus==500,"precision streak caps at 50 per stop")
	game.action("Restart")
	check(game.next==0 and game.served==0 and game.s==18 and not game.paused,"replay")
	game.sound.mute(true)
	game.queue_free()
	for i in 5:
		await process_frame
	if failures==0:
		print("DHAKA CHECKS PASSED   ",checks)
	quit(0 if failures==0 else 1)
