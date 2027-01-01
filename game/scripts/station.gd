extends RefCounted

const STEEL=Color("304852")
const CREAM=Color("f1e5c6")
const TEAL=Color("116555")
const RED=Color("b03929")
const GOLD=Color("e1aa3a")

static func frame(road,s: float) -> Transform3D:
	var x:float=road.outside_road(s,-1,12.0,4.85,1.72)
	return road.pose(s,x)*Transform3D(Basis(Vector3.UP,PI/2),Vector3.ZERO)

static func build(c,s: float):
	var b=c.blocks
	var m=c.fixtures
	var a=c.station
	var t := frame(c.route,s)
	for batch in [a,b,m,c.bulbs,c.pavement,c.shade,c.wayfinding]: batch.frame=t
	if c.route.west and not (c.route.coast and s>383200): depot(c,t)
	var trim := TEAL if c.route.west else Color("215476")
	b.box(Vector3(0,-0.12,0.3),Vector3(15,0.62,7.9),Color("8e908a"))
	c.pavement.face(Vector3(-7.5,0.2,4.25),Vector3(7.5,0.2,4.25),Vector3(7.5,0.2,-3.65),Vector3(-7.5,0.2,-3.65),Color.WHITE,Rect2(0,0,5,3))
	for i in 20:
		b.box(Vector3(i*0.75-7.125,0.13,4.27),Vector3(0.75,0.19,0.21),GOLD if i%2 else STEEL)
	b.box(Vector3(0,1.68,-2.62),Vector3(14,3.13,0.21),CREAM)
	b.box(Vector3(0,3.21,-0.32),Vector3(14.6,0.2,5.3),STEEL)
	for i in 5:
		var x := i*3.5-7
		if i==2: x=-1.44
		b.box(Vector3(x,1.68,1.82),Vector3(0.125,3.07,0.125),trim)
		b.box(Vector3(x,0.46,1.82),Vector3(0.22,0.57,0.22),CREAM)
		if i<4: c.bulbs.box(Vector3(x+1.75,3.08,0.96),Vector3(1.22,0.06,0.1),Color("fff1ca"))
	for i in 36:
		m.box(Vector3(-7+i*0.4,3.36,0.0),Vector3(0.04,0.065,4.6),Color("758486"))
	b.box(Vector3(0,3.72,2.28),Vector3(14.6,1.02,0.19),trim)
	sign_face(c.wayfinding,Vector3(0,3.63,2.41),5.1,50)
	a.board(Vector3(-5.2,3.72,2.39),3.35,0.87,3)
	a.board(Vector3(5.2,3.72,2.39),3.32,0.87,6)
	sign_face(c.wayfinding,Vector3(-7.33,3.46,-0.14),4.73,50,-PI/2)
	b.box(Vector3(-7.22,3.45,-0.14),Vector3(0.16,1.32,4.86),STEEL)
	# Recessed cashier window, brass grille, books, printer and till.
	b.box(Vector3(0,0.66,0),Vector3(6.7,1.01,0.36),trim)
	b.box(Vector3(0,1.16,0),Vector3(6.84,0.109,0.85),Color("a16a46"))
	b.box(Vector3(0,2.81,0),Vector3(6.72,0.58,0.25),CREAM)
	a.board(Vector3(-0.28,2.8,0.14),2.84,0.57,2)
	for x in [-3.28,-1.56,1.21,3.28]:
		b.box(Vector3(x,1.87,0),Vector3(0.1,1.36,0.15),STEEL)
	for x in [-2.42,2.25]:
		b.box(Vector3(x,1.85,0),Vector3(1.62,1.3,0.11),Color("29434a"))
	a.board(Vector3(-2.42,2.2,0.08),1.53,0.42,4)
	a.board(Vector3(2.25,2.12,0.08),1.64,0.44,5)
	a.board(Vector3(-2.42,1.81,0.08),1.53,0.337,12 if c.route.west else 13)
	a.board(Vector3(-2.42,1.47,0.08),1.53,0.304,15 if c.route.west else 14)
	for i in 8:
		m.box(Vector3(-0.19+i*0.31,2.21,-2.46),Vector3(0.284,0.42,0.07),CREAM if i%2 else GOLD)
	for i in 3:
		m.box(Vector3(0,1.32+i*0.52,-2.29),Vector3(3.38,0.073,0.44),Color("654333"))
		for j in 7:
			m.box(Vector3(-1.38+j*0.21,1.55+i*0.52,-2.31),Vector3(0.18,0.39,0.28),[RED,STEEL,TEAL][(i+j)%3])
	for i in 16:
		if i in [5,6,7,8,9]: continue
		m.box(Vector3(-1.48+i*0.17,1.86,0.02),Vector3(0.023,1.33,0.029),GOLD)
	for i in 4:
		m.box(Vector3(0.22,1.23+i*0.036,0.18),Vector3(0.32,0.034,0.21),CREAM if i%2 else RED)
	m.box(Vector3(0.81,1.37,-0.23),Vector3(0.43,0.31,0.39),STEEL)
	m.box(Vector3(0.81,1.54,-0.23),Vector3(0.22,0.03,0.17),CREAM)
	person(m,Vector3(-0.29,0.34,-0.49),Color("6bb0be"),1)
	for j in 3:
		person(m,Vector3(1.63+0.23*j,0.2,0.63+0.88*j),[RED,CREAM,TEAL][j],-1)
	for x in [1.04,2.78]:
		for z in [0.66,2.88]:
			m.box(Vector3(x,0.7,z),Vector3(0.065,1.0,0.065),STEEL)
		m.box(Vector3(x,1.16,1.77),Vector3(0.069,0.07,2.32),GOLD)
	for i in 5:
		var x := -6.64+0.65*i
		var col := RED if i%2 else Color("295581")
		m.rounded(Vector3(x,0.64,-0.1),Vector3(0.59,0.12,0.61),0.05,col)
		m.rounded(Vector3(x,0.95,-0.37),Vector3(0.59,0.66,0.09),0.04,col)
		m.box(Vector3(x,0.43,-0.1),Vector3(0.12,0.43,0.14),STEEL)
		if i<2: m.rounded(Vector3(x,0.5,0.72),Vector3(0.48,0.6,0.28),0.06,TEAL if i else RED)
	b.box(Vector3(5.3,0.7,0),Vector3(3.34,1,0.72),Color("8e4530"))
	a.board(Vector3(5.3,0.78,0.38),2.9,0.71,7)
	for j in 9:
		m.box(Vector3(4+j*0.31,1.4,0),Vector3(0.22,0.38,0.2),[GOLD,TEAL,RED][j%3])
		m.box(Vector3(4+j*0.31,1.61,0),Vector3(0.24,0.05,0.23),CREAM)
	b.box(Vector3(5.25,2.82,0),Vector3(3.4,0.57,0.16),RED)
	a.board(Vector3(5.25,2.82,0.1),2.85,0.6,6)
	c.shade.patch(Vector3(0,0.211,0),Vector2(15,7),0.63)

	wayfind(c,s)

