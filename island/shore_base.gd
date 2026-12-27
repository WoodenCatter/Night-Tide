extends Node3D

const Parts=preload("res://island/parts.gd")
const Regions=preload("res://island/regions.gd")
const DOCKS:=Regions.DOCKS
const INK:="253248"
const GOLD:="ffb85e"
var rng:=RandomNumberGenerator.new()
var lamps:Array[OmniLight3D]=[]
var routes=preload("res://demo/breach_paths.gd").new()
var port:int
var center:Vector2
var dock:Vector2

func _init(which:=1):
	port=which
	center=Regions.CENTERS[port]
	dock=DOCKS[port]
	position=Vector3(center.x,0.,center.y)

func ground_at(p:Vector2)->float:
	return Regions.bed(port,p)

func landing(west:bool,lane:float)->Vector2:
	var site:Vector2=Regions.SITES[port][2 if west else 3][0]
	var p:=Vector2(site.x+lane,dock.y+2.)
	while ground_at(p)<-.48 and p.y<dock.y+13.:p.y+=.25
	return p

func walk_point(p:Vector2,h:float)->Vector3:
	var ground:=maxf(-.49,ground_at(p))
	if absf(p.x-dock.x)<1.34 and p.y>=dock.y-1. and p.y<=dock.y+13.:ground=maxf(.83,ground)
	return Vector3(p.x,ground+h,p.y)

func path_to(p:Vector2,goal:Vector2,shared:=false):
	# Approach the deck from the inland end. A walker cannot step
	# directly from the sea onto the side of the pier.
	var anchor:=Vector2(dock.x,dock.y+12.55)
	var here:=on_deck(p)
	var there:=on_deck(goal)
	if here and there:return goal
	if here and not there:return anchor
	if there and not here and p.distance_to(anchor)>.65:goal=anchor
	if shared:return routes.shared_next(p,goal,&"pier",.74)
	return routes.next(p,goal,.74)

func on_deck(p:Vector2)->bool:
	return absf(p.x-dock.x)<1.34 and p.y<dock.y+11.95 and p.y>=dock.y-1.


func solid(pos:Vector3,d:Vector3):
	if d.y>1.:
		var size:=Vector2(d.x,d.z)
		routes.barriers.append(Rect2(center+Vector2(pos.x,pos.z)-size*.5,size).grow(.28))
	var body:=StaticBody3D.new()
	body.position=pos
	var collider:=CollisionShape3D.new()
	var block:=BoxShape3D.new()
	block.size=d
	collider.shape=block
	body.add_child(collider)
	add_child(body)

func light(at:Vector3,tint:String,r:float):
	var lamp:=OmniLight3D.new()
	add_child(lamp)
	lamp.position=at
	lamp.light_color=Color(tint)
	lamp.omni_range=r
	lamps.append(lamp)

func pier(id:int):
	var parts=Parts.new()
	var dir:=1. if id==0 else -1.
	var p:=Vector3(0,.83,DOCKS[id].y-center.y)
	var length:=13. if id==0 else 14.
	var base:=p-Vector3.BACK*dir*(length*.5-1.)
	solid(base-Vector3.UP*.14,Vector3(2.65,.28,length))
	for i in int(length*2):
		var plank:=p+Vector3.BACK*dir*(.75-i*.5)
		parts.box(plank-Vector3.UP*.08,Vector3(2.65,.16,.486),"a66346" if i%3 else "c18655",.014)
		for dx in [-1.13,1.13]:
			parts.box(plank+Vector3(dx,.003,0),Vector3(.12,.022,.475),GOLD if i<6 else "543f43")
	for j in 5:
		for side in [-1.,1.]:
			var post:=p+Vector3(side*1.31,0,dir*(.83-j*2.86))
			parts.tube(post-Vector3.UP*4.,post+Vector3.UP*.22,.128,INK)
			parts.tube(post+Vector3.UP*.22,post+Vector3.UP*.31,.14,Parts.ICE)
			if j not in [0,2]:continue
			if side>0.:continue
			parts.tube(post,post+Vector3.UP*2.4,.068,INK)
			parts.tube(post+Vector3.UP*1.8,post+Vector3.UP*2.31,.124,Parts.ICE)
			parts.tube(post+Vector3.UP*2.31,post+Vector3.UP*2.46,.19,GOLD,.06)
			light(post+Vector3.UP*2.,Parts.ICE,5.)
	parts.finish(self,"Pier")
	var board:=Label3D.new()
	board.text="%02d   /   %s"%[id+1,Regions.EN[id]]
	board.position=p+Vector3(-1.34,1.4,-.19*dir)
	board.rotation.y=PI if id==0 else 0.
	board.double_sided=false
	board.pixel_size=.0038
	board.font_size=52
	board.outline_size=12
	add_child(board)


func finish_routes():
	for offset in [-1.45,1.45]:
		routes.barriers.append(Rect2(dock.x+offset-.18,dock.y-3.,.36,14.8))
	routes.barriers.append(Rect2(dock.x-1.65,dock.y-3.,3.3,1.95))
	routes.build_grid(Rect2i(Vector2i(center*4.)-Vector2i(132,152),Vector2i(264,280)))
