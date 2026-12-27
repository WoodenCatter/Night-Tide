extends RefCounted

# X/Z floor plane. Positive Godot yaw turns +X towards -Z.
# Cardinal objects stay on the Rect2 fast path in LayoutIndex.
var center:Vector2
var axis:Vector2
var across:Vector2
var half:Vector2
var bounds:Rect2

static func degrees(item:Dictionary)->int:
	return item.r*90+item.get("fine",0)

static func set_fine(item:Dictionary,value:int):
	if value:item.fine=value
	else:item.erase("fine")

func _init(item:Dictionary,dimensions:Vector2,pad:=0.):
	center=item.p
	axis=Vector2.RIGHT.rotated(-deg_to_rad(degrees(item)))
	across=Vector2(-axis.y,axis.x)
	half=dimensions*.5+Vector2.ONE*pad
	var extent:=axis.abs()*half.x+across.abs()*half.y
	bounds=Rect2(center-extent,extent*2.)

func contains(p:Vector2,pad:=0.)->bool:
	var offset:=p-center
	return absf(offset.dot(axis))<half.x+pad and absf(offset.dot(across))<half.y+pad

func corners()->PackedVector2Array:
	var u:=axis*half.x
	var v:=across*half.y
	return PackedVector2Array([center-u-v,center+u-v,center+u+v,center-u+v])

func radius(n:Vector2)->float:
	return half.x*absf(n.dot(axis))+half.y*absf(n.dot(across))

# SAT. For a world-aligned box the broad phase already tested X and Z.
# Treat touching edges as legal, allowing a few micrometres of float error.
const EPS:=.000005
func hits_box(box:Rect2)->bool:
	if not bounds.intersects(box):return false
	var delta:=box.get_center()-center
	var h:=box.size*.5
	return absf(delta.dot(axis))+EPS<half.x+h.dot(axis.abs()) and absf(delta.dot(across))+EPS<half.y+h.dot(across.abs())

func hits(other)->bool:
	if not bounds.intersects(other.bounds):return false
	var delta:Vector2=other.center-center
	for n in [axis,across,other.axis,other.across]:
		if absf(delta.dot(n))+EPS>=radius(n)+other.radius(n):return false
	return true

# Clip only when straddling a room boundary. The intersection of two
# convex rectangles is convex, so a triangle fan gives its exact area.
func floor_area(room:Rect2)->float:
	if room.encloses(bounds):return half.x*half.y*4.
	if not hits_box(room):return 0.
	var clip:=PackedVector2Array([room.position,Vector2(room.end.x,room.position.y),room.end,Vector2(room.position.x,room.end.y)])
	var area:=0.
	for polygon in Geometry2D.intersect_polygons(corners(),clip):
		for i in range(2,polygon.size()):
			area+=absf((polygon[i-1]-polygon[0]).cross(polygon[i]-polygon[0]))*.5
	return area
