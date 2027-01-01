extends Control

const CityCab=preload("res://scripts/city_cab.gd")
const FONT := preload("res://art/display.ttf")
const BN := preload("res://art/bangla.ttf")
const INK := Color("0b1724e3")
const PANE := Color("102131e8")
const MUTED := Color("b4c9d1")
const LIME := Color("55e7b2")
const GOLD := Color("ffc24c")
const SNOW := Color("f5f9f8")
const RED := Color("ff7866")
const LINE := Color("d7ebf32d")
const WHEEL := preload("res://art/city_steering.svg")
const GAS := preload("res://art/gas.png")
const BRAKE := preload("res://art/brake.png")
var edge := 20.0
var game
var trip_map=preload("res://scripts/trip_map.gd").new()
var wide=preload("res://scripts/wide.gd").new()
var zones := {}
var video_mode := false
var mirror_zoom := 0
var styles := {}
var slider := Rect2()
var ws := Vector2.ZERO

func panel(r: Rect2, color: Color, radius := 16, border := Color.TRANSPARENT):
	var key := str(color)+str(radius)+str(border)
	if not styles.has(key):
		var style := StyleBoxFlat.new()
		style.bg_color=color
		style.set_corner_radius_all(radius)
		style.border_color=border
		style.set_border_width_all(1 if border.a>0 else 0)
		styles[key]=style
	draw_style_box(styles[key],r)

func txt(p: Vector2, value: String, size_px: int, ink := SNOW, align := 0, font: Font = FONT):
	var width := font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,size_px).x
	draw_string(font,p-Vector2(width*align*0.5,0),value,HORIZONTAL_ALIGNMENT_LEFT,-1,size_px,ink)

func stroke(pts: Array, col: Color, weight := 2.5):
	draw_polyline(PackedVector2Array(pts),col,weight,true)

func icon(kind: String, p: Vector2, col: Color):
	draw_set_transform(p)
	match kind:
		"Camera":
			draw_rect(Rect2(-15,-9,30,20),col,false,2.5)
			draw_circle(Vector2.ZERO,6,col,false,2.5,true)
			draw_rect(Rect2(-7,-13,14,4),col)
		"Pause":
			for x in [-7,3]:
				draw_rect(Rect2(x,-11,5,22),col)
		"Music":
			stroke([Vector2(-7,7),Vector2(-7,-8),Vector2(10,-12),Vector2(10,4)],col,3)
			draw_circle(Vector2(-11,8),5,col)
			draw_circle(Vector2(6,5),5,col)
		"Weather":
			draw_circle(Vector2.ZERO,7,col,false,2.5,true)
			for j in 8:
				var n := Vector2.RIGHT.rotated(j*PI/4)
				draw_line(n*10,n*15,col,2.4,true)
		"SigL","SigR","Left","Right":
			var dir := -1 if kind in ["SigL","Left"] else 1
			stroke([Vector2(-12*dir,0),Vector2(12*dir,0)],col,3.5)
			stroke([Vector2(2*dir,-10),Vector2(12*dir,0),Vector2(2*dir,10)],col,3.5)
		"Hazard":
			stroke([Vector2(0,-13),Vector2(-14,11),Vector2(14,11),Vector2(0,-13)],col,3)
			draw_circle(Vector2(0,4),2.3,col)
		"Lights":
			draw_arc(Vector2(1,0),10,-PI/2,PI/2,16,col,2.7,true)
			draw_line(Vector2(1,-11),Vector2(1,11),col,2.4,true)
			for j in 3:
				draw_line(Vector2(-14,j*7-7),Vector2(-3,j*7-7),col,2.5,true)
		"Wipers":
			draw_arc(Vector2(0,13),22,-2.36,-0.78,16,col,2.6,true)
			stroke([Vector2(-15,-3),Vector2(-10,9),Vector2(10,9),Vector2(15,-3)],col)
			draw_line(Vector2(0,10),Vector2(8,-6),col,2.5,true)
		"Door","L glass","R glass":
			var h := 13 if kind=="Door" else 9
			draw_rect(Rect2(-10,-h,20,h*2),col,false,2.4)
			if kind=="Door":
				draw_line(Vector2(0,-h),Vector2(0,h),col,2.4,true)
			else:
				stroke([Vector2(-7,3),Vector2(7,-2)],col,2.2)
		"Horn":
			stroke([Vector2(-14,-4),Vector2(-8,-4),Vector2(0,-11),Vector2(0,11),Vector2(-8,4),Vector2(-14,4),Vector2(-14,-4)],col,2.6)
			for radius in [8,14]:
				draw_arc(Vector2.ZERO,radius,-0.86,0.86,12,col,2.7,true)
	draw_set_transform(Vector2.ZERO)

