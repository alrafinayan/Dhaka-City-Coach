extends Node3D

const Route = preload("res://scripts/route.gd")
const Stream = preload("res://scripts/stream.gd")
const Traffic = preload("res://scripts/traffic.gd")
const ControlSet = preload("res://scripts/controls.gd")
const Rig = preload("res://scripts/camera.gd")
const Weather = preload("res://scripts/weather.gd")
const Audio = preload("res://scripts/sound.gd")
const HUD = preload("res://scripts/hud.gd")
const Coach = preload("res://scripts/coach.gd")
var route := Route.new()
var stream := Stream.new()
var traffic := Traffic.new()
var bus: Coach = preload("res://scenes/coach.tscn").instantiate()
var controls := ControlSet.new()
var camera := Rig.new()
var optics:=preload("res://scripts/optics.gd").new()
var weather := Weather.new()
var sound := Audio.new()
var radio:=preload("res://scripts/radio.gd").new()
var airspace := preload("res://scripts/airspace.gd").new()
var metro:=preload("res://scripts/metro.gd").new()
var railway := preload("res://scripts/railway.gd").new()
var hud := HUD.new()
var updates := preload("res://scripts/updates.gd").new()
var s := 18.0
var x := 0.0
var speed := 0.0
var yaw := 0.0
var reverse_delay := 0.0
var clock := 0.0
var nose_view := preload("res://scripts/nose_view.gd").new()
var tickets := preload("res://scripts/tickets.gd").new()
var patrol:=preload("res://scripts/patrol.gd").new()
var missions:=preload("res://scripts/missions.gd").new()
var journey := preload("res://scripts/journey.gd").new()
var fare := 0
var clean_metres := 0.0
var contact := false
var clearance := INF
var damage := 0
var parked_time:=0.0
var passengers := 0
var served := 0
var streak := 0
var best_streak := 0
var stop_bonus := 0
var next := 0
var progress := 0.0
var penalty_delay := 0.0
var paused := false
var map_open := false
var previous_view := 0
var complete := false
var message := ""
var timeout := 0.0
var last_signal := -100.0
var horn_held := false
var picker: FileDialog
var custom: ImageTexture
var reduced := true
var roadside := preload("res://scripts/roadside.gd").new()
var toll := preload("res://scripts/toll.gd").new()
var checkpoint := preload("res://scripts/trip_store.gd").new()
var slow_time := 0.0
var protection := false
var graphics_locked:=false
var display_path:="user://coach-display.cfg"

func graphics_preferences(save:bool):
	if not driver_selected: return
	var cfg:=ConfigFile.new()
	if save:
		cfg.set_value("display","locked",graphics_locked)
		cfg.set_value("display","preset",0 if protection else 1 if reduced else 2)
		if cfg.save(display_path)!=OK: notify_driver("Could not save graphics settings")
	elif cfg.load(display_path)==OK and cfg.get_value("display","locked",false)==true:
		graphics_locked=true
		var preset:=clampi(int(cfg.get_value("display","preset",1)),0,2)
		protection=preset==0
		reduced=preset<2
		scale_view()
		apply_frame_limit()

var low_memory := false
var compact_gpu:=false
var session := preload("res://scripts/session_guard.gd").new()
var select_route := false
var cruise := false
var fast := true
var travel_scale := 1.0
var aid := preload("res://scripts/driver_aid.gd").new()
var ride := preload("res://scripts/ride.gd").new()
var hud_elapsed := 0.0

const Network=preload("res://scripts/network.gd")
var free_drive:=false
var driver_selected:=false
@onready var account=get_node("/root/Accounts")

const FPS_LIMITS=[0,30,60,90]
var fps_lock:=0

func frame_target()->int:
	return fps_lock if fps_lock else (30 if reduced else 60)

func apply_frame_limit():
	Engine.max_fps=frame_target()

