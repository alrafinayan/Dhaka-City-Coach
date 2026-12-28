extends SceneTree
func _initialize(): run.call_deferred()
func run():
	var g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.set_process(false)
	var t=g.journey
	g.speed=15
	g.ride.acceleration=-6
	t.tick(g,1,-15)
	assert(t.comfort==100 and t.metres==15)
	g.passengers=12
	t.tick(g,1,15)
	assert(t.comfort<100)
	var low=t.comfort
	g.ride.acceleration=0
	t.tick(g,18,270)
	assert(t.comfort>low and t.time_label()=="10:31")
	g.fare=400
	g.crash(5)
	assert(t.impacts==40 and g.fare==360)
	var copy=load("res://scripts/journey.gd").new()
	copy.restore(JSON.parse_string(JSON.stringify(t.save())))
	assert(copy.metres==300 and copy.impacts==40 and copy.time_label()=="10:31")
	g.complete=true
	g.paused=true
	g.hud.queue_redraw()
	for i in 3: await process_frame
	assert(g.hud.zones.has("Restart"))
	g.depart(false,18)
	assert(g.journey.impacts==0 and g.journey.comfort==100)
	g.queue_free()
	for i in 12: await process_frame
	print("JOURNEY PASSED")
	quit()
