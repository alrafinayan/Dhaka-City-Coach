extends RefCounted

# Scenic feeder roads only. The two through lanes retain their original
# coordinates, widths, divider, stop chainages and collision envelopes.
const WEST:=[11420,51860,89080,119820,128320]
const COAST:=[17380,21360,28520,33620,91320,144940,329040]
const DEMO:=33620.0
const DECK:=56
const MID:=4.10
const EDGE:=7.65
const RAMP:=2.2
const PAINT:=Color("eeeedd")
const DARK:=Color("252f34")
const CEMENT:=Color("dbd8cb")
const GOLD:=Color("efb239")
const RAIL:=Color("899494")
const PLANTS:=["829861","9cae70","6e874a","879e4b","526e44"]
var site:=0.0
var step:=0
var road
var path:=PackedVector3Array()
var cross_frame:=Transform3D.IDENTITY

static func nearest(r,s:float,radius:float)->float:
	if not r.west: return -1
	var at:float=r.station(s)
	for value in (COAST if r.coast else WEST):
		if absf(at-value)<=radius: return r.station(value)
	return -1

static func flare(u:float)->float:
	return 0.46+3.18*smoothstep(10.0,77.0,absf(u))

# Each quadrant has one ramp. The lower pair passes below the through deck
# and the two elevated strips are isolated from the driving lanes by kerbs.
func point(x:float,u:float,y:float)->Vector3:
	return cross_frame*Vector3(x,y,-u)

func deck_point(side:float,u:float,offset:=0.0)->Vector3:
	return road.pose(site+u,MID+side*(EDGE+flare(u)+RAMP+offset)).origin

func turn(side:float,end:float,t:float)->Vector3:
	var a:=deck_point(side,end*DECK)
	var b:=a+(a-deck_point(side,end*(DECK-2))).normalized()*57
	var c:=point(side*93,end*115,3.5)
	var d:=point(side*93,end*58,2.5)
	var e:=point(side*93,end*25,1.4)
	var f:=point(side*72,end*6.45,0.06)
	var g:=point(side*40,end*6.45,0.06)
	if t<=0.5: return a.bezier_interpolate(b,c,d,t*2)
	return d.bezier_interpolate(e,f,g,t*2-1)

func setup(r,at:float):
	site=at
	road=r
	cross_frame=r.pose(at,MID)
	cross_frame.origin.y=0
	cross_frame.basis=Basis.looking_at((-cross_frame.basis.z).slide(Vector3.UP).normalized())
	for end in [1,-1]:
		for u in range(-DECK,DECK,4): path.append(deck_point(-end,u*end))
		for j in 32: path.append(turn(-end,end,j/32.0))
		for j in 10: path.append(point(end*(j*8-40),end*6.45,0.06))
		for j in 32: path.append(turn(end,end,1.0-j/32.0))

static func wall(c,a:Vector3,b:Vector3,livery:bool,inner:=false):
	var d:Vector3=(b-a).normalized()
	var across:=d.cross(Vector3.UP).normalized()
	if inner: across=-across
	var y:=Vector3.UP
	c.blocks.beam(a+y*0.48,b+y*0.48,0.28,CEMENT,0.96)
	c.blocks.beam(a+y*0.14,b+y*0.14,0.43,Color("86857a"),0.28)
	if not livery: return
	for k in [-1,1]:
		var p:Vector3=a+across*k*0.16+y*0.285
		for j in 6:
			var edge:=p+d*(0.55+j*0.38)
			var high:=edge+y*0.66-d*0.30
			c.blocks.face(edge,edge+d*0.39,high+d*0.39,high,GOLD if j%2 else DARK)

static func rail(c,a:Vector3,b:Vector3):
	var y:=Vector3.UP
	c.blocks.beam(a+y*0.72,b+y*0.72,0.14,RAIL,0.23)
	c.blocks.beam(a+y*0.83,b+y*0.83,0.163,Color("dedccc"),0.042)
	c.blocks.box(a+y*0.37,Vector3(0.12,0.76,0.13),DARK)

