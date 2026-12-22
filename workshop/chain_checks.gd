extends "res://workshop/feeding_checks.gd"

# One supply loop. Catch a shell crusher with cheap bait, then use the
# cut strips in both waters. No vendor or inventory injection of strips.
func run():
	await prepare()
	g.set_process(false)
	s.market_seed=4281
	s.tracked=-1
	g.sea.state.tier=2
	g.sea.state.hp=180.
	add_unit(6,3,1)
	s.supply=[1,9,2,3,12]
	s.best.resize(16)
	s.records.resize(16)
	s.best[15]=23.6
	g.normalize_records()
	check(s.supply==[1,9,2,3,12,0] and s.best[15]==23.6 and s.best[16]==0.,"preserve five bait inventory and old high score")
	var field=rod.feeding
	var catches=[]
	for id in range(22,26):
		var spec=field.PATCHES[id]
		var k:int=spec[1]
		var port:int=rod.Eco.PORT[k]
		var label:String=rod.FISH[k]
		g.sea.state.port=port
		g.sea.moor()
		var q:Vector2=spec[0]
		var beach:=q
		for j in 110:
			if g.land.height(beach)>.4:break
			beach+=Vector2.UP*.1
		await stand(beach,180.,-15.)
		var visits:=0
		for n in 10000:
			if field.visiting(id,n):visits+=1
		print("VISITS ",k," ",visits)
		check(absf(visits/10000.-rod.Eco.visit_chance(k,spec[3]))<.014,"local rate "+label)
		var absent:=false
		for cycle in range(216,2600):
			s.clock=20.*cycle-spec[2]+6.
			if not rod.in_season(k):continue
			if field.visiting(id,cycle):
				if absent:break
			else:
				rod.swim(28.,.016)
				absent=not field.patches[id].fish[0].visible and rod.species(q,5)!=k
		s.last_tide=g.day()
		g.life.sync()
		rod.swim(28.,.016)
		var p=field.patches[id]
		s.tracked=k
		s.bait=[1,5,4,5][k-16]
		var stock:int=s.supply[s.bait]
		g.eyes.look_at(Vector3(p.center.x,0.,p.center.y))
		rod.rig=rod.Eco.LAYERS[k]
		rod.step(.016)
		g.update_ui()
		check(absent and p.active and p.fish[0].visible,"only during a true passage "+label)
		check(g.hint_target()[2]==q,"shore marker "+label)
		print("CAST ",id," ",g.xy()," ",q," ",rod.aim," ",rod.cast_problem," ",rod.feeding_tip())
		if shots:
			var stamp:float=s.clock
			s.clock=[3650.,3910.,3910.,3985.][k-16]
			g.life.sync()
			var body_pos:Vector3=g.body.position
			var view:Vector2=beach+Vector2.UP*(4.2 if k!=19 else 3.1)
			g.set_physics_process(false)
			g.body.position=g.land.point(view,.15)
			g.eyes.look_at(Vector3(q.x,.16,q.y))
			g.overlay.hide()
			rod.swim(29.,.016)
			await picture("chain-shore-"+str(k))
			g.overlay.show()
			g.body.position=body_pos
			g.set_physics_process(true)
			s.clock=stamp
			g.life.sync()
			rod.swim(28.,.016)
			g.eyes.look_at(Vector3(p.center.x,0.,p.center.y))
			rod.step(.016)
			g.update_ui()
		if k in [16,19]:
			g.show_map(true)
			await picture("chain-map-"+str(k))
			g.show_map(false)
			g.eyes.look_at(Vector3(p.center.x,0.,p.center.y))
			rod.step(.016)
		rod.press()
		rod.release_cast()
		check(rod.state==rod.WAITING and rod.chosen==k and rod.resident!=null,"cast "+label)
		if rod.state!=rod.WAITING:break
		check(stock>0 and stock==s.supply[s.bait]+1,"one bait used "+label)
		if k==18:check(rod.nibbles.size()==3,"three knocks")
		if k in [17,19]:
			rod.step(rod.flight+.6)
			var before:float=rod.wait
			tap(KEY_X)
			check(rod.wait<before,"hunter chases strip "+label)
		for i in 940:
			if rod.state!=rod.WAITING:break
			rod.step(.02)
		check(rod.state==rod.BITE,"takes bait "+label)
		if rod.state!=rod.BITE:break
		rod.press()
		var turned:=false
		var double:=false
		var first:=0.
		var second:=0.
		for i in 1200:
			rod.fight(.016,rod.tension<.48 or (not rod.burst and rod.tension<.8))
			if rod.turned:turned=true
			if rod.second_run:double=true
			if rod.run_count==1:first=maxf(first,rod.run_left)
			if rod.run_count==2:second=maxf(second,rod.run_left)
			if rod.state==rod.IDLE:break
		if k==17:check(first>.96 and second<first*.8,"long first sprint")
		if k==18:check(double and second>0.,"double pulse")
		if k==19:check(turned,"reverses near end of first sprint")
		check(s.best[k]>0 and s.bag.size()>0 and s.bag.back().kind==k,"caught "+label)
		if s.bag.is_empty() or s.bag.back().kind!=k:break
		rod.reset()
		rod.dismiss_card()
		var it=s.bag.back()
		catches.append(it.duplicate(true))
		check(it.port==port and it.bait==[1,5,4,5][k-16],"individual history "+label)
		check((rod.price(it)>=15)==(k==18),"only echofin bonus "+label)
		m.open("journal")
		m.book.select_kind(k)
		await picture("chain-"+str(k))
		m.act("web")
		await picture("chain-web-"+str(k))
		g.close_panel()
		if k==16:
			g.sea.state.port=0
			g.sea.moor()
			it.locked=false
			m.open("store",h.first(6).id)
			await picture("chain-machine")
			m.act("pick")
			m.picker.choose_group()
			check(m.picker.page_range().any(func(j):return m.picker.groups[j]==16),"recipe opens on available catch")
			check(m.picker.yield_by_bait[5]==4,"shinglejaw preview")
			await picture("chain-recipe")
			m.act("pick_confirm")
			check(s.supply[5]==4 and s.bag.is_empty(),"made first strips")
			g.close_panel()
	if catches.size()==4:
		g.sea.state.port=0
		g.sea.moor()
		s.clock=3720.
		g.life.sync()
		check(s.supply[5]==2 and s.bag.back().locked,"two strips left and rare fish protected")
		m.open("bag")
		await picture("chain-bag")
		g.close_panel()
		var tank=h.first(5)
		tank.stored=catches
		s.bag.clear()
		h.render_all()
		h.swim(6.3)
		g.hands.equip(0)
		await photograph(g.land.point(tank.p+Vector2(.0,1.22),1.1),g.land.point(tank.p,.984),"chain-tank")
		if "--save-test" in OS.get_cmdline_user_args():
			g.save_game()
			check(g.restore() and s.supply[5]==2 and s.records[19].bait==5 and h.first(5).stored[2].kind==18,"persistent bait and catch")
	if "--save-test" in OS.get_cmdline_user_args():g.erase_save()
	print("TEST ERRORS ",errors)
	quit(errors)