func _ready():
	driver_selected=Engine.has_meta("driver_slot")
	free_drive=Engine.get_meta("free_drive",false)
	var departure:int=Engine.get_meta("departure",-1)
	if driver_selected:
		checkpoint.enabled=true
		checkpoint.prefix=Network.prefix(Engine.get_meta("driver_slot"),free_drive)
		if account.signed_in():
			checkpoint.cloud=account
			checkpoint.mode="free" if free_drive else "service"
			checkpoint.prefix=account.prefix(free_drive)
		Engine.set_meta("departure",-1)
	session.begin()
	if session.enabled:
		compact_gpu=session.conservative(OS.get_model_name(),OS.get_memory_info().get("physical",0))
		protection=session.last in ["boot","safe","driving"]
	get_tree().auto_accept_quit=false
	get_tree().quit_on_go_back=false
	apply_frame_limit()
	get_viewport().size_changed.connect(scale_view)
	controls.calibrate()
	scale_view()
	add_child(weather)
	add_child(toll)
	stream.route=route
	add_child(stream)
	add_child(bus)
	if session.last!="boot": load_skin(skin_file(),true)
	# A startup failure must not force an endless loop loading the same location.
	var restored:bool = (session.last!="boot" or account.signed_in()) and checkpoint.restore(self)
	graphics_preferences(false)
	if checkpoint.enabled and not restored:
		checkpoint.hold=true
		# Recovery bypasses deserialisation but must still supersede older slots.
		if session.last=="boot":
			for slot in 2:
				checkpoint.serial=maxi(checkpoint.serial,int(checkpoint.read_slot(slot).get("id",0)))
	if driver_selected and (departure>=0 or not restored):
		var choice:Array=Network.ROADS[maxi(0,departure)]
		switch_map(choice[2],choice[3],choice[4],choice[1],true)
		s=20
		restored=false
	stream.update_window(s)
	traffic.route=route
	traffic.stream=stream
	add_child(traffic)
	add_child(camera)
	add_child(optics)
	optics.setup(self)
	optics.settings(self)
	add_child(sound)
	add_child(radio)
	add_child(airspace)
	add_child(railway)
	add_child(metro)
	metro.hide()
	if driver_selected and not restored:
		depart(route.west,20,route.coast,route.inbound,route.city)
	else:
		x=route.lane(s,0)
		if route.depot and s<114:
			x=clampf(checkpoint.saved_x,-route.half(s)+1.36-route.bay_width(s),route.half(s)-1.36)
	place()
	camera.tick(0,bus,controls,0)
	traffic.tick(0,0,s,x,0,0)
	var layer := CanvasLayer.new()
	add_child(layer)
	hud.game=self
	layer.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(updates)
	updates.setup(hud)
	updates.startup_check()
	if session.enabled:
		session.mark("safe" if protection else "driving")
		if session.last=="boot": notify_driver("Recovery   /   Choose a route to start again",6)
		elif protection and restored: notify_driver("Trip restored   /   Low graphics",5)
	if OS.has_feature("android") and not restored and not driver_selected:
		action("Pause")
		select_route=true

func scale_view():
	if OS.has_feature("android"):
		Engine.physics_ticks_per_second=30 if reduced else 60
		# Keep the UI and depth target bounded even on QHD phones. Only
		# explicit Full mode uses a native-resolution canvas.
		var mode:=Window.CONTENT_SCALE_MODE_VIEWPORT if reduced else Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
		if get_window().content_scale_mode!=mode: get_window().content_scale_mode=mode
	var viewport := get_viewport()
	var window := get_window()
	# In viewport stretch mode the render target already uses logical pixels.
	# Applying the cap to the physical size again would halve detail on a QHD panel.
	var pix := viewport.get_visible_rect().size if window.content_scale_mode==Window.CONTENT_SCALE_MODE_VIEWPORT else Vector2(window.size)
	# Keep edges smooth at the capped logical resolution until safe mode.
	viewport.msaa_3d=Viewport.MSAA_DISABLED if reduced else Viewport.MSAA_2X
	var cap := 1056.0 if low_memory else 1200.0 if protection or (compact_gpu and reduced) else (1480.0 if reduced else 1800.0)
	var ratio := minf(cap/maxf(1,pix.x),cap*0.5625/maxf(1,pix.y))
	viewport.scaling_3d_scale=clampf(ratio,0.25,1)
	stream.eco=reduced
	traffic.eco=reduced
	traffic.safe=protection
	stream.set_budget(protection)
	camera.far=330 if protection else 375
	if optics.is_node_ready(): optics.settings(self)
	elif weather.is_node_ready(): weather.budget(reduced)

func protect():
	if graphics_locked and not low_memory: return
	if protection:
		scale_view()
		checkpoint.save(self)
		return
	session.mark("safe")
	reduced=true
	protection=true
	apply_frame_limit()
	scale_view()
	checkpoint.save(self)
	notify_driver("Reduced detail to keep the drive smooth",3)

func _notification(what):
	if what==NOTIFICATION_OS_MEMORY_WARNING and is_node_ready():
		low_memory=true
		hud.trip_map.route=null if not map_open else route
		protect()
	if what==NOTIFICATION_APPLICATION_RESUMED and is_node_ready():
		bus.prime_mirrors()
		session.mark("safe" if protection else "driving")
	if what==NOTIFICATION_WM_CLOSE_REQUEST and is_inside_tree():
		session.mark("safe" if protection else "closed")
		if is_node_ready(): checkpoint.save(self)
		get_tree().quit()
	if what==NOTIFICATION_WM_GO_BACK_REQUEST and is_node_ready():
		action("Pause")
	if what==NOTIFICATION_APPLICATION_PAUSED and is_node_ready():
		session.mark("safe" if protection else "closed")
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED] and is_node_ready():
		radio.suspend()
		if paused or tickets.opened:
			checkpoint.save(self)
		if not paused: action("Pause")

func notify_driver(text: String, duration := 2.5):
	message=text
	timeout=duration

func set_weather(idx: int):
	weather.set_mode(idx)
	weather.budget(reduced)
	if optics.is_node_ready(): optics.settings(self)
	stream.lighting(idx!=0)
	bus.wiping=idx==3
	bus.lamps=1 if idx!=0 else 0