static func main_edge(c,a:Transform3D,b:Transform3D,u:float,side:int):
	var x:=MID+EDGE*side
	var start:=flare(u)
	var finish:=flare(u+4)
	var p:=a*Vector3(x,0,0)
	var q:=b*Vector3(x,0,0)
	var left:=a.basis.x*side
	var right:=b.basis.x*side
	var width:=start+RAMP*2
	var next:=finish+RAMP*2
	var y:=Vector3.UP
	c.asphalt.face(p,p+left*width,q+right*next,q,Color("858788"),Rect2(0,-u/16.0-0.25,1.6,0.25))
	c.blocks.beam(p+left*width*0.5-y*0.38,q+right*next*0.5-y*0.38,(width+next)*0.5+0.05,Color("7a7c74"),0.69)
	for offset in [0.0,RAMP*2-0.36]:
		var m:Vector3=p+left*(start+offset)+y*0.038
		var n:Vector3=q+right*(finish+offset)+y*0.038
		c.blocks.face(m,m+left*0.137,n+right*0.137,n,PAINT)
	# A painted gore and the shallow physical kerb follow exactly the same curve.
	if absf(u+2)>18:
		var apex:=p.lerp(q,0.5)+left*(start+finish)*0.25+y*0.046
		var fwd:Vector3=(q-p).normalized()*signf(u+2)
		for at in [0.13,start-0.04]:
			var edge:Vector3=p.lerp(q,0.5)+left*at+fwd*0.73+y*0.046
			c.blocks.face(apex-fwd*0.82,edge,edge+fwd*0.42,apex-fwd*0.40,PAINT)
	c.blocks.beam(p+left*0.26+y*0.106,q+right*0.26+y*0.106,0.24,DARK if int(u/4)%2 else PAINT,0.19)
	var lo:=p+left*width
	var hi:=q+right*next
	if absf(u+2)<32: wall(c,lo,hi,int(u/4)%2==0)
	else: rail(c,lo,hi)

static func approach(c,a:Vector3,b:Vector3,u:float):
	if absf(u)<80: wall(c,a,b,int(u/4)%2==0)
	else: rail(c,a,b)

func road_link(c,i:int):
	var n:=path.size()
	var a:=path[i]
	var b:=path[(i+1)%n]
	var left:Vector3=(b-path[posmod(i-1,n)]).cross(Vector3.UP).normalized()
	var right:Vector3=(path[(i+2)%n]-a).cross(Vector3.UP).normalized()
	var j:=i%(n/2)
	if j<28: return # These sections were drawn by main_edge.
	var y:=Vector3.UP
	c.asphalt.face(a-left*RAMP,a+left*RAMP,b+right*RAMP,b-right*RAMP,Color("7b8085"),Rect2(0,0,1,a.distance_to(b)/13))
	for k in [-1,1]:
		var p:Vector3=a+left*RAMP*k
		var q:Vector3=b+right*RAMP*k
		c.blocks.face(p-left*k*0.2+y*0.044,p-left*k*0.32+y*0.044,q-right*k*0.32+y*0.044,q-right*k*0.2+y*0.044,PAINT)
		var depth:=maxf(0.45,1.65*minf(p.y,q.y))
		var edge:Vector3=left*k*depth
		c.terrain.face(p,q,q+right*k*depth-y*(q.y+0.5),p+edge-y*(p.y+0.5),Color("567039"),Rect2(0,0,1,1.3))
		rail(c,p,q)
		c.blocks.beam(p+y*0.14,q+y*0.14,0.19,DARK if i%2 else PAINT,0.27)
	# Shadows at the edge of the retaining wall.
	if i%2==0:
		c.shade.patch(Vector3(a.x,-0.37,a.z),Vector2(13,14),0.72)

func lower(c,i:int):
	var a:=point(-240+i*8,0,0.04)
	var b:=point(-232+i*8,0,0.04)
	var y:=Vector3.UP
	var z:=cross_frame.basis.z
	for side in [-1,1]:
		var dx:Vector3=z*side
		c.asphalt.face(a,a+dx*4.1,b+dx*4.1,b,Color("959b9e"),Rect2(0,0,1,0.54))
		var p:Vector3=a+dx*3.98
		var q:Vector3=b+dx*3.98
		c.blocks.face(p+y*0.045,p-dx*0.125+y*0.045,q-dx*0.125+y*0.045,q+y*0.045,PAINT)
		if absf(i-29.5)>5.0:
			for j in 4:
				var foot:=p.lerp(q,j*0.25)+dx*0.1
				c.blocks.beam(foot,foot.lerp(q+dx*0.1,1.0/(4-j)),0.31,DARK if j%2 else PAINT,0.37)
	c.blocks.beam(a+y*0.14,b+y*0.14,0.36,CEMENT,0.28)

