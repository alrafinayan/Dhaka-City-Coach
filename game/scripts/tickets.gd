extends RefCounted

var opened := false
var pending := false
var dest := 0
var count := 1
var booked := {}
var old_view: Transform3D
var old_fov := 60.0

func leaving(g) -> int:
	if g.next==g.route.stops.size()-1: return g.passengers
	var due := 0
	var reserved := 0
	for key in booked:
		reserved+=int(booked[key])
		if int(key)<=g.next: due+=int(booked[key])
	return due+clampi(g.passengers-reserved,0,2+g.next%6)

func capacity(g) -> int:
	return mini(12,42-g.passengers+leaving(g))

func available(g) -> bool:
	return not g.free_drive and not pending and not g.complete and not g.bus.door_open and g.next<g.route.stops.size()-1 and absf(g.s-g.route.stops[g.next].s)<11 and absf(g.speed)<0.1 and g.x<g.route.lane(g.s,0)+1.3 and capacity(g)>0 and g.roadside.time_left<=0

func km(g) -> float:
	return (g.route.stops[dest].s-g.route.stops[g.next].s)/1000.0

func price(g) -> int:
	if not g.route.west: return int(g.route.stops[dest].fare)
	return maxi(30 if g.route.west else 15,5*roundi(km(g)*(2.3 if g.route.west else 3.0)/5))

func begin(g):
	if g.paused or not available(g): return
	g.cruise=false
	g.speed=0
	g.action("Pause")
	opened=true
	dest=g.next+1
	count=mini(4,capacity(g))
	old_view=g.camera.global_transform
	old_fov=g.camera.fov
	var t := preload("res://scripts/station.gd").frame(g.route,g.route.stops[g.next].s)
	g.camera.global_transform=t*Transform3D(Basis.IDENTITY,Vector3(1.65,2.14,4.18))
	g.camera.fov=62
	g.hud.queue_redraw()

func handle(g,key: String):
	match key:
		"Earlier": dest=maxi(g.next+1,dest-1)
		"Later": dest=mini(g.route.stops.size()-1,dest+1)
		"Terminus": dest=g.route.stops.size()-1
		"Less": count=maxi(1,count-1)
		"More": count=mini(capacity(g),count+1)
		"Pause","Issue":
			opened=false
			g.camera.global_transform=old_view
			g.camera.fov=old_fov
			g.action("Pause")
			if key=="Issue" and available(g):
				pending=true
				g.action("Door")
	g.hud.queue_redraw()

func settle(g,off: int) -> Vector2i:
	for key in booked.keys():
		if int(key)<=g.next: booked.erase(key)
	if g.next==g.route.stops.size()-1: return Vector2i.ZERO
	if pending:
		pending=false
		booked[str(dest)]=int(booked.get(str(dest),0))+count
		return Vector2i(count,count*price(g))
	var riders := mini(42-g.passengers+off,5+(g.next*7)%9)
	var unit:=680 if g.route.west else maxi(15,int(g.route.stops[g.next].get("fare",15)))
	return Vector2i(riders,riders*unit)

func draw(h,g):
	var p := Vector2(h.ws.x-496,(h.ws.y-592)/2)
	var ink := Color("142c32")
	var paper := Color("fbf4dc")
	var green := Color("08635a")
	h.panel(Rect2(p,Vector2(460,592)),Color("0a2029"),23,h.LINE)
	h.txt(p+Vector2(25,46),"টিকিট কাউন্টার",31,h.SNOW,0,h.BN)
	h.button("Pause",Rect2(p+Vector2(333,14),Vector2(104,50)),"Back")
	h.panel(Rect2(p+Vector2(17,80),Vector2(426,414)),paper,13)
	h.txt(p+Vector2(39,115),"DHAKA CITY COACH     /     %02d"%[g.next+1],17,green)
	h.txt(p+Vector2(39,155),"From   "+str(g.route.stops[g.next].name),21,ink)
	h.txt(p+Vector2(39,194),"DESTINATION",15,green)
	h.button("Terminus",Rect2(p+Vector2(287,166),Vector2(137,43)),"Last stop")
	h.button("Earlier",Rect2(p+Vector2(35,220),Vector2(59,56)),"<")
	h.button("Later",Rect2(p+Vector2(367,220),Vector2(59,56)),">")
	h.txt(p+Vector2(230,256),str(g.route.stops[dest].name),20,ink,1)
	h.txt(p+Vector2(230,310),"%.1f km    /    %d Tk per passenger"%[km(g),price(g)],18,green,1)
	h.button("Less",Rect2(p+Vector2(35,331),Vector2(59,54)),"−")
	h.button("More",Rect2(p+Vector2(367,331),Vector2(59,54)),"+")
	h.txt(p+Vector2(230,365),"%d passengers"%count,21,ink,1)
	h.draw_dashed_line(p+Vector2(31,407),p+Vector2(427,407),green,1.6,7)
	h.txt(p+Vector2(38,456),"TOTAL",18,green)
	h.txt(p+Vector2(421,459),"%d Tk"%(count*price(g)),32,ink,2)
	h.button("Issue",Rect2(p+Vector2(18,511),Vector2(424,62)),"Issue tickets & board",true)
