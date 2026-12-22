extends "res://workshop/feeding_checks.gd"

func run():
	await prepare()
	g.set_process(false)
	s.market_seed=4281
	s.erase("sightings")
	g.normalize_records()
	check(s.sightings.is_empty() and not rod.compared(),"no invented location on legacy save")
	s.tracked=7
	g.sea.state.tier=2
	g.sea.state.hp=180.
	m.open("journal")
	m.book.select_kind(7)
	var ev:=InputEventMouseButton.new()
	ev.pressed=true
	ev.button_index=MOUSE_BUTTON_LEFT
	ev.position=m.book.PORT_MARKS[2]
	m.book._gui_input(ev)
	check(g.sea.destination()==2 and g.hint_target()[1]=="琉璃湾岛","choose second habitat in field journal")
	g.close_panel()
	for id in [13,10]:
		var field=rod.feeding
		var spec=field.PATCHES[id]
		var port:int=rod.Eco.Regions.local_port(spec[0])
		g.sea.state.waypoint=-1
		g.sea.state.port=port
		g.sea.moor()
		var beach:Vector2=spec[0]
		for i in 100:
			if g.land.height(beach)>.4:break
			beach+=Vector2.DOWN*.1
		await stand(beach,0.,-15.)
		s.bait=4
		s.supply[4]=26
		for cycle in range(216,1800):
			s.clock=cycle*20.-spec[2]+6.
			if field.visiting(id,cycle) and rod.in_season(7):break
		s.last_tide=g.day()
		g.life.sync()
		rod.swim(36.,.016)
		var p=field.patches[id]
		g.eyes.look_at(Vector3(p.center.x,0.,p.center.y))
		rod.step(.016)
		rod.press()
		rod.release_cast()
		for i in 750:
			if rod.state!=rod.WAITING:break
			rod.step(.02)
		if rod.state!=rod.BITE or rod.chosen!=7:
			check(false,"missing real bite "+str(port))
			quit(1)
			return
		rod.landed()
		check(s.bag.back().port==port and s.sightings[7][port].count==1 and s.sightings[7][port].best==s.bag.back().cm,"per-island record "+str(port))
		check(rod.compared()==(id==10) and rod.landing.compared==(id==10),"both shores required "+str(port))
		rod.dismiss_card()
	m.open("journal")
	m.book.select_kind(7)
	await picture("lineage")
	g.close_panel()
	s.bag.clear()
	if "--save-test" in OS.get_cmdline_user_args():
		g.save_game()
		s.sightings.clear()
		check(g.restore() and rod.compared() and s.records[7].port in [1,2],"comparison persists without specimens")
		g.erase_save()
	print("TEST ERRORS ",errors)
	quit(errors)
