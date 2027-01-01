extends Node

# Private, user-initiated APK updates for direct distribution only.
const BUILD := "res://update-build.json"
const CONFIG := "user://updates.cfg"
const PART := "user://coach-update.part"
const APK := "user://coach-update.apk"
const MAX_BYTES := 192 * 1024 * 1024
const CHECK_INTERVAL := 86400
const ASSET := "dhaka-release.apk"
const SOURCE := "https://github.com/"
enum Stage { IDLE, CHECK, CURRENT, FOUND, FETCH, VERIFY, READY, ERROR, SETUP, DISABLED, WAITING }

var stage := Stage.IDLE
var opened := false
var repo := ""
var embedded := false
var automatic := true
var checked_at := 0
var local := {}
var latest := {}
var envelope := ""
var message := ""
var request: HTTPRequest
var reader: FileAccess
var hashing: HashingContext
var progress := 0.0
var installer_requested := false
var editor: LineEdit
var hud
var start_delay := 0.25
var startup := false

func startup_check():
	if Engine.has_meta("coach_checked"):
		set_process(false)
		return
	if not automatic or not repo: return
	startup=true
	if stage==Stage.READY:
		prompt_update()
	elif stage in [Stage.IDLE,Stage.FOUND]:
		stage=Stage.IDLE
		set_process(true)

func prompt_update():
	if not startup or not hud: return
	startup=false
	Engine.set_meta("coach_checked",true)
	if stage not in [Stage.READY,Stage.FOUND] or opened: return
	if hud.game:
		var g=hud.game
		if g.radio.opened or g.tickets.opened or g.missions.opened or g.map_open or g.complete:
			g.notify_driver("Update available   /   Pause > Updates",5)
			return
		if not g.paused: g.action("Pause")
	show_panel()
	hud.queue_redraw()

static func normalize(raw:String) -> String:
	var value:=raw.strip_edges().trim_prefix(SOURCE).trim_suffix("/").trim_suffix(".git")
	var rx:=RegEx.create_from_string("^[a-zA-Z0-9-]{1,39}/[a-zA-Z0-9._-]{1,100}$")
	if not rx.search(value) or value.get_slice("/",1) in [".",".."]: return ""
	return value

static func dictionary(raw:String) -> Dictionary:
	var doc:=JSON.new()
	if doc.parse(raw)!=OK or typeof(doc.data)!=TYPE_DICTIONARY: return {}
	return doc.data

static func signed_release(raw:String,build:Dictionary) -> Dictionary:
	if raw.length()>8192 or build.get("key","").is_empty(): return {}
	var outer:=dictionary(raw)
	if typeof(outer.get("payload"))!=TYPE_STRING or typeof(outer.get("signature"))!=TYPE_STRING: return {}
	var body:String=outer.payload
	var sig:String=outer.signature
	if sig.length()<512 or sig.length()%2 or not sig.is_valid_hex_number(): return {}
	var key:=CryptoKey.new()
	if key.load_from_string(build.key,true)!=OK: return {}
	if not Crypto.new().verify(HashingContext.HASH_SHA256,body.sha256_buffer(),sig.hex_decode(),key): return {}
	var m:=dictionary(body)
	if m.get("package")!=build.package or m.get("abi")!="arm64-v8a": return {}
	for field in ["code","size"]:
		if typeof(m.get(field)) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(m[field]) or floor(m[field])!=m[field]: return {}
	if m.size<=0 or m.size>MAX_BYTES or m.code<=0 or m.code>2100000000: return {}
	if typeof(m.get("version"))!=TYPE_STRING or typeof(m.get("sha256"))!=TYPE_STRING: return {}
	if not RegEx.create_from_string("^[0-9]+[.][0-9]+[.][0-9]+$").search(m.version) or m.version.length()>24: return {}
	if m.sha256.length()!=64 or not m.sha256.is_valid_hex_number(): return {}
	return m

func setup(control):
	hud=control
	set_process(false)
	if FileAccess.file_exists(BUILD): local=dictionary(FileAccess.get_file_as_string(BUILD))
	if local.get("key","").is_empty():
		stage=Stage.DISABLED
		return
	var cfg:=ConfigFile.new()
	if FileAccess.file_exists(CONFIG): cfg.load(CONFIG)
	repo=normalize(local.repo)
	embedded=not repo.is_empty()
	var saved_repo:=normalize(str(cfg.get_value("channel","repo","")))
	if not embedded: repo=saved_repo
	automatic=cfg.get_value("channel","auto",true)==true
	checked_at=int(cfg.get_value("channel","last",0)) if repo==saved_repo else 0
	discard(PART)
	envelope=str(cfg.get_value("channel","pending","")) if repo==saved_repo else ""
	if FileAccess.file_exists(APK):
		latest=signed_release(envelope,local)
		if not latest.is_empty() and latest.code>local.code:
			stage=Stage.READY
			return
		discard(APK)
		envelope=""
		latest={}
		persist()
	if not repo and not embedded:
		stage=Stage.SETUP
	elif automatic and due():
		set_process(true)
	elif envelope:
		latest=signed_release(envelope,local)
		if not latest.is_empty() and latest.code>local.code:
			stage=Stage.FOUND

