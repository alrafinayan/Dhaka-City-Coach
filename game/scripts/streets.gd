extends RefCounted
const Batch=preload("res://scripts/mesh.gd")
const Astra=preload("res://scripts/astra.gd")
const TYPES:=["tower","grove","lamp","kerb","banner","parked","store","shaft","apartments","heritage","parking","cones","shutter"]
const MATERIAL:=["verandas","trees","fixture","concrete","dhaka","paint","store","shaft","verandas","verandas","paint","solid","shutter"]
const DIST:=[345,276,285,285,208,195,224,164,220,220,112,92,135]
static var prototypes:={}
var groups:={}
var rng:=RandomNumberGenerator.new()

# Per-chunk spatial index of the road surface, including opposite lanes,
# shoulders, lay-bys and branch roads. Conservative at sharp bends.
var exclusion:Dictionary={}

func reserve_disk(point:Vector3,radius:float):
	var centre:=Vector2(point.x,point.z)
	var size:=Vector2.ONE*(radius+14)
	var lo:=Vector2i(((centre-size)/32).floor())
	var hi:=Vector2i(((centre+size)/32).floor())
	for x in range(lo.x,hi.x+1):
		for y in range(lo.y,hi.y+1):
			var key:=Vector2i(x,y)
			if not exclusion.has(key): exclusion[key]=PackedVector3Array()
			exclusion[key].append(Vector3(point.x,radius,point.z))

func reserve_road(r,start:float,stop:float):
	exclusion.clear()
	for s in range(maxi(-160,int(start)-240),mini(int(r.length)+6,int(stop)+240),6):
		var w:float=r.half(s)
		var left:float=w+maxf(r.verge(s),r.bay_width(s))
		var right:float=3*w+r.median(s)+r.verge(s) if r.west else w+8.2
		var radius:float=(left+right)*.5
		reserve_disk(r.pose(s,(right-left)*.5).origin,sqrt(radius*radius+9)+.65)
	if r.west: return
	for key in range(floori(start/200)-1,floori(stop/200)+2):
		for f in r.chunks.get(key,[]):
			if f.kind=="junction":
				var p:Vector3=r.center(f.s)
				for ll in f.branches:
					var v:Vector3=r.local(ll)-p
					for j in range(0,mini(66,ceili(v.length())),5): reserve_disk(p+v.normalized()*j,4.9)
			elif f.kind in ["flyover","metro"]:
				var a:Vector3=r.local(f.geo.coordinates[0])
				var b:Vector3=r.local(f.geo.coordinates[1])
				for j in range(0,ceili(a.distance_to(b)),6): reserve_disk(a+a.direction_to(b)*j,6.0)

func clear_of_road(p:Vector3,radius:float)->bool:
	var key:=Vector2i(floori(p.x/32),floori(p.z/32))
	if not exclusion.has(key): return true
	for disk in exclusion[key]:
		var gap:float=disk.y+radius
		if (disk.x-p.x)*(disk.x-p.x)+(disk.z-p.z)*(disk.z-p.z)<gap*gap: return false
	return true

func add(tag:String,t:Transform3D,col:=Color.WHITE):
	if tag in ["apartments","heritage","tower"] and not clear_of_road(t.origin,13): return
	if tag=="grove" and not clear_of_road(t.origin,4.85*maxf(t.basis.x.length(),t.basis.z.length())): return
	if not groups.has(tag): groups[tag]=[]
	groups[tag].append([t,col])

func divider(a:Vector3,b:Vector3,w:float,tint:Color):
	var diff:=b-a
	var frame:=Basis.looking_at(diff.normalized(),Vector3.UP).scaled_local(Vector3(w,1,diff.length()+0.015))
	add("kerb",Transform3D(frame,(a+b)*0.5),tint)

func light(base:Transform3D,w:float):
	var centre:=base.translated_local(Vector3(w+0.55,0,0))
	add("lamp",centre)
	for side in [-1,1]:
		add("shaft",centre.translated_local(Vector3(side*3.2,8.43,0)))

