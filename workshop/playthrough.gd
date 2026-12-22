extends SceneTree
var g
var errors:=0
var shots:=false

func _initialize():
	call_deferred("run")

func check(ok:bool,msg:String):
	if not ok:
		print("FAIL ",msg)
		errors+=1
	else:print("OK ",msg)

func frames(count:int):
	for n in count:await physics_frame

func show(title:String):
	if not shots:return
	await frames(3)
	await g.snap(title)

func stand(p:Vector2,yaw:float,pitch:float):
	g.body.position=g.land.point(p,.16)
	g.body.velocity=Vector3.ZERO
	g.eyes.rotation_degrees=Vector3(pitch,yaw,0.)
	await frames(18)

func key(code:Key):
	var event:=InputEventKey.new()
	event.keycode=code
	event.pressed=true
	g._unhandled_input(event)

func mouse(down:bool):
	var event:=InputEventMouseButton.new()
	event.button_index=MOUSE_BUTTON_LEFT
	event.pressed=down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func walk_key(code:Key,down:bool):
	var e:=InputEventKey.new()
	e.keycode=code
	e.physical_keycode=code
	e.pressed=down
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func retrieve_laser():
	var rod=g.school
	var bait:int=g.s.supply[g.s.bait]
	var records=g.s.records.duplicate(true)
	mouse(true)
	mouse(false)
	check(rod.snag and rod.resident==null,"dedicated salvage cast")
	key(KEY_ESCAPE)
	check(not rod.snag and not g.has_laser(),"aborted salvage stays available")
	mouse(true)
	mouse(false)
	for j in 390:
		if rod.state==rod.BITE:break
		await process_frame
	check(rod.snag and rod.state==rod.BITE and not rod.motion.fish.visible,"snag without a fish")
	mouse(true)
	var raised:=false
	for j in 620:
		if not rod.snag:break
		if rod.progress>=1. and not raised:
			raised=rod.recovered.visible
			await show("salvage")
		await process_frame
	mouse(false)
	await frames(5)
	check(raised and g.has_laser() and not rod.recovered.visible,"laser alone hauled out")
	check(g.s.caught==2 and g.s.bag.size()==2 and not g.fish_card.visible and records==g.s.records,"no fish or record for salvage")
	check(g.s.supply[g.s.bait]==bait and g.receipts.active[0][0]=="laser","bait intact and laser receipt")
	await show("salvage-result")

