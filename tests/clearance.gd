extends SceneTree
const Route=preload("res://scripts/route.gd")
const Chunk=preload("res://scripts/chunk.gd")
const Station=preload("res://scripts/station.gd")
var count:=0
var least:=999.0
var errors:=0

func _initialize():
	for key in range(5):
		var r:=Route.new(key>0,key in [3,4],key in [2,4])
		var start:=count
		var b:=Chunk.new()
		b.route=r
		for stop in r.stops:
			var s:float=stop.s
			var t:=Station.frame(r,s)
			for x in [-7.66,0.0,7.66]:
				check(r,t*Vector3(x,2.8,4.82),s,"station")
			Station.advance_sign(b,s-50,54)
			test_batch(r,b.wayfinding,s-50,"advance")
			b.wayfinding=preload("res://scripts/mesh.gd").new()
		for pos in range(0,int(r.length),20):
			if r.west:
				if pos>=383200 and r.coast:
					if (pos/20)%7!=0: continue
				elif pos%640!=40 and pos not in [r.toll_at-180,r.toll_at+6520,r.toll_at+640]: continue
			elif pos%400!=80: continue
			b.blocks.frame=r.pose(pos)
			b.signs.frame=b.blocks.frame
			b.boards.frame=b.blocks.frame
			b.direction_sign(pos,12)
			test_batch(r,b.boards if r.west else b.wayfinding,pos,"direction")
			for j in [0,48]: check(r,b.blocks.verts[j],pos,"support")
			b=Chunk.new()
			b.route=r
		for plaza in r.plazas:
			b.blocks.frame=r.pose(plaza)
			for m in [b.boards,b.detail,b.bulbs,b.shade,b.pools,b.trees,b.palms]: m.frame=b.blocks.frame
			b.plaza(r.half(plaza),plaza)
			for i in range(b.boards.verts.size()-8,b.boards.verts.size()):
				check(r,b.boards.verts[i],plaza-26,"plaza")
			b=Chunk.new()
			b.route=r
		print("Route ",key," checked ",count-start," panel, counter and support points")
	print("Minimum clearance to drivable strip ",least," m, failures ",errors)
	if errors==0 and count>10000: print("SIGN CLEARANCE PASSED")
	quit(0 if errors==0 and count>10000 else 1)

func test_batch(r,mesh,s:float,tag:String):
	for i in range(0,mesh.verts.size(),4):
		for u in [0.0,0.25,0.5,0.75,1.0]:
			check(r,mesh.verts[i].lerp(mesh.verts[i+1],u),s,tag)

func check(r,p:Vector3,s:float,tag:String):
	var at:=s
	for j in 4:
		var local:Vector3=r.pose(at).affine_inverse()*p
		at-=local.z
	var right:Vector3=r.pose(at).basis.x
	var dx:float=(r.center(at)-p).dot(right)-r.half(at)-maxf(r.verge(at),r.bay_width(at))
	if dx<0.49:
		if errors<10: print("Intrusion at ",s," ",tag," ",dx)
		errors+=1
	least=minf(dx,least)
	count+=1
