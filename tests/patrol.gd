extends SceneTree

func _initialize(): run.call_deferred()

func prepare(g):
	g.depart(true,51000)
	g.fast=false
	g.traffic.spawn_timer=999
	g.traffic.tick(0,0,g.s,g.x,0,0)
	g.fare=800

func run():
	var g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.set_process(false)
	prepare(g)
	var t=g.traffic
	# Drive beyond both the retired warning and dispatch times at 200 km/h.
	for i in 520:
		g.speed=200.0/3.6
		g._physics_process(0.025)
		assert(not g.patrol.active() and g.patrol.message(g)=="")
		assert(not t.responding and not t.unit.enabled and not t.active.has(t.unit))
	g.speed=0
	for i in 200: g._physics_process(0.025)
	assert(g.journey.fines==0 and g.fare==800 and g.missions.values[3]>0)
	g.patrol.restore(g,[true,false,99.0])
	assert(not g.patrol.active() and g.patrol.save()==[false,false,0.0])
	print("Sustained overspeed and retired pursuit save caused no dispatch, countdown or fine")
	g.patrol.restore(g,[true,true,99.0])
	assert(g.patrol.collision)
	var store=preload("res://scripts/trip_store.gd").new()
	store.prefix="user://patrol-%d-"%Time.get_ticks_usec()
	store.enabled=true
	assert(store.save(g))
	prepare(g)
	assert(store.restore(g) and g.patrol.collision)
	g.speed=0
	g._physics_process(0.025)
	assert(t.unit.enabled and t.responding and t.active.count(t.unit)==1)
	g.action("Pause")
	var pos:float=t.unit.s
	for i in 10: g._physics_process(0.025)
	assert(t.unit.s==pos)
	g.action("Pause")
	for i in 1000:
		g._physics_process(0.025)
		if not g.patrol.active(): break
	assert(not t.responding and not g.patrol.active() and g.journey.fines==0 and g.fare==800)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(store.prefix+"1.json"))
	prepare(g)
	g.crash(2.4,1,3,true)
	assert(not g.patrol.active())
	g.penalty_delay=0
	g.crash(12,-1,5,true)
	g.speed=0
	g._physics_process(0.025)
	assert(g.bus.signal_mode==3 and g.patrol.collision and t.unit.enabled)
	for i in 860:
		g._physics_process(0.025)
		if not g.patrol.active(): break
	assert(g.bus.signal_mode==0 and not g.patrol.active() and g.journey.fines==0 and g.journey.impacts>0)
	prepare(g)
	var car=t.fleet[1]
	car.enabled=true
	car.dir=1
	car.s=g.s+7.0
	car.x=g.x
	car.speed=0
	car.lane=0
	car.target=0
	t.active.append(car)
	g.speed=20
	g._physics_process(0.025)
	assert(g.patrol.collision and t.unit.enabled and g.damage>0)
	g.action("Restart")
	assert(not g.patrol.active() and not t.unit.enabled and g.bus.signal_mode==0)
	g.queue_free()
	for i in 12: await process_frame
	print("PATROL PASSED")
	quit()
