extends RefCounted

const Batch = preload("res://scripts/mesh.gd")
const Route = preload("res://scripts/route.gd")
const CONCRETE := Color("b6b4a9")
const LINE := Color("dad6c4")
const INK := Color("22333d")
const GOLD := Color("d59832")
const GREEN := Color("009b77")
const WALLS := ["d1ac84","e1d3b2","c68671","9fb5b7","caab9b","8fa6af","d5ba9a"]
var route: Route
const Junction=preload("res://scripts/interchange.gd")
var interchange:Junction
const Region=preload("res://scripts/region.gd")
const Bazaar=preload("res://scripts/bazaar.gd")
var astra:=Batch.new()
var street_walls:=Batch.new()
var fronts := Batch.new()
var district := Batch.new()

# All the new city geometry uses one atlas and one surface per chunk.
static func tile(id: int) -> Rect2:
	return Rect2((id%4)*0.25+0.004,(id/4)*0.25+0.004,0.242,0.242)

func apartments(a:Vector3,b:Vector3,height:float,id:int,tint:Color):
	flats.frame=district.frame
	var runs:=maxi(1,roundi(a.distance_to(b)/13.0))
	var levels:=maxi(1,roundi(height/3.15))
	var style:=posmod(id,4)
	for k in runs:
		var left:=a.lerp(b,float(k)/runs)
		var right:=a.lerp(b,float(k+1)/runs)
		for floor_no in range(0,levels,4):
			var count:=mini(levels-floor_no,4)
			var low:=Vector3.UP*(height*floor_no/levels)
			var high:=Vector3.UP*(height*(floor_no+count)/levels)
			var region:=Rect2((style%2)*0.5+0.004,floorf(style/2.0)*0.5+0.005,0.492,0.12*count)
			flats.face(left+low,right+low,right+high,left+high,tint,region)

var flats:=Batch.new()
var fixtures := Batch.new()
var instances:=preload("res://scripts/streets.gd").new()
var station := Batch.new()
var wayfinding := Batch.new()
var airport := Batch.new()
var blocks := Batch.new()
var detail := Batch.new()
var boards := Batch.new()
var signs := Batch.new()
var asphalt := Batch.new()
var bulbs := Batch.new()
var pools := Batch.new()
var facades := Batch.new()
var pavement := Batch.new()
var shops := Batch.new()
var trees := Batch.new()
var palms := Batch.new()
var shade := Batch.new()
var leaf_shadow:=Batch.new()
var ocean := Batch.new()
var crops := Batch.new()
var terrain := Batch.new()
var segment := 0.0
var street := 0
var source: Array
var cursor := 0
var junctions := PackedFloat32Array()
var upload := 0
var rng := RandomNumberGenerator.new()
var signal_points := []
var crosswalks := []
var start: float
var stop: float

func strip(m: Batch, a: Transform3D, b: Transform3D, x1: float, x2: float, y: float,
		col: Color, shift := 0.0, tex := Rect2(0,0,1,1)):
	m.face(a*Vector3(x1,y,0), a*Vector3(x2,y,0), b*Vector3(x2+shift,y,0), b*Vector3(x1+shift,y,0),col,tex)

func begin(map: Route, id: int):
	route = map
	rng.seed = 9875+id
	start = id*Route.SIZE
	stop = minf(start+Route.SIZE,route.length)
	segment=-168 if id==0 else start
	street=-160 if id==0 else int(start)
	source=route.chunks.get(id,[])
	instances.reserve_road(route,start,stop)
	if route.west:
		for at in route.plazas:
			if at-32>=start and at-32<stop: workshop(at-32)
	var site:=Junction.nearest(route,start+100,100)
	if site>=start and site<stop:
		interchange=Junction.new()
		interchange.setup(route,site)
	for f in source:
		if f.kind=="junction": junctions.append(f.s)

# Build in bounded slices. The scene tree, meshes and the route are accessed
# only on the main thread. The next chunk has at least 400 m of lead time.
func advance() -> bool:
	if segment<stop:
		road_piece(segment)
		segment+=4
		return false
	if interchange and interchange.step*4<interchange.path.size():
		interchange.advance(self)
		return false
	if street<stop:
		streetscape(street)
		street+=20
		return false
	if cursor<source.size():
		feature(source[cursor])
		cursor+=1
		return false
	if start==0 and route.depot:
		preload("res://scripts/station.gd").departure(self)
	worn_road()
	for st in route.stops:
		if st.s>=start and st.s<stop:
			shelter(st.s)
			stop_bay(st.s)
			if route.center(st.s).y < 0.25:
				crosswalk(st.s+18)
	return true

# Keep patches deterministic when a streamed section is revisited.
func repairs(s:float):
	var seed_id:=posmod(roundi(s/4.0)*31,113)
	if seed_id>8 or s<0 or route.center(s).y>0.5: return
	var at:=s+0.3
	var end:=minf(stop,s+1.42+seed_id*0.27)
	var x:=route.lane(s,seed_id%route.lanes(s))+(0.68 if seed_id%2 else -0.68)
	var w:=0.34+0.04*seed_id
	var a:=route.pose(at,x)
	var b:=route.pose(end,x+0.08*sin(s))
	var tone:=Color("787a7d") if seed_id%3 else Color("b2aea5")
	asphalt.face(a*Vector3(-w,0.014,0.08),a*Vector3(w,0.014,0),b*Vector3(w-0.06,0.014,-0.09),b*Vector3(-w+0.05,0.014,0),tone,Rect2(0.37,0.18,0.26,0.23))
	for side in [-1,1]:
		paint_line(a*Vector3(side*w,0.022,0),b*Vector3(side*(w-0.05),0.022,0),Color("373637"),0.029)

func road_piece(s: float):
	repairs(s)
	if route.depot and s>=-32 and s<120:
		var frame:=route.pose(s,-route.half(s))
		var target:=route.pose(s+4,-route.half(s+4))
		strip(asphalt,frame,target,-34,-0.08,0.029,Color("b0aca2"),0,Rect2(0,-fposmod(s,16)/16-0.25,7,0.25))
		if int(s)%8==0:
			strip(blocks,frame,target,-2.6,-2.45,0.043,LINE,0)
		if s<48: strip(blocks,frame,target,-16.5,-16.35,0.043,GOLD,0)
	if not route.west and route.bay_width(s)>0 and s>=120:
		var apron:=route.pose(s,-route.half(s))
		var apron_end:=route.pose(s+4,-route.half(s+4))
		strip(asphalt,apron,apron_end,-7,0,0.025,Color("958e86"),0,Rect2(0,0,1,1))
	if route.west:
		highway(s)
		return
	var end := minf(s+4,stop)
	var a := route.pose(s)
	var b := route.pose(end)
	var w := route.half(s)
	var junction := false
	for at in junctions:
		if absf(at-s-2)<5.5:
			junction=true
			break
	var v := route.half(end)
	var right := w+8.2
	# Texture coordinates follow lane centres. Break the V coordinate into
	# short repeating runs to avoid precision issues on mobile GPUs.
	var u := fposmod(s,8.0)/8
	for k in ceili(maxf(w,v)*2/Route.WIDTH):
		var l := k*Route.WIDTH
		var r := minf(l+Route.WIDTH,2*w)
		var nr := minf(l+Route.WIDTH,2*v)
		asphalt.face(a*Vector3(minf(l,2*w)-w,0,0),a*Vector3(r-w,0,0),b*Vector3(nr-v,0,0),
			b*Vector3(minf(l,2*v)-v,0,0),Color("a9aaab"),Rect2(0,-fposmod(s,16)/16-0.25+0.213*k,1,0.25))
	strip(asphalt,a,b,-w-0.72,-w,0,Color("898e95"),w-v,Rect2(0,u,0.2,0.5))
	strip(asphalt,a,b,w,right+0.76,0,Color("9a9ca4"),v-w,Rect2(0,u,2.38,0.5))
	# A continuous ground ribbon replaces 5 overlapping, almost coplanar ground slabs.
	var g0 := a.origin
	var g1 := b.origin
	g0.y=-0.27
	g1.y=-0.27
	var tx := Vector3(205,0,0)
	var farmland:=preload("res://scripts/delta_land.gd").open_land(route,s)
	terrain.face(g0-tx,g0+tx,g1+tx,g1-tx,Color("c7c0a7"),Rect2(0,u,46,0.5))
	for side in [-1,1]:
		var x: float = -w-0.36 if side<0 else right+0.28
		var change: float = (v-w)*side
		if farmland:
			strip(terrain,a,b,x-3.8 if side<0 else x,x if side<0 else x+3.8,0.002,Color("9c9764"),change,Rect2(0,u,1,0.5))
			continue
		if junction or (side<0 and route.garage_distance(s)<72) or (side<0 and route.depot and s>=-32 and s<120):
			continue
		strip(blocks,a,b,x-0.07,x+0.07,0.025,LINE,change)
		var base: float = x+side*1.85
		if s>7720 or s<2100:
			var paving:=tile(6)
			if side<0:
				paving.position.x+=paving.size.x
				paving.size.x*=-1
			strip(district,a,b,base-1.64,base+1.64,0.16,Color("cabfaf"),change,paving)
		else:
			strip(pavement,a,b,base-1.64,base+1.64,0.16,Color("c3baaa"),change,Rect2(0,0,1,1))
		strip(pavement,a,b,base+side*1.64,base+side*6.4,0.01,Color("b6b1a1"),change,Rect2(0,0,1,1))
		blocks.beam(a*Vector3(x+side*0.33,0.08,0),b*Vector3(x+change+side*0.33,0.08,0),
			0.28,(INK if s>4200 else Color("d64735")) if int(s/4) % 2 else LINE,0.17)
	# Drain grilles and a planted pedestrian verge on Airport Road.
	if not farmland and not junction and route.garage_distance(s)>72 and a.origin.y<0.12 and (not route.depot or s>=120):
		var left := -w-0.96
		if int(s)%24==0:
			strip(detail,a,b,left-0.68,left,0.176,Color("666962"),w-v)
			detail.frame=a
			detail.box(Vector3(left-0.19,0.189,-2),Vector3(0.41,0.04,1.26),INK)
			for j in 7:
				detail.box(Vector3(left-0.19,0.215,-2.52+j*0.17),Vector3(0.39,0.03,0.059),Color("818780"))
			detail.frame=Transform3D.IDENTITY
		if s>=2100 and s<11550 and not at_station(s):
			var access := false
			for event in route.road_events.get(floori(s/200),[]):
				if absf(event.s-s-2)<9: access=true
			for gate in route.gates:
				if absf(route.marks[roundi(gate/10)]-s-2)<10: access=true
			if not access:
				var green := Color("155846")
				var x := -w-2.83
				var p := a*Vector3(x,0.16,0)
				var q := b*Vector3(x+w-v,0.16,0)
				strip(district,a,b,x-1.67,x-0.07,0.188,Color("dfdc93"),w-v,tile(7))
				for h in [0.33,0.88]:
					detail.beam(p+Vector3.UP*h,q+Vector3.UP*h,0.072,green)
				for k in 3:
					var pole := p.lerp(q,k/3.0)
					detail.beam(pole,pole+Vector3.UP*0.93,0.064,green)
				if int(s)%16!=0:
					detail.beam(p+Vector3(-0.15,0.28,0),q+Vector3(-0.15,0.28,0),0.48,Color("477143"),0.52)
	if int(s)%44==0 and not junction:
		detail.frame=a
		for j in route.lanes(s):
			detail.box(Vector3(-w+j*Route.WIDTH+0.14,0.048,-1),Vector3(0.11,0.032,0.13),GOLD)
		detail.frame=Transform3D.IDENTITY
	for lane in route.lanes(s):
		if lane==0 or int(s/4)%2==1:
			continue
		var x := -w+lane*Route.WIDTH
		strip(blocks,a,b,x-0.075,x+0.075,0.024,LINE,w-v)
	if int(s/4)%2==0:
		strip(blocks,a,b,w+4.55,w+4.7,0.025,LINE,v-w)
	if not junction:
		instances.divider(a*Vector3(w+0.55,0.24,0),b*Vector3(v+0.55,0.24,0),0.86,INK if int(s/4)%2 else GOLD)
	if a.origin.y>0.01 or b.origin.y>0.01:
		for x in [-w-1,right+1]:
			var k := signf(x)
			var delta := (v-w)*k
			var end_post := a*Vector3(x,1.26,0)
			var z := b*Vector3(x+delta,1.26,0)
			blocks.beam(end_post,z,0.12,Color("597875"))
			detail.beam(end_post-Vector3.UP*0.29,end_post+Vector3.UP*0.06,0.11,INK)
			if int(s)%12==0:
				detail.beam(end_post-Vector3.UP*0.68-a.basis.x*k*0.19,end_post-Vector3.UP*0.43-a.basis.x*k*0.19,0.15,GOLD)
		blocks.beam(a*Vector3(4,-0.65,0),b*Vector3(4,-0.65,0),w+v+14,CONCRETE,1.1)
		for x in [-w-1,right+1]:
			blocks.beam(a*Vector3(x,0.55,0),b*Vector3(x+(v-w)*signf(x),0.55,0),0.3,CONCRETE,1.1)