func due() -> bool:
	var now:=int(Time.get_unix_time_from_system())
	return now<checked_at or now-checked_at>=CHECK_INTERVAL

func persist() -> bool:
	var cfg:=ConfigFile.new()
	cfg.set_value("channel","repo",repo)
	cfg.set_value("channel","auto",automatic)
	cfg.set_value("channel","last",checked_at)
	cfg.set_value("channel","pending",envelope if stage in [Stage.READY,Stage.FOUND] else "")
	return cfg.save(CONFIG)==OK

func discard(path:String):
	if FileAccess.file_exists(path): DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

func _process(dt:float):
	if stage==Stage.VERIFY:
		verify_step()
	elif stage==Stage.FETCH and request:
		progress=clampf(float(request.get_downloaded_bytes())/latest.size,0,1)
	elif stage==Stage.IDLE and automatic and repo and (startup or due()):
		start_delay-=dt
		if start_delay<=0: check()
	else:
		set_process(false)

func feed_url() -> String:
	return SOURCE+repo+"/releases/latest/download/coach-update.json"

func asset_url() -> String:
	return SOURCE+repo+"/releases/download/v"+latest.version+"/"+ASSET

func check():
	if stage==Stage.DISABLED or busy() or repo.is_empty() or stage==Stage.READY: return
	latest={}
	message=""
	# Rate-limit startup checks even when offline or before publication.
	checked_at=int(Time.get_unix_time_from_system())
	persist()
	stage=Stage.CHECK
	begin_request(feed_url(),false)

func fetch():
	if stage!=Stage.FOUND: return
	var space:=DirAccess.open("user://").get_space_left()
	if space>0 and space<int(latest.size)*2+16*1024*1024:
		fail("Not enough free storage. Free space and try again.")
		return
	discard(PART)
	stage=Stage.FETCH
	progress=0
	set_process(true)
	begin_request(asset_url(),true)

func begin_request(url:String,file:bool):
	request=HTTPRequest.new()
	add_child(request)
	request.use_threads=true
	request.accept_gzip=false
	request.body_size_limit=int(latest.size) if file else 8192
	request.timeout=600.0 if file else 20.0
	request.max_redirects=5
	if file: request.download_file=PART
	request.request_completed.connect(received.bind(request))
	if request.request(url,["User-Agent: DhakaCityCoach/"+local.version,"Accept: application/octet-stream","Cache-Control: no-cache"])!=OK:
		fail("Could not connect. Check your internet and try again.")

func received(result:int,status:int,_headers:PackedStringArray,body:PackedByteArray,source:HTTPRequest):
	if request!=source: return
	request.queue_free()
	request=null
	if result!=HTTPRequest.RESULT_SUCCESS or status!=200:
		if status==404 and stage==Stage.CHECK:
			stage=Stage.WAITING
			message="No public update feed found. You can keep playing offline."
		elif status==404: fail("APK missing from this release. Try again later.")
		elif status==429 or status==403: fail("GitHub is busy or access is restricted. Retry later.")
		else: fail("Transfer failed. Check your connection and try again.")
		return
	if stage==Stage.FETCH:
		start_verify(false)
		return
	if stage!=Stage.CHECK: return
	accept_manifest(body.get_string_from_utf8())

func accept_manifest(raw:String):
	latest=signed_release(raw,local)
	if latest.is_empty():
		fail("This release could not be verified. Download blocked.")
		return
	envelope=raw
	checked_at=int(Time.get_unix_time_from_system())
	stage=Stage.FOUND if latest.code>local.code else Stage.CURRENT
	if not persist(): message="Settings could not be saved on this phone."
	if startup: prompt_update()
	elif stage==Stage.FOUND and not opened and hud and hud.game and not hud.game.paused:
		hud.game.notify_driver("Update v%s available   /   Pause > Update ready"%latest.version,4)

func start_verify(install:bool):
	var path:=APK if install else PART
	reader=FileAccess.open(path,FileAccess.READ)
	installer_requested=install
	if not reader or reader.get_length()!=int(latest.size):
		fail("File size mismatch. Please download the update again.")
		return
	hashing=HashingContext.new()
	hashing.start(HashingContext.HASH_SHA256)
	stage=Stage.VERIFY
	progress=0.0
	set_process(true)

