extends RefCounted

# Reverse breadth-first integration on the same 25 cm floor raster as A*.
# parent[i] points one step downhill. A one-cell solid rim avoids row wraps.
var origin:Vector2i
var width:int
var parent:=PackedInt32Array()
var queue:=PackedInt32Array()
var head:=0
var tail:=0
var end:Vector2i
var touched:=0
var offsets:PackedInt32Array

func index(cell:Vector2i)->int:
	var local:=cell-origin
	return local.y*width+local.x

func cell(i:int)->Vector2i:
	@warning_ignore("integer_division")
	return origin+Vector2i(i%width,i/width)

func _init(region:Rect2i,blocked:PackedInt32Array,goal:Vector2i,seals:Array):
	end=goal
	origin=region.position-Vector2i.ONE
	width=region.size.x+2
	parent=blocked.duplicate()
	queue.resize(parent.size())
	offsets=PackedInt32Array([-width,-1,1,width])
	for seal in seals:
		var area:Rect2i=seal.intersection(region)
		for y in range(area.position.y,area.end.y):
			for x in range(area.position.x,area.end.x):parent[index(Vector2i(x,y))]=-1
	var id:=index(goal)
	if parent[id]!=0:return
	queue[0]=id
	parent[id]=id
	tail=1

func expand(start:int,quota:int)->int:
	var stop:=head+quota
	var previous:=head
	while head<tail and head<stop and parent[start]==0:
		var current:=queue[head]
		head+=1
		for delta in offsets:
			var n:int=current+delta
			if parent[n]!=0:continue
			parent[n]=current
			queue[tail]=n
			tail+=1
	return head-previous

func waypoint(grid:AStarGrid2D,start:int,p:Vector2,goal:Vector2,reach:float):
	if parent[start]<=0:return null
	# Stop at a bend instead of cutting diagonally through a corner.
	var current:=start
	var step:=parent[start]-start
	if step==0:return goal
	for i in 6:
		var n:=parent[current]
		if n-current!=step:break
		current=n
		if grid.get_point_position(cell(n)).distance_squared_to(p)>=reach*reach:break
	return grid.get_point_position(cell(current))
