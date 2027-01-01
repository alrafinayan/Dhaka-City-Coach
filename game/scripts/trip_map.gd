extends RefCounted

# The same road coordinates drive the mesh, stop markers and map.
var pins := PackedVector2Array()
var selected := -1
var upcoming := -1
const SERVICE := Color("ffb67c")
const DIM := Color("91a6b4")
var line := PackedVector2Array()
var bounds := Rect2()
var scale := 1.0
var origin := Vector2.ZERO
var route
var split := 0
var here := Vector2.ZERO

func flat(s: float) -> Vector2:
	var p: Vector3=route.center(s)
	return Vector2(p.x,p.z)

func project(s: float) -> Vector2:
	return origin+flat(s)*scale

func prepare(g):
	route=g.route
	line.clear()
	var finish: float=route.stops[-1].s
	var at := clampf(g.s,0,finish)
	bounds=Rect2(flat(0),Vector2.ZERO)
	for i in 901:
		var distance := finish*i/900.0
		if i==0 or distance<at: split=i
		var point := flat(distance)
		line.append(point)
		bounds=bounds.expand(point)
	split+=1
	line.insert(split,flat(at))
	scale=minf(522/maxf(1,bounds.size.x),446/maxf(1,bounds.size.y))
	origin=Vector2(319,339)-bounds.get_center()*scale
	for i in line.size(): line[i]=origin+line[i]*scale
	here=line[split]
	upcoming=route.next_service(g.s)
	selected=upcoming
	pins.clear()
	for at_m in route.plazas:
		pins.append(pin_position(project(at_m)))

func you_offset() -> Vector2:
	return Vector2(-118 if here.x>475 else 16,-17)

# Keep the touch targets off the road line, current location and one another.
func pin_position(dot: Vector2) -> Vector2:
	var reserved := Rect2(here+you_offset(),Vector2(102,34)).grow(25)
	for radius in [46,70,96,128,164]:
		for angle in [0,180,90,270,45,135,225,315,30,150,210,330]:
			var point: Vector2=dot+Vector2.RIGHT.rotated(deg_to_rad(angle))*radius
			if not Rect2(48,109,545,458).has_point(point): continue
			if reserved.has_point(point) or point.distance_to(here)<45 or point.distance_to(Vector2(44,128))<42: continue
			var clear := true
			for other in pins:
				if point.distance_to(other)<53: clear=false
			if not clear: continue
			for j in range(0,line.size(),6):
				if point.distance_squared_to(line[j])<784:
					clear=false
					break
			if clear: return point
	return dot

func select_at(point: Vector2) -> bool:
	for i in pins.size():
		if point.distance_to(pins[i])<=26:
			selected=upcoming if selected==i else i
			return true
	return false

func service_distance(s: float) -> String:
	if selected<0: return "No more services ahead"
	var delta: float=route.plazas[selected]-s
	if absf(delta)<route.PARK_RANGE: return "Here   /   Pull left"
	return distance_label(absf(delta))+(" ahead" if delta>0 else " behind")

func services(h,g,p: Vector2):
	if pins.is_empty(): return
	h.txt(p+Vector2(398,49),"WORKSHOPS   /   Tap a number for distance",16,SERVICE)
	for i in pins.size():
		var dot := p+project(route.plazas[i])
		var marker := p+pins[i]
		var color := SERVICE if route.plazas[i]-g.s> -route.PARK_RANGE else DIM
		h.draw_line(dot,marker,color,2,true)
		h.draw_circle(dot,4,color)
		if i==selected: h.draw_circle(marker,22,h.SNOW,false,2,true)
		h.draw_circle(marker,17,color if i==selected else h.INK)
		h.draw_circle(marker,17,color,false,2,true)
		h.txt(marker+Vector2(0,6),str(i+1),18,h.INK if i==selected else color,1)
	var q := p+Vector2(637,499)
	h.panel(Rect2(q,Vector2(410,98)),Color("233545"),16,Color("9a735a"))
	var title := "GARAGE + HOTEL + PUMP" if route.west else "BUS GARAGE"
	if selected>=0: title=("NEXT  /  " if selected==upcoming else "")+title+"  "+str(selected+1)
	h.txt(q+Vector2(18,30),title,16,SERVICE)
	var label := service_distance(g.s)
	if selected>=0 and (g.roadside.parked(g,selected) if route.west else g.roadside.in_garage(g) and absf(g.s-route.plazas[selected])<7): label="Parked here"
	h.txt(q+Vector2(18,70),label,23)
	if selected>=0: h.txt(q+Vector2(391,68),"Garage 32 m before" if route.west else "5 Tk per 1%",15,h.MUTED,2)


func distance_label(m: float) -> String:
	return "%.1f km"%(m/1000) if m>=1000 else "%d m"%roundi(maxf(0,m))