func streetscape(s: float):
	if not route.west and route.garage_distance(s)<42:
		if route.garage_distance(s)<1: workshop(s)
		return
	if route.depot and s>=-40 and s<120: return
	var site:=Junction.nearest(route,s,146)
	if site>=0:
		Junction.verges(self,site,s)
		# The cloverleaf owns this corridor so a tree, billboard or parked
		# car cannot grow through a loop or the lower road.
		return
	if route.coast and absf(route.station(s)-379960)<58:
		if int(route.station(s))==379960:coastal_portal(route.pose(s),route.half(s),3*route.half(s)+route.median(s))
		return
	if route.city.begins_with("savar") and not route.west:
		preload("res://scripts/delta_land.gd").savar(self,s,route.half(s),route.pose(s))
		if preload("res://scripts/delta_land.gd").open_land(route,s):
			if int(s)%40==0: instances.light(route.pose(s),route.half(s))
			return
	instances.populate(self,s)
	if route.west:
		countryside(s)
		return
	var base := route.pose(s)
	var w := route.half(s)
	preload("res://scripts/astra.gd").populate(self,base,w,s)
	for m in [blocks,detail,bulbs,signs,pools,trees,palms,shops,shade,fronts,district]:
		m.frame=base
	if base.origin.y<0.2:
		median_garden(s,base)
	if int(s)%40==0:
		instances.light(base,w)
		for side in [-1,1]:
			var p := Vector3(w+0.55+side*3.2,8.55,0)
			bulbs.box(p-Vector3.UP*0.11,Vector3(0.93,0.13,0.38),Color("ffe8a2"))
			# Light pools are translucent geometry so the lamp count doesn't
			# consume the GLES per-object light budget.
			var l := Vector3(p.x,0.045,0)
			pools.face(l+Vector3(-5,0,8),l+Vector3(5,0,8),l+Vector3(5,0,-8),l+Vector3(-5,0,-8),Color(1,0.75,0.34,0.29))
		if base.origin.y>2:
			blocks.box(Vector3(4,-4,0),Vector3(2,7,2),CONCRETE)
	if base.origin.y<0.2 and route.market_traffic(s) and not at_station(s) and (s<2360 or s>7720):
		var clear:=int(s)%60==20
		for at in junctions:
			if absf(at-s)<11: clear=false
		if clear:
			Bazaar.cart(self,Vector3(-w-4.86,0.025,-5.1),int(s/60))
	if base.origin.y<0.5 and not at_station(s):
		var pole := Vector3(-w-3.5,0,0)
		blocks.box(pole+Vector3.UP*4,Vector3(0.22,8.6,0.22),Color("746659"))
		detail.box(pole+Vector3.UP*7.8,Vector3(1.6,0.1,0.15),INK)
		for j in [-1,1]:
			var p := pole+Vector3(j*0.58,7.8,0)
			var q := base.affine_inverse()*(route.pose(s+20)*Vector3(-route.half(s+20)-3.5+j*0.58,7.8,0))
			detail.beam(p,(p+q)*0.5-Vector3.UP*0.6,0.035,INK)
			detail.beam((p+q)*0.5-Vector3.UP*0.6,q,0.035,INK)
		if int(s)%120==40:
			tong(Vector3(-w-5.8,0,0))
		if int(s)%400==80:
			direction_sign(s,0)
	for side in [-1,1]:
		if side<0 and at_station(s): continue
		if side>0 and s<8700:
			# Fill the setback beyond the elevated metro without covering the station.
			if base.origin.y<0.19:
				var back:=w+26.8+1.75*sin(s*0.037)
				if int(s)%100!=40 and base.basis.z.dot(route.pose(s+40).basis.z)>0.98:
					var height:=11.32+3.16*posmod(int(s/20),6)
					var wall:=Color(WALLS[posmod(int(s/20),7)]).lightened(0.56)
					facades.frame=base
					facades.box(Vector3(back+6.9,height*0.5,1),Vector3(13.6,height,17.6),wall,Rect2(0,0,1.36,height/12.8))
					blocks.box(Vector3(back+6.9,height,1),Vector3(14.1,0.26,18.1),CONCRETE)
				for k in 3:
					var loc:=Vector3(back-2,2.83,k*6-5)
					leaf_card(loc,7.6,6.9,Color("a5c088"))
			continue
		var x: float = -w-rng.randf_range(4,6) if side<0 else w+rng.randf_range(12,16)
		var p := Vector3(x,-base.origin.y-0.45,rng.randf_range(-6,6))
		tree(p,rng.randi_range(0,2))
		if base.origin.y<0.2:
			if (int(s)+20)%120!=60 and int(s)%100!=0:
				if s<14300 or side<0: market(Vector3((-w-9.2) if side<0 else (w+18.3),0,3),side)
			elif int(s)%100==0:
				detail.box(Vector3(x,0.2,0),Vector3(2.1,0.55,15.2),Color("7e796e"))
				for k in 7:
					leaf_card(Vector3(x,0.89,k*2-6),2.7,1.84,Color("719451"))
		if side==1 and int(s)%40==0:
			tree(p+Vector3(4,0,9),0)
		if int(s)%40==0:
			# Distant skyline behind the mapped footprints.
			var h := rng.randf_range(14,52)
			var wall := Color(WALLS[rng.randi()%7])
			var far_block:=p+Vector3(side*87,0,0)
			facades.frame=base
			facades.box(far_block+Vector3.UP*h*0.5,Vector3(29,h,36),wall.lightened(0.56),Rect2(0,0,2.4,h/12.8))
			blocks.box(far_block+Vector3.UP*h,Vector3(29.8,0.39,36.83),wall)
			# Mid-distance infill behind gaps in OSM building coverage.
			if side>0:
				var q := p+Vector3(23,0,0)
				district.frame=base
				for k in 4:
					var along := Vector3.FORWARD.rotated(Vector3.UP,k*PI/2)
					var out := along.rotated(Vector3.UP,PI/2)
					var a := q+out*11.5-along*11.5
					var b := q+out*11.5+along*11.5
					apartments(a,b,h,floori(s/40),wall.lightened(0.78))
				blocks.box(q+Vector3.UP*h,Vector3(23.34,0.51,23.34),wall)

# The panel and both posts share one transform and one setback. The
# overhead signs that belong to bridges and toll canopies stay overhead.
func direction_sign(s:float,id:int):
	var width:=4.84 if route.west else 4.18
	var x:=route.outside_road(s,-1,3.0,width*0.5,1.18)
	var height:=3.42
	var batch:=boards if route.west else signs
	for k in [-1,1]:
		var foot:=Vector3(x+k*width*0.33,0,0)
		blocks.box(foot+Vector3.UP*1.8,Vector3(0.102,3.68,0.102),Color("637172"))
		blocks.box(foot+Vector3.UP*0.25,Vector3(0.245,0.5,0.245),CONCRETE)
	blocks.box(Vector3(x,height,0.1),Vector3(width+0.09,width*0.25+0.09,0.105),INK)
	if route.west:
		batch.board(Vector3(x,height,0.17),width,width*0.25,id)
	else:
		var station=preload("res://scripts/station.gd")
		wayfinding.frame=blocks.frame
		station.sign_face(wayfinding,Vector3(x,height,.17),width,station.place_id(route,s,true))
		wayfinding.frame=Transform3D.IDENTITY

func median_garden(s: float,base: Transform3D):
	for j in 5:
		var at := s+j*4
		if route.center(at).y>0.2: continue
		var clear := true
		for cross in junctions:
			if absf(at-cross)<8: clear=false
		for st in route.stops:
			if absf(at-st.s-18)<6: clear=false
		if not clear: continue
		var mid := base.affine_inverse()*route.pose(at,route.half(at)+route.inner(at)+0.55).origin
		var end := base.affine_inverse()*route.pose(at+4,route.half(at+4)+route.inner(at+4)+0.55).origin
		for h in [0.73,1.21]:
			detail.beam(mid+Vector3.UP*h,end+Vector3.UP*h,0.064,Color("546462"))
		detail.beam(mid,mid+Vector3.UP*1.33,0.092,Color("3e5450"))
		var shrub := mid.lerp(end,0.5)
		leaf_card(shrub+Vector3.UP*0.86,1.14,1.16,Color("95b758"))
		if int(at)%48==8:
			blocks.beam(shrub,shrub+Vector3.UP*3.7,0.16,Color("5f503c"))
			leaf_card(shrub+Vector3.UP*4.49,3.5,3.36,Color("b6c669"))

