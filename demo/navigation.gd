extends Node3D

const Rock=preload("res://island/gull_rock.gd")
const Skiff=preload("res://demo/skiff.gd")
const Strider=preload("res://demo/strider.gd")
const Regions=preload("res://island/regions.gd")
const Outer=preload("res://island/outer_island.gd")
const Satellite=preload("res://island/satellite.gd")
const PORTS:=Regions.DOCKS
var coasts:=[]
func coast():
	return coasts[state.port]

func destination()->int:
	if state.get("waypoint",-1)>=0:return state.waypoint
	if g.s.tracked>=0:return g.school.Eco.port_for(g.s.tracked,state.port)
	return 1 if state.port==0 else 0

func waypoint(id:int):
	if id<0 or id>=PORTS.size():return
	state.waypoint=-1 if state.waypoint==id else id
	g.tone(661.,.065)
	g.save_game()

func lights(night:bool):
	for site in coasts:
		if site:
			for lamp in site.lamps:lamp.light_energy=2.1 if night else 0.
const NAMES:=["空泊位","公司近岸艇","商人远航艇"]
const PRICE:=[0,18,68]
const MAX_HP:=[0.,100.,180.]
const SPEED:=[0.,4.2,5.5]
const DEFAULT:={"tier":0,"hp":0.,"port":0,"afloat":false,"p":Vector2.ZERO,"yaw":PI,"attack":16.,"seen":false,"waypoint":-1,"visited":1}
var g
var rock:=Rock.new()
var hull:=Node3D.new()
var wheel:Node3D
var speed_needle:Node3D
var hull_needle:Node3D
var outboard:Node3D
var propeller:Node3D
var motor:=AudioStreamPlayer.new()
var wake:=preload("res://demo/skiff_wake.gd").new()
var state:Dictionary
var speed:=0.
var wreck:=0.
var foes:=[]
var mist:=0.
var yaw_input:=0.
var last_impact:=0.
var danger:=0.
var sky_tint:=Color("c4adc3")

func setup(game):
	g=game
	add_child(rock)
	rock.build()
	coasts=[null,rock]
	# Bake the exact sampled shore profiles used by the walkable mesh.
	var samples:=Outer.SAMPLES
	var relief:=Image.create(samples*(PORTS.size()-2),samples,false,Image.FORMAT_RF)
	var positions:=PackedVector4Array()
	for id in range(2,PORTS.size()):
		var site:Outer=Satellite.new(id) if id>=Regions.BELL else Outer.new(id)
		add_child(site)
		site.build()
		coasts.append(site)
		relief.blit_rect(site.seabed,Rect2i(0,0,samples,samples),Vector2i((id-2)*samples,0))
		positions.append(Vector4(site.center.x,site.center.y,Regions.REGION_ID[id],id))
	g.water.material_override.set_shader_parameter("shore_height",ImageTexture.create_from_image(relief))
	g.water.material_override.set_shader_parameter("origins",positions)
	# The south channel remains in the same world as the residential plot.
	g.water.material_override.set_shader_parameter("gull_enabled",true)
	g.water.mesh.size=Vector2(1550,1550)
	g.water.position.z=80.
	add_child(hull)
	add_child(motor)
	if not g.mute:motor.stream=Skiff.motor_sound()
	add_child(wake)
	restore_voyage()

func restore_voyage():
	sea_clear()
	rock.set_alignment(g.atlas.scope.initial_offset(g))
	wreck=0.
	speed=0.
	yaw_input=0.
	if not g.s.has("voyage"):g.s.voyage=DEFAULT.duplicate()
	state=g.s.voyage
	state.merge(DEFAULT)
	if state.port<0 or state.port>=PORTS.size():state.port=0
	if state.waypoint< -1 or state.waypoint>=PORTS.size():state.waypoint=-1
	if state.seen:state.visited|=2
	state.visited|=1<<state.port
	rebuild()
	if state.afloat:
		if state.hp<=0.:
			g.s.hp=100.
			state.port=0
			state.afloat=false
			moor()
		else:
			hull.position=Vector3(state.p.x,0,state.p.y)
			hull.rotation=Vector3(0,state.yaw,0)
			position_driver()
			g.eyes.rotation=Vector3(-.12,state.yaw,0)
	elif state.port!=0:ashore()

func parked(port:int)->Vector2:
	return PORTS[port]+Vector2(2.62,0)

