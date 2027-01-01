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
var guest:=false
var updater:=preload("res://scripts/updates.gd").new()
var email:=LineEdit.new()
var password:=LineEdit.new()
@onready var account=get_node("/root/Accounts")

func refresh_login():
	if account.signed_in():
		choose=true
		guest=false
		email.clear()
		password.clear()
	queue_redraw()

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
	guest=Engine.get_meta("guest",false)
	account.changed.connect(refresh_login)
	for entry in [email,password]:
		add_child(entry)
		entry.size=Vector2(596,60)
		entry.add_theme_font_size_override("font_size",23)
		entry.max_length=254
		entry.virtual_keyboard_type=LineEdit.KEYBOARD_TYPE_EMAIL_ADDRESS if entry==email else LineEdit.KEYBOARD_TYPE_PASSWORD
	email.placeholder_text="Email address"
	password.placeholder_text="Password"
	password.secret=true
	password.context_menu_enabled=false
	email.text_submitted.connect(func(_s):password.grab_focus())
	password.text_submitted.connect(func(_s):handle("Login"))
	refresh_login()
	add_child(updater)
	updater.setup(self)
	updater.startup_check()

func _process(_dt):
	if updater.opened: queue_redraw()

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
	if updater.opened:
		for entry in [email,password,field]: entry.hide()
		updater.render(self)
		return
	var p:=(ws-Vector2(1020,628))*0.5
	panel(Rect2(p,Vector2(1020,628)),Color("0e2434"),28,LINE)
	draw_texture_rect(preload("res://art/icon.png"),Rect2(p+Vector2(34,23),Vector2(74,74)),false)
	txt(p+Vector2(126,53),"DHAKA    /    CITY COACH",17,LIME)
	var login:bool=not account.signed_in() and not guest
	email.visible=login
	password.visible=login
	field.visible=guest and not choose
	if login:
		txt(p+Vector2(125,87),"Driver account",30)
		email.position=p+Vector2(212,148)
		password.position=p+Vector2(212,224)
		txt(p+Vector2(510,324),account.message if account.message else "Use 8 or more characters for a new password.",17,GOLD if account.message else MUTED,1)
		if not account.busy:
			button("Login",Rect2(p+Vector2(212,352),Vector2(288,65)),"Sign in",true)
			button("Create",Rect2(p+Vector2(520,352),Vector2(288,65)),"Create account")
			button("Guest",Rect2(p+Vector2(212,493),Vector2(596,58)),"Play offline   /   Previous local profiles")
		txt(p+Vector2(510,459),"Online trips sync across phones. Offline profiles stay on this device.",17,MUTED,1)
		txt(p+Vector2(510,588),"Passwords are never saved on this phone. Sign in again after closing the game.",16,MUTED,1)
		return
	if account.signed_in() and account.conflict:
		txt(p+Vector2(125,87),"Choose a save",30)
		txt(p+Vector2(510,235),"A second device changed your trip. The selected copy replaces the other.",20,GOLD,1)
		button("Cloud",Rect2(p+Vector2(170,309),Vector2(320,70)),"Keep cloud saves",true)
		button("Local",Rect2(p+Vector2(530,309),Vector2(320,70)),"Keep this phone’s saves")
		txt(p+Vector2(510,458),account.message,17,MUTED,1)
		return
	txt(p+Vector2(125,87),"Departure board" if choose else "Who’s driving?",30)

	if busy:
		txt(ws*0.5,"Preparing your coach…",30,LIME,1)
		return
	if choose:
		if account.signed_in():
			txt(p+Vector2(720,70),account.address.left(22)+"    •    "+account.status(),16,LIME,2)
			button("Logout",Rect2(p+Vector2(754,32),Vector2(230,60)),"Syncing…" if account.busy else "Sign out")
		else:button("Back",Rect2(p+Vector2(754,32),Vector2(230,60)),"Change driver")
		button("Service",Rect2(p+Vector2(36,118),Vector2(459,56)),"Passenger service",not free_drive)
		button("Free",Rect2(p+Vector2(510,118),Vector2(474,56)),"Free Drive",free_drive)
		txt(p+Vector2(38,201),"No boarding or toll stops. Switch roads from Pause." if free_drive else "Board passengers at the green stop and collect fares.",17,MUTED)
		for i in Network.ROADS.size():
			var pos:=p+Vector2(36+474*(i%2),220+55*floori(i/2.0))
			button("Road"+str(i),Rect2(pos,Vector2(460,48)),Network.ROADS[i][0])
		txt(p+Vector2(38,584),"Pick a route to leave its terminal and replace this trip.",16,GOLD)
		button("Resume",Rect2(p+Vector2(510,559),Vector2(460,50)),"Continue / Uttara terminal",true)
	else:
		button("Online",Rect2(p+Vector2(742,30),Vector2(240,62)),"Sign in online")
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
	if updater.opened:
		updater.handle(id)
		queue_redraw()
		return
	if id in ["Login","Create"]:
		var secret:=password.text
		password.clear()
		password.release_focus()
		account.authenticate(email.text.strip_edges(),secret,id=="Create")
		return
	if id=="Logout":
		if account.busy:return
		choose=false
		guest=false
		Engine.set_meta("guest",false)
		Engine.remove_meta("driver_slot")
		Engine.set_meta("free_drive",false)
		account.logout()
		return
	if id in ["Local","Cloud"]:
		account.resolve(id=="Local")
		return
	if id in ["Guest","Online"]:
		guest=id=="Guest"
		choose=false
		password.clear()
		email.clear()
		Engine.set_meta("guest",guest)
		queue_redraw()
		return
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
		updater.startup=false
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