func verify_step():
	# Stream the digest over several frames so large APKs stay out of RAM.
	var count:=mini(1024*1024,reader.get_length()-reader.get_position())
	if count>0:
		var chunk:=reader.get_buffer(count)
		if chunk.size()!=count or hashing.update(chunk)!=OK:
			fail("Unable to read the update file.")
			return
		progress=float(reader.get_position())/latest.size
		return
	reader.close()
	reader=null
	var digest:=hashing.finish().hex_encode()
	hashing=null
	if digest!=latest.sha256:
		fail("File verification failed. The download was removed.")
		return
	if installer_requested:
		installer_requested=false
		stage=Stage.READY
		offer_install()
		return
	if DirAccess.rename_absolute(ProjectSettings.globalize_path(PART),ProjectSettings.globalize_path(APK))!=OK:
		fail("Could not save the verified update.")
		return
	stage=Stage.READY
	message=""
	if not persist(): message="Install now. This download may not survive a restart."

func offer_install():
	if not opened or not OS.has_feature("android"):
		message="Ready to install on Android."
		return
	var game=hud.game
	if game and game.checkpoint.enabled and not game.checkpoint.hold and not game.complete and not game.checkpoint.save(game):
		message="Trip save failed. Free space and try Install again."
		return
	# GodotIO.openURI shares a FileProvider content URI with read-only access.
	# Android owns the install prompt and verifies the installed signing identity.
	if OS.shell_open(ProjectSettings.globalize_path(APK))!=OK:
		message="Android could not open its installer. Try Install again."
	else:
		message="If Android asks for permission, return here and tap Install."

func busy() -> bool:
	return stage in [Stage.CHECK,Stage.FETCH,Stage.VERIFY]

func stop_transfer():
	if request:
		request.cancel_request()
		request.queue_free()
		request=null
	if reader:
		reader.close()
		reader=null
	hashing=null
	discard(PART)
	installer_requested=false

func fail(reason:String):
	var bad_cache:=installer_requested
	stop_transfer()
	if bad_cache:
		discard(APK)
		envelope=""
	stage=Stage.ERROR
	message=reason

func _exit_tree():
	if request: request.cancel_request()
	if reader: reader.close()

func label() -> String:
	return "Install update" if stage==Stage.READY else "Update ready" if stage==Stage.FOUND else "Updates"

func show_panel():
	opened=true
	if stage==Stage.SETUP: edit_source()
	elif stage==Stage.IDLE: check()

func edit_source():
	if embedded or busy() or stage in [Stage.DISABLED,Stage.READY]: return
	stage=Stage.SETUP
	message=""
	if not editor:
		editor=LineEdit.new()
		editor.placeholder_text="owner/repository"
		editor.max_length=200
		editor.virtual_keyboard_type=LineEdit.KEYBOARD_TYPE_URL
		editor.add_theme_font_override("font",hud.FONT)
		editor.add_theme_font_size_override("font_size",22)
		editor.add_theme_color_override("font_color",hud.SNOW)
		editor.add_theme_color_override("font_placeholder_color",hud.MUTED)
		editor.clear_button_enabled=true
		editor.text_submitted.connect(func(_value): handle("LinkRepo"))
		hud.add_child(editor)
	editor.text=repo
	editor.show()

func hide_input():
	if editor:
		editor.release_focus()
		editor.hide()
		if DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD): DisplayServer.virtual_keyboard_hide()

func handle(key:String):
	if key in ["Pause","UpdateBack"]:
		hide_input()
		if stage==Stage.SETUP and repo: stage=Stage.IDLE
		opened=false
		if installer_requested:
			stop_transfer()
			stage=Stage.READY
		return
	match key:
		"LinkRepo":
			if stage!=Stage.SETUP or not editor: return
			var name:=normalize(editor.text)
			if name.is_empty():
				message="Enter a public GitHub repository, for example owner/repo."
				return
			repo=name
			checked_at=0
			hide_input()
			stage=Stage.IDLE
			persist()
			check()
		"EditRepo": edit_source()
		"CheckNow": check()
		"GetUpdate": fetch()
		"AutoUpdates":
			automatic=not automatic
			persist()
		"InstallUpdate":
			if stage==Stage.READY: start_verify(true)
		"RemoveUpdate":
			if stage==Stage.READY:
				discard(APK)
				message=""
				stage=Stage.FOUND
				persist()
		"StopUpdate":
			if busy():
				var was_install:=installer_requested
				stop_transfer()
				stage=Stage.READY if was_install else Stage.IDLE if latest.is_empty() else Stage.FOUND
				# Do not immediately retry a cancelled automatic check.
				if stage==Stage.IDLE: set_process(false)

