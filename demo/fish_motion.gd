extends RefCounted
# A free-swimming fish and a buoyant float share a short, slack leader.
const LEADER:=1.08
const MAX_STEP:=1./90.
var fish:MeshInstance3D
var buoy:MeshInstance3D
var land
var forward:=Vector3.ZERO
var across:=Vector3.ZERO
var velocity:=Vector3.ZERO
var drift:=Vector3.ZERO
var time:=0.
var beat:=0.
var effort:=0.
var yaw:=0.
var bank:=0.
var pressure:=0.
var swim_phase:=0.
var steering:=0.
var mouth:=Vector3.ZERO
var source:=Vector3.ZERO
var cruise:=0.
var approach_dir:=Vector3.ZERO
var inspect_side:=Vector3.ZERO
var first_touch:=0.
var chase:=0.
var hook:=.245

func approach(rod):
	hook=rod.hook_depth()
	fish=rod.catch_models[rod.chosen]
	buoy=rod.float_tip
	land=rod.g.land
	forward=rod.direction
	across=forward.cross(Vector3.UP)
	time=0.
	beat=0.
	effort=0.
	pressure=0.
	swim_phase=rod.chosen*1.37
	steering=0.
	velocity=Vector3.ZERO
	drift=Vector3.ZERO
	bank=0.
	fish.scale=Vector3.ONE*(rod.length_cm/69.)
	fish.set_instance_shader_parameter("wild",rod.resident!=null)
	source=rod.target
	if not rod.resident:source=offshore(rod.target,rod.side_sign)
	fish.position=submerge(source,2.65)
	yaw=heading(rod.target-source)
	fish.rotation=Vector3(0,yaw,0)
	mouth=fish.to_global(Vector3(-.31,0,0))

# Choose a deep approach with a continuously wet route. One ray fan per
# cast, with no physics queries or new meshes in the frame loop.
func offshore(at:Vector3,side:float)->Vector3:
	var best:=at
	var best_score:=-INF
	var reach:=randf_range(6.8,9.8)
	var shift:=randf_range(-.18,.18)
	for n in 18:
		var turn:=shift+side*(n/2+.5)*.345*(1. if n%2==0 else -1.)
		var heading_out:=forward.rotated(Vector3.UP,turn)
		var steps:=ceili(reach/.28)
		for step in range(1,steps+1):
			var distance:=.28*step
			var point:=at+heading_out*distance
			var bed:=floor_at(point)
			if bed>-.13:break
			var score:=distance+minf(-bed,3.)*1.6+heading_out.dot(forward)*1.4
			if score>best_score:
				best=point
				best_score=score
	return best

func begin_search(rod):
	if rod.resident:take_over(rod.resident)
	source=fish.position
	var ray:Vector3=source-rod.target
	ray.y=0.
	approach_dir=ray.normalized() if ray.length()>.12 else forward
	inspect_side=approach_dir.cross(Vector3.UP)*rod.side_sign
	first_touch=rod.nibbles.front()
	cruise=maxf(1.,rod.wait-first_touch-1.9)
	chase=0.

func bait_point(at:Vector3)->Vector3:
	var shift:=across*(.045*sin(time*1.24)+.018*sin(time*2.11))
	return submerge(at+shift,hook+.024*sin(time*3.))

func at_bait(at:Vector3)->bool:
	return mouth.distance_to(bait_point(at))<.35