func rebuild():
	for part in hull.get_children():
		hull.remove_child(part)
		part.queue_free()
	hull.visible=state.tier>0
	if state.tier:
		var helm:=Skiff.build(hull,state.tier)
		wheel=helm.get_node("Wheel")
		speed_needle=helm.get_node("SpeedNeedle")
		hull_needle=helm.get_node("HullNeedle")
		outboard=helm.get_node("Stern/Outboard")
		propeller=outboard.get_node("Propeller")
		sync_helm()
	else:
		wheel=null
		speed_needle=null
		hull_needle=null
		outboard=null
		propeller=null
	if not state.afloat:moor()

func sync_helm():
	if not wheel:return
	wheel.rotation.z=yaw_input*.98
	outboard.rotation.y=-yaw_input*.44
	# Both dials sweep clockwise from the lower left, with zero at rest.
	speed_needle.rotation.z=deg_to_rad(115.-230.*clampf(absf(speed)/SPEED[state.tier],0.,1.))
	hull_needle.rotation.z=deg_to_rad(115.-230.*clampf(state.hp/MAX_HP[state.tier],0.,1.))

func moor():
	state.p=parked(state.port)
	state.yaw=PI if state.port==0 else 0.
	speed=0.
	yaw_input=0.
	sync_helm()
	hull.position=Vector3(state.p.x,0,state.p.y)
	hull.rotation=Vector3(0,state.yaw,0)

func purchase(tier:int)->String:
	if state.tier>=tier:return "已有同级或更好的船"
	if g.s.money<PRICE[tier]:return "信用点不足"
	if state.afloat or state.port!=0:return "请先返回双鳍岛"
	g.s.money-=PRICE[tier]
	state.tier=tier
	state.hp=MAX_HP[tier]
	rebuild()
	g.receipts.gain("boat",NAMES[tier])
	return "已交付至南岸栈桥    ·    跟随指南针上的小船，靠近后按 E 登船"

func near_pier()->bool:
	return not state.afloat and g.xy().distance_to(PORTS[state.port])<4.6

func far_island()->bool:
	return not state.afloat and state.port!=0

func berth()->int:
	for i in PORTS.size():
		if state.p.distance_to(parked(i))<7.3:return i
	return -1

func exposed()->bool:
	return Regions.local_port(state.p)<0

func interact()->bool:
	if state.afloat:
		if g.school.state:return true
		var to:=berth()
		if to<0:
			g.note("靠近栈桥的青色泊灯才能离船")
			return true
		state.port=to
		state.afloat=false
		state.seen=state.seen or to==1
		state.visited|=1<<to
		if to==state.waypoint:state.waypoint=-1
		sea_clear()
		moor()
		ashore()
		g.changed(Regions.PLACE[to]+"    ·    "+Regions.HINTS[to] if to else "已返回双鳍岛南岸")
		return true
	if not near_pier() or g.school.state:return false
	if not state.tier:
		g.note("补给机出售近岸艇，橙旗下的商人出售远航艇")
		return true
	if not g.s.taught or g.life.raid>=0.:
		g.note("请先完成入职并等潮鸣平息")
		return true
	if state.hp<=0.:
		g.note("船体破损，按 R 使用修补套件")
		return true
	g.hands.equip(0)
	state.afloat=true
	state.attack=randf_range(10.,36.)
	speed=0.
	position_driver()
	g.eyes.rotation=Vector3(-.14,state.yaw,0)
	g.changed("白天外海有毒雾，请谨慎出航" if not g.night() else "夜间航道开放    ·    留意海面的动静")
	return true

func return_home():
	if g.life.outer_raid:g.life.clear_shore()
	g.hands.equip(0)
	sea_clear()
	state.afloat=false
	state.port=0
	moor()
	g.safe_return()
	g.save_game()

func ashore():
	g.body.position=Vector3(PORTS[state.port].x,1.,PORTS[state.port].y)
	g.body.velocity=Vector3.ZERO
	g.eyes.rotation=Vector3(.175 if state.port>=2 else -.12,PI if state.port else 0.,0.)

func position_driver():
	g.body.position=hull.position+hull.basis.z*.89+Vector3.UP*.055
	g.body.velocity=Vector3.ZERO

func repair():
	if not state.tier or g.school.state or (not near_pier() and not state.afloat):return
	if absf(speed)>.1 or not foes.is_empty():
		g.note("停稳并清除附近威胁后才能修船")
		return
	if state.hp>=MAX_HP[state.tier]:
		g.note("船体完好")
		return
	if g.s.patches<1:
		g.note("需要一份修补套件，可在补给站领取或购买")
		return
	g.s.patches-=1
	state.hp=MAX_HP[state.tier]
	sync_helm()
	g.changed("船体已修复    ·    余 %d 份套件"%g.s.patches)

