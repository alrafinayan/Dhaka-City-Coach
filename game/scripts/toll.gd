extends Node3D

const Batch=preload("res://scripts/mesh.gd")
var PLAZA := 105300.0
var LINE := PLAZA-13.0
const PRICE := 1000
var paid := false
var lift := 0.0
var arms: Array[Node3D]=[]
var lamps: Array[MeshInstance3D]=[]

func _ready():
	visible=false
	for side in [-1,1]:
		var pivot := Node3D.new()
		add_child(pivot)
		pivot.position=Vector3(side*3.64,1.42,0)
		arms.append(pivot)
		var bar := Batch.new()
		for i in 8:
			bar.box(Vector3(-side*(i+0.5)*0.45,0,0),Vector3(0.45,0.21,0.11),Color("ef3023") if i%2 else Color.WHITE)
		bar.finish(pivot,"light")
	for tint in [Color("ff2312"),Color("2aff85")]:
		var lamp := Batch.new()
		for side in [-1,1]:
			lamp.box(Vector3(side*1.8,5.65,6.21),Vector3(0.85,0.28,0.15),tint)
		lamps.append(lamp.finish(self,"light"))

func reset(cleared: bool):
	paid=cleared
	lift=1 if paid else 0
	visible=false

func payable(game) -> bool:
	return game.route.west and not game.route.coast and not paid and game.s>=LINE-12 and game.s<=LINE and absf(game.speed)<0.18

func tick(game,dt: float):
	visible=game.route.west and not game.route.coast and absf(game.s-PLAZA)<260
	if not visible: return
	transform=game.route.pose(PLAZA)
	# Through traffic ahead clears the plaza before the coach is admitted.
	var through := false
	for car in game.traffic.active:
		if car.dir==1 and car.s>game.s and absf(car.s-PLAZA)<20:
			through=true
	lift=move_toward(lift,1.0 if paid or through else 0.0,dt*1.45)
	for pivot in arms:
		pivot.rotation.z=-signf(pivot.position.x)*smoothstep(0,1,lift)*1.47
	lamps[0].visible=not paid or lift<1
	lamps[1].visible=not lamps[0].visible
