extends SceneTree
func _initialize(): run.call_deferred()
func run():
	var g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.set_process(false)
	g.depart(true,51000)
	g.traffic.clear()
	var police=g.traffic.fleet[10]
	var van=g.traffic.fleet[18]
	assert(police.service==1 and van.service==2 and van.beacons.size()==2)
	g.action("Nose")
	van.s=g.s+11
	van.transform=g.bus.global_transform*Transform3D(Basis.IDENTITY,Vector3(0,0,-11))
	g.traffic.active.append(van)
	g.nose_view.check_gap(g)
	assert(g.nose_view.label=="Ambulance" and absf(g.nose_view.distance-2.94)<0.05)
	g.sound.surroundings(g,1)
	assert(g.sound.voices.Siren.volume_db> -40)
	g.traffic.walkers.append(Vector2(g.s+7,g.x))
	g.nose_view.check_gap(g)
	assert(g.nose_view.label=="Person" and g.nose_view.distance<2)
	g.action("Nose")
	assert(not g.nose_view.enabled)
	g.traffic.clear()
	g.sound.surroundings(g,1)
	assert(g.sound.voices.Siren.volume_db<= -79)
	g.controls.accel=true
	var peak=0.0
	for i in 3600:
		g.drive(0.025)
		peak=maxf(peak,g.speed)
	print("Peak ",peak*3.6," km/h gear ",g.ride.gear)
	assert(absf(peak*3.6-200)<0.1)
	g.controls.brake=true
	g.controls.accel=false
	for i in 400:
		g.drive(0.025)
		if g.speed<=0.01: break
	assert(g.speed<=0.01)
	await create_timer(0.25).timeout
	g.queue_free()
	for i in 12: await process_frame
	print("RESPONSE PASSED")
	quit()