func button(id: String, r: Rect2, label: String, on := false, symbol := false):
	zones[id]=r
	var color := LIME if on else SNOW
	panel(r,Color("0b514eee") if on else INK,15,Color("81adaf66"))
	var c := r.get_center()
	if symbol:
		icon(id,c-Vector2(0,9 if label else 0),color if id!="Hazard" else RED)
	if label:
		txt(c+Vector2(0,21 if symbol else 6),label,14 if symbol else 18,color,1)

func horn_pad(p: Vector2,radius: float):
	var held: bool=game.controls.down("Horn")
	if held: draw_circle(p,radius*.78,Color("0c5646dd"))
	icon("Horn",p,LIME if held else SNOW)
	draw_set_transform(Vector2.ZERO)

func pedal(id: String, r: Rect2, tint: Color):
	var down: bool=game.controls.down(id)
	zones[id]=r
	var c := r.get_center()
	if down:
		panel(r.grow(-3),Color(tint,0.64),21,tint)
	var rect := r.grow(-5) if down else r
	draw_texture_rect(GAS if id=="Gas" else BRAKE,rect,false,tint.lightened(0.5) if down else Color.WHITE)
	txt(Vector2(c.x,rect.end.y-32),id.to_upper(),15,tint,1)

func reference_cab() -> bool:
	return game.camera.view==1 and game.camera.city_cab and not game.camera.rear

var has_prompt:=false

