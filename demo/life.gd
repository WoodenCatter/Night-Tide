extends Node3D
var g
var carrier:=Node3D.new()
var rotors:Array[Node3D]=[]
var rpm:=0.
var host:=Node3D.new()
var helmet:=Node3D.new()
const Specialist=preload("res://demo/specialist.gd")
var foes:=[]
var routes=preload("res://demo/breach_paths.gd").new()
var combat=preload("res://demo/pulse.gd").new()
var raid:=-1.
var delay:=0.
var flash:=0.
var from_beach:=true
const FOOD_PER_HOUR:=4.
var whole_minute:=-1
var scene_mode:=false
var glow:=OmniLight3D.new()
var alarm_played:=false
var arrived:=false

func orb(parent,pos:Vector3,stretch:Vector3,tint:String):
	var mesh:=SphereMesh.new()
	mesh.radial_segments=16
	mesh.rings=7
	var o=g.decor.piece(parent,mesh,pos,tint)
	o.scale=stretch
	return o

func setup(game):
	g=game
	combat.setup(self)
	add_child(host)
	add_child(carrier)
	var d=g.decor
	var white:="e8ebe4"
	var dark:="284357"
	var blue:="43deed"
	d.paint(blue).emission_enabled=true
	d.paint(blue).emission=Color(blue)
	# Anonymous onboarding specialist and autonomous supply VTOL.
	Specialist.new().suit(host)
	for side in [-1.,1.]:
		orb(host,Vector3(.316*side,1.216,0),Vector3(.21,.158,.21),white)
		orb(host,Vector3(.361*side,.946,0),Vector3(.188,.169,.188),dark)
	host.add_child(helmet)
	helmet.position.y=1.56
	orb(helmet,Vector3.ZERO,Vector3(.51,.5,.51),white)
	orb(helmet,Vector3(0,.01,.112),Vector3(.492,.344,.362),dark)
	orb(helmet,Vector3(.0,.012,.136),Vector3(.459,.29,.338),"16334e")
	orb(helmet,Vector3(-.066,.079,.267),Vector3(.116,.024,.028),"70bcc6").rotation.y=-.24
	Specialist.new().helmet(helmet)
	host.position=g.land.point(Vector2(16.15,1.85))
	host.add_to_group("speakers")
	host.set_meta("role","入职专员")
	host.set_meta("talk",Specialist.conversation)
	preload("res://demo/courier.gd").new().build(carrier,rotors)
	carrier.position=Vector3(24,19.,1.)
	carrier.hide()
	g.eyes.add_child(glow)
	glow.light_energy=0.
	glow.light_color=Color(blue)
	glow.omni_range=9.
	glow.position.z=-1.5
	g.env.sky.sky_material.set_shader_parameter("orbit",1.)
	sync()

func sync():
	host.visible=g.day()==1
	g.rover.sync()
	update_light()
	update_schedule()

func update_light(preview:=-1.):
	var m:float=g.minute() if preview<0. else preview
	var phase:=(m-360.)*PI/720.
	var sun:=Vector3(cos(phase),sin(phase),-.34).normalized()
	g.env.sky.sky_material.set_shader_parameter("sun_dir",sun)
	g.water.material_override.set_shader_parameter("sun_dir",sun)
	# At night the northern companion provides the remaining cool fill.
	var key:=Vector3(sun.x,maxf(sun.y,.09),sun.z).normalized()
	var night:=maxf(1.-smoothstep(290.,383.,m),smoothstep(1058.,1150.,m))
	key=key.slerp(Vector3(.16,.42,-1.).normalized(),smoothstep(.45,1.,night))
	g.sunlight.look_at(-key)
	var daylight:=smoothstep(380.,495.,m)*(1.-smoothstep(940.,1070.,m))
	g.env.sky.sky_material.set_shader_parameter("night",night)
	g.env.sky.sky_material.set_shader_parameter("daylight",daylight)
	g.water.material_override.set_shader_parameter("night",night)
	g.sea.wake.foam.set_shader_parameter("night",night)
	g.env.ambient_light_color=Color("c7dcff").lerp(Color("80a8f3"),night)
	g.env.ambient_light_energy=.53-.28*night
	g.env.fog_light_color=Color("c4adc3").lerp(Color("293968"),night)
	g.sea.sky_tint=g.env.fog_light_color
	g.sunlight.light_energy=lerpf(1.66+daylight*.66,.31,night)
	g.sunlight.light_color=Color("ffbc86").lerp(Color("fff2d5"),daylight).lerp(Color("769fff"),night)

