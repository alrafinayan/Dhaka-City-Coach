extends SceneTree
func _initialize(): run.call_deferred()
func tap(h,id):
	var e:=InputEventScreenTouch.new()
	e.position=h.zones[id].get_center()
	e.pressed=true
	h._input(e)
	e.pressed=false
	h._input(e)

func refresh(h):
	h.queue_redraw()
	for i in 3: await process_frame

func run():
	var g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.action("Wide")
	var h=g.hud
	await process_frame
	assert(g.camera.wide and g.camera.view==1 and g.camera.hands)
	for size in [Vector2(1280,720),Vector2(1280,960),Vector2(1600,720),Vector2(1480,720)]:
		h.size=size
		for mode in 3:
			g.controls.mode=mode
			h.wide.expanded=true
			h.queue_redraw()
			for j in 3: await process_frame
			assert(h.zones.has("Door") and h.zones.has("SigR"))
			for id in h.zones:
				for key in h.zones:
					if id!=key: assert(not h.zones[id].intersects(h.zones[key]),str(id," / ",key))
			assert(h.pick(h.zones.Map.get_center())=="Map")
			assert(h.pick(g.controls.cab_pos)=="Horn")
			if mode==0:
				assert(h.zones.Wheel.end.x<h.zones.Map.position.x)
				assert(h.pick(g.controls.wheel_pos+Vector2.RIGHT*79)=="Wheel")
				assert(h.pick(g.controls.wheel_pos)=="Horn")
				assert(h.pick(g.controls.cab_pos-Vector2(0,120))=="CabWheel")
		# Changing the cab must never move the map, speed pod or pedals.
		var map: Rect2=h.zones.Map
		var meter: Rect2=h.wide.meter_rect
		assert(map.size==Vector2(232,182) and meter.size==Vector2(223,78))
		assert(meter.end.y<h.zones.Gas.position.y and meter.end.x==h.zones.Gas.end.x)
		var pedals: Array=[h.zones.Gas,h.zones.Brake]
		g.action("Wide")
		assert(not g.camera.wide and g.camera.view==1)
		for view in ["city","right","chase","rear"]:
			match view:
				"right": g.action("Layout")
				"chase": g.camera.change(0)
				"rear": g.action("Rear")
			for mode in 3:
				g.controls.mode=mode
				await refresh(h)
				assert(h.zones.Map==map and h.wide.meter_rect==meter,view)
				assert([h.zones.Gas,h.zones.Brake]==pedals)
				assert(h.pick(map.get_center())=="Map")
				for key in h.zones:
					assert(not meter.intersects(h.zones[key]),str(view," meter / ",key))
					if key!="Map": assert(not map.intersects(h.zones[key]),str(view," map / ",key))
				if mode==0: assert(h.zones.Wheel.end.x<map.position.x)
			tap(h,"Map")
			assert(g.map_open and g.paused)
			await refresh(h)
			tap(h,"Map")
			assert(not g.map_open and not g.paused)
			h.video_mode=true
			await refresh(h)
			assert(not h.zones.has("Map") and not h.zones.has("Gas"))
			h.video_mode=false
		g.action("Rear")
		g.action("Layout")
		g.action("Wide")
		assert(g.camera.wide and g.camera.city_cab)
	print("Fixed map, speed, pedals and map touches across 5 views and 4 screen sizes")
	g.queue_free()
	for i in 5: await process_frame
	print("WIDE PASSED")
	quit()