func prompt():
	var text: String=game.message if game.timeout>0 else ""
	if game.route.depot and game.s<103 and game.x< -game.route.half(game.s) and not text:
		text="Hold GAS  /  Exit straight ahead" if game.s<54 else "Signal right  /  Merge when clear"
	var st=game.route.stops[game.next]
	var d: float=INF if game.free_drive else st.s-game.s
	if absf(d)<=28 and not game.camera.rear and not game.bus.door_open:
		stop_meter(d)
	if absf(d)<11:
		if absf(game.speed)>0.16:
			text="Brake at the green stop"
		elif game.x>game.route.lane(game.s,0)+1.3:
			text="Pull into the left lane"
		elif not game.bus.door_open:
			text="Open the passenger door"
			if game.tickets.available(game):
				text="Auto boarding   /   Fare collected on entry"
				button("Tickets",Rect2(ws.x/2-120,226,240,62),"Ticket counter",true)
		else:
			text="Boarding     %d%%"%roundi(game.progress*100)
	elif game.bus.door_open and not text:
		text="Close the door to leave"
	elif d>11 and d<85 and not text:
		text="Stop ahead    /    Keep left"
	if game.route.west and not text:
		if game.x< -game.route.half(game.s) and game.route.bay_width(game.s)<1:
			text="Dirt shoulder" if game.route.verge(game.s+45)>3 else "Shoulder ends   /   Merge right"
		elif game.x>game.route.half(game.s) and game.route.inner(game.s)>0:
			text="Divider side" if game.route.inner(game.s+45)>3 else "Strip ends   /   Merge left"
	if game.route.open_center(game.s) and game.x>game.route.half(game.s)-0.95:
		text="Passing   /   Return left"
		if game.route.passing_space(game.s)<1: text="Divider ahead   /   Merge left"
		for car in game.traffic.active:
			if car.dir<0 and car.s>game.s and car.s-game.s<maxf(95,(game.speed+car.speed)*game.travel_scale*3.2):
				text="Oncoming traffic   /   Keep left"
				break
	if game.route.west and not game.route.coast and not game.toll.paid and game.s<=game.toll.LINE and game.s>game.toll.LINE-220:
		text="Jamuna toll   /   Stop in %d m"%ceili(game.toll.LINE-game.s)
		if game.toll.payable(game):
			text="Jamuna Bridge   /   Company covers any shortfall"
			button("Toll",Rect2(ws.x/2-125,223,250,64),"Pay  %d Tk"%game.toll.PRICE,true)
	if game.roadside.activity=="Repair":
		text="Repairing body and glass   /   %d s"%ceili(game.roadside.time_left)
	elif game.route.garage_distance(game.s)<9:
		if game.roadside.in_garage(game):
			if game.damage>0: button("Repair",Rect2(ws.x/2-140,225,280,60),"Repair   /   %d Tk"%game.roadside.price(game),true)
			if game.timeout<=0: text="Garage   /   Damage %d%%   /   Balance %d Tk"%[game.damage,game.fare]
		else: text="Garage   /   Stop between yellow lines"
	elif game.route.west:
		var rest=game.roadside
		var i: int=game.route.next_service(game.s)
		var remaining: float=game.route.plazas[i]-game.s if i>=0 else INF
		var msg := "Diesel  %d L"%ceili(rest.fuel)
		if remaining<INF: msg+="   /   "+("Here" if remaining<game.route.PARK_RANGE else trip_map.distance_label(remaining))
		panel(Rect2(edge,158,191,40),INK,14)
		txt(Vector2(edge+95,184),msg,15,GOLD if rest.fuel<30 else LIME,1)
		if rest.time_left>0:
			text="%s    /    %d s"%["Meal break" if rest.activity=="Hotel" else "Refuelling",ceili(rest.time_left)]
		elif rest.fuel<=0 and absf(game.speed)<0.15:
			button("Reserve",Rect2(ws.x/2-140,225,280,60),"Emergency diesel  +30 L",true)
		elif rest.parked(game,i):
			if game.timeout<=0: text="Hotel   /   Diesel  100 Tk per litre"
			if (rest.rested & (1<<i))==0: button("Hotel",Rect2(ws.x/2-192,225,186,60),"Meal break   7s",true)
			if rest.fuel<179.9: button("Diesel",Rect2(ws.x/2+6,225,186,60),"Fill tank   4s",true)
		elif remaining<350 and remaining> -26:
			text="Hotel + Pump   /   %d m   /   Pull left"%roundi(remaining) if remaining>26 else "Stop in the bay on the left"
	if game.damage>0 and game.roadside.activity=="" and game.route.garage_distance(game.s)>=9:
		for at in game.route.plazas:
			var ahead:float=at-(32 if game.route.west else 0)-game.s
			if ahead>0 and ahead<420: text="Garage   /   %d m   /   Pull left"%roundi(ahead)
	if game.aid.warning and not game.bus.door_open and not game.toll.payable(game) and not game.camera.rear and d>11:
		if game.aid.urgent or (not text and not game.controls.brake):
			text=("Brake   /   " if game.aid.urgent else "")+game.aid.warning
	if not text and game.traffic.queue_ahead>=5: text="Slow traffic ahead   /   Keep space"
	if game.timeout<=0 and d>28 and not game.camera.rear and not game.aid.urgent:
		var nearest:=90.0
		for group in game.stream.signals.values():
			for sig in group:
				var gap: float=sig[0]-game.s
				if gap>0 and gap<nearest:
					nearest=gap
					var wait: float=game.route.red_time(sig[0],game.clock)
					if wait>0: text="Red light   /   %d m   •   %d s"%[ceili(gap),ceili(wait)]
	if game.route.west and not game.route.lines.active.is_empty():
		var lines=game.route.lines
		var gap:float=lines.active.s-game.s-lines.STOP-lines.COACH_BUFFER
		if gap>=-0.5 and gap<200:
			if lines.closed: text="Rail gate closed   /   Wait" if gap<1 else "Rail gate closed   /   %.0f m"%gap
			elif not text: text="Level crossing   /   %.0f m"%(gap+lines.STOP)
	has_prompt=not text.is_empty()
	if text:
		var w := FONT.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x+52
		panel(Rect2((ws.x-w)*0.5,168,w,47),INK,15)
		txt(Vector2(ws.x/2,199),text,19,RED if text.begins_with("Brake   /") or text.begins_with("Red light") else GOLD,1)

