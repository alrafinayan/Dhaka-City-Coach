extends RefCounted

# Fixed driver-eye composition. All instruments share the 1280 x 720 design grid.
const FASCIA=preload("res://art/city_cab.svg")
const RIM=preload("res://art/city_steering.svg")
const HUB=Vector2(640,588)
const INK=Color("15161a")
const CYAN=Color("7fccdf")
const KEYS=["48809c","85adca","c8bfb5","658799","b98c60","656567","c7955b","8bacc1","c4bcb4","587280","cebcaa","999692","cf9857","779bbc"]

# Paired pantograph linkages keep the blades almost vertical.
static func blade_end(side: int,sweep: float) -> Vector2:
	var a := lerpf(-0.82,0.86,sweep)
	return Vector2(476+side*440+sin(a)*236,490-cos(a)*236)

static func wipers(h,phase: float):
	var sweep := (1.0-cos(phase))*0.5
	for side in 2:
		var foot:=Vector2(476+side*440,490)
		var tip:=blade_end(side,sweep)
		var blade:=Vector2(4+8*sweep,-107)
		h.draw_line(foot,tip,INK,6,true)
		h.draw_line(foot+Vector2(13,0),tip+Vector2(13,0),INK,3,true)
		h.draw_line(tip,tip+Vector2(14,0),INK,6,true)
		h.draw_line(tip-blade,tip+blade,INK,6,true)
		h.draw_line(tip-blade,tip+blade,Color("465058"),1.5,true)
		h.draw_circle(tip,5,INK)

static func dial(h,p: Vector2,fraction: float):
	h.draw_circle(p,36,Color("141619"))
	h.draw_circle(p,33,Color("87898a"),false,2,true)
	h.draw_circle(p,30,Color("0a1017"))
	h.draw_arc(p,28,2.3,7.16,36,Color("436c82"),2,true)
	for j in 17:
		var v:=Vector2.RIGHT.rotated(2.3+j*0.302)
		h.draw_line(p+v*28,p+v*(22 if j%4==0 else 25),CYAN,1.6,true)
	var angle:=2.3+4.83*clampf(fraction,0,1)
	h.draw_line(p,p+Vector2.RIGHT.rotated(angle)*26,CYAN,3,true)
	h.draw_circle(p,4,Color("595e63"))

static func key(h,p: Vector2,idx: int,angle: float,lit: bool):
	var u:=Vector2(18,angle)
	var v:=Vector2(-3,22)
	var q:=PackedVector2Array([p,p+u,p+u+v,p+v,p])
	h.draw_colored_polygon(q,Color("d94041") if idx==17 else Color(KEYS[idx%KEYS.size()]))
	h.draw_polyline(q,Color("1d2024"),2,true)
	h.draw_line(p+Vector2(2,2),p+u+Vector2(-2,2),Color("84f6cd") if lit else Color("ffffff48"),3 if lit else 1.2,true)

static func nav_point(u: float,v: float) -> Vector2:
	return Vector2(701+92*u-9*v,494+6*u+v*(53+5*u))

static func gps(h,g):
	h.draw_colored_polygon(PackedVector2Array([nav_point(0,0.89),nav_point(0.23,0.59),nav_point(0.47,0.87),nav_point(0.72,0.58),nav_point(1,0.84),nav_point(1,1),nav_point(0,1)]),Color("92b750"))
	h.draw_line(nav_point(0,0.1),nav_point(0.8,1),Color("ffffff"),3.5,true)
	for i in 4:
		var y:=fposmod(g.s/290.0+i*0.25,1.0)
		h.draw_line(nav_point(0,y),nav_point(1,0.8*y+0.11),Color("f7f5e9"),2.8,true)
	for i in 3:
		h.draw_line(nav_point(0.07+i*0.34,0),nav_point(0.26+i*0.34,1),Color("ece8db"),3,true)
	var base: Transform3D=g.route.pose(g.s).affine_inverse()
	var path:=PackedVector2Array()
	for i in range(-60,221,10):
		var offset: Vector3=base*g.route.center(g.s+i)
		path.append(nav_point(clampf(0.46+offset.x/165,0.05,0.95),0.78-i/290.0))
	h.draw_polyline(path,Color("eef8f9"),6,true)
	h.draw_polyline(path,Color("378bc3"),3,true)
	var p:=nav_point(0.46,0.78)
	h.draw_circle(p,5,Color.WHITE)
	h.draw_circle(p,3,Color("184673"))

