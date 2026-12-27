extends RefCounted

# An overlay used for planning only. Physical collision and the shared flow
# field keep treating EVERY intact face as solid, even for the siege party.
const Rules=preload("res://demo/raid_rules.gd")
const PLANS_PER_TICK:=3
const FRONT:=3
const SPEED:=2.18
var graph:=AStarGrid2D.new()
var version:=-1
var walls:={}
var searches:=0
var attackers:=0
# Structural edits invalidate the path immediately. A dent only affects
# route cost, so a still-walkable plan checks it at the next review.
var wear_version:=0

const Intent=preload("res://demo/shore_intent.gd")
var weight:=1.

# Reserve the next searches in arrival order. A long queue must not
# compete with periodic cost reviews from actors that already have paths.
var pending:={}
var reserved:={}

func reset():
	pending.clear()
	reserved.clear()

func begin_tick():
	searches=0
	reserved.clear()
	if pending.is_empty():return
	var finished:=[]
	for id in pending:
		var f=pending[id]
		finished.append(id)
		if not is_instance_valid(f.node) or f.node.is_queued_for_deletion() or f.leaving:continue
		if f.target.get("kind")!="wait":continue
		reserved[id]=true
		f.think=0.
		if reserved.size()==PLANS_PER_TICK:break
	for id in finished:pending.erase(id)

func prepare(paths,home,style:int):
	var preference:float=Intent.WALL_COST[style]
	if version!=paths.revision:
		version=paths.revision
		graph.region=paths.grid.region
		graph.cell_size=paths.grid.cell_size
		graph.offset=paths.grid.offset
		graph.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		graph.default_compute_heuristic=AStarGrid2D.HEURISTIC_OCTILE
		graph.default_estimate_heuristic=AStarGrid2D.HEURISTIC_OCTILE
		graph.update()
		graph.fill_solid_region(graph.region,false)
		graph.fill_weight_scale_region(graph.region,1.)
		walls.clear()
		for shape in paths.occupied:
			var area:Rect2i=paths.occupied[shape]
			if not paths.facades.has(shape):
				graph.fill_solid_region(area,true)
				continue
			var face=paths.facades[shape]
			var normal:Vector2=face.normal
			# Keep the corner posts solid. Never tunnel through two adjacent
			# wall ends by taking a single diagonal step.
			var margin:=Vector2i(normal.orthogonal().abs()*3.)
			var portal:=Rect2i(area.position+margin,area.size-2*margin)
			var cap:=margin+area.size*Vector2i(normal.abs())
			graph.fill_solid_region(Rect2i(area.position,cap),true)
			graph.fill_solid_region(Rect2i(area.end-cap,cap),true)
			walls[portal]={"face":face,"damage":-1}
	# A single swimmer cannot assume two helpers. Cap shared effort at
	# the actual number of attack positions on one face.
	var helpers:=clampi(home.g.life.foes.size(),1,FRONT)
	var rooms:={}
	for it in home.g.s.homes:
		if it.k==0:rooms[it.id]=it
	for portal in walls:
		var record=walls[portal]
		var face=record.face
		var room=rooms.get(face.id)
		if not room:continue
		var damage:int=room.get("wear",{}).get(face.side,0)
		if damage==record.damage and attackers==helpers and preference==weight:continue
		record.damage=damage
		# Convert the time spent breaking a wall to equivalent walking
		# distance, divided across the thickness of the rasterized face.
		var blows:=ceili(float(Rules.WALL_HP-damage)/Rules.DAMAGE)
		var seconds:float=Rules.WINDUP+floorf((blows-1.)/helpers)*(Rules.WINDUP+Rules.RECOVERY)
		var thickness:int=mini(portal.size.x,portal.size.y)
		graph.fill_weight_scale_region(portal,1.+seconds*SPEED*paths.SCALE*preference/thickness)
	attackers=helpers
	weight=preference