func routes():
	draw_rect(Rect2(Vector2.ZERO,ws),Color("06172697"))
	var p := (ws-Vector2(836,646))*0.5
	panel(Rect2(p,Vector2(836,646)),Color("091b29fa"),29,LINE)
	button("Drivers",Rect2(p+Vector2(32,14),Vector2(380,49)),"Drivers   /   Free Drive   /   Terminals",true)
	button("Updates",Rect2(p+Vector2(430,14),Vector2(204,49)),game.updates.label(),game.updates.label()!="Updates")
	button("Pause",Rect2(p+Vector2(650,14),Vector2(154,49)),"Resume")
	for row in 2:
		var sea := row==0
		var y := 78+row*201
		var r := Rect2(p+Vector2(32,y),Vector2(477,110))
		zones["Coast" if sea else "Chapai"]=r
		panel(r,Color("103f59" if sea else "114844"),19,LIME)
		txt(p+Vector2(54,y+28),"BAY OF BENGAL    •    407 KM    •    19 STOPS" if sea else "NORTHWEST    •    295 KM    •    14 STOPS",14,LIME)
		txt(p+Vector2(54,y+66),"Dhaka  -  Cox’s Bazar  -  Inani" if sea else "Dhaka  -  Chapai Nawabganj",23)
		txt(p+Vector2(54,y+94),"Cumilla    /    Feni    /    Chattogram    /    Himchari" if sea else "Savar    /    Tangail    /    Jamuna Bridge    /    Rajshahi",15,MUTED)
		var home := Rect2(p+Vector2(521,y),Vector2(283,110))
		zones["CoxHome" if sea else "ChapaiHome"]=home
		panel(home,Color("253344"),19,GOLD)
		txt(home.position+Vector2(18,28),"RETURN    •    380 KM" if sea else "RETURN    •    295 KM",14,GOLD)
		txt(home.position+Vector2(18,66),"Cox’s Bazar  -  Dhaka" if sea else "Chapai  -  Dhaka",22)
		txt(home.position+Vector2(18,94),"16 stops    /    Jatrabari" if sea else "14 stops    /    Gabtoli",15,MUTED)
		for i in 3:
			var key: String=(["Chattogram","Beach","Marine"] if sea else ["Jamuna","Natore","Rajshahi"])[i]
			button(key,Rect2(p+Vector2(32+194*i,y+121),Vector2(185,57)),["Chattogram","Cox’s Bazar","Marine Drive"][i] if sea else key)
		button("CoastRest" if sea else "WestRest",Rect2(p+Vector2(614,y+121),Vector2(190,57)),"Hotel + Pump",true)
	txt(p+Vector2(36,506),"MIRPUR 10   –   JATRABARI     •     15.2 KM    /    12 STOPS",15,GOLD)
	for i in 4:
		button(["Dhaka","Agargaon","Shahbagh","Sayedabad"][i],Rect2(p+Vector2(32+194*i,520),Vector2(186,57)),["Mirpur 10","Agargaon","Shahbagh","Sayedabad"][i])
	txt(p+Vector2(32,616),"Replaces trip",15,MUTED)
	button("Flyover",Rect2(p+Vector2(154,585),Vector2(170,50)),"Flyover",true)
	button("RailRun",Rect2(p+Vector2(331,585),Vector2(180,50)),"Rail crossing")
	button("Rush",Rect2(p+Vector2(518,585),Vector2(282,50)),"Gulistan   /   Rush hour",true)

