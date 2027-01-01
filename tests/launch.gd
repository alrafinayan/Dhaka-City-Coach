extends SceneTree

func _initialize(): run.call_deferred()

func run():
	var login=load("res://scenes/drivers.tscn").instantiate()
	root.add_child(login)
	var u=login.updater
	u.repo="sample/channel"
	u.local={"version":"1.0.0"}
	u.latest={"version":"1.1.0","size":1024000}
	u.stage=u.Stage.FOUND
	u.startup=true
	u.prompt_update()
	for i in 3: await process_frame
	assert(u.opened and login.zones.has("GetUpdate") and not login.email.visible)
	login.handle("UpdateBack")
	assert(not u.opened)
	login.queue_free()
	for i in 12: await process_frame
	var g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.set_process(false)
	g.checkpoint.enabled=false
	g.driver_selected=true
	g.display_path="user://display-test-%s.cfg"%OS.get_process_id()
	g.depart(true,20)
	assert(g.route.depot and g.speed==0 and g.x< -g.route.half(g.s)-12)
	g.action("Quality")
	g.action("GraphicsLock")
	for i in 6: g.optics.feedback(g,8)
	g.protect()
	assert(not g.reduced and g.optics.economy==0)
	g.reduced=true
	g.protection=true
	g.graphics_preferences(false)
	assert(g.graphics_locked and not g.reduced and not g.protection)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(g.display_path))
	g.controls.grab(1,"Wheel",Vector2(90,0))
	g.controls.drag(1,Vector2.ZERO,Vector2(-90,0))
	g.controls.drag(1,Vector2(-90,0),Vector2(-90,0))
	assert(g.controls.wheel_delta==0)
	g.controls.reset()
	g.controls.accel=true
	g.controls.brake=true
	for i in 60: g.drive(0.033)
	assert(g.s==20 and g.speed==0)
	g.controls.brake=false
	for i in 850:
		g.drive(0.033)
		if g.s<=54: assert(g.speed<=5.51)
		if g.s>=113: break
	print("Exit position ",g.s," offset ",g.x-g.route.lane(g.s,0))
	assert(g.s>=113 and absf(g.x-g.route.lane(g.s,0))<1)
	print("LAUNCH PASSED")
	g.queue_free()
	for i in 12: await process_frame
	quit()