func skin_file()->String:
	if account.signed_in():return account.prefix(false)+"skin.png"
	var slot:int=Engine.get_meta("driver_slot",0)
	return "user://coach.png" if slot==0 else "user://coach_%d.png"%slot

func load_skin(path: String, auto := false):
	if not FileAccess.file_exists(path):
		if not auto:
			notify_driver("Cannot read this file")
		return
	var f := FileAccess.open(path,FileAccess.READ)
	if not f or f.get_length()>12000000 or f.get_length()<32:
		notify_driver("Choose a PNG under 12 MB")
		return
	f.big_endian=true
	f.seek(16)
	var w := f.get_32()
	var h := f.get_32()
	if w>4096 or h>4096 or w*h>8388608:
		notify_driver("PNG too large   /   Try 2048 × 256")
		return
	f.seek(0)
	var image := Image.new()
	if image.load_png_from_buffer(f.get_buffer(f.get_length()))!=OK:
		notify_driver("Unable to decode PNG")
		return
	f.close()
	if w>2048 or h>512:
		image.resize(2048,256,Image.INTERPOLATE_LANCZOS)
	image.generate_mipmaps()
	custom=ImageTexture.create_from_image(image)
	if not auto:
		image.save_png(skin_file())
	bus.livery(3,custom)
	notify_driver("Custom skin loaded")

func pick_skin():
	if not picker:
		picker=FileDialog.new()
		picker.file_mode=FileDialog.FILE_MODE_OPEN_FILE
		picker.access=FileDialog.ACCESS_FILESYSTEM
		picker.use_native_dialog=true
		picker.filters=PackedStringArray(["*.png ; PNG livery ; image/png"])
		picker.file_selected.connect(load_skin)
		add_child(picker)
	picker.popup_centered_ratio(0.82)

func switch_map(west: bool, coast := false, inbound := false, city := "dhaka", depot := false):
	if city==route.city and depot==route.depot and inbound==route.inbound and west==route.west and coast==route.coast: return
	route=Route.new(west,coast,inbound,city,depot)
	toll.PLAZA=route.toll_at
	toll.LINE=toll.PLAZA-13
	bus.inbound=inbound
	bus.coast=coast
	sound.coast=coast
	stream.swap_map(route)
	traffic.route=route
	if optics.is_node_ready(): optics.settings(self)
	sound.west=west
	bus.suburb=69 if city=='savar-back' else 73 if city=='savar' else -1
	bus.west=west
	bus.cabin.set_service(west)
	bus.livery(bus.skin,custom if bus.skin==3 else null)

func depart(west: bool, start: float, coast := false, inbound := false, city := "dhaka"):
	select_route=false
	switch_map(west,coast,inbound,city,driver_selected and start<=20)
	roadside=preload("res://scripts/roadside.gd").new()
	s=start
	toll.reset(free_drive or west and start>toll.LINE)
	parked_time=0
	tickets=preload("res://scripts/tickets.gd").new()
	patrol=preload("res://scripts/patrol.gd").new()
	bus.signal_mode=0
	missions=preload("res://scripts/missions.gd").new()
	journey=preload("res://scripts/journey.gd").new()
	fare=0
	clean_metres=0
	damage=0
	camera.inspect_left=0
	bus.dents.restore(bus,[])
	passengers=0
	served=0
	streak=0
	best_streak=0
	stop_bonus=0
	next=0
	while next<route.stops.size()-1 and route.stops[next].s<s: next+=1
	complete=false
	reset_bus()
	checkpoint.hold=false
	if route.depot:
		camera.change(0)
		x=-route.half(s)-13
		place()
		checkpoint.save(self)
		notify_driver("Terminal   /   Hold GAS to leave your bay",7)
		return
	checkpoint.save(self,start<=18)
	notify_driver(("Dhaka   /   Jatrabari" if coast else "Dhaka   /   Gabtoli") if inbound else "Cox’s Bazar   /   Marine Drive" if coast else "Chapai Nawabganj   /   "+bus.EXPRESS[bus.skin] if west and bus.skin<3 else "Ready to drive")