func settings():
	if game.select_route:
		routes()
		return
	draw_rect(Rect2(Vector2.ZERO,ws),Color("041320a8"))
	var p := (ws-Vector2(770,616))*0.5
	panel(Rect2(p,Vector2(770,616)),INK,27,Color("577380"))
	button("Drivers",Rect2(p+Vector2(38,18),Vector2(246,54)),"Drivers   /   Free Drive",true)
	button("Updates",Rect2(p+Vector2(298,18),Vector2(175,54)),game.updates.label(),game.updates.label()!="Updates")
	if game.checkpoint.enabled and not game.checkpoint.hold and not game.complete:
		button("Save",Rect2(p+Vector2(489,18),Vector2(241,54)),game.checkpoint.label(),Time.get_ticks_msec()<game.checkpoint.manual_until and not game.checkpoint.failed)
	else:
		txt(p+Vector2(729,53),"DHAKA    /    CITY COACH",16,LIME,2)
	txt(p+Vector2(39,94),"%d stops     •     %d Tk     •     %d%% damage     •     %.2f km"%[game.served,game.fare,game.damage,game.journey.metres/1000],18,MUTED)
	if game.complete:
		txt(p+Vector2(385,141),(("Cox’s Bazar   /   Chattogram   /   Dhaka" if game.route.coast else "Chapai   /   Rajshahi   /   Dhaka") if game.route.inbound else "Dhaka   /   Chattogram   /   Inani Beach" if game.route.coast else "Dhaka   /   Rajshahi   /   Chapai" if game.route.west else game.route.stops[0].name+"   /   "+game.route.stops[-1].name),24,SNOW,1)
		var trip=game.journey
		txt(p+Vector2(385,179),"%d/%d stops   •   %d boarded   •   %s %d%%   •   %s"%[game.served,game.route.stops.size(),trip.boarded,trip.mood(),roundi(trip.comfort),trip.time_label()],19,GOLD,1)
		txt(p+Vector2(385,526),"Missions     %d / 4 completed    •    +%d Tk included"%[game.missions.count(),game.missions.earned()],21,LIME,1)
		var costs: int=trip.toll+trip.fuel+trip.fines+trip.impacts
		for i in 5:
			var row:=p+Vector2(65,224+i*37)
			var tint:=LIME if i==4 else SNOW
			txt(row,["Earnings including bonuses","Diesel   /   Toll","Fines   /   Crashes + repairs","Stop bonus included   •   Best streak ×%d"%game.best_streak,"Take-home pay"][i],19,tint)
			txt(row+Vector2(635,0),["%d"%[game.fare+costs],"−%d   /   −%d"%[trip.fuel,trip.toll],"−%d   /   −%d"%[trip.fines,trip.impacts],"%d"%game.stop_bonus,"%d"%game.fare][i]+" Tk",19,tint,2)
		if game.route.west:
			button("Restart",Rect2(p+Vector2(48,412),Vector2(320,68)),"Drive again")
			var other := ("Coast" if game.route.coast else "Chapai") if game.route.inbound else ("CoxHome" if game.route.coast else "ChapaiHome")
			button(other,Rect2(p+Vector2(384,412),Vector2(338,68)),{"Coast":"Dhaka to Inani","Chapai":"Dhaka to Chapai","CoxHome":"Cox’s Bazar to Dhaka","ChapaiHome":"Chapai to Dhaka"}[other],true)
		else:
			button("Restart",Rect2(p+Vector2(205,412),Vector2(360,68)),"Drive again",true)
		return
	button("Mode",Rect2(p+Vector2(38,117),Vector2(145,58)),game.controls.MODES[game.controls.mode],true)
	button("Calibrate",Rect2(p+Vector2(192,117),Vector2(150,58)),"Calibrate tilt")
	button("Quality",Rect2(p+Vector2(351,117),Vector2(196,58)),"Graphics  /  "+("Low" if game.protection else ("Medium" if game.reduced else "High")))
	button("GraphicsLock",Rect2(p+Vector2(556,117),Vector2(174,58)),"Locked" if game.graphics_locked else "Auto quality",game.graphics_locked)
	txt(p+Vector2(39,216),"Tilt sensitivity",18,MUTED)
	slider=Rect2(p+Vector2(236,185),Vector2(416,50))
	zones.Slider=slider
	panel(Rect2(slider.position+Vector2(0,22),Vector2(416,6)),Color("405963"),3)
	var x := (float(game.controls.sensitivity)-0.5)/2.5
	draw_circle(slider.position+Vector2(x*416,25),13,LIME)
	txt(p+Vector2(730,216),"%.1f×"%game.controls.sensitivity,19,SNOW,2)
	var title: String=(game.bus.EXPRESS if game.route.west else game.bus.NAMES)[game.bus.skin] if game.bus.skin<3 else game.bus.TITLES[game.bus.skin]
	button("Livery",Rect2(p+Vector2(38,252),Vector2(287,58)),"Livery   /   "+title)
	button("Custom",Rect2(p+Vector2(338,252),Vector2(173,58)),"PNG skin")
	button("FrameRate",Rect2(p+Vector2(524,252),Vector2(206,58)),"FPS  /  Auto" if not game.fps_lock else "FPS lock  /  %d"%game.fps_lock,game.fps_lock!=0)
	button("Pace",Rect2(p+Vector2(38,320),Vector2(207,47)),"Pace   /   2×" if game.fast else "Pace   /   1×",game.fast)
	button("Layout",Rect2(p+Vector2(258,320),Vector2(244,47)),"Cab   /   Left" if game.camera.city_cab else "Cab   /   Right",game.camera.city_cab)
	button("Hands",Rect2(p+Vector2(515,320),Vector2(215,47)),"Hands ON" if game.camera.hands else "Hands OFF",game.camera.hands)
	txt(p+Vector2(39,388),"Free Drive   /   Choose Drivers to change roads" if game.free_drive else "Stop at green bays and open Door. Hold brake to reverse.",18)
	button("Routes",Rect2(p+Vector2(38,399),Vector2(440,48)),"Routes   /   Dhaka • Chapai • Cox’s Bazar",true)
	button("Wide",Rect2(p+Vector2(492,399),Vector2(238,48)),"Wide cab ON" if game.camera.wide else "Wide cab",game.camera.wide)
	txt(p+Vector2(39,468),"Perfect stops    ×%d now    •    Best ×%d    •    %d Tk bonus"%[game.streak,game.best_streak,game.stop_bonus],16,GOLD)
	button("Restart",Rect2(p+Vector2(38,475),Vector2(200,60)),"New trip")
	button("Recover",Rect2(p+Vector2(256,475),Vector2(209,60)),"Recover bus")
	button("Pause",Rect2(p+Vector2(482,475),Vector2(248,60)),"Resume",true)
	button("DriversFree" if game.free_drive else "Missions",Rect2(p+Vector2(38,548),Vector2(200,52)),"Terminals" if game.free_drive else "Missions   %d / 4"%game.missions.count(),true)
	button("Music",Rect2(p+Vector2(256,548),Vector2(150,52)),"Music")
	txt(p+Vector2(726,581),"© OpenStreetMap contributors",14,MUTED,2)

