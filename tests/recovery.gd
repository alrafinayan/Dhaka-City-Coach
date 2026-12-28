extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.set_process(false)
	await process_frame
	assert(game.reduced and Engine.max_fps==30)
	var store=game.checkpoint
	store.prefix="user://test_checkpoint_%d_"%OS.get_process_id()
	store.enabled=true
	game.next=4
	game.served=3
	game.streak=2
	game.best_streak=2
	game.stop_bonus=30
	game.s=2500
	game.passengers=23
	game.fare=345
	game.damage=5
	game.bus.livery(2)
	store.tick(game,19.99)
	assert(store.serial==0)
	store.tick(game,0.025)
	assert(store.serial==1)
	game.s=2560
	game.notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_OUT)
	assert(game.paused and store.serial==2)
	game.action("Quality")
	assert(not game.reduced and Engine.max_fps==60)
	game.notification(MainLoop.NOTIFICATION_OS_MEMORY_WARNING)
	assert(game.protection and game.reduced and Engine.max_fps==30 and store.serial==3)
	assert(game.traffic.eco and game.stream.eco and not game.weather.sun.shadow_enabled)
	# An interrupted save should never wipe out the last complete one.
	var file := FileAccess.open(store.prefix+"1.json",FileAccess.WRITE)
	file.store_string('{"id":3,"metres":')
	file.close()
	game.next=0
	game.s=18
	game.fare=0
	game.served=0
	game.streak=0
	game.best_streak=0
	game.stop_bonus=0
	game.passengers=0
	game.damage=0
	game.bus.livery(0)
	assert(store.restore(game))
	assert(game.streak==2 and game.best_streak==2 and game.stop_bonus==30)
	assert(game.s==2560 and game.next==4 and game.served==3 and game.fare==345)
	assert(game.passengers==23 and game.damage==5 and game.bus.skin==2)
	# Simulate an upgrade with a pre-V3 city trip. Preserve preferences only.
	var retired=store.read_slot(0)
	retired.erase("city")
	retired.steer=2
	file=FileAccess.open(store.prefix+"0.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(retired))
	file.close()
	game.s=18
	assert(not store.restore(game) and game.s==18 and game.controls.mode==2)
	game.action("Restart")
	assert(game.streak==0 and game.best_streak==0 and game.stop_bonus==0)
	assert(not store.restore(game) and game.s==18 and game.fare==0)
	game.depart(true,105286)
	game.fare=1270
	game.action("Toll")
	game.toll.reset(false)
	game.fare=0
	var highway=store.read_slot(store.serial%2)
	highway.erase("city")
	highway.patrol=[true,false,46]
	file=FileAccess.open(store.prefix+str(store.serial%2)+".json",FileAccess.WRITE)
	file.store_string(JSON.stringify(highway))
	file.close()
	assert(store.restore(game))
	assert(not game.patrol.active())
	print("Retired city trip ignored, legacy highway checkpoint resumed without pursuit")
	assert(game.toll.paid and game.toll.lift==1 and game.fare==270)
	for i in 2:
		DirAccess.remove_absolute("%s%d.json"%[store.prefix,i])
	print("Checkpoint and memory warning tests passed")
	game.queue_free()
	for i in 6: await process_frame
	quit()