func action(key: String):
	if radio.opened or key.begins_with("Music"):
		radio.handle(self,key)
		return
	if updates.opened:
		updates.handle(key)
		hud.queue_redraw()
		return
	if key=="Updates" and paused and not map_open and not missions.opened and not tickets.opened:
		updates.show_panel()
		hud.queue_redraw()
		return
	if key=="Save":
		if paused and not complete and not checkpoint.hold and checkpoint.save(self):
			checkpoint.manual_until=Time.get_ticks_msec()+2300
		return
	checkpoint.manual_until=0
	if tickets.opened:
		tickets.handle(self,key)
		return
	if missions.opened:
		if key in ["Missions","Pause"]: missions.toggle(self)
		return
	match key:
		"Drivers","DriversFree":
			if not paused: action("Pause")
			if checkpoint.enabled and not checkpoint.hold and not checkpoint.save(self):
				notify_driver("Save failed")
				return
			session.mark("closed")
			Engine.set_meta("show_departures",key=="DriversFree")
			get_tree().change_scene_to_file.call_deferred("res://scenes/drivers.tscn")
		"Missions":
			if not free_drive: missions.toggle(self)
		"Nose": nose_view.toggle()
		"Tickets": tickets.begin(self)
		"Map":
			if paused and not map_open: return
			if map_open:
				action("Pause")
			else:
				action("Pause")
				map_open=true
				hud.trip_map.prepare(self)
			hud.queue_redraw()
		"Cinema":
			camera.rear=false
			camera.auto_rear=false
			camera.rear_lock=true
			if camera.view==7:
				camera.change(previous_view)
			else:
				previous_view=camera.view
				camera.change(7)
				notify_driver("Cinema   /   Tap End film to return")
		"Repair","Hotel","Diesel","Reserve":
			roadside.start(self,key)
		"CoastRest","WestRest":
			depart(true,1440 if key=="CoastRest" else 1740,key=="CoastRest")
		"Toll":
			if toll.payable(self):
				var charge := mini(fare,toll.PRICE)
				fare-=charge
				journey.toll+=charge
				toll.paid=true
				sound.voices.Fare.play()
				notify_driver("Paid  /  Fare %d Tk  +  Company %d Tk"%[charge,toll.PRICE-charge],4)
				checkpoint.save(self)
		"Routes":
			if not paused: action("Pause")
			select_route=true
		"Back": select_route=false
		"CoxHome","ChapaiHome":
			depart(true,18,key=="CoxHome",true)
		"Coast","Chattogram","Beach","Marine":
			depart(true,{"Coast":18,"Chattogram":233130,"Beach":380040,"Marine":389840}[key],true)
		"Dhaka","Chapai","Jamuna","Rajshahi","Natore":
			depart(key!="Dhaka",{"Dhaka":18,"Chapai":18,"Jamuna":105136,"Natore":203680,"Rajshahi":244385}[key])
		"Wide":
			camera.wide=not camera.wide
			camera.hands=camera.wide
			camera.rear=false
			camera.change(1)
			controls.reset()
		"Layout":
			camera.wide=false
			camera.city_cab=not camera.city_cab
		"Hands": camera.hands=not camera.hands
		"Pace": fast=not fast
		"Cruise":
			cruise=not cruise
			notify_driver("Cruise on   /   Brake to cancel" if cruise else "Cruise off")
		"Pause":
			map_open=false
			select_route=false
			if complete:
				return
			paused=not paused
			if not paused:
				bus.prime_mirrors()
				checkpoint.hold=false
			# Keep pause edits on this device even if it is closed right away.
			checkpoint.save(self)
			sound.mute(paused)
			airspace.audio.stream_paused=paused
			railway.audio.stream_paused=paused
			controls.reset()
		"Flyover":
			camera.change(Rig.FLYOVER)
			depart(true,preload("res://scripts/interchange.gd").DEMO+24,true)
			notify_driver("Flyover   /   Camera to drive in chase view",3)
		"Rush":
			if not camera.wide: action("Wide")
			depart(false,10945)
			notify_driver("Gulistan   /   Wait for green",4)
		"RailRun":
			depart(true,205104)
			route.lines.reset(true)
			notify_driver("Natore   /   Wait for the train")
		"Agargaon","Shahbagh","Sayedabad":
			depart(false,{"Agargaon":3500,"Shahbagh":8240,"Sayedabad":13950}[key])
		"Restart":
			depart(route.west,18,route.coast,route.inbound,route.city)
		"Recover":
			s=maxf(12,minf(s,route.stops[next].s-18))
			if route.depot and s<55: s=20
			reset_bus()
			if route.depot and s==20:
				x=-route.half(s)-13
				place()
		"Mode":
			controls.mode=(controls.mode+1)%3
			controls.reset()
			controls.calibrate()
		"Calibrate":
			controls.calibrate()
			notify_driver("Tilt centred")
		"Rear":
			camera.rear=not camera.rear
			camera.rear_lock=not camera.rear
			camera.auto_rear=false
			camera.reset=true
		"Camera":
			camera.rear=false
			camera.rear_lock=true
			camera.auto_rear=false
			camera.change(camera.view+1)
			notify_driver(Rig.MODES[camera.view],1.1)
		"Weather":
			set_weather((weather.mode+1)%Weather.MODES.size())
			notify_driver(Weather.MODES[weather.mode],1.1)
		"Door":
			if roadside.time_left>0: return
			cruise=false
			if absf(speed)<0.42:
				speed=0
				bus.door_open=not bus.door_open
				if not bus.door_open: tickets.pending=false
			else:
				notify_driver("Stop before opening the door")
		"Wipers": bus.wiping=not bus.wiping
		"Lights": bus.lamps=(bus.lamps+1)%3
		"L glass": bus.windows[0]=not bus.windows[0]
		"R glass": bus.windows[1]=not bus.windows[1]
		"SigL","SigR","Hazard":
			var value := ["SigL","SigR","Hazard"].find(key)+1
			bus.signal_mode=0 if bus.signal_mode==value else value
		"Livery":
			var sequence := bus.BUILTIN+[3] if custom else bus.BUILTIN
			var id: int=sequence[(sequence.find(bus.skin)+1)%sequence.size()]
			bus.livery(id,custom if id==3 else null)
		"Custom": pick_skin()
		"FrameRate":
			fps_lock=FPS_LIMITS[(FPS_LIMITS.find(fps_lock)+1)%FPS_LIMITS.size()]
			apply_frame_limit()
			optics.under=0
			optics.healthy=0
			checkpoint.save(self)
		"GraphicsLock":
			graphics_locked=not graphics_locked
			if graphics_locked:
				optics.economy=0
				optics.under=0
				optics.healthy=0
				slow_time=0
				scale_view()
			graphics_preferences(true)
		"Quality":
			optics.economy=0
			optics.healthy=0
			optics.under=0
			# Low -> Medium -> High -> Low.
			low_memory=false
			if protection:
				protection=false
			elif reduced:
				reduced=false
			else:
				reduced=true
				protection=true
			session.mark("safe" if protection else "driving")
			slow_time=0
			scale_view()
			apply_frame_limit()
			graphics_preferences(true)