func navigation_point(u: float,v: float) -> Vector2:
	var pos: Vector3=game.bus.global_transform*Vector3(-0.184+0.259*u,2.002-0.168*v,-4.521)
	return game.camera.unproject_position(pos)

func navigation():
	var corners := PackedVector2Array([navigation_point(0,0),navigation_point(1,0),navigation_point(1,1),navigation_point(0,1)])
	if game.camera.reset or absf((corners[1]-corners[0]).cross(corners[3]-corners[0]))<12: return
	draw_colored_polygon(corners,Color("abc8bf"))
	for i in 4:
		var y := fposmod(game.s/280+i*0.25,1)
		draw_line(navigation_point(0,y),navigation_point(1,y*0.8+0.09),Color("f4f1d9"),2.3,true)
	for i in 3:
		draw_line(navigation_point(0.13+i*0.31,0),navigation_point(0.29+i*0.31,1),Color("e8e9d9"),2.5,true)
	var base: Transform3D=game.route.pose(game.s).affine_inverse()
	var path := PackedVector2Array()
	for i in range(-60,221,10):
		var local: Vector3=base*game.route.center(game.s+i)
		path.append(navigation_point(clampf(0.5+local.x/152,0.062,0.936),0.78-i/287.0))
	draw_polyline(path,Color("f9fcf1"),6.5,true)
	draw_polyline(path,Color("1684b1"),3.5,true)
	draw_circle(navigation_point(0.5,0.78),5,Color.WHITE)
	draw_circle(navigation_point(0.5,0.78),3.6,Color("163b75"))

func centre_mirror():
	for entry in game.bus.mirror_views:
		if entry[2]!=0: continue
		var rect := Rect2(ws.x/2-106,10,212,59)
		panel(rect.grow(6),Color("111820"),13,Color("849197"))
		draw_texture_rect(entry[0].get_texture(),Rect2(rect.position,Vector2(-212,59)),false)

func side_mirrors():
	for side in [-1,1]:
		var left: bool=side<0
		var x := edge+10 if left else ws.x-edge-110
		var frame := Rect2(x,227,100,157)
		var post := x+50
		draw_line(Vector2(post,229),Vector2(post,211),Color("121a20"),10)
		draw_line(Vector2(post,211),Vector2(-1 if left else ws.x+1,211),Color("121a20"),10)
		var enlarged: bool=not video_mode and mirror_zoom==side
		panel(frame.grow(8),Color("10171f"),14,LIME if enlarged else Color("96a2a8"))
		for entry in game.bus.mirror_views:
			if entry[2]!=side: continue
			var texture: Texture2D=entry[0].get_texture()
			var extent:=texture.get_size()
			# Flip exactly once. Zoom is a crop of the same live frame, not
			# another camera or render target.
			var crop:=extent*0.2 if enlarged else Vector2.ZERO
			draw_texture_rect_region(texture,Rect2(x,227,-100,157),Rect2(crop,extent-crop*2))
		if not video_mode:
			zones["MirrorL" if left else "MirrorR"]=frame.grow(7)
			panel(Rect2(x+3,230,32 if enlarged else 21,22),INK,5)
			txt(Vector2(x+(19 if enlarged else 13),246),("L" if left else "R")+(" +" if enlarged else ""),13,LIME if enlarged else SNOW,1)

