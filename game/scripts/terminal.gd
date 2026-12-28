extends RefCounted
const STEEL=Color("455769")
const WHITE=Color("e4e5dc")
const GLASS=Color("286079")
const GOLD=Color("e8b549")
const GREEN=Color("006251")

static func signboard(b,p: Vector3,w: float,id: int,angle := 0.0):
	b.trim(p,w,w/8,Rect2(0.004,id/8.0+0.003,0.992,0.119),angle)

static func track(c,i: int):
	var a: Vector3=c.route.tracks[i-1]
	var b: Vector3=c.route.tracks[i]
	var t: Transform3D=c.route.track_pose(i*10-5)
	var m=c.blocks
	m.frame=t
	c.detail.frame=t
	var span := a.distance_to(b)+0.06
	m.box(Vector3(0,-0.1,0),Vector3(4.5,0.35,span),Color("746c60"))
	for j in 12:
		c.detail.box(Vector3(0,0.102,span*(j-5.5)/12),Vector3(2.6,0.085,0.23),Color("aaa69b"))
	for k in [-1,1]:
		m.box(Vector3(k*0.84,0.196,0),Vector3(0.102,0.143,span),STEEL)
		c.detail.box(Vector3(k*0.84,0.27,0),Vector3(0.118,0.026,span),WHITE)
	if i%5==0:
		m.box(Vector3(-3.6,1,0),Vector3(0.14,2.48,0.14),WHITE)
		m.box(Vector3(-3.6,2.17,0),Vector3(0.32,0.29,0.32),Color("be382d"))
	if i>=141 and i<=158:
		m.box(Vector3(-6,0.38,0),Vector3(7,1.24,span),Color("b1a58f"))
		m.box(Vector3(-2.74,1.02,0),Vector3(0.24,0.055,span),GOLD)
		# Thin flared concrete petals rest on the existing station columns.
		var hub:=Vector3(-6,5.24,0)
		for side in [-1,1]:
			for tip in [-1,1]:
				var x:=Vector3(4*side,0.66,0)
				var z:=Vector3(0,0.38,tip*span*0.5)
				m.face(hub,hub+x,hub+x+z+Vector3.UP*0.62,hub+z,WHITE)
				m.beam(hub+x,hub+x+z+Vector3.UP*0.62,0.175,WHITE)
			m.beam(hub-Vector3.UP*1.7,hub+Vector3(3*side,0.48,0),0.34,WHITE)
		m.box(Vector3(-6,3,0),Vector3(0.28,5,0.28),STEEL)
		m.box(Vector3(-6,5.28,0),Vector3(7.8,0.26,0.3),WHITE)
		if i%4==0:
			c.airport.frame=t
			signboard(c.airport,Vector3(-1.99,5.31,0),14,1,PI/2)
		for j in 3:
			var p := Vector3(-4.25,1,j*2.83-3)
			c.detail.box(p+Vector3.UP*0.4,Vector3(0.32,0.8,0.29),STEEL)
			c.detail.box(p+Vector3.UP*1.1,Vector3(0.43,0.73,0.36),[GREEN,GOLD,WHITE][(i+j)%3])
			c.detail.oval(p+Vector3.UP*1.58,Vector3(0.13,0.16,0.13),Color("935b3a"),6)
	for gate in c.route.gates:
		if ceili(gate/10)!=i: continue
		var pose: Transform3D=c.route.track_pose(gate)
		m.frame=pose
		m.box(Vector3(0,0.028,0),Vector3(12,0.32,7.6),Color("535655"))
		var at: float=c.route.marks[i]
		var road: Transform3D=c.route.pose(at)
		var side: float=signf((road.affine_inverse()*pose.origin).x)
		var verge: Vector3=road*Vector3(side*c.route.half(at)+(8.6 if side>0 else -0.7),0,0)
		verge.y= -0.075
		var end: Vector3=pose.affine_inverse()*verge
		if absf(end.x)>7:
			m.beam(Vector3(-side*5.98,0.075,0),end,7.5,Color("535655"),0.21)
		m.box(Vector3(side*23,-0.01,0),Vector3(34,0.32,7.5),Color("535655"))
		for k in [-1,1]:
			for j in 6:
				m.box(Vector3(k*5.5,0.207,j*1.16-2.9),Vector3(0.34,0.032,0.92),WHITE)
			for j in 3:
				m.box(Vector3(side*(13+j*11),2,-10*k),Vector3(10,4.5,7),Color("b39473"))
				m.box(Vector3(side*(13+j*11),4.5,-10*k),Vector3(10.6,0.37,7.6),GREEN)
				m.box(Vector3(side*(13+j*11),1.48,-6.43*k),Vector3(6,3.25,0.18),STEEL)
		m.box(Vector3(-8,1.46,-6),Vector3(4.6,3.35,3.8),WHITE)
		m.box(Vector3(-8,3.24,-6),Vector3(5,0.22,4.3),GREEN)
		m.box(Vector3(-5.65,1.93,-6),Vector3(0.13,1.15,3.1),GLASS)
		for k in [-1,1]:
			m.box(Vector3(4*k,1.42,3.4*k),Vector3(0.35,3.12,0.35),GOLD)
			c.airport.frame=pose
			signboard(c.airport,Vector3(4*k,3.32,3.4*k),4,4,k*PI/2)

