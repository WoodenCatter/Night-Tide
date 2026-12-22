extends "res://workshop/feeding_checks.gd"

func run():
	await prepare()
	g.set_process(false)
	var eco=rod.Eco
	check(eco.possible(4,4,false,true) and eco.possible(4,1,false,true),"two baits for duskwing")
	check(eco.interest(2,3,true,true,false,true)<40,"grazers ignore shrimp")
	check(eco.interest(6,1,false,true,true,true)>=65 and eco.interest(6,1,false,true,false,true)<65,"moving bait entices hunter")
	check(eco.interest(6,1,true,true,false,true)>=65,"well placed passive offering")
	for k in rod.FISH.size():
		var choices:=0
		for b in rod.BAIT.size():
			if eco.possible(k,b):choices+=1
		check(choices>=2,"alternative baits "+str(k))
	rod.depth_at_aim=3.
	tap(KEY_G)
	check(rod.rig==0 and is_equal_approx(rod.hook_depth(),.18) and rod.layer_gap(8)==0,"upper rig")
	tap(KEY_G)
	check(rod.rig==1 and is_equal_approx(rod.hook_depth(),.55),"middle rig")
	tap(KEY_G)
	check(rod.rig==2 and is_equal_approx(rod.hook_depth(),.91) and rod.layer_gap(8)==2,"lower rig")
	rod.depth_at_aim=.68
	check(is_equal_approx(rod.hook_depth(),.245) and rod.layer_gap(8)==0,"shallow water blends layers")
	tap(KEY_G)
	check(rod.rig==-1,"return to free drift")
	s.bait=4
	s.supply[4]=8
	s.clock=3900.
	rod.swim(3.39)
	rod.step(.01)
	rod.press()
	rod.release_cast()
	check(rod.state==rod.WAITING and rod.chosen==4,"plankton over jumping fish")
	rod.reset()
	for i in 3:tap(KEY_G)
	rod.step(.01)
	rod.press()
	rod.release_cast()
	rod.step(rod.flight+1.9)
	check(rod.state==rod.WAITING and rod.motion.hook>.8 and rod.lure.position.y<-.78,"physical bait descends")
	tap(KEY_G)
	check(rod.rig==2,"cannot change layer mid-cast")
	for n in 820:
		if rod.state!=rod.WAITING:break
		rod.step(.02)
	check(rod.state==rod.BITE,"off-layer patient bite")
	rod.reset()
	tap(KEY_G)
	s.clock=4001.
	s.market_seed=4281
	g.life.sync()
	g.sea.state.port=1
	g.sea.state.tier=2
	await stand(Vector2(-19,191.6),0.,-18.)
	s.bait=1
	var p=rod.feeding.patches[9]
	for trial in 2:
		rod.swim(12.,.02)
		var destination:Vector2=p.center
		var f=p.residents[0]
		for d in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
			var q:Vector2=p.center+d*.92
			if f.on_path(q) or g.land.height(q)>-.35:continue
			if rod.feeding.select_fish(q,1)==f:
				destination=q
				break
		g.eyes.look_at(Vector3(destination.x,0.,destination.y))
		rod.step(.016)
		print("BAY ",g.xy()," ",p.active," ",rod.aim," ",rod.feeding_tip()," ",rod.cast_problem)
		var stock:int=s.supply[1]
		rod.press()
		rod.release_cast()
		check(rod.state==rod.WAITING and rod.inspecting and rod.chosen==6,"hunter follows without biting")
		if rod.state!=rod.WAITING:break
		tap(KEY_X)
		check(rod.tug_start<0.,"no air tug")
		rod.step(rod.flight+1.)
		var start:Vector3=rod.target
		if trial==1:
			check(rod.can_tug() and "X" in rod.hint(),"offer tug after splash")
			tap(KEY_X)
			var stamp:float=rod.tug_start
			rod.step(.19)
			check(not rod.inspecting and start.distance_to(rod.target)>.1 and start.distance_to(rod.target)<.4,"continuous lure shift")
			tap(KEY_X)
			rod.step(.36)
			check(rod.tug_start==stamp and absf(start.distance_to(rod.target)-.46)<.01,"no repeated tug")
		for i in 840:
			if rod.state!=rod.WAITING:break
			rod.step(.02)
		check(rod.state==(rod.BITE if trial else rod.IDLE),"tug converts inspection into bite "+str(trial))
		check(s.supply[1]==stock-1,"one bait per cast")
		rod.reset()
	if "--save-test" in OS.get_cmdline_user_args():g.erase_save()
	print("TEST ERRORS ",errors)
	quit(errors)
