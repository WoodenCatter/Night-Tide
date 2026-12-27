extends RefCounted

# Keep the player capsule in the space from which they sat down. It reserves a
# valid place to stand, even if the chair is tucked next to a table or a door.
const SPEED:=20.
const ENTRY:=.56
const EXIT:=.32
const REACH:=2.05
var g
var active:=false
var leaving:=false
var fast:=false
var quiet:=false
var stop_at:=0.
var reason:=""
var elapsed:=0.
var standing:=Vector3.ZERO
var seated:=Vector3.ZERO
var start_angles:=Vector3.ZERO
var facing:=0.
var slot:=0

func setup(game):
	g=game
	standing=g.eyes.position

func sit(item):
	if g.life.raid>=0.:
		g.note("等潮鸣平息后再坐下")
		return
	if g.xy().distance_to(item.p)>REACH:
		g.note("走近木椅再坐下")
		return
	if not g.body.is_on_floor() or absf(g.body.position.y-4.)>.23:
		g.note("先在椅子旁站稳")
		return
	var chair:Node3D=g.home.objects[item.id]
	var destination:=chair.to_global(Vector3(0,1.22,.025))
	var path:=PhysicsRayQueryParameters3D.create(g.eyes.global_position,destination,3,[g.body.get_rid(),chair.get_rid()])
	if g.get_world_3d().direct_space_state.intersect_ray(path):
		g.note("这里被挡住了，换一侧坐下")
		return
	slot=g.hands.current
	g.hands.equip(0,false)
	g.body.velocity=Vector3.ZERO
	start_angles=g.eyes.rotation
	seated=g.body.to_local(destination)
	facing=wrapf(chair.global_rotation.y+PI,-PI,PI)
	g.message_timer=0.
	elapsed=0.
	active=true

func stand():
	if leaving or not active:return
	fast=false
	quiet=false
	leaving=true
	seated=g.eyes.position
	elapsed=0.

func finish(restore:=false):
	if not active:return
	active=false
	leaving=false
	fast=false
	quiet=false
	g.eyes.position=standing
	g.sensor=0.
	if restore and slot>0:g.hands.equip(slot,false)

func look(relative:Vector2):
	if leaving or elapsed<ENTRY:return
	var yaw:float=g.eyes.rotation.y-relative.x*.0022
	g.eyes.rotation.y=facing+clampf(angle_difference(facing,yaw),-1.93,1.93)
	g.eyes.rotation.x=clampf(g.eyes.rotation.x-relative.y*.0022,-1.12,1.18)

func step(dt:float):
	elapsed+=dt
	if leaving:
		g.eyes.position=seated.lerp(standing,smoothstep(0.,EXIT,elapsed))
		if elapsed>=EXIT:finish(true)
	elif elapsed-dt<ENTRY:
		var u:=smoothstep(0.,ENTRY,elapsed)
		g.eyes.position=standing.lerp(seated,u)
		g.eyes.rotation=Vector3(lerp_angle(start_angles.x,-.115,u),lerp_angle(start_angles.y,facing,u),0.)

func next_stop():
	var now:float=g.s.clock
	var base:float=(g.day()-1)*1440.
	stop_at=base+390.
	if stop_at<=now:stop_at+=1440.
	reason="补给机抵达"
	if g.docked():
		stop_at=base+480.
		reason="补给机离开"
	if g.s.get("market_day",0)==g.day() and now<base+540. and base+540.<stop_at:
		stop_at=base+540.
		reason="流浪商人开摊"
	var sunset:=base+1080.
	if sunset>now and sunset<stop_at:
		stop_at=sunset
		reason="日落"
	if g.s.alarm>now and g.s.alarm<stop_at:
		stop_at=g.s.alarm
		reason="闹钟响了"
	var hungry:float=now+maxf(0.,g.s.food-20.)*60./g.life.FOOD_PER_HOUR
	if hungry<stop_at:
		stop_at=hungry
		reason="该吃点东西了"

func begin_wait():
	if leaving:return
	if g.day()==1 or not g.s.taught:
		notice("完成首次补给交易后可以加速等待")
		return
	next_stop()
	if stop_at<=g.s.clock:
		notice(reason)
		return
	fast=true
	g.message_timer=0.

func clock_step(delta:float)->float:
	if not fast:return delta
	var remaining:float=stop_at-g.s.clock
	if remaining>delta*SPEED:return delta*SPEED
	fast=false
	if stop_at==g.s.alarm:g.s.alarm=-1.
	notice(reason)
	return maxf(0.,remaining)

func notice(text:String):
	quiet=false
	g.note(text)
	g.tone(625.,.16)