func reset_bus():
	bus.prime_mirrors()
	route.lines.reset()
	hud.mirror_zoom=0
	tickets.pending=false
	airspace.clear()
	map_open=false
	roadside.cancel()
	contact=false
	clearance=INF
	camera.impact=0
	camera.inspect_left=0
	aid=preload("res://scripts/driver_aid.gd").new()
	ride=preload("res://scripts/ride.gd").new()
	cruise=false
	sound.last_call=-1
	sound.last_request=-1
	sound.last_boarding=-1
	sound.departure_pending=false
	for id in ["Caller","Rider"]: sound.voices[id].stop()
	traffic.clear()
	camera.reset=true
	camera.rear=false
	camera.reverse_view(false)
	controls.reset()
	speed=0
	yaw=0
	x=route.lane(s,0)
	progress=0
	bus.door_open=false
	bus.door_slide=0
	clock=0
	railway.audio.stream_paused=false
	railway.hide()
	metro.hide()
	railway.audio.stop()
	last_signal=-100
	penalty_delay=0
	reverse_delay=0
	paused=false
	sound.mute(false)
	stream.update_window(s)
	place()
	notify_driver("Ready to drive")

func crash(strength: float,side := 0.0,along := 5.2,divider := false):
	clean_metres=0
	cruise=false
	if penalty_delay>0:
		return
	streak=0
	penalty_delay=1.45
	var cost := mini(fare,20+roundi(4*strength))
	var before:=damage
	damage=mini(100,damage+ceili(strength*1.7))
	camera.show_hit(side,along,damage-before)
	bus.dents.impact(bus,strength,side,along)
	missions.fault()
	patrol.impact(self,strength,side)
	if strength>=patrol.HEAVY_IMPACT: sound.voices.Crunch.play()
	journey.impacts+=cost
	if passengers>0: journey.comfort=maxf(0,journey.comfort-5-strength*2)
	fare=maxi(0,fare-cost)
	var force := clampf(strength/13.0,0.16,1.0)
	if divider:
		speed*=1.0-clampf(strength*0.085,0.12,0.74)
	else:
		speed*=maxf(0,0.55-strength*0.052)
	bus.bounce=0.54*force
	ride.roll_rate+=side*force*0.65
	ride.pitch_rate-=signf(along)*force*0.4
	camera.impact=0.18+0.64*force
	camera.kick=side
	var frame := route.pose(s,x).rotated_local(Vector3.UP,yaw)
	weather.sparks.position=frame*Vector3(side*1.36,0.62,-along)
	weather.sparks.direction=frame.basis*Vector3(-side,0.85,signf(speed)).normalized()
	weather.sparks.initial_velocity_max=4+5*force
	weather.sparks.restart()
	if strength>=4:
		weather.debris.position=weather.sparks.position
		weather.debris.direction=weather.sparks.direction
		weather.debris.initial_velocity_max=2.8+force*3.4
		weather.debris.restart()
	if strength>=patrol.HEAVY_IMPACT:
		ride.vertical_rate+=force*0.83
		# A nearby following driver brakes after seeing the crash.
		for car in traffic.active:
			if car.dir==1 and car.s<s and s-car.s<46 and absf(car.x-x)<3.3:
				car.brake_time=maxf(car.brake_time,1.8)
				car.reaction=maxf(car.reaction,1.6)
	sound.voices.Thud.play()
	var reason := "Divider" if divider else "Impact"
	notify_driver("%s  /  Damage %d%%"%[reason,damage]+("  /  −%d Tk"%cost if cost else ""))

