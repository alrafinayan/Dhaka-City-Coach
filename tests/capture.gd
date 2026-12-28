extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	for i in 4:
		await process_frame
	for view in ["chase","orbit","cockpit","rain","bumper","wheel","overview","night","settings","farmgate"]:
		match view:
			"orbit":
				game.camera.change(2)
				game.camera.yaw=-2.43
				game.hud.video_mode=true
			"cockpit":
				game.camera.change(1)
				game.hud.video_mode=false
			"rain":
				game.set_weather(3)
			"bumper":
				game.set_weather(0)
				game.camera.change(3)
			"wheel":
				game.camera.change(4)
			"overview":
				game.camera.change(5)
			"night":
				game.camera.change(0)
				game.set_weather(2)
			"settings":
				game.action("Pause")
			"farmgate":
				game.action("Pause")
				game.s=game.route.stops[4].s
				game.reset_bus()
				game.set_weather(1)
				game.camera.change(2)
				game.camera.yaw=0.55
				game.hud.video_mode=true
		for i in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		var dir := OS.get_environment("CAPTURE_DIR")
		if dir.is_empty():
			dir=OS.get_user_data_dir()
		root.get_texture().get_image().save_png(dir.path_join(view+".png"))
		print("Captured ",view)
	game.queue_free()
	for i in 6:
		await process_frame
	quit()
