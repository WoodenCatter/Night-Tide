extends "res://workshop/feeding_checks.gd"

func aim(p:Vector2,q:Vector2):
	await stand(p,0.,-15.)
	g.eyes.look_at(Vector3(q.x,0.,q.y))
	rod.swim(3.)
	rod.step(.016)
	g.update_ui()
	print(p," to ",q," aims ",rod.aim," ",rod.cast_problem)

func run():
	await prepare()
	g.set_process(false)
	s.clock=3447.
	s.tracked=2
	s.supply=[1,14,8,2]
	g.normalize_modules()
	check(s.supply==[1,14,8,2,0,0],"old inventory appends empty plankton and strip slots")
	add_unit(4,3,0)
	add_unit(6,5,0)
	add_unit(2,7,0)
	h.render_all()
	g.life.sync()
	s.bait=2
	await aim(Vector2(-7,-28),Vector2(-12,-32.4))
	check(rod.castable and "有毒" not in rod.feeding_tip(),"west green feeding patch")
	await picture("eco-west")
	rod.press()
	rod.release_cast()
	check(rod.state==rod.WAITING and rod.chosen==2 and not rod.toxic_catch,"west grazer safe")
	rod.landed()
	rod.dismiss_card()
	await aim(Vector2(-7,-28),Vector2(-3,-33))
	check(rod.castable and "有毒" in rod.feeding_tip(),"east signs before cast")
	await picture("eco-east")
	rod.press()
	rod.release_cast()
	check(rod.state==rod.WAITING and rod.chosen==2 and rod.toxic_catch,"east grazer toxic")
	if rod.state!=rod.WAITING:
		quit(1)
		return
	rod.landed()
	rod.tick_card(.32)
	g.update_ui()
	await picture("eco-catch")
	check(s.bag.size()==2 and not s.bag[0].toxic and s.bag[1].toxic,"individual toxicity")
	tap(KEY_J)
	g.update_ui()
	await settle()
	await press_button(m.top_actions.get_child(-2))
	check(m.book.web and m.book.kind==2,"open food web")
	await picture("eco-journal")
	for k in 5:
		m.book.select_kind(k)
		await settle()
		check(m.book.kind==k and m.book.web,"food chain "+str(k))
	await picture("eco-wing")
	g.close_panel()
	for fish in s.bag:fish.locked=false
	m.open("store",h.first(5).id)
	m.act("put",1)
	check(h.tank_fish[0][0].get_instance_shader_parameter("toxic"),"tank red marks")
	m.act("take",0)
	m.open("store",h.first(2).id)
	m.act("put",1)
	g.save_game()
	if "--save-test" in OS.get_cmdline_user_args():
		check(g.restore() and h.first(2).stored[0].toxic,"saved individual keeps toxicity")
	m.act("take",0)
	m.open("sell")
	m.picker.choose_group()
	check(m.picker.selected.size()==1 and m.picker.income==3 and rod.price(s.bag[1])==0,"exclude toxic catch from sales")
	m.open("store",h.first(6).id)
	m.act("bait",1)
	check(s.bag.size()==2,"toxic material refused")
	var wing=sample(3)
	wing.kind=4
	s.bag.append(wing)
	m.act("pick")
	m.picker.choose_group()
	check(m.picker.yield_by_bait==[0,0,5,0,4,0],"plankton recipe and toxic exclusion")
	await settle()
	await picture("eco-bait")
	m.picker.commit()
	check(s.bag.size()==1 and s.bag[0].toxic and s.supply[4]==4,"batch excludes toxic")
	s.bag.append(sample(2))
	s.hp=80.
	s.food=42.
	m.open("store",h.first(4).id)
	await settle()
	await press_button(m.list.get_child(1).get_child(0).get_child(-1))
	check(m.risky_fish!=null and s.hp==80 and s.food==42 and s.bag.size()==2,"grill warns first")
	await picture("eco-grill")
	await press_button(m.footer.get_child(0))
	check(m.risky_fish==null and s.bag.size()==2,"cancel risk")
	m.act("cook",0)
	m.act("eat_risk")
	g.hands.use_step(1.6)
	check(s.hp==62 and s.food==62 and s.bag.size()==1,"toxic meal effect")
	m.open("store",h.first(4).id)
	m.act("cook",0)
	g.hands.use_step(1.6)
	check(s.food==100. and s.hp==62 and s.bag.is_empty(),"healthy meal unchanged")
	var risk=sample(2)
	risk.toxic=true
	s.bag=[risk]
	s.food=0.
	s.hp=9.
	m.open("store",h.first(4).id)
	m.act("cook",0)
	m.act("eat_risk")
	g.hands.use_step(1.6)
	check(s.hp==1 and s.food==20.,"nonlethal demo floor")
	g.close_panel()
	s.bait=3
	tap(KEY_Q)
	check(s.bait==4,"cycle to plankton")
	await aim(Vector2(-31,9),Vector2(-36,6.3))
	rod.press()
	rod.release_cast()
	check(rod.state==rod.IDLE and s.supply[4]==4,"wrong habitat refunds bait")
	s.tracked=1
	# Target the visible reef pod. Blind plankton casts now depend on the tide.
	s.clock=3449.5
	await aim(Vector2(-44,-12.8),Vector2(-49,-8))
	check(rod.castable and rod.aim_advice(1)=="钓点合适" and rod.feeding.select_fish(Vector2(-49,-8),4)!=null,"reef accessible")
	rod.press()
	rod.release_cast()
	check(rod.state==rod.WAITING and rod.chosen==1 and s.supply[4]==3,"plankton targets filter feeder")
	rod.reset()
	s.clock=3977.
	s.hp=84.
	s.food=71.
	s.bait=3
	s.last_tide=3
	g.life.sync()
	await aim(Vector2(-31,9),Vector2(-38,10))
	g.message_timer=0.
	s.tracked=3
	g.update_ui()
	check("将至" in rod.feeding_tip() and rod.feeding.nearest(Vector2(-38,10))==null,"prey appears before feeding bonus")
	var hunters=rod.feeding.nearest(Vector2(-38,10),true)
	var depth:float=hunters.fish[0].position.y
	await picture("eco-cue")
	s.clock=3980.
	rod.swim(5.)
	rod.step(.016)
	g.life.sync()
	g.update_ui()
	check(rod.feeding_match(Vector2(-38,10),3)!=null and "将至" not in rod.feeding_tip(),"shrimp feeding window opens")
	check(hunters.fish[0].position.y>depth,"fish rise towards shrimp")
	await picture("eco-night")
	rod.press()
	rod.release_cast()
	check(rod.chosen==3 and rod.nibbles.size()==2,"shrimp hunter tests twice")
	rod.reset()
	s.clock=1440.*2+358.
	rod.swim(6.)
	check(rod.feeding.nearest(Vector2(-38,10),true)!=null and not rod.in_season(3,2.),"last shrimp pulse before sunrise")
	s.clock+=2.
	rod.swim(6.5)
	check(rod.feeding.nearest(Vector2(-38,10),true)==null and rod.feeding_match(Vector2(-38,10),3)==null,"no shrimp cue or feeding bonus at sunrise")
	s.clock=1440.*2+538.
	rod.swim(7.)
	check(not rod.in_season(4,2.) and rod.in_season(4),"morning activity ends on time")
	if "--save-test" in OS.get_cmdline_user_args():g.erase_save()
	print("TEST ERRORS ",errors)
	quit(errors)
