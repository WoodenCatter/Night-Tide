extends RefCounted

# The movement barriers and path search share the exact same wall segments.
# Only the home lot is mutable. Outer islands still provide static barriers.
var barriers:Array[Rect2]=[]
var oblique:=[]
var facades:={}
var home_bounds:Rect2
var indexed_home:=false
var planner=preload("res://demo/shore_route.gd").new()
var breached:=false
var grid:=AStarGrid2D.new()
const SCALE:=4.
const HALF:=Vector2(.125,.125)

const LOT_GRID:=Rect2i(-164,-164,328,328)
var occupied:={} # world-space Rect2 -> rasterized Rect2i
var changed_shapes:=0
var grid_mode:="idle"
const Flow=preload("res://demo/shore_flow.gd")
const QUOTA:=840
const MAX_FIELDS:=5
var raster_ready:=false
var exits:={} # opening center -> owner, normal, closed footprint
var fields:={}
var stencil:=PackedInt32Array()
var quota:=QUOTA
var fallbacks:=0
var created:=0
var hits:=0
var requests:=0
var expanded:=0
var samples:=0
var total_hits:=0
var total_requests:=0
var revision:=0

func invalidate():
	fields.clear()
	stencil.clear()
	revision+=1

func begin_tick():
	planner.begin_tick()
	quota=QUOTA
	fallbacks=0
	created=0
	expanded=0
	hits=0
	requests=0

func prepare():
	if not raster_ready:build_grid(LOT_GRID,true)
	if not stencil.is_empty():return
	var r:=grid.region
	var w:=r.size.x+2
	stencil.resize(w*(r.size.y+2))
	stencil.fill(0)
	for x in w:
		stencil[x]=-1
		stencil[stencil.size()-1-x]=-1
	for y in range(1,r.size.y+1):
		stencil[y*w]=-1
		stencil[y*w+w-1]=-1
	var blocks:Array=occupied.values()
	if blocks.is_empty():
		for wall in barriers:blocks.append(raster(wall))
	for block in blocks:
		var area:Rect2i=block.intersection(r)
		for y in range(area.position.y,area.end.y):
			var base:=(y-r.position.y+1)*w+1-r.position.x
			for x in range(area.position.x,area.end.x):stencil[base+x]=-1

# Segment vs box by the separating axis theorem. The envelope accounts
# for X and Z. Only the segment normal remains. No distance-based samples.
func direct(p:Vector2,goal:Vector2)->bool:
	var delta:=goal-p
	if delta.is_zero_approx():return clear(goal)
	var envelope:=Rect2(p.min(goal),delta.abs())
	var normal:=delta.orthogonal()
	var extent:=normal.abs()*.5
	for box in barriers:
		if not box.intersects(envelope,true):continue
		# As with Rect2.has_point, the maximum edges are outside the box.
		if envelope.position.x>=box.end.x or envelope.position.y>=box.end.y:continue
		if absf((box.get_center()-p).dot(normal))<=extent.dot(box.size):return false
	for box in oblique:
		if not box.bounds.intersects(envelope,true):continue
		var offset:Vector2=box.center-(p+goal)*.5
		if absf(offset.dot(box.axis))>=box.half.x+absf(delta.dot(box.axis))*.5:continue
		if absf(offset.dot(box.across))>=box.half.y+absf(delta.dot(box.across))*.5:continue
		if absf(offset.dot(normal))<box.radius(normal):return false
	return true

# Goal tags distinguish the player's trail, island approaches and each
# known entrance. No field may grant knowledge of another entrance.
func shared_next(p:Vector2,goal:Vector2,tag,reach:=.66):
	prepare()
	requests+=1
	total_requests+=1
	var start=nearest(p)
	if start==null:return null
	var flow=fields.get(tag)
	if flow and grid.get_point_position(flow.end).distance_squared_to(goal)>.75*.75:
		fields.erase(tag)
		flow=null
	if not flow:
		# Bound the cost of copying the stencil as well as the BFS work.
		if created>=2 or quota<=0:return null
		var dest=nearest(goal)
		if dest==null:return null
		created+=1
		if fields.size()>=MAX_FIELDS:
			var oldest=fields.keys()[0]
			for k in fields:
				if fields[k].touched<fields[oldest].touched:oldest=k
			fields.erase(oldest)
		var seals:=[]
		if tag is Vector2:
			for pos in exits:
				if pos!=tag:seals.append(exits[pos].seal)
		flow=Flow.new(grid.region,stencil,dest,seals)
		fields[tag]=flow
	samples+=1
	flow.touched=samples
	var idx:int=flow.index(start)
	if flow.parent[idx]>0:
		hits+=1
		total_hits+=1
	var work:int=flow.expand(idx,quota)
	quota-=work
	expanded+=work
	if flow.parent[idx]>0:
		return flow.waypoint(grid,idx,p,goal,reach)
	# Two A* calls at most per tick while the front is catching up.
	# Never bypass a sealed opening with an omniscient A* query.
	if flow.head<flow.tail and fallbacks<2 and not (tag is Vector2 and exits.size()>1):
		fallbacks+=1
		return next(p,goal,minf(.35,reach))
	return null

