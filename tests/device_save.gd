extends SceneTree

# A fresh Godot process and isolated user:// sandbox per simulated phone.
func _initialize(): run.call_deferred()

func run():
	var args:=OS.get_cmdline_user_args()
	var first:=args[0]=="A"
	var write:=args[1]=="write"
	var g=load("res://scenes/main.tscn").instantiate()
	g.checkpoint.enabled=true
	root.add_child(g)
	g.set_physics_process(false)
	var pos:=3500 if first else 233130
	var paint:=9 if first else 11
	var money:=320 if first else 1340
	var mode:=1 if first else 2
	if write:
		assert(g.checkpoint.hold and g.checkpoint.serial==0)
		assert(g.s==18 and g.fare==0)
		g.action("Agargaon" if first else "Chattogram")
		assert(not g.checkpoint.hold)
		g.fare=money
		g.bus.livery(paint)
		g.controls.mode=mode
		g.controls.sensitivity=1.75 if first else 2.5
		g.set_weather(3 if first else 1)
		g.fast=first
		if first: g.action("Wide")
		g.action("Pause")
		assert(g.checkpoint.serial==2)
		for i in 4: await process_frame
		assert(g.hud.zones.has("Save"))
		var event:=InputEventScreenTouch.new()
		event.index=0
		event.position=g.hud.zones.Save.get_center()
		event.pressed=true
		root.push_input(event,true)
		event.pressed=false
		root.push_input(event,true)
		assert(g.checkpoint.serial==3 and not g.checkpoint.failed)
		assert(g.checkpoint.label()=="Saved on this phone")
		assert(not FileAccess.file_exists("user://trip1.json.tmp"))
	else:
		assert(not g.checkpoint.hold and g.checkpoint.serial==3)
		assert(g.s==pos and g.fare==money and g.bus.skin==paint)
		assert(g.controls.mode==mode and g.camera.wide==first)
		assert(g.controls.sensitivity==(1.75 if first else 2.5))
		assert(g.fast==first and g.weather.mode==(3 if first else 1))
		assert(g.route.coast!=first)
	print("Phone ",args,"  m ",g.s,"  Tk ",g.fare,"  skin ",g.bus.skin)
	g.queue_free()
	for i in 12: await process_frame
	print("DEVICE SAVE PASSED")
	quit()
