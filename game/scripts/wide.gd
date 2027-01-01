extends RefCounted
const FRAME=preload("res://art/wide.svg")
const Cab=preload("res://scripts/city_cab.gd")
const NIGHT=Color("08141eee")
const EDGE=Color("abcad659")
const GOLD=Color("ffca66")
const MINT=Color("64eac2")
var expanded := false
var meter_rect:=Rect2()
var nearest_oncoming:=INF
var map_origin:=Vector2.INF
var map_s:=-100.0
var outlines: Array[PackedVector2Array]=[]
var ramps: Array[PackedVector2Array]=[]

func point(g,base: Vector2,inv: Transform3D,ds: float,x: float) -> Vector2:
	var v: Vector3=inv*g.route.center(g.s+ds)
	return base+Vector2(clampf(v.x*0.38+x*1.4,-99,99),-ds*0.317)

func map_bounds(h) -> Rect2:
	return Rect2(h.edge+204,h.ws.y-199,232,182)

func map(h,g):
	nearest_oncoming=INF
	var r := map_bounds(h)
	h.zones.Map=r
	h.panel(r,NIGHT,14,EDGE)
	var origin := r.position+Vector2(116,142)
	var inv: Transform3D=g.route.pose(g.s).affine_inverse()
	# Project roadside footprints and ramps in the same moving reference
	# frame as the route. Cap local detail for older mobile GPUs.
	if not g.route.west and (origin!=map_origin or absf(map_s-g.s)>2.0):
		map_origin=origin
		map_s=g.s
		outlines.clear()
		ramps.clear()
		var budget := 36 if g.protection else 100
		var area := Rect2(r.position+Vector2(9,25),Vector2(214,133))
		for key in range(floori((g.s-45)/200),floori((g.s+360)/200)+1):
			for f in g.route.chunks.get(key,[]):
				if budget<=0: break
				if f.kind not in ["building","flyover"] or f.s<g.s-55 or f.s>g.s+370: continue
				var building: bool=f.kind=="building"
				var coords: Array=f.geo.coordinates[0] if building else f.geo.coordinates
				var pts := PackedVector2Array()
				for ll in coords.slice(0,10):
					var q: Vector3=inv*g.route.local(ll)
					var pt := origin+Vector2(q.x*0.38,q.z*0.317)
					if not area.has_point(pt): break
					pts.append(pt)
				if pts.size()<2: continue
				budget-=1
				if building: outlines.append(pts)
				else: ramps.append(pts)
	if not g.route.west:
		for pts in outlines: h.draw_polyline(pts,Color("324251"),1.2)
		for pts in ramps: h.draw_polyline(pts,Color("596878"),3.3)
	var nodes := PackedVector2Array()
	for i in range(-2,25):
		var ds := i*14.5
		if g.s+ds>g.route.length: break
		var p := point(g,origin,inv,ds,0)
		nodes.append(p)
		if not g.route.west:
			for f in g.route.road_events.get(floori((g.s+ds)/200),[]):
				if f.kind=="junction" and absf(f.s-g.s-ds)<7.25:
					h.draw_line(Vector2(r.position.x+9,p.y),Vector2(r.end.x-9,p.y),Color("45515c"),3)
	h.draw_polyline(nodes,Color("4a5c6b"),14,true)
	h.draw_polyline(nodes,Color("13232d"),10,true)
	h.draw_polyline(nodes,MINT,3,true)
	for car in g.traffic.active:
		var ds: float=car.s-g.s
		if car==g.traffic.unit and g.traffic.responding: continue
		if ds< -35 or ds>350: continue
		var pos := point(g,origin,inv,ds,car.x)
		if car.dir<0 and ds>0: nearest_oncoming=minf(nearest_oncoming,ds)
		if car.service!=0:
			h.draw_circle(pos,7,Color("df3438") if car.service==2 else Color("2677cf"))
			h.txt(pos+Vector2(0,4),"+" if car.service==2 else "P",13,Color.WHITE,1)
		else:
			h.draw_circle(pos,4.3,NIGHT)
			h.draw_circle(pos,3.1,h.RED if car.dir<0 else GOLD)
	var stop: float=g.route.stops[g.next].s-g.s
	if stop<350 and stop>=0:
		var pos := point(g,origin,inv,stop,-g.route.half(g.s+stop))
		h.draw_circle(pos,6,Color.WHITE)
		h.draw_circle(pos,3,MINT)
	var here := point(g,origin,inv,0,g.x)
	h.draw_colored_polygon(PackedVector2Array([here+Vector2(0,-10),here+Vector2(8,8),here+Vector2(0,5),here+Vector2(-8,8)]),Color.WHITE)
	h.txt(r.position+Vector2(12,22),"ROUTE   /   350 m",15,MINT)
	if is_finite(nearest_oncoming):
		var warn:=Rect2(r.position+Vector2(0,-38),Vector2(125,32))
		h.panel(warn,NIGHT,10,EDGE)
		h.txt(warn.position+Vector2(62,22),"Opp. %d m"%ceili(nearest_oncoming),16,h.RED,1)
	if g.traffic.responding:
		var alert:=r.position+Vector2(129,-38)
		var col:=Color("285cb4") if int(g.clock*4)%2 else Color("bc3041")
		h.panel(Rect2(alert,Vector2(103,32)),col,10,EDGE)
		var dist:=roundi(absf(g.s-g.traffic.unit.s))
		h.txt(alert+Vector2(51,22),"P   %d m"%dist if g.traffic.unit.enabled else "POLICE",16,Color.WHITE,1)
	var track:=r.position+Vector2(12,151)
	h.draw_line(track,track+Vector2(208,0),Color("536473"),3)
	var progress:=track+Vector2(208*g.s/g.route.length,0)
	h.draw_line(track,progress,MINT,3)
	h.draw_circle(progress,4,Color.WHITE)
	h.txt(r.position+Vector2(220,22),"MAP  +",14,Color.WHITE,2)
	h.txt(r.position+Vector2(116,174),"© OpenStreetMap contributors",12,h.MUTED,1)

