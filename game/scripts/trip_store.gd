extends RefCounted

# Two alternating slots ensure an interrupted save leaves a complete previous
# checkpoint. State is deliberately small and contains no device identifiers.
var prefix := "user://trip"
var cloud
var mode:="service"
var saved_x:=0.0
var serial := 0
var elapsed := 0.0
var enabled := OS.has_feature("android")
# During startup recovery keep both checkpoints intact until a route is chosen.
var hold := false
var failed := false
var manual_until := 0

func label() -> String:
	if cloud and not failed:return cloud.status()
	if failed: return "Save failed  /  Retry"
	if Time.get_ticks_msec()<manual_until: return "Saved on this phone"
	return "Save on phone"

func preference(data:Dictionary, key:String, fallback:float, low:float, high:float) -> float:
	var n=data.get(key)
	if typeof(n) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(n): return fallback
	return clampf(n,low,high)


func read_slot(i: int) -> Dictionary:
	var path := "%s%d.json"%[prefix,i]
	if not FileAccess.file_exists(path): return {}
	var file := FileAccess.open(path,FileAccess.READ)
	if not file or file.get_length()>2048: return {}
	var doc := JSON.new()
	if doc.parse(file.get_as_text())!=OK: return {}
	return validated(doc.data)

func validated(data)->Dictionary:
	if typeof(data)!=TYPE_DICTIONARY: return {}
	for key in ["id","metres","next","served","fare","damage","passengers","paint"]:
		if not (typeof(data.get(key)) in [TYPE_FLOAT,TYPE_INT]) or not is_finite(data[key]): return {}
	return data

func restore(game) -> bool:
	if not enabled: return false
	var data := read_slot(0)
	var other := read_slot(1)
	if other.get("id",-1)>data.get("id",-1): data=other
	if cloud:data=validated(cloud.trips.get(mode,{}))
	if data.is_empty(): return false
	serial=int(data.id)
	# Missing keys preserve the defaults on a pre-1.29.1 install.
	game.controls.mode=int(preference(data,"steer",0,0,2))
	game.controls.sensitivity=preference(data,"sensitivity",1.45,0.5,3.0)
	game.fast=data.get("fast",true)==true
	if not game.protection and int(data.get("graphics",1)) in [0,1,2]:
		var preset:=int(data.get("graphics",1))
		game.protection=preset==0
		game.reduced=preset<2
		game.apply_frame_limit()
		game.scale_view()
	var limit:=int(preference(data,"fps_lock",0,0,90))
	game.fps_lock=limit if limit in game.FPS_LIMITS else 0
	game.apply_frame_limit()
	game.camera.city_cab=data.get("city_cab",true)==true
	game.camera.wide=data.get("wide",false)==true
	game.camera.hands=data.get("hands",game.camera.wide)==true
	if game.camera.wide or data.get("cockpit",false)==true: game.camera.change(1)
	if data.has("weather"): game.set_weather(int(preference(data,"weather",0,0,4)))
	if int(data.paint) in game.bus.BUILTIN: game.bus.livery(int(data.paint))
	# Never interpret metres from a retired corridor as progress on another road.
	if not data.get("west",false) and data.get("city","")!="mirpur-v3": return false
	var minimum:=12 if data.get("active",false)==true else 23
	var city=str(data.get("alignment","dhaka"))
	if not game.Network.valid(city): return false
	saved_x=preference(data,"lateral",0,-24,24)
	if data.metres>=minimum: game.switch_map(data.get("west",false)==true,data.get("coast",false)==true,data.get("inbound",false)==true,city,data.get("depot",false)==true)
	if data.metres<minimum or data.metres>=game.route.length or data.next<0 or data.next>=game.route.stops.size():
		return false
	game.next=int(data.next)
	game.s=clampf(data.metres,12,game.route.length-8 if game.free_drive else game.route.stops[game.next].s+8)
	game.toll.reset(game.free_drive or game.route.west and (game.s>game.toll.LINE or data.get("paid",false)==true))
	game.roadside.cancel()
	game.roadside.fuel=clampf(float(data.get("fuel",110)),0,180)
	game.roadside.rested=clampi(int(data.get("rested",0)),0,127)
	game.journey.restore(data.get("journey",[]))
	game.missions.restore(data.get("missions",[]))
	game.patrol.restore(game,data.get("patrol",[]))
	game.fare=clampi(int(data.fare),0,100000)
	game.served=clampi(int(data.served),0,game.next)
	game.streak=clampi(int(data.get("streak",0)),0,game.served)
	game.best_streak=clampi(int(data.get("best",0)),game.streak,game.served)
	game.stop_bonus=clampi(int(data.get("bonus",0)),0,50*game.served)
	game.damage=clampi(int(data.damage),0,100)
	game.bus.dents.restore(game.bus,data.get("dents",[[game.damage/1.7,0,5.2]] if game.damage>0 else []) if game.damage>0 else [])
	game.passengers=clampi(int(data.passengers),0,42)
	game.tickets.booked.clear()
	var seats: int=game.passengers
	if typeof(data.get("booked"))==TYPE_DICTIONARY:
		for key in data.booked:
			if not key.is_valid_int() or int(key)<0 or int(key)>=game.route.stops.size(): continue
			if typeof(data.booked[key]) not in [TYPE_FLOAT,TYPE_INT]: continue
			var n := clampi(int(data.booked[key]),0,seats)
			if n>0: game.tickets.booked[str(int(key))]=n
			seats-=n
	game.notify_driver("Trip restored   /   Press Gas to continue",5.0)
	return true