static func airport(c,s: float):
	var t: Transform3D=c.route.pose(s)
	var m=c.blocks
	for b in [m,c.airport,c.detail,c.bulbs]: b.frame=t
	# Bring the terminal frontage inside the mobile fog range.
	if s>=2700 and s<=3180 or s>=3540 and s<=4160:
		var x := 116 if s<3300 else 147
		preload("res://scripts/region.gd").airport(c,x)
		m.box(Vector3(x+26,10,0),Vector3(52,21,21.1),GLASS)
		for y in [0.7,8.2,16.5,20.5]:
			m.box(Vector3(x-1,y,0),Vector3(3,0.7,21.6),WHITE)
		for j in 5:
			m.box(Vector3(x-0.44,10,j*4-8),Vector3(0.77,20,0.26),WHITE)
		m.box(Vector3(x-5,7.7,0),Vector3(14,0.55,21),STEEL)
		m.box(Vector3(x-10,3.7,0),Vector3(0.92,8,0.92),WHITE)
		m.beam(Vector3(x-11,16,0),Vector3(x,22,0),0.95,WHITE)
		m.box(Vector3(x-3,21.5,0),Vector3(22,0.82,21.3),WHITE)
		m.box(Vector3(x-30,0,0),Vector3(59,0.12,21),Color("7a8486"))
		if int(s)%120==0:
			signboard(c.airport,Vector3(x-3,14,0),47,0,-PI/2)
			signboard(c.airport,Vector3(x-12.1,7.4,0),16,5,-PI/2)
	if s==2760 or s==3640:
		for k in 5:
			var p := Vector3(52,0,(k-2)*5)
			m.box(p+Vector3.UP*1.4,Vector3(5.9,2.9,3.6),GLASS)
			m.box(p+Vector3.UP*3.1,Vector3(7,0.48,4.8),WHITE)
			m.box(p+Vector3.UP*0.51,Vector3(6.2,1.2,3.7),GREEN)
		m.box(Vector3(46,0.13,0),Vector3(38,0.22,30),STEEL)
	if s>=2680 and s<=4140:
		for j in 4:
			m.box(Vector3(25,0.45,j*5-8),Vector3(1.21,1.32,4.95),Color("426634"))
		if int(s)%60==0:
			m.box(Vector3(36,6,0),Vector3(0.27,12,0.27),STEEL)
			m.box(Vector3(36,12,0),Vector3(3.2,0.43,1.22),WHITE)
			c.bulbs.box(Vector3(36,11.75,0),Vector3(3.1,0.1,1.1),Color("ffe7ba"))
	if s>=3140 and s<=3520:
		for j in 4:
			m.box(Vector3(43,1.4,j*5-7.5),Vector3(0.13,3.35,0.13),STEEL)
		for h in [0.6,2.1,2.99]:
			m.box(Vector3(43,h,0),Vector3(0.1,0.068,20.45),STEEL)
		m.box(Vector3(65,-0.05,0),Vector3(32,0.14,21),Color("777f84"))
		m.box(Vector3(59,0.027,0),Vector3(0.28,0.015,20.1),GOLD)
	if s==3000:
		m.box(Vector3(73,19,0),Vector3(9,39,9),WHITE)
		m.box(Vector3(73,39,0),Vector3(16,2,16),STEEL)
		m.box(Vector3(73,42,0),Vector3(15,5,15),GLASS)
		m.box(Vector3(73,45,0),Vector3(17,1,17),WHITE)
		m.box(Vector3(73,50,0),Vector3(0.36,12,0.36),STEEL)
		c.bulbs.box(Vector3(73,56,0),Vector3.ONE,Color.RED)
	if s==2700 or s==3460:
		for x in [16,48]:
			m.box(Vector3(x,5.9,0),Vector3(1.15,12,1.15),WHITE)
		m.box(Vector3(32,12,0),Vector3(35,1.35,3),GLASS)
		signboard(c.airport,Vector3(32,12,1.6),33,0)
		m.box(Vector3(36,0,0),Vector3(42,0.16,55),STEEL)
		for x in [20,32,44]:
			m.box(Vector3(x,0.33,7),Vector3(1.47,0.6,13),WHITE)
			m.box(Vector3(x,2.3,6),Vector3(1.9,3.9,3.7),GLASS)
			m.box(Vector3(x,4.35,6),Vector3(2.44,0.27,4.26),WHITE)
			for j in 7:
				m.box(Vector3(x+0.8,0.39,1.9*j+1),Vector3(0.24,0.46,1.9),GOLD if j%2 else STEEL)
		for j in 16:
			m.box(Vector3(18+j*1.82,0.104,18),Vector3(0.83,0.04,3.4),WHITE)
	if s in [2560,3320,4020]:
		m.box(Vector3(15,4,0),Vector3(0.31,8,0.31),STEEL)
		signboard(c.airport,Vector3(15,7.2,0.2),11,2)
	if s==2800:
		c.airport.frame=t
		m.box(Vector3(-16,3.5,0),Vector3(0.29,7,0.29),STEEL)
		signboard(c.airport,Vector3(-16,6,0.18),12,1)