func update_schedule():
	if g.docked() and not arrived:
		arrived=true
		carrier.show()
		carrier.position.y=18.
		rpm=138.
		g.tone(412,.7)
	if not g.docked():arrived=false
	if g.s.clock>g.s.alarm and g.s.alarm>0:g.s.alarm=-1.

func begin_sleep(target:float):
	var bed=g.home.find_id(g.menu.ident)
	if bed and bed.k==1 and g.home.unsafe(bed.p):
		g.note("外墙有缺口，封好后才能休息")
		return
	if raid>=0.:
		g.note("潮鸣结束后才能睡觉")
		return
	if g.day()==1:
		if not g.s.handover:return
		g.close_panel()
		scene_mode=true
		g.rest.begin(1830.,"06:30    旋翼声从东边传来。")
		g.tone(93,.44)
		return
	if not g.s.taught:
		g.note("先回屋外查看爪印" if g.s.claim==g.day() else "先到起降坪领取免费配给")
		return
	g.close_panel()
	if target>=0.:g.s.alarm=target
	var end:float=g.s.clock+1440.
	if g.s.alarm>g.s.clock:end=g.s.alarm
	if g.s.fatigue>=2.5:end=minf(end,g.s.clock+g.s.fatigue*6.)
	var drop:float=(g.day()-1)*1440.+390.
	if drop<=g.s.clock:drop+=1440.
	end=minf(drop,end)
	var tide:float=(g.day()-1)*1440.+1080.
	if tide<=g.s.clock:tide+=1440.
	if not g.s.calm:end=minf(tide,end)
	var reason:="自然醒"
	if end==g.s.alarm:reason="闹钟响了"
	if end==drop:reason="补给机正在降落"
	if end==tide and not g.s.calm:reason="潮鸣将至"
	scene_mode=true
	g.rest.begin(end,reason)
	g.tone(137,.28)

func wake_up():
	g.receipts.clear()
	if g.rest.first:
		dawn()
		return
	var end:float=g.rest.finish
	var rested:float=(end-g.s.clock)/60.
	g.s.fatigue=maxf(0.,g.s.fatigue-10.*rested)
	g.s.food=maxf(0.,g.s.food-rested)
	if g.s.food>=25.:g.s.hp=minf(100.,g.s.hp+rested*5.)
	g.s.clock=end
	if is_equal_approx(end,float(g.s.alarm)):g.s.alarm=-1.
	sync()
	if g.minute()==1080. and not g.s.calm:
		begin_raid()
	else:
		g.note("睡了 %.1f 小时    ·    %s"%[rested,g.rest.reason])
		g.tone(566,.17)

func damage_home():
	var room=g.home.first(0)
	if room:
		g.home.mark_exterior()

func dawn():
	g.s.clock=1830.
	g.s.fatigue=0.
	g.s.food=maxf(0.,g.s.food-12.)
	damage_home()
	sync()
	g.changed("补给机正在降落   ·   去起降坪领配给")

const Motion=preload("res://demo/shore_motion.gd")
const Signals=preload("res://demo/shore_signals.gd")
var signals=Signals.new()
var sense=preload("res://demo/breach_sense.gd").new()
var slots=preload("res://demo/shore_slots.gd").new()
var crowd=preload("res://demo/shore_crowd.gd").new()
var debug_ai:=false
var patrol_us:=0
var shelter:={}
var shelter_plan:Array=[]
var shelter_center:=Vector2.INF
const Strider=preload("res://demo/strider.gd")
const Sentry=preload("res://demo/sentry.gd")
const WARNING:=10.
const Rules=preload("res://demo/raid_rules.gd")
const Intent=preload("res://demo/shore_intent.gd")
const PROFILES:=[preload("res://demo/leisure_raid.tres"),preload("res://demo/combat_raid.tres")]
var rules=PROFILES[0]
var tide_end:=0.
var next_wave:=0.
var pending_landings:=[]
var changed_walls:=false
var outer_raid:=false

func landing_point(lane:=0.)->Vector2:
	if outer_raid:
		return g.sea.coast().landing(from_beach,lane)
	return Vector2(-33.,9.+lane) if from_beach else Vector2(-10.+lane,-32.)