func _draw():
	if not game or not game.is_node_ready():
		return
	ws=size
	edge=clampf(20.0+(ws.x-1280.0)*0.24,20,64)
	zones.clear()
	if game.radio.opened:
		game.radio.render(self)
		return
	if game.updates.opened:
		game.updates.render(self)
		return
	if game.camera.inspect_left<=0 and game.weather.mode==3 and game.camera.view==1 and not game.camera.rear and not game.paused:
		rain_glass()
	if game.tickets.opened:
		game.tickets.draw(self,game)
		return
	if game.missions.opened:
		game.missions.draw(self)
		return
	if game.map_open:
		trip_map.draw(self,game)
		return
	if game.paused:
		settings()
		return
	# Cab style only changes the interior. Instruments stay put when the
	# driver changes seats, switches cameras or looks behind the bus.
	if game.camera.inspect_left>0:
		if not video_mode:
			var point:=Vector2(ws.x*.5,ws.y*.665)
			panel(Rect2(point-Vector2(149,22),Vector2(298,44)),INK,14)
			txt(point+Vector2(0,7),"Damage  +%d%%     /     Total  %d%%"%[game.camera.added_damage,game.damage],19,GOLD,1)
	elif game.camera.rear:
		if not video_mode: reversing_aid()
	elif game.camera.view==1:
		game.patrol.glass(self)
		if game.camera.wide:
			wide.cockpit(self,game)
		elif reference_cab():
			CityCab.draw(self,game)
		else:
			navigation()
		side_mirrors()
		centre_mirror()
	if video_mode:
		return
	if game.camera.impact>0:
		var flash := Color(1,0.31,0.09,game.camera.impact*0.65)
		draw_rect(Rect2(Vector2.ZERO,ws),flash,false,14)
	if game.clearance<0.85:
		var p := Vector2(ws.x*0.72,ws.y*0.49)
		panel(Rect2(p-Vector2(92,20),Vector2(184,40)),INK,14)
		txt(p+Vector2(0,6),"Divider   %.2f m"%game.clearance,17,RED if game.clearance<0.25 else GOLD,1)
	wide.instruments(self,game)
	game.patrol.draw(self,game)
	if game.optics.fps>0:
		txt(Vector2(edge,ws.y-5),"%d FPS"%roundi(game.optics.fps),12,SNOW)

func pick(p: Vector2) -> String:
	# Only press origin decides the gesture. A rim drag crossing the hub
	# stays steering, and a second finger can use the horn simultaneously.
	if not game.paused and not video_mode:
		if zones.has("CabHorn") and zones.CabHorn.has_point(p): return "Horn"
		for id in ["Wheel","CabWheel"]:
			if zones.has(id):
				var rect: Rect2=zones[id]
				if p.distance_to(rect.get_center())<=rect.size.x*0.19: return "Horn"
	# Visible controls take precedence over the projected dashboard screen.
	for key in zones:
		if zones[key].has_point(p):
			return key
	if not game.paused and not video_mode and game.camera.view==1 and not game.camera.rear and not game.camera.wide:
		if reference_cab():
			if Rect2(798,487,112,74).has_point(p*Vector2(1280,720)/ws): return "Map"
		elif not game.camera.reset:
			var corners := PackedVector2Array([navigation_point(0,0),navigation_point(1,0),navigation_point(1,1),navigation_point(0,1)])
			if Geometry2D.is_point_in_polygon(p,corners): return "Map"
	return "Orbit"

func _input(event):
	if not game or not game.is_node_ready() or (game.picker and game.picker.visible) or (game.radio.picker and game.radio.picker.visible):
		return
	if game.updates.opened and event is InputEventKey:
		if event.pressed and event.keycode==KEY_ESCAPE: game.action("UpdateBack")
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var shortcuts := {KEY_N:"Map",KEY_Y:"Cinema",KEY_C:"Camera",KEY_M:"Mode",KEY_E:"Door",KEY_F:"Lights",KEY_R:"Weather",KEY_P:"Pause",KEY_ESCAPE:"Pause",KEY_X:"Recover",KEY_Q:"SigL",KEY_T:"SigR",KEY_H:"Hazard",KEY_B:"Wipers",KEY_J:"L glass",KEY_K:"R glass"}
		var name_key: String=shortcuts.get(event.keycode,"")
		if name_key=="Pause" or (name_key=="Map" and game.map_open) or not game.paused:
			game.action(name_key)
		return
	var touch := event is InputEventScreenTouch or event is InputEventScreenDrag
	var press := event is InputEventScreenTouch or event is InputEventMouseButton
	if not touch and not (event is InputEventMouseButton or event is InputEventMouseMotion):
		return
	if event is InputEventMouseButton and event.button_index!=MOUSE_BUTTON_LEFT:
		return
	var id: int=event.index if touch else -1
	var p: Vector2=event.position
	var controls=game.controls
	if press and not event.pressed:
		controls.held.erase(id)
		return
	if press:
		if game.map_open and trip_map.select_at(p-(ws-Vector2(1070,634))*0.5):
			queue_redraw()
			return
		var hit := pick(p)
		if hit in ["MirrorL","MirrorR"]:
			var side:= -1 if hit=="MirrorL" else 1
			mirror_zoom=0 if mirror_zoom==side else side
			queue_redraw()
		elif hit=="Tools":
			wide.expanded=not wide.expanded
		elif hit in ["Wheel","CabWheel","Left","Right","Gas","Brake","Horn","Orbit","Slider"]:
			controls.grab(id,hit,p)
		else:
			game.action(hit)
	elif controls.held.has(id):
		controls.drag(id,p,event.relative)
	if controls.held.get(id)=="Slider":
		controls.sensitivity=0.5+2.5*clampf((p.x-slider.position.x)/slider.size.x,0,1)