func sync_home(home,centers:Dictionary,force:bool):
	var next_shapes:={}
	var previous_facades:=facades
	facades={}
	var previous_exits:=exits
	exits={}
	oblique.clear()
	var exposed:=false
	for it in home.g.s.homes:
		if it.has("support"):continue
		if it.k!=0:
			if it.get("fine",0):
				oblique.append(home.Footprint.new(it,home.SIZE[it.k],.27))
			else:next_shapes[home.rect(it).grow(.27)]=true
			continue
		for i in 4:
			var normal:Vector2=home.side(it,i)
			var other=centers.get(it.p+normal*4.)
			if other and it.id>other.id:continue
			if home.partition(it,i,other)==3:
				if not other:
					exposed=true
					var center:Vector2=it.p+normal*2.
					var extent:=normal.abs()*.25+normal.orthogonal().abs()*2.04
					exits[center]={"room":it.id,"normal":normal,"seal":raster(Rect2(center-extent,extent*2.))}
				continue
			var half:=normal.abs()*.35+normal.orthogonal().abs()*2.32
			var shape:=Rect2(it.p+normal*2.-half,half*2.)
			next_shapes[shape]=true
			if not other:
				facades[shape]={"id":it.id,"side":i,"center":shape.get_center(),"normal":normal}
	# Continuous motion uses actual boxes. Grid deltas use one run per
	# occupied row, so empty corners don't block a diagonal passage.
	barriers.assign(next_shapes.keys())
	indexed_home=true
	home_bounds=Rect2()
	for box in barriers:home_bounds=home_bounds.merge(box)
	for box in oblique:home_bounds=home_bounds.merge(box.bounds)
	for shape in oblique:raster_oblique(shape,next_shapes)
	var was_exposed:=breached
	breached=exposed
	grid_mode="idle"
	if force:occupied.clear()
	var removed:Array[Rect2i]=[]
	var added:Array[Rect2i]=[]
	for shape in occupied.keys():
		if not next_shapes.has(shape):
			removed.append(occupied[shape])
			occupied.erase(shape)
	for shape in next_shapes:
		if not occupied.has(shape):
			var cells:=raster(shape)
			occupied[shape]=cells
			added.append(cells)
	changed_shapes=removed.size()+added.size()
	if force or changed_shapes or previous_exits!=exits or previous_facades!=facades:invalidate()
	if not breached:
		if changed_shapes or force:raster_ready=false
		return
	if force or not was_exposed or not raster_ready:
		grid_mode="full"
		build_grid(LOT_GRID,true)
	elif changed_shapes:
		grid_mode="patch"
		# Clear only retired footprints. Repaint intersections so a surviving
		# wall or nearby furniture still blocks overlapping agent margins.
		for area in removed:grid.fill_solid_region(area,false)
		for shape in occupied.values():
			for area in removed:
				if shape.intersects(area):grid.fill_solid_region(shape.intersection(area),true)
		for area in added:grid.fill_solid_region(area,true)

func raster(rect:Rect2)->Rect2i:
	var start:=Vector2i(((rect.position-HALF)*SCALE).ceil())
	var end:=Vector2i(((rect.end-HALF)*SCALE).ceil())
	return Rect2i(start,end-start)

func raster_oblique(shape,shapes:Dictionary):
	var area:=raster(shape.bounds)
	for y in range(area.position.y,area.end.y):
		var first:=area.end.x
		var last:=area.position.x-1
		for x in range(area.position.x,area.end.x):
			if shape.contains(Vector2(x,y)/SCALE+HALF):
				first=mini(first,x)
				last=x
		if last>=first:
			shapes[Rect2(Vector2(first,y)/SCALE,Vector2(last-first+1,1)/SCALE)]=true

func build_grid(area:Rect2i,home_grid:=false):
	invalidate()
	raster_ready=true
	grid.region=area
	grid.cell_size=Vector2.ONE/SCALE
	grid.offset=HALF
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	grid.fill_solid_region(grid.region,false)
	if home_grid:
		for cells in occupied.values():grid.fill_solid_region(cells,true)
	else:
		for rect in barriers:grid.fill_solid_region(raster(rect),true)

func nearest(p:Vector2):
	var center:=Vector2i((p*SCALE).floor())
	if grid.is_in_boundsv(center) and not grid.is_point_solid(center):return center
	var best=null
	var distance:=INF
	for x in range(-2,3):
		for y in range(-2,3):
			var cell:=center+Vector2i(x,y)
			if not grid.is_in_boundsv(cell) or grid.is_point_solid(cell):continue
			var d:=grid.get_point_position(cell).distance_squared_to(p)
			if d<distance:
				distance=d
				best=cell
	return best

func next(p:Vector2,goal:Vector2,lookahead:=.24):
	var start=nearest(p)
	var end=nearest(goal)
	if start==null or end==null:return null
	var route:=grid.get_point_path(start,end)
	if route.is_empty():return null
	for waypoint in route:
		if p.distance_to(waypoint)>lookahead:return waypoint
	return goal

func clear(p:Vector2)->bool:
	if indexed_home and not home_bounds.has_point(p):return true
	for shape in oblique:
		if shape.contains(p):return false
	for obstacle in barriers:
		if obstacle.has_point(p):return false
	return true

func slide(p:Vector2,step:Vector2)->Vector2:
	var dest:=p+step
	if clear(dest):return dest
	if clear(Vector2(p.x,dest.y)):return Vector2(p.x,dest.y)
	if clear(Vector2(dest.x,p.y)):return Vector2(dest.x,p.y)
	return p
