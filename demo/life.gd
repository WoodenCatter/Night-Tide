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
		g.home.render_all()

func dawn():
	g.s.clock=1830.
	g.s.fatigue=0.
	g.s.food=maxf(0.,g.s.food-12.)
	damage_home()
	sync()
	g.changed("补给机正在降落   ·   去起降坪领配给")

const Strider=preload("res://demo/strider.gd")
const Sentry=preload("res://demo/sentry.gd")
const WARNING:=10.
const PERIOD:=5.
var tide_end:=0.
var next_wave:=0.
var changed_walls:=false
var outer_raid:=false

func landing_point(lane:=0.)->Vector2:
	if outer_raid:
		return g.sea.coast().landing(from_beach,lane)
	return Vector2(-33.,9.+lane) if from_beach else Vector2(-10.+lane,-32.)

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
	tide_end=WARNING+rng.randf_range(6.,14.9) if g.day()==2 else WARNING+rng.randf_range(11.,29.9)
	changed_walls=false
	var prior:Dictionary=g.s.get("assault",{})
	if resume and not prior.is_empty():
		changed_walls=prior.get("damaged",false)
		raid=prior.time
		next_wave=prior.next
		tide_end=prior.end
		from_beach=prior.beach
		for state in prior.swimmers:
			var f=creature(state.p)
			f.merge(state,true)
		rng.state=prior.random
	g.tone(85,1.25)
	g.note("潮鸣   /   "+landing_name()+"有动静")
	g.save_game()

func snapshot()->Dictionary:
	if raid<0.:return {}
	var swimmers:=[]
	for f in foes:
		var state:={}
		for key in ["p","origin","anger","age","strength","hit","stun","leaving","retreat","phase","threat","provoked"]:
			state[key]=f[key]
		swimmers.append(state)
	return {"time":raid,"damaged":changed_walls,"end":tide_end,"next":next_wave,"beach":from_beach,"random":rng.state,"swimmers":swimmers}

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
		"anger":rng.randi_range(2,4),"age":0.,"phase":rng.randf_range(0.,TAU),
		"leaving":false,"provoked":-1,"threat":0.,"think":0.,"target":{},"retreat":0.})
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
	for f in foes:f.node.queue_free()
	foes.clear()
	combat.marked=null
	raid=-1.
	outer_raid=false

func finish(damage:bool):
	if damage and not outer_raid:damage_home()
	clear_shore()
	g.changed("潮鸣平息   ·   "+("外墙需要修补" if damage or changed_walls else "今夜安全了"))

func player_clear(f)->bool:
	return combat.obstacle(f.node.global_position+Vector3.UP*.6,g.body.global_position+Vector3.UP*.82).is_empty()

func choose_goal(f)->Dictionary:
	var player:=g.xy() as Vector2
	var gap:float=f.p.distance_to(player)
	var chase:={"kind":"player","p":player,"range":1.48}
	var can_see:bool=gap<10. and player_clear(f)
	if can_see and gap<3. and (not outer_raid or g.sea.coast().on_deck(player)==g.sea.coast().on_deck(f.p)):return chase
	if outer_raid:
		var waypoint=g.sea.coast().path_to(f.p,player)
		if waypoint!=null and waypoint.distance_to(player)>.3:return {"kind":"enter","p":waypoint,"range":.14}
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
		elif it.k==0:
			var v:Vector2=f.p-it.p
			var n:=Vector2(signf(v.x),0.) if absf(v.x)>absf(v.y) else Vector2(0.,signf(v.y))
			var edge:Vector2=it.p+n*2.+n.orthogonal()*clampf(v.dot(n.orthogonal()),-1.74,1.74)
			var d:float=edge.distance_to(f.p)
			if d>=nearest:continue
			for k in 4:
				if g.home.side(it,k)!=n or g.home.neighbor(it,k,g.s.homes) or it.walls[k]==3:continue
				nearest=d
				wall={"kind":"wall","item":it,"p":edge,"side":k,"range":.94}
				break
	if priority<0.:return turret
	if routes.breached and (g.home.unsafe(player) or g.home.unsafe(f.p)):
		if gap<1.48 and can_see:return chase
		var path=routes.next(f.p,player)
		if path!=null:return {"kind":"enter","p":path,"range":.15}
	if can_see:return chase
	if turret:return turret
	return wall if wall else chase

