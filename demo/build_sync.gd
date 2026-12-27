extends RefCounted

# The plan is authoritative. Track only scalar visual state on each live
# node: plans are deep-copied by the editor and mutated in place by gameplay.
const Sentry=preload("res://demo/sentry.gd")
var created:=0
var removed:=0
var moved:=0
var reused:=0
var faces:=0
var visuals:=0
var elapsed_us:=0
var grid_mode:="idle"
var full_sync:=false
var sequence:=0

func begin(full:bool):
	created=0
	removed=0
	moved=0
	reused=0
	faces=0
	visuals=0
	grid_mode="idle"
	full_sync=full
	sequence+=1

func detach(node:Node):
	node.get_parent().remove_child(node)
	node.queue_free()

func appearance(item)->Array:
	var key:=[item.get("finish",0)]
	match item.k:
		2:key.append(ceili(item.stored.size()/6.))
		3:key.append(item.get("lit",true))
		5:
			for fish in item.stored:
				key.append([fish.kind,fish.cm,fish.get("toxic",false),fish.get("gold",false)])
		11:key.append(item.get("dents",0)>=Sentry.LIMIT)
	return key

func update_visuals(home,node,item):
	var key:=appearance(item)
	if node.get_meta("appearance")==key:return
	# Keep the body, its collision RID, contact shadow and gameplay metadata.
	for child in node.get_children():
		if child is CollisionShape3D or child.has_meta("contact"):continue
		detach(child)
	home.furniture_visuals(node,item)
	node.set_meta("appearance",key)
	visuals+=1

func prune_tanks(home):
	home.tank_fish=home.tank_fish.filter(func(row):return home.is_ancestor_of(row[0]))
	home.tank.streams=home.tank.streams.filter(func(row):return home.is_ancestor_of(row[0]))

# Inventory transfers, switching lights and disabling turrets have a known
# owner and unchanged footprint. No structural scan or path update is needed.
func refresh(home,item):
	if not item or not home.objects.has(item.id):return
	var t:=Time.get_ticks_usec()
	begin(false)
	reused=home.objects.size()
	update_visuals(home,home.objects[item.id],item)
	if item.k==5 and visuals:prune_tanks(home)
	elapsed_us=Time.get_ticks_usec()-t

func update_wall(home,node,room,i:int,other):
	var style:int=home.partition(room,i,other)
	var neighbor_id:int=other.id if other else -1
	var owns:bool=style!=3 and (not other or room.id<other.id)
	var wall=node.get_node_or_null("Wall%d"%i)
	if wall and (not owns or wall.get_meta("style")!=style or wall.get_meta("neighbor")!=neighbor_id):
		detach(wall)
		wall=null
		if not owns:faces+=1
	if not owns:return
	if not wall:
		wall=home.build_wall(node,room,i,other,style)
		faces+=1
	var worn:bool=room.scratched and (not room.has("wear") or room.wear.get(i,0)>0)
	if worn or (room.get("claw",-1)==i and not home.g.s.taught):
		if not wall.has_meta("scuffed"):
			home.scuff(node,i)
			visuals+=1
	elif wall.has_meta("scuffed"):
		detach(wall.get_node("Scuffs"))
		wall.remove_meta("scuffed")
		visuals+=1

func apply(home,full:bool):
	var t:=Time.get_ticks_usec()
	begin(full)
	var live:={}
	var centers:={}
	for item in home.g.s.homes:
		live[item.id]=item
		if item.k==0:centers[item.p]=item
	if full:home.render_drops()
	for id in home.objects.keys():
		var node=home.objects[id]
		if full or not live.has(id) or node.get_meta("kind")!=live[id].k:
			detach(node)
			home.objects.erase(id)
			removed+=1
	for item in home.g.s.homes:
		var node=home.objects.get(item.id)
		var fresh:bool=node==null
		if fresh:
			node=home.solid_node(home,item.id)
			node.set_meta("kind",item.k)
			home.objects[item.id]=node
			created+=1
		else:reused+=1
		var pos:=Vector3(item.p.x,4.017,item.p.y)
		if item.has("support"):pos.y+=home.Placement.TOP
		var angle:int=home.Footprint.degrees(item)
		if fresh or node.position!=pos or node.get_meta("turn")!=angle:
			node.position=pos
			node.scale=Vector3.ONE*home.Placement.factor(item)
			node.rotation.y=deg_to_rad(angle)
			node.set_meta("turn",angle)
			if not fresh:moved+=1
		if item.k==0:
			if fresh:home.cabin(node,item)
			for i in 4:
				update_wall(home,node,item,i,centers.get(item.p+home.side(item,i)*4.))
		elif fresh:
			home.furniture(node,item)
			node.set_meta("appearance",appearance(item))
		else:update_visuals(home,node,item)
	# Detached subtrees are still valid until the end of the frame. Check
	# ancestry now so the next tick cannot animate deleted doors or fish.
	prune_tanks(home)
	home.doors=home.doors.filter(func(d):return home.is_ancestor_of(d.rail))
	for d in home.doors:
		var open:bool=live[d.id].opened.get(d.key,false)
		if d.open!=open:
			d.open=open
			d.countdown=home.AUTO_CLOSE
	home.g.life.routes.sync_home(home,centers,full)
	grid_mode=home.g.life.routes.grid_mode
	elapsed_us=Time.get_ticks_usec()-t