func render(h):
	h.draw_rect(Rect2(Vector2.ZERO,h.ws),Color("03101dcc"))
	var p:Vector2=(h.ws-Vector2(780,470))*0.5
	if stage==Stage.SETUP: p.y=34
	h.panel(Rect2(p,Vector2(780,470)),Color("0c1d2cfb"),25,h.LINE)
	h.txt(p+Vector2(36,52),"Game updates",31)
	h.button("UpdateBack",Rect2(p+Vector2(594,15),Vector2(150,52)),"Later" if stage in [Stage.READY,Stage.FOUND] else "Back")
	h.txt(p+Vector2(38,89),"DHAKA CITY COACH    /    "+("v"+local.version if local else "EDITOR")+"    /    ANDROID  ARM64",15,h.LIME)
	h.draw_line(p+Vector2(36,108),p+Vector2(744,108),h.LINE,2)
	if stage==Stage.SETUP:
		h.txt(p+Vector2(36,151),"Connect GitHub Releases",25)
		h.txt(p+Vector2(37,187),"Paste the publisher’s public repository link or enter owner/repo once.",18,h.MUTED)
		if editor:
			editor.position=p+Vector2(36,210)
			editor.size=Vector2(482,56)
		h.button("LinkRepo",Rect2(p+Vector2(533,210),Vector2(211,56)),"Save and check",true)
		h.txt(p+Vector2(37,307),message if message else "No login, password or token needed.",18,h.GOLD if message else h.MUTED)
		h.txt(p+Vector2(37,360),"The game checks for releases at startup, at most once a day.",17,h.MUTED)
		h.txt(p+Vector2(37,395),"Downloads and installation start only when you choose.",17,h.MUTED)
		return
	if stage==Stage.DISABLED:
		h.txt(p+Vector2(38,177),"Updates require a signed release build.",24,h.GOLD)
		h.txt(p+Vector2(38,222),"The game is still available offline.",18,h.MUTED)
		return
	var titles:=["Check for updates","Checking GitHub…","You’re up to date","New version available","Downloading update","Verifying file","Ready to install","Update unavailable"]
	h.txt(p+Vector2(36,158),"Waiting for a release" if stage==Stage.WAITING else titles[stage],28,h.LIME if stage in [Stage.FOUND,Stage.READY] else h.SNOW)
	var info:="Play offline anytime. Only updates use your connection."
	if stage in [Stage.FOUND,Stage.READY,Stage.FETCH,Stage.VERIFY]:
		info="Version %s    •    %.1f MB    •    Signed release"%[latest.version,latest.size/1e6]
	if message: info=message
	h.txt(p+Vector2(37,198),info,18,h.GOLD if stage==Stage.ERROR else h.MUTED)
	if stage==Stage.WAITING:
		h.txt(p+Vector2(37,243),"After the publisher uploads a release, tap Check now.",17,h.MUTED)
	if stage in [Stage.FETCH,Stage.VERIFY]:
		h.panel(Rect2(p+Vector2(38,235),Vector2(602,10)),h.LINE,5)
		if progress>0: h.panel(Rect2(p+Vector2(38,235),Vector2(602*progress,10)),h.LIME,5)
		h.txt(p+Vector2(740,248),"%d%%"%roundi(100*progress),20,h.LIME,2)
	elif stage==Stage.READY:
		h.txt(p+Vector2(37,243),"Your trip will be saved. Confirm the update in Android.",17,h.MUTED)
	elif stage==Stage.FOUND:
		h.txt(p+Vector2(37,243),"Tap Download to update or Later to continue playing.",17,h.MUTED)
	if busy():
		h.button("StopUpdate",Rect2(p+Vector2(36,276),Vector2(225,58)),"Cancel")
	elif stage==Stage.FOUND:
		h.button("GetUpdate",Rect2(p+Vector2(36,276),Vector2(225,58)),"Download",true)
	elif stage==Stage.READY:
		h.button("InstallUpdate",Rect2(p+Vector2(36,276),Vector2(225,58)),"Install",true)
		h.button("RemoveUpdate",Rect2(p+Vector2(278,276),Vector2(197,58)),"Delete file")
	else:
		h.button("CheckNow",Rect2(p+Vector2(36,276),Vector2(225,58)),"Check now",true)
	h.button("AutoUpdates",Rect2(p+Vector2(496,276),Vector2(248,58)),"At launch   /   "+("ON" if automatic else "OFF"),automatic)
	h.draw_line(p+Vector2(36,363),p+Vector2(744,363),h.LINE,2)
	var channel:String=repo if repo.length()<=46 else repo.left(43)+"…"
	h.txt(p+Vector2(37,399),"GITHUB RELEASES",14,h.LIME)
	h.txt(p+Vector2(37,431),channel,19)
	if not embedded and not busy() and stage!=Stage.READY:
		h.button("EditRepo",Rect2(p+Vector2(558,385),Vector2(186,54)),"Change source")
