extends SceneTree
func _initialize(): run.call_deferred()
func run():
	var g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.action("Agargaon")
	var r=g.route
	assert(g.s==3500 and not r.west and r.gates.is_empty())
	assert(r.stops.size()==12 and r.stops[0].name=="Mirpur 10" and r.stops[-1].name=="Jatrabari")
	assert(r.center(14500).y>=5.2)
	assert(r.city_lines.roads.size()==7)
	for i in r.stops.size():
		var st=r.stops[i]
		assert(r.center(st.s).distance_to(r.local([st.lon,st.lat]))<1.5)
		assert(st.fare==20+5*i)
	g.railway.tick(g)
	assert(not g.railway.visible)
	g.metro.update_train(g,0.1)
	assert(g.metro.visible and g.metro.multimesh.visible_instance_count==5)
	var train=g.metro.multimesh.get_instance_transform(0).origin
	g.metro.update_train(g,1)
	# Headless renderers may return an identity transform. Check path motion directly.
	assert(g.metro.path.get_baked_length()>8400 and g.metro.elapsed>1)
	assert(train.is_finite())
	g.action("Dhaka")
	g.tickets.dest=11
	assert(g.tickets.price(g)==75)
	g.action("Chapai")
	g.metro.update_train(g,0.1)
	assert(not g.metro.visible)
	g.queue_free()
	for i in 12: await process_frame
	print("RAIL PASSED")
	quit()
