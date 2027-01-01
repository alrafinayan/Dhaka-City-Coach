extends RefCounted

# Each imported OBJ is batched once in model space. Repeated placements use
# the chunk MultiMesh pool. Unique station structures share the concrete batch.
static var library:Dictionary={}

static func model(batch,name:String,offset:Vector3,angle:=0.0):
	if library.is_empty(): library=JSON.parse_string(FileAccess.get_file_as_string("res://data/astra.json"))
	var source:Array=library[name]
	var points:=PackedVector3Array()
	var frame:Transform3D=batch.frame*Transform3D(Basis(Vector3.UP,angle),offset)
	for vertex in source[0]: points.append(frame*Vector3(vertex[0],vertex[1],vertex[2]))
	for key in source[1]:
		var tint:=Color(key)
		var list:Array=source[1][key]
		for j in range(0,list.size(),3):
			var a:=points[int(list[j])]
			var b:=points[int(list[j+1])]
			var c:=points[int(list[j+2])]
			var normal:=(b-a).cross(c-a).normalized()
			var index:int=batch.verts.size()
			for point in [a,b,c]:
				batch.verts.append(point)
				batch.normals.append(normal)
				batch.colors.append(tint)
				batch.uv.append(Vector2((point.x+point.z)/15.0,-point.y/12.5) if name.begins_with("building_") else Vector2(point.x+point.z,point.y)*0.34)
			batch.indices.append_array(PackedInt32Array([index,index+2,index+1]))

static func block(m,old:bool):
	model(m,"building_old_dhaka" if old else "building_low_shop",Vector3.ZERO)
	model(m,"building_apartment" if old else "building_mid",Vector3(16,0,0))
	model(m,"building_high" if old else "building_glass_tower",Vector3(2,0,-23))

static func parking(m):
	model(m,"motorcycle",Vector3(0,0,-0.4),-0.34)
	model(m,"motorcycle",Vector3(1.4,0,0.25),0.25)
	model(m,"microbus",Vector3(4.05,0,0.0),PI)
	m.box(Vector3(4.05,0.41,2.516),Vector3(0.48,0.16,0.05),Color("116150"))

static func populate(c,t:Transform3D,w:float,s:float):
	var id:=int(s/20)
	if t.origin.y>0.25: return
	c.astra.frame=t
	c.street_walls.frame=t
	c.blocks.frame=t
	c.detail.frame=t
	if s<8650:
		for st in c.route.stops:
			if absf(s-st.s)<10:
				model(c.blocks,"metro_station",Vector3(19,0,0))
				c.astra.board(Vector3(19,13.6,37.22),9.4,2.2,9)
				c.blocks.box(Vector3(11.45,12.78,0),Vector3(0.16,2.6,71),Color("234757"))
				for z in range(-36,37,4):
					c.detail.box(Vector3(11.31,12.78,z),Vector3(0.2,2.98,0.22),Color("ced4cb"))
				c.blocks.box(Vector3(11.26,11.2,0),Vector3(0.25,0.42,73),Color("057956"))
				c.wayfinding.frame=t
				preload("res://scripts/station.gd").sign_face(c.wayfinding,Vector3(11.10,12.85,10),11,c.route.stops.find(st),-PI/2)
				c.wayfinding.frame=Transform3D.IDENTITY
				break
	var straight:=t.basis.z.dot(c.route.pose(s+60).basis.z)>0.94
	if not straight: return
	if id%4==0:
		c.instances.add("heritage" if s>8500 else "apartments",t*Transform3D(Basis(Vector3.UP,PI/2),Vector3(-w-26,0,5)))
	if id%8==1:
		model(c.blocks,"mosque" if id%32==1 else "shop_row",Vector3(w+32,0,0),-PI/2)
	if id%8==3:
		# The full 13 m wide panel and its supports sit beyond oncoming traffic.
		var anchor:float=c.route.outside_road(s,1,3.0,6.5,1.8)
		model(c.blocks,"billboard",Vector3(anchor,0,0))
		c.astra.board(Vector3(anchor,11.7,0.32),12.76,3.73,6+(id/8)%3)
	for j in c.junctions:
		if absf(s-j)<16: return
	if c.at_station(s): return
	if id%4==2 and c.instances.clear_of_road(t*Vector3(-w-6,0,-4),2.6):
		c.instances.reserve_disk(t*Vector3(-w-6,0,-4),2.75)
		c.instances.add("parking",t*Transform3D(Basis(Vector3.UP,-PI/2),Vector3(-w-6,0.04,-4)))
	elif id%6==3:
		model(c.detail,"tea_stall",Vector3(-w-5.7,0.04,-6.3),-PI/2)
	if id%2==0:
		# Recessed shutters with painted shop fascias and upper-storey windows.
		var pos:=Vector3(-w-13.47,4,1)
		if not c.instances.clear_of_road(t*pos,9.2): return
		var type:=(id/2)%6
		c.district.frame=t
		var floors:=4+posmod(id/2,4)
		var height:=floors*3.13
		var depth:=7.8
		var shell:=pos+Vector3(-depth/2-0.08,height/2,0)
		var finish:=Color(["c99a7e","c7cacc","a67b61","95b7a7"][type%4])
		c.blocks.box(shell,Vector3(depth,height,17.13),finish)
		c.apartments(pos+Vector3.BACK*8.6,pos-Vector3.BACK*8.6,height,type,Color.WHITE)
		for side in [-1,1]:
			var edge:Vector3=pos+Vector3.BACK*side*8.62
			c.apartments(edge,edge+Vector3.LEFT*depth,height,type,Color("e3dfda"))
		for floor_no in floors:
			var level:=pos+Vector3.UP*floor_no*3.13
			c.blocks.box(level,Vector3(0.58,0.126,17.29),finish)
			for k in [-1,1]:
				var ledge:=level+Vector3(0.18,0.07,k*(6.26 if type%4==1 else 2.14))
				c.detail.box(ledge,Vector3(0.85,0.18,4.16),finish)
				c.detail.box(ledge+Vector3(0.39,0.82,0),Vector3(0.042,0.048,4.14),Color("484845"))
				for z in [-2,0,2]:
					c.detail.box(ledge+Vector3(0.39,0.41,z),Vector3(0.046,0.82,0.042),Color("484845"))
		c.blocks.box(shell+Vector3.UP*height/2,Vector3(depth+0.65,0.35,17.6),finish)
		c.blocks.box(shell-Vector3.UP*(height/2+2),Vector3(depth,4,17.1),Color("564f47"))
		c.detail.taper(pos+Vector3(-3,height,3),pos+Vector3(-3,height+1.9,3),Vector2(1.06,1.06),Vector2(1,1),Color("252728"))
		c.astra.board(pos+Vector3(0.09,0,0),6.35,1.42,type,PI/2)
		c.astra.board(pos+Vector3(0.10,-2.1,0),10.2,2.86,14,PI/2)
		c.detail.box(pos+Vector3(0.25,-0.81,0),Vector3(0.92,0.14,10.66),Color("276a60"))
