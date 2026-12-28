extends SceneTree

func _initialize(): run.call_deferred()

func run():
	var g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	var r=g.radio
	var start=g.s
	g.action("Music")
	assert(g.paused and r.opened)
	var files=["res://audio/express.wav"]
	files.append_array(OS.get_cmdline_user_args())
	for path in files:
		r.select_file(path)
		assert(r.stream and r.playing and r.message.is_empty())
		for i in 90:
			if r.get_playback_position()>0.22: break
			await process_frame
		g.action("MusicToggle")
		assert(r.suspended and r.stream_paused)
		var at:float=r.get_playback_position()
		await create_timer(0.18).timeout
		assert(at>0.0 and absf(r.get_playback_position()-at)<0.06)
		g.action("MusicToggle")
		await create_timer(0.24).timeout
		assert(not r.suspended and r.get_playback_position()>at)
		g.action("MusicStop")
		assert(not r.playing and not r.suspended)
		print(r.stream.get_class()," pause at ",at," resume and stop passed")
	g.action("MusicToggle")
	var clip=r.stream
	r.select_file("res://project.godot")
	assert(r.stream==clip and r.playing and not r.message.is_empty())
	g.action("MusicLess")
	assert(r.volume==40)
	g.action("MusicBack")
	assert(not r.opened and not g.paused and r.playing and g.s==start)
	for i in 4: await process_frame
	assert(g.hud.zones.has("MusicStop") and g.hud.zones.has("MusicToggle") and not g.hud.zones.has("Hide"))
	g.action("MusicToggle")
	g.action("MusicStop")
	assert(not r.suspended and not r.playing)
	g.action("MusicToggle")
	assert(r.playing and r.get_playback_position()<0.12)
	g.action("Pause")
	g.action("Music")
	g.action("Pause")
	assert(g.paused and not r.opened)
	g.queue_free()
	for i in 5: await process_frame
	print("RADIO PASSED")
	quit()
