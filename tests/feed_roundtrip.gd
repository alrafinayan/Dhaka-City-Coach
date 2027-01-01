extends SceneTree
class Client:
	extends "res://scripts/updates.gd"
	var origin:String
	var installed:=0
	func feed_url() -> String:
		return super.feed_url().replace(SOURCE,origin)
	func asset_url() -> String:
		return super.asset_url().replace(SOURCE,origin)
	func offer_install():
		installed+=1

func _initialize(): run.call_deferred()

func run():
	var args:=OS.get_cmdline_user_args()
	var cfg:=Client.dictionary(FileAccess.get_file_as_string(args[0]))
	var u:=Client.new()
	root.add_child(u)
	u.local=cfg.duplicate()
	u.local.code-=1
	u.origin="http://127.0.0.1:"+args[1]+"/"
	u.repo="missing/feed"
	u.check()
	await settle(u)
	assert(u.stage==Client.Stage.WAITING and not u.due())
	assert(not FileAccess.file_exists(Client.PART))
	print("Missing release handled, automatic check throttled")
	# A fresh launch must prefer the embedded channel over the saved one.
	u.queue_free()
	u=Client.new()
	root.add_child(u)
	u.local=cfg.duplicate()
	u.local.code-=1
	u.origin="http://127.0.0.1:"+args[1]+"/"
	u.local.repo=cfg.repo if cfg.repo else "sample/coach"
	u.setup(null)
	assert(u.embedded and u.repo==u.local.repo and u.stage==Client.Stage.IDLE)
	assert(u.feed_url()==u.origin+u.repo+"/releases/latest/download/coach-update.json")
	print("Embedded repository ",u.repo)
	assert(Client.normalize("https://github.com/sample/coach/")=="sample/coach")
	for bad in ["owner","owner/..","other/domain/path","../app","https://github.com.example/user/repo","user/app#123","x/y?foo","file:///bad"]:
		assert(Client.normalize(bad).is_empty())
	var login=load("res://scripts/hud.gd").new()
	u.hud=login
	u.checked_at=int(Time.get_unix_time_from_system())
	u.startup_check()
	u.start_delay=0
	u._process(0.1)
	await settle(u)
	assert(u.stage==Client.Stage.FOUND and u.opened, u.message)
	u.handle("UpdateBack")
	u.hud=null
	login.free()
	print("Signed startup prompt bypassed same-day throttle")
	var resumed:=Client.new()
	root.add_child(resumed)
	resumed.local=u.local.duplicate()
	resumed.local.repo=""
	resumed.setup(null)
	assert(resumed.stage==Client.Stage.FOUND and resumed.repo==u.repo)
	resumed.queue_free()
	var signed_text:=u.envelope
	var bad:=Client.dictionary(signed_text)
	bad.payload=bad.payload.replace("arm64-v8a","wrong-abi")
	assert(Client.signed_release(JSON.stringify(bad),u.local).is_empty())
	assert(Client.signed_release("{}",u.local).is_empty())
	u.fetch()
	await settle(u)
	assert(u.stage==Client.Stage.READY,u.message)
	var ready:=Client.new()
	root.add_child(ready)
	ready.local=u.local.duplicate()
	ready.local.repo=""
	ready.setup(null)
	assert(ready.stage==Client.Stage.READY and ready.repo==u.repo)
	ready.queue_free()
	print("Update and install prompts survived restart")
	print("Signed feed and redirected APK verified, bytes ",u.latest.size)
	u.handle("InstallUpdate")
	await settle(u)
	assert(u.installed==1 and u.stage==Client.Stage.READY)
	var corrupt:=FileAccess.open(Client.APK,FileAccess.READ_WRITE)
	corrupt.store_8(0)
	corrupt.close()
	u.handle("InstallUpdate")
	await settle(u)
	assert(u.installed==1 and u.stage==Client.Stage.ERROR)
	assert(not FileAccess.file_exists(Client.APK))
	u.local=cfg
	u.accept_manifest(signed_text)
	assert(u.stage==Client.Stage.CURRENT)
	u.local.code+=1
	u.accept_manifest(signed_text)
	assert(u.stage==Client.Stage.CURRENT)
	u.check()
	u.handle("StopUpdate")
	assert(u.stage==Client.Stage.IDLE and u.request==null)
	print("Cancellation, corrupt APK, tampering, same and older releases passed")
	u.queue_free()
	for i in 4: await process_frame
	print("UPDATE ROUNDTRIP PASSED")
	quit()

func settle(u):
	for i in 5000:
		if not u.busy(): return
		await process_frame
	assert(false,"Update timed out")