func run():
	shots="--screens" in OS.get_cmdline_user_args()
	g=load("res://demo/night_tide.tscn").instantiate()
	root.add_child(g)
	current_scene=g
	await frames(6)
	g.issue_kit()
	var h=g.home
	var s=g.s
	var catch=g.school
	var m=g.menu
	# Tests use a separate user:// scratch slot.
	check(g.test_mode,"isolated")
	if not g.test_mode:
		quit(1)
		return
	for k in range(9):
		var invalid=h.pieces(k,Vector2(11.49,0),1,-1)
		check(h.validate(invalid,1,g.xy())!="","footprint outside "+str(k))
	h.begin(0)
	h.place()
	check(s.homes.is_empty() and s.kit[0]==1,"invalid place consumes nothing")
	h.cancel()
	await stand(Vector2(-6,5),0,-18.)
	key(KEY_B)
	m.act("place",0)
	await show("ghost")
	h.place()
	check(s.homes.size()==1 and s.kit[0]==0,"printed cabin")
	if s.homes.is_empty():
		quit(1)
		return
	var p:Vector2=s.homes[0].p
	print("cabin ",p)
	await stand(p+Vector2(0,3.3),0,-20.)
	key(KEY_E)
	await frames(26)
	walk_key(KEY_W,true)
	await frames(42)
	walk_key(KEY_W,false)
	check(g.xy().distance_to(p)<1.1,"walk through door")
	await stand(p+Vector2(1,1),0,-42.)
	h.begin(1)
	print("bed position ",h.aim," ",h.why)
	h.place()
	check(h.first(1)!=null,"bed placed inside")
	if h.first(1)==null:
		quit(1)
		return
	await stand(p+Vector2(0.,.9),-29.,-38.)
	key(KEY_E)
	check(not m.visible and "交班" in g.message,"bed unavailable before checking back with specialist")
	g.close_panel()
	await stand(p+Vector2(3.95,6.5),31.,-5.)
	await show("home")
	h.change_wall(1,0,0)
	check(s.homes[0].walls[0]==1,"last external door protected")
	h.change_wall(1,2,2)
	check(s.homes[0].walls[2]==2,"window")
	h.begin(0,1)
	h.turn=1
	await stand(Vector2(2,8),0,-18.)
	h.place()
	check(h.first(0).r==1 and h.rect(h.first(0)).encloses(h.rect(h.first(1))),"room moves with furniture")
	h.undo()
	check(h.first(0).p==p,"undo")
	h.pack(1)
	check(s.homes.size()==2,"occupied room protected")
	await stand(Vector2(-31,9),90,-14.)
	key(KEY_F)
	for i in 3:
		if i==2:await retrieve_laser()
		mouse(true)
		mouse(false)
		check(catch.state==1,"cast "+str(i))
		for j in 720:
			if catch.state==2:break
			await process_frame
		check(catch.state==2,"bite")
		if i==0:await show("bite")
		mouse(true)
		var n:=0
		while catch.state==3 and n<880:
			if catch.tension>.68:mouse(false)
			if catch.tension<.2:mouse(true)
			await physics_frame
			n+=1
		mouse(false)
		print("reel frames ",n," state ",catch.state)
	check(s.bag.size()==3 and s.caught==3 and g.life.host.visible and not m.visible,"ready for handover")
	if s.bag.size()!=3:
		quit(1)
		return
	check(g.has_laser() and not s.handover,"salvage before report")
	g.report_shift()
	m.open("bag")
	m.act("lock",0)
	await show("bag")
	m.open("sleep",2)
	m.act("sleep")
	await frames(297)
	check(g.day()==2 and g.docked() and h.first(0).scratched,"night one and supply")
	await stand(Vector2(16,1),-90.,-2.)
	await frames(105)
	check(g.terminal_ready(),"landed before trade")
	await show("supply")
	key(KEY_E)
	check(m.mode=="trade","trade input")
	m.act("claim")
	m.act("claim")
	check(s.claim==2 and s.meals==3,"once per day")
	var cash:int=s.money
	m.act("buy",0)
	check(s.money==cash and s.supply[1]>=20 and m.pending.text=="确认购买","no charge before confirmation")
	m.act("buy",0)
	check(s.money==cash-1,"confirmed exactly once")
	m.act("sellall")
	check(m.mode=="sell" and s.bag.size()==3,"all sales preview before settlement")
	m.act("pick_confirm")
	check(not s.taught and s.money>=22 and s.bag.size()==1 and s.bag[0].locked,"locked fish protected")
	m.act("shop_tab",1)
	m.act("module",5)
	m.act("module",5)
	m.act("close")
	var mark=h.claw_mark()
	var dest:Vector3=mark.point+mark.normal*2.
	await stand(Vector2(dest.x,dest.z),rad_to_deg(atan2(mark.normal.x,mark.normal.z)),0.)
	check(g.dialogue.visible and not s.taught,"exterior conversation")
	key(KEY_1)
	await frames(17)
	check(s.taught,"confirmed scratches")
	await stand(Vector2(-1,6),0,-32.)
	h.begin(5)
	h.place()
	var tank=h.first(5)
	check(tank!=null,"tank")
	if tank:
		m.open("store",tank.id)
		m.act("put",0)
		check(s.bag.is_empty() and h.first(5).stored.size()==1,"store")
		m.act("close")
		h.pack(tank.id)
		check(h.first(5)!=null,"occupied tank protected")
	h.repair(h.first(0))
	m.act("close")
	g.save_game()
	var money=s.money
	s.money=0
	check(g.restore() and s.money==money and s.homes.size()==3 and h.first(5).stored[0].locked,"save/load")
	var bad=h.pieces(0,Vector2(10,4),0,1)
	check(h.validate(bad,1,g.xy())!="","cannot move room out of plot")
	check(catch.species(Vector2(-12,-32),2)==2,"kelp recipe")
	check(catch.species(Vector2(-35,8),3)==-1,"night bait rejected in daylight")
	g.life.begin_sleep(2520.)
	g.rest.animate(3.)
	check(g.life.raid>=0. and g.minute()==1080.,"sunset wake")
	await stand(Vector2(-28,9),90.,-9.)
	g.life.raid=9.99
	await frames(48)
	await show("tide")
	key(KEY_2)
	check(g.life.foes.size()==3,"first group")
	for i in 500:
		if g.life.raid<0.:break
		if not g.life.foes.is_empty():
			g.eyes.look_at(g.life.foes[0].node.global_position+Vector3.UP*.6)
			g.life.pulse()
		g.life.step(.12)
	check(g.life.raid<0. and g.life.foes.is_empty(),"tide cleared")
	check(catch.species(Vector2(-35,8),3)==3,"lantern after dark")
	key(KEY_M)
	await frames(2)
	check(g.in_map,"map opens")
	key(KEY_M)
	await frames(2)
	check(not g.in_map,"return from map")
	await stand(Vector2(-31,9),90,-15.)
	s.clock=2640.
	g.life.sync()
	await show("night")
	s.fatigue=0.
	for i in 3:
		var target:float=g.day()*1440.+390.
		for j in 3:
			if g.docked():break
			g.life.begin_sleep(target)
			g.rest.animate(3.)
		check(g.docked(),"wake day "+str(g.day()))
		if i<2:
			g.life.begin_sleep((g.day()-1)*1440.+1080.)
			g.rest.animate(3.)
			for step in 1000:
				if g.life.raid<0.:break
				g.life.step(.12)
			check(g.life.raid<0.,"unopposed tide disperses")
	check(g.day()==5,"day five")
	g.erase_save()
	print("TEST ERRORS ",errors)
	quit(errors)
