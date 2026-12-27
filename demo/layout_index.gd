extends RefCounted

# One immutable spatial snapshot per layout. Buckets contain plan offsets,
# never scene nodes. A shared wall still has exactly one owner in the save.
const CELL:=2.0
const CLEARANCE:=.75 # covers corridor, wall thickness and .69 m door clearance
var home
var plan:Array
const Footprint=preload("res://demo/footprint.gd")
var bounds:Array[Rect2]=[]
var angled:={} # Only oblique poses need narrow-phase projection axes.
var buckets:={}
var rooms:={}
var by_id:={}
var sides:={}
var exits:=[]
var edge_count:=0

func _init(owner,items:Array):
	home=owner
	plan=items
	for n in plan.size():
		var item=plan[n]
		by_id[item.id]=n
		if item.k==0:rooms[item.p]=item
		var r:Rect2
		if item.get("fine",0):
			var oriented:=Footprint.new(item,home.dimensions(item))
			angled[item.id]=oriented
			r=oriented.bounds
		else:r=home.rect(item)
		bounds.append(r)
		var area:=cells(r)
		for x in range(area.position.x,area.end.x):
			for y in range(area.position.y,area.end.y):
				var key:=Vector2i(x,y)
				if not buckets.has(key):buckets[key]=[]
				buckets[key].append(n)
	# Invalid previews can stack two rooms at the same center. Keep faces for
	# both IDs until the overlap check rejects the candidate.
	for room in plan:
		if room.k!=0:continue
		var faces:=[]
		for i in 4:
			var axis:Vector2=home.side(room,i)
			var other=rooms.get(room.p+axis*4.)
			var style:int=home.partition(room,i,other)
			var center:Vector2=room.p+axis*2.
			var half:=axis.abs()*.14+axis.orthogonal().abs()*2.
			faces.append({"near":other,"style":style,"wall":Rect2(center-half,half*2.),
				"door":Rect2(center-Vector2(.69,.69),Vector2(1.38,1.38))})
			if style in [1,3]:
				if not other:exits.append(room.id)
				elif room.id<other.id:edge_count+=1
		sides[room.id]=faces

static func cells(r:Rect2)->Rect2i:
	# Floor, including west/south of zero. Conservatively include the far edge.
	var lo:=Vector2i((r.position/CELL).floor())
	var hi:=Vector2i((r.end/CELL).floor())
	return Rect2i(lo,hi-lo+Vector2i.ONE)

func nearby(r:Rect2,skip_id:int)->Array:
	var area:=cells(r.grow(CLEARANCE))
	var found:={}
	for x in range(area.position.x,area.end.x):
		for y in range(area.position.y,area.end.y):
			var bucket=buckets.get(Vector2i(x,y))
			if bucket==null:continue
			for n in bucket:
				if plan[n].id!=skip_id:found[n]=true
	var result:=found.keys()
	result.sort() # same diagnostic priority as the original plan traversal
	return result

func intersects(a,ar:Rect2,b,br:Rect2)->bool:
	if not ar.intersects(br):return false
	if a and b:return a.hits(b)
	if a:return a.hits_box(br)
	if b:return b.hits_box(ar)
	return true

func check_item(a:Dictionary,ar:Rect2,neighbors:Array,changed:int,player:Vector2,moved=null)->String:
	if not home.LOT.encloses(ar):return "越过住宅区边界 · 整个物件都要在白框内"
	if a.has("support"):
		if not by_id.has(a.support) or not home.Placement.fits(home,a,plan[by_id[a.support]]):
			return "请把物品放在圆桌范围内"
	if a.k==0 and not home.g.s.taught:
		for i in 4:
			if a.get("claw",-1)==i and sides[a.id][i].near:return "先到舱外查看爪印，再扩建这一侧"
	# During a drag the index holds the old pose, but the active object
	# comes from a separate candidate. Never reuse its old axes.
	var shape=angled.get(a.id)
	if not by_id.has(a.id) or not is_same(a,plan[by_id[a.id]]):
		shape=Footprint.new(a,home.dimensions(a)) if a.get("fine",0) else null
	var moving:Dictionary=home.moving_ids if moved==null else moved
	if a.id==changed or moving.has(a.id):
		if a.k==0 and ar.grow(.3).has_point(player):return "请站在舱外确认位置"
		if a.k!=0 and (shape.contains(player,.29) if shape else ar.grow(.29).has_point(player)):return "往后退一点，给自己留出空间"
	var covered:=0.
	for n in neighbors:
		var b=plan[n]
		var br:=bounds[n]
		if a.get("support",-1)==b.id or b.get("support",-1)==a.id:continue
		if (a.k==0)==(b.k==0):
			if intersects(shape,ar,angled.get(b.id),br):return "与%s重叠"%home.NAMES[a.k if b.id==changed else b.k]
			if a.k==0 and ar.grow(CLEARANCE).intersects(br):
				var diff:Vector2=(a.p-b.p).abs()
				if diff not in [Vector2(4,0),Vector2(0,4),Vector2(4,4)]:return "对齐舱体或留出走道"
		elif b.k==0:
			if br.intersects(ar):covered+=shape.floor_area(br) if shape else br.intersection(ar).get_area()
			for face in sides[b.id]:
				if face.style==3:continue
				if intersects(shape,ar,null,face.wall):return "家具碰到舱壁，请先挪开"
				if face.style==1 and intersects(shape,ar,null,face.door):return "请让开门口"
	var area:float=shape.half.x*shape.half.y*4. if shape else ar.get_area()
	if covered>.001 and covered+.001<area:return "不能跨过舱体外缘"
	if a.k==home.TURRET and covered>.001:return "炮台需要放在舱外"
	if a.k==1 and covered<.001:return "床需要放在居住舱内"
	return ""

func validate(changed:int,player:Vector2,moved=null)->String:
	for n in plan.size():
		var it=plan[n]
		var why:=check_item(it,bounds[n],nearby(bounds[n],it.id),changed,player,moved)
		if why!="":return why
	if rooms.is_empty():return ""
	if exits.is_empty():return "至少保留一个外门"
	# Multi-source BFS from every exterior opening. A closed door can be
	# opened by the player; enemy navigation and sleep safety use other rules.
	var reached:={}
	var queue:=exits.duplicate()
	for id in queue:reached[id]=true
	var head:=0
	while head<queue.size():
		var id=queue[head]
		head+=1
		for face in sides[id]:
			if not face.near or face.style not in [1,3] or reached.has(face.near.id):continue
			reached[face.near.id]=true
			queue.append(face.near.id)
	if reached.size()<rooms.size():return "有房间没有出口 · 旋转舱门或打通隔墙"
	return ""
