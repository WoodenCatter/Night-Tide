extends "res://workshop/ecology_checks.gd"

func observe(down:bool):
	var event:=InputEventKey.new()
	event.keycode=KEY_C
	event.pressed=down
	g._unhandled_input(event)
	for n in 16:rod.observe_step(.016)

func run():
	await prepare()
	g.set_process(false)
	var sea=rod.feeding
	var pod=sea.patches[2]
	var grazer=pod.residents[1]
	var partner=pod.residents[0]
	s.clock=3447.
	s.tracked=2
	s.bait=2
	s.supply[2]=8
	g.life.sync()
	await aim(Vector2(-7,-28),Vector2(-12,-32.4))
	var time:=0.
	var q:=Vector2.ZERO
	for i in 900:
		time=i/30.
		rod.swim(time)
		q=grazer.last_point+grazer.direction*.48
		if q.distance_to(g.xy())>6.9 or q.distance_to(pod.center)<.85:continue
		if grazer.last_point.distance_to(partner.last_point)<1.35:continue
		if g.land.height(q)<-.25 and sea.select_fish(q,2)==grazer:break
	print("sighting ",q," t ",time," lengths ",grazer.cm," ",partner.cm)
	g.eyes.look_at(Vector3(q.x,0,q.y))
	rod.step(.016)
	var before:Vector3=rod.aim
	var standard:float=g.eyes.fov
	observe(true)
	rod.step(.016)
	check(rod.observing and g.eyes.fov<standard*.67,"observe by holding C")
	check(rod.aim.is_equal_approx(before) and rod.castable,"field of view does not change tap point")
	check(sea.select_fish(q,2)==grazer and grazer.estimate() in rod.feeding_tip(),"individual estimate in sight")
	check(sea.select_fish(q,3)==null,"wrong bait cannot single out grazer")
	check(not grazer.on_path(grazer.last_point-grazer.direction*.8),"rear is not the approach corridor")
	check(grazer.on_path(q),"front half metre counts")
	g.message_timer=0.
	g.update_ui()
	await picture("patrol-focus")
	var size_cm:float=grazer.cm
	var mass:float=grazer.kg
	rod.press()
	rod.release_cast()
	check(rod.resident==grazer and rod.chosen==2,"take the second fish")
	check(rod.wait-rod.flight>=5. and rod.wait-rod.flight<=7.01 and s.supply[2]==7,"intercept bite and cost")
	check(rod.length_cm==size_cm and rod.weight_kg==mass,"individual dimensions before hook")
	rod.observe_step(.3)
	check(not rod.observing and is_equal_approx(g.eyes.fov,standard),"cast restores view")
	rod.reset()
	check(s.wild_taken.is_empty(),"cancelling preserves fish")
	rod.swim(time)
	rod.press()
	rod.release_cast()
	check(rod.length_cm==size_cm and rod.weight_kg==mass,"no reroll on recast")
	while rod.elapsed+.016<rod.flight:
		time+=.016
		rod.swim(time,.016)
		rod.step(.016)
	var last_pos:Vector3=grazer.mesh.position
	rod.step(.017)
	check(not grazer.mesh.visible and partner.mesh.visible and rod.motion.fish.visible,"single mesh handoff")
	check(rod.motion.fish.position.distance_to(last_pos)<.08 and rod.motion.fish.scale.is_equal_approx(grazer.mesh.scale),"position and scale continuous at splash")
	while rod.state==rod.WAITING:rod.step(.016)
	rod.press()
	for i in 1100:
		if rod.state!=rod.REEL:break
		rod.fight(.016,rod.tension<.5 or (not rod.burst and rod.tension<.78))
	check(s.bag.size()==1 and s.bag[0].cm==size_cm and s.bag[0].kg==mass,"sighted fish in backpack")
	rod.swim(time+.1)
	check(not grazer.mesh.visible and partner.mesh.visible,"caught individual does not duplicate")
	rod.tick_card(.4)
	g.update_ui()
	await picture("patrol-landed")
	if "--save-test" in OS.get_cmdline_user_args():
		var new_size:float=grazer.cm
		s.wild_taken={}
		check(g.restore() and s.wild_taken.has(grazer.key),"cooldown survives save")
		rod.swim(time+.2)
		check(not grazer.mesh.visible and grazer.cm==new_size,"same newcomer on reload")
	s.clock=s.pool_entries[grazer.key]+19.
	rod.swim(time+80.)
	check(grazer.mesh.visible and (grazer.cm!=size_cm or grazer.kg!=mass),"replacement after delay")
	observe(true)
	observe(false)
	check(is_equal_approx(g.eyes.fov,standard),"release C restores view")
	observe(true)
	m.open("bag")
	rod.observe_step(.016)
	check(not rod.observing and g.eyes.fov==standard,"opening a panel cancels focus")
	g.close_panel()
	observe(true)
	g.hands.equip(0)
	rod.observe_step(.016)
	check(g.eyes.fov==standard,"stow restores view")
	g.hands.equip(1)
	var outside:=false
	var safe:=true
	var moving:=true
	var sites:={}
	for mark in [[Vector2(-31,9),3360.],[Vector2(-7,-28),3600.],[Vector2(-44,-12.8),3660.],[Vector2(-31,9),4090.],[Vector2(36,17),3540.],[Vector2(-12,193),4090.]]:
		if mark[0].y>150.:g.sea.state.port=1
		await stand(mark[0],0.,-15.)
		for i in 600:
			s.clock=mark[1]+i*.05
			rod.swim(40.+i*.05,.05)
			for p in sea.patches:
				for f in p.residents:
					if not f.mesh.visible:continue
					sites[p.id]=true
					if g.land.height(f.last_point)>-.14 or f.mesh.position.y<g.land.height(f.last_point):safe=false
					if not f.mesh.position.is_finite() or not f.direction.is_normalized():moving=false
					if p.active and not p.fright and f.last_point.distance_to(p.center)>2.1 and sea.select_fish(f.last_point,1)==f:outside=true
	check(sites.size()>=10 and safe and moving,"wet paths at all ten sites, day and night")
	check(outside,"intercept beyond old feeding circle")
	if "--save-test" in OS.get_cmdline_user_args():g.erase_save()
	print("TEST ERRORS ",errors)
	quit(errors)