func market(p: Vector3, side: int):
	# Tin awnings, shuttered bays and small retail units nearer the pavement.
	var sign_dir := 1 if side<0 else -1
	var width := rng.randf_range(7,13)
	var val := rng.randi_range(5,9)
	var offset := Vector3.RIGHT*sign_dir
	for z in [-0.5,0.0,0.5]:
		if not instances.clear_of_road(blocks.frame*(p+Vector3.BACK*width*z),2.6): return
	var front := p+offset*1.61
	blocks.box(p+Vector3.UP*1.74,Vector3(3.2,3.7,width),Color(WALLS[val%7]))
	var r := Vector3.BACK*width*0.5
	shops.face(front-r,front+r,front+r+Vector3.UP*2.6,front-r+Vector3.UP*2.6,Color.WHITE,Rect2(0,0,1,1))
	signs.board(front+Vector3.UP*3.09+offset*0.04,width*0.95,1.05,val,sign_dir*PI/2)
	var c := Color(["9e3022","128676","9b4740","234d68","cd7739"][val-5])
	var edge := front+offset*1.46+Vector3.UP*2.34
	var ridge := front+Vector3.UP*2.58
	detail.face(edge-r,edge+r,ridge+r,ridge-r,c)
	detail.box(edge,Vector3(0.06,0.26,width),c)
	# Hand-painted end wall, scalloped canvas and a raised concrete apron.
	detail.box(p+Vector3.UP*3.66,Vector3(3.56,0.14,width+0.42),Color("57605d"))
	signs.board(p+r+Vector3(0,2.13,0.035),3.08,0.91,val)
	detail.box(p+r+Vector3(0,0.48,0.014),Vector3(3.21,1.02,0.05),c)
	detail.box(front+offset*0.71,Vector3(2.52,0.27,width+0.22),CONCRETE)
	for j in 7:
		var stripe := r*((j+0.25)/3.5-1)
		var band := r/14
		detail.face(edge+stripe-band+Vector3.UP*0.014,edge+stripe+band+Vector3.UP*0.014,ridge+stripe+band+Vector3.UP*0.014,ridge+stripe-band+Vector3.UP*0.014,c.lightened(0.46))
		detail.box(edge+stripe+offset*0.04,Vector3(0.026,0.27,width/14),c.lightened(0.46))
	var block_id:=floori(street/20.0)+side*3
	if route.market_traffic(street) and block_id%3!=0:
		Bazaar.floors(self,p,side,width,block_id)
	elif val in [6,8] and width>8:
		# Flats above the shops, with projecting grilles and service pipes.
		var mid := p-offset*1.7
		var wall := Color("dfbd91") if val==6 else Color("b7cdbc")
		blocks.box(mid+Vector3.UP*6.85,Vector3(6.46,6.22,width),wall)
		for level in 2:
			var sill := front+Vector3.UP*(3.85+level*3.04)
			blocks.box(sill,Vector3(2.04,0.2,width+0.25),CONCRETE)
			for j in [-1,0,1]:
				var pane: Vector3= sill+r*j*0.61+Vector3.UP*1.35
				blocks.box(pane,Vector3(0.24,1.86,1.95),Color("263b43"))
				detail.box(pane+offset*0.14,Vector3(0.065,1.92,0.088),LINE)
				for k in [-1,0,1]:
					detail.box(pane+offset*0.97+Vector3.BACK*k*0.75-Vector3.UP*0.78,Vector3(0.06,0.98,0.06),INK)
			for h in [0.36,0.7,1.02]:
				detail.box(sill+offset*0.97+Vector3.UP*h,Vector3(0.07,0.06,width),INK)
		blocks.box(mid+Vector3.UP*10.04,Vector3(7.8,0.22,width+0.48),CONCRETE)
		blocks.rounded(mid+Vector3.UP*10.99+r*0.51,Vector3(1.84,1.76,1.84),0.58,INK)
		detail.box(front+r*0.95+offset*0.22+Vector3.UP*6.8,Vector3(0.14,6.3,0.14),LINE)
	if val in [8,9]:
		var counter := front+offset*1.05-r*0.52
		detail.oval(counter+Vector3(0,1.36,-1.06),Vector3(0.18,0.21,0.17),Color("c1bba7"),7)
		detail.beam(counter+Vector3(0,1.41,-1.1),counter+Vector3(0,1.58,-1.37),0.062,INK)
		for k in 7:
			detail.box(counter+Vector3(0,2.43-k%2*0.11,k*0.22-0.73),Vector3(0.08,0.29,0.18),[GOLD,Color("c74633"),GREEN][k%3])
		detail.box(counter+Vector3.UP*0.59,Vector3(0.81,0.95,2.52),Color("90502d"))
		detail.box(counter+Vector3.UP*1.09,Vector3(0.89,0.08,2.66),Color("e4c892"))
		for j in 3:
			var tray := counter+Vector3(0,1.22,(j-1)*0.83)
			detail.box(tray,Vector3(0.68,0.17,0.74),INK)
			detail.box(tray+Vector3.UP*0.15,Vector3(0.58,0.18,0.65),Color(["e5b539","74a536","dc5629"][j]))
	for side_end in [-1,1]:
		var v: Vector3=edge+r*side_end*0.95
		detail.beam(v,v-Vector3.UP*2.37,0.062,INK)
	shade.patch(front+Vector3.UP*0.042,Vector2(6,width*1.25),0.72)

func leaf_card(p: Vector3, w: float, h: float, col: Color):
	if not instances.clear_of_road(trees.frame*p,w*.5): return
	var u := Vector3.UP*h*0.5
	for j in 2:
		var a := j*PI/2+0.42+0.12*sin(p.z*1.57+p.x)
		var r := Vector3(cos(a),0,sin(a))*w*0.5
		trees.face(p-r-u,p+r-u,p+r+u,p-r+u,col)

# Project the canopy only onto nearby ground. This also runs without
# dynamic sun shadows on phones in the low power profile.
func canopy_shadow(p:Vector3,h:float,style:int):
	leaf_shadow.frame=blocks.frame
	var across:float=-signf(p.x)*3.4
	var spread:=6.2 if style==1 else 9.3
	var foot:=Vector3(p.x+across,0.049,p.z+1.4)
	leaf_shadow.patch(foot,Vector2(spread,spread*1.38),0.26 if style==1 else 0.40)
	leaf_shadow.patch(foot+Vector3(across*0.72,0.004,-h*0.36),Vector2(spread*0.9,spread),0.22)

# Crossed, slightly curved crown planes share a root. Extra height below
# the canopy lets the road pass under the foliage. No per-tree nodes.
func rain_tree(root:Vector3,h:float,width:float,phase:float):
	if not instances.clear_of_road(trees.frame*root,width*.565+1.35): return
	var joint:=root-Vector3.UP*0.12
	for j in 2:
		var angle:=phase*0.253+j*1.571
		var v:=Vector3(cos(angle),0,sin(angle))
		var axis:=v.cross(Vector3.UP)
		var span:=width*(0.94+0.085*sin(phase+j*2.7))
		var height:=(h+1.3)*(1.0-j*0.073)
		var tint:=Color("dfdfdf") if j==0 else Color("bebdba")
		tint.a=0.42
		for i in 3:
			var a:=i/3.0
			var b:=(i+1)/3.0
			var foot:=joint-Vector3.UP*0.16
			var left:=foot+v*(a-0.456)*span
			var right:=foot+v*(b-0.456)*span
			var top:=Vector3.UP*height+axis*0.64*sin(phase)
			trees.face(left,right,right+top+axis*pow(b-0.456,2)*3.5,left+top+axis*pow(a-0.456,2)*3.5,tint,Rect2(a,0,b-a,1))
	if absf(root.y)<1.0:
		canopy_shadow(root,h,0)
		shade.patch(Vector3(root.x,0.046,root.z),Vector2(5.4,7.7),0.52)

func tree(p: Vector3, style: int):
	var h := rng.randf_range(6.7,10.5)
	if style!=1:
		var phase:=p.x*0.89+p.z+blocks.frame.origin.z*0.26
		rain_tree(p,h*(1.28+0.18*cos(phase)),h*(1.09+0.22*sin(phase)),phase)
		return
	if not instances.clear_of_road(blocks.frame*p,4.9): return
	var top := p+Vector3.UP*h
	blocks.beam(p,top,0.26 if style!=2 else 0.49,Color("53493c"))
	if absf(p.y)<1:
		canopy_shadow(p,h,style)
		shade.patch(Vector3(p.x,0.19,p.z),Vector2(6,8),0.58)
		var towards := 3 if p.x<0 else -3
		shade.patch(Vector3(p.x+towards,0.047,p.z+2),Vector2(6,9),0.15)
	if style==1:
		for j in 10:
			var v := Vector3(cos(j*0.628),0,sin(j*0.628))*rng.randf_range(3.2,4.9)
			var q := v.cross(Vector3.UP)*0.29
			var mid := top+v*0.47+Vector3.UP*rng.randf_range(0.7,1.2)
			var end := top+v-Vector3.UP*rng.randf_range(0.5,2.2)
			palms.face(top-q,mid-q,mid+q,top+q,Color.WHITE,Rect2(0,0,0.5,1))
			palms.face(mid-q,end-q,end+q,mid+q,Color("d5dc9c"),Rect2(0.5,0,0.5,1))
		leaf_card(top,2.4,1.5,Color("c3d096"))

func tong(p: Vector3):
	blocks.box(p+Vector3.UP*1.1,Vector3(2.6,2.2,3.6),Color("714e38"))
	detail.box(p+Vector3(1.31,1.55,0),Vector3(0.11,1.1,3.3),INK)
	detail.box(p+Vector3(1.53,1,0),Vector3(0.6,0.18,3.6),GOLD)
	blocks.box(p+Vector3.UP*2.35,Vector3(3.6,0.18,4),Color("cb4535"))
	signs.board(p+Vector3(1.64,2.42,0),3.8,0.85,4,PI/2)
	for i in 6:
		detail.box(p+Vector3(1.5,1.24,i*0.28-0.8),Vector3(0.16,0.28,0.16),LINE if i%2 else GREEN)

func building(f: Dictionary):
	var ring: Array = f.geo.coordinates[0]
	var floor_poly := PackedVector2Array()
	var h := float(f.levels)*3.2+0.4
	var wall := Color(WALLS[rng.randi()%7])
	var road := route.pose(f.s)
	# Sample complete walls, including long facades that straddle a bend.
	var previous:=route.local(ring[-2])
	for ll in ring.slice(0,-1):
		var p := route.local(ll)
		for i in range(0,ceili(previous.distance_to(p)),3):
			if not instances.clear_of_road(previous+previous.direction_to(p)*i,1.7): return
		previous=p
		var x := (road.affine_inverse()*p).x
		if x > -route.half(f.s)-(9.0 if at_station(f.s) else 3.5) and x < route.half(f.s)+11.6:
			return
		floor_poly.append(Vector2(p.x,p.z))
	var indices := Geometry2D.triangulate_polygon(floor_poly)
	for i in range(0,indices.size(),3):
		var a := floor_poly[indices[i]]
		var b := floor_poly[indices[i+1]]
		var c := floor_poly[indices[i+2]]
		var top := Vector3(c.x,h,c.y)
		blocks.face(Vector3(a.x,h,a.y),Vector3(b.x,h,b.y),top,top,CONCRETE)
	for i in ring.size()-1:
		var a := route.local(ring[i])
		var b := route.local(ring[i+1])
		var d := a.distance_to(b)
		if d<0.1:
			continue
		if d>=6 and f.levels>=2:
			apartments(a-Vector3.UP*0.33,b-Vector3.UP*0.33,h+0.33,int(f.s/3),wall.lightened(0.83))
		else:
			facades.face(a-Vector3.UP*0.33,b-Vector3.UP*0.33,b+Vector3.UP*h,a+Vector3.UP*h,wall.lightened(0.41),
				Rect2(0,0,maxf(1,roundf(d/3.3))/4.0,float(f.levels)/4.0))
		var v := (b-a).normalized()
		var facing := v.cross(Vector3.UP)
		if facing.dot(road.origin-(a+b)*0.5)<0:
			facing = -facing
		if d<2.6 or absf(f.x)>50 or facing.dot((road.origin-(a+b)*0.5).normalized())<0.4:
			continue
		var outward := facing*0.09
		if d>=12 and int(f.s)%2==1:
			var shop_uv:=Rect2(0.002,0.508,0.496,0.237)
			if v.cross(Vector3.UP).dot(facing)<0:
				shop_uv.position.x+=shop_uv.size.x
				shop_uv.size.x*=-1
			district.face(a+outward,b+outward,b+outward+Vector3.UP*3.5,a+outward+Vector3.UP*3.5,Color.WHITE,shop_uv)
		else:
			shops.face(a+outward,b+outward,b+outward+Vector3.UP*2.8,a+outward+Vector3.UP*2.8,Color.WHITE,Rect2(0,0,maxf(1,roundf(d/9.0)),1))
		detail.beam(a+Vector3.UP*3.65,b+Vector3.UP*3.65,1.48,Color("c7bca5"),0.19)
		for level in range(1,mini(f.levels,12)):
			if rng.randf()<0.32:
				var lamp := a+v*0.58+facing*0.05+Vector3.UP*(1.5+level*3.2)
				bulbs.beam(lamp,lamp+v*minf(1.6,d-0.7),0.04,Color("edbf76"),1.45)
		var sign_id:=rng.randi_range(5,9)
		if d<12 or int(f.s)%2==0:
			signs.board((a+b)*0.5+Vector3.UP*2.86+facing*0.24,minf(d,10),1.35,sign_id,atan2(facing.x,facing.z))