# One atlas for both travel directions. Columns have four-pixel bleed margins.
static func sign_face(m,p:Vector3,width:float,id:int,angle:=0.0):
	var uv:=Rect2((id%4)*0.25+0.002,floorf(id/4.0)/19+0.002,0.246,1.0/19-0.004)
	m.trim(p,width,width*0.25,uv,angle)

static func advance_sign(c,s:float,id:int):
	var base:Transform3D=c.route.pose(s,c.route.outside_road(s,-1,3.0,1.95,1.04))
	c.blocks.frame=base
	c.wayfinding.frame=base
	c.blocks.box(Vector3(0,1.56,0),Vector3(0.13,3.36,0.13),STEEL)
	for j in 4:
		c.blocks.box(Vector3(0,0.21+j*0.44,0),Vector3(0.17,0.22,0.17),GOLD)
	c.blocks.box(Vector3(0,3.32,0),Vector3(3.85,1.03,0.17),STEEL)
	sign_face(c.wayfinding,Vector3(0,3.32,0.1),3.78,id)
	c.blocks.frame=Transform3D.IDENTITY
	c.wayfinding.frame=Transform3D.IDENTITY

# Keep bilingual labels tied to the actual stop order in either direction.
static func place_id(r,s:float,ahead:=false)->int:
	var base:int=(31 if r.coast else 17) if r.west else {"north":56,"airport":62,"savar":69}.get(r.city.trim_suffix("-back"),0)
	var index:=0
	for i in r.stops.size():
		if ahead:
			index=i
			if r.stops[i].s>=s: break
		elif absf(r.stops[i].s-s)<absf(r.stops[index].s-s): index=i
	if r.inbound or r.city.ends_with("-back"): index=r.stops.size()-1-index
	return base+index

