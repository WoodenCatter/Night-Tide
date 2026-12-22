extends RefCounted

# The movement barriers and path search share the exact same wall segments.
# A raid locks construction, so only a collapsed cabin needs a new grid.
var barriers:Array[Rect2]=[]
var breached:=false
var grid:=AStarGrid2D.new()
const SCALE:=4.
const HALF:=Vector2(.125,.125)

func rebuild(home):
	breached=false
	barriers.clear()
	for it in home.g.s.homes:
		if it.k!=0:
			barriers.append(home.rect(it).grow(.27))
			continue
		for i in 4:
			var other=home.neighbor(it,i,home.g.s.homes)
			if other and it.id>other.id:continue
			if home.wall_at(it,i,home.g.s.homes)==3:
				if not other:breached=true
				continue
			var normal:Vector2=home.side(it,i)
			var half:=normal.abs()*.35+normal.orthogonal().abs()*2.32
			barriers.append(Rect2(it.p+normal*2.-half,half*2.))
	if not breached:return
	build_grid(Rect2i(-164,-164,328,328))

func build_grid(area:Rect2i):
	grid.region=area
	grid.cell_size=Vector2.ONE/SCALE
	grid.offset=HALF
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	grid.fill_solid_region(grid.region,false)
	for rect in barriers:
		var start:=Vector2i(((rect.position-HALF)*SCALE).ceil())
		var end:=Vector2i(((rect.end-HALF)*SCALE).ceil())
		grid.fill_solid_region(Rect2i(start,end-start),true)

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