# Sample the water off the actual landing lane once, not every frame.
# The edge of a tidal pool may be on dry sand even at the spawn point.
func water_return(start:Vector2)->Vector2:
	var p:=start
	if not outer_raid and not from_beach and p.y< -29.:
		p.x=clampf(p.x,-13.,-11.)
	var outward:=Vector2.UP if outer_raid or not from_beach else Vector2.LEFT
	for i in 18:
		var bed:float=g.sea.coast().ground_at(p) if outer_raid else g.land.height(p)
		if bed<=-.32:break
		p+=outward*.4
	return p

func landing_name()->String:
	if outer_raid:
		var id:int=g.sea.state.port
		return g.sea.Regions.PLACE[id]+g.sea.Regions.SITES[id][2 if from_beach else 3][1]
	return "西侧沙滩" if from_beach else "北侧潮池"

func shore_position(p:Vector2,h:float)->Vector3:
	if outer_raid:return g.sea.coast().walk_point(p,h)
	return g.land.point(p,h)

var model_template:Node3D
var rng:=RandomNumberGenerator.new()

func begin_raid(resume:=false):
	if g.s.last_tide==g.day() and not resume:return
	g.s.last_tide=g.day()
	if g.sea.state.afloat:return
	outer_raid=g.sea.far_island() and not g.s.calm
	if g.s.calm:
		g.changed("平静的夜晚   ·   可以安心夜钓")
		return
	g.seat.finish()
	g.home.cancel()
	if g.hands.current!=2:g.hands.equip(0)
	rng.seed=hash([g.s.market_seed,g.day(),"shore"])
	from_beach=g.day()==2 or rng.randf()<.5
	raid=0.
	next_wave=WARNING
	pending_landings.clear()
	rules=PROFILES[g.s.mode]
	tide_end=WARNING+rules.duration(rng,g.day())
	changed_walls=false
	var prior:Dictionary=g.s.get("assault",{})
	if resume and not prior.is_empty():
		rules=PROFILES[clampi(prior.get("profile",g.s.mode),0,1)]
		pending_landings=prior.get("pending",[]).duplicate()
		changed_walls=prior.get("damaged",false)
		raid=prior.time
		next_wave=prior.next
		tide_end=prior.end
		from_beach=prior.beach
		for state in prior.swimmers:
			var f=creature(state.p)
			f.merge(state,true)
			f.style=state.get("style",Intent.style_for(f.phase))
			# Reacquire targets after loading instead of serializing live room references.
			if f.leaving:
				if not state.has("intent"):
					f.intent=Intent.RETURN
					f.temper=0.
			else:f.intent=Intent.HUNT
			f.node.rotation.y=f.yaw
			Strider.pose(f,raid)
		rng.state=prior.random
	g.tone(85,1.25)
	g.note("潮鸣   /   "+landing_name()+"有动静")
	g.save_game()

func snapshot()->Dictionary:
	if raid<0.:return {}
	var swimmers:=[]
	for f in foes:
		var state:={}
		for key in ["p","origin","age","strength","hit","stun","phase","style","threat","provoked","entry","entry_until"]:
			state[key]=f[key]
		for key in Intent.SAVED:state[key]=f[key]
		for key in Motion.SAVE_FIELDS:state[key]=f[key]
		for key in Signals.SAVED:state[key]=f[key]
		swimmers.append(state)
	return {"profile":PROFILES.find(rules),"time":raid,"damaged":changed_walls,"end":tide_end,"next":next_wave,
		"pending":pending_landings.duplicate(),"beach":from_beach,"random":rng.state,"swimmers":swimmers}

func creature(p:Vector2):
	var f:Dictionary
	if not model_template:
		f=Strider.model(self,shore_position(p,.02))
		model_template=f.node.duplicate()
		add_child(model_template)
		model_template.hide()
	else:
		var clone:=model_template.duplicate()
		add_child(clone)
		clone.show()
		clone.position=shore_position(p,.02)
		f=Strider.bind_model(clone)
	f.merge({"p":p,"origin":p,"strength":3.,"hit":0.,"stun":0.,"windup":0.,
		"age":0.,"phase":rng.randf_range(0.,TAU),
		"entry":Vector2.INF,"entry_until":0.,"provoked":-1,"threat":0.,"think":0.,"target":{}})
	f.style=Intent.style_for(f.phase)
	f.pose_timer=f.phase/(TAU*24.)
	Intent.setup(f,rules)
	Motion.setup(f,g.xy())
	Signals.setup(f)
	Strider.pose(f,raid)
	foes.append(f)
	return f