func cockpit(h,g):
	var w: float=h.ws.x
	var y: float=h.ws.y
	var x := w/2
	var scale := Vector2(w/1280,y/720)
	h.draw_texture_rect(FRAME,Rect2(Vector2.ZERO,h.ws),false,Color(["ffffff","ffdeb9","888ea6","d2dfeb","c7d1df"][g.weather.mode]))
	h.draw_texture_rect(preload("res://art/express_trim.svg") if g.route.west else preload("res://art/local_trim.svg"),Rect2(Vector2.ZERO,h.ws),false,Color(["ffffff","ffdeb9","888ea6","d2dfeb","c7d1df"][g.weather.mode]))
	h.draw_set_transform(Vector2.ZERO,0,scale)
	Cab.dial(h,Vector2(524,546),absf(g.speed)*0.018)
	Cab.dial(h,Vector2(756,546),g.ride.rpm/3000.0)
	h.txt(Vector2(640,569),"%03d"%roundi(absf(g.speed)*3.6),22,MINT,1)
	h.txt(Vector2(640,588),"KM/H",12,h.MUTED,1)
	h.draw_set_transform(Vector2.ZERO)
	var hub := Vector2(x,y-46)
	var rot: float=g.controls.turn*g.controls.LOCK
	h.draw_set_transform(hub,rot,Vector2.ONE*1.05)
	h.draw_texture_rect(preload("res://art/tour_wheel.svg"),Rect2(-160,-160,320,320),false)
	h.draw_set_transform(Vector2.ZERO)
	g.controls.cab_pos=hub
	if not h.video_mode:
		h.zones.CabWheel=Rect2(hub-Vector2.ONE*175,Vector2.ONE*350)
		h.horn_pad(hub,43)
	if g.camera.hands:
		for side in [-1,1]:
			var a: float=side*1.22+g.controls.turn*0.77
			var grip:=hub+Vector2(sin(a),-cos(a))*149
			var elbow:=Vector2(x+side*257,y+68)
			var wrist:=grip.lerp(elbow,0.39)
			h.draw_line(elbow,wrist,Color("1f313e"),60,true)
			h.draw_line(wrist,grip,Color("a86746"),37,true)
			h.draw_line(wrist,grip,Color("c78961"),26,true)
			h.draw_circle(grip,25,Color("b77653"))
			h.draw_set_transform(grip,a-side*1.4)
			for j in 4:
				var tip:=Vector2(-side*(16-absf(j-1.5)*3),j*9-16)
				h.draw_line(tip+Vector2(side*27,-4),tip,Color("864835"),11,true)
				h.draw_line(tip+Vector2(side*26,-5),tip,Color("e0a47a"),8,true)
			h.draw_line(Vector2(side*7,16),Vector2(-side*21,5),Color("d09367"),14,true)
			h.draw_set_transform(Vector2.ZERO)