func stop_meter(distance: float):
	var x:=ws.x*0.5
	var lateral: float=game.x-game.route.lane(game.s,0)
	var lined:=absf(lateral)<=0.8
	var ready:=lined and absf(distance)<=2.0
	var cue: String
	if not lined:
		cue="Move left" if lateral>0 else "Move right"
	elif ready:
		cue="Hold here" if absf(game.speed)>0.1 else "Perfect stop"
	else:
		cue="Ahead" if distance>0 else "Back up"
	panel(Rect2(x-154,88,308,70),INK,16,LINE)
	txt(Vector2(x,115),"%s    •    %.1f m"%[cue,absf(distance)],19,LIME if ready else SNOW,1)
	panel(Rect2(x-129,133,258,5),Color("687e8b"),2)
	panel(Rect2(x-22,130,44,11),LIME if lined else GOLD,5)
	draw_circle(Vector2(x-clampf(distance*11,-129,129),135),7,SNOW)

func reversing_aid():
	var nearest:=100.0
	for car in game.traffic.active:
		if car.s<game.s and absf(car.x-game.x)<1.45+car.width*0.5:
			nearest=minf(nearest,game.s-car.s-5.35-car.length*0.5)
	var label:="REAR   /   Check surroundings"
	if nearest<20: label="REAR   /   %.1f m to vehicle"%maxf(0,nearest)
	panel(Rect2(ws.x*0.5-151,89,302,64),INK,14,LINE)
	txt(Vector2(ws.x*0.5,128),label,18,RED if nearest<3 else SNOW,1)
	if game.camera.reset and game.camera.global_position.distance_to(game.bus.global_position)>9: return
	var frame: Transform3D=game.bus.global_transform
	var prev:=PackedVector2Array()
	for dist in [2.5,3.5,5.0,7.0,10.0,14.0]:
		var points:=PackedVector2Array()
		var bend: float=-game.controls.turn*dist*dist*0.023
		for side in [-1,1]:
			var target: Vector3=frame*Vector3(1.39*side+bend,0.04,5.52+dist)
			if game.camera.is_position_behind(target): return
			points.append(game.camera.unproject_position(target))
		var tint:=RED if dist<=3.5 else (GOLD if dist<=7 else LIME)
		if not prev.is_empty():
			for k in 2:
				draw_line(prev[k],points[k],tint,4,true)
		if dist in [2.5,5.0,10.0]:
			draw_line(points[0],points[1],Color(tint,0.68),2.5,true)
		prev=points

# Keep a fixed pool of beads. Record the most recent wipe at each bead
# rather than blinking an entire band of glass on and off.
var cleared_at := PackedFloat32Array()
var previous_sweep := 0.0
func rain_glass():
	var sweep := (1.0-cos(game.bus.phase))*0.5
	var count := 88 if game.protection else (155 if game.reduced else 230)
	if cleared_at.size()<count:
		cleared_at.resize(count)
		cleared_at.fill(-10.0)
	var delta := absf(sweep-previous_sweep)
	var scale := ws/Vector2(1280,720)
	draw_set_transform(Vector2.ZERO,0,scale)
	for i in count:
		var rate := 3.0+float((i*13)%21)
		var pt := Vector2(212+fmod(i*131.451,1020),81+fposmod(i*153.26+game.clock*rate,400))
		var side := 0 if pt.x<690 else 1
		var blade := CityCab.blade_end(side,sweep)
		if (game.bus.wiping or delta>0) and absf(pt.x-blade.x)<13+delta*395 and absf(pt.y-blade.y)<107:
			cleared_at[i]=game.clock
		var film := smoothstep(0.28,2.3,game.clock-cleared_at[i])
		if film<0.04: continue
		var radius := 1.0+fmod(i*0.719,1.95)
		draw_line(pt,pt+Vector2(0,radius*2),Color(0.04,0.13,0.2,0.43*film),radius*1.5,true)
		draw_line(pt,pt+Vector2(0.4,radius),Color(0.88,0.95,1,0.78*film),radius,true)
	previous_sweep=sweep
	draw_set_transform(Vector2.ZERO)
