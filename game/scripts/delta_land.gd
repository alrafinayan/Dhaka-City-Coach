extends RefCounted
const TIN:=Rect2(0.507,0.006,0.486,0.484)
const RICE:=Rect2(0.007,0.507,0.486,0.486)
const EARTH:=Color("907341")
const LEVEE:=Color("758539")
const GRAIN:=["709653","a9bd68","e3bd52","89ab63","98b972"]

# Keep the near crop rows in the static chunk, never spawn per-stalk nodes.
static func plot(c,p:Vector3,j:int,seed_id:int):
	var tone:=Color(GRAIN[posmod(seed_id,5)])
	var width:=28.0
	var cuts:=4 if j==0 else 2
	var row:=width/cuts
	var dz:=Vector3.BACK*9.96
	var dx:=Vector3.RIGHT*13.99
	var slope:=Vector3.BACK*(0.45*sin(seed_id*1.431))
	for k in cuts:
		var a:=p-dx+Vector3.RIGHT*k*row
		var b:=a+Vector3.RIGHT*row
		for band in 2:
			var l:=a+dz*(band-1)
			var r:=b+dz*(band-1)
			c.crops.face(l+dz,r+dz,r,l,tone,RICE)
	c.blocks.beam(p-dx+dz,p+dx+dz+slope,0.45,LEVEE,0.29)
	c.blocks.beam(p-dx-dz,p-dx+dz,0.54,EARTH,0.24)
	if j>0:return
	var cut:=p+Vector3.RIGHT*(3.8*sin(seed_id))
	c.blocks.beam(cut-dz,cut+dz+slope,0.44,LEVEE,0.28)
	if seed_id%3==0:
		var canal:=p+dz*0.89+Vector3.UP*0.034
		c.crops.face(canal-dx,canal+dx,canal+dx-Vector3.BACK*1.15,canal-dx-Vector3.BACK*1.15,Color("8ea59a"),Rect2(0.552,0.19,0.16,0.016))
		c.blocks.beam(canal-dx-Vector3.BACK*1.2,canal+dx-Vector3.BACK*1.2,0.34,EARTH,0.19)

static func open_land(r,s:float)->bool:
	if not r.city.begins_with("savar") or r.west: return false
	var at:float=r.length-s if r.city.ends_with("-back") else s
	return at>=2150 and absf(at-8031)>=870 and absf(at-14677)>=1250 and at<=21600

static func savar(c,s:float,w:float,base:Transform3D):
	var at:float=c.route.length-s if c.route.city.ends_with("-back") else s
	if at<2150 or base.origin.y>0.25 or c.at_station(s): return
	var index:=int(s/20)
	var town:=absf(at-8031)<870 or absf(at-14677)<1250 or at>21600
	for m in [c.crops,c.blocks,c.detail,c.district,c.trees,c.shade,c.shops,c.signs,c.fronts,c.bulbs,c.palms]: m.frame=base
	if town:
		if index%2==1:
			var f:=Vector3(w+16,0,0)
			var h:=12.4+3.1*posmod(index,5)
			c.blocks.box(f+Vector3(5.1,h*0.5,0),Vector3(10,h,18),Color("90877a"))
			c.apartments(f-Vector3.BACK*9.1,f+Vector3.BACK*9.1,h,index/2,Color.WHITE)
			c.apartments(f+Vector3.BACK*9.1,f+Vector3(10,0,9.1),h,index/2,Color.WHITE)
			c.blocks.box(f+Vector3(5,h,0),Vector3(10.75,0.38,18.71),Color("a7987d"))
			c.market(f+Vector3(-3.3,0,0),1)
		return
	for side in [-1,1]:
		var edge:float=-w-7 if side<0 else w+15
		c.terrain.frame=base
		var bank:=Vector3(edge+side*104,-0.42,0)
		var across:=Vector3.RIGHT*56
		var deep:=Vector3.BACK*12
		c.terrain.face(bank-across+deep,bank+across+deep,bank+across-deep,bank-across-deep,Color("8fa45a"),Rect2(0,0,12,3))
		c.terrain.frame=Transform3D.IDENTITY
		for n in 3:
			var far:=Vector3(edge+side*(61+9*sin(index*2.16+n)),-0.36,n*7.0-7)
			c.rain_tree(far,9.0+4.0*cos(index+n),14.4,index+n*0.44)
		if index%6==0:
			c.rain_tree(Vector3(edge+side*13,-0.25,-5),11.83,17.5,index)
			c.rain_tree(Vector3(edge+side*9,-0.25,8.6),13.8,14.84,index+1.4)
			for n in 6:
				c.leaf_card(Vector3(edge+side*1.3,0.71,(n-2.5)*2.85),2.91,1.9,Color("92b265"))
		if index%6==0:
			c.homestead(Vector3(edge+side*7,0,0),side,index,false)
		elif index%6==3:
			c.rain_tree(Vector3(edge,-0.26,1),12,12,index)
		if index%4==1:
			c.rain_tree(Vector3(edge+side*32,-0.16,8.4),10.3,14.6,index+4.2)
		for j in 2:
			plot(c,Vector3(edge+side*(18+j*28),-0.14+j*0.016,0),j,index+side+j)
