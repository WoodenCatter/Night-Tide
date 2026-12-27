extends "res://workshop/siege_checks.gd"

func segments():
	var paths=preload("res://demo/breach_paths.gd").new()
	var square:=Rect2(Vector2.ZERO,Vector2.ONE)
	paths.barriers.append(square)
	check(not paths.direct(Vector2(-10,.2),Vector2(2,.2)) and not paths.direct(Vector2(.2,2),Vector2(.2,-1)),"axis-aligned crossings")
	check(paths.direct(Vector2(1,-1),Vector2(1,2)) and not paths.direct(Vector2(.5,.5),Vector2(.5,.5)),"parallel boundary and point")
	check(not paths.direct(Vector2(-1.,.995),Vector2(1.,-.995+.01)),"thin corner crossing between samples")
	check(paths.direct(Vector2(-1.,.99),Vector2(.99,-1.)),"near miss")
	paths.barriers.clear()
	var prop=preload("res://demo/footprint.gd").new({"r":0,"fine":45,"p":Vector2.ZERO},Vector2(2.,.5))
	paths.oblique.append(prop)
	check(paths.direct(Vector2(.5,.5),Vector2(.8,.8)) and not paths.direct(-prop.axis*3.,prop.axis*3.),"rotated furniture and empty box corners")
	var rng:=RandomNumberGenerator.new()
	rng.seed=541
	var consistent:=true
	for j in 240:
		var p:=Vector2(rng.randf_range(-2.,2.),rng.randf_range(-2.,2.))
		var q:=Vector2(rng.randf_range(-2.,2.),rng.randf_range(-2.,2.))
		if paths.direct(p,q)!=paths.direct(q,p):consistent=false
		if paths.direct(p,q):
			for k in 201:
				if prop.contains(p.lerp(q,k/200.)):consistent=false
	check(consistent,"reversible segments never cut through a rotated footprint")

func run():
	if not "--demo-test" in OS.get_cmdline_user_args():quit(1);return
	segments()
	shots="--screens" in OS.get_cmdline_user_args()
	g=load("res://demo/night_tide.tscn").instantiate()
	root.add_child(g)
	current_scene=g
	await frames(6)
	g.issue_kit()
	g.s.taught=true
	g.s.caught=4
	g.s.clock=2300.
	g.receipts.clear()
	g.set_process(false)
	g.set_physics_process(false)
	a=g.life
	h=g.home
	a.sync()
	layout(CENTER)
	h.render_all()
	await frames(3)
	var far=spawn(CENTER+Vector2(0,-26))
	var origin:Vector2=far.p
	var updates:=0
	for i in 60:
		a.patrol(1./60.)
		updates+=a.poses
	check(updates in range(10,15) and origin.distance_to(far.p)>1.5,"distant motion stays live at reduced pose frequency")
	far.pose_timer=.08
	a.combat.hit(far,.1,true)
	a.patrol(1./60.)
	check(a.poses==1 and far.react>0.,"distant impact immediately refreshes pose")
	far.style=a.Intent.FLANKER
	var saved=a.snapshot()
	a.clear_shore()
	g.s.assault=saved
	a.begin_raid(true)
	check(a.foes[0].style==a.Intent.FLANKER,"saved tendency restored")
	saved.swimmers[0].erase("style")
	a.clear_shore()
	g.s.assault=saved
	a.begin_raid(true)
	check(a.foes[0].style==a.Intent.style_for(far.phase),"legacy resume derives tendency from original phase")
	a.clear_shore()
	g.s.assault={}
	g.trial.profile=1
	key(KEY_ESCAPE)
	g.menu.act("trial_layout",g.trial.SPLIT)
	g.update_ui()
	await show("tactics-menu")
	g.menu.act("trial",10)
	await frames(4)
	check(g.trial.active and a.foes.size()==10 and h.loss(g.s.homes[2])==460,"split preset through real menu")
	var planner=a.routes.planner
	a.routes.prepare()
	var actor=a.foes[2]
	var start=actor.p
	var picks:=[]
	for style in [a.Intent.HUNTER,a.Intent.BREAKER,a.Intent.FLANKER,a.Intent.BREAKER]:
		actor.style=style
		actor.p=CENTER+Vector2(0,-4)
		var plan=planner.compute(actor,g.xy(),a.routes,h)
		picks.append(plan.has("wall"))
	actor.style=a.Intent.HUNTER
	actor.p=start
	print("choice ",picks)
	check(picks==[false,true,false,true],"same start and target, cost bias alone changes choice without leaking")
	a.patrol(1./30.)
	check(planner.searches==3 and planner.pending.size()==7,"first three search, seven wait")
	var fourth=a.foes[3]
	a.patrol(1./30.)
	check(fourth.get("route",{}).has("points") and planner.pending.size()==4,"next budget wakes the oldest request")
	a.patrol(1./30.)
	a.patrol(1./30.)
	check(planner.pending.is_empty() and a.foes.all(func(f):return f.has("route")),"all ten have routes in four ticks")
	await simulate(1.066,false)
	var attacking:=0
	var flanking:=0
	for f in a.foes:
		var wall:bool=f.target.kind=="wall" or f.target.get("siege",false)
		if f.style==a.Intent.BREAKER and wall:attacking+=1
		if f.style==a.Intent.FLANKER and f.target.kind=="detour" and not wall:flanking+=1
		print("style ",f.style," ",f.p," ",f.target.kind," wall ",wall)
	print("attacking ",attacking," flanking ",flanking)
	check(attacking>0 and flanking>0,"mixed group splits in live play")
	g.message_timer=0.
	g.update_ui()
	if shots:
		await frames(195)
		g.update_ui()
	await show("tactics-split")
	await simulate(3.,false)
	check(h.loss(g.s.homes[2])>460,"breakers actually land blows")
	await simulate(14.)
	check(g.s.hp<100.,"split group reaches player")
	g.trial.stop(g)
	g.trial.start(g,50,g.trial.ROW)
	a.patrol(1./30.)
	var lost=a.foes[3]
	a.combat.hit(lost,10.,true)
	await frames(2)
	for i in 16:a.patrol(1./30.)
	check(planner.pending.is_empty() and a.foes.size()==49 and a.foes.all(func(f):return f.get("route",{}).has("points")),"cancel dead actor without starving later requests")
	g.trial.stop(g)
	g.trial.start(g,30,g.trial.COURT)
	a.patrol(1./30.)
	g.trial.stop(g)
	check(planner.pending.is_empty() and planner.reserved.is_empty(),"trial exit discards all search tickets")
	layout(CENTER+Vector2(0,4))
	for j in range(-2,3):add_part(0,CENTER+Vector2(j*4,0))
	h.render_all()
	await frames(3)
	var tester=spawn(CENTER+Vector2(0,-4))
	tester.style=a.Intent.HUNTER
	a.routes.begin_tick()
	var arc=planner.route(tester,g.xy(),a.routes,h)
	tester.age+=3.
	a.routes.begin_tick()
	planner.route(tester,g.xy(),a.routes,h)
	check(arc.kind=="detour" and not arc.siege and planner.searches==0,"unchanged wall extends route without another search")
	h.hit_wall(g.s.homes[2],0,290)
	h.hit_wall(g.s.homes[2],2,290)
	tester.age+=3.
	a.routes.begin_tick()
	planner.route(tester,g.xy(),a.routes,h)
	check(planner.searches==1 and tester.route.has("wall"),"review switches to breached shortcut after wear")
	a.clear_shore()
	g.erase_save()
	print("TEST ERRORS ",errors)
	quit(errors)
