extends RefCounted

# The movement barriers and path search share the exact same wall segments.
# Only the home lot is mutable. Outer islands still provide static barriers.
var barriers:Array[Rect2]=[]
var breached:=false
var grid:=AStarGrid2D.new()
const SCALE:=4.
const HALF:=Vector2(.125,.125)

const LOT_GRID:=Rect2i(-164,-164,328,328)
var occupied:={} # world-space Rect2 -> rasterized Rect2i
var changed_shapes:=0
var grid_mode:="idle"

func sync_home(home,centers:Dictionary,force:bool):
	var next_shapes:={}
	var exposed:=false
	for it in home.g.s.homes:
		if it.k!=0:
			next_shapes[home.rect(it).grow(.27)]=true
			continue
		for i in 4:
			var normal:Vector2=home.side(it,i)
			var other=centers.get(it.p+normal*4.)
			if other and it.id>other.id:continue
			if home.partition(it,i,other)==3:
				if not other:exposed=true
				continue
			var half:=normal.abs()*.35+normal.orthogonal().abs()*2.32
			next_shapes[Rect2(it.p+normal*2.-half,half*2.)]=true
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
	if force or changed_shapes:barriers.assign(occupied.keys())
	if not breached:return
	if force or not was_exposed:
		grid_mode="full"
		build_grid(LOT_GRID)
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

func build_grid(area:Rect2i):
	grid.region=area
	grid.cell_size=Vector2.ONE/SCALE
	grid.offset=HALF
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	grid.fill_solid_region(grid.region,false)
	for rect in barriers:grid.fill_solid_region(raster(rect),true)

func nearest(p:Vector2):
	var center:=Vector2i((p*SCALE).floor())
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
	for obstacle in barriers:
		if obstacle.has_point(p):return false
	return true

func slide(p:Vector2,step:Vector2)->Vector2:
	var dest:=p+step
	if clear(dest):return dest
	if clear(Vector2(p.x,dest.y)):return Vector2(p.x,dest.y)
	if clear(Vector2(dest.x,p.y)):return Vector2(dest.x,p.y)
	return p