static func draw(h,g):
	var scale: Vector2=h.ws/Vector2(1280,720)
	h.draw_set_transform(Vector2.ZERO,0,scale)
	wipers(h,g.bus.phase)
	var tint := Color(["ffffff","ffdfbf","757f99","ccd6dc","c7d1df"][g.weather.mode])
	h.draw_texture_rect(FASCIA,Rect2(0,0,1280,720),false,tint)
	h.draw_texture_rect(preload("res://art/express_trim.svg") if g.route.west else preload("res://art/local_trim.svg"),Rect2(0,0,1280,720),false,tint)
	# Enamel destination plaque attached to the dash.
	var dest: String={"north":"গাজীপুর","north-back":"উত্তরা","airport":"ফার্মগেট","airport-back":"উত্তরা","savar":"নবীনগর","savar-back":"গাবতলী"}.get(g.route.city,"যাত্রাবাড়ী") if not g.route.west else ("ঢাকা" if g.route.inbound else ("কক্সবাজার" if g.route.coast else "চাঁপাইনবাবগঞ্জ"))
	var label := "বিআরটিসি" if g.bus.skin==7 else ("নগর সাথী" if g.bus.skin==8 else "গন্তব্য")
	h.panel(Rect2(342,439,302,36),Color("073c34"),5,Color("f6d587"))
	h.txt(Vector2(493,465),label+"  •  "+dest,21,Color("fff6d7"),1,h.BN)
	for i in 2:
		var centre:=Vector2(475+i*60,494)
		var lit: bool=g.bus.blinkers[i].visible
		var d:=Vector2(-1 if i==0 else 1,0)
		var col: Color=h.LIME if lit else Color("38474a")
		if lit: h.draw_circle(centre,12,Color("39ff9442"))
		h.draw_line(centre-d*7,centre+d*6,col,3)
		h.stroke([centre+Vector2(0,-5),centre+d*7,centre+Vector2(0,5)],col,3)
	# Keep the analogue speed dial visible beside the fixed 350 m map.
	var dial_x:=450.0
	if not h.video_mode:
		var bounds: Rect2=h.wide.map_bounds(h)
		if bounds.position.y<569*scale.y:
			dial_x=maxf(dial_x,bounds.end.x/scale.x+38)
	dial(h,Vector2(dial_x,534),absf(g.speed)*3.6/200)
	dial(h,Vector2(565,535),g.ride.rpm/3000.0)
	for j in 14:
		key(h,Vector2(277+19.6*(j%4)-4*floori(j/4.0),503+30*floori(j/4.0)),j,0,g.bus.lamps>0 and j<3)
	h.panel(Rect2(682,486,118,80),Color("101820"),10,Color("515861"))
	h.txt(Vector2(756,508),"BODY",12,Color("a8bbc2"),1)
	h.txt(Vector2(756,533),"%d%%"%(100-g.damage),17,CYAN if g.damage<40 else Color("ff8055"),1)
	h.draw_line(Vector2(735,545),Vector2(777,545),Color("354652"),4)
	h.draw_line(Vector2(735,545),Vector2(735+42*(1-g.damage*0.01),545),CYAN,4)
	# Keep the navigation display clear of the rim, even on a 4:3 canvas.
	h.draw_set_transform(Vector2(110*scale.x,0),0,scale)
	h.panel(Rect2(671,482,150,168),Color("181e24"),16,Color("58616b"))
	h.draw_colored_polygon(PackedVector2Array([nav_point(0,0),nav_point(1,0),nav_point(1,1),nav_point(0,1)]),Color("b2c0a9"))
	for j in 10:
		key(h,Vector2(688+20.9*(j%5)-5*floori(j/5.0),559+3*(j%5)+24*floori(j/5.0)),j+8,3,g.bus.door_open and j==9)
	gps(h,g)
	var wheel:=HUB*scale
	var r:=minf(scale.x,scale.y)*0.79
	h.draw_set_transform(wheel,g.controls.turn*g.controls.LOCK,Vector2.ONE*r)
	h.draw_texture_rect(RIM,Rect2(-160,-160,320,320),false,tint)
	h.draw_line(Vector2(0,-151),Vector2(0,-133),Color("ffc455"),8,true)
	h.draw_circle(Vector2(0,-9),17,Color("242b31"))
	h.draw_arc(Vector2(0,-9),16,0,TAU,32,Color("a9b1b6"),2,true)
	h.draw_line(Vector2(-9,-6),Vector2(9,-12),CYAN,4,true)
	h.draw_set_transform(Vector2.ZERO)
	if not h.video_mode:
		h.horn_pad(wheel,43*r)
		if g.controls.mode!=0: h.zones.CabHorn=Rect2(wheel-Vector2.ONE*44*r,Vector2.ONE*88*r)
	if g.camera.hands:
		for side in [-1,1]:
			var angle: float=side*1.19+g.controls.turn*0.87
			var grip:=wheel+Vector2(sin(angle),-cos(angle))*139*r
			var wrist:=grip+Vector2(side*41,72)*r
			h.draw_line(wrist+Vector2(side*60,175)*r,wrist,Color("223542"),52*r,true)
			h.draw_line(wrist,grip,Color("a86b49"),38*r,true)
			h.draw_circle(grip,25*r,Color("ba7850"))
			for i in 4:
				var finger:=grip+Vector2(-side*12,i*9-15)*r
				h.draw_line(finger,finger-Vector2(side*16,-3)*r,Color("d18e64"),8*r,true)
	if g.controls.mode==0:
		g.controls.cab_pos=wheel
		h.zones.CabWheel=Rect2(wheel-Vector2.ONE*159*r,Vector2.ONE*318*r)
