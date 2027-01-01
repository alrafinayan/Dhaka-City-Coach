extends SceneTree

class TestServer extends "res://scripts/accounts.gd":
	var database:={}
	var reject:=false
	var id:=""
	func configured()->bool:return true
	func request(path:String,method:int,body:Dictionary={},token:="")->Array:
		await get_tree().process_frame
		if path.contains("signup"):return [200,{"id":"pending"}]
		if path.contains("logout"):return [204,null]
		if path.contains("token"):
			if body.get("password")=="bad":return [400,{}]
			id=body.get("email",id)
			return [200,{"user":{"id":id},"access_token":"test","refresh_token":"test"}]
		assert(token=="test")
		if reject:return [0,null]
		if not database.has(id):database[id]={}
		var rows:Dictionary=database[id]
		if method==HTTPClient.METHOD_GET:return [200,rows.values().duplicate(true)]
		var mode:String=body.mode if method==HTTPClient.METHOD_POST else path.split("mode=eq.")[1].split("&")[0]
		if method==HTTPClient.METHOD_PATCH and not path.ends_with("."+str(rows[mode].revision)):return [200,[]]
		if method==HTTPClient.METHOD_POST and rows.has(mode):return [409,null]
		rows[mode]={"player":id,"mode":mode,"revision":body.get("revision",1),"trip":body.trip}
		return [201,[rows[mode]]]

func _initialize():run.call_deferred()

func run():
	var a:=TestServer.new()
	root.add_child(a)
	var alice:="alice%d@example.invalid"%OS.get_process_id()
	await a.authenticate(alice,"password1",true)
	assert(not a.signed_in())
	await a.authenticate(alice,"bad",false)
	assert(not a.signed_in())
	await a.authenticate(alice,"password1",false)
	assert(a.signed_in() and a.trips.is_empty())
	var file:=a.prefix(false)
	a.submit("service",{"fare":21})
	await process_frame
	a.submit("service",{"fare":85})
	a.submit("free",{"fare":0})
	for i in 12:await process_frame
	assert(a.pending.is_empty() and a.database[alice].service.trip.fare==85)
	await a.logout()
	assert(a.access.is_empty() and a.trips.is_empty())
	await a.authenticate("bob@example.invalid","password2",false)
	assert(a.prefix(false)!=file and a.trips.is_empty())
	await a.logout()
	await a.authenticate(alice,"password1",false)
	assert(a.trips.service.fare==85 and a.trips.free.fare==0)
	a.database[alice].service.revision+=1
	a.database[alice].service.trip={"fare":23}
	a.submit("service",{"fare":99})
	for i in 5:await process_frame
	assert(a.conflict)
	await a.resolve(false)
	assert(not a.conflict and a.trips.service.fare==23)
	a.reject=true
	a.submit("service",{"fare":92})
	for i in 5:await process_frame
	assert(not a.pending.is_empty())
	await a.logout()
	a.reject=false
	await a.authenticate(alice,"password1",false)
	for i in 8:await process_frame
	assert(a.database[alice].service.trip.fare==92)
	await a.logout()
	print("ACCOUNT SYNC PASSED")
	quit()
