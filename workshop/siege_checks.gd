extends "res://workshop/breach_checks.gd"

var a
var h
const CENTER:=Vector2(-6,0)

func layout(player:Vector2):
	a.clear_shore()
	g.s.homes=[]
	g.s.hp=100.
	g.s.drops=[]
	a.combat.hurt=0.
	a.rules=a.PROFILES[1]
	a.raid=12.
	a.tide_end=13.
	a.next_wave=INF
	a.rng.seed=331
	g.body.position=g.land.point(player,.12)
	g.eyes.rotation_degrees=Vector3(-12.,90.,0.)

func spawn(p:Vector2):
	var f=a.creature(p)
	f.age=1.
	f.node.position=a.shore_position(p,.065)
	return f

func simulate(seconds:float,until_damage:=true):
	for i in ceili(seconds*30.):
		a.patrol(1./30.)
		a.combat.step(1./30.)
		if until_damage and g.s.hp<100.:return
		if i%20==0:await frames(1)

func run():
	if not "--demo-test" in OS.get_cmdline_user_args():quit(1);return
	shots="--screens" in OS.get_cmdline_user_args()
	g=load("res://demo/night_tide.tscn").instantiate()
	root.add_child(g)
	current_scene=g
	await frames(6)
	g.issue_kit()
	g.s.taught=true
	g.s.caught=4
	g.s.clock=2300.
	g.receipts.clear()
	g.set_process(false)
	g.set_physics_process(false)
	a=g.life
	h=g.home
	a.sync()
	layout(CENTER+Vector2(0,4))
	add_part(11,CENTER)
	h.first(11).dents=15
	h.render_all()
	await frames(3)
	var f=spawn(CENTER+Vector2(0,-3))
	await simulate(8.)
	print("wreck ",f.p," ",f.target.kind)
	check(g.s.hp<100. and h.first(11).dents==15,"disabled turret bypassed")
	layout(CENTER)
	add_part(0,CENTER)
	add_part(11,CENTER+Vector2(-3.2,0))
	h.first(11).dents=15
	h.render_all()
	await frames(3)
	f=spawn(CENTER+Vector2(-6,0))
	await simulate(8.,false)
	check(h.loss(h.first(0))>0,"bypasses wreck against occupied wall")
	layout(CENTER+Vector2(0,4))
	for i in 5:add_part(0,CENTER+Vector2((i-2)*4,0))
	h.render_all()
	await frames(3)
	f=spawn(CENTER+Vector2(0,-4))
	await simulate(.4,false)
	g.body.position=g.land.point(CENTER+Vector2(2.,-5.),.12)
	await simulate(4.)
	check(g.s.hp<100. and h.loss(h.first(0))==0,"player movement cancels detour")

	layout(CENTER+Vector2(0,4))
	for j in range(-2,3):add_part(0,CENTER+Vector2(j*4,0))
	h.render_all()
	await frames(3)
	f=spawn(CENTER+Vector2(0,-4))
	await simulate(21.)
	print("row ",f.p," ",f.target.kind)
	check(g.s.hp<100. and g.s.homes.all(func(item):return h.loss(item)==0),"long intact row flanked")
	layout(CENTER+Vector2(0,4))
	for j in range(-2,3):add_part(0,CENTER+Vector2(j*4,0))
	h.render_all()
	var weak=g.s.homes[2]
	h.hit_wall(weak,0,290)
	h.hit_wall(weak,2,290)
	await frames(3)
	f=spawn(CENTER+Vector2(0,-4))
	await simulate(15.)
	print("weak ",f.p," ",f.target.kind)
	check(not h.find_id(weak.id) and g.s.hp<100.,"shorter route through two nearly broken facades")
	layout(CENTER)
	for z in range(-1,2):
		for x in range(-1,2):
			if x or z:add_part(0,CENTER+Vector2(x,z)*4.)
	h.render_all()
	await frames(3)
	check(a.occupied_home(g.xy()).is_empty(),"courtyard floor is outside")
	f=spawn(CENTER+Vector2(-9.,0.))
	var room=g.s.homes[3]
	await simulate(10.)
	print("ring ",f.p," ",f.target.kind," ",room.get("wear"))
	check(h.loss(room)>0,"attacks enclosing wall")
	await simulate(130.)
	print("ring end ",f.p," ",f.target.kind," ",room.get("wear"))
	check(g.s.hp<100. and g.s.homes.size()==7,"breaks both skins then reaches courtyard")

	# A single-file arrival should fan out to both sides of the player.
	layout(CENTER)
	h.render_all()
	await frames(3)
	for i in 14:spawn(CENTER+Vector2(-4.-floorf(i/5.)*1.23,(i%5-2)*1.23))
	a.debug_ai=true
	g.hands.equip(2,false)
	await simulate(4.6,false)
	var near:=0
	var behind:=0
	for member in a.foes:
		if member.p.distance_to(CENTER)<1.62:
			near+=1
			if member.p.x>CENTER.x:behind+=1
	print("surround ",near," behind ",behind," waiting ",a.slots.waiting)
	check(near>=4 and near<=7 and behind>0 and a.slots.waiting>=3,"frontline arcs around the player and reserves the rear")
	g.message_timer=0.
	g.update_ui()
	if shots:await frames(56)
	await show("siege-ring")
	var live=a.foes.duplicate()
	for actor in live:
		if actor.p.distance_to(CENTER)<1.62:a.combat.hit(actor,10.,true)
	await simulate(2.8,false)
	check(a.foes.any(func(actor):return actor.p.distance_to(CENTER)<1.62),"waiting attackers fill the vacancies")
	layout(CENTER)
	add_part(0,CENTER)
	h.render_all()
	await frames(3)
	for j in 12:spawn(CENTER+Vector2(-4.-floorf(j/4.)*1.38,(j%4-1.5)*1.1))
	await simulate(6.,false)
	var total=h.loss(h.first(0))
	print("group wall ",total," waiting ",a.slots.waiting)
	check(total>0 and total<=90 and a.slots.waiting>=3,"three-wide attack front and reserve line")
	h.hit_wall(h.first(0),3,300)
	await frames(3)
	var peak:=0
	var queued:=false
	for i in 120:
		a.patrol(1./30.)
		a.combat.step(1./30.)
		peak=maxi(peak,a.slots.crossing)
		if a.slots.waiting>=3:queued=true
		if i==12:
			if shots:await frames(56)
			g.message_timer=0.
			g.update_ui()
			await show("siege-gate")
		if g.s.hp<100.:break
	print("gate peak ",peak," queued ",queued," hp ",g.s.hp)
	check(peak>0 and peak<=2 and queued and g.s.hp<100.,"breach admits a pair, followers wait")
	layout(CENTER)
	for z in range(-1,2):
		for x in range(-1,2):
			if x or z:add_part(0,CENTER+Vector2(x,z)*4.)
	h.render_all()
	await frames(3)
	for i in 10:spawn(CENTER+Vector2(-9.-floorf(i/4.)*1.52,(i%4-1.5)*1.23))
	await simulate(58.)
	print("pack court ",g.s.hp," rooms ",g.s.homes.size()," waiting ",a.slots.waiting)
	check(g.s.hp<100. and g.s.homes.size()<8,"group opens and crosses a sealed ring")

	layout(CENTER)
	for z in range(-1,2):
		for x in range(-1,2):
			if x or z:add_part(0,CENTER+Vector2(x,z)*4.)
	h.render_all()
	await frames(3)
	a.clear_shore()
	a.rules=a.PROFILES[0]
	g.trial.profile=1
	var reason:String=g.trial.start(g,10)
	check(reason.is_empty() and g.trial.active,"live trial inside the ring")
	await simulate(5.,false)
	g.message_timer=0.
	g.update_ui()
	if shots:await frames(60)
	await show("siege-yard")
	check(g.s.homes.any(func(item):return h.loss(item)>0),"actual trial spawns outside and attacks ring")
	g.trial.stop(g)
	check(g.s.homes.all(func(item):return h.loss(item)==0),"restored sealed courtyard after trial")
	layout(CENTER+Vector2(0,4))
	for j in range(-2,3):add_part(0,CENTER+Vector2(j*4,0))
	h.render_all()
	a.clear_shore()
	g.eyes.rotation_degrees=Vector3(-12.,0.,0.)
	await frames(3)
	g.trial.start(g,10)
	await simulate(1.4,false)
	g.message_timer=0.
	g.update_ui()
	await show("siege-row")
	await simulate(14.)
	check(g.s.hp<100. and g.s.homes.all(func(item):return h.loss(item)==0),"group moves around long row in live trial")
	g.trial.stop(g)
	var baseline=g.s
	var old_pose:Vector3=g.body.position
	var history=h.history
	var original=g.s.homes.duplicate(true)
	a.debug_ai=false
	key(KEY_ESCAPE)
	g.menu.act("trial_layout",g.trial.ROW)
	key(KEY_ESCAPE)
	check(not g.menu.visible and g.trial.layout==g.trial.CURRENT and is_same(g.s,baseline),"cancel unused preset on leaving pause")
	key(KEY_ESCAPE)
	g.update_ui()
	await show("trial-base")
	g.menu.act("trial_layout",g.trial.COURT)
	g.update_ui()
	await show("trial-layouts")
	check(g.trial.layout==g.trial.COURT and is_same(baseline,g.s) and not g.trial.active,"selecting layout does not edit the world")
	g.menu.act("trial",10)
	await frames(4)
	check(g.trial.active and g.s.homes.size()==8 and g.xy()==CENTER and a.debug_ai and a.foes.size()==10,"temporary courtyard from pause")
	await simulate(5.,false)
	check(g.s.homes.any(func(item):return h.loss(item)>0),"attack temporary courtyard")
	key(KEY_ESCAPE)
	g.update_ui()
	await show("trial-switch")
	g.menu.act("trial_layout",g.trial.ROW)
	await frames(4)
	var start:Vector2=a.foes[0].p
	check(g.s.homes.size()==5 and g.s.homes.all(func(item):return h.loss(item)==0) and a.foes.size()==10,"switch to intact row")
	key(KEY_ESCAPE)
	g.menu.act("trial_layout",g.trial.WEAK)
	await frames(4)
	check(g.s.homes.size()==5 and h.loss(g.s.homes[2])==580 and a.foes[0].p==start,"same formation and weak center")
	await simulate(9.)
	check(g.s.homes.size()==4 and g.s.hp<100.,"break through weakened row")
	key(KEY_ESCAPE)
	g.menu.act("trial_layout",g.trial.WRECK)
	await frames(4)
	check(g.s.homes.size()==1 and h.first(11).dents==15,"temporary wreck")
	await simulate(10.)
	check(g.s.hp<100. and h.first(11).dents==15,"pack passes the wreck")
	key(KEY_ESCAPE)
	g.menu.act("end_trial")
	check(is_same(g.s,baseline) and g.s.homes==original and h.history==history and g.body.position==old_pose and not a.debug_ai and g.trial.layout==0,"restore base, history, player and overlay after switching")
	a.clear_shore()
	g.erase_save()
	print("TEST ERRORS ",errors)
	quit(errors)
