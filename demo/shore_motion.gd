extends RefCounted

# Distances on the XZ plane, angles around local +Y. No physics-body
# teleport: recoil and steering share the same collision checks.
const SAVE_FIELDS:=["velocity","yaw","spin","stride","kick","recoil","lean","balance","react","jam","last_seen","memory"]
const IMPACT:=.14
const RECOVER:=.44

static func setup(f:Dictionary,player:Vector2):
	var dir:Vector2=player-f.p
	f.merge({"velocity":Vector2.ZERO,"avoid":Vector2.ZERO,"yaw":atan2(dir.x,dir.y),
		"spin":0.,"stride":f.phase,"kick":Vector2.ZERO,"recoil":0.,"lean":0.,
		"balance":0.,"react":0.,"jam":0.,"last_seen":player,"memory":0.})
	f.node.rotation.y=f.yaw

static func impact(f:Dictionary,source:Vector2,manual:bool):
	if f.leaving:return
	var away:Vector2=source.direction_to(f.p)
	var facing:=Vector2(sin(f.yaw),cos(f.yaw))
	if away.is_zero_approx():away=-facing
	# A burst produces one full stagger, then lighter follow-up reactions.
	var weight:=1. if f.balance<=0. else .32
	f.kick=away*(.23 if manual else .30)*weight
	f.recoil=IMPACT
	f.lean=away.dot(Vector2(facing.y,-facing.x))
	f.react=RECOVER*weight
	f.balance=.52
	f.spin*=.18
	f.velocity*=.22
	f.think=0.
	if manual:
		f.last_seen=source
		f.memory=3.
		f.scan_end=0.

static func move(f:Dictionary,aim:Dictionary,paths,dt:float):
	var offset:Vector2=aim.p-f.p
	var gap:=offset.length()
	var dir:=offset.normalized()
	var before:Vector2=f.p
	f.balance=maxf(0.,f.balance-dt)
	f.react=maxf(0.,f.react-dt)
	var push:=Vector2.ZERO
	if f.recoil>0.:
		var old:float=f.recoil/IMPACT
		f.recoil=maxf(0.,f.recoil-dt)
		var now:float=f.recoil/IMPACT
		push=f.kick*(old*old-now*now)
	var pivot:bool=f.stun<=0. and f.recoil<=0.
	var walking:bool=pivot and f.windup<=0. and gap>aim.range
	var desired:=Vector2.ZERO
	if walking:
		var path_step:bool=aim.kind in ["enter","detour","flank","queue","spread","investigate"] or f.leaving
		var speed:=3.65 if f.leaving else 2.18+.20*sin(f.phase*3.)
		var lateral:=Vector2(-dir.y,dir.x)
		if not path_step:
			# Slowly varying headings disappear near the actual strike.
			var sway:=sin(f.age*1.27+f.phase)*.18+sin(f.age*.54+3.*f.phase)*.14
			dir=(dir+lateral*sway*smoothstep(2.,8.,gap)).normalized()
		var avoid:Vector2=f.avoid
		# Approach a choke point in single file rather than oscillating at
		# the same waypoint. Give one consistent side preference under load.
		if path_step:avoid*=.42
		elif avoid.dot(dir)<-.45:
			avoid+=lateral*signf(sin(f.phase))*.48
		var steering:Vector2=(dir+avoid).limit_length(1.)
		var turn_error:=absf(angle_difference(f.yaw,atan2(dir.x,dir.y)))
		var traction:=1.-.80*smoothstep(.65,2.45,turn_error)
		desired=steering*speed*traction
		if gap<.6 and path_step:desired=desired.limit_length(maxf(.25,gap/maxf(.001,dt)))
		if f.react>0.:
			# A planted outside leg moves the body in an arc while it pivots.
			var flank:=Vector2(cos(f.yaw),-sin(f.yaw))
			desired+=flank*clampf(f.spin/5.,-1.,1.)*.74
	elif pivot and f.windup<=0. and f.avoid.length_squared()>.49:
		desired=f.avoid.limit_length(.66)
	if pivot and gap>.001:
		var look:=dir
		if walking and gap>2. and desired.length_squared()>.05:look=dir.lerp(desired.normalized(),.42)
		var err:=angle_difference(f.yaw,atan2(look.x,look.y))
		var limit:=8.8 if f.react>0. else 5.7
		f.spin=move_toward(f.spin,clampf(err*10.,-limit,limit),dt*41.)
		var delta:float=f.spin*dt
		if absf(delta)>=absf(err) and delta*err>=0.:
			delta=err
			f.spin=0.
		f.yaw=wrapf(f.yaw+delta,-PI,PI)
	f.velocity=f.velocity.move_toward(desired,dt*(14. if walking else 24.))
	var step:Vector2=push+f.velocity*minf(dt,.1)
	if not step.is_zero_approx():
		var parts:=maxi(1,ceili(step.length()/.10))
		for i in parts:f.p=paths.slide(f.p,step/parts)
	var travel:=before.distance_to(f.p)
	f.stride+=travel*4.6+absf(f.spin)*dt*.93
	if walking and travel<dt*.22:f.jam+=dt
	else:f.jam=maxf(0.,f.jam-dt*2.)
	if f.jam>.48:f.think=0.
	f.node.rotation.y=f.yaw

static func lift(f:Dictionary)->float:
	var t:float=clampf(1.-f.recoil/IMPACT,0.,1.)
	return sin(t*PI)*.095*minf(1.,f.kick.length()/.2)-.045*sin(clampf(f.react/.30,0.,1.)*PI)