static func wayfind(c,s:float):
	var r=c.route
	var id:=place_id(r,s)
	var b=c.blocks
	for z in [-1.1,3.91]:
		b.box(Vector3(-7.46,2.69,z),Vector3(0.16,5.13,0.16),STEEL)
		for j in 4:
			b.box(Vector3(-7.46,0.44+j*0.4,z),Vector3(0.182,0.21,0.182),GOLD)
	b.box(Vector3(-7.53,5.12,1.45),Vector3(0.21,1.73,6.65),STEEL)
	sign_face(c.wayfinding,Vector3(-7.66,5.12,1.45),6.53,id,-PI/2)
	c.bulbs.box(Vector3(-7.64,4.21,1.47),Vector3(0.18,0.078,6.61),Color("ffe6ab"))
	b.box(Vector3(-7.51,3.47,3.15),Vector3(0.18,0.86,3.27),STEEL)
	sign_face(c.wayfinding,Vector3(-7.63,3.47,3.15),3.19,51,-PI/2)
	b.box(Vector3(0,5.34,2.27),Vector3(7.9,2.02,0.2),STEEL)
	sign_face(c.wayfinding,Vector3(0,5.34,2.4),7.8,id)
	advance_sign(c,s-50,54)

static func person(m,p: Vector3,col: Color,side: int):
	var skin := Color("ae7151")
	for x in [-0.11,0.11]:
		m.beam(p+Vector3(x,0,0),p+Vector3(x,0.86,0),0.16,STEEL)
		m.beam(p+Vector3(x*2.1,1.29,0),p+Vector3(x*2.3,0.89,0.12*side),0.114,col)
		m.oval(p+Vector3(x*2.3,0.85,0.12*side),Vector3(0.063,0.105,0.07),skin)
	m.rounded(p+Vector3(0,1.08,0),Vector3(0.42,0.68,0.29),0.08,col)
	m.oval(p+Vector3(0,1.56,0),Vector3(0.145,0.204,0.15),skin)
	m.oval(p+Vector3(0,1.685,-0.034*side),Vector3(0.155,0.108,0.16),Color("241e1a"))
	for x in [-0.055,0.055]:
		m.oval(p+Vector3(x,1.59,0.14*side),Vector3(0.024,0.014,0.015),Color("271f19"),5)

# Static coaches stay behind the boarding pavement and share the chunk batches.
static func depot(c,t: Transform3D):
	var b=c.blocks
	var m=c.fixtures
	var a=c.station
	b.box(Vector3(0,-0.29,-9),Vector3(36,0.76,21),Color("766f64"))
	b.box(Vector3(0,1.12,-19),Vector3(36,2.26,0.25),CREAM)
	for side in [-1,1]:
		b.box(Vector3(7.1*side,2.72,-1.2),Vector3(0.32,5.3,0.32),TEAL)
		for j in 2:
			var origin := Vector3(side*(10.3+4.54*j),0.1,-7.65)
			b.frame=t*Transform3D(Basis(Vector3.UP,-side*0.19),origin)
			m.frame=b.frame
			a.frame=b.frame
			var col := Color(["a4332a","146464","254a71","c47e21"][j+(2 if side>0 else 0)])
			parked(b,m,a,col)
			b.frame=t
			a.frame=t
			m.frame=t
	b.box(Vector3(0,5.51,-1.19),Vector3(15.31,1.83,0.34),TEAL)
	a.board(Vector3(0,5.51,-0.99),14.96,1.74,11)
	for side in [-1,1]:
		b.box(Vector3(7.12*side,5.49,-1.2),Vector3(0.27,0.26,3.64),TEAL)
		a.board(Vector3(7.31*side,5.51,-1.22),4.8,1.22,11,side*PI/2)

static func parked(b,m,a,col:Color):
	b.rounded(Vector3(0,1.04,0),Vector3(2.57,1.41,10.6),0.17,col)
	b.rounded(Vector3(0,2.41,0),Vector3(2.51,1.57,10.54),0.18,Color("172e3b"))
	b.rounded(Vector3(0,3.26,0),Vector3(2.57,0.31,10.62),0.14,CREAM)
	m.box(Vector3(0,2.18,5.28),Vector3(2.25,0.85,0.048),Color("385765"))
	m.box(Vector3(0,2.92,5.33),Vector3(2.14,0.38,0.06),STEEL)
	for side in [-1,1]:
		m.beam(Vector3(side*0.12,1.8,5.34),Vector3(side*0.87,2.21,5.34),0.037,STEEL)
		m.box(Vector3(side*0.89,0.93,5.36),Vector3(0.18,0.12,0.04),GOLD)
	m.box(Vector3(0,0.46,5.32),Vector3(0.48,0.17,0.05),TEAL)
	m.box(Vector3(0,1.33,5.32),Vector3(2.42,0.07,0.04),GOLD)
	for k in 4:
		m.box(Vector3(0,0.7+k*0.112,5.32),Vector3(1.14,0.05,0.06),STEEL)
	for edge in [-1,1]:
		m.box(Vector3(edge*0.97,0.91,5.32),Vector3(0.43,0.22,0.05),CREAM)
		m.box(Vector3(edge*1.4,2.46,5.27),Vector3(0.24,0.48,0.2),STEEL)
		m.box(Vector3(edge*1.29,1.26,0),Vector3(0.04,0.12,10.36),GOLD)
		for k in 8:
			m.box(Vector3(edge*1.26,2.41,4.6-1.29*k),Vector3(0.03,1.36,0.09),Color("728084"))
		for z in [-3.35,3.51]:
			m.oval(Vector3(edge*1.19,0.55,z),Vector3(0.165,0.56,0.56),Color("191e22"))
			m.oval(Vector3(edge*1.33,0.55,z),Vector3(0.055,0.31,0.31),Color("aab7ba"))

