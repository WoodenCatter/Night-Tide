extends "res://workshop/feeding_checks.gd"

const Finds=preload("res://demo/remnants.gd")

func force_roll(f,success:=true):
	for i in 1000:
		var phase:=i*.006
		if Finds.shore_roll(s.market_seed,g.day(),g.sea.state.port,phase)==success:
			f.phase=phase
			return
	check(false,"fixture has suitable phase")

func distribution():
	var counts:=[0,0,0]
	var shed:=0
	for world_seed in 10000:
		var rng:=RandomNumberGenerator.new()
		rng.seed=hash([world_seed,4,"shore"])
		var phase:=rng.randf_range(0.,TAU)
		for i in 3:
			if Finds.shore_roll(world_seed,4,[0,1,3][i],phase):counts[i]+=1
		if Finds.rolled([world_seed,"shed",14,1],Finds.FISH_CHANCE):shed+=1
	print("SAMPLE 10000 shore rolls by lineage ",counts," shed ",shed)
	for n in counts:check(abs(n-1000)<130,"shore incidence")
	check(abs(shed-2500)<170,"shed incidence")
	for port in 7:check(Finds.lineage(port)==[0,1,1,2,2,1,1][port],"lineage "+str(port))

func night_budget(mode:int,day:int):
	var rules=g.life.PROFILES[mode]
	var spawned:=0
	var loot:=0
	var blank:=0
	for world_seed in 1000:
		var rng:=RandomNumberGenerator.new()
		rng.seed=hash([world_seed,day,"shore"])
		if day!=2:rng.randf()
		var start:float=g.life.WARNING
		var end:float=start+rules.duration(rng,day)
		var previous:=loot
		var wave:=0
		while start<end:
			for landing in rules.arrivals(rng,day,wave,start,end):
				var phase:=rng.randf_range(0.,TAU)
				spawned+=1
				if Finds.shore_roll(world_seed,day,0,phase):loot+=1
			start+=rules.period
			wave+=1
		if previous==loot:blank+=1
	print("SAMPLE 1000 all defeated mode ",mode," day ",day," landed ",spawned," drops ",loot," blank nights ",blank)
	check(absf(float(loot)/spawned-Finds.SHORE_CHANCE)<.02,"nightly incidence")