func search_point(rod,anchor:Vector3)->Vector3:
	var u:=clampf(time/cruise,0.,1.)
	var pool:bool=rod.chosen==rod.Eco.KELP
	var span:=.63 if pool else 1.12
	if rod.chosen in [rod.Eco.FAN,rod.Eco.SHINGLE]:span=.55
	if rod.chosen==rod.Eco.ANCHOR:span=1.47
	# A curved pass, a slow turn towards the scent, then tentative pecks.
	var angle:=.94+sin(time*.96+swim_phase)*.54+(time-cruise)*.54
	if rod.chosen==rod.Eco.WALTZ:angle+=.26*sin(time*TAU/1.86)
	var radius:=span*(.88+.15*cos(time*1.48))
	var oval:Vector3=approach_dir*cos(angle)+inspect_side*sin(angle)
	var around:=anchor+oval*radius
	if floor_at(around)>-.17:around=anchor-oval*radius*.58
	if floor_at(around)>-.13:around=anchor
	var depth:=maxf(.38,hook+.12)+.12*cos(time*1.48)+(.20 if rod.chosen==rod.Eco.PEBBLE else .0)
	var approach:=smoothstep(0.,1.,u)
	if rod.chosen==rod.Eco.ANCHOR:approach=smoothstep(.39,1.,u)
	if rod.chosen==rod.Eco.SHINGLE:depth+=.22
	var route:=source.lerp(around,approach)
	var drift_side:=inspect_side*(.49*sin(time*.91+swim_phase)*sin(PI*u))
	if floor_at(route+drift_side)<-.17:route+=drift_side
	var until_touch:float=rod.wait-(rod.nibbles.front() if not rod.nibbles.is_empty() else 0.)
	var reach:=1.-smoothstep(.0,.94,until_touch)
	# After a test bite, hesitate and turn away before taking again.
	if rod.dip>0.:reach=maxf(reach,smoothstep(.12,.31,rod.dip))
	var near:=bait_point(anchor)+oval*.12
	if floor_at(near)>-.14:near=anchor
	var aim:=route.lerp(near,reach)
	var layer:=lerpf(-source.y,depth,smoothstep(.14,1.,u))
	return submerge(aim,lerpf(layer,hook,reach))

func take_over(resident):
	var wild:MeshInstance3D=resident.mesh
	fish.transform=wild.transform
	yaw=wild.rotation.y
	bank=wild.rotation.x
	beat=wild.get_instance_shader_parameter("beat")
	velocity=Vector3(resident.direction.x,0.,resident.direction.y)*.65
	mouth=fish.to_global(Vector3(-.31,0,0))
	wild.hide()

func floor_at(p:Vector3)->float:
	return land.height(Vector2(p.x,p.z))

func submerge(p:Vector3,depth:float)->Vector3:
	p.y=clampf(-depth,minf(-.085,floor_at(p)+.106),-.08)
	return p

func heading(v:Vector3)->float:
	return atan2(v.z,-v.x)

func swim(rod,delta:float):
	# Limit spring steps on slower machines. Normal play uses one or two per frame.
	var steer_target:=0.
	if rod.state==rod.REEL:
		var view:Vector3=-rod.g.eyes.global_basis.z
		if view.dot(forward)>.5:
			steer_target=clampf(view.dot(across)*1.7,-.68,.68)*rod.tension
	var steps:=maxi(1,ceili(minf(delta,.25)/MAX_STEP))
	var dt:=minf(delta,.25)/steps
	for i in steps:
		time+=dt
		var reeling:bool=rod.state==rod.REEL
		var biting:bool=rod.state==rod.BITE
		var anchor:Vector3=rod.target.lerp(rod.shore,rod.progress)
		steering=lerpf(steering,steer_target,1.-exp(-dt*5.))
		var phase:float=time*(1.8+.16*rod.chosen)+swim_phase
		var pulse:=sin(phase)
		var side:float=rod.side_sign
		var aim:=anchor
		var depth:=.33
		if reeling:
			var run:float=1. if rod.burst else 0.
			var sweep:=.59*pulse+.27*sin(phase*1.83)
			aim+=across*(side*lerpf(sweep,1.35,run)+steering)
			aim+=forward*(.17+.29*cos(phase*.84)+.91*run)
			depth=.36+.19*cos(phase*1.38)+.32*run+.11*rod.strength
			if rod.chosen==rod.Eco.ANCHOR and rod.burst:
				aim+=forward*(-1.43 if rod.turned else .33)
				depth+=.31
			if rod.chosen==rod.Eco.GLAZE and rod.burst and rod.run_count==1:aim+=across*.65*side
		elif biting:
			aim+=across*side*.73+forward*.48
			depth=.67
		else:
			aim=search_point(rod,anchor)
			depth=-aim.y
		if floor_at(aim)>-.15:aim=anchor
		aim=submerge(aim,depth)
		var before:=fish.position
		var speed:float=6.8 if rod.burst else (4.7 if reeling else 4.1)
		velocity=velocity.lerp((aim-before)*speed,1.-exp(-dt*(speed+1.8)))
		var limit:=2.3
		if not reeling and not biting and time<cruise:
			limit=clampf(1.75*source.distance_to(anchor)/cruise,.72,2.55)
		velocity=velocity.limit_length(2.95+rod.cast_distance*.45 if reeling else limit)
		var p:=before+velocity*dt
		if floor_at(p)>-.095:
			# Slide along the bank towards open water rather than pushing into it.
			velocity=(anchor-before).limit_length(1.)*2.
			p=before+velocity*dt
			if floor_at(p)>-.095:p=before
		fish.position=submerge(p,-p.y)
		pose(rod,dt)
		if reeling or biting:float_step(anchor+across*steering,dt,biting)
	fish.set_instance_shader_parameter("beat",beat)
	fish.set_instance_shader_parameter("effort",effort)

