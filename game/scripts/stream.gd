extends Node3D

const Route = preload("res://scripts/route.gd")
const Chunk = preload("res://scripts/chunk.gd")
const Batch = preload("res://scripts/mesh.gd")
const Streets=preload("res://scripts/streets.gd")
const Junction=preload("res://scripts/interchange.gd")
var junction:Junction
var level:=1

func set_detail(value:int):
	level=value
	for shell in active.values():
		for item in shell.get_children():
			if item is MultiMeshInstance3D: Streets.quality(item,level,night)

const SURFACES := [
	["asphalt","road",0],["astra","astra",200],["street_walls","street_walls",252],["airport","airport",310],["fronts","dhaka",260],["district","district",284],
	["crops","crops",0],["boards","west",280],["station","station",190],["fixtures","solid",108],["wayfinding","wayfinding",240],["blocks","concrete",0],["terrain","terrain",0],
	["flats","flats",0],["facades","walls",0],["pavement","tiles",0],["trees","trees",0],["palms","palm",0],
	["shops","shops",236],["detail","solid",197],["signs","sign",235],
	["ocean","solid",0],["shade","shadow",191],["leaf_shadow","leaf_shadow",113],["bulbs","light",250],["pools","glow",194]
]
var sea := ShaderMaterial.new()
var route: Route
var active := {}
var pool := []
var tasks := {}
var signals := {}
var walks := {}
var first := 0
var last := 0
var current := -100
var night := false
var pending: Chunk
var work_id := -1
var staging: Node3D
var eco := true
var safe := false
const SAFE_RANGES := {"district":246,"detail":116,"trees":226,"palms":226,"shops":150,"facades":255,"station":147,"leaf_shadow":73,"shade":112,"airport":232,"pavement":210,"bulbs":150,"pools":98}

func set_budget(value: bool):
	if safe==value: return
	safe=value
	for shell in get_children():
		for entry in SURFACES:
			var obj=shell.get_node_or_null(entry[0])
			if obj: obj.visibility_range_end=distance_for(entry)

func distance_for(surface: Array) -> float:
	return SAFE_RANGES.get(surface[0],surface[2]) if safe else surface[2]

func _ready():
	sea.shader=preload("res://scripts/surf.gdshader")
	for i in 5:
		var shell := Node3D.new()
		add_child(shell)
		shell.visible=false
		pool.append(shell)

func release(shell: Node3D):
	shell.visible=false
	for child in shell.get_children():
		# Drop the GPU buffers, retain the small instance and material slots.
		if child is MultiMeshInstance3D: child.multimesh=null
		else: child.mesh=null
		child.visible=false
	pool.append(shell)

func swap_map(map: Route):
	junction=null
	if pending:
		release(staging)
		staging=null
		pending=null
	for shell in active.values(): release(shell)
	active.clear()
	signals.clear()
	walks.clear()
	tasks.clear()
	current=-100
	route=map

func update_window(s: float, instant := false):
	var next := floori(s/Route.SIZE)
	if next==current and not instant:
		return
	current=next
	first=maxi(0,current-1)
	last=mini(floori(route.length/Route.SIZE),current+3)
	for key in active.keys():
		if key<first or key>last:
			release(active[key])
			active.erase(key)
			if junction and floori(junction.site/200)==key: junction=null
			signals.erase(key)
			walks.erase(key)
	if pending and (work_id<first or work_id>last or instant or absi(work_id-current)<=1):
		release(staging)
		pending=null
		staging=null
	tasks.clear()
	for key in range(first,last+1):
		if active.has(key) or (pending and work_id==key):
			continue
		if instant or absi(key-current)<=1:
			var job := Chunk.new()
			job.begin(route,key)
			while not job.advance():
				continue
			var slot: Node3D=pool.pop_back()
			for surface in SURFACES:
				upload(slot,job,surface)
			for i in Streets.TYPES.size(): job.instances.upload(slot,i,level,night)
			attach(key,job,slot)
		else:
			tasks[key]=true

func upload(shell: Node3D, job: Chunk, surface: Array):
	var batch: Batch=job.get(surface[0])
	if batch.verts.is_empty():
		return
	var mesh := batch.finish(shell,route.boards if surface[0]=="boards" else surface[1],distance_for(surface),surface[0])
	# The front and rear cameras use only layer 1. Skip distant decoration
	# and fine clutter that would be sub-pixel in the mirror textures.
	mesh.layers=16 if surface[0] in ["detail","fixtures","shade","signs","airport","bulbs","pools","crops","palms","fronts","shops","station","wayfinding"] else 1
	if surface[0] in ["asphalt","terrain","shade","leaf_shadow","pavement","crops","ocean","pools"]: mesh.layers=32
	if surface[0] in ["bulbs","signs","shops","fronts"]: mesh.layers=64
	if surface[0]=="ocean": mesh.material_override=sea
	job.set(surface[0],null)

func attach(key: int, job: Chunk, shell: Node3D):
	active[key]=shell
	if job.interchange: junction=job.interchange
	signals[key]=[]
	walks[key]=job.crosswalks
	for s in job.signal_points:
		var pair := []
		for i in 2:
			var bulb := Batch.new()
			bulb.frame=route.pose(s,-route.half(s)-0.8-route.verge(s))
			bulb.box(Vector3(0,5.42-i*0.84,0.32),Vector3(0.54,0.54,0.1),Color("ff352a") if i==0 else Color("26ff82"))
			if not route.west:
				bulb.box(Vector3(route.half(s)+0.8,5.89-i*0.84,0.305),Vector3(0.58,0.58,0.1),Color("ff352a") if i==0 else Color("26ff82"))
			pair.append(bulb.finish(shell,"light",150,"Signal%d_%d"%[signals[key].size(),i]))
		signals[key].append([s,pair])
	light_shell(shell)
	shell.visible=true

func advance_pending():
	if not pending:
		if tasks.is_empty(): return
		work_id=tasks.keys()[0]
		tasks.erase(work_id)
		pending=Chunk.new()
		pending.begin(route,work_id)
		staging=pool.pop_back()
	if pending.upload==0:
		var until := Time.get_ticks_usec()+(720 if safe else 950 if eco else 1600)
		for i in 12:
			if pending.advance():
				pending.upload=1
				return
			if Time.get_ticks_usec()>=until: return
		return
	# Limit uploads to one material surface per tick.
	if pending.upload<=SURFACES.size():
		upload(staging,pending,SURFACES[pending.upload-1])
	else:
		pending.instances.upload(staging,pending.upload-1-SURFACES.size(),level,night)
	pending.upload+=1
	if pending.upload>SURFACES.size()+Streets.TYPES.size():
		attach(work_id,pending,staging)
		pending=null
		staging=null

func tick(clock: float):
	advance_pending()
	for key in signals:
		for lamp in signals[key]:
			var red := route.red(lamp[0],clock)
			lamp[1][0].visible=red
			lamp[1][1].visible=not red

func light_shell(shell: Node3D):
	for item in shell.get_children():
		if item is MultiMeshInstance3D: Streets.quality(item,level,night)
	for id in ["bulbs","pools"]:
		var m=shell.get_node_or_null(id)
		if m: m.visible=night and m.mesh!=null

func lighting(on: bool):
	night=on
	for shell in active.values():
		light_shell(shell)