# Thin ribbons follow the local road tangent instead of floating on bends.
func paint_line(p: Vector3,q: Vector3,col: Color,width := 0.14):
	var side: Vector3=(q-p).normalized().cross(Vector3.UP)*width*0.5
	detail.face(p-side,p+side,q+side,q-side,col)

func approach_arrow(s: float,lane: int):
	detail.frame=route.pose(s,route.lane(s,lane))
	var tip:=Vector3(0,0.048,-1.9)
	paint_line(Vector3(0,0.048,1.9),tip,LINE,0.23)
	for side in [-1,1]:
		paint_line(Vector3(0.68*side,0.048,-0.69),tip,LINE,0.22)
	detail.frame=Transform3D.IDENTITY

func stop_bay(s: float):
	approach_arrow(s-28,0)
	asphalt.frame=Transform3D.IDENTITY
	for j in range(-23,-10,3):
		var t:=route.pose(s+j,route.lane(s+j,0))
		for side in [-1,1]:
			paint_line(t*Vector3(side*1.57,0.052,0),t*Vector3(side*1.57,0.052,-1.66),GOLD,0.14)
	var gold:=Color("ffcf4d")
	for j in range(-8,8,2):
		var a:=route.pose(s+j,route.lane(s+j,0))
		var b:=route.pose(s+j+2,route.lane(s+j+2,0))
		strip(asphalt,a,b,-1.55,1.55,0.021,Color("548c75"),0,Rect2(0,-j/16.0-0.125,1,0.125))
		for side in [-1,1]:
			var pt:=Vector3(side*1.6,0.046,0)
			paint_line(a*pt,b*pt,gold)
		if j==-8 or j==6:
			var t:=a if j<0 else b
			paint_line(t*Vector3(-1.6,0.046,0),t*Vector3(1.6,0.046,0),LINE)

func junction_box(s: float):
	if at_station(s+10): return
	for lane in route.lanes(s-12): approach_arrow(s-12,lane)
	var w:=minf(route.half(s+6),route.half(s+15))-0.23
	var gold:=Color("f2bf3f")
	detail.frame=route.pose(s+10.5)
	# Clip both diagonal families to the outgoing carriageway.
	for sign_x in [-1,1]:
		var edge:=Vector3(sign_x*w,0.042,4.5)
		paint_line(edge,Vector3(edge.x,edge.y,-4.5),gold)
		paint_line(Vector3(-w,edge.y,sign_x*4.5),Vector3(w,edge.y,sign_x*4.5),gold)
		for i in range(-6,7):
			var offset:=i*2.35
			var lo:=maxf(-w,-4.5-offset)
			var hi:=minf(w,4.5-offset)
			if hi-lo<0.2: continue
			var y: float=0.04+sign_x*0.002
			paint_line(Vector3(sign_x*lo,y,lo+offset),Vector3(sign_x*hi,y,hi+offset),gold,0.115)
	detail.frame=Transform3D.IDENTITY

func crosswalk(s: float):
	for prev in crosswalks:
		if absf(prev-s)<11:
			return
	crosswalks.append(s)
	var w := route.half(s)
	detail.frame = route.pose(s)
	for j in floori(2*w):
		detail.box(Vector3(-w+j+0.5,0.035,0),Vector3(0.52,0.022,3.6),LINE)

func at_station(s: float) -> bool:
	for st in route.stops:
		if absf(st.s-s)<21: return true
	return false

func shelter(s: float):
	preload("res://scripts/station.gd").build(self,s)

func feature(f: Dictionary):
	var s := float(f.s)
	var w := route.half(s)
	for m in [blocks,detail,signs,bulbs,facades,shops,shade,district]:
		m.frame=Transform3D.IDENTITY
	if f.kind=="level":
		route.lines.crossing(self,f)
		return
	if f.kind=="rail":
		preload("res://scripts/terminal.gd").track(self,f.idx)
		return
	if f.kind=="building":
		if not route.west and f.x<0 and route.garage_distance(s)<24: return
		if s>2540 and s<4330 and (f.x>15 or f.x< -52): return
		if not route.tracks.is_empty() and s>=4200 and s<=12800:
			var idx := clampi(route.marks.bsearch(s),0,route.tracks.size()-1)
			var offset := (route.pose(s).affine_inverse()*route.tracks[idx]).x
			if absf(f.x-offset)<17: return
		building(f)
	elif f.kind=="footbridge":
		overpass(s,w)
	elif f.kind in ["flyover","metro"]:
		viaduct(f,s,w)
	elif f.kind in ["stop","fuel"]:
		var p := route.local(f.geo.coordinates)
		if f.kind=="fuel":
			blocks.box(p+Vector3.UP*4.2,Vector3(10,0.55,13),Color("217ebd"))
			for i in [-1,1]:
				blocks.box(p+Vector3(0,2,i*4),Vector3(0.7,4,0.7),LINE)
			signs.board(p+Vector3(0,4.1,-6.6),7,1.6,11,PI)
		elif f.x < -w-0.6 or f.x>w+8.9:
			blocks.box(p+Vector3.UP*1.6,Vector3(0.1,3.3,0.1),INK)
			signs.board(p+Vector3.UP*3,2.35,0.79,10,PI)
		else:
			# Some OSM stops are stop positions directly on a traffic lane.
			# Paint the marker on the pavement instead of planting a pole there.
			detail.frame=Transform3D(route.pose(s).basis,p+Vector3.UP*(route.center(s).y+0.04))
			detail.box(Vector3.ZERO,Vector3(1.15,0.018,0.13),GOLD)
	elif f.kind=="junction":
		for ll in f.branches:
			var q := route.local(ll)
			var p := route.center(s)
			var dir := (q-p).normalized()
			if absf(dir.dot(route.pose(s).basis.x))<0.28:
				continue
			var end := p+dir*minf(65,maxf(17,p.distance_to(q)))
			blocks.beam(p-Vector3.UP*0.1,end-Vector3.UP*0.1,7.5,Color("52565e"),0.18)
			# Start lane markings only beyond the junction and centre divider.
			var along:=route.pose(s).basis.x.dot(dir)
			var offset:=(w+(9.0 if along>0 else 0.78))/absf(along)
			if offset+3<p.distance_to(end):
				var start_point:=p+dir*offset
				var right:=dir.cross(Vector3.UP)*3.72
				district.face(start_point-right,start_point+right,end+right,end-right,Color("ebedf1"),Rect2(0.751,0.504,0.248,0.242))
	elif f.kind=="signal":
		for light in signal_points:
			if absf(light-s)<18:
				return
		signal_points.append(s)
		blocks.frame = route.pose(s,-w-0.8-route.verge(s))
		blocks.box(Vector3(0,2.8,0),Vector3(0.21,5.6,0.21),INK)
		blocks.box(Vector3(0,5,0),Vector3(0.75,1.8,0.6),INK)
		if not route.west:
			blocks.box(Vector3(w*0.5+0.4,6.36,0),Vector3(w+1.0,0.19,0.21),INK)
			blocks.box(Vector3(0,5.92,0),Vector3(0.21,0.88,0.21),INK)
			blocks.box(Vector3(w+0.8,5.49,0),Vector3(0.89,1.79,0.54),INK)
			detail.frame=route.pose(s)
			paint_line(Vector3(-w,0.056,0),Vector3(w,0.056,0),LINE,0.39)
		crosswalk(s+3)
		if not route.west: junction_box(s)
	elif f.kind=="crossing":
		crosswalk(s)
	elif f.kind=="bump":
		detail.frame=route.pose(s)
		for j in ceili(w*2):
			detail.box(Vector3(j-w+0.5,0.085,0),Vector3(1,0.17,0.73),INK if j%2 else GOLD)

func overpass(s: float,w: float):
	var base := route.pose(s)
	for m in [blocks,detail,signs,bulbs,shade]:
		m.frame=base
	var span := w+(6.7 if route.west else 7.74)+route.verge(s)+route.inner(s)*0.65
	var teal := Color("166059")
	var roof := Color("148782")
	blocks.box(Vector3(4,6.28,0),Vector3(span*2+2,0.37,3.55),CONCRETE)
	blocks.box(Vector3(4,9.09,0),Vector3(span*2+2.4,0.19,4.37),roof)
	for side in [-1,1]:
		var z: float=1.64*side
		blocks.box(Vector3(4,6.03,z),Vector3(span*2+2,0.39,0.22),teal)
		blocks.box(Vector3(4,7.56,z),Vector3(span*2+2,0.095,0.09),teal)
		blocks.box(Vector3(4,8.96,z),Vector3(span*2+2,0.1,0.17),GOLD)
		var count := ceili(span)
		for i in count+1:
			var x := 4-span+2*span*i/count
			detail.box(Vector3(x,7.67,z),Vector3(0.115,2.69,0.129),teal)
			if i<count:
				detail.beam(Vector3(x,6.5,z),Vector3(x+span/count,7.52,z),0.078,teal)
				detail.beam(Vector3(x+span/count,7.52,z),Vector3(x+2*span/count,6.5,z),0.078,teal)
		var x: float=4+span*side
		blocks.box(Vector3(x,3,0),Vector3(1.05,6.1,2.11),CONCRETE)
		for j in 6:
			blocks.box(Vector3(x,0.3+j*0.52,0),Vector3(1.08,0.51,2.15),GOLD if j%2 else INK)
		var top := Vector3(x,6.11,1.25)
		var bottom := Vector3(x,0,13)
		blocks.beam(top,bottom,2.15,CONCRETE,0.32)
		for j in 27:
			detail.box(top.lerp(bottom,j/27.0)+Vector3.UP*0.22,Vector3(2.15,0.26,0.45),CONCRETE)
		for k in [-1,1]:
			var r := Vector3(k,1.39,0)
			blocks.beam(top+r,bottom+r,0.112,teal)
			for j in 9:
				detail.box(top.lerp(bottom,j/8.0)+r-Vector3.UP*0.61,Vector3(0.089,1.26,0.088),teal)
	var station=preload("res://scripts/station.gd")
	wayfinding.frame=base
	station.sign_face(wayfinding,Vector3(0,6.87,1.88),7.68,station.place_id(route,s))
	wayfinding.frame=Transform3D.IDENTITY
	for j in 4:
		bulbs.box(Vector3(4-span*0.75+j*span*0.5,8.94,0),Vector3(1.4,0.15,0.4),Color("fff2c1"))
	shade.patch(Vector3(4,0.056,0),Vector2(span*2.66,9),0.76)

