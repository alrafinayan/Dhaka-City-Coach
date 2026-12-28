extends SceneTree

# Run the ordinary 40 Hz simulation, drawing periodically on software GL.
# Real-time mode draws every frame and also waits out the device time window.
func _initialize():
	run.call_deferred()

func run():
	var game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	# Exercise the same checkpoint writes as Android in an isolated test slot.
	game.checkpoint.prefix="user://endurance_%d_"%OS.get_process_id()
	game.checkpoint.enabled=true
	game.set_physics_process(false)
	game.set_process(false)
	var start := Time.get_ticks_msec()
	var realtime := OS.get_environment("REALTIME")=="1"
	var duration := 370
	var peak := 0
	var last := 0
	var count := 0
	var next_sample := 0
	var mode := -1
	var ticks := 0
	var prev_camera := -1
	while ticks<duration*40:
		var elapsed := (Time.get_ticks_msec()-start)/1000.0
		var seconds := ticks/40
		var camera: int=[0,1,2,4,0,1,3,5,1,0][(seconds/37)%10]
		if camera!=prev_camera:
			game.camera.change(camera)
			prev_camera=camera
		var sky := (seconds/65)%4
		if mode!=sky:
			game.set_weather(sky)
			mode=sky
		game.controls.held[0]="Gas"
		var steps := clampi(int(elapsed*40)-ticks,0,40) if realtime else 32
		for j in steps:
			game._physics_process(0.025)
			ticks+=1
		game._process(0.05)
		await process_frame
		count+=1
		assert(game.stream.active.size()<=5 and game.stream.tasks.size()<=4,"stream over budget")
		assert(game.traffic.active.size()<=32 and game.bus.transform.is_finite())
		peak=maxi(peak,get_node_count())
		if seconds>=next_sample:
			print("t=%d real=%d m=%d nodes=%d heap=%dKB GPU=%dKB draws=%d tris=%d frames=%d" % [
				seconds,elapsed,game.s,get_node_count(),OS.get_static_memory_usage()/1024,
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)/1024,
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),count])
			next_sample+=30
		last=game.stream.current
	print("ENDURANCE PASSED ",ticks," ticks / ",count," frames / peak ",peak," nodes / section ",last)
	assert(game.checkpoint.serial>=18)
	for i in 2:
		DirAccess.remove_absolute("%s%d.json"%[game.checkpoint.prefix,i])
	game.queue_free()
	for i in 6: await process_frame
	quit()
