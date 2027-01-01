extends RefCounted
const UP:=Vector3.UP
const INK:=Color("243038")
const CONCRETE:=Color("c8c3b8")
const CLOTH:=["d7e4e4","225f65","984050","a56c38","5b587c","299f89"]

static func placard(c,p: Vector3,size: Vector2,id: int,angle:=0.0):
	var x:=0.75 if id<3 else (id-3)*0.25
	var y:=id*0.25 if id<3 else 0.75
	c.fronts.trim(p,size.x,size.y,Rect2(x+0.003,y+0.006,0.244,0.238),angle)

# Build onto the shop footprint, leaving room for the stall and footway.
static func floors(c,p: Vector3,side: int,width: float,seed_id: int):
	var out:=Vector3.LEFT*side
	var glass:=posmod(seed_id,3)==1
	var rows:=3 if glass else (1+posmod(seed_id,2))
	var front:=p+out*1.66+UP*3.76
	var angle:=PI*0.5*(-side)
	var mid:=front-out*4.6
	var height:=rows*8.7
	var tint:=Color("e5f0ff") if glass else Color(["fff5e2","e1ebda","e2e0d5","e7c9a8"][posmod(seed_id,4)])
	var area:=Rect2(0.378,0.006,0.369,0.738) if glass else Rect2(posmod(seed_id,2)*0.5+0.004,0.505,0.492,0.362)
	var surface=c.fronts if glass else c.flats
	surface.frame=c.fronts.frame
	var wing:=Vector3.BACK*width*0.5
	for i in rows:
		var rise:=UP*(i*8.7+4.35)
		surface.trim(front+rise,width,8.7,area,angle)
		for k in [-1,1]:
			var edge: Vector3=mid+rise+wing*k
			var along:=Vector3.RIGHT*4.6
			surface.face(edge-along-UP*4.35,edge+along-UP*4.35,edge+along+UP*4.35,edge-along+UP*4.35,tint.darkened(0.18 if k>0 else 0.26),area)
		c.blocks.box(mid+UP*(i*8.7+8.66),Vector3(9.9,0.23,width+0.42),CONCRETE)
		if not glass:
			for j in 2:
				var edge:=front+UP*(i*8.7+2.9*j+2.9)
				c.detail.box(edge,Vector3(1.06,0.18,width+0.22),CONCRETE)
				c.detail.box(edge+out*0.46+UP*0.79,Vector3(0.084,0.09,width),INK)
	c.blocks.box(mid-out*4.57+UP*height*0.5,Vector3(0.15,height,width),CONCRETE)
	var top:=mid+UP*height
	c.blocks.box(top+UP*1.05,Vector3(3.1,2.1,3.4),Color("ab9987"))
	c.blocks.box(top+UP*1.23+out*2.63,Vector3(1.46,2.46,1.51),INK)
	if glass:
		c.detail.beam(top-UP*0.2,top+UP*5.8,0.14,INK)
		for k in 3: c.detail.box(top+UP*4.7+Vector3.RIGHT*(k-1)*0.66,Vector3(0.27,1.45,0.33),CONCRETE)
	for k in [-1,1]:
		c.blocks.box(front+UP*height*0.5+wing*k,Vector3(0.52,height,0.39),tint)
	var sign:=0 if glass and seed_id%2 else posmod(seed_id,5)+1
	placard(c,front+out*0.49+UP*1.22+wing*0.92,Vector2(2.68,1.39),sign,angle*0.3)
	c.shade.patch(front+out*4+UP*0.064,Vector2(14,width*1.45),0.61)

# Low-poly shoppers share a single draw surface with each stall. For
# moving pedestrians the traffic controller owns the articulated bodies.
static func customer(m,p: Vector3,id: int,turn: float):
	var base: Transform3D=m.frame
	m.frame=base*Transform3D(Basis(Vector3.UP,turn),p)
	var skin:=Color(["a36240","bc7952","814f37"][posmod(id,3)])
	var cloth:=Color(CLOTH[posmod(id,6)])
	var skirt:=id%2==0
	var legs:=Color("313d48") if not skirt else cloth.darkened(0.29)
	for k in [-1,1]:
		m.beam(Vector3(k*0.093,0.86,0),Vector3(k*0.118,0.075,k*0.07),0.14,legs)
		m.box(Vector3(k*0.118,0.065,k*0.07-0.044),Vector3(0.135,0.104,0.26),INK)
		var elbow:=Vector3(k*0.235,1.04,-0.046)
		m.beam(Vector3(k*0.174,1.34,0),elbow,0.114,cloth)
		m.beam(elbow,Vector3(k*0.15,0.93 if k<0 else 1.12,-0.265),0.087,skin)
	if skirt: m.box(Vector3(0,0.62,0),Vector3(0.39,0.89,0.29),legs)
	m.oval(Vector3(0,1.103,0),Vector3(0.232,0.355,0.161),cloth,6)
	m.oval(Vector3(0,1.546,0),Vector3(0.115,0.161,0.126),skin,6)
	m.oval(Vector3(0,1.638,0.016),Vector3(0.122,0.088,0.126),Color("e6e0d6") if id%3==0 else INK,6)
	if skirt:
		m.beam(Vector3(-0.166,1.363,-0.061),Vector3(0.167,0.91,-0.163),0.101,cloth.lightened(0.38))
		m.oval(Vector3(0,1.48,0.097),Vector3(0.156,0.27,0.11),cloth,6)
	m.frame=base

static func cart(c,p: Vector3,id: int):
	var m=c.detail
	var color:=Color(["ac2931","127367","2e6393"][posmod(id,3)])
	var peak:=p+UP*2.59
	m.box(p+UP*1.28,Vector3(0.067,2.59,0.067),INK)
	for j in 10:
		var a:=Vector3.BACK.rotated(UP,j*TAU/10)*1.38
		var b:=Vector3.BACK.rotated(UP,(j+1)*TAU/10)*1.38
		var rim:=peak-UP*0.42
		var fabric:=color if j%2 else Color("efcd71")
		m.face(rim+a,rim+b,peak,peak,fabric)
		m.face(rim+a-UP*0.13,rim+b-UP*0.13,rim+b,rim+a,fabric.darkened(0.14))
	m.box(p+UP*0.59,Vector3(0.85,0.69,1.76),color)
	m.box(p+UP*0.94,Vector3(1,0.1,1.9),Color("956139"))
	for i in 3:
		var fruit:=p+UP*1.05+Vector3.BACK*(i-1)*0.58
		m.box(fruit,Vector3(0.93,0.13,0.54),Color("61452b"))
		for j in 3:
			m.box(fruit+Vector3(0.27*(j-1),0.14,0),Vector3(0.23,0.18,0.39),Color(["f2b138","7ba345","c84b2b"][i]))
	customer(m,p+Vector3(-0.74,0,0.23),id, -1.54)
	customer(m,p+Vector3(0.77,0,-0.39),id+1,1.42)
	c.shade.patch(p+UP*0.025,Vector2(3.9,3.9),0.85)