func viaduct(f: Dictionary,s: float,w: float):
	var a := route.local(f.geo.coordinates[0])
	var b := route.local(f.geo.coordinates[1])
	if a.distance_to(b)<0.05: return
	var layer := clampi(int(f.tags.get("layer","1")),1,4)
	var y := Vector3.UP*(7.92+layer*2.1)
	var side := (b-a).normalized().cross(Vector3.UP)
	var axis := (b-a).normalized()
	a-=axis*0.21
	b+=axis*0.21
	blocks.beam(a+y,b+y,8.32,CONCRETE,1.21)
	blocks.beam(a+y+Vector3.UP*0.63,b+y+Vector3.UP*0.63,7.64,Color("505764"),0.09)
	for k in [-1,1]:
		var curb: Vector3=y+side*k*3.94+Vector3.UP*1.09
		blocks.beam(a+curb,b+curb,0.38,CONCRETE,1.04)
		var stripe: Vector3=curb+side*k*0.21-Vector3.UP*0.28
		detail.beam(a+stripe,b+stripe,0.045,Color("178d78"),0.31)
		var rib: Vector3=y+side*k*2.45-Vector3.UP*0.9
		blocks.beam(a+rib,b+rib,1.18,Color("898980"),0.83)
		blocks.beam(a+curb+Vector3.UP*0.74,b+curb+Vector3.UP*0.74,0.13,Color("597675"))
		var pieces := clampi(ceili(a.distance_to(b)/4.0),1,18)
		for i in pieces:
			var u := a.lerp(b,float(i)/pieces)+curb
			detail.beam(u+Vector3.UP*0.44,u+Vector3.UP*0.76,0.1,INK)
	if a.distance_to(b)>3:
		var mid := (a+b)*0.5
		mid.y=route.center(s).y+0.04
		shade.frame=Transform3D(Basis.looking_at(axis,Vector3.UP),mid)
		shade.patch(Vector3.ZERO,Vector2(15,a.distance_to(b)*1.65),0.58)
	var rel: Vector3=route.pose(s).affine_inverse()*a
	if not route.tracks.is_empty() and s>2400 and s<12800:
		var nearest := clampi(route.marks.bsearch(s),0,route.tracks.size()-1)
		if a.distance_to(route.tracks[nearest])<11: return
	if rel.x < -w-1.95 or rel.x>w+10.4:
		var cap := a+y-Vector3.UP*1.65
		blocks.beam(a,cap,1.85,CONCRETE)
		for i in 4:
			blocks.box(a+Vector3.UP*(0.26+i*0.37),Vector3(2.08,0.37,2.08),GOLD if i%2 else INK)
		blocks.beam(cap-side*3.7,cap+side*3.7,1.97,CONCRETE,0.93)
		for k in [-1,1]:
			blocks.beam(cap-Vector3.UP*2.1,cap+side*k*2.83,1.22,CONCRETE,0.82)
		detail.beam(a+y+side*3.9,a+y+side*3.9+Vector3.UP*6.72,0.12,INK)
		bulbs.box(a+y+side*3.9+Vector3.UP*6.72,Vector3(0.81,0.16,0.68),LINE)

func highway(s: float):
	var t := minf(s+4,stop)
	var a := route.pose(s)
	var b := route.pose(t)
	var w := route.half(s)
	var v := route.half(t)
	var r := 3*w+route.median(s)
	var nr := 3*v+route.median(t)
	var water := route.river(s)
	var bridge := water or a.origin.y>1
	var site:=Junction.nearest(route,s+2,146)
	var split:=site>=0 and absf(s+2-site)<Junction.DECK
	var rural := route.open_center(s)
	var verge := 0.97 if bridge else (0.52 if rural else 1.58)
	var uv := Rect2(0,-fposmod(s,16)/16-0.25,1,0.25)
	for j in 2:
		var l := -w if j==0 else r-w*2
		var nl := -v if j==0 else nr-v*2
		var count := ceili(maxf(w,v)*2/Route.WIDTH)
		for k in count:
			var dx := k*Route.WIDTH
			var p := l+minf(dx,2*w)
			var q := l+minf(dx+Route.WIDTH,2*w)
			var np := nl+minf(dx,2*v)
			var nq := nl+minf(dx+Route.WIDTH,2*v)
			asphalt.face(a*Vector3(p,0,0),a*Vector3(q,0,0),b*Vector3(nq,0,0),b*Vector3(np,0,0),Color("83878a") if site>=0 else Color("a9a9a5"),Rect2(0,uv.position.y+0.213*k+0.327*j,1,0.25))
		if route.lanes(s)>1 and int(s/4)%2==0:
			strip(blocks,a,b,l+3.47,l+3.63,0.029,LINE,nl-l)
		var side := -1 if j==0 else 1
		var edge := -w if j==0 else r
		var shift := w-v if j==0 else nr-r
		if split:
			Junction.main_edge(self,a,b,s-site,side)
		else:
			strip(asphalt,a,b,edge,edge+side*verge,0,Color("868981"),shift,uv)
		var worn := rural and posmod(int(s/4)+j,17) in [3,4,10]
		strip(blocks,a,b,edge-0.084,edge+0.084,0.034,Color("afa997") if worn else LINE,shift)
		if not bridge and route.limits[route.index(s)]>=14 and not at_station(s) and route.bay_width(s)==0:
			var lip := edge+side*(verge+0.07)
			strip(terrain,a,b,lip,lip+side*(0.35+0.18*sin(s*0.39)),0.012,Color("a28a65"),shift,Rect2(0,0,0.2,2))
		var x := edge+side*verge
		if split: continue
		if bridge and site>=0:
			Junction.approach(self,a*Vector3(x,0,0),b*Vector3(x+shift,0,0),s+2-site)
		elif bridge:
			blocks.beam(a*Vector3(x,0.39,0),b*Vector3(x+shift,0.39,0),0.36,CONCRETE,0.81)
			blocks.beam(a*Vector3(x,1.18,0),b*Vector3(x+shift,1.18,0),0.085,Color("356771"))
			blocks.box(a*Vector3(x,0.88,0),Vector3(0.13,0.71,0.13),INK)
			detail.box(a*Vector3(x-side*0.2,0.5,0),Vector3(0.048,0.16,0.22),GOLD)
		else:
			strip(terrain,a,b,x,edge+side*5.25,-0.038,Color("b4a58b"),shift,Rect2(0,0,1,1))
			for rut in [2.18,3.98]:
				var track: float=edge+side*rut
				strip(terrain,a,b,track-0.19,track+0.19,-0.019,Color("9f9179"),shift,Rect2(0,0,0.15,1))
			if side<0 and maxf(route.bay_width(s),route.bay_width(t))>0:
				asphalt.face(a*Vector3(-w,0.017,0),a*Vector3(-w-route.bay_width(s)-1,0.017,0),b*Vector3(-v-route.bay_width(t)-1,0.017,0),b*Vector3(-v,0.017,0),Color("c4bbab"),uv)
			if route.limits[route.index(s)]>=14 and int(s)%(80 if rural else 16)==0 and (side>0 or route.bay_width(s)==0):
				x=edge+side*5.1
				var p := a*Vector3(x+side*0.54,0.45,0)
				blocks.box(p,Vector3(0.16,1.05,0.16),LINE)
				blocks.box(p+Vector3.UP*0.23,Vector3(0.18,0.25,0.18),INK)
				detail.box(p+Vector3.UP*0.24,Vector3(0.19,0.094,0.19),GOLD)
	var inner := route.inner(s)
	var next_inner := route.inner(t)
	asphalt.face(a*Vector3(w,0.005,0),a*Vector3(w+route.median(s),0.005,0),b*Vector3(v+route.median(t),0.005,0),b*Vector3(v,0.005,0),Color("aaaeb4"),uv)
	if inner>0.2:
		strip(blocks,a,b,w-0.09,w+0.04,0.03,LINE,v-w)
		strip(blocks,a,b,w+inner-0.17,w+inner-0.035,0.03,GOLD,v-w+next_inner-inner)
	if rural and w>3.14:
		for offset in [0.14,0.81]:
			strip(blocks,a,b,w+offset,w+offset+0.13,0.035,GOLD,v-w)
	elif w>3.14 and not route.lines.near_gate(s+2,23):
		if site>=0 and bridge:
			var p:=a*Vector3(w+inner+0.53,0,0)
			var q:=b*Vector3(v+next_inner+0.53,0,0)
			if absf(s+2-site)<28:
				Junction.wall(self,p,q,int(s/4)%3==0)
			else:
				Junction.rail(self,p,q)
				var plant:=Transform3D(Basis(Vector3.UP,s).scaled_local(Vector3(0.26,0.27,0.4)),p+Vector3.UP*0.67)
				instances.add("grove",plant,Color("85a765"))
				instances.add("grove",plant.translated((q-p)*0.52),Color("729058"))
				Junction.rail(self,p+a.basis.x*0.36,q+b.basis.x*0.36)
		else:
			instances.divider(a*Vector3(w+inner+0.5,0.247,0),b*Vector3(v+next_inner+0.5,0.247,0),0.78,GOLD if int(s/4)%2 else INK)
	elif route.open_center(s) and route.open_center(t):
		if int(s/4)%2==0:
			strip(blocks,a,b,w+0.02,w+0.18,0.035,LINE,v-w)
	else:
		strip(blocks,a,b,w,w+0.175,0.035,GOLD,v-w)
	if bridge:
		if site>=0:
			for rib in [-6,-3,0,3,6]:
				var girder:=Vector3(4.1+rib,-0.87,0)
				blocks.beam(a*girder,b*girder,0.64,Color("807c73"),0.31)
				blocks.beam(a*girder-Vector3.UP*0.17,b*girder-Vector3.UP*0.17,1.13,CONCRETE,0.18)
			blocks.beam(a*Vector3(4.1,-0.4,0),b*Vector3(4.1,-0.4,0),15.5 if split else 17.3,CONCRETE,0.76)
		else:
			blocks.beam(a*Vector3(w,-0.69,0),b*Vector3(v,-0.69,0),4*w+4,CONCRETE,1.31)
	# Across Bangladesh the service runs east-west, so use the local road normal.
	var g := a.origin
	var h := b.origin
	g.y=-0.39
	h.y=-0.39
	var left := a.basis.x*290
	var right := b.basis.x*290
	if route.coast and s>=383200:
		shoreline(s,t)
	elif water:
		blocks.face(g-left,g+left,h+right,h-right,Color("397e91"))
	else:
		if int(s)%200==0:
			var q := route.center(s+100)
			q.y=-0.49-0.12*posmod(int(s/200),5)
			var dx := Vector3.RIGHT*310
			var dz := Vector3.BACK*310
			terrain.face(q-dx+dz,q+dx+dz,q+dx-dz,q-dx-dz,Color("95b46a"),Rect2(0,0,42,42))