func save(game, reset := false) -> bool:
	if not enabled or hold: return false
	elapsed=0
	var next_id:=serial+1
	var path:="%s%d.json"%[prefix,next_id%2]
	var temp:=path+".tmp"
	failed=true
	var file:=FileAccess.open(temp,FileAccess.WRITE)
	if not file: return false
	var payload:=JSON.stringify({"fps_lock":game.fps_lock,"alignment":game.route.city,"depot":game.route.depot,"lateral":game.x,"city":"mirpur-v3","graphics":0 if game.protection else (1 if game.reduced else 2),"patrol":game.patrol.save(),"missions":game.missions.values,"journey":game.journey.save(),"id":next_id,"metres":0 if reset or game.complete else game.s,
		"active":not reset and not game.complete,"steer":game.controls.mode,"sensitivity":game.controls.sensitivity,
		"fast":game.fast,"city_cab":game.camera.city_cab,"cockpit":game.camera.view==1,"weather":game.weather.mode,
		"fuel":game.roadside.fuel,"rested":game.roadside.rested,"paid":game.toll.paid,"next":game.next,"fare":game.fare,"damage":game.damage,"dents":game.bus.dents.hits,"served":game.served,
		"streak":game.streak,"best":game.best_streak,"bonus":game.stop_bonus,
		"booked":game.tickets.booked,"passengers":game.passengers,"paint":game.bus.skin,"wide":game.camera.wide,"hands":game.camera.hands,"west":game.route.west,"coast":game.route.coast,"inbound":game.route.inbound})
	if payload.to_utf8_buffer().size()>2048:
		file.close()
		return false
	file.store_string(payload)
	file.flush()
	var ok:=file.get_error()==OK
	file.close()
	if not ok or FileAccess.get_file_as_string(temp)!=payload: return false
	if DirAccess.rename_absolute(ProjectSettings.globalize_path(temp),ProjectSettings.globalize_path(path))!=OK: return false
	serial=next_id
	if cloud:cloud.submit(mode,JSON.parse_string(payload))
	failed=false
	return true

func tick(game, dt: float):
	if not enabled: return
	elapsed+=dt
	if elapsed>=20: save(game)