static func departure(c):
	var r=c.route
	var b=c.blocks
	var m=c.fixtures
	var batches:=[b,m,c.station,c.wayfinding,c.bulbs]
	var bay:Transform3D=r.pose(20,-r.half(20)-13)
	for side in [-1,1]:
		for j in (1 if side<0 else 2):
			var dx:float=side*(5.35+4.4*j)
			for mesh in batches: mesh.frame=bay
			m.box(Vector3(dx-2*side,0.06,0),Vector3(0.14,0.024,14),CREAM)
			m.box(Vector3(dx,0.06,-7),Vector3(4,0.024,0.14),CREAM)
			for mesh in batches: mesh.frame=bay.translated_local(Vector3(dx,0.04,-0.8-j))
			sign_face(c.wayfinding,Vector3(0,2.92,5.37),1.59,place_id(r,r.length))
			parked(b,m,c.station,Color(["a4332a","146464","254a71","c47e21"][j+(2 if side>0 else 0)]))
	for mesh in batches: mesh.frame=bay
	# Covered ticket hall beside the exit aisle.
	b.box(Vector3(-12,2,-13),Vector3(6,4,29),CREAM)
	b.box(Vector3(-10,0.15,-13),Vector3(10,0.29,29),Color("918c82"))
	b.box(Vector3(-9.8,4.32,-13),Vector3(10.5,0.53,30),TEAL)
	b.box(Vector3(-9.8,4.62,-13),Vector3(10.6,0.1,30),GOLD)
	for i in 6:
		var z:= -2.2-i*4.5
		b.box(Vector3(-5.2,2.14,z-2),Vector3(0.33,4,0.33),CREAM)
		m.box(Vector3(-8.94,1.94,z),Vector3(0.16,1.75,3.98),Color("233846"))
		m.box(Vector3(-8.75,1.23,z),Vector3(0.64,0.15,4),STEEL)
		sign_face(c.wayfinding,Vector3(-8.85,3.39,z),4.1,50 if i%2 else 55,PI/2)
		person(m,Vector3(-6.25-i%2,0.31,z),Color(["bb6436","198d8b","755b96"][i%3]),1)
	sign_face(c.wayfinding,Vector3(-11.9,3.04,1.55),5.85,place_id(r,0))
	sign_face(c.wayfinding,Vector3(-11.9,1.49,1.55),5.85,50)
	for j in 7:
		c.instances.add("grove",bay.translated_local(Vector3(-17.9,4.3,6-j*6)),Color("71905a"))
	for i in 6:
		m.box(Vector3(8,0.29,-10-i*3),Vector3(0.55,0.55,2.99),GOLD if i%2 else STEEL)
	var gate:Transform3D=r.pose(48,-r.half(48)-13)
	for mesh in batches: mesh.frame=gate
	for side in [-1,1]:
		b.box(Vector3(side*5,3,0),Vector3(0.64,6,0.88),TEAL)
		for j in 4:
			m.box(Vector3(side*5,0.35+j*0.59,0),Vector3(0.68,0.29,0.92),GOLD)
		c.bulbs.box(Vector3(side*4.4,5.25,0),Vector3(0.52,0.13,0.33),Color("72f7ac"))
	b.box(Vector3(0,6.54,0),Vector3(10.8,2.47,0.45),STEEL)
	sign_face(c.wayfinding,Vector3(0,6.54,0.24),9.7,74)
	for at in range(26,107,4):
		var shift:=14.7*smoothstep(54,108,at)
		m.frame=r.pose(at,-r.half(at)-13+shift)
		m.frame=m.frame.rotated_local(Vector3.UP,-atan(3.675*(smoothstep(54,108,at+2)-smoothstep(54,108,at-2))))
		m.box(Vector3(0,0.062,0),Vector3(0.19,0.027,2.18),GOLD)
		if at%12==2:
			for side in [-1,1]:
				m.beam(Vector3(0,0.06,-1.1),Vector3(side*0.96,0.06,0.14),0.19,GOLD,0.03)
	for mesh in batches: mesh.frame=Transform3D.IDENTITY
