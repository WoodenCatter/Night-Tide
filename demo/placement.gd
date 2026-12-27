extends RefCounted

const Footprint=preload("res://demo/footprint.gd")
const TOP:=.811
const RADIUS:=.48
const MINI:={3:.38,9:.36}

static func factor(item:Dictionary)->float:
	return MINI.get(item.k,1.) if item.has("support") else 1.

static func set_support(item:Dictionary,id:int):
	if id>=0:item.support=id
	else:item.erase("support")

static func fits(home,item,table)->bool:
	if not table or table.k!=home.TABLE or not MINI.has(item.k):return false
	var radius:float=home.dimensions(item).length()*.5
	return item.p.distance_to(table.p)+radius<=RADIUS+.0001

# The first frame can precede the drag index. Subsequent frames reuse
# its spatial buckets, with enough extra margin for the snap distance.
static func nearby(home,point:Vector2,half:Vector2)->Array:
	var index=home.base_index
	if not index or not is_same(index.plan,home.g.s.homes) or index.bounds.size()!=home.g.s.homes.size():
		return home.g.s.homes
	var items:=[]
	for n in index.nearby(Rect2(point-half,half*2.),home.held):
		items.append(index.plan[n])
	return items

# Project the reticle onto the actual height of the round top. Only the
# selected item is transparent to this ray. Walls still block placement.
static func tabletop(home)->int:
	if not home.is_inside_tree():return -1
	var eyes:Node3D=home.g.eyes
	var start:Vector3=eyes.global_position
	var ray:Vector3=-eyes.global_basis.z
	if ray.y>=-.001:return -1
	var distance:float=(4.017+TOP-start.y)/ray.y
	if distance<=0. or distance>home.FURNITURE_REACH:return -1
	var end:=start+ray*distance
	var point:=Vector2(end.x,end.z)
	for table in nearby(home,point,Vector2.ZERO):
		if table.k!=home.TABLE or table.p.distance_to(point)>.50:continue
		var excluded:Array[RID]=[home.g.body.get_rid()]
		if home.held>=0:excluded.append(home.objects[home.held].get_rid())
		var query:=PhysicsRayQueryParameters3D.create(start,end+ray*.02,3,excluded)
		var hit:=eyes.get_world_3d().direct_space_state.intersect_ray(query)
		if hit and hit.collider!=home.objects[table.id]:
			var obstacle=home.find_id(hit.collider.get_meta("serial",-1))
			if not obstacle or obstacle.get("support",-1)!=table.id:return -1
		var limit:float=RADIUS-home.SIZE[home.chosen].length()*.5*MINI[home.chosen]
		var offset:Vector2=point-table.p
		if not home.free_place:offset=offset.snapped(Vector2(.05,.05))
		home.aim=table.p+offset.limit_length(limit)
		return table.id
	return -1

# A loaded table moves as a group. Always transform from the original
# layout, so repeated preview frames never accumulate rotation error.
static func carry(home,plan:Array):
	var table=home.find_id(home.held)
	var delta:int=home.turn*90+home.fine-Footprint.degrees(table)
	for child in plan:
		if child.get("support",-1)!=table.id:continue
		var angle:=posmod(Footprint.degrees(child)+delta,360)
		if delta!=0 or table.p!=home.aim:
			child.p=home.aim+(child.p-table.p).rotated(-deg_to_rad(delta))
		child.r=floori(angle/90.)
		Footprint.set_fine(child,angle%90)

# Prefer flush wall placement. Nearby cabinets can align along their
# shared edge without pulling an object to the other side of a doorway.
static func align(home)->String:
	var half:Vector2=home.rect({"k":home.chosen,"p":home.aim,"r":home.turn,"fine":home.fine}).size*.5
	var snap:=""
	var candidates:=nearby(home,home.aim,half)
	for room in candidates:
		if room.k!=0 or not home.rect(room).has_point(home.aim):continue
		for i in 4:
			var n:Vector2=home.side(room,i)
			var style:int=home.wall_at(room,i,home.g.s.homes)
			if style==3:continue
			var relative:Vector2=home.aim-room.p
			if style==1 and absf(relative.dot(n.orthogonal()))<.70+half.dot(n.orthogonal().abs()):continue
			var gap:=1.83-half.dot(n.abs())-relative.dot(n)
			if gap>=-.18 and gap<=.12:
				home.aim+=n*gap
				snap="贴墙"
		break
	if home.fine!=0:return snap
	var best:=.121
	var target:Vector2=home.aim
	for it in candidates:
		if it.id==home.held or it.k not in [2,4,5,6,10] or it.get("fine",0):continue
		var ext:Vector2=home.rect(it).size*.5
		for n in [Vector2.RIGHT,Vector2.DOWN]:
			var diff:Vector2=home.aim-it.p
			var tangent:Vector2=n.orthogonal()
			var distance:=absf(diff.dot(n))
			var gap:float=(ext+half).dot(n)+.025-distance
			if absf(gap)>=best or absf(diff.dot(tangent))>(ext+half).dot(tangent.abs())-.08:continue
			best=absf(gap)
			target=home.aim+n*signf(diff.dot(n))*gap
			if snap!="贴墙" and absf(diff.dot(tangent))<.105:target-=tangent*diff.dot(tangent)
			snap="并排"
	home.aim=target
	return snap
