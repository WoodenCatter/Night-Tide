extends "res://workshop/feeding_checks.gd"
func run():
	await prepare()
	g.set_process(false)
	s.market_seed=4281
	s.tracked=-1
	var field=rod.feeding
	g.sea.state.tier=2
	g.sea.state.hp=180.
	for id in [20,21]:
		var spec=field.PATCHES[id]
		var k:int=spec[1]
		var port:int=rod.Eco.PORT[k]
		g.sea.state.port=port
		g.sea.moor()
		var q:Vector2=spec[0]
		var side:float=-1. if id==20 else 1.
		var beach:=q
		for i in 100:
			if g.land.height(beach)>.45:break
			beach+=Vector2.RIGHT*.1*side
		await stand(beach,90.*side,-15.)
		var count:=0
		for n in 10000:
			if field.visiting(id,n):count+=1
		print("VISITS ",id," ",count)
		check(absf(count/10000.-rod.Eco.VISIT_CHANCE[rod.Eco.RARITY[k]]*spec[3])<.014,"stable visits "+str(k))
		var seen_empty:=false
		for cycle in range(216,1600):
			s.clock=20.*cycle-spec[2]+6.
			if not rod.in_season(k):continue
			if field.visiting(id,cycle):
				if seen_empty:break
			else:
				rod.swim(28.,.016)
				seen_empty=not field.patches[id].fish[0].visible
		s.last_tide=g.day()
		g.life.sync()
		rod.swim(28.,.016)
		var p=field.patches[id]
		check(p.active and seen_empty and p.fish[0].visible,"live visitor "+str(k))
		s.tracked=k
		s.bait=4 if id==20 else 3
		s.supply[s.bait]=24
		g.eyes.look_at(Vector3(p.center.x,0.,p.center.y))
		rod.rig=rod.Eco.LAYERS[k]
		rod.step(.016)
		g.update_ui()
		check(g.hint_target()[2]==q,"aim by current island")
		print("CAST ",id," ",g.xy()," ",q," ",rod.aim," ",rod.cast_problem," ",rod.feeding_tip())
		var prior:int=s.bait
		s.supply[2]=3
		s.bait=0 if id==20 else 2
		rod.observing=true
		rod.observe_step(.25)
		g.update_ui()
		check(g.water.material_override.get_shader_parameter("polarization")>.98,"observation suppresses glare")
		var seen=rod.observation()
		check(seen!=null and seen.kind==k,"identify before equipping bait")
		p.fish[0].hide()
		check(rod.observation()==null,"scope hides missing animal")
		p.fish[0].show()
		await picture("invertebrate-observe-"+str(k))
		rod.observing=false
		rod.observe_step(.25)
		check(g.water.material_override.get_shader_parameter("polarization")<.01,"normal water restored")
		s.bait=prior
		rod.press()
		rod.release_cast()
		check(rod.state==rod.WAITING and rod.chosen==k and rod.resident!=null,"hook local visitor "+str(k))
		if rod.state==rod.WAITING:
			rod.step(rod.flight+.88)
			var delay:float=rod.wait
			tap(KEY_X)
			check((rod.wait>delay if id==20 else rod.wait<delay),"different response to line motion")
			rod.step(.35)
			if id==20:check(rod.motion.fish.get_instance_shader_parameter("closed"),"startled clam folds shut")
		for i in 900:
			if rod.state!=rod.WAITING:break
			rod.step(.02)
		check(rod.state==rod.BITE,"contact and bite "+str(k))
		if rod.state==rod.BITE:
			rod.press()
			for i in 1200:
				rod.fight(.016,rod.tension<.48 or (not rod.burst and rod.tension<.8))
				if rod.state==rod.IDLE:break
		check(s.best[k]>0. and s.bag.size()>0 and s.bag.back().kind==k,"land "+str(k))
		rod.reset()
		rod.dismiss_card()
		m.open("journal")
		m.book.select_kind(k)
		await picture("invertebrate-"+str(k))
		m.act("web")
		var ev:=InputEventMouseButton.new()
		ev.button_index=MOUSE_BUTTON_LEFT
		ev.pressed=true
		ev.position=m.book.bait_rect(1).get_center()
		m.book._gui_input(ev)
		check(s.bait==1 and m.book.web,"equip alternative bait in food web")
		await picture("invertebrate-web-"+str(k))
		m.act("web")
		g.close_panel()
		g.show_map(true)
		await picture("invertebrate-map-"+str(k))
		g.show_map(false)
	if s.bag.size()==2:
		g.sea.state.port=0
		g.sea.moor()
		s.clock=3640.
		g.life.sync()
		var tank=h.first(5)
		tank.stored=s.bag.duplicate(true)
		s.bag.clear()
		h.render_all()
		h.swim(3.4)
		check(h.tank_fish.size()==2,"two new aquarium models")
		g.hands.equip(0)
		await photograph(g.land.point(tank.p+Vector2(.0,1.22),1.1),g.land.point(tank.p,.984),"invertebrate-tank")
		if "--save-test" in OS.get_cmdline_user_args():
			g.save_game()
			check(g.restore() and h.first(5).stored[0].port==2 and h.first(5).stored[1].port==3,"stored specimens retain habitat IDs")
	if "--save-test" in OS.get_cmdline_user_args():g.erase_save()
	print("TEST ERRORS ",errors)
	quit(errors)