func drive(dt: float):
	var old := s
	var load_ratio := passengers/42.0
	var thrust := ride.power(speed,dt,load_ratio)
	var grade := (route.center(s+5).y-route.center(s-5).y)*0.1
	var resistance := 0.14+speed*speed*0.00019+9.81*grade
	var before := speed
	if patrol.active() and absf(speed)<0.28 and controls.brake:
		reverse_delay=0
	if controls.accel and cruise: cruise=false
	var wet := weather.mode==3
	ride.brake_line=move_toward(ride.brake_line,1 if controls.brake else 0,dt*((5.2+2.5*smoothstep(4,17,absf(speed))) if controls.brake else 7.5))
	if controls.brake: cruise=false
	if not cruise:
		aid.command=0
		aid.braking=false
	aid.scan(self,dt,wet,load_ratio)
	var shoulder := maxf(-route.half(s)-x,x-3*route.half(s)-route.median(s))
	var rough := route.west and shoulder> -0.45 and route.bay_width(s)<1.0
	if rough:
		resistance+=minf(3.1,0.42+speed*speed*0.005)
	if not roadside.activity.is_empty() or bus.door_open or bus.door_slide>0:
		speed=0
	elif route.west and roadside.fuel<=0:
		speed=move_toward(speed,0,dt*3.2)
		cruise=false
	elif controls.brake:
		if speed>0.02:
			var braking := (4.85 if wet else 7.05)*(1+0.18*smoothstep(25,50,speed))*ride.brake_line*(0.71 if rough else 1.0)/(1.0+load_ratio*0.12)
			braking*=0.68+0.32*smoothstep(0.6,5,speed)
			speed=move_toward(speed,0,dt*maxf(0.4,braking+minf(resistance,0.65)))
			reverse_delay=0
		else:
			reverse_delay=0 if controls.accel else reverse_delay+dt
			if reverse_delay>0.82: speed=move_toward(speed,-4.8,dt*1.75)
	elif cruise:
		speed=aid.control(self,dt,thrust-resistance,wet,load_ratio)
		if not free_drive and absf(route.stops[next].s-s)<2 and speed<0.1: cruise=false
	elif controls.accel:
		reverse_delay=0
		speed=move_toward(speed,200.0/3.6-damage*0.084,dt*(3.6 if speed<0 else maxf(0.13,thrust-resistance)))
	else:
		reverse_delay=0
		speed=move_toward(speed,0,dt*(1.0 if speed<0 else maxf(0.06,0.21+resistance)))
	if rough:
		speed=move_toward(speed,clampf(speed,-4,7.5 if wet else 9.7),dt*2.2)
	if route.west and not route.coast and (not toll.paid or toll.lift<1) and old<=toll.LINE and old>toll.LINE-220:
		var remaining := toll.LINE-old
		speed=minf(speed,minf(sqrt(3.8*remaining),remaining/maxf(2*dt,0.001)))
		if remaining<0.08:
			speed=minf(0,speed)
			cruise=false
	if route.west and route.lines.closed:
		var dir:=1 if speed>=0 else -1
		var gap:=route.lines.room(s,dir,route.lines.COACH_BUFFER)
		if gap<250:
			var cap:=minf(sqrt(4.8*gap),gap/maxf(0.001,dt*2.0))
			speed=dir*minf(absf(speed),cap)
			if gap<0.12:
				speed=0
				cruise=false
	if route.depot and old<108:
		speed=minf(speed,5.5+smoothstep(55,108,old)*10)
	ride.acceleration=lerpf(ride.acceleration,(speed-before)/dt,1-exp(-dt*9)) if dt>0 else 0.0
	travel_scale=1.0+smoothstep(5.0,16.5,speed) if fast and not (route.depot and old<108) else 1.0
	# Lateral dynamics in the road frame. With the wheel centred the
	# steering assist follows the current curvature, preserving lateral offset.
	# Steering can turn the front tyres at rest. Heading needs wheel travel.
	var velocity := absf(speed)
	var steer := -controls.road_input(speed)*minf(0.53,(3.65-0.9*smoothstep(24,55,velocity))/maxf(velocity,1))
	if contact and steer*speed<0: steer=0
	var response := minf(velocity*0.42,3.2 if wet else 3.85)
	if absf(steer)<absf(yaw) or steer*yaw<0: response*=1.48
	yaw=lerpf(yaw,steer,1-exp(-dt*response))
	s=clampf(s+cos(yaw)*speed*dt*travel_scale,7,route.length-8)
	# Preserve lane position while the carriageway tapers or opens out.
	x+=route.half(old)-route.half(s)
	x-=sin(yaw)*speed*dt
	# Follow the painted exit curve in the road frame, leaving room to steer.
	if route.depot and minf(old,s)<108 and (old>=54 or x+route.half(s)< -5):
		var offset:=x+route.half(s)
		x+=(smoothstep(54,108,s)-smoothstep(54,108,old))*14.7*(1-smoothstep(1.7,3.4,offset))
		if s<54 and offset< -5:
			var room:=1.6+smoothstep(30,40,s)*1.0
			x=clampf(x,-route.half(s)-13-room,-route.half(s)-13+room)
	# Project the coach corners onto the road normal, including tail swing.
	var half := route.half(s)
	var span := 1.36*cos(yaw)+5.28*absf(sin(yaw))
	var right := half+route.inner(s)
	var verge := route.verge(s)
	var left := -half+1.36-maxf(verge,route.bay_width(s))
	var divider := route.has_divider(s)
	if route.open_center(s):
		right=half+(half*2+route.median(s)+verge)*route.passing_space(s)
	var nose := 5.18 if yaw<=0 else -5.18
	# Guide a parallel coach through the narrowing end of a passing strip.
	if divider and route.inner(old)>route.inner(s) and x>half-1.36 and absf(yaw)<0.025:
		x=minf(x,right-span-0.025)
	var limit := right-span
	clearance=maxf(0,limit-x) if divider else INF
	if divider and x>=limit and velocity<=0.25:
		x=limit
		yaw=0
	elif divider and x>=limit:
		if not contact:
			var lateral := velocity*absf(sin(yaw))
			crash(maxf(0.8,lateral*1.8+velocity*0.12),1.0,nose,true)
		contact=true
		x=limit-0.015
		yaw=0
	elif not divider or (clearance>0.28 and controls.turn*speed<=0):
		contact=false
	if x<left or x>right-1.36:
		x=clampf(x,left,right-1.36)
		yaw=0
	if not contact and penalty_delay<=0 and not complete:
		clean_metres+=maxf(0,s-old)
		if clean_metres>=1000:
			clean_metres-=1000
			fare+=50
			notify_driver("Clean kilometre   /   +50 Tk")
	if s<=7 and speed<0:
		speed=0
	ride.spring(dt,route,old,s,x,speed,controls.turn,load_ratio)
	if rough:
		ride.vertical_rate+=sin(s*1.7)*dt*minf(absf(speed)*0.39,4.0)
	journey.tick(self,dt,s-old)
	missions.flash=maxf(0,missions.flash-dt)
	roadside.tick(self,dt,s-old)
	if ride.strike:
		sound.voices.Rattle.play()
		speed*=0.984
	for key in stream.signals:
		for sig in stream.signals[key]:
			if not free_drive and old<sig[0] and s>=sig[0] and route.red(sig[0],clock) and absf(sig[0]-last_signal)>20:
				missions.fault()
				journey.fines+=mini(fare,30)
				fare=maxi(0,fare-30)
				last_signal=sig[0]
				notify_driver("Red light   /   −30 Tk")
	for f in route.road_events.get(floori(s/200),[]):
		if f.kind=="bump" and old<f.s and s>=f.s:
			bus.bounce=minf(0.57,speed*0.04)
			speed*=0.79

