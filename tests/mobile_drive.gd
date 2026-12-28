extends SceneTree

# Fixed 30 Hz Android-style workload. Reuse the normal game code, exercising
# recovery, repeated chunk transitions, mirrors and passenger turnover.
func _initialize(): run.call_deferred()

func run():
	var g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.set_process(false)
	g.checkpoint.prefix="user://drive_%d_"%OS.get_process_id()
	g.checkpoint.enabled=true
	g.protect()
	g.action("Rush")
	g.action("Nose")
	Engine.physics_ticks_per_second=30
	var start:=Time.get_ticks_msec()
	var realtime:=OS.get_environment("REALTIME")=="1"
	var ticks:=0
	var frames:=0
	var node_max:=0
	var peak_mem:=0
	var peak_vram:=0
	var chunks:={}
	var next_sample:=0
	while ticks<11100:
		var elapsed:=(Time.get_ticks_msec()-start)*0.001
		var count:=clampi(int(elapsed*30)-ticks,0,60) if realtime else 20
		for j in count:
			if ticks==720: g.depart(false,18)
			if ticks%1350==0: g.set_weather((ticks/1350)%4)
			if ticks%450==0: g.passengers=(ticks/450*19)%43
			if ticks==5300: g.notification(MainLoop.NOTIFICATION_OS_MEMORY_WARNING)
			if ticks%1800==1250:
				g.action("Map")
				g.action("Map")
				g.notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_OUT)
				assert(g.paused)
				g.action("Pause")
			if ticks>=720:
				# Controlled sweep so even a blocked junction cannot end the test.
				g.s=18+(ticks-720)*1.46
				g.x=g.route.lane(g.s,0)
				g.speed=22.1
				g.yaw=0
			g._physics_process(1.0/30)
			chunks[g.stream.current]=true
			assert(g.stream.active.size()+g.stream.pool.size()+int(g.stream.pending!=null)==5)
			assert(g.traffic.active.size()<=19 and g.bus.transform.is_finite())
			ticks+=1
		g._process(0.05)
		await process_frame
		frames+=1
		node_max=maxi(node_max,get_node_count())
		peak_mem=maxi(peak_mem,OS.get_static_memory_usage())
		peak_vram=maxi(peak_vram,RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED))
		if ticks>=next_sample:
			print("t=%d wall=%d s=%d nodes=%d heap=%dKB GPU=%dKB frames=%d"%[ticks/30,elapsed,g.s,get_node_count(),OS.get_static_memory_usage()/1024,RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)/1024,frames])
			next_sample+=900
	assert(g.checkpoint.serial>=18 and node_max<1200 and chunks.size()>=75)
	print("MOBILE DRIVE PASSED ticks=",ticks," chunks=",chunks.size()," frames=",frames," max nodes=",node_max," peak heap KB=",peak_mem/1024," peak reported GPU KB=",peak_vram/1024)
	for i in 2: DirAccess.remove_absolute("%s%d.json"%[g.checkpoint.prefix,i])
	g.queue_free()
	for i in 5: await process_frame
	quit()
