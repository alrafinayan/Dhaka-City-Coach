extends SceneTree

func _initialize():
	run.call_deferred()

func touch(id: int, p: Vector2, pressed: bool):
	var e := InputEventScreenTouch.new()
	e.position=p
	e.index=id
	e.pressed=pressed
	root.push_input(e,true)

func run():
	var game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	for i in 4:
		await process_frame
	var h=game.hud
	# The headless server ignores window sizes, so exercise the layout at
	# the canvas sizes used by landscape 4:3 and 20:9 devices.
	for canvas in [Vector2(1280,960),Vector2(1600,720),Vector2(1480,720),Vector2(1280,720)]:
		h.size=canvas
		for i in 3:
			await process_frame
		print("Screen ",h.size," touch areas ",h.zones.size())
		assert(h.zones.size()>12)
		for name in h.zones:
			for other in h.zones:
				if name!=other:
					assert(not h.zones[name].intersects(h.zones[other]),"overlapping "+name+" and "+other)
	var gas=h.zones.Gas.get_center()
	var p=h.zones.Wheel.get_center()
	touch(1,gas,true)
	touch(2,p+Vector2.RIGHT*92,true)
	var drag:=InputEventScreenDrag.new()
	drag.index=2
	drag.position=p+Vector2.DOWN*92
	root.push_input(drag,true)
	for i in 5: await physics_frame
	assert(game.speed>0 and game.controls.turn>0)
	touch(1,gas,false)
	touch(2,p,false)
	assert(not h.zones.has("Hide"))
	touch(1,h.zones.Music.get_center(),true)
	assert(game.radio.opened and game.paused)
	for i in 3: await process_frame
	touch(1,h.zones.MusicBack.get_center(),true)
	assert(not game.radio.opened and not game.paused)
	assert(not h.video_mode)
	print("Gesture test passed")
	game.camera.change(1)
	assert(game.camera.city_cab)
	for canvas in [Vector2(1280,960),Vector2(1600,720),Vector2(1480,720),Vector2(1280,720)]:
		h.size=canvas
		for mode in 3:
			game.controls.mode=mode
			for i in 2: await process_frame
			for name in h.zones:
				for other in h.zones:
					if name!=other:
						assert(not h.zones[name].intersects(h.zones[other]),"cab overlap "+name+" "+other)
			if mode==0:
				assert(h.zones.CabWheel.get_center().is_equal_approx(game.controls.cab_pos))
				assert(is_equal_approx(game.controls.cab_pos.x,canvas.x/2))
				assert(h.zones.Wheel.get_center().is_equal_approx(game.controls.wheel_pos))
				assert(h.zones.Wheel.end.x<canvas.x/3 and h.zones.CabWheel.end.y<canvas.y)
			else:
				assert(not h.zones.has("Wheel"))
			assert(h.zones.has("Cruise") and h.zones.has("Rear"))
	game.controls.mode=0
	game.action("Layout")
	assert(not game.camera.city_cab)
	game.action("Layout")
	for i in 3: await process_frame
	for hub in [game.controls.cab_pos,game.controls.wheel_pos]:
		touch(7,hub,true)
		assert(game.controls.down("Horn") and not game.controls.down("Wheel"))
		touch(7,hub,false)
		assert(not game.controls.down("Horn"))
	touch(3,game.controls.wheel_pos+Vector2.RIGHT*90,true)
	touch(4,game.controls.wheel_pos,true)
	assert(game.controls.down("Wheel") and game.controls.down("Horn"))
	touch(4,game.controls.wheel_pos,false)
	assert(game.controls.down("Wheel") and not game.controls.down("Horn"))
	touch(3,game.controls.wheel_pos,false)
	print("Both steering hub horns and concurrent grip passed")
	var start=game.controls.cab_pos-Vector2(0,119)
	touch(6,start,true)
	assert(game.controls.held.get(6)=="Wheel")
	touch(6,start,false)
	var cab_start=game.controls.cab_pos-Vector2(0,110)
	touch(2,cab_start,true)
	assert(game.controls.drag_origin==game.controls.cab_pos)
	touch(2,cab_start,false)
	var rim=game.controls.wheel_pos-Vector2(0,94)
	touch(1,h.zones.Gas.get_center(),true)
	touch(2,rim,true)
	assert(game.controls.drag_origin==game.controls.wheel_pos)
	drag.index=2
	drag.position=game.controls.wheel_pos+Vector2.RIGHT*94
	root.push_input(drag,true)
	for i in 6: await physics_frame
	assert(game.controls.accel and game.controls.turn>0.1)
	touch(1,h.zones.Gas.get_center(),false)
	touch(2,rim,false)
	touch(3,h.zones.Rear.get_center(),true)
	for i in 3: await process_frame
	assert(game.camera.rear and game.camera.view==1 and h.zones.has("Wheel"))
	touch(3,h.zones.Rear.get_center(),false)
	game.action("Rear")
	game.speed=0
	touch(5,h.zones.Brake.get_center(),true)
	for i in 43: await physics_frame
	for i in 2: await process_frame
	assert(game.speed<0 and game.camera.rear and game.camera.auto_rear)
	touch(5,h.zones.Brake.get_center(),false)
	for i in 40: await physics_frame
	for i in 2: await process_frame
	assert(not game.camera.rear and game.camera.view==1)
	print("Reference cockpit layouts and steering passed")
	game.queue_free()
	for i in 6: await process_frame
	quit()
