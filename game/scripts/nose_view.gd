extends RefCounted

var enabled := false
var vp: SubViewport
var cam: Camera3D
var next_frame := 0.0
var distance := INF
var label := ""

func toggle():
	enabled=not enabled
	next_frame=0

func check_gap(g):
	distance=INF
	label=""
	var frame: Transform3D=g.bus.global_transform.affine_inverse()
	for car in g.traffic.active:
		if absf(car.s-g.s)>44: continue
		var local: Transform3D=frame*car.global_transform
		var half_x: float= (absf(local.basis.x.x)*car.width+absf(local.basis.z.x)*car.length)*0.5
		var half_z: float= (absf(local.basis.x.z)*car.width+absf(local.basis.z.z)*car.length)*0.5
		if absf(local.origin.x)>half_x+1.31 or -local.origin.z+half_z<5.3: continue
		var gap := maxf(0,-local.origin.z-half_z-5.36)
		if gap<distance:
			distance=gap
			label="Ambulance" if car.service==2 else "Police" if car.service==1 else car.TYPES[car.kind]
	for person in g.traffic.walkers:
		var p: Vector3=frame*g.route.pose(person.x,person.y).origin
		if absf(p.x)<1.68 and -p.z>=5.2 and -p.z-5.68<distance:
			distance=maxf(0,-p.z-5.68)
			label="Person"
	if g.route.west and not g.route.coast and g.toll.lift<0.9:
		var gap: float=g.toll.PLAZA-g.s-5.36
		if gap>=0 and gap<distance:
			distance=gap
			label="Toll gate"

func update(g,dt: float):
	if not enabled or g.camera.rear or g.hud.video_mode: return
	next_frame-=dt
	if next_frame>0: return
	next_frame=0.18 if g.protection else (0.09 if g.reduced else 0.05)
	check_gap(g)
	if DisplayServer.get_name()=="headless": return
	if not vp:
		vp=SubViewport.new()
		vp.size=Vector2i(320,180)
		vp.render_target_update_mode=SubViewport.UPDATE_DISABLED
		vp.world_3d=g.get_world_3d()
		g.add_child(vp)
		cam=Camera3D.new()
		cam.cull_mask=1|32|64
		cam.near=0.12
		cam.far=40
		cam.fov=81
		vp.add_child(cam)
	cam.global_transform=g.bus.global_transform*Transform3D(Basis(Vector3.RIGHT,-0.88),Vector3(0,3.24,-5.47))
	vp.render_target_update_mode=SubViewport.UPDATE_ONCE

func draw(h):
	var end := Vector2(h.ws.x-h.edge,150)
	if h.game.camera.view==1: end.x-=124
	if not enabled:
		h.button("Nose",Rect2(end-Vector2(119,0),Vector2(119,49)),"Front cam")
		return
	var p := end-Vector2(234,0)
	var rect := Rect2(p,Vector2(234,164))
	h.zones.Nose=rect
	var col: Color=h.RED if distance<1.5 else h.GOLD if distance<4 else h.LIME
	h.panel(rect,h.INK,9,col)
	if vp: h.draw_texture_rect(vp.get_texture(),Rect2(p+Vector2(5,5),Vector2(224,126)),false)
	for side in [-1,1]:
		h.draw_line(p+Vector2(117+side*30,95),p+Vector2(117+side*13,30),col,2,true)
	h.txt(p+Vector2(10,153),("%s  ~%.1f m"%[label,distance]) if distance<30 else "Front camera",16,col)
	h.txt(p+Vector2(212,154),"×",23,h.SNOW,1)