# The overlay uses screen coordinates independent of the 3D camera and
# dashboard transforms. All views share the same touch regions.
func instruments(h,g):
	var w: float=h.ws.x
	var y: float=h.ws.y
	var x := w/2
	var rot: float=g.controls.turn*g.controls.LOCK
	map(h,g)
	var edge: float=h.edge
	var c=g.controls
	var left:=Vector2(edge+96,y-109)
	c.wheel_pos=left
	if c.mode==0:
		h.zones.Wheel=Rect2(left-Vector2.ONE*96,Vector2.ONE*192)
		h.draw_set_transform(left,rot)
		h.draw_texture_rect(h.WHEEL,Rect2(-96,-96,192,192),false)
		h.draw_set_transform(Vector2.ZERO)
		h.horn_pad(left,29)
	elif c.mode==1:
		for j in 2: h.button(["Left","Right"][j],Rect2(edge+5+95*j,y-138,85,94),"",c.down("Left" if j==0 else "Right"),true)
	else:
		h.draw_line(left-Vector2(62,0),left+Vector2(62,0),h.MUTED,4)
		h.draw_circle(left+Vector2(c.turn*62,0),11,MINT)
	h.button("Mode",Rect2(edge+10,y-263,171,50),c.MODES[c.mode])
	for i in 4:
		h.button(["Camera","Weather","Music","Pause"][i],Rect2(edge+i*58,15,54,54),"",false,true)
	if g.radio.stream and not expanded:
		h.button("MusicToggle",Rect2(edge,138,106,48),g.radio.label(),g.radio.playing and not g.radio.suspended)
		h.button("MusicStop",Rect2(edge+112,138,105,48),"Stop")
	h.button("Tools",Rect2(edge,79,106,50),"Controls",expanded)
	h.button("Door",Rect2(edge+112,79,105,50),"Close" if g.bus.door_open else "Door",g.bus.door_open)
	if not expanded:
		var label: String="Missions  %d/4"%g.missions.count()
		if g.missions.flash>0: label="+%d Tk   •   Goal"%g.missions.recent
		h.button("DriversFree" if g.free_drive else "Missions",Rect2(edge+224,79,167,50),"Terminals" if g.free_drive else label,g.missions.flash>0)
	if expanded:
		var b=g.bus
		var ids:=["SigL","Hazard","SigR","Lights","Wipers","L glass","R glass"]
		var states: Array=[b.signal_mode in [1,3],b.signal_mode==3,b.signal_mode in [2,3],b.lamps>0,b.wiping,b.windows[0],b.windows[1]]
		for j in 7:
			h.button(ids[j],Rect2(edge+226+60*(j%4),77+60*floori(j/4.0),56,56),"",states[j],true)
	var info:=Vector2(w-edge-256,15)
	h.panel(Rect2(info,Vector2(256,65)),NIGHT,12,EDGE)
	h.txt(info+Vector2(14,24),"৳",20,MINT,0,h.BN)
	h.txt(info+Vector2(34,24),str(g.fare),18)
	h.txt(info+Vector2(242,24),"%s    %d / 42    %s"%[g.journey.time_label(),g.passengers,g.journey.mood()],15,MINT if g.journey.comfort>=80 else GOLD,2)
	h.txt(info+Vector2(14,50),"%02d / %02d   •   %.1f km remaining"%[g.next+1,g.route.stops.size(),(g.route.length-g.s)/1000],15)
	h.button("Rear",Rect2(info+Vector2(0,70),Vector2(76,48)),"Front" if g.camera.rear else "Rear",g.camera.rear)
	h.button("Cruise",Rect2(info+Vector2(81,70),Vector2(83,48)),"Cruise",g.cruise)
	h.button("Cinema",Rect2(info+Vector2(169,70),Vector2(87,48)),"End film" if g.camera.view==7 else "Film",g.camera.view==7)
	var st=g.route.stops[g.next]
	var dist: float=maxf(st.s-g.s,0)
	var compact: bool=absf(st.s-g.s)<=28 or g.camera.rear
	var tag:=Vector2(edge+237,13) if compact else Vector2(x-151,82)
	h.panel(Rect2(tag,Vector2(251 if compact else 302,59)),NIGHT,11,EDGE)
	h.txt(tag+Vector2(13,20),"FREE DRIVE    /    WAYPOINT" if g.free_drive else "DROP OFF" if g.next==g.route.stops.size()-1 else ("TICKET COUNTER   /   KEEP LEFT" if dist<120 else "PICKUP   /   DROP OFF"),12,MINT)
	h.txt(tag+Vector2(13,46),st.name,18)
	if not compact: h.txt(tag+Vector2(289,40),"%.1f km"%(dist/1000) if dist>=1000 else "%d m"%roundi(dist),21,GOLD,2)
	var p:=Vector2(w-edge-223,y-269)
	var speed:=roundi(absf(g.speed)*3.6)
	var lim:=roundi(g.route.limits[g.route.index(g.s)]*3.6)
	meter_rect=Rect2(p,Vector2(223,78))
	h.panel(meter_rect,NIGHT,12,EDGE)
	var sign_pos:=p+Vector2(-27,39)
	h.draw_circle(sign_pos,21,h.RED)
	h.draw_circle(sign_pos,17,Color.WHITE)
	h.txt(sign_pos+Vector2(0,6),str(lim),16,NIGHT,1)
	h.txt(p+Vector2(14,45),"%02d"%speed,38,GOLD if speed>lim else Color.WHITE)
	h.txt(p+Vector2(94,41),"KM/H",15,h.MUTED)
	h.txt(p+Vector2(200,41),"R" if g.speed<0 else "D%d"%g.ride.gear,23,MINT,2)
	for j in 20:
		h.draw_rect(Rect2(p+Vector2(14+j*10,57),Vector2(7,6)),MINT if j<g.ride.rpm/150 else Color("405059"))
	h.pedal("Gas",Rect2(w-edge-97,y-182,97,166),MINT)
	h.pedal("Brake",Rect2(w-edge-223,y-162,110,146),h.RED)
	h.button("Horn",Rect2(w-edge-310,y-132,78,100),"Horn",c.horn,true)
	if not g.camera.rear: g.nose_view.draw(h)
	h.prompt()