func service(dt: float):
	var stop: Dictionary=route.stops[next]
	if absf(s-stop.s)<11 and absf(speed)<0.08 and x<route.lane(s,0)+1.3 and not bus.door_open and roadside.time_left<=0 and not tickets.opened:
		parked_time+=dt
		if parked_time>=1.5 and traffic.boarding_clear(stop.s,s+4.45,x-1.35):
			action("Door")
	else: parked_time=0
	if s>stop.s+14:
		tickets.pending=false
		if next==route.stops.size()-1:
			s=stop.s+14
			speed=minf(speed,0)
			notify_driver("Reverse to the final stop")
		else:
			next+=1
			progress=0
			streak=0
			notify_driver("Missed  /  "+stop.name)
		return
	if absf(s-stop.s)<11 and absf(speed)<0.1 and x<route.lane(s,0)+1.3 and bus.door_slide>=0.98:
		if progress==0 and not traffic.boarding_clear(stop.s,s+4.45,x-1.35):
			notify_driver("Waiting for a clear boarding path",0.6)
			return
		progress=minf(1,progress+dt/3.4)
		if progress>=1:
			var off := tickets.leaving(self)
			var manual := tickets.pending
			var sale := tickets.settle(self,off)
			var on := sale.x
			passengers+=on-off
			journey.boarded+=on
			var earned := sale.y
			var precise := absf(s-stop.s)<=2.0 and absf(x-route.lane(s,0))<=0.8
			streak=streak+1 if precise else 0
			best_streak=maxi(best_streak,streak)
			var bonus := mini(streak,5)*10
			stop_bonus+=bonus
			fare+=earned+bonus
			missions.boarding(self,manual,precise,on)
			served+=1
			sound.voices.Fare.play()
			sound.departure_pending=next<route.stops.size()-1
			if manual:
				notify_driver("%d tickets   /   +%d Tk   /   Bonus %d Tk   /   Close door"%[on,earned,bonus],4)
			elif bonus>0:
				notify_driver("%d on  /  +%d Tk fare  /  +%d Tk bonus  /  Close door"%[on,earned,bonus],4)
			else:
				notify_driver("+%d Tk    /    %d on    %d off    /    Close door"%[earned,on,off],4)
			progress=0
			if next==route.stops.size()-1:
				complete=true
				sound.mute(true)
				airspace.audio.stream_paused=true
				railway.audio.stream_paused=true
				paused=true
				controls.reset()
			else:
				next+=1
			checkpoint.save(self)
	else:
		progress=0

