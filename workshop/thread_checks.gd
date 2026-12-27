extends "res://workshop/siege_checks.gd"

const Crowd=preload("res://demo/shore_crowd.gd")

func isolation():
	var solver=Crowd.new()
	var ref=Crowd.new()
	var rng:=RandomNumberGenerator.new()
	rng.seed=901
	ref.mode=ref.SERIAL
	for count in [0,1,2,10,50,95,96,200,500,200,3,0]:
		var snapshot:=[]
		var width:=3. if count==200 else 35.
		for i in count:
			var p:=Vector2(rng.randf()-.5,rng.randf()-.5)*width
			if i<2:p=Vector2(-1.6,0)
			snapshot.append({"p":p})
		ref.gather(snapshot)
		var copy=snapshot.duplicate(true)
		var previous=solver.points
		solver.begin(copy)
		if count:
			copy[0].p=Vector2(100,50)
			if count>=3:copy[1]=null
		var stable:bool=previous==solver.points
		solver.finish(copy)
		check(stable and solver.points==ref.points and solver.forces==ref.forces and solver.checks==ref.checks and solver.crowded==ref.crowded and solver.neighbors==ref.neighbors,"published and captured snapshot n=%d"%count)
		check(solver.parallel==(solver.can_thread and count>=solver.AUTO_LIMIT) and solver.job<0,"dispatch threshold n=%d"%count)
		if count>=3:check(copy.back().avoid==snapshot.back().avoid,"survivors mapped after removal n=%d"%count)
		if count>=96:
			solver.begin(snapshot)
			solver.reset()
			check(solver.job<0 and solver.points.is_empty() and solver.neighbors==0,"join on early reset n=%d"%count)

func run():
	if not "--demo-test" in OS.get_cmdline_user_args():quit(1);return
	isolation()
	g=load("res://demo/night_tide.tscn").instantiate()
	root.add_child(g)
	current_scene=g
	await frames(6)
	g.issue_kit()
	g.s.taught=true
	g.s.caught=4
	g.s.clock=2300.
	g.set_process(false)
	g.set_physics_process(false)
	a=g.life
	h=g.home
	a.sync()
	layout(CENTER)
	h.render_all()
	await frames(3)
	for i in 120:spawn(CENTER+Vector2(i%15-7.,-4.-floorf(i/15.)))
	var first=a.foes[0]
	var survivor=a.foes[1]
	first.leaving=true
	first.intent=a.Intent.RETURN
	first.origin=first.p
	a.patrol(.02)
	check(a.foes.size()==119 and is_same(a.foes.front(),survivor) and survivor.avoid==a.crowd.forces[1].limit_length(1.8),"actual retirement during decision phase")
	a.clear_shore()
	a.crowd.mode=a.crowd.WORKER
	var baseline=g.s
	var hp:float=g.s.hp
	g.trial.start(g,10)
	var killer=a.foes[0]
	killer.p=g.xy()+Vector2.RIGHT
	killer.node.position=a.shore_position(killer.p,.065)
	killer.target={"kind":"player","p":g.xy(),"range":1.48}
	a.Intent.windup(killer)
	killer.windup=.001
	g.s.hp=1.
	a.patrol(.03)
	check(not g.trial.active and is_same(g.s,baseline) and g.s.hp==hp and a.crowd.job<0 and a.crowd.points.is_empty(),"defeat midway joins without publishing stale indices")
	g.trial.start(g,10)
	a.patrol(.03)
	check(a.foes.size()==10 and a.crowd.points.size()==10 and a.crowd.job<0,"subsequent wave starts clean")
	g.trial.stop(g)
	g.erase_save()
	print("TEST ERRORS ",errors)
	quit(errors)
