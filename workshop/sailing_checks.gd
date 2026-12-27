extends "res://workshop/playthrough.gd"

func run():
	shots="--screens" in OS.get_cmdline_user_args()
	seed(17019)
	g=load("res://demo/night_tide.tscn").instantiate()
	# Keep passing visitors at the Gull Rock test cast reproducible.
	g.s.market_seed=17019
	root.add_child(g)
	current_scene=g
	if not g.test_mode:
		quit(1)
		return
	await frames(6)
	g.issue_kit()
	g.s.homes=g.home.pieces(0,Vector2(-6,0),0,-1)
	g.s.next+=1
	g.s.homes=g.home.pieces(1,Vector2(-7,0),0,-1)
	g.s.next+=1
	g.home.render_all()
	g.receipts.clear()
	var s=g.s
	var sea=g.sea
	var ship=sea.state
	var rod=g.school
	s.taught=true
	s.caught=3
	s.money=500
	s.clock=1840.
	g.life.sync()
	g.life.carrier.position.y=5.64
	g.menu.open("trade")
	g.menu.act("boat",1)
	check(ship.tier==0 and s.money==500,"company confirmation")
	g.menu.act("boat",1)
	check(ship.tier==1 and s.money==482,"company sale")
	g.close_panel()
	await stand(Vector2(-12,34),180.,-10.)
	walk_key(KEY_W,true)
	await frames(219)
	walk_key(KEY_W,false)
	print("WALK ",g.body.position)
	check(sea.near_pier(),"walk from main island onto dock")
	sea.ashore()
	g.eyes.rotation_degrees=Vector3(-8,180,0)
	await frames(24)
	check(sea.near_pier() and g.body.is_on_floor() and g.body.position.y>0.,"main dock solid")
	g.receipts.clear()
	g.message_timer=0.
	g.body.position.z-=3.6
	g.eyes.rotation_degrees=Vector3(-19,202,0)
	await show("south-pier")
	key(KEY_E)
	check(ship.afloat,"E boards")
	if not ship.afloat:
		quit(1)
		return
	walk_key(KEY_W,true)
	await frames(25)
	walk_key(KEY_W,false)
	check(ship.p.y>50.,"W accelerates")
	for i in 120:
		g.ticks+=.05
		sea.drive(.05,1.,0.,false)
	check(sea.exposed(),"open sea")
	for i in 25:sea.step(.05)
	check(s.hp<95. and sea.mist>.6 and sea.foes.is_empty(),"toxic day")
	await show("day-fog")
	s.clock=2540.
	s.last_tide=2
	s.hp=100.
	g.life.sync()
	for i in 40:sea.step(.05)
	check(sea.mist==0. and s.hp==100.,"night clear")
	key(KEY_M)
	await show("sea-chart")
	key(KEY_M)
	s.bait=0
	key(KEY_1)
	mouse(true)
	mouse(false)
	check(rod.state==rod.WAITING,"cast from stopped boat")
	key(KEY_ESCAPE)
	g.hands.equip(0)
	ship.attack=.01
	sea.step(.05)
	await frames(2)
	check(sea.foes.size()==1,"one sea predator")
	var before:float=ship.hp
	for i in 120:sea.hunt(.05)
	check(ship.hp<before and s.hp==100.,"bites hull")
	if sea.foes.size():
		key(KEY_2)
		await frames(14)
		g.eyes.look_at(sea.foes[0].node.global_position+Vector3.UP*.61)
		await show("sea-hunt")
		for i in 8:
			g.life.delay=0.
			g.life.combat.fire()
			if sea.foes.is_empty():break
		check(sea.foes.is_empty(),"laser hits attacker")
	g.hands.equip(0)
	key(KEY_F)
	ship.yaw=PI
	# Keep the ship aligned on the channel for the benchmark.
	for i in 700:
		g.ticks+=.05
		sea.drive(.05,1.,0.,false)
		if ship.p.y>135.:break
	print("APPROACH ",ship.p," hp ",ship.hp)
	g.message_timer=0.
	await show("helm")
	for i in 300:
		g.ticks+=.05
		sea.drive(.05,1.,0.,false)
		if ship.p.y>178.:break
	for i in 15:sea.drive(.05,0.,0.,true)
	check(ship.hp>0. and ship.hp<50. and sea.berth()==1,"worn boat reaches Gull Rock")
	key(KEY_E)
	await frames(24)
	check(sea.far_island() and g.body.is_on_floor() and g.body.position.y>0.,"disembark at lit pier")
	if not sea.far_island():
		print(ship)
		quit(1)
		return
	g.message_timer=0.
	await show("gull")
	walk_key(KEY_W,true)
	await frames(224)
	walk_key(KEY_W,false)
	check(g.xy().y>192. and g.body.is_on_floor(),"walk from pier to lighthouse path")
	await show("gull-path")
	var beach:=Vector2(-6,183)
	while g.land.height(beach)<.45 and beach.y<199.:beach.y+=.1
	await stand(beach,0,-13)
	s.bait=0
	g.hands.equip(1,false)
	await frames(5)
	print("CAST ",beach," ",rod.castable," ",rod.cast_problem," ",rod.aim)
	check(rod.species(beach,0)==5 and rod.species(beach,3)==6 and rod.species(Vector2(-38,10),0)<5,"regional catch table")
	for k in [5,6]:
		s.bait=0 if k==5 else 3
		s.supply[3]=5
		mouse(true)
		mouse(false)
		for i in 800:
			if rod.state in [rod.BITE,0]:break
			rod.step(1./30.)
		check(rod.state==rod.BITE and rod.chosen==k,"real bite "+str(k))
		if rod.state==rod.BITE:
			rod.landed()
			check(s.best[k]>0. and s.bag.back().kind==k,"bag & journal "+str(k))
			await show("gull-fish-"+str(k))
			rod.dismiss_card()
	g.menu.open("journal")
	g.menu.book.select_kind(6)
	await frames(3)
	await show("gull-notes")
	g.close_panel()
	s.clock=3400.
	g.life.sync()
	check(rod.species(beach,3)==-1,"day excludes ribbon")
	sea.ashore()
	await frames(14)
	key(KEY_F)
	check(g.night() and g.life.outer_raid and g.life.raid>=0.,"waiting stops at the local tide")
	g.life.finish(false)
	key(KEY_E)
	check(ship.afloat and is_zero_approx(ship.yaw),"return heading")
	sea.hit(200.)
	check(sea.wreck>0.,"water fall")
	for i in 58:sea.step(.05)
	check(not ship.afloat and ship.port==0 and ship.hp==0. and g.xy().length()<45.,"main island respawn")
	sea.ashore()
	s.patches=1
	key(KEY_R)
	check(ship.hp==100. and s.patches==0,"dock repair")
	s.clock=(s.market_day-1)*1440.+570.
	g.life.sync()
	g.menu.open("outfitter")
	g.menu.act("boat",2)
	g.menu.act("boat",2)
	check(ship.tier==2 and ship.hp==180. and s.money==414,"merchant upgrade")
	g.close_panel()
	g.receipts.clear()
	g.message_timer=0.
	g.body.position.z-=3.5
	g.eyes.rotation_degrees=Vector3(-21,216,0)
	await show("skiff")
	key(KEY_E)
	for i in 470:sea.drive(.05,1.,0.,false)
	check(ship.hp==180. and sea.berth()==1,"merchant fast crossing without wear")
	key(KEY_E)
	check(sea.far_island(),"merchant lands")
	s.clock=(g.day()-1)*1440.+1280.
	s.last_tide=g.day()
	g.life.sync()
	g.message_timer=0.
	g.eyes.rotation_degrees=Vector3(10,180,0)
	await show("gull-night")
	key(KEY_E)
	s.calm=true
	walk_key(KEY_W,true)
	for i in 480:sea.step(.05)
	print("RETURN ",ship.p," ",ship.hp)
	walk_key(KEY_W,false)
	check(sea.berth()==0 and ship.hp==180. and sea.foes.is_empty(),"night return across channel")
	key(KEY_E)
	check(not ship.afloat and ship.port==0,"disembark back home")
	key(KEY_E)
	for i in 60:sea.drive(.1,1.,0.,false)
	check(sea.exposed(),"depart again")
	if "--save-test" in OS.get_cmdline_user_args():
		g.save_game()
		var position:Vector2=ship.p
		ship.p=Vector2.ZERO
		ship.hp=13.
		check(g.restore(),"voyage reload")
		ship=sea.state
		check(ship.afloat and ship.hp==180. and ship.p==position and g.xy().distance_to(position)<1.,"restore ship and player together")
	g.menu.open("pause")
	g.menu.act("rescue")
	check(ship.port==0 and not ship.afloat and g.xy().length()<45.,"rescue also moves boat")
	s.hp=1.
	sea.ashore()
	key(KEY_E)
	for i in 55:sea.drive(.1,1.,0.,false)
	s.clock=(g.day()-1)*1440.+720.
	sea.step(.25)
	check(sea.wreck>0. and s.hp==0.,"fatal exposure")
	for i in 60:sea.step(.05)
	check(s.hp==100. and not ship.afloat and ship.port==0,"recover from fog")
	await frames(48)
	if "--save-test" in OS.get_cmdline_user_args():g.erase_save()
	print("TEST ERRORS ",errors)
	quit(errors)