func countryside(s: float):
	if route.lines.near_gate(s,48): return
	var section: Dictionary=route.lines.parallel(s)
	var rail_side:=0
	if not section.is_empty():
		var a:Vector3=route.lines.point(route,section,s)
		var b:Vector3=route.lines.point(route,section,s+20)
		route.lines.tracks(self,a,b,false)
		rail_side=signi(int(section.x[0]))
		if int(s)%80==0:
			blocks.box(a+Vector3(3.4,0.85,0),Vector3(0.21,1.96,0.21),LINE)
	var f := route.pose(s)
	var w := route.half(s)
	var r := 3*w+route.median(s)
	for batch in [blocks,detail,bulbs,signs,pools,trees,palms,shops,shade,boards,facades,crops,fronts]:
		batch.frame=f
	if int(route.station(s)) in [27340,59860,181160,267820] and rail_side==0: Region.mosque(self,Vector3(-w-24,0,0))
	var stop_id := route.near_plaza(s)
	if stop_id>=0 and route.plazas[stop_id]==s: plaza(w,s)
	if route.coast and s>=383200:
		beach_life(s,r,f)
		return
	var river := route.river(s)
	if river and route.coast:
		if route.station(s)>240000: karnaphuli(s,f,w,r)
		return
	var town := route.limits[route.index(s)]<14 and not river and (route.coast or (absf(route.station(s)-105300)>165 and absf(route.station(s)-112000)>165))
	if town and int(s)%100==40 and route.bay_width(s)==0 and not at_station(s) and f.origin.y<0.2:
		Bazaar.cart(self,Vector3(-w-7.94,0,-5.7),int(s/100))
	if f.origin.y>1:
		blocks.box(Vector3(w,-f.origin.y/2,0),Vector3(2.6,f.origin.y,2.1),CONCRETE)
	if town and w>3.14 and not route.open_center(s):
		median_garden(s,f)
	if town:
		for side in [-1,1]:
			var curb := -w-6.05 if side<0 else r+6.05
			if side<0 and (route.bay_width(s)>0 or at_station(s)): continue
			var ahead := f.affine_inverse()*(route.pose(s+20)*Vector3(curb,0.075,0))
			blocks.beam(Vector3(curb,0.075,0),ahead,2.24,CONCRETE,0.19)
			var arm := Vector3(curb+side*3.0,6.81,0)
			detail.beam(arm,arm-Vector3.UP*7,0.17,CONCRETE)
			for j in 3:
				var pin := arm-Vector3.UP*0.24*j
				var mid := f.affine_inverse()*(route.pose(s+10)*(pin-Vector3.UP*0.64))
				detail.beam(pin,mid,0.037,INK)
				detail.beam(mid,f.affine_inverse()*(route.pose(s+20)*pin),0.037,INK)
	if (river or town or int(s)%240==0) and not at_station(s):
		var x := -w-5.45 if route.west and not river else -w-1.27
		if route.bay_width(s)>0: x=-w-20
		blocks.box(Vector3(x,4.65,0),Vector3(0.14,9.42,0.14),INK)
		blocks.beam(Vector3(x,9.3,0),Vector3(x+3,9.86,0),0.12,INK)
		bulbs.box(Vector3(x+3,9.82,0),Vector3(1.14,0.124,0.4),Color("ffe8b2"))
	if river:
		# Parallel rail crossing, distant boats and ripples on the Jamuna.
		var y := -f.origin.y
		blocks.beam(Vector3(117,y+11,0),f.affine_inverse()*(route.pose(s+20)*Vector3(117,11-route.center(s+20).y,0)),6.5,CONCRETE,1.6)
		blocks.box(Vector3(117,y+5,0),Vector3(3.2,11,3.2),CONCRETE)
		for j in 8:
			var x := rng.randf_range(22,150)*(-1 if j%2 else 1)
			detail.box(Vector3(x,y-0.27,rng.randf_range(-10,10)),Vector3(rng.randf_range(1,7),0.04,0.21),Color("88b7b6"))
		if int(s)%340==0:
			var p := Vector3(-52,y,0)
			blocks.box(p,Vector3(4.6,1.6,18),Color("552b21"))
			blocks.box(p+Vector3(0,2,2),Vector3(3.9,2.69,7),LINE)
			blocks.box(p+Vector3(0,3.5,2),Vector3(4.1,0.23,8),Color("b54736"))
		return
	if (int(s)%640==40 and s>160) or (not route.coast and int(s) in [route.toll_at-180,route.toll_at+6520,route.toll_at+640]):
		direction_sign(s,12 if not route.coast and int(s) in [route.toll_at-180,route.toll_at+6520] else route.destination(s))
	if not route.coast and int(route.station(s)) in [105300,112000]:
		blocks.box(Vector3(w,6.39,0),Vector3(4*w+7,0.65,12),Color("106f6b"))
		for x in [-w-1.56,w+0.43,r+1.58]:
			blocks.box(Vector3(x,3.22,0),Vector3(0.48,6.44,0.54),CONCRETE)
			blocks.box(Vector3(x,1.3,0),Vector3(0.91,2.7,3.4),GOLD)
			blocks.box(Vector3(x,2.03,0),Vector3(0.95,0.94,3.43),INK)
		boards.board(Vector3(w,6.57,6.1),8,1.98,12)
		blocks.box(Vector3(w,6.12,6.04),Vector3(4*w+7,0.13,0.12),GOLD)
		for x in [-1.8,1.8]:
			blocks.box(Vector3(x,5.65,6.03),Vector3(1.18,0.56,0.23),INK)
			if s!=route.toll_at: bulbs.box(Vector3(x,5.65,6.21),Vector3(0.85,0.28,0.15),GREEN)
		for x in [-w-1.56,r+1.58]:
			blocks.box(Vector3(x,3,0),Vector3(2.45,0.24,4.7),Color("237164"))
			blocks.box(Vector3(x,1.25,0),Vector3(1.88,2.5,3.7),Color("dfd6ae"))
			blocks.box(Vector3(x,2,0),Vector3(1.91,1.13,3.75),Color("204255"))
			for j in 12:
				blocks.box(Vector3(x,0.15,j-5.5),Vector3(2.18,0.35,1),GOLD if j%2 else INK)
		blocks.box(Vector3(0,0.037,7.6),Vector3(2*w,0.025,0.38),LINE)
	for side in [-1,1]:
		if side==rail_side or (side<0 and (route.bay_width(s)>0 or at_station(s))): continue
		var x := -w-6.45 if side<0 else r+6.45
		var p := Vector3(x,-f.origin.y-0.4,rng.randf_range(-6,6))
		tree(p,rng.randi_range(0,2))
		if not town and route.open_center(s):
			avenue(s,side,-w if side<0 else r)
		if town and route.station(s)>15000 and int(s/20+side+2)%3!=0 and f.origin.y<0.4:
			homestead(Vector3(x+side*6.9,0,0),side,int(s/20)+side+2,true)
		elif town:
			var q := p+Vector3(side*17,0,0)
			var height := rng.randf_range(8,30)
			blocks.box(q+Vector3.UP*height/2,Vector3(15,height,18),CONCRETE)
			for k in 4:
				var along := Vector3.FORWARD.rotated(Vector3.UP,k*PI/2)
				var out := along.rotated(Vector3.UP,PI/2)
				var a := q+out*9.13-along*9.13
				var b := a+along*18.26
				district.frame=f
				apartments(a,b,height,int(s/20)+side,Color(WALLS[rng.randi()%7]).lightened(0.84))
			blocks.box(q+Vector3.UP*height,Vector3(18.55,0.38,18.55),LINE)
			market(Vector3(x+side*3.5,0,0),side)
		else:
			if f.origin.y<0.1 and posmod(int(s/20)+side*5,17)==3:
				village_pond(x,side)
				continue
			for j in 3:
				var c := Vector3(x+side*(18+j*28),-f.origin.y-0.165+j*0.022,0)
				preload("res://scripts/delta_land.gd").plot(self,c,j,rng.randi()%97)
			if not route.coast and route.station(s)>255000:
				if int(s)%440==0 and side<0: Region.orchard(self,Vector3(x-1.1,0,0))
				for row in 3:
					for col in 2:
						var root := Vector3(x+side*(11+row*8),-f.origin.y,col*9-4)
						detail.box(root+Vector3.UP*1.63,Vector3(0.34,3.56,0.34),Color("523725"))
						leaf_card(root+Vector3.UP*4.4,8.5,6.4,Color("afcd9b"))
			tree(p+Vector3(side*rng.randf_range(21,58),0,5),0)
			if (int(s)+side*40)%140==0 and f.origin.y<0.4:
				homestead(Vector3(x+side*6.6,0,0),side,int(s/20)+side+2,false)
			elif (int(s)+side*60)%300==0:
				market(Vector3(x+side*4,0,1),side)
			if side<0 and int(s)%40==0:
				blocks.box(Vector3(x-1.67,4.1,0),Vector3(0.21,8.64,0.21),CONCRETE)
				var end := f.affine_inverse()*(route.pose(s+40)*Vector3(-route.half(s+40)-7.07,8.32,0))
				detail.beam(Vector3(x-1.67,8.32,0),end,0.038,INK)

# Local axes put the veranda towards the highway on either side.
func homestead(p: Vector3,side: int,style: int,flat: bool):
	var front := Vector3.LEFT*side
	var up := Vector3.UP
	var along := Vector3.BACK
	var lime := Color(["e0b994","c1ccae","aacaca","c88967","e5d699","ca8665"][style%6])
	var tin := Color(["798c93","925547","52777b","9b9992","597586"][style%5])
	var wood := Color("654231")
	var shutter := Color(["205654","414f5c","643731"][style%3])
	blocks.box(p+front*1.4,Vector3(13,0.25,15),Color("b9a37b"))
	shade.patch(p+front*1.8+up*0.15,Vector2(13,15),0.85)
	blocks.box(p+front*0.8+up*0.33,Vector3(8.6,0.5,10.5),Color("865d47"))
	for j in 2:
		blocks.box(p+front*(5.3+0.38*j)+up*(0.29-0.09*j),Vector3(0.4,0.35-0.14*j,2.24),CONCRETE)
	var floors := 2 if flat else 1
	for level in floors:
		var base := p+up*level*3.25
		blocks.box(base+up*2.12,Vector3(6.6,3.14,10),lime.darkened(0.09*level))
		var wall := base+front*3.34
		blocks.box(wall+up*1.78,Vector3(0.13,2.48,1.48),wood)
		for sign_z in [-1,1]:
			var pane: Vector3= wall+along*(sign_z*3.12)+up*2.15
			blocks.box(pane,Vector3(0.17,1.51,1.79),shutter)
			detail.box(pane+front*0.1,Vector3(0.04,1.22,1.56),INK)
			for j in range(-2,3):
				detail.box(pane+front*0.14+along*j*0.28,Vector3(0.05,1.25,0.047),CONCRETE)
			var end: Vector3= base+along*sign_z*5.03
			for j in [-1,1]:
				var pane_end: Vector3= end+up*2.11+front*j*1.52
				blocks.box(pane_end,Vector3(1.37,1.38,0.1),shutter)
				detail.box(pane_end+up*0.79,Vector3(1.72,0.11,0.83),CONCRETE)
				detail.box(pane_end+along*sign_z*0.064,Vector3(0.064,1.42,0.06),lime)
		for j in [-3,-1,1,3]:
			var post: Vector3= base+front*4.94+along*j*1.63
			blocks.box(post+up*2.04,Vector3(0.17,3.02,0.17),LINE if flat else wood)
			if flat or abs(j)>1:
				detail.box(post+up*1.02,Vector3(0.24,1.01,0.24),lime)
		if flat:
			blocks.box(base+front*0.9+up*3.73,Vector3(9.06,0.23,10.64),CONCRETE)
			for j in 3:
				detail.box(base+front*4.96+up*(0.85+j*0.32),Vector3(0.08,0.09,10),shutter)
	if flat:
		blocks.box(p+up*7.25,Vector3(6.86,0.48,10.32),lime)
		blocks.oval(p+up*8.12+along*2,Vector3(1.05,1.27,1.05),INK)
		detail.box(p+up*9.29+along*2,Vector3(1,0.21,1),INK)
	else:
		crops.frame=blocks.frame
		var face:=p+front*3.57+up*2.04
		var edge_z:=along*5
		var half_y:=up*1.53
		crops.face(face-edge_z-half_y,face+edge_z-half_y,face+edge_z+half_y,face-edge_z+half_y,Color("f0ede3"),Rect2(0.005,0.008,0.49,0.481))
		for end in [-1,1]:
			var plane:Vector3=p+along*end*5.14+up*2.04
			var span:=front*3.31
			crops.face(plane-span-half_y,plane+span-half_y,plane+span+half_y,plane-span+half_y,Color("d1cabe"),preload("res://scripts/delta_land.gd").TIN)
		var ridge := p+up*5.54
		var dz := along*5.52
		for k in [-1,1]:
			var edge: Vector3= p+front*k*3.99+up*3.42
			crops.face(edge-dz,edge+dz,ridge+dz,ridge-dz,tin.lightened(0.43),preload("res://scripts/delta_land.gd").TIN)
			for j in range(-11,12):
				var offset := along*j*0.49
				detail.beam(edge+offset,ridge+offset,0.041,tin.lightened(0.24))
			var tip: Vector3= p+up*3.66+along*5*k
			blocks.face(tip-front*3.32,tip+front*3.32,tip+up*1.86,tip+up*1.86,lime.darkened(0.19))
		var lip := p+front*5.52+up*3.31
		var top := p+front*3.35+up*3.78
		crops.face(lip-dz,lip+dz,top+dz,top-dz,tin.lightened(0.36),preload("res://scripts/delta_land.gd").TIN)
		detail.beam(lip-dz,lip+dz,0.12,wood)
		var fence := p+front*7.52
		for k in [-1,1]:
			var mid: Vector3= fence+along*4.21*k
			for j in 3:
				detail.box(mid+up*(0.42+j*0.36),Vector3(0.08,0.085,5.26),Color("b3804c"))
			for j in range(-2,3):
				detail.box(mid+along*j*1.28+up*0.69,Vector3(0.1,1.46,0.1),wood)
		if style%2:
			var cord := p+front*5.66+along*3.27+up*2.48
			detail.beam(cord-along*1.75,cord+along*1.75,0.035,wood)
			for j in 3:
				detail.box(cord+along*(j-1)-up*0.56,Vector3(0.04,1.14,0.89),Color(["a43142","e4c15f","4278a1"][j]))