func strike(f):
	var aim:Dictionary=f.target
	if aim.is_empty():return
	if aim.kind=="player":aim.p=g.xy()
	if f.p.distance_to(aim.p)>aim.range+.32:return
	match aim.kind:
		"player":
			if not player_clear(f):return
			if combat.hurt<=0.:
				combat.hurt=.42
				g.s.hp-=9.
				g.tone(141,.16)
				if g.s.hp<=0:
					g.s.hp=100.
					if outer_raid:
						g.sea.return_home()
						g.note("在双鳍岛醒来，船已送回南岸")
						return
					g.safe_return()
		"wall":
			var room:Dictionary=aim.item
			changed_walls=true
			g.home.hit_wall(room,aim.side,5)
			if g.xy().distance_to(aim.p)<14.:g.tone(81,.17)
		"turret":
			var tower:Dictionary=aim.item
			if tower.get("dents",0)>=Sentry.LIMIT:return
			tower.dents=mini(Sentry.LIMIT,tower.get("dents",0)+1)
			if tower.dents==Sentry.LIMIT:
				g.home.objects[tower.id].get_node("Pivot").rotation.x=.48
				g.note("炮台离线   ·   潮鸣平息后用修补套件修复")
	f.anger-=1
	f.think=0.

func advance(f,dt:float):
	f.age+=dt
	f.hit-=dt
	f.threat-=dt
	f.think-=dt
	f.stun=maxf(0.,f.stun-dt)
	if f.anger<=0 or f.age>42.:
		f.leaving=true
		f.windup=0.
		f.retreat+=dt
		if f.think<=0. or f.target.get("kind")!="retreat":
			var exit_point=g.sea.coast().path_to(f.p,f.origin) if outer_raid else (routes.next(f.p,f.origin) if routes.breached else null)
			f.target={"kind":"retreat","p":f.origin if exit_point==null else exit_point,"range":.15}
			f.think=.18
	elif f.windup>0.:
		f.windup=maxf(0.,f.windup-dt)
		if f.windup<=0.:
			f.hit=1.35
			strike(f)
			if raid<0.:return
	elif f.think<=0. or f.target.is_empty():
		f.target=choose_goal(f)
		f.think=.18
	var aim:Dictionary=f.target
	if aim.kind=="player":aim.p=g.xy()
	var gap:float=f.p.distance_to(aim.p)
	if f.leaving and (f.p.distance_to(f.origin)<.7 or f.retreat>16.):
		f.node.queue_free()
		foes.erase(f)
		return
	if f.stun<=0. and f.windup<=0.:
		if gap>aim.range:
			var dir:Vector2=f.p.direction_to(aim.p)
			for other in foes:
				if is_same(f,other):continue
				var off:Vector2=f.p-other.p
				if off.length_squared()<1.85:dir+=off.normalized()*(1.36-off.length())*.96
			var step:=dir.limit_length(1.)*dt*(3.65 if f.leaving else 2.18)
			f.p=g.sea.coast().routes.slide(f.p,step) if outer_raid else routes.slide(f.p,step)
		elif aim.kind=="enter" or f.leaving:
			f.think=0.
		elif f.hit<=0.:
			f.windup=.72
			if g.xy().distance_to(f.p)<6.:g.tone(227.,.13)
	var submerge:float=1.-smoothstep(0.,.72,f.age)
	if f.leaving:submerge=maxf(1.-smoothstep(.65,3.2,gap),smoothstep(14.,16.,f.retreat))
	f.node.position=shore_position(f.p,.065+.041*sin(raid*5.+f.phase)-submerge*.85)
	f.node.rotation.y=rotate_toward(f.node.rotation.y,atan2(aim.p.x-f.p.x,aim.p.y-f.p.y),dt*5.)
	Strider.pose(f,raid)

func patrol(delta:float):
	raid+=delta
	while next_wave<tide_end and raid>=next_wave:
		var shift:=rng.randf_range(-.72,.72)
		for i in [-1.,0.,1.]:
			var lane:float=shift+i*1.92
			creature(landing_point(lane))
		next_wave+=PERIOD
		g.tone(136,.42)
	for f in foes.duplicate():
		advance(f,delta)
		if raid<0.:return
	if not outer_raid:
		for it in g.s.homes:
			if it.k==g.home.TURRET and not foes.is_empty():Sentry.update(self,it,delta)
	if raid>=tide_end and foes.is_empty():finish(false)

func step(delta:float):
	if scene_mode:
		g.rest.animate(delta)
		return
	delay=maxf(0.,delay-delta)
	flash=maxf(0.,flash-delta)
	glow.light_energy=flash*13.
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
	if g.day()>1 and g.minute()>=1080. and g.s.last_tide<g.day():begin_raid()
	if raid>=0.:patrol(delta)
	combat.step(delta)