func heading()->float:
	if route.depot and s>54 and s<108:
		var t:=(s-54)/54.0
		return yaw-atan(14.7*6*t*(1-t)/54)*(1-smoothstep(1.7,3.4,x+route.half(s)))
	return yaw

func place():
	bus.transform=route.pose(s,x)
	bus.rotate_object_local(Vector3.UP,heading())
	bus.ground.global_transform=bus.global_transform
	weather.on_road(bus.global_transform,speed,clock)
	bus.wet_glow.visible=bus.brakes.visible and weather.mode in [2,3]
	bus.rotate_object_local(Vector3.BACK,ride.roll)
	bus.rotate_object_local(Vector3.RIGHT,ride.pitch)
	bus.position.y+=ride.height
	for wheel in bus.wheels:
		var hub: Vector3=wheel.position
		wheel.position.y=0.545-ride.height+hub.z*ride.pitch-hub.x*ride.roll
	bus.position.y+=absf(sin(clock*23))*bus.bounce*0.34+0.024

func _physics_process(dt):
	if paused:
		return
	clock+=dt
	timeout=maxf(0,timeout-dt)
	penalty_delay=maxf(0,penalty_delay-dt)
	controls.tick(dt,speed)
	if controls.horn and not horn_held:
		if traffic.hear_horn(s,x,bus.signal_mode)>0:
			notify_driver("Horn heard   /   Watch for indicators",1.65)
	horn_held=controls.horn
	toll.tick(self,dt)
	if route.west: route.lines.advance(self,dt)
	var previous:=s
	var prior_signal:=last_signal
	drive(dt)
	stream.update_window(s)
	stream.tick(clock)
	traffic.wet=weather.mode==3
	traffic.player_lamps=bus.lamps!=0
	traffic.indicator=bus.signal_mode
	traffic.pace=travel_scale
	airspace.tick(dt,self)
	railway.tick(self)
	metro.update_train(self,dt)
	traffic.tick(dt,clock,s,x,speed,progress,heading())
	if traffic.hit>0:
		crash(traffic.hit,traffic.hit_side,traffic.hit_along)
	patrol.tick(self,dt)
	if not free_drive and penalty_delay<=0 and last_signal==prior_signal and not patrol.active(): missions.add(self,3,s-previous)
	if free_drive:
		while next<route.stops.size()-1 and s>route.stops[next].s: next+=1
		while next>0 and s<route.stops[next-1].s: next-=1
		if s>=route.length-10 and speed>0:
			speed=0
			cruise=false
			action("Pause")
			return
	else:
		service(dt)
	if not free_drive and route.city=="dhaka": sound.cabin(route.stops.size()-1-next if route.inbound else next,route.stops[next].s-s,progress,next==route.stops.size()-1,tickets.pending,passengers)
	checkpoint.tick(self,dt)
	bus.distance_scale=travel_scale
	bus.tick(dt,speed,controls.turn,controls.brake or progress>0 or ride.acceleration< -1)
	if not bus.door_open and bus.door_slide<=0.01: sound.door_closed()
	bus.people(passengers,controls.turn)
	bus.needles[1].rotation.z=2.22-ride.rpm*0.00138
	sound.rpm=ride.rpm
	place()
	var nearby := sound.surroundings(self,dt)
	var sea_volume := -70.0
	if route.coast and s>383200:
		sea_volume=-18.0 if camera.view==1 else -10.0
		if camera.view==1: sea_volume+=8*maxf(bus.slide[0],bus.slide[1])
	sound.voices.Surf.volume_db=move_toward(sound.voices.Surf.volume_db,sea_volume,dt*36)
	sound.tick(speed,controls.accel or aid.command>0.15,controls.brake or aid.braking,controls.horn,traffic.horn,weather.mode==3,maxf(bus.slide[0],bus.slide[1]),nearby)

func _process(dt):
	if not paused:
		nose_view.update(self,dt)
		camera.reverse_view(speed< -0.04 and (reverse_delay>0.82 or camera.auto_rear))
		camera.seat_pitch=ride.pitch
		camera.seat_roll=ride.roll
		camera.station=s
		camera.road=route
		camera.seaside=route.coast and s>=383200
		camera.tick(minf(dt,0.05),bus,controls,speed)
		optics.tick(self,dt)
		if camera.view==1 and not camera.rear:
			bus.reflect_road(dt,reduced,protection)
		elif bus.mirror_warmup<3:
			bus.prime_mirrors()
		if OS.has_feature("android") and not protection and not graphics_locked:
			slow_time=clampf(slow_time+minf(dt,0.12)*(1.0 if dt>0.052 else -0.55),0,8)
			if optics.economy==2 and slow_time>(1.8 if compact_gpu else 3.0): protect()
		weather.rain.global_position=camera.global_position+Vector3.UP*7-camera.global_basis.z*6
	hud_elapsed+=dt
	if not paused or hud_elapsed>=0.08:
		hud_elapsed=0
		hud.queue_redraw()