func wait_for_dark():
	if not far_island() or not near_pier() or g.night() or g.school.state:return
	g.s.clock=(g.day()-1)*1440.+1080.
	g.s.fatigue=0.
	g.s.food=maxf(0.,g.s.food-8.)
	g.life.sync()
	g.life.begin_raid()

func hit(amount:float):
	if wreck>0.:return
	state.hp=maxf(0.,state.hp-amount)
	sync_helm()
	danger=.44
	g.tone(95,.19)
	if state.hp<=0.:sink()

func sink():
	if wreck>0.:return
	g.hands.equip(0)
	wreck=2.7
	speed=0.
	sea_clear()
	g.note("船体破裂，落水了！" if state.hp<=0. else "毒雾中失去意识…")
	state.hp=0.
	sync_helm()

func drift(dt:float):
	wreck=maxf(0.,wreck-dt)
	hull.position.y-=dt*1.25
	hull.rotation.z+=dt*.43
	g.body.position.y=move_toward(g.body.position.y,-1.72,dt*1.35)
	g.eyes.rotation.z=lerpf(g.eyes.rotation.z,.34,dt*2.3)
	if wreck<=0.:
		state.afloat=false
		state.port=0
		g.s.hp=100.
		g.safe_return()
		moor()
		g.changed("已在主岛醒来    ·    残艇在南岸，带修补套件按 R 修复")

func drive(dt:float,throttle:float,steer:float,brake:bool):
	var cheap:bool=state.tier==1
	var offshore:=exposed()
	var target:float=throttle*SPEED[state.tier]*(.48 if throttle<0 else 1.)
	if cheap and offshore:target*=.85
	speed=move_toward(speed,0. if brake else target,dt*(7. if brake else (1.9 if throttle==0 else 2.65)))
	yaw_input=lerpf(yaw_input,steer,minf(1.,dt*7.))
	var turn:float=yaw_input*dt*(1.24 if cheap else 1.58)
	if cheap and offshore and absf(speed)>.2:turn+=dt*.032*sin(g.ticks*1.5)
	state.yaw+=turn
	g.eyes.rotation.y+=turn
	var heading:=Vector2(-sin(state.yaw),-cos(state.yaw))
	var next:Vector2=state.p+heading*speed*dt
	var bow:=next+heading*signf(speed)*1.68
	var clear:bool=Regions.WATER_BOUNDS.has_point(next)
	for p in [next,bow]:
		if g.land.height(p)>-.47:clear=false
		for i in PORTS.size():
			var local:Vector2=p-PORTS[i]
			var along:=local.y if i==0 else -local.y
			if absf(local.x)<2.32 and along> -14. and along<2.2:clear=false
	if clear:
		state.p=next
		if cheap and offshore:state.hp=maxf(0.,state.hp-absf(speed)*dt*.43)
	elif absf(speed)>.001:
		if absf(speed)>1.1 and last_impact<=0. and berth()<0:
			hit(17. if cheap else 4.)
			last_impact=2.
		speed=0.
		if berth()<0 and last_impact<=0.:g.note("浅礁或航区边界    ·    倒车转向")
	last_impact=maxf(0.,last_impact-dt)
	hull.position=Vector3(state.p.x,.037*sin(g.ticks*2.1),state.p.y)
	var rocking:=.036 if cheap and offshore else .016
	hull.rotation=Vector3(rocking*sin(g.ticks*2.5),state.yaw,rocking*cos(g.ticks*1.7)+yaw_input*.012*speed)
	sync_helm()
	propeller.rotate_z(speed*dt*13.)
	position_driver()
	wake.step(dt,state,speed,Skiff.BEAM[state.tier],propeller.global_position,outboard.rotation.y)
	if state.hp<=0.:sink()

func sea_clear():
	for f in foes:f.node.queue_free()
	foes.clear()
	g.life.combat.marked=null
	wake.clear()

func spawn_hunter():
	var f:=Strider.model(self,hull.position-hull.basis.z*12.)
	f.merge({"p":Vector2(f.node.position.x,f.node.position.z),"phase":randf()*TAU,"stun":0.,"hit":0.,"windup":0.,"strength":4.,"threat":0.,"age":0.,"side":1. if randf()<.5 else -1.},true)
	foes.append(f)
	g.note("水下有东西在追船！   ·   按 2 取出激光器")
	g.tone(175,.41)

