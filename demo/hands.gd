extends Node3D

const LABELS=["空手","鱼竿","激光器","打印枪","口粮","急救包","鱼饵"]
var g
var current:=0
var models:={}
var show_time:=0.
var motion:=0.
const GRILLED:=7
var consuming:=0
var use_progress:=0.
var serving:Dictionary={}
var sleeve:=Node3D.new()
const REST_POS:=Vector3(.292,-.239,-.542)

const Kit=preload("res://demo/equipment.gd")
const Laser=preload("res://demo/laser_tuning.gd")
const MUZZLE:=Vector3(0,.05,-.404)

func setup(game):
	g=game
	g.eyes.add_child(self)
	for i in [2,3,4,5]:
		var n:=Node3D.new()
		add_child(n)
		models[i]=n
		n.position=Vector3(.292,-.239,-.542)
		n.rotation.y=.29 if i==2 else (.085 if i==3 else -.23)
		if i==2:
			n.position=Vector3(.307,-.218,-.51)
			n.rotation.x=.095
		n.hide()
		Kit.new().build(n,i)

	add_child(sleeve)
	Kit.new().patient_arm(sleeve)
	sleeve.hide()
	var meal:=Node3D.new()
	add_child(meal)
	Kit.new().grilled(meal)
	models[GRILLED]=meal
	meal.hide()
	mount_mods()

func mount_mods():
	var gun=models[2]
	for child in gun.get_children():
		if child.name.begins_with("Upgrade"):
			gun.remove_child(child)
			child.queue_free()
	var parts:=Kit.new()
	if g.s.mods[0]:
		parts.tube(Vector3(0,.05,-.399),Vector3(0,.05,-.453),.05,Kit.DARK,.041,16,.026)
		parts.tube(Vector3(0,.05,-.414),Vector3(0,.05,-.422),.052,Kit.ICE,-1.,16,.026)
	if g.s.mods[1]:
		for i in 5:
			parts.box(Vector3(0,.099,-.204+i*.019),Vector3(.089,.034,.011),Kit.AMBER,.005,-.26)
	if g.s.mods[2]:
		for x in [-.053,.053]:
			parts.tube(Vector3(x,-.004,-.133),Vector3(x,-.004,.029),.019,Kit.DARK)
			parts.tube(Vector3(x,-.004,.029),Vector3(x,-.004,.036),.015,Kit.ICE)
	if g.s.laser_tier:
		var tint:String=Laser.TINT[g.s.laser_tier]
		parts.tube(Vector3(0,.04,.102),Vector3(0,.04,.107),.028,tint,-1.,24,.023)
		for j in g.s.laser_tier:
			parts.box(Vector3(-.062,.04,.007-.024*j),Vector3(.006,.026,.012),tint,.002)
	if not parts.tools.is_empty():parts.finish(gun,"Upgrade",true)

func muzzle()->Vector3:
	return models[2].to_global(MUZZLE+Vector3.FORWARD*(.049 if g.s.mods[0] else 0.))

func equip(index:int,toggle:=true):
	cancel_use()
	g.life.combat.held=false
	if toggle and index==current:index=0
	if index in [1,3] and not g.s.issued:
		g.note("先找入职专员领工具")
		return
	if index==3 and (g.sea.state.afloat or g.sea.far_island()):
		g.note("只能在双鳍岛住宅区建造")
		return
	if index==2 and not g.has_laser():
		g.note("快捷栏为空   ·   先去完成海边试钓")
		return
	if g.life.raid>=0. and index in [1,3]:
		g.note("等潮鸣平息后再使用")
		return
	if g.school.state!=0 and index!=current:
		g.note("已收线")
	g.seat.finish()
	g.home.cancel()
	g.school.show_rod=index==1
	g.school.reset()
	current=index
	for id in models:models[id].visible=current==id
	show_time=.21
	g.tone(483,.065)

func use():
	match current:
		1:g.school.press()
		2:
			g.life.combat.held=true
			g.life.pulse()
		3:g.home.select_target()
		4,5:begin_use(current)

func cancel_use():
	if not consuming:return
	var prop:Node3D=models[consuming]
	prop.position=REST_POS
	prop.rotation=Vector3(0,-.23,0)
	if consuming==GRILLED:prop.hide()
	sleeve.hide()
	consuming=0
	use_progress=0.
	serving={}

