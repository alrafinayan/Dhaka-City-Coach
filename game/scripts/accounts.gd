extends Node

signal changed
var url:=""
var public_key:=""
var access:=""
var refresh:=""
var expires:=0
var player:=""
var address:=""
var busy:=false
var message:=""
var trips:={}
var revisions:={}
var pending:={}
var conflict:=false
var retry_at:=0
const TABLE="/rest/v1/coach_trips"
const MODES=["service","free"]

func _ready():
	var cfg:=ConfigFile.new()
	if cfg.load("res://accounts.cfg")==OK:
		url=str(cfg.get_value("server","url","")).trim_suffix("/")
		public_key=str(cfg.get_value("server","publishable_key",""))
	set_process(false)

func configured()->bool:
	return url.begins_with("https://") and url.ends_with(".supabase.co") and public_key.begins_with("sb_publishable_")

func signed_in()->bool:
	return not player.is_empty()

func prefix(free_drive:bool)->String:
	return "user://online_"+player.sha256_text()+"_"+MODES[int(free_drive)]+"_"

func status()->String:
	if conflict:return "Save conflict"
	if not pending.is_empty():return "Syncing…" if busy else "Unsynced • Retry"
	return "Cloud saved"

func request(path:String,method:int,body:Dictionary={},token:="")->Array:
	var http:=HTTPRequest.new()
	add_child(http)
	http.timeout=14
	http.max_redirects=0
	http.body_size_limit=65536
	var headers:=PackedStringArray(["apikey: "+public_key,"Content-Type: application/json","Prefer: return=representation"])
	if token!="":headers.append("Authorization: Bearer "+token)
	var err:=http.request(url+path,headers,method,"" if body.is_empty() else JSON.stringify(body))
	if err!=OK:
		http.queue_free()
		return [0,null]
	var result=await http.request_completed
	http.queue_free()
	var doc:=JSON.new()
	if result[0]!=HTTPRequest.RESULT_SUCCESS:return [0,null]
	if result[3].size()>0:doc.parse(result[3].get_string_from_utf8())
	return [result[1],doc.data]

func session(data)->bool:
	if not data is Dictionary or not data.get("user") is Dictionary:return false
	if not data.has("access_token") or not data.has("refresh_token"):return false
	if signed_in() and player!=data.user.id:return false
	access=data.access_token
	refresh=data.refresh_token
	expires=Time.get_ticks_msec()+int(data.get("expires_in",3600))*1000-60000
	return true

func finish(text:String):
	busy=false
	message=text
	changed.emit()

func authenticate(email:String,password:String,create:bool):
	if busy or signed_in():return
	if not configured():
		finish("Online accounts are not configured on this build.")
		return
	if not email.contains("@") or password.length()<(8 if create else 1):
		finish("Enter an email and password. New passwords need at least 8 characters.")
		return
	busy=true
	message="Connecting…"
	changed.emit()
	var path:="/auth/v1/signup" if create else "/auth/v1/token?grant_type=password"
	var result:=await request(path,HTTPClient.METHOD_POST,{"email":email,"password":password})
	password=""
	if result[0] not in [200,201]:
		if result[0]==0:finish("Connection failed. Check your internet and try again.")
		elif result[0]==429:finish("Too many attempts. Please wait and retry.")
		else:finish("Check your email and password, or confirm your email first.")
		return
	if not session(result[1]):
		finish("Check your inbox to confirm your account, then sign in." if create else "Sign in failed.")
		return
	var uid:String=result[1].user.id
	var rows:=await request(TABLE+"?select=player,mode,revision,trip",HTTPClient.METHOD_GET,{},access)
	if rows[0]!=200 or not rows[1] is Array:
		clear_session()
		finish("Could not read cloud saves. Sign in again.")
		return
	for row in rows[1]:
		if row.player!=uid or row.mode not in MODES or not row.trip is Dictionary:
			clear_session()
			finish("Invalid cloud save.")
			return
		trips[row.mode]=row.trip
		revisions[row.mode]=int(row.revision)
	player=uid
	address=email
	for mode in MODES:
		var file:=prefix(mode=="free")+"pending.json"
		if not FileAccess.file_exists(file):continue
		var doc:=JSON.new()
		if doc.parse(FileAccess.get_file_as_string(file))!=OK or not doc.data is Dictionary:continue
		var local:Dictionary=doc.data
		if not local.get("trip") is Dictionary:continue
		if int(local.get("revision",-1))==int(revisions.get(mode,0)):
			submit(mode,local.trip)
		elif local.trip!=trips.get(mode):
			conflict=true
			pending[mode]=local.trip
	finish("")