func landscape(c,i:int):
	var end:=1 if i<12 else -1
	var u:float=(i%12+1)*10*end
	for side in [-1,1]:
		for j in 10:
			var d:float=41+sin(i*17+j)*16 if j<4 else 110+j*6+sin(i*3+j)*18
			if j<4 and (absf(u)>66 or absf(u)<24): continue
			var sc:float=0.41+0.23*cos(i*2+j*11) if j<4 else 1.62+0.69*cos(i+j)
			var p:=point(d*side,u+4.8*sin(j*2+i),sc*2.42-0.82)
			if absf(u)<=10: continue
			c.instances.add("grove",Transform3D(Basis(Vector3.UP,i+j*0.9).scaled_local(Vector3.ONE*sc),p),Color(PLANTS[(i+j)%5]))
		if i%4==2:
			var house:=point(side*(131+8*sin(i)),u,0)
			c.instances.add("tower",Transform3D(cross_frame.basis.scaled_local(Vector3(0.86,0.25+0.13*cos(i),0.89)),house),Color("ecdcc0"))
		if i%12==6:
			var foot:=point(side*43,u,0)
			c.blocks.beam(foot,foot+Vector3.UP*23,0.22,RAIL)
			c.blocks.box(foot+Vector3.UP*22.78,Vector3(2.08,0.15,1.65),DARK)
			for k in [-1,1]:
				c.bulbs.box(foot+Vector3(k*0.69,22.65,0),Vector3(0.61,0.12,1.22),Color("ffedc4"))
	if absf(u)>10:
		var f:Transform3D=road.pose(site+u,MID)
		var top:=f.origin-Vector3.UP*0.88
		if i%2==0:
			var extent:=13.0 if absf(u)<60 else 7.4
			c.blocks.beam(top-f.basis.x*extent,top+f.basis.x*extent,1.35,CEMENT,0.58)
			for k in [-1,1]:
				var post:Vector3=top+f.basis.x*extent*k*0.59
				var ground:=Vector3(post.x,-0.5,post.z)
				var concrete:=Color("a19e94")
				var neck:=ground.lerp(post,0.48)
				c.blocks.taper(ground,neck,Vector2(1.02,0.91),Vector2(0.82,0.76),concrete)
				for sign_x in [-1,1]:
					var tip:Vector3=post+f.basis.x*sign_x*extent*0.32
					var bend:=neck.lerp(tip,0.45)-Vector3.UP*0.48
					c.blocks.beam(neck,bend,1.38,concrete,1.16)
					c.blocks.beam(bend,tip,1.24,concrete,1.12)
					c.blocks.beam(tip-f.basis.x*0.83,tip+f.basis.x*0.83,1.46,CEMENT,0.47)
				c.blocks.box(ground+Vector3.UP*0.6,Vector3(2.56,1.24,2.56),concrete)
		c.shade.patch(Vector3(top.x,-0.35,top.z),Vector2(36,32),0.71)

func advance(c):
	# Spread the loops, piers, service road and planting across stream ticks.
	for j in range(step*4,mini(step*4+4,path.size())): road_link(c,j)
	for j in range(step*2,mini(step*2+2,60)): lower(c,j)
	if step<24: landscape(c,step)
	step+=1

static func verges(c,at:float,s:float):
	var r=c.route
	var u:=s-at
	var f:Transform3D=r.pose(s,MID)
	f.origin.y=-0.32
	f.basis=Basis.looking_at((-f.basis.z).slide(Vector3.UP).normalized())
	# Floodplain and tree belts viewed both along the deck and across it.
	for side in [-1,1]:
		if absf(u)<10: continue
		for j in 18:
			var d:float=106+sin(j*0.12+s)*4+(j%4)*9+j*3.5
			if absf(u)>115: d=17+(j%5)*8+j*5.7
			var scale:float=1.52+sin(s*0.042+j*7.758)*0.72
			var p:=f*Vector3(side*d,scale*3.55,8.0*sin(s+j*1.71))
			c.instances.add("grove",Transform3D(Basis(Vector3.UP,s+j).scaled_local(Vector3.ONE*scale),p),Color(PLANTS[j%5]))
		if absf(u)>100 and (side<0 or absf(u)<135):
			for j in 6:
				var asset:=f*Vector3(side*(31+16*j+7.4*sin(u+j)),0,5*cos(s+j*3.23))
				var size:=Vector3(0.68+0.3*sin(s+j),0.32+0.16*cos(s+j+1.71*side),0.63)
				c.instances.add("tower",Transform3D(f.basis.scaled_local(size),asset),Color(["d9c5a8","f2ecd9","d5cfc7","bfbcb2","c89a7e","fbecda"][j]))
		if absf(u)>=120:
			for k in 4:
				var canopy:=f*Vector3(side*(23+k*18),5.9,9*cos(s+k*4.71))
				c.instances.add("grove",Transform3D(Basis(Vector3.UP,k*0.31).scaled_local(Vector3(1.85,1.97,1.72)),canopy),Color("8eac77"))
			continue
		if absf(u)>=20:
			for j in 16:
				var d:float=21+3.47*j
				var p:=f*Vector3(side*d,0.28,7.93*sin(j*1.34+u))
				if d>=54 and absf(u)>79: continue
				c.instances.add("grove",Transform3D(Basis(Vector3.UP,s+j*0.15).scaled_local(Vector3(1.22,0.43,1.04)),p),Color(PLANTS[(j+2)%5]))
		if absf(u)>=20 and absf(u)<=80:
			var d:float=side*48.0
			c.terrain.frame=f
			c.terrain.face(Vector3(d-27,0.0,10),Vector3(d+27,0.0,10),Vector3(d+27,0.0,-10),Vector3(d-27,0.0,-10),Color("597036"),Rect2(0,0,6,2.2))
			c.terrain.frame=Transform3D.IDENTITY
