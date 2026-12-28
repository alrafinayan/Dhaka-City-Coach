extends SceneTree

func _initialize(): run.call_deferred()

func run():
	var g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.set_process(false)
	for key in ["Dhaka","Chapai","CoxHome"]:
		g.action(key)
		g.action("Tickets")
		assert(not g.tickets.opened)
		g.s=g.route.stops[0].s
		g.reset_bus()
		g.action("Tickets")
		assert(g.paused and g.tickets.opened)
		g.action("Pause")
		assert(not g.paused and not g.bus.door_open and g.fare==0)
		g.action("Tickets")
		g.action("Later")
		g.action("More")
		var total=g.tickets.price(g)*5
		g.action("Issue")
		assert(g.bus.door_open and g.fare==0 and not g.paused)
		for j in 180: g._physics_process(0.025)
		assert(g.passengers==5 and g.next==1 and g.fare==total+10)
		assert(g.tickets.booked["2"]==5 and g.tickets.leaving(g)==0)
		g.next=2
		assert(g.tickets.leaving(g)==5)
		print(key," collected ",total)
	g.queue_free()
	for i in 12: await process_frame
	print("TICKETS PASSED")
	quit()