func closest():
	var result=null
	var dist:=INF
	for f in foes:
		if f.leaving:continue
		var val:float=g.xy().distance_to(f.p)
		if val<dist:
			dist=val
			result=f
	return result

func pulse():
	combat.fire()

func clear_shore():
	pending_landings.clear()
	for f in foes:f.node.queue_free()
	foes.clear()
	crowd.reset()
	sense.reset()
	signals.reset()
	slots.clear()
	var paths=active_paths()
	paths.planner.reset()
	paths.fields.clear()
	paths.total_hits=0
	paths.total_requests=0
	paths.begin_tick()
	shelter_plan=[]
	shelter.clear()
	shelter_center=Vector2.INF
	combat.marked=null
	raid=-1.
	outer_raid=false

func finish(damage:bool):
	if g.trial.active:
		g.trial.stop(g)
		return
	if damage and not outer_raid:damage_home()
	clear_shore()
	g.changed("潮鸣平息   ·   "+("外墙需要修补" if damage or changed_walls else "今夜安全了"))

func player_clear(f)->bool:
	return combat.obstacle(f.node.global_position+Vector3.UP*.6,g.body.global_position+Vector3.UP*.82).is_empty()

# A vacant cottage across the island is not a fallback attack target.
# Re-evaluate when the player changes cabins or the layout is replaced.
func occupied_home(player:Vector2)->Dictionary:
	if shelter_center==player and is_same(shelter_plan,g.s.homes):return shelter
	shelter_center=player
	shelter_plan=g.s.homes
	shelter={}
	if not g.home.LOT.has_point(player):return shelter
	for room in shelter_plan:
		if room.k==0 and g.home.rect(room).has_point(player):
			shelter=g.home.building(room)
			break
	return shelter

func active_paths():
	return g.sea.coast().routes if outer_raid else routes

func entry_goal(f,player:Vector2,occupied:Dictionary)->Dictionary:
	if not routes.breached:
		f.entry=Vector2.INF
		f.entry_until=0.
		return {}
	var inside:=false
	for it in g.s.homes:
		if it.k==0 and g.home.rect(it).has_point(f.p):
			inside=true
			break
	if inside:
		var step=routes.next(f.p,player) if foes.size()<=2 else routes.shared_next(f.p,player,&"interior",.46)
		if step!=null:return {"kind":"enter","p":step,"range":.11}
		return {}
	if occupied.is_empty():return {}
	var entry:Vector2=sense.detect(f,routes,occupied,self)
	if not entry.is_finite():return {}
	var dest:Vector2=entry-routes.exits[entry].normal*.72
	var step=routes.next(f.p,dest) if foes.size()<=2 and routes.exits.size()==1 else routes.shared_next(f.p,dest,entry)
	if step!=null:return {"kind":"enter","p":step,"range":.12}
	return {}

