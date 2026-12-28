extends SceneTree

# Run with a display. Headless tests cannot detect a frozen GPU texture.
func _initialize(): run.call_deferred()

func sample(g):
	await process_frame
	await RenderingServer.frame_post_draw
	var pixels:={}
	for entry in g.bus.mirror_views:
		var vp: SubViewport=entry[0]
		var im:=vp.get_texture().get_image()
		assert(im and im.get_size()==vp.size)
		pixels[entry[2]]=hash(im.get_data())
	return pixels

func touch(h,id):
	var event:=InputEventScreenTouch.new()
	event.index=1
	event.position=h.zones[id].get_center()
	event.pressed=true
	root.push_input(event,true)
	event.pressed=false
	root.push_input(event,true)

func run():
	assert(DisplayServer.get_name()!="headless")
	var g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.set_process(false)
	g.protect()
	g.action("Wide")
	g.depart(false,2500)
	g.x=g.route.lane(g.s,1)
	g.traffic.clear()
	g.place()
	for i in 3:
		g._process(1.0/30)
		await process_frame
		await RenderingServer.frame_post_draw
	assert(g.bus.mirror_views.size()==3)
	var initial: Dictionary=await sample(g)
	# Move a real traffic vehicle into each side's view, one at a time.
	for side in [-1,1]:
		var car=g.traffic.fleet[3 if side<0 else 0]
		car.transform=g.bus.global_transform*Transform3D(Basis.IDENTITY,Vector3(side*3.55,0,13))
		car.visible=true
		for j in 3:
			g._process(0.1)
			await process_frame
			await RenderingServer.frame_post_draw
		var next: Dictionary=await sample(g)
		assert(next[side]!=initial[side],"Missing vehicle on side %d"%side)
		assert(next[-side]==initial[-side],"Vehicle appeared in wrong mirror")
		initial=next
		print("Correct side ",side)
	var counts:={-1:0,0:0,1:0}
	for tick in 30:
		g.s+=0.6
		g.place()
		g._process(1.0/30)
		var next: Dictionary=await sample(g)
		var changes:=0
		for side in counts:
			if next[side]!=initial[side]:
				changes+=1
				counts[side]+=1
		assert(changes<=1)
		initial=next
	for side in counts: assert(counts[side]>=4)
	print("Moving images over 30 Safe frames ",counts)
	for layout in ["Wide","Layout","Layout","Wide"]:
		g.action(layout)
		g._process(0.1)
		await process_frame
		await RenderingServer.frame_post_draw
		for id in ["MirrorL","MirrorR"]:
			var side:=-1 if id=="MirrorL" else 1
			touch(g.hud,id)
			assert(g.hud.mirror_zoom==side)
			g._process(0.1)
			await process_frame
			await RenderingServer.frame_post_draw
			touch(g.hud,id)
			assert(g.hud.mirror_zoom==0)
	assert(g.bus.mirror_views.size()==3)
	g.queue_free()
	for i in 5: await process_frame
	print("LIVE MIRRORS PASSED")
	quit()
