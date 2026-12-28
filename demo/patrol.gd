extends RefCounted

# A resident of one stretch of coast. The stable key is independent of how
# many other fish are visible and never advances the game's random sequence.
const Eco=preload("res://demo/ecology.gd")
const EchoStock=preload("res://demo/echo_stock.gd")
const RETURN_AFTER:=6.
const REACH:=.55
const LEAD:=.86
var key:String
var kind:int
var slot:int
var site_id:int
var mesh:MeshInstance3D
var cm:float
var kg:float
var size_hint:String
var ahead:=Vector2.ZERO
var direction:=Vector2.RIGHT
var last_time:=-100.
var born:=-1.
var taken:=-1.
var cohort:=0
var seed_angle:=0.
var span:=0.
var angle:=0.
var speed:=0.
var bias:=0.
var turns:=0.
var bank:=0.
var last_point:=Vector2.ZERO
var incoming:=false
var rejoin:=Vector3.ZERO
var return_time:=0.
var entry_age:=0.

func _init(site:int,k:int,j:int,model:MeshInstance3D):
	key="%d/%d"%[site,j]
	kind=k
	slot=j
	site_id=site
	mesh=model
	mesh.set_instance_shader_parameter("wild",true)
	# Long runs follow the contour, short excursions cut across it.
	angle=[1.56,.22,.0,1.23,1.48,-.14,.16,.24,1.52,.18,0.08,0.2,-0.35,0.04,1.42,1.55,0.11,0.18,-0.14,-0.21][kind]
	if site==7:angle=-.45
	span=[3.35,4.25,2.48,3.72,3.56,2.68,3.52,3.8,2.6,3.45,2.37,3.4,1.84,3.51,1.08,2.35,2.75,4.76,2.1,3.4][kind]
	if slot==0:span*=.56
	bias=-.48*slot if kind in [Eco.PEBBLE,Eco.LANTERN,Eco.WING] else .13*slot

func refresh(logbook:Dictionary,clock:float,arrival:=0,echo_returns:Dictionary={})->bool:
	var stamp:float=logbook.get(key,-100.)
	if stamp!=taken or cohort!=arrival:
		taken=stamp
		cohort=arrival
		born=taken+(EchoStock.RETURN_MINUTES if kind==Eco.ECHO and taken>=0. else RETURN_AFTER)
		var rng:=RandomNumberGenerator.new()
		rng.seed=hash([key,cohort,"visitor"]) if cohort else hash([key,taken,714])
		var factor:=rng.randf_range(.74,1.36)
		cm=snappedf(Eco.SIZE_CM[kind]*factor,.1)
		kg=Eco.mass(kind,cm,rng.randf_range(.8,1.2))
		size_hint="大型" if factor>=1.16 else ("小型" if factor<.91 else "中型")
		mesh.scale=Vector3.ONE*(cm/69.)
		seed_angle=rng.randf_range(0.,TAU)
		speed=rng.randf_range(.88,1.13)*[.46,.53,.37,.58,.72,.39,.76,.55,.24,.42,0.35,0.62,0.39,0.91,0.23,0.47,0.31,0.77,0.51,0.43][kind]
		turns=rng.randf_range(.12,.22)
		last_time=-100.
	return clock>=born and (kind!=Eco.ECHO or clock>=echo_returns.get(key,0.))

func offset(t:float)->Vector2:
	# Independent slow changes in excursion length, heading and speed keep
	# neighbours from circling the same ellipse. Grazers follow the leaves.
	var tide:=t*turns+seed_angle
	var a:=t*speed+seed_angle+.59*sin(tide)+.16*sin(t*.81+seed_angle)
	if kind==Eco.ORBIT:a+=.18*sin(t*2.22+seed_angle)
	var along:=span*sin(a)*(.84+.16*sin(tide*.71))
	var cross_lane:=.68*cos(a)+.39*sin(tide*1.3)+bias
	if kind==Eco.FAN:
		along+=.104*pow(maxf(0.,sin(t*1.72+seed_angle)),2.)
		cross_lane*=.39
	if kind==Eco.HOOKFOOT:
		along+=.135*sin(t*2.1+seed_angle)
		cross_lane*=.82
	if kind==Eco.WALTZ:
		var phase:=t*TAU/5.58+seed_angle
		var orbit:=phase-.28*sin(phase*3.)
		return Vector2(1.02*cos(orbit),.62*sin(orbit))
	if kind==Eco.SHINGLE:
		cross_lane*=.25
		along*=.8
	if kind==Eco.GLAZE:cross_lane*=.47
	if kind==Eco.ANCHOR:
		var dash:=pow(maxf(0.,sin(t*1.1+seed_angle)),4.)
		along=.28*along+dash*1.63-.55
		cross_lane*=.4
	if kind==Eco.SHUTTLE:cross_lane*=.34
	if kind==Eco.MIRROR:cross_lane=.34*cos(a*2.)+.21*slot
	if kind==Eco.RIVET:cross_lane=.26*sin(t*1.7)+bias
	if kind==Eco.KELP:cross_lane=.48*sin(along*1.85)+.24*cos(a)+.13*slot
	if kind==Eco.ECHO:cross_lane=.68*cross_lane+.39*slot
	return Vector2(along,cross_lane).rotated(angle)

func steer(pos:Vector2,t:float):
	var dt:=t-last_time
	var turn:=0.
	if dt<=0. or dt>.24:
		if dt==0.:return
		direction=(offset(t+.04)-offset(t)).normalized()
	else:
		var velocity:Vector2=(pos-last_point)/dt
		if velocity.length_squared()>.0025:
			turn=clampf(direction.angle_to(velocity),-dt*5.,dt*5.)
			direction=direction.rotated(turn).normalized()
	last_time=t
	last_point=pos
	ahead=pos+direction*LEAD
	bank=lerpf(bank,clampf(turn/maxf(.016,dt)*.054,-.25,.25),clampf(dt*7.,0.,1.))

func on_path(q:Vector2)->bool:
	return distance_squared(q)<REACH*REACH

func estimate()->String:
	return "约%d cm"%maxi(5,roundi(cm/5.)*5)

func distance_squared(q:Vector2)->float:
	var nearest:=Geometry2D.get_closest_point_to_segment(q,last_point,ahead)
	return q.distance_squared_to(nearest)