func begin_use(kind:int,fish:Dictionary={}):
	if consuming:return
	if kind==5:
		if g.s.med<=0:g.note("急救包已用完");return
		if g.s.hp>=100.:g.note("生命值已满");return
	else:
		if kind==4 and g.s.meals<=0:g.note("口粮已用完");return
		if g.s.food>=100.:g.note("已经吃饱了");return
	if kind==GRILLED:
		equip(0)
		serving=fish
		models[GRILLED].show()
	elif current!=kind:equip(kind,false)
	consuming=kind
	use_progress=0.
	show_time=0.
	g.message_timer=0.
	g.tone(344.,.065)

func complete_use():
	var kind:=consuming
	var fish:=serving
	cancel_use()
	var s=g.s
	match kind:
		4:
			if s.meals<=0 or s.food>=100.:return
			s.meals-=1
			s.food=minf(s.food+40.,100.)
			if s.meals==0:equip(0)
			g.changed("吃了一份口粮   ·   剩余 %d 份"%s.meals)
		5:
			if s.med<=0 or s.hp>=100.:return
			s.med-=1
			s.hp=minf(s.hp+50.,100.)
			if s.med==0:equip(0)
			g.changed("已使用急救包   ·   生命 %d"%ceili(s.hp))
		GRILLED:
			for i in s.bag.size():
				if not is_same(s.bag[i],fish):continue
				if fish.locked or s.food>=100.:return
				s.bag.remove_at(i)
				if g.school.Eco.toxic(fish):
					s.hp=maxf(1.,s.hp-g.school.Eco.TOXIC_DAMAGE)
					s.food=minf(100.,s.food+g.school.Eco.TOXIC_MEAL)
					g.changed("绯膜中毒    ·    生命 %d    饱食 %d"%[ceili(s.hp),ceili(s.food)])
				else:
					s.food=minf(100.,s.food+g.menu.MEAL_FOOD)
					g.changed("吃了烤鱼   ·   饱食 %d"%ceili(s.food))
				return

func use_step(dt:float):
	var previous:=use_progress
	use_progress=minf(1.,previous+dt/(1.9 if consuming==5 else 1.45))
	var t:=use_progress
	var prop:Node3D=models[consuming]
	var lift:=smoothstep(.02,.38,t)*(1.-smoothstep(.76,1.,t))
	var press:=smoothstep(.34,.5,t)*(1.-smoothstep(.68,.8,t))
	if consuming==5:
		sleeve.show()
		sleeve.position=Vector3(-.04,-.246,-.536)+Vector3.DOWN*.45*(1.-lift)
		prop.position=REST_POS.lerp(Vector3(-.065,-.074,-.495),lift)-Vector3.UP*.059*press
		prop.rotation=Vector3(-.27*lift,-.23+.33*lift,.64*lift)
	else:
		var sip:=sin(PI*clampf((t-.34)/.42,0.,1.)*2.)*.012
		var to_mouth:=Vector3(.077,-.175+sip,-.369) if consuming==4 else Vector3(.096,-.192+sip,-.372)
		prop.position=REST_POS.lerp(to_mouth,lift)
		prop.rotation=Vector3((.59 if consuming==4 else .22)*lift+.12*press,-.23,.23*lift)
	if previous<.43 and t>=.43:g.tone(610. if consuming==5 else 185.,.07)
	if previous<.68 and t>=.68:g.tone(835. if consuming==5 else 146.,.1)
	if t>=1.:complete_use()

func animate(dt:float):
	visible=not g.in_map and not g.life.scene_mode and g.home.chosen<0
	show_time=maxf(0.,show_time-dt)
	motion+=dt*(2. if g.body.velocity.length()<.3 else 8.)
	position.y=-.28*pow(show_time/.21,2.)+sin(motion)*.004
	position.x=.003*cos(motion*.5)
	var kick:=clampf(g.life.flash/.19,0.,1.) if current==2 else 0.
	rotation.x=.055*kick*kick
	position.z=.029*kick*kick

	if consuming and not (g.menu.visible or g.in_map or g.life.scene_mode):use_step(dt)
