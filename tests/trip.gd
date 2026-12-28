extends SceneTree

# Headless test driver. Uses the ordinary gameplay input, AI, streaming,
# collision and stop logic, with the same fixed timestep as the Android app.
func _initialize():
	run.call_deferred()

func run():
	var game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	var last := 0
	var frames := 0
	var dwell := false
	while not game.complete and frames<240000:
		var target=game.route.stops[game.next]
		var d: float=target.s-game.s
		var wanted := minf(13.6,sqrt(maxf(0,d-1)*7.0))
		for c in game.traffic.active:
			if c.dir==1 and absf(c.x-game.x)<2.5 and c.s>game.s:
				var gap: float=c.s-game.s-6-c.length/2
				wanted=minf(wanted,sqrt(maxf(0,gap-1.9)*7.0))
		game.controls.held.clear()
		if dwell and game.next!=last:
			game.action("Door")
			last=game.next
			print("Boarded stop ",last," at ",roundi(game.s)," m")
			dwell=false
		elif not dwell and absf(d)<8 and absf(game.speed)<0.1:
			game.action("Door")
			dwell=true
		elif not dwell:
			if game.speed<wanted-0.12:
				game.controls.held[0]="Gas"
			elif game.speed>wanted+0.12 or (d<5 and game.speed>0.12):
				game.controls.held[0]="Brake"
		game._physics_process(0.025)
		frames+=1
		if frames%200==0:
			await process_frame
		if game.stream.active.size()>5 or game.served<game.next:
			break
	print("Full trip  /  ticks=",frames,"  metres=",game.s,"  stops=",game.served,"  fare=",game.fare,"  damage=",game.damage)
	var ok: bool=game.complete and game.served==17
	game.queue_free()
	for i in 6:
		await process_frame
	quit(0 if ok else 1)