func choose_goal(f)->Dictionary:
	var player:=g.xy() as Vector2
	var gap:float=f.p.distance_to(player)
	var chase:={"kind":"player","p":player,"range":1.48}
	var can_see:bool=gap<10. and player_clear(f)
	if outer_raid and can_see and gap<3. and g.sea.coast().on_deck(player)==g.sea.coast().on_deck(f.p):return chase
	if outer_raid:
		var waypoint=g.sea.coast().path_to(f.p,player,foes.size()>=4)
		if waypoint!=null and waypoint.distance_to(player)>.3:return {"kind":"enter","p":waypoint,"range":.14}
		return chase
	player=signals.observe(f,self,player,can_see)
	gap=f.p.distance_to(player)
	if not can_see:
		chase={"kind":"trail","p":player,"range":.56}
	var occupied:=occupied_home(player)
	# Sight above a disabled gun does not imply a clear path at foot level.
	var walkable:bool=g.s.homes.is_empty() or routes.direct(f.p,player)
	if can_see and gap<3. and walkable:
		# A close-range ray through a fresh opening still needs a lane.
		if routes.breached and occupied and foes.size()>=3:sense.detect(f,routes,occupied,self)
		return chase
	var wall:={}
	var turret:={}
	var nearest:=INF
	var priority:=INF
	for it in g.s.homes:
		if it.k==g.home.TURRET and it.get("dents",0)<Sentry.LIMIT:
			var d:float=it.p.distance_to(f.p)
			var angry:bool=f.threat>0. and f.provoked==it.id
			if d>(15. if angry else 7.):continue
			var node=g.home.objects.get(it.id)
			if not node or not combat.obstacle(f.node.position+Vector3.UP*.66,node.position+Vector3.UP,[node.get_rid()]).is_empty():continue
			var cost:=d-(18. if angry else 0.)
			if cost<priority:
				priority=cost
				turret={"kind":"turret","p":it.p,"item":it,"range":1.43}
		elif it.k==0 and occupied.has(it.id):
			var v:Vector2=f.p-it.p
			var n:=Vector2(signf(v.x),0.) if absf(v.x)>absf(v.y) else Vector2(0.,signf(v.y))
			var edge:Vector2=it.p+n*2.+n.orthogonal()*clampf(v.dot(n.orthogonal()),-1.74,1.74)
			var d:float=edge.distance_to(f.p)
			if d>=nearest:continue
			for k in 4:
				if g.home.side(it,k)!=n or g.home.neighbor(it,k,g.s.homes) or g.home.broken(it,k) or it.walls[k]==3:continue
				nearest=d
				wall={"kind":"wall","item":it,"p":edge,"side":k,"range":.94}
				break
	if priority<0.:return turret
	if not can_see and (f.memory>0. or f.scan_end>f.age):
		var clue:=Signals.search(f)
		if clue and (clue.kind=="scan" or walkable):return clue
	if occupied.is_empty():
		if not walkable:
			if turret and priority<2.:return turret
			if gap<1.45 and can_see and routes.direct(f.p,f.p.lerp(player,.7)):return chase
			var plan:Dictionary=routes.planner.route(f,player,routes,g.home)
			if plan:return plan
		else:
			f.route={}
			if not can_see and turret and priority<2.:return turret
			return chase
	else:
		var entry:=entry_goal(f,player,occupied)
		if not entry.is_empty():return entry
		if can_see and walkable:return chase
		if turret and priority<2.:return turret
		if wall:
			var offset:Vector2=(f.p-wall.p).normalized()
			if not routes.direct(f.p,wall.p+offset*.51):
				# A wreck at the foot of the wall can cover the exact impact
				# point. Try the other two sections before requesting a path.
				var normal:Vector2=g.home.side(wall.item,wall.side)
				var center:Vector2=wall.item.p+normal*2.
				var approach:=Vector2.INF
				for x in [0.,-1.23,1.23]:
					var edge:Vector2=center+normal.orthogonal()*x
					var stop:=edge+normal*.71
					if not routes.clear(stop):continue
					if routes.direct(f.p,stop):
						wall.p=edge
						return wall
					if not approach.is_finite():approach=stop
				if not approach.is_finite():return {"kind":"wait","p":f.p,"range":.10}
				routes.prepare()
				var via=routes.next(f.p,approach,.56)
				if via!=null:return {"kind":"detour","p":via,"range":.12}
			return wall
	if f.jam>.46:
		# Slide along a blocking, unoccupied facade instead of striking it.
		var dir:Vector2=f.p.direction_to(player)
		var tangent:=Vector2(-dir.y,dir.x)*(1. if sin(f.phase)>=0. else -1.)
		if not routes.clear(f.p+tangent*.50):tangent=-tangent
		return {"kind":"detour","p":f.p+tangent*1.1,"range":.12}
	return chase

func strike(f):
	if f.leaving:return
	f.intent=Intent.HUNT
	var aim:Dictionary=f.target
	if aim.is_empty():return
	if aim.kind=="player":aim.p=g.xy()
	if f.p.distance_to(aim.p)>aim.range+.32:return
	match aim.kind:
		"player":
			if not player_clear(f):return
			if combat.hurt<=0.:
				combat.hurt=.42
				g.s.hp-=Rules.DAMAGE
				g.tone(141,.16)
				if g.s.hp<=0:
					if g.trial.active:
						g.trial.stop(g)
						return
					g.s.hp=100.
					if outer_raid:
						g.sea.return_home()
						g.note("在双鳍岛醒来，船已送回南岸")
						return
					g.safe_return()
					clear_shore()
					g.changed("在起降坪醒来    ·    今夜的潮鸣已平息")
					return
		"wall":
			var room:Dictionary=aim.item
			if not g.home.hit_wall(room,aim.side,Rules.DAMAGE):return
			changed_walls=true
			if g.xy().distance_to(aim.p)<14.:g.tone(81,.17)
		"turret":
			var tower:Dictionary=aim.item
			if tower.get("dents",0)>=Sentry.LIMIT or not g.home.find_id(tower.id):return
			tower.dents=mini(Sentry.LIMIT,tower.get("dents",0)+1)
			if tower.dents==Sentry.LIMIT:
				g.home.refresh_furniture(tower)
				g.note("炮台离线   ·   潮鸣平息后用修补套件修复")
		_:return
	Intent.landed(f,rules)
	f.think=0.