func compute(f,goal:Vector2,paths,home)->Dictionary:
	searches+=1
	prepare(paths,home,f.style)
	var limit:Vector2=Vector2(paths.grid.region.end)/paths.SCALE-Vector2.ONE
	var start=paths.nearest(f.p.clamp(-limit,limit))
	var end=paths.nearest(goal.clamp(-limit,limit))
	if start==null:return {}
	if end==null:
		# A player standing on a prop can be outside the traversable grid.
		# Project onto the nearest reachable side of its footprint.
		var toward:=goal.direction_to(f.p)
		for angle in [0.,PI/2.,-PI/2.,PI]:
			end=paths.nearest(goal+toward.rotated(angle)*1.15)
			if end!=null:break
	if end==null:return {}
	# Starting in the courtyard avoids flooding the whole outside of a
	# sealed building before finding its easiest point of entry.
	var cells:=graph.get_id_path(end,start)
	if cells.is_empty():return {}
	var points:=PackedVector2Array()
	var plan:={"goal":goal,"version":version,"cursor":0,"expires":f.age+2.5,"wear":wear_version,"helpers":attackers}
	for j in range(cells.size()-1,-1,-1):
		var cell:=cells[j]
		var point:=graph.get_point_position(cell)
		if paths.grid.is_point_solid(cell):
			for portal in walls:
				if not portal.has_point(cell):continue
				var face=walls[portal].face
				var n:Vector2=face.normal
				var near:Vector2=points[points.size()-1] if points.size() else f.p
				var dir:Vector2=n if (near-face.center).dot(n)>0. else -n
				plan.wall=face
				plan.dir=dir
				plan.contact=face.center+n.orthogonal()*(point-face.center).dot(n.orthogonal())
				break
			break
		points.append(point)
	if points.is_empty():return {}
	plan.points=points
	return plan

func route(f,goal:Vector2,paths,home)->Dictionary:
	paths.prepare()
	var plan:Dictionary=f.get("route",{})
	var stale:bool=not plan or plan.version!=paths.revision or plan.goal.distance_squared_to(goal)>1.44
	if not stale and f.age>=plan.expires and not plan.has("blocked"):
		if plan.wear==wear_version and plan.helpers==clampi(home.g.life.foes.size(),1,FRONT):
			plan.expires=f.age+2.5
	if stale or f.age>=plan.expires or f.jam>.6:
		var id:int=f.node.get_instance_id()
		reserved.erase(id)
		if searches+reserved.size()>=PLANS_PER_TICK and stale:
			pending[id]=f
			return {"kind":"wait","p":f.p,"range":.12,"deferred":true}
		if searches+reserved.size()<PLANS_PER_TICK:plan=refresh(f,goal,paths,home)
	if plan.has("blocked"):
		return {"kind":"wait","p":f.p,"range":.1}
	return follow(f,plan,paths,home)

func refresh(f,goal:Vector2,paths,home)->Dictionary:
	var plan:=compute(f,goal,paths,home)
	if not plan:
		# No legal wall or floor route. Hold briefly and try again.
		plan={"goal":goal,"version":version,"expires":f.age+.8,"blocked":true}
	f.route=plan
	f.jam=0.
	return plan

func follow(f,plan:Dictionary,paths,home)->Dictionary:
	if plan.has("wall"):
		var contact:Vector2=plan.contact
		if f.p.distance_to(contact)<2.6 and paths.direct(f.p,contact+plan.dir*.43):
			var item=home.find_id(plan.wall.id)
			if item:
				return {"kind":"wall","item":item,"side":plan.wall.side,"p":contact,"dir":plan.dir,"range":.94}
	var points:PackedVector2Array=plan.points
	# Look ahead only along verified segments. Crossing a cell corner
	# directly is unsafe with the continuous collision margins.
	var best:=-1
	for j in range(mini(plan.cursor+14,points.size()-1),maxi(-1,plan.cursor-2),-1):
		if paths.direct(f.p,points[j]):
			best=j
			break
	if best<0:
		f.route={}
		return {}
	plan.cursor=best
	var p:=points[best]
	if best==points.size()-1 and not plan.has("wall") and f.p.distance_to(p)<.38:
		f.route={}
		return {}
	return {"kind":"detour","p":p,"range":.11,"siege":plan.has("wall")}
