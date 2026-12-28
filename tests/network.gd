extends SceneTree
const Network=preload("res://scripts/network.gd")
func _initialize(): run.call_deferred()
func run():
	var prefixes:={}
	for slot in 6:
		for mode in [false,true]:
			var id:=Network.prefix(slot,mode)
			assert(not prefixes.has(id))
			prefixes[id]=true
	assert(Network.prefix(0,false)=="user://trip")
	var g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.set_process(false)
	g.checkpoint.prefix="user://network_test_%d_"%OS.get_process_id()
	g.checkpoint.enabled=true
	g.driver_selected=true
	g.free_drive=true
	for row in Network.ROADS:
		g.depart(row[2],20,row[3],row[4],row[1])
		assert(g.route.depot and g.x < -g.route.half(g.s)-4)
		assert(g.toll.paid and g.route.length>12500)
		assert(g.route.stops[0].s>118)
		g.s=g.route.stops[0].s+18
		g.x=g.route.lane(g.s,0)
		g._physics_process(0.03)
		assert(g.next==1 and g.fare==0 and not g.complete)
		assert(g.checkpoint.save(g))
		print(row[0],"  ",g.route.length)
	g.depart(false,20,false,false,"north")
	g.s=2222
	g.next=3
	g.damage=6
	assert(g.checkpoint.save(g))
	g.switch_map(false)
	g.damage=0
	assert(g.checkpoint.restore(g))
	assert(g.route.city=="north" and g.damage==6 and g.s==2222)
	g.crash(12,1)
	assert(g.patrol.active() and g.damage>6)
	for i in 2: DirAccess.remove_absolute(ProjectSettings.globalize_path(g.checkpoint.prefix+str(i)+".json"))
	g.queue_free()
	for i in 5: await process_frame
	print("DRIVER NETWORK PASSED")
	quit()