func draw(h,g):
	var p: Vector2=(h.ws-Vector2(1070,634))/2
	h.draw_rect(Rect2(Vector2.ZERO,h.ws),Color("04121eee"))
	h.panel(Rect2(p,Vector2(1070,634)),Color("102335"),26,h.LINE)
	h.panel(Rect2(p+Vector2(16,82),Vector2(606,514)),Color("132f3b"),18,h.LINE)
	h.txt(p+Vector2(32,51),"Trip map",30)
	h.txt(p+Vector2(195,49),"DRIVE PAUSED",14,h.GOLD)
	h.button("Map",Rect2(p+Vector2(887,16),Vector2(158,50)),"Back to drive",true)
	for i in 14:
		var x := 34+i*44
		h.draw_line(p+Vector2(x,102),p+Vector2(x,576),Color("86bfc511"))
	for i in 11:
		var y := 119+i*44
		h.draw_line(p+Vector2(33,y),p+Vector2(606,y),Color("86bfc511"))
	if not route.west:
		for branch in route.city_lines.roads:
			for j in range(1,branch.size()):
				var segment:=PackedVector2Array()
				for ll in [branch[j-1],branch[j]]:
					var pos:Vector3=route.local(ll)
					segment.append(origin+Vector2(pos.x,pos.z)*scale)
				var pieces:=Geometry2D.intersect_polyline_with_polygon(segment,PackedVector2Array([Vector2(26,92),Vector2(612,92),Vector2(612,586),Vector2(26,586)]))
				for piece in pieces:
					if piece.size()>1: h.draw_polyline(Transform2D(0,p)*piece,Color("375264"),3,true)
	var points := Transform2D(0,p)*line
	h.draw_polyline(points,Color("071925"),11,true)
	h.draw_polyline(points,h.LIME,5,true)
	h.draw_polyline(points.slice(0,split+1),Color("718c9d"),5,true)
	for st in route.stops:
		var dot := p+project(st.s)
		h.draw_circle(dot,5.5,h.INK)
		h.draw_circle(dot,3.3,h.SNOW if st.s>=g.s else h.MUTED)
	var end := p+project(route.stops[-1].s)
	h.draw_circle(end,9,h.GOLD)
	h.draw_circle(end,4,h.INK)
	services(h,g,p)
	h.draw_circle(p+here,21,Color("46c6ff44"))
	h.draw_circle(p+here,11,h.SNOW)
	h.draw_circle(p+here,8,Color("139cee"))
	var offset := you_offset()
	h.panel(Rect2(p+here+offset,Vector2(102,34)),Color("0873b7"),10)
	h.txt(p+here+offset+Vector2(51,22),"YOU",16,h.SNOW,1)
	h.txt(p+Vector2(44,120),"N",15,h.MUTED,1)
	h.stroke([p+Vector2(37,142),p+Vector2(44,128),p+Vector2(51,142)],h.MUTED)
	var last: float=route.stops[-1].s
	var fraction := clampf(g.s/last,0,1)
	var q := p+Vector2(653,0)
	h.txt(q+Vector2(0,116),"ROUTE PROGRESS",15,h.LIME)
	h.txt(q+Vector2(0,159),"%.1f  /  %.1f km"%[minf(last,g.s)/1000,last/1000],26)
	h.txt(q+Vector2(380,159),"%d%%"%roundi(fraction*100),22,h.LIME,2)
	h.panel(Rect2(q+Vector2(0,179),Vector2(380,7)),Color("395567"),4)
	h.panel(Rect2(q+Vector2(0,179),Vector2(maxf(4,fraction*380),7)),h.LIME,4)
	var prev := -1
	for i in route.stops.size():
		if route.stops[i].s<=g.s: prev=i
	var title := "Route start" if prev<0 else str(route.stops[prev].name)
	var since: float=g.s if prev<0 else g.s-route.stops[prev].s
	h.txt(q+Vector2(0,230),"CURRENT POSITION",15,Color("60ccff"))
	h.txt(q+Vector2(0,265),title,22)
	h.txt(q+Vector2(0,294),distance_label(since)+" past this point",17,h.MUTED)
	for i in 2:
		var st: Dictionary=route.stops[g.next if i==0 else -1]
		var y := 345+i*87
		h.draw_line(q+Vector2(0,y-26),q+Vector2(380,y-26),h.LINE,1)
		h.txt(q+Vector2(0,y),"NEXT STOP" if i==0 else "DESTINATION",15,h.LIME if i==0 else h.GOLD)
		h.txt(q+Vector2(0,y+34),st.name,22)
		h.txt(q+Vector2(380,y),distance_label(st.s-g.s)+" remaining",17,h.MUTED,2)
	h.txt(p+Vector2(34,620),"© OpenStreetMap contributors",13,h.MUTED)