func advance(f,dt:float):
	if decide(f,dt):move_actor(f,dt)

func decide(f,dt:float)->bool:
	f.age+=dt
	f.hit-=dt
	f.threat-=dt
	f.memory=maxf(0.,f.memory-dt)
	f.think-=dt
	f.stun=maxf(0.,f.stun-dt)
	Intent.tick(f,rules,dt,raid>=tide_end,outer_raid)
	if f.intent==Intent.SETTLE:
		f.target={"kind":"settle","p":f.p,"range":.15}
	elif f.intent==Intent.RETURN:
		if f.think<=0. or f.target.get("kind")!="retreat":
			var exit_point=null
			if outer_raid:exit_point=g.sea.coast().path_to(f.p,f.origin)
			elif not g.s.homes.is_empty() and not routes.direct(f.p,f.origin):
				routes.prepare()
				exit_point=routes.next(f.p,f.origin,.4)
			f.target={"kind":"retreat","p":f.origin if exit_point==null else exit_point,"range":.15}
			f.think=.18
	elif f.intent==Intent.WINDUP:
		f.windup=maxf(0.,f.windup-dt)
		if f.windup<=0.:
			f.hit=Rules.RECOVERY
			strike(f)
			if raid<0.:return false
	elif f.think<=0. or f.target.is_empty():
		var goal:=choose_goal(f)
		if not outer_raid and f.spread_end>f.age:goal=Signals.spread(f,goal,routes)
		f.target=slots.arrange(f,goal,self)
		f.think=.16+.045*(.5+.5*cos(f.phase))
		# The planner wakes queued actors ahead of the regular think timer.
		if f.target.get("deferred",false):f.think=.5
		if f.target.kind=="scan":f.think=.065
		if f.age<f.spread_start:f.think=minf(f.think,f.spread_start-f.age)
		# Spread large landings across the decision period. Never delay
		# initial movement, melee, retaliation or a committed attack.
		if foes.size()>=24 and not f.has("staggered") and f.target.kind in ["detour","player","trail"]:
			f.staggered=true
			f.think*=.15+.85*f.phase/TAU
	var aim:Dictionary=f.target
	if aim.kind=="player" and outer_raid:aim.p=g.xy()
	var gap:float=f.p.distance_to(aim.p)
	if f.intent==Intent.RETURN and (f.p.distance_to(f.origin)<.35 or f.retreat>f.return_limit):
		f.node.queue_free()
		foes.erase(f)
		return false
	if f.stun<=0. and f.windup<=0. and gap<=aim.range:
		if aim.kind in ["enter","investigate","scan","spread","trail","detour","wait","queue","flank"] or f.leaving:
			if aim.kind not in ["wait","queue","scan","trail"]:f.think=0.
		elif f.hit<=0. and f.recoil<=0.:
			Intent.windup(f)
			if g.xy().distance_to(f.p)<6.:g.tone(227.,.13)
	return true

func move_actor(f,dt:float):
	Motion.move(f,f.target,g.sea.coast().routes if outer_raid else routes,dt)
	var submerge:float=1.-smoothstep(0.,.72,f.age)
	if f.intent==Intent.RETURN:submerge=maxf(1.-smoothstep(.35,1.85,f.p.distance_to(f.origin)),smoothstep(f.return_limit-2.,f.return_limit,f.retreat))
	f.node.position=shore_position(f.p,.065+.041*sin(raid*5.+f.phase)-submerge*.85+Motion.lift(f))
	# Only defer limb / material work. Movement, collision, intent, windup
	# and impact reactions remain at simulation frequency.
	f.pose_timer-=dt
	var distance2:float=f.p.distance_squared_to(g.xy())
	if distance2<144. or f.pose_timer<=0. or f.windup>0. or f.react>0. or f.stun>0. or f.intent==Intent.SETTLE:
		Strider.pose(f,raid)
		poses+=1
		var interval:=1./12. if distance2>400. else 1./24.
		f.pose_timer=interval+maxf(-dt,f.pose_timer) if distance2>=144. else interval*f.phase/TAU