# Decorations have their own seeded stream, independent of the road and NPCs.
func populate(c,s:float):
	var r=c.route
	if s<0 or s>=r.length: return
	var t:Transform3D=r.pose(s)
	var w:float=r.half(s)
	var city:bool=not r.west
	var urban:bool=true if city else r.limits[r.index(s)]<14
	if r.west and (r.river(s) or r.lines.near_gate(s,58) or r.bay_width(s)>0 or (r.coast and s>383150)): return
	if r.west and urban and r.has_divider(s) and int(s)%40==0: light(t,w+r.inner(s))
	rng.seed=roundi(s)+217722
	var ground:float=-t.origin.y
	for side in [-1,1]:
		var edge:float=-w if side<0 else (w+8.2 if city else w*3+r.median(s))
		var near_tracks:bool=(city and side>0 and s<8700) or (r.west and not r.lines.parallel(s).is_empty())
		# Distant blocks only on gradual bends to avoid landing across a road.
		var straight:bool=t.basis.z.dot(r.pose(s+60).basis.z)>0.935 and t.basis.z.dot(r.pose(s-60).basis.z)>0.935
		if straight and urban:
			for j in 3:
				var at:=Vector3(edge+side*(48+29*j+rng.randf_range(-4,4)),ground-0.54,rng.randf_range(-2,2))
				var scale:=Vector3(rng.randf_range(0.87,1.21),rng.randf_range(0.59,1.34),rng.randf_range(0.76,1.0))
				if not city: scale.y*=0.54
				add("tower",t*Transform3D(Basis(Vector3.UP,rng.randf_range(-0.15,0.15)).scaled_local(scale),at),
					Color(["efd9c2","bcccca","d8c6ab","aec4d0","f0e9d9","f0d4c2"][rng.randi()%6]))
		if straight:
			for j in (13 if city else 7):
				var at:=Vector3(edge+side*rng.randf_range(29 if near_tracks else 18,45 if urban else 69),ground+rng.randf_range(3.7,6.6),rng.randf_range(-10,10))
				var scale:=rng.randf_range(0.62,1.49)
				add("grove",t*Transform3D(Basis(Vector3.UP,rng.randf_range(0,PI)).scaled_local(Vector3.ONE*scale),at),Color(["638957","81a869","608a62","aac789"][j%4]))
		if near_tracks or not urban or t.origin.y>0.18 or c.at_station(s) or c.at_station(s+9): continue
		for junction in c.junctions:
			if absf(junction-s)<14: return
		var near:float=edge+side*(5.72 if city else 8.5)
		if city and straight and int(s)%80==0:
			for dz in [-4.6,-2.7,-0.8]:
				add("cones",t.translated_local(Vector3(edge+side*3.94,0.08,dz)))
		if int(s)%60==0 and straight and clear_of_road(t*Vector3(near,0,6.6),2.6):
			# Keep later building footprints away from the parked car.
			reserve_disk(t*Vector3(near,0,6.6),2.55)
			var p:=Vector3(near,0.036,6.6)
			add("parked",t*Transform3D(Basis(Vector3.UP,0.025 if side<0 else PI-0.043),p),Color(["e9e5d8","8aadb3","b55c48","639081"][rng.randi()%4]))
			c.shade.frame=t
			c.shade.patch(p+Vector3.UP*0.036,Vector2(3.2,5.5),0.95)
		if int(s)%40==0 and t.origin.y<.25:
			var a:=t*Transform3D(Basis(Vector3.UP,-side*PI*0.5),Vector3(edge+side*7.95,4.92,1))
			if clear_of_road(a.origin,2.2): add("banner",a)
			c.blocks.frame=t
			c.blocks.box(Vector3(edge+side*8.05,5.27,1),Vector3(0.16,1.53,3.93),Color("2c403e"))
			c.blocks.box(Vector3(edge+side*8.1,2.32,1),Vector3(0.105,4.73,0.105),Color("324649"))
			c.blocks.box(Vector3(edge+side*16.62,2.11,0),Vector3(5.98,4.42,17.3),Color("bda885"))
			if int(s)%80==0:
				add("shutter",t*Transform3D(Basis(Vector3.UP,-side*PI*0.5),Vector3(edge+side*13.45,1.44,5.4)))
			for z in [-4,2]:
				var fog:=t.translated_local(Vector3(edge+side*12.55,3.65,z))
				fog.basis=fog.basis.scaled_local(Vector3(0.42,0.43,0.81))
				add("shaft",fog)
			add("store",t*Transform3D(Basis(Vector3.UP,-side*PI*0.5),Vector3(edge+side*13.6,1.89,0)))

