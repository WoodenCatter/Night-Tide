extends "res://workshop/feeding_checks.gd"

func run():
	await prepare()
	g.set_process(false)
	s.market_seed=4281
	var eco=rod.Eco
	var regions=eco.Regions
	var field=rod.feeding
	g.sea.state.tier=2
	g.sea.state.hp=180.
	for k in rod.FISH.size():
		check(rod.catch_models[k].mesh.get_surface_count()==1 and eco.HOURS_ACTIVE[k].size()>0 and eco.PLATES[k].size()==4 and eco.INTEREST[k].size()==rod.BAIT.size() and eco.mass(k,eco.SIZE_CM[k],1.)>0.,"schema "+str(k))
	var west:=0
	var east:=0
	for cycle in 10000:
		if field.visiting(10,cycle):west+=1
		if field.visiting(13,cycle):east+=1
	check(east>west*2.8 and east<west*4.4,"one lineage, different local abundance")
	for item in [[13,4],[14,2],[15,3],[17,1],[18,4]]:
		var id:int=item[0]
		var bait:int=item[1]
		var spec=field.PATCHES[id]
		var k:int=spec[1]
		var port:int=regions.local_port(spec[0])
		var label:String=rod.FISH[k]
		g.sea.state.port=port
		g.sea.moor()
		var beach:Vector2=spec[0]
		for i in 96:
			if g.land.height(beach)>.36:break
			beach+=Vector2.DOWN*.1
		await stand(beach,0.,-15.)
		s.tracked=k
		s.bait=bait
		s.supply[bait]=30
		for n in range(216,2400):
			s.clock=n*20.-spec[2]+6.
			if rod.in_season(k) and field.visiting(id,n):break
		s.last_tide=g.day()
		g.life.sync()
		rod.swim(29.,.02)
		var p=field.patches[id]
		check(p.active and p.fish[0].visible and p.fish[0].position.y<0.,"alive "+label)
		check(g.hint_target()[2].distance_to(spec[0])<.1,"local mark "+label)
		g.eyes.look_at(Vector3(p.center.x,0.,p.center.y))
		rod.step(.016)
		g.update_ui()
		print("CAST ",id," ",g.xy()," ",p.center," ",rod.aim," ",rod.feeding_tip()," ",rod.cast_problem)
		rod.press()
		rod.release_cast()
		check(rod.state==rod.WAITING and rod.chosen==k and rod.resident!=null,"bank cast "+label)
		for i in 730:
			if rod.state!=rod.WAITING:break
			rod.step(.02)
		check(rod.state==rod.BITE,"natural bite "+label)
		var split:=false
		if rod.state==rod.BITE:
			rod.press()
			for i in 1200:
				rod.fight(.016,rod.tension<.48 or (not rod.burst and rod.tension<.8))
				if rod.second_run:split=true
				if rod.state==rod.IDLE:break
		if k==11:check(split,"glasswing double run")
		check(s.best[k]>0. and s.bag.size()>0 and s.bag.back().kind==k and s.tracked<0,"record "+label)
		rod.reset()
		rod.dismiss_card()
		m.open("journal")
		m.book.select_kind(k)
		if k==11 or k==13:await picture("regional-book-"+str(k))
		m.act("web")
		if k==10 or k==12:await picture("regional-web-"+str(k))
		m.act("web")
		g.close_panel()
	s.clock=2180.
	g.life.sync()
	check(rod.species(regions.GLASS_SITES[3][0],2)==10 and rod.species(regions.YARD_SITES[3][0],1)==12,"regional residents")
	check(rod.species(regions.YARD_SITES[3][0],4)<0 and rod.species(regions.GLASS_SITES[2][0],4)<0,"no roll bypass for rare species")
	check(rod.species(Vector2(-161,59),1)==-1,"offshore deep channel has no shelf fish")
	for f in s.bag:f.locked=false
	g.sea.state.port=0
	g.sea.moor()
	m.open("bag")
	await picture("regional-bag")
	g.close_panel()
	add_unit(6,3,1)
	m.open("store",h.first(6).id)
	m.act("pick")
	var picker=m.picker
	picker.page_turn(1)
	picker.choose_group()
	check(picker.selected.size()==4 and not picker.selected.has(0),"exclude star echo")
	check(picker.yield_by_bait==[0,8,6,7,5,0],"all four local recipes")
	await picture("regional-recipes")
	m.act("pick_confirm")
	check(s.bag.size()==1 and s.bag[0].kind==7,"only echo retained")
	if "--save-test" in OS.get_cmdline_user_args():g.erase_save()
	print("TEST ERRORS ",errors)
	quit(errors)