var poses:=0
var decision_us:=0
var motion_us:=0

func land_waves():
	while true:
		if not pending_landings.is_empty():
			if pending_landings.front().x>raid:return
			var landing:Vector2=pending_landings.pop_front()
			var swimmer=creature(landing_point(landing.y))
			swimmer.origin=water_return(swimmer.p)
			continue
		if next_wave>=tide_end or raid<next_wave:return
		var wave:=roundi((next_wave-WARNING)/rules.period)
		pending_landings=rules.arrivals(rng,g.day(),wave,next_wave,tide_end)
		next_wave+=rules.period
		g.tone(136,.42)

func patrol(delta:float):
	var start:=Time.get_ticks_usec()
	poses=0
	raid+=delta
	land_waves()
	# Snapshot membership as well as coordinates. A returning swimmer can
	# leave foes during decide(); all other indices must stay unchanged.
	var batch:=foes.duplicate()
	crowd.begin(batch)
	var phase_start:=Time.get_ticks_usec()
	active_paths().begin_tick()
	sense.tick(routes,delta,self)
	if not outer_raid:slots.tick(foes,routes.revision)
	for i in batch.size():
		if not decide(batch[i],delta):
			if raid<0.:
				crowd.join()
				return
			batch[i]=null
	decision_us=Time.get_ticks_usec()-phase_start
	crowd.finish(batch)
	phase_start=Time.get_ticks_usec()
	for actor in batch:
		if actor!=null:move_actor(actor,delta)
	motion_us=Time.get_ticks_usec()-phase_start
	if not outer_raid:
		for it in g.s.homes:
			if it.k==g.home.TURRET and not foes.is_empty():Sentry.update(self,it,delta)
	patrol_us=Time.get_ticks_usec()-start
	if (raid>=tide_end or (g.trial.active and g.trial.count>0)) and foes.is_empty():finish(false)

func step(delta:float):
	if scene_mode:
		g.rest.animate(delta)
		return
	delay=maxf(0.,delay-delta)
	flash=maxf(0.,flash-delta)
	glow.light_energy=flash*13.
	if g.trial.active:
		patrol(delta)
		if g.trial.active:combat.step(delta)
		return
	if host.visible:
		var where:Vector2=g.xy()-Vector2(host.position.x,host.position.z)
		host.rotation.y=atan2(where.x,where.y)
		helmet.rotation.x=.018*sin(g.ticks*1.9)
	if g.rover.visible:
		var dir:Vector2=g.xy()-g.rover.SPOT
		g.rover.actor.rotation.y=atan2(dir.x,dir.y)
	if carrier.visible:
		carrier.position.y=move_toward(carrier.position.y,5.64 if arrived else 38.,delta*7.)
		rpm=move_toward(rpm,0. if arrived and carrier.position.y<=5.65 else 138.,delta*80.)
		for i in rotors.size():
			rotors[i].rotate_y(delta*rpm*TAU/60.*(1 if i in [0,3] else -1))
		if carrier.position.y>=38.:carrier.hide()
	var old:float=g.s.clock
	if g.day()==1:
		g.s.clock=minf(1075. if g.s.caught>=3 else 1020.,old+delta)
	elif g.s.taught:
		g.s.clock+=g.seat.clock_step(delta)
	var passed:float=(g.s.clock-old)/60.
	g.s.food=maxf(0.,g.s.food-passed*FOOD_PER_HOUR)
	if not g.seat.active:g.s.fatigue=minf(100.,g.s.fatigue+passed*5.)
	if whole_minute!=int(g.s.clock) or g.seat.fast:
		whole_minute=int(g.s.clock)
		sync()
	elif old!=g.s.clock:update_light()
	if raid<0. and g.day()>1 and g.minute()>=1080. and g.s.last_tide<g.day():begin_raid()
	if raid>=0.:patrol(delta)
	combat.step(delta)