func worn_road():
	var hole := route.pothole(floori(start/Route.SIZE))
	if hole.z<=0: return
	var seed_rng := RandomNumberGenerator.new()
	seed_rng.seed=roundi(hole.y)
	detail.frame=route.pose(hole.y,hole.x)
	var previous := PackedVector3Array()
	# Broken aggregate, exposed base and a dark inner bowl.
	for ring in 4:
		var points := PackedVector3Array()
		for j in 16:
			var t := j*TAU/16
			var radius: float=hole.z*[1.46,1.04,0.83,0.53][ring]*seed_rng.randf_range(0.88,1.1)
			points.append(Vector3(cos(t)*radius,[0.016,0.047,0.036,0.019][ring],sin(t)*radius*1.43))
		for j in 16:
			if ring>0:
				var color: Color=[LINE,Color("685e51"),Color("393731"),Color("25252a")][ring]
				detail.face(previous[j-1],previous[j],points[j],points[j-1],color.lightened(seed_rng.randf_range(0,0.077)))
			if ring==3:
				var mid := Vector3.UP*0.016
				detail.face(points[j-1],points[j],mid,mid,Color("191e21"))
			if ring==0 and j%3==0:
				var pos := points[j]
				var dir := Vector3(pos.x,0,pos.z).normalized()
				for k in 4:
					var q := pos+dir*0.387+Vector3(seed_rng.randf_range(-0.14,0.14),0,seed_rng.randf_range(-0.19,0.19))
					detail.beam(pos,q,0.036-0.006*k,Color("242526"),0.009)
					pos=q
		previous=points
	for j in 18:
		var pos := Vector3(seed_rng.randf_range(-1.1,1.1),0.04,seed_rng.randf_range(-1.42,1.42))
		if pos.length()>hole.z:
			detail.box(pos,Vector3(0.06,0.027,0.083),Color("83765e"))
	for j in [-1,1]:
		asphalt.frame=route.pose(hole.y+5.3*j,route.lane(hole.y,0))
		var p := Vector3.UP*0.019
		var l := Vector3.RIGHT*1.51
		var u := Vector3.BACK*1.46
		asphalt.face(p-l+u,p+l+u,p+l-u,p-l-u,Color("81878b"),Rect2(0,0,0.9,0.44))

# Facing south on Marine Drive the Bay of Bengal is on the right.
# Smooth the outer cross-section so tight bends do not fold the far hills over the road.
func shore_profile(s: float) -> PackedVector3Array:
	var f := route.pose(s)
	var p := f.origin
	p.y=-0.14
	var r := route.half(s)*3+route.median(s)
	var side := f.basis.x
	side.y=0
	var wide := (route.center(s+70)-route.center(s-70)).cross(Vector3.UP).normalized()
	var rise := 1.0+0.33*sin(s*0.023)+0.14*sin(s*0.072)
	var beach := 23.0+3.1*sin(s*0.037)
	var y := Vector3.UP
	return PackedVector3Array([p-wide*134+y*(rise*56),p-wide*59+y*(rise*37),p-wide*32+y*(rise*17),p-side*20+y*(rise*4),p-side*15,p-side*2,p+side*(r+0.4),p+side*(r+5)-y*0.26,p+wide*beach-y*1.54,p+wide*(beach+4)-y*1.75,p+wide*(beach+304)-y*1.75])

func shoreline(s: float,t: float):
	var a := shore_profile(s)
	var b := shore_profile(t)
	var hues := ["284432","23452e","3e5d39","6d7147","727d48","69784d","bfaa82","dac49d","a89674"]
	for j in 9:
		if j<5:
			terrain.face(a[j],a[j+1],b[j+1],b[j],Color(hues[j]),Rect2(0,0,3,1))
		else:
			blocks.face(a[j],a[j+1],b[j+1],b[j],Color(hues[j]))
	ocean.face(a[9],a[10],b[10],b[9],Color.WHITE,Rect2(0,-fposmod(s,512)-4,300,4))

func beach_life(s: float,r: float,f: Transform3D):
	var phase := int(s/20)
	# Keep an open sightline through the trees on the approach to each sign.
	var shoulder:=route.half(s)+route.verge(s)
	if phase%7!=0:
		tree(Vector3(minf(-10.8,-shoulder-2.5),-0.14,6),phase%3)
	# Follow the varying hillside elevation, using the pooled foliage mesh.
	for j in range(0,20,5):
		var terrain_row:=shore_profile(s+j)
		for i in range(1,5):
			var center:=terrain_row[i].lerp(terrain_row[i-1],0.32+0.29*sin(j*2.5+i*1.32+s))
			var scale:=0.86+0.32*i+0.2*sin(s+i+j*0.3)
			var yaw:=s*0.19+i*1.5+j
			instances.add("grove",Transform3D(Basis(Vector3.UP,yaw).scaled_local(Vector3.ONE*scale),center+Vector3.UP*scale*2.1),Color("91af84"))
			if i<4:
				instances.add("grove",Transform3D(Basis(Vector3.UP,yaw+0.73).scaled_local(Vector3.ONE*1.6),terrain_row[i]+Vector3.UP*2.6),Color("bdc693"))
	if phase%3==0: tree(Vector3(r+4,-0.4,-7),1)
	if phase%6==1 and phase%7!=0:
		tong(Vector3(-shoulder-3.8,0.06,0))
	if phase%7==0:
		direction_sign(s,12 if s<390000 else route.destination(s))
	# Low timber edge posts leave the horizon visible from the driver's seat.
	for j in 4:
		var pin := Vector3(r+1.25,0.34,j*5-8)
		blocks.box(pin,Vector3(0.18,0.84,0.19),LINE)
		detail.box(pin+Vector3.UP*0.21,Vector3(0.19,0.16,0.2),INK)
	if phase%5 in [0,1,2]:
		for j in 3:
			var p := Vector3(r+8+j%2,-0.76,j*5-5)
			var tint := Color(["e65827","f68924","ea5231"][(phase+j)%3])
			var top := p+Vector3.UP*2.73
			blocks.beam(p,top,0.079,Color("83522f"))
			for k in 10:
				var a := top+Vector3(cos(k*TAU/10)*1.84,-0.58,sin(k*TAU/10)*1.84)
				var b := top+Vector3(cos((k+1)*TAU/10)*1.84,-0.58,sin((k+1)*TAU/10)*1.84)
				blocks.face(top,a,b,top,tint if k%2 else LINE)
			detail.box(p+Vector3(0.4,0.39,0.52),Vector3(1.87,0.12,0.77),tint)
			detail.beam(p+Vector3(-0.48,0.43,0.52),p+Vector3(-0.96,1,0.52),0.11,tint,0.77)
			shade.patch(p+Vector3.UP*0.12,Vector2(5,4),0.74)
	if s>401000 and phase%3!=0:
		for j in 7:
			var stone := Vector3(19+3.4*sin(phase+j*0.9),-1.53,j*1.94-6)
			var size := 0.46+0.38*absf(cos(j*phase))
			detail.oval(stone,Vector3(size*1.8,size,size*1.4),Color("766651").lightened(j*0.023),6)
	if phase%5==3:
		var hull := Vector3(49+phase%4*13,-1.68-f.origin.y,0)
		for tip in [-1,1]:
			var bow := hull+Vector3(0,1.08,tip*5.9)
			var keel := hull+Vector3(0,0,tip*3.61)
			for side in [-1,1]:
				var rim := hull+Vector3(side*1.12,0.75,tip*2.48)
				blocks.face(rim,bow,keel,rim-Vector3.UP,Color("683f30"))
				detail.beam(rim,bow,0.163,LINE)
		blocks.rounded(hull,Vector3(2.24,1.31,6.7),0.6,Color("88432b"))
		blocks.box(hull+Vector3.UP*0.59,Vector3(2.3,0.24,6.66),CYAN_SEA)
		var mast := hull+Vector3.UP*7
		blocks.beam(hull,mast,0.13,INK)
		blocks.face(mast,hull+Vector3(0,1,0),hull+Vector3(0,1,3.85),mast,LINE)
		detail.box(mast+Vector3(0,-0.19,0.61),Vector3(0.08,0.56,1.19),Color("e64e2a"))

const CYAN_SEA := Color("189b9b")

func karnaphuli(s: float,f: Transform3D,w: float,r: float):
	var depth := f.origin.y
	if int(s)%160==0:
		for side in [-1,1]:
			var foot := Vector3(-w-1.27 if side<0 else r+1.27,0,0)
			var tip := foot+Vector3.UP*23
			blocks.beam(foot-Vector3.UP*depth,tip,1.24,CONCRETE)
			blocks.box(tip,Vector3(1.32,0.76,1.34),GOLD)
			for j in 6:
				for k in [-1,1]:
					var dest := f.affine_inverse()*(route.pose(s+k*(22+9*j))*foot)
					blocks.beam(tip-Vector3.UP*(5-j),dest,0.113,LINE)
		var p := Vector3(63,-depth,0)
		blocks.rounded(p,Vector3(11,4.5,49),1.5,Color("713f35"))
		blocks.box(p+Vector3(0,4,17),Vector3(8,6,9),LINE)
		for j in 5:
			blocks.box(p+Vector3(0,3.45,j*6-18),Vector3(8,3.5,5.82),Color(["be5945","2c717a","a27548"][j%3]))
	if int(s)%40==0:
		blocks.box(Vector3(w,-depth*0.5,0),Vector3(3,depth,2.7),CONCRETE)

