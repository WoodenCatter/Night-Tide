extends RefCounted

# Snapshot positional evidence, never a reference to the live player.
const MEMORY:=4.2
const SCAN:=1.35
const WINDOW:=1.35
const RADIUS:=4.2
const SAVED:=["pulse_at","scan_end","scan_yaw","spread_end","spread_start","spread_from","spread_side"]
var bursts:={}
var sampled_at:=-INF
var sampled_player:=Vector2.INF
var sampled_layout:=-1
var sampled_area:=Vector2.ZERO

func reset():
	bursts.clear()
	sampled_at=-INF

static func setup(f):
	f.merge({"pulse_at":0.,"scan_end":0.,"scan_yaw":0.,
		"spread_end":0.,"spread_start":0.,"spread_from":Vector2.ZERO,"spread_side":0.})

func observe(f,life,player:Vector2,visible:bool)->Vector2:
	if visible:
		f.last_seen=player
		f.memory=MEMORY
		f.pulse_at=f.age+MEMORY
		f.scan_end=0.
	elif f.memory<=0. and f.age>=f.pulse_at and f.age>=f.scan_end:
		# The tide provides an intermittent bearing. Inside a cabin it
		# identifies the room, outdoors a 2 m cell, never the hidden path.
		f.pulse_at=f.age+4.+f.phase*.2
		# Share the geometric lookup only among swimmers whose own
		# perception timer is due. This does not update the other memories.
		if sampled_at!=life.raid or sampled_player!=player or sampled_layout!=life.routes.revision:
			sampled_at=life.raid
			sampled_player=player
			sampled_layout=life.routes.revision
			sampled_area=locate(life,player)
		f.last_seen=sampled_area
	return f.last_seen

static func locate(life,player:Vector2)->Vector2:
	var area:=player.snapped(Vector2.ONE*2.)
	if life.g.home.LOT.has_point(player):
		for it in life.g.s.homes:
			if it.k==0 and life.g.home.rect(it).has_point(player):return it.p
		# A coarse cell can land inside a wall or across a narrow fence.
		if not life.routes.direct(player,area):area=player.snapped(Vector2.ONE*.5)
	return area

static func search(f)->Dictionary:
	if f.age<f.scan_end:
		var t:float=1.-(f.scan_end-f.age)/SCAN
		var turn:float=sin(t*TAU)*1.12*signf(cos(f.phase))
		var yaw:float=f.scan_yaw+turn
		return {"kind":"scan","p":f.p+Vector2(sin(yaw),cos(yaw)),"range":1.5}
	if f.memory<=0.:return {}
	if f.p.distance_squared_to(f.last_seen)>.64:
		return {"kind":"investigate","p":f.last_seen,"range":.48}
	f.scan_yaw=f.yaw
	f.scan_end=f.age+SCAN
	f.memory=0.
	f.pulse_at=f.scan_end
	return search(f)

# A second local impact from the same emitter provokes a short fan-out.
# No per-frame all-pairs queries. The reaction belongs to each survivor.
func impact(life,shoot_id:int,source:Vector2,point:Vector2):
	var now:float=life.raid
	var last=bursts.get(shoot_id)
	bursts[shoot_id]={"time":now,"p":point}
	if not last or now-last.time>WINDOW or point.distance_squared_to(last.p)>RADIUS*RADIUS:return
	var axis:=source.direction_to(point)
	if axis.is_zero_approx():return
	for f in life.foes:
		if f.leaving or f.windup>0. or f.p.distance_squared_to(point)>RADIUS*RADIUS:continue
		if f.p.distance_squared_to(source)<2.6*2.6 or not life.routes.direct(f.p,point):continue
		# Keep the first escape side briefly even in crossing beams.
		var changed:bool=source.distance_squared_to(f.spread_from)>4.
		if changed and f.spread_end-f.age>.70:continue
		if f.spread_end<=f.age or changed:
			# Individuals farther from the impact react a little later.
			f.spread_start=f.age+f.p.distance_to(point)*.052
			var offset:float=(f.p-point).dot(axis.orthogonal())
			f.spread_side=signf(offset) if absf(offset)>.18 else (1. if cos(f.phase)>0. else -1.)
		f.spread_from=source
		f.spread_end=f.spread_start+1.45 if f.spread_start>=f.age else f.age+1.45
		f.think=minf(f.think,maxf(0.,f.spread_start-f.age))

static func spread(f,aim:Dictionary,paths)->Dictionary:
	if f.age<f.spread_start or f.spread_end<=f.age or f.leaving or aim.kind not in ["player","turret","trail"]:return aim
	var gap:float=f.p.distance_to(aim.p)
	if gap<2.6 or f.p.distance_squared_to(f.spread_from)<2.6*2.6:return aim
	var forward:Vector2=f.p.direction_to(aim.p)
	var side:Vector2=f.spread_from.direction_to(f.p).orthogonal()*f.spread_side
	# Keep gaining ground, and never step through cover to dodge a hit.
	for width in [1.55,.77]:
		var step:Vector2=f.p+forward*1.8+side*width
		if step.distance_to(aim.p)<gap-.22 and paths.direct(f.p,step):
			return {"kind":"spread","p":step,"range":.18}
	return aim
