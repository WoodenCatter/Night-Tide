extends "res://workshop/feeding_checks.gd"

func run():
	await prepare()
	g.set_process(false)
	s.market_seed=4281
	s.tracked=-1
	var field=rod.feeding
	for id in range(10,13):
		var spec=field.PATCHES[id]
		var k:int=spec[1]
		var count:=0
		for n in 10000:
			if field.visiting(id,n):count+=1
		print("VISITS ",k," ",count)
		check(absf(count/10000.-rod.Eco.VISIT_CHANCE[rod.Eco.RARITY[k]]*spec[3])<.013,"visit rate "+str(k))
		var bait:int=3 if k==9 else 4
		s.bait=bait
		s.supply[bait]=30
		var beach:Vector2=spec[0]
		for i in 100:
			if g.land.height(beach)>.4:break
			beach+=Vector2.LEFT*.1 if k==8 else Vector2.DOWN*.1
		g.sea.state.port=0 if k==8 else 1
		g.sea.state.tier=2
		await stand(beach,0.,-15.)
		var p=field.patches[id]
		var missed:=false
		for cycle in range(216,1800):
			s.clock=cycle*20.-spec[2]+6.
			if not rod.in_season(k):continue
			if not field.visiting(id,cycle):
				rod.swim(36.,.016)
				missed=not p.active and not p.fish[0].visible
			elif missed:break
		s.last_tide=g.day()
		g.life.sync()
		rod.swim(36.,.016)
		check(missed and p.active and p.fish[0].visible,"time and rarity gate "+str(k))
		var f=field.select_fish(p.center,bait)
		check(f!=null and f.kind==k and field.select_fish(p.center,bait)==f,"resident persists "+str(k))
		g.eyes.look_at(Vector3(p.center.x,0.,p.center.y))
		rod.step(.016)
		g.update_ui()
		print("CAST ",beach," ",g.xy()," ",rod.aim," ",p.center," ",rod.cast_problem," ",rod.feeding_tip())
		rod.press()
		rod.release_cast()
		check(rod.state==rod.WAITING and rod.chosen==k and rod.resident==f,"bank cast "+str(k))
		for i in 720:
			if rod.state in [rod.BITE,0]:break
			rod.step(1./30.)
		if rod.state==rod.BITE and rod.chosen==k:
			rod.press()
			for i in 1200:
				rod.fight(.016,rod.tension<.48 or (not rod.burst and rod.tension<.8))
				if rod.state==rod.IDLE:break
		check(s.best[k]>0. and not s.bag.is_empty() and s.bag.back().kind==k,"catch & record "+str(k))
		rod.reset()
		rod.swim(37.,.016)
		check(not p.active and not p.fish[0].visible,"no duplicate "+str(k))
		rod.dismiss_card()
		m.open("journal")
		m.book.select_kind(k)
		await picture("marine-"+str(k))
		m.act("web")
		await picture("marine-web-"+str(k))
		m.act("web")
		g.close_panel()
	if s.bag.size()==3:
		check(s.bag[0].locked and s.bag[2].locked,"protect scarce catches")
		check(not rod.Eco.can_process(s.bag[0]) and rod.Eco.can_process(s.bag[1]),"echo and native processing")
		m.open("bag")
		await picture("marine-bag")
		g.close_panel()
		g.sea.state.port=0
		var rack=h.first(h.RACK)
		await stand(Vector2(-4.78,-.37),0.,-10.)
		var shelf=h.objects[rack.id]
		g.eyes.look_at(shelf.to_global(Vector3(.33,1.49,0.)))
		tap(KEY_R)
		check(rack.get("rack_page",0)==1 and shelf.get_node("Trophies").get_child_count()==mini(7,rod.FISH.size()-7)+3,"new species trophy shelf")
		tap(KEY_E)
		check(m.visible and m.mode=="journal" and m.book.kind==8,"open jelly directly from second shelf")
		g.close_panel()
		var tank=h.first(5)
		tank.stored=s.bag.duplicate(true)
		s.bag.clear()
		h.render_all()
		h.swim(6.)
		check(h.tank_fish.size()==3,"tank models")
		s.clock=3600.
		g.life.sync()
		await photograph(g.land.point(tank.p+Vector2(.1,1.44),1.22),g.land.point(tank.p,1.),"marine-tank")
		if "--save-test" in OS.get_cmdline_user_args():
			g.save_game()
			check(g.restore() and h.first(5).stored.size()==3 and h.first(h.RACK).get("rack_page",0)==1 and s.records[9].has("kg"),"save and load new species")
	if "--save-test" in OS.get_cmdline_user_args():g.erase_save()
	print("TEST ERRORS ",errors)
	quit(errors)
