extends RefCounted
const IVORY=Color("f1e2c5")
const INK=Color("2d444b")
const GREEN=Color("06755a")
const RED=Color("b93a2b")
const GLASS=Color("376376")

static func arch(b,p:Vector3,r:float,depth:float):
	for j in 8:
		var angle:=j*PI/8
		var a:=Vector3(0,sin(angle),cos(angle))
		var d:=Vector3(0,sin(angle+PI/8),cos(angle+PI/8))
		b.beam(p+a*r,p+d*r,depth,IVORY,0.39)

static func airport(c,x:float):
	for j in [-5,5]:
		var p:=Vector3(x-3.2,11.86,j)
		arch(c.blocks,p,4.42,0.95)
		for side in [-1,1]:
			var a:=p+Vector3(0,0,side*4.4)
			c.blocks.box(a-Vector3.UP*1.84,Vector3(0.86,4.08,0.74),IVORY)
		c.bulbs.box(p-Vector3.UP*2.66,Vector3(0.27,0.13,8.6),Color("fff6b0"))
		var cap:=Vector3(x-10,5.36,j)
		c.blocks.box(cap-Vector3.UP*2.6,Vector3(0.55,5.6,0.55),IVORY)
		for side in [-1,1]:
			c.blocks.beam(cap,cap+Vector3(0,2.2,side*3.9),0.72,IVORY)
	c.bulbs.box(Vector3(x-13,21,0),Vector3(0.26,0.23,19.9),Color("e14737"))

static func hotel(c,x:float):
	var mid:=Vector3(x-4,0,12)
	c.blocks.box(mid+Vector3.UP*15.15,Vector3(7.6,18.94,18),Color("e2be98"))
	for j in 6:
		var p:=mid+Vector3(3.9,7.25+j*3.12,0)
		c.blocks.box(p,Vector3(0.24,2.34,16.2),GLASS)
		c.blocks.box(p+Vector3(0,1.4,0),Vector3(1.16,0.21,17.8),IVORY)
		for k in [-1,1]:
			c.blocks.box(p+Vector3(0.25,0,4*k),Vector3(0.36,2.65,0.55),IVORY)
			c.blocks.box(p+Vector3(-3.84,0,9.03*k),Vector3(4.82,1.64,0.18),GLASS)
			if (j+k)%2: c.bulbs.box(p+Vector3(0.14,0,2*k),Vector3(0.12,1.98,2.9),Color("f4c072"))
	c.blocks.box(mid+Vector3.UP*24.75,Vector3(8.9,0.43,18.6),GREEN)
	c.boards.board(mid+Vector3(4.61,23.12,0),11,2.56,13,PI/2)
	for j in 4:
		c.detail.box(Vector3(x+3,6.43,-18.2+j*4.95),Vector3(8.74,0.08,0.13),IVORY)

static func orchard(c,p:Vector3):
	for j in 3:
		var crate:=p+Vector3(0,0,1.19*j)
		c.blocks.box(crate+Vector3.UP*0.49,Vector3(1.21,0.92,1.12),Color("ae7443"))
		for y in [0.21,0.58,0.92]:
			c.detail.box(crate+Vector3.UP*y,Vector3(1.24,0.068,1.14),Color("71472b"))
		for k in 9:
			var fruit:=crate+Vector3(k%3*0.31-0.31,0.99+(k%2)*0.05,floorf(k/3.0)*0.33-0.33)
			c.detail.oval(fruit,Vector3(0.162,0.138,0.177),Color(["a9ae35","deac2c","829935"][k%3]),5)

static func mosque(c,p:Vector3):
	c.blocks.box(p+Vector3.UP*4.33,Vector3(14,9.6,20),Color("cfad80"))
	c.blocks.oval(p+Vector3.UP*9.3,Vector3(5.3,4.74,5.3),GREEN,12)
	c.blocks.box(p+Vector3.UP*14.18,Vector3(0.12,1.44,0.12),IVORY)
	for j in [-6,0,6]:
		var pt:=p+Vector3(7.17,4.33,j)
		c.blocks.box(pt-Vector3.UP*1.55,Vector3(0.3,5.0,3.48),INK)
		arch(c.blocks,pt+Vector3.RIGHT*0.22,2.0,0.39)
	for side in [-1,1]:
		var spire:=p+Vector3(5.2,0,side*9.5)
		c.blocks.rounded(spire+Vector3.UP*9.02,Vector3(1.85,19,1.85),0.54,IVORY)
		for j in [10,14,18]: c.blocks.box(spire+Vector3.UP*j,Vector3(2.31,0.37,2.31),GREEN)
		c.blocks.oval(spire+Vector3.UP*18.86,Vector3(1.1,1.43,1.1),GREEN,8)