func plaza(w: float,s:float):
	var green := Color("087566")
	var red := Color("b63424")
	var sand := Color("efdca8")
	var front := -w-11.0
	Region.hotel(self,front)
	# The pump island is outside the driveable strip, under the cantilever.
	blocks.box(Vector3(-w-11,-0.1,0),Vector3(22,0.2,61),Color("918d81"))
	for j in range(-6,7):
		blocks.box(Vector3(-w-0.4,0.039,j*4),Vector3(0.12,0.02,2.1),GOLD)
	for j in 2:
		var z := -6.0-j*9
		var pump := Vector3(-w-7,0,z)
		blocks.box(pump+Vector3.UP*0.17,Vector3(1.65,0.34,5),LINE)
		blocks.box(pump+Vector3.UP*1.21,Vector3(0.94,2,1.26),green)
		detail.box(pump+Vector3.UP*1.67,Vector3(1,0.79,1.31),LINE)
		detail.box(pump+Vector3(0.52,1.76,0),Vector3(0.06,0.36,0.85),INK)
		for k in [-1,1]:
			var nozzle := pump+Vector3(0.35,1.5,k*0.73)
			detail.beam(nozzle,nozzle+Vector3(0.1,-0.98,k*0.35),0.069,INK)
			detail.beam(nozzle+Vector3(0.1,-0.98,k*0.35),pump+Vector3(0,1.94,k*0.64),0.057,INK)
			detail.box(nozzle,Vector3(0.16,0.31,0.11),GOLD)
		blocks.box(pump+Vector3(-1,2.8,0),Vector3(0.53,5.6,0.55),CONCRETE)
		bulbs.box(pump+Vector3(2.6,5.31,0),Vector3(1.8,0.09,0.68),LINE)
		pools.patch(pump+Vector3(2.8,0.056,0),Vector2(10,12),0.28)
	blocks.box(Vector3(-w-6.4,5.8,-10.5),Vector3(11.2,0.83,20),green)
	blocks.box(Vector3(-w-6.4,5.45,-10.5),Vector3(11.24,0.17,20.13),GOLD)
	boards.board(Vector3(-w-6.3,5.99,-0.36),7.8,1.86,14)
	boards.board(Vector3(-w-0.76,5.96,-10.5),7.1,1.65,14,PI/2)
	blocks.box(Vector3(front-4,2.62,12),Vector3(8,5.55,20),sand)
	blocks.box(Vector3(front-3.3,5.51,12),Vector3(10.6,0.31,21),red)
	blocks.box(Vector3(front+0.8,0.23,12),Vector3(3.3,0.46,20.6),CONCRETE)
	for j in 6:
		var pane := Vector3(front+0.07,1.97,4+j*3.2)
		blocks.box(pane,Vector3(0.16,3.08,2.89),Color("254856"))
		detail.box(pane+Vector3(0.11,0,0),Vector3(0.09,3.08,0.082),LINE)
		bulbs.box(pane+Vector3(0.11,1.12,0),Vector3(0.06,0.2,2.74),sand)
		detail.box(pane+Vector3(1.94,0,-1.53),Vector3(0.18,3.77,0.19),red)
	blocks.box(Vector3(front+1,3.88,12),Vector3(3,0.35,20.7),red)
	boards.board(Vector3(front+2.56,4.61,12),9,2.08,13,PI/2)
	boards.board(Vector3(front-3.94,4.26,22.09),7.8,1.88,13)
	for j in 3:
		var p := Vector3(front+3.8,0.78,6+j*5)
		detail.box(p,Vector3(1.53,0.16,1.24),Color("ae6034"))
		detail.box(p-Vector3.UP*0.39,Vector3(0.19,0.78,0.19),INK)
		for k in [-1,1]:
			detail.box(p+Vector3(0,-0.52,k),Vector3(1.41,0.49,0.38),red)
	var distance:=s-26.0
	var post:=route.pose(distance,route.outside_road(distance,-1,3.0,3.35,1.36))
	var base:=blocks.frame
	blocks.frame=post
	boards.frame=post
	for j in [0,1]:
		var pole:=Vector3.ZERO
		if j==0: blocks.box(pole+Vector3.UP*3.62,Vector3(0.31,7.35,0.31),INK)
		boards.board(pole+Vector3(0,6.96-1.68*j,0.21),6.6,1.61,13+j)
	blocks.frame=base
	boards.frame=base
	for j in [0,1]:
		tree(Vector3(front-1,0,26-j*50),1)

func village_pond(x: float,side: int):
	var p := Vector3(x+side*17.8,-0.075,0)
	var dx := Vector3.RIGHT*13.3
	var dz := Vector3.BACK*9.1
	blocks.face(p-dx+dz,p+dx+dz,p+dx-dz,p-dx-dz,Color("507f80"))
	for j in [-1,1]:
		blocks.box(p+dz*j,Vector3(27.4,0.45,1.2),Color("869650"))
		blocks.box(p+dx*j,Vector3(1.0,0.45,18.2),Color("839451"))
		tree(p+dx*j+dz*0.67,1)
	for k in 24:
		var ripple := p+Vector3(sin(k*8.2)*11,0.018,cos(k*2.14)*8)
		detail.box(ripple,Vector3(0.8+k%4,0.016,0.058),Color("83aba0"))
	for i in 6:
		var q := p+Vector3(-side*(12.8-i*0.61),0.18,1.4)
		detail.box(q,Vector3(0.56,0.086,1.48),Color("936e4e"))
		if i%2==1:
			for j in [-1,1]: detail.box(q+Vector3(0,0.24,j*0.66),Vector3(0.107,0.89,0.104),Color("705332"))

# The shoulders are drivable. Keep trunks beyond the shoulder and project
# only shadows over the lanes, even on the lowest shadow setting.
func avenue(s:float,side:int,edge:float):
	var phase:=sin(s*0.0093)+0.56*cos(s*0.024)
	var bank:=edge+side*5.8
	for n in 6:
		var jitter:=sin(n*44.1+s*0.37)
		var root:=Vector3(bank+side*(0.52+jitter*0.43),0.18,-8+n*3.15)
		leaf_card(root,3.65,1.12+jitter*0.45,Color("d9d582") if n%2 else Color("98aa74"))
	if phase< -0.48:return
	var seed:=s*0.497+side
	var h:=11.8+sin(seed)*2.4
	var base:=Vector3(bank+side*(1.21+0.79*cos(seed)),-0.38,7*side)
	rain_tree(base,h+2.2,14.8+sin(seed*0.7)*2.2,seed)
	var center:=base+Vector3(-side*8.6,0.445,-2.4+cos(seed)*3)
	leaf_shadow.frame=blocks.frame
	leaf_shadow.patch(center,Vector2(15.6,13.2+sin(seed)*2.1),0.64)
	leaf_shadow.patch(center+Vector3(-side*3.3,0.004,5.5),Vector2(10.5,9.1),0.46)
	if phase>0.43:
		rain_tree(base+Vector3(side*3.4,-0.25,-9),h*1.49,18.6,seed+2.1)
		leaf_card(base+Vector3(side*5.4,3.4,-7.9),10.8,9.7,Color("879568"))

func coastal_portal(f:Transform3D,w:float,r:float):
	for b in [blocks,bulbs,pools,wayfinding]: b.frame=f
	for side in [-1,1]:
		var x:float= -w-8.4 if side<0 else r+8.4
		for k in [-1,1]:
			blocks.box(Vector3(x+k*1.99,6,0),Vector3(1.25,12.4,2.05),Color("c58950"))
			bulbs.box(Vector3(x+k*1.96,5.9,1.04),Vector3(0.091,11.78,0.1),Color("ffa63e"))
		blocks.box(Vector3(x,8,0),Vector3(5.44,8.24,1.98),Color("c37e44"))
		for i in 5:
			blocks.box(Vector3(x,4+i*2,0),Vector3(5.62,0.125,2.19),INK)
		for k in [-1,1]:
			var angle:=PI if k<0 else 0.0
			preload("res://scripts/station.gd").sign_face(wayfinding,Vector3(x,11,k*1.13),5.22,46,angle)
			bulbs.box(Vector3(x,6.96,k*1.06),Vector3(5.15,5.9,0.026),Color("994919"))
			var pt:=Vector3(x,6.97,k*1.13)
			var dx:=Vector3.RIGHT*2.61
			var up:=Vector3.UP*2.91
			pools.face(pt-dx-up,pt+dx-up,pt+dx+up,pt-dx+up,Color(1,0.49,0.08,0.86))
			for n in 3:
				blocks.box(pt+Vector3(0,-2.72+n*1.84,k*0.05),Vector3(5.31,0.07,0.08),INK)
			var pad:=Vector3(x,0.11,k*3.1)
			var dz:=Vector3.BACK*4
			pools.face(pad-dx-dz,pad+dx-dz,pad+dx+dz,pad-dx+dz,Color(1,0.47,0.13,0.52))
			bulbs.box(pt+Vector3.UP*1.88,Vector3(4.9,0.11,0.08),Color("ffbc51"))
	wayfinding.frame=Transform3D.IDENTITY

func workshop(s:float):
	var frame:=route.pose(s,-route.half(s)-3.32)
	for m in [blocks,detail,bulbs,shade]: m.frame=frame
	var steel:=Color("294659")
	var red:=Color("b83222")
	var chalk:=Color("ebe1c6")
	var tyre:=Color("17191c")
	blocks.box(Vector3(-2.45,-0.264,0),Vector3(11.63,0.59,17),Color("777779"))
	blocks.box(Vector3(-8,2.62,0),Vector3(0.21,5.24,16),CONCRETE)
	blocks.box(Vector3(-2.44,5.47,0),Vector3(11.53,0.29,16.2),steel)
	blocks.box(Vector3(-2.44,5.42,8.19),Vector3(11.55,1.23,0.27),red)
	blocks.box(Vector3(-2.44,4.87,8.35),Vector3(11.55,0.088,0.044),GOLD)
	for z in [-7,0,7]:
		for x in [-7.56,-3.28,2.95]:
			var base:=Vector3(x,0,z)
			blocks.box(base+Vector3.UP*2.7,Vector3(0.28,5.4,0.27),steel)
			for n in 6:
				blocks.box(base+Vector3.UP*(0.14+n*0.25),Vector3(0.31,0.25,0.31),GOLD if n%2==0 else INK)
			blocks.beam(base+Vector3.UP*4,base+Vector3.UP*5.35+Vector3.RIGHT*(-1.06 if x>0 else 1.06),0.13,steel)
		bulbs.box(Vector3(0,5.17,z),Vector3(3.75,0.11,0.24),LINE)
		blocks.box(Vector3(-7.85,2.83,z),Vector3(0.07,2.14,1.92),INK)
	for side in [-1,1]:
		blocks.box(Vector3(side*1.86,0.044,0),Vector3(0.105,0.022,14),GOLD)
		blocks.box(Vector3(side*1.18,0.055,0),Vector3(0.67,0.065,12),steel)
	blocks.box(Vector3(0,0.043,0),Vector3(1.32,0.018,11.8),tyre)
	for j in 4:
		blocks.box(Vector3(-6.34,0.62,3.5),Vector3(1.64,1.24,1.55),red)
		blocks.box(Vector3(-5.51,0.32+0.223*j,3.5),Vector3(0.058,0.052,1.26),LINE)
		blocks.taper(Vector3(-4.38,0.31*j,5.6),Vector3(-4.38,0.31*j+0.294,5.6),Vector2(0.59,0.59),Vector2(0.59,0.59),tyre)
		blocks.box(Vector3(-7.18,1.38+j*0.44,-3.44),Vector3(1.36,0.07,4.4),steel)
		for k in 7:
			blocks.box(Vector3(-6.89,1.57+j*0.44,-5.22+k*0.56),Vector3(0.32,0.33,0.23),[red,GOLD,GREEN][(j+k)%3])
	# Painted fascia lettering batched with the workshop structure.
	var glyphs:={"G":[15,16,23,17,15],"A":[14,17,31,17,17],"R":[30,17,30,18,17],"E":[31,16,30,16,31]}
	for i in 6:
		var rows:Array=glyphs["GARAGE"[i]]
		for j in 5:
			for k in 5:
				if rows[j] & (16>>k):
					blocks.box(Vector3(-5.47+i*1.06+k*0.156,5.793-j*0.164,8.34),Vector3(0.161,0.168,0.039),chalk)