func hunt(dt:float):
	if not exposed() or not g.night() or g.s.calm:
		if not foes.is_empty():sea_clear()
		return
	if foes.is_empty():
		state.attack-=dt
		if state.attack<=0.:
			spawn_hunter()
			state.attack=randf_range(40.,64.)
		return
	var f=foes[0]
	f.age+=dt
	f.stun=maxf(0.,f.stun-dt)
	f.hit=maxf(0.,f.hit-dt)
	var closing:=smoothstep(0.,5.,f.age)
	var angle:float=f.side*(closing*1.12+.14*sin(f.age*1.63))
	var radius:float=lerpf(12.,3.55,closing)+.42*f.hit-1.68*f.windup
	var offset:Vector3=Vector3.FORWARD.rotated(Vector3.UP,state.yaw-angle)*radius
	f.node.position=hull.position+offset
	f.node.position.y=-.22+.11*sin(g.ticks*4.)+.46*f.windup
	f.node.rotation.y=atan2(-offset.x,-offset.z)
	f.p=Vector2(f.node.position.x,f.node.position.z)
	if f.age>=5. and f.hit<=0. and f.stun<=0.:
		f.windup+=dt
		if f.windup>.72:
			f.windup=0.
			f.hit=2.6
			hit(28. if state.tier==1 else 9.)
			if wreck>0.:return
	Strider.pose(f,g.ticks)
	if f.age>14.:sea_clear()

func update_motor():
	if g.mute:return
	if not state.afloat or wreck>0. or g.menu.visible or g.in_map:
		if motor.playing:motor.stop()
		return
	var power:float=absf(speed)/SPEED[state.tier]
	motor.volume_db=-30.+power*10.
	motor.pitch_scale=(.85+.74*power)*(1. if state.tier==2 else 1.13+.022*sin(g.ticks*8.))
	if not motor.playing:motor.play()

func step(dt:float):
	update_motor()
	rock.beacon.rotation.y=g.ticks*.62
	rock.beam.visible=g.night()
	for id in range(2,coasts.size()):coasts[id].animate(g.ticks)
	lights(g.night())
	danger=maxf(0.,danger-dt)
	var toxic:bool=state.afloat and exposed() and not g.night() and wreck<=0.
	mist=move_toward(mist,1. if toxic else 0.,dt*.65)
	g.env.fog_density=.0034+mist*.037
	g.env.fog_light_color=sky_tint.lerp(Color("bdcb85"),mist)
	g.water.material_override.set_shader_parameter("exposure_mist",mist)
	if wreck>0.:
		drift(dt)
		return
	if not state.afloat:return
	var throttle:=float(Input.is_key_pressed(KEY_W))-float(Input.is_key_pressed(KEY_S))
	var steer:=float(Input.is_key_pressed(KEY_A))-float(Input.is_key_pressed(KEY_D))
	if g.school.state:throttle=0.;steer=0.
	drive(dt,throttle,steer,Input.is_key_pressed(KEY_SPACE) or g.school.state)
	if wreck>0.:return
	if toxic:
		g.s.hp=maxf(0.,g.s.hp-dt*5.)
		if g.s.hp<=0.:
			sink()
			return
	hunt(dt)

func hint()->String:
	if wreck>0.:return ""
	var repair_hint:=""
	if state.tier and state.hp<MAX_HP[state.tier] and absf(speed)<=.1 and foes.is_empty():
		repair_hint="    ·    R  修补" if g.s.patches else "    ·    缺修补套件"
	if state.afloat:
		if not foes.is_empty():return "左键   射击    ·    命中可打断扑咬" if g.hands.current==2 else "海袭   ·   按 2 取出激光器，瞄准发光的背鳍"
		if berth()>=0:return "E   下船    ·    W   出航"+repair_hint
		if exposed() and not g.night():return "外海毒雾    ·    生命 −5 / 秒    ·    尽快驶入近岸"
		if g.school.show_rod:return g.school.hint()
		return "W / S   进退     A / D   转向     空格   刹车"+repair_hint
	if g.life.raid>=0.:return "潮鸣期间无法登船   ·   2 取出激光器"
	if not state.tier:return "南岸泊位    ·    补给站或流浪商人处可购船"
	if state.hp<=0.:return "残艇"+repair_hint
	var text:="E   登船    ·    %s    %d / %d"%[NAMES[state.tier],ceili(state.hp),MAX_HP[state.tier]]+repair_hint
	if far_island() and not g.night():text+="    ·    F  歇到夜晚"
	return text
