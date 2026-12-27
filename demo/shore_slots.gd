extends RefCounted

# Claims are local to a single wave. IDs never own a scene node. Retain a
# place through the strike animation, release it on death or target change.
const Intent=preload("res://demo/shore_intent.gd")
const RING:=7
const FRONT:=preload("res://demo/shore_route.gd").FRONT
var groups:={}
var claims:={}
var version:=-1
var waiting:=0
var crossing:=0

func clear():
	groups.clear()
	claims.clear()
	waiting=0
	crossing=0

func release(id:int):
	if not claims.has(id):return
	var key=claims[id].key
	var group:Dictionary=groups[key]
	group.erase(id)
	if group.is_empty():groups.erase(key)
	claims.erase(id)

func tick(foes:Array,revision:int):
	if version!=revision or foes.size()<3:
		version=revision
		clear()
		return
	var alive:={}
	waiting=0
	crossing=0
	for f in foes:
		if f.leaving:continue
		var id:int=f.node.get_instance_id()
		alive[id]=true
		if f.target.get("kind")=="queue":waiting+=1
		if f.target.has("crossing"):crossing+=1
		if claims.has(id) and f.age>claims[id].until and f.windup<=0.:release(id)
	for id in claims.keys():
		if not alive.has(id):release(id)

func reserve(f,key,spots:Array,center:=Vector2.INF)->int:
	var id:int=f.node.get_instance_id()
	if claims.has(id) and not is_same(claims[id].key,key):release(id)
	if not groups.has(key):groups[key]={}
	var group:Dictionary=groups[key]
	var held:int=group.get(id,-1)
	if held<0 or held>=spots.size() or not spots[held].is_finite() or f.jam>.45:
		var used:=group.values()
		var best:=INF
		held=-1
		for i in spots.size():
			if i in used or not spots[i].is_finite():continue
			var d:float=f.p.distance_squared_to(spots[i])
			# A flanker prefers a free slot beyond the player's shoulder.
			# Score once on acquisition so a turning target does not swap lanes.
			if center.is_finite() and f.style==Intent.FLANKER:
				var side:float=center.direction_to(f.p).dot(center.direction_to(spots[i]))
				d+=side*2.
			if d<best:
				best=d
				held=i
	group[id]=held
	claims[id]={"key":key,"until":f.age+.65}
	return held

func point(kind:String,pos:Vector2)->Dictionary:
	return {"kind":kind,"p":pos,"range":.20 if kind=="flank" else .32}

func line_up(f,paths,center:Vector2,normal:Vector2,key,columns:int)->Dictionary:
	var index:int=0
	for id in groups[key]:
		if id==f.node.get_instance_id():break
		if groups[key][id]<0:index+=1
	var lane:=float(index%columns)-(columns-1)*.5
	var offset:=normal*(2.04+1.31*floorf(float(index)/columns))+normal.orthogonal()*lane*1.26
	var stop:=center+offset
	return point("queue",stop if paths.direct(f.p,stop) else f.p)

func surround(f,aim,paths,center:Vector2)->Dictionary:
	var relative:Vector2=f.p-center
	var gap:=relative.length()
	var spots:=[]
	for i in RING:
		var slot:=center+Vector2.from_angle(i*TAU/RING)*1.30
		spots.append(slot if paths.direct(center,slot) else Vector2.INF)
	var index:=reserve(f,&"player",spots,center)
	var target:Vector2
	if index<0:
		var rank:int=groups[&"player"].keys().find(f.node.get_instance_id())
		var ring:=2.67+floorf(maxi(0,rank-RING)/13.)*1.33
		var direction:=relative.normalized() if gap>.01 else Vector2.RIGHT
		target=center+direction*ring
		return point("queue",target if paths.direct(f.p,target) else f.p)
	target=spots[index]
	if gap<=aim.range and f.p.distance_to(target)<.52:return aim
	# Approach a far-side opening on an arc, never through the player.
	var turn:=angle_difference(relative.angle(),(target-center).angle())
	if absf(turn)>.83:
		var bend:=center+Vector2.from_angle(relative.angle()+signf(turn)*.58)*2.27
		if paths.direct(f.p,bend):return point("flank",bend)
	if paths.direct(f.p,target):return point("flank",target)
	release(f.node.get_instance_id())
	return aim

func wall_front(f,aim,paths,home)->Dictionary:
	var n:Vector2=home.side(aim.item,aim.side)
	var center:Vector2=aim.item.p+n*2.
	if (f.p-center).dot(n)<0.:n=-n
	var key:=Vector3i(aim.item.id,aim.side,1 if n==home.side(aim.item,aim.side) else -1)
	var spots:=[]
	for i in FRONT:
		var contact:=center+n.orthogonal()*(i-1)*1.23
		var stand:=contact+n*.71
		spots.append(stand if paths.direct(f.p,stand) else Vector2.INF)
	var slot:=reserve(f,key,spots)
	if slot<0:
		if spots.count(Vector2.INF)==FRONT:
			release(f.node.get_instance_id())
			return aim
		return line_up(f,paths,center,n,key,FRONT)
	var goal:Vector2=spots[slot]
	if f.p.distance_to(goal)>.42:
		var approach:=point("flank",goal)
		approach.siege=true
		return approach
	aim.p=goal-n*.71
	return aim

func doorway(f,paths,center:Vector2)->Dictionary:
	var n:Vector2=paths.exits[center].normal
	var spots:=[]
	for offset in [-.64,.64]:
		var lane:Vector2=center+n.orthogonal()*offset
		if paths.direct(lane+n*.46,lane-n*.74):spots.append(lane-n*.70)
	if spots.is_empty() and paths.direct(center+n*.46,center-n*.74):spots.append(center-n*.70)
	if spots.is_empty():return {}
	var id:int=f.node.get_instance_id()
	if claims.has(id) and not is_same(claims[id].key,center):release(id)
	if not groups.has(center):groups[center]={}
	# Dictionary insertion order is the arrival order. The next swimmer
	# inherits the opening as soon as the previous one has cleared it.
	var line:Dictionary=groups[center]
	if not line.has(id):line[id]=-1
	claims[id]={"key":center,"until":f.age+.65}
	var rank:=line.keys().find(id)
	if rank>=spots.size():
		line[id]=-1
		return line_up(f,paths,center,n,center,spots.size())
	var slot:Vector2=spots[rank]
	if not paths.direct(f.p,slot):
		release(id)
		return {}
	line[id]=rank
	return {"kind":"enter","p":slot,"range":.12,"crossing":center}

func arrange(f,aim:Dictionary,life)->Dictionary:
	if life.outer_raid or life.foes.size()<3:return aim
	var paths=life.routes
	var id:int=f.node.get_instance_id()
	if aim.kind=="enter" or aim.kind=="player":
		var door:Vector2=f.entry
		if paths.exits.has(door) and f.p.distance_to(door)<3.7:
			var n:Vector2=paths.exits[door].normal
			if (f.p-door).dot(n)>-.35 and (aim.p-door).dot(n)<(f.p-door).dot(n)+.15:
				var lane:=doorway(f,paths,door)
				if lane:return lane
	if aim.kind=="player" and f.p.distance_to(aim.p)<5.3:
		return surround(f,aim,paths,aim.p)
	if aim.kind=="wall" and f.p.distance_to(aim.p)<4.8:
		return wall_front(f,aim,paths,life.g.home)
	release(id)
	return aim