func clear_session():
	player=""
	access=""
	refresh=""
	address=""
	trips.clear()
	pending.clear()
	revisions.clear()
	conflict=false
	retry_at=0
	set_process(false)

func logout():
	if busy:return
	var old:=access
	clear_session()
	busy=true
	changed.emit()
	await request("/auth/v1/logout?scope=local",HTTPClient.METHOD_POST,{},old)
	finish("Signed out on this device.")

func remember(mode:String):
	var path:=prefix(mode=="free")+"pending.json"
	var file:=FileAccess.open(path+".tmp",FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify({"revision":revisions.get(mode,0),"trip":pending[mode]}))
		file.close()
		DirAccess.rename_absolute(ProjectSettings.globalize_path(path+".tmp"),ProjectSettings.globalize_path(path))

func submit(mode:String,trip:Dictionary):
	if not signed_in() or conflict:return
	trips[mode]=trip
	pending[mode]=trip
	remember(mode)
	set_process(true)

func _process(_dt):
	if not busy and not conflict and not pending.is_empty() and Time.get_ticks_msec()>=retry_at:
		upload()

func upload():
	busy=true
	changed.emit()
	if Time.get_ticks_msec()>=expires:
		var auth:=await request("/auth/v1/token?grant_type=refresh_token",HTTPClient.METHOD_POST,{"refresh_token":refresh})
		if auth[0]!=200 or not session(auth[1]):
			retry_at=Time.get_ticks_msec()+30000
			finish("Sync paused. Sign in again to retry.")
			return
	var mode:String=pending.keys()[0]
	var snapshot:Dictionary=pending[mode]
	var version:=int(revisions.get(mode,0))
	var result:Array
	if version==0:
		result=await request(TABLE,HTTPClient.METHOD_POST,{"mode":mode,"trip":snapshot},access)
	else:
		result=await request(TABLE+"?mode=eq."+mode+"&revision=eq."+str(version),HTTPClient.METHOD_PATCH,{"revision":version+1,"trip":snapshot},access)
	if result[0]==409 or (result[0]==200 and result[1]==[]):
		conflict=true
		finish("Another device saved this trip. Choose which copy to keep.")
		return
	if result[0] not in [200,201] or not result[1] is Array or result[1].size()!=1:
		retry_at=Time.get_ticks_msec()+30000
		finish("Waiting for the network. This device has a pending save.")
		return
	revisions[mode]=version+1
	if pending[mode]==snapshot:
		pending.erase(mode)
		DirAccess.remove_absolute(ProjectSettings.globalize_path(prefix(mode=="free")+"pending.json"))
	else:remember(mode)
	set_process(not pending.is_empty())
	finish("")

func resolve(local:bool):
	if busy or not conflict:return
	busy=true
	var rows:=await request(TABLE+"?select=player,mode,revision,trip",HTTPClient.METHOD_GET,{},access)
	if rows[0]!=200 or not rows[1] is Array:
		finish("Could not load cloud saves. Retry.")
		return
	for row in rows[1]:
		if row.player!=player or row.mode not in MODES:continue
		revisions[row.mode]=int(row.revision)
		if pending.has(row.mode) and local:
			trips[row.mode]=pending[row.mode]
			remember(row.mode)
		else:
			trips[row.mode]=row.trip
			pending.erase(row.mode)
			DirAccess.remove_absolute(ProjectSettings.globalize_path(prefix(row.mode=="free")+"pending.json"))
	conflict=false
	set_process(not pending.is_empty())
	finish("")