static func prototype(tag:String) -> ArrayMesh:
	if prototypes.has(tag): return prototypes[tag]
	var m:=Batch.new()
	var light:=Color.WHITE
	var dark:=Color("1a2936")
	match tag:
		"apartments","heritage": Astra.block(m,tag=="heritage")
		"cones":
			m.box(Vector3(0,0.04,0),Vector3(0.46,0.08,0.46),dark)
			for i in 8:
				var a:=Vector3.RIGHT.rotated(Vector3.UP,TAU*i/8)
				var b:=Vector3.RIGHT.rotated(Vector3.UP,TAU*(i+1)/8)
				for k in 3:
					var y:float=[0.08,0.36,0.5][k]
					var h:float=[0.36,0.5,0.74][k]
					m.face(a*(0.21-y*0.215)+Vector3.UP*y,b*(0.21-y*0.215)+Vector3.UP*y,b*(0.21-h*0.215)+Vector3.UP*h,a*(0.21-h*0.215)+Vector3.UP*h,light if k==1 else Color("ed521e"))
		"shutter":
			m.box(Vector3.ZERO,Vector3(3.6,2.82,0.11),Color("788988"))
			for side in [-1,1]:
				m.box(Vector3(side*1.8,0,0),Vector3(0.13,2.84,0.22),dark)
		"parking": Astra.parking(m)
		"tower":
			m.box(Vector3(0,12,0),Vector3(16,24,17),light)
			m.box(Vector3(0,24.21,0),Vector3(16.64,0.48,17.6),Color("9e9e92"))
			m.box(Vector3(2.6,25.63,1.2),Vector3(5.7,2.6,3.7),Color("aaa69a"))
			for y in [3,9,15,21]:
				m.box(Vector3(0,y,0),Vector3(16.48,0.12,17.52),Color("bfb8ae"))
		"grove":
			for i in 2:
				var right:=Vector3.RIGHT.rotated(Vector3.UP,i*PI*0.5)*4.85
				var top:=Vector3.UP*4.25
				m.face(-right-top,right-top,right+top,-right+top,light)
		"lamp":
			m.box(Vector3(0,4,0),Vector3(0.17,8,0.17),dark)
			m.box(Vector3(0,0.8,0),Vector3(0.32,1.6,0.32),Color("46585d"))
			for side in [-1,1]:
				var end:=Vector3(3.2*side,8.55,0)
				m.beam(Vector3(0,7.5,0),end,0.12,dark)
				m.box(end,Vector3(1.08,0.19,0.46),dark)
				m.box(end-Vector3.UP*0.11,Vector3(0.91,0.1,0.4),Color("fff4dd"))
		"kerb":
			m.box(Vector3.ZERO,Vector3(1,0.48,1),light)
			m.box(Vector3(0,0.21,0),Vector3(0.83,0.094,0.995),Color("cbccc9"))
		"banner":
			for j in 2:
				m.trim(Vector3(0,j*0.75,0),3.85,0.7,Rect2(0.76,0.012+j*0.25,0.23,0.214))
		"store": m.trim(Vector3.ZERO,17.1,3.8,Rect2(0,0,1,1))
		"parked":
			m.rounded(Vector3(0,0.62,0),Vector3(1.84,0.77,4.45),0.19,light)
			m.rounded(Vector3(0,1.21,0.1),Vector3(1.72,0.6,2.97),0.09,dark,0.19)
			m.box(Vector3(0,1.52,0.1),Vector3(1.42,0.08,2.51),light)
			for side in [-1,1]:
				m.box(Vector3(side*0.63,0.79,2.23),Vector3(0.45,0.19,0.08),Color("e73a26"))
				m.box(Vector3(side*0.63,0.79,-2.23),Vector3(0.45,0.19,0.08),light)
				for z in [-1.34,1.34]:
					m.oval(Vector3(side*0.868,0.34,z),Vector3(0.12,0.352,0.35),dark,6)
		"shaft":
			for k in 9:
				var a:=Vector3.RIGHT.rotated(Vector3.UP,k*TAU/9)
				var b:=Vector3.RIGHT.rotated(Vector3.UP,(k+1)*TAU/9)
				var bottom:=Vector3.DOWN*8.37
				m.face(a*3.6+bottom,b*3.6+bottom,b*0.36,a*0.36,light)
				m.face(bottom,b*3.6+bottom,a*3.6+bottom,bottom,light)
				m.face(Vector3.ZERO,a*0.36,b*0.36,Vector3.ZERO,light)
	var mesh:=m.bake()
	prototypes[tag]=mesh
	return mesh

func upload(shell:Node3D,i:int,tier:int,night:bool):
	var tag:String=TYPES[i]
	if not groups.has(tag): return
	var node:=shell.get_node_or_null(NodePath(tag)) as MultiMeshInstance3D
	if not node:
		node=MultiMeshInstance3D.new()
		node.name=tag
		shell.add_child(node)
	var data:=MultiMesh.new()
	data.transform_format=MultiMesh.TRANSFORM_3D
	data.use_colors=true
	data.mesh=prototype(tag)
	data.instance_count=groups[tag].size()
	for k in data.instance_count:
		var index:=k
		if tag in ["tower","grove"]:
			index=(2*k)%data.instance_count if data.instance_count%2 else (2*k)%data.instance_count+int(k>=data.instance_count/2)
		var row=groups[tag][index]
		data.set_instance_transform(k,row[0])
		data.set_instance_color(k,row[1])
	node.multimesh=data
	node.material_override=Batch.material(MATERIAL[i])
	node.layers=16 if tag in ["shaft","grove"] else 1
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if tag in ["parked","lamp","kerb"] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	quality(node,tier,night)

static func quality(node:MultiMeshInstance3D,tier:int,night:bool):
	if not node.multimesh: return
	var i:=TYPES.find(str(node.name))
	node.visibility_range_end=DIST[i]*[0.76,1.0,1.14][tier]
	node.visible=node.name!="shaft" or (tier>0 and Batch.Finishes.economy<2 and (night or Batch.Finishes.mode==0))
	if node.name=="shaft":
		node.visibility_range_end=68 if Batch.Finishes.economy==1 else (104 if tier==1 else 148)
	if node.name in ["tower","grove"]:
		# Distribute density reductions along the whole chunk.
		node.multimesh.visible_instance_count=ceili(node.multimesh.instance_count*[0.43,0.83,1.0][tier])