func pose(rod,dt:float):
	var horizontal:=Vector2(velocity.x,velocity.z).length()
	var prev:=yaw
	if horizontal>.1:
		var target_yaw:=heading(velocity)
		if rod.chosen==rod.Eco.HOOKFOOT and rod.burst:target_yaw+=PI
		var diff:=angle_difference(yaw,target_yaw)
		yaw+=clampf(diff*(1.-exp(-dt*7.)),-5.4*dt,5.4*dt)
	bank=lerpf(bank,clampf((yaw-prev)/dt*.068,-.34,.34),1.-exp(-dt*8.))
	effort=lerpf(effort,1. if rod.burst else minf(.62,horizontal*.22),1.-exp(-dt*6.))
	if rod.chosen==rod.Eco.FAN:
		var closed:bool=rod.tug_start>=0. and rod.elapsed-rod.tug_start<2. and rod.state==rod.WAITING
		fish.set_instance_shader_parameter("closed",closed)
		beat+=dt*4.3
	elif rod.chosen==rod.Eco.SUNBELL:beat+=dt*(4.3+effort*4.6)
	else:beat+=dt*(7.6+effort*14.+rod.chosen*.52)
	var pitch:=clampf(-atan2(velocity.y,horizontal+.44),-.38,.38)
	fish.rotation=Vector3(bank,yaw+.055*sin(beat),lerpf(fish.rotation.z,pitch,1.-exp(-dt*8.)))
	mouth=fish.to_global(Vector3(-.31,0,0))

func float_step(anchor:Vector3,dt:float,biting:bool):
	var bob:=.057+.027*sin(time*4.3)+.018*sin(time*7.6)
	var goal:=anchor
	goal.y=bob
	var p:=buoy.position
	var span:=mouth-p
	# Water drag, buoyancy, then pull from the fish once the leader straightens.
	var stretch:=maxf(0.,span.length()-LEADER*.70)
	var force:Vector3=(goal-p)*Vector3(36.,75.,36.)+span.normalized()*stretch*132.
	if biting:force.y-=32.
	drift+=(force-drift*11.)*dt
	p+=drift*dt
	var offset:=p-mouth
	if offset.length()>LEADER:
		var axis:=offset.normalized()
		p=mouth+axis*LEADER
		drift-=axis*maxf(0.,drift.dot(axis))
	pressure=lerpf(pressure,clampf(stretch*3.,0.,1.),1.-exp(-dt*6.))
	p.y=minf(.118,p.y)
	buoy.position=p
	var tilt:=Vector3(-drift.z,0.,drift.x).limit_length(3.)*.14
	buoy.rotation=buoy.rotation.lerp(tilt,1.-exp(-dt*7.))