func run():
	await prepare()
	g.set_process(false)
	g.set_physics_process(false)
	distribution()
	for mode in 2:
		for day in [2,4]:night_budget(mode,day)
	var a=g.life
	var c=a.combat
	var finds=g.remnants
	s.market_seed=3105
	s.clock=1440.*3+1100.
	s.last_tide=3
	s.mode=1
	s.bag=[]
	var money:int=s.money
	if "--save-test" in OS.get_cmdline_user_args():
		var legacy:Dictionary=s.duplicate(true)
		legacy.erase("remnants")
		legacy.erase("shore_finds")
		var file:=FileAccess.open(g.save_file,FileAccess.WRITE)
		file.store_var(legacy)
		file.close()
		check(g.restore() and s.remnants==[0,0,0] and finds.get_child_count()==0,"legacy save")
	a.begin_raid()
	var p:=Vector2(19,1)
	var f=a.creature(p)
	force_roll(f,false)
	c.hit(f,10.,true)
	check(s.shore_finds.is_empty(),"ordinary kill pays nothing")
	f=a.creature(p)
	force_roll(f)
	a.Intent.disengage(f)
	c.hit(f,10.,true)
	check(s.shore_finds.is_empty(),"returning enemy excluded")
	f=a.creature(p)
	force_roll(f)
	c.hit(f,1.,true)
	check(s.shore_finds.is_empty(),"nonlethal damage pays nothing")
	if "--save-test" in OS.get_cmdline_user_args():
		check(g.save_game(),"save before lethal hit")
		a.clear_shore()
		check(g.restore(),"reload before lethal hit")
		a.begin_raid(true)
		f=a.foes[0]
		check(Finds.shore_roll(s.market_seed,g.day(),0,f.phase),"same roll after raid restoration")
	c.hit(f,5.,true)
	c.hit(f,5.,false)
	check(s.shore_finds.size()==1 and finds.get_child_count()==1 and s.shore_finds[0].amount==1,"single world drop after two lethal hits")
	f=a.creature(p)
	force_roll(f)
	c.hit(f,10.,false)
	check(s.shore_finds.size()==1 and s.shore_finds[0].amount==2,"nearby drops stack")
	a.finish(false)
	if "--save-test" in OS.get_cmdline_user_args():
		s.shore_finds=[]
		check(g.restore() and s.shore_finds.size()==1 and finds.get_child_count()==1,"ground cluster restored after retreat")
	g.body.position=g.land.point(p,.1)
	g.hands.equip(0)
	check(g.trial.start(g,3)=="","trial starts")
	if g.trial.active:
		f=a.foes[0]
		force_roll(f)
		c.hit(f,5.,true)
		finds.collect()
		check(not finds.visible and g.s.shore_finds.size()==1 and g.s.remnants==[0,0,0],"trial cannot drop or collect")
		g.trial.stop(g)
	check(finds.visible and s.shore_finds.size()==1,"real finds return after trial")
	g.practice=true
	a.raid=20.
	f=a.creature(p)
	force_roll(f)
	c.hit(f,5.,true)
	a.clear_shore()
	finds.collect()
	g.practice=false
	check(s.remnants==[0,0,0] and s.shore_finds[0].amount==2,"practice isolated")
	g.sea.spawn_hunter()
	f=g.sea.foes[0]
	force_roll(f)
	c.hit(f,5.,true)
	check(g.sea.foes.is_empty() and s.shore_finds.size()==1 and s.shore_finds[0].amount==2,"no stranded loot from a sea chase")
	g.body.position=g.land.point(p+Vector2(3.,0.),.1)
	finds.collect()
	check(s.remnants==[0,0,0],"no distant pickup")
	g.body.position=g.land.point(p,.1)
	finds.collect()
	finds.collect()
	check(s.remnants==[2,0,0] and s.shore_finds.is_empty() and finds.get_child_count()==0,"proximity pickup once")
	if "--save-test" in OS.get_cmdline_user_args():
		check(g.restore() and s.remnants==[2,0,0] and finds.get_child_count()==0,"pickup persists")
	add_unit(11,-15.,2.)
	h.render_all()
	await wait(4)
	a.raid=20.
	var tower=h.first(11)
	f=a.creature(tower.p+Vector2(-6.,0.))
	force_roll(f)
	for i in 120:
		if a.foes.is_empty():break
		a.Sentry.update(a,tower,.033)
	check(a.foes.is_empty() and s.shore_finds.size()==1,"real turret kill drops a shard")
	a.clear_shore()
	for port in [1,3]:
		g.sea.state.port=port
		g.sea.ashore()
		a.outer_raid=true
		a.raid=20.
		var q:Vector2=g.sea.PORTS[port]+Vector2(0.,4.)
		f=a.creature(q)
		force_roll(f)
		c.hit(f,10.,true)
		var kind:=Finds.lineage(port)
		check(s.shore_finds.back().kind==kind and s.shore_finds.back().port==port,"outer drop "+str(port))
		g.body.position=g.sea.coast().walk_point(q,.08)
		finds.collect()
		check(s.remnants[kind]==1 and s.shore_finds.size()==1,"outer pickup at actual deck height "+str(port))
		a.clear_shore()
	g.sea.return_home()
	check(s.money==money and s.bag.is_empty(),"no subsidy or fish slot cost")
	s.mode=0
	s.calm=true
	for i in 3:
		var kind:int=Finds.FISH[i]
		var before:int=s.remnants[i]
		for world_seed in 100:
			s.market_seed=world_seed
			if Finds.rolled([world_seed,"shed",s.caught,kind],Finds.FISH_CHANCE):break
		rod.chosen=kind
		rod.length_cm=42.
		rod.weight_kg=2.
		rod.landed()
		rod.dismiss_card()
		check(s.remnants[i]==before+1 and s.bag.back().kind==kind,"peaceful echo byproduct "+str(i))
	var previous:Array=s.remnants.duplicate()
	s.caught=1
	finds.landed(1)
	s.caught=17
	finds.landed(0)
	check(s.remnants==previous,"no tutorial or ordinary fish yield")
	var patches:int=s.patches
	var plankton:int=s.supply[4]
	var med:int=s.med
	m.open("bag")
	var inv=m.inventory
	inv.activate("tab4")
	for i in 3:
		for j in inv.items.size():
			if inv.items[j].key=="scale"+str(i):
				inv.activate("cell"+str(j))
				break
		check(inv.items[inv.pick].key=="scale"+str(i),"inventory material "+str(i))
		await wait(2)
		inv.activate("use")
		check(s.remnants[i]==previous[i]-1,"one ingredient consumed "+str(i))
	check(s.patches==patches+2 and s.supply[4]==plankton+4 and s.med==med+1,"recipe outputs")
	g.close_panel()
	if "--save-test" in OS.get_cmdline_user_args():
		s.remnants.fill(0)
		check(g.restore() and s.remnants==[2,1,1] and s.med==med+1,"craft and balance saved together")
	check(finds.craft(2) and not finds.craft(2) and s.med==med+2,"empty stock blocked")
	if "--save-test" in OS.get_cmdline_user_args():g.erase_save()
	print("TEST ERRORS ",errors)
	quit(errors)
