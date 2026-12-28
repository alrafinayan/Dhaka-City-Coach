extends "res://scripts/hud.gd"

const Network=preload("res://scripts/network.gd")
var driver_font:=FontVariation.new()
var names:=ConfigFile.new()
var slot:=0
var free_drive:=false
var field:=LineEdit.new()
var choose:=false
var warning:=""
var busy:=false

func _ready():
	get_tree().quit_on_go_back=true
	get_tree().auto_accept_quit=true
	names.load("user://drivers.cfg")
	slot=clampi(int(Engine.get_meta("driver_slot",0)),0,5)
	choose=Engine.get_meta("show_departures",false)
	Engine.set_meta("show_departures",false)
	free_drive=Engine.get_meta("free_drive",false)
	driver_font.base_font=FONT
	driver_font.fallbacks=[BN]
	field.max_length=14
	field.placeholder_text="Your name"
	field.add_theme_font_size_override("font_size",24)
	field.add_theme_font_override("font",driver_font)
	field.text_submitted.connect(func(_value): field.release_focus())
	add_child(field)
	select(slot)

func select(i:int):
	slot=i
	field.text=driver(i)
	warning=""
	queue_redraw()

func driver(i:int)->String:
	return names.get_value("drivers",str(i),"Driver %02d"%(i+1))

func _draw():
	ws=size
	zones.clear()
	draw_rect(Rect2(Vector2.ZERO,ws),Color("06141f"))
	var p:=(ws-Vector2(1020,628))*0.5
	panel(Rect2(p,Vector2(1020,628)),Color("0e2434"),28,LINE)
	draw_texture_rect(preload("res://art/icon.png"),Rect2(p+Vector2(34,23),Vector2(74,74)),false)
	txt(p+Vector2(126,53),"DHAKA    /    CITY COACH",17,LIME)
	txt(p+Vector2(125,87),"Departure board" if choose else "Who’s driving?",30)
	field.visible=not choose
	if busy:
		txt(ws*0.5,"Preparing your coach…",30,LIME,1)
		return
	if choose:
		button("Back",Rect2(p+Vector2(754,32),Vector2(230,60)),"Change driver")
		button("Service",Rect2(p+Vector2(36,118),Vector2(459,56)),"Passenger service",not free_drive)
		button("Free",Rect2(p+Vector2(510,118),Vector2(474,56)),"Free Drive",free_drive)
		txt(p+Vector2(38,201),"No boarding or toll stops. Switch roads from Pause." if free_drive else "Board passengers at the green stop and collect fares.",17,MUTED)
		for i in Network.ROADS.size():
			var pos:=p+Vector2(36+474*(i%2),220+55*floori(i/2.0))
			button("Road"+str(i),Rect2(pos,Vector2(460,48)),Network.ROADS[i][0])
		txt(p+Vector2(38,584),"New departure replaces this mode’s trip.",16,GOLD)
		button("Resume",Rect2(p+Vector2(510,559),Vector2(460,50)),"Continue / Start at Uttara",true)
	else:
		txt(p+Vector2(40,154),"LOCAL PROFILES    /    SEPARATE SAVES",16,MUTED)
		for i in 6:
			var pos:=p+Vector2(38+302*(i%2),184+112*floori(i/2.0))
			button("Slot"+str(i),Rect2(pos,Vector2(284,96)),"",i==slot)
			txt(pos+Vector2(20,29),"PLAYER    %02d"%(i+1),14,LIME if i==slot else MUTED)
			txt(pos+Vector2(20,68),driver(i),22,SNOW,0,driver_font)
		txt(p+Vector2(674,209),"Driver name",19)
		field.position=p+Vector2(674,228)
		field.size=Vector2(306,64)
		txt(p+Vector2(674,333),warning if warning else "Saved on this device",16,RED if warning else MUTED)
		button("Enter",Rect2(p+Vector2(674,404),Vector2(306,100)),"Choose a drive   →",true)
		txt(p+Vector2(40,575),"Player 01 keeps your previous passenger trip. Anyone using this phone can select a profile.",17,MUTED)

func handle(id:String):
	if busy:return
	if id.begins_with("Slot"): select(int(id.substr(4)))
	elif id=="Enter":
		var title:=field.text.strip_edges()
		if title.is_empty():
			warning="Enter a name"
		else:
			names.set_value("drivers",str(slot),title)
			if names.save("user://drivers.cfg")==OK:
				field.release_focus()
				choose=true
			else: warning="Could not save profile"
	elif id=="Back": choose=false
	elif id in ["Free","Service"]: free_drive=id=="Free"
	elif id=="Resume" or id.begins_with("Road"):
		busy=true
		queue_redraw()
		Engine.set_meta("driver_slot",slot)
		Engine.set_meta("free_drive",free_drive)
		Engine.set_meta("departure",-1 if id=="Resume" else int(id.substr(4)))
		await get_tree().process_frame
		await get_tree().process_frame
		get_tree().change_scene_to_file.call_deferred("res://scenes/main.tscn")
	queue_redraw()

func _input(event):
	if event is InputEventScreenTouch or (event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT):
		if event.pressed:
			for id in zones:
				if zones[id].has_point(event.position):
					get_viewport().set_input_as_handled()
					handle(id)
					return
