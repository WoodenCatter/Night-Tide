extends "res://workshop/breach_checks.gd"

func run():
	if not "--demo-test" in OS.get_cmdline_user_args():quit(1);return
	shots="--screens" in OS.get_cmdline_user_args()
	g=load("res://demo/night_tide.tscn").instantiate()
	root.add_child(g)
	current_scene=g
	await frames(6)
	g.issue_kit()
	g.s.taught=true
	g.s.caught=4
	g.s.clock=2300.
	g.s.hp=83.
	g.s.calm=true
	g.receipts.clear()
	var h=g.home
	var a=g.life
	var nav=a.routes
	add_part(0,Vector2(-6,0))
	var room=h.first(0)
	var rid=room.id
	add_part(3,Vector2(-6,1.4))
	h.render_all()
	await stand(Vector2(-6,0),90.,-8.)
	g.set_process(false)
	g.set_physics_process(false)
	g.update_ui()
	key(KEY_ESCAPE)
	await show("trial-options")
	var original=g.s
	var history=h.history
	g.menu.act("trial",10)
	check(g.trial.active and a.foes.size()==10 and g.s!=original and g.hands.current==2,"launch 10 on current island")
	var with_save:bool="--save-test" in OS.get_cmdline_user_args()
	var initial_file:=FileAccess.get_md5(g.save_file) if with_save else ""
	var button:=InputEventMouseButton.new()
	button.pressed=true
	button.button_index=MOUSE_BUTTON_RIGHT
	g._unhandled_input(button)
	button.button_index=MOUSE_BUTTON_LEFT
	g._unhandled_input(button)
	check(g.hands.current==2 and a.combat.held,"laser stays equipped and can fire")
	button.pressed=false
	g._unhandled_input(button)
	for f in a.foes:
		check(not h.rect(room).has_point(f.p) and nav.clear(f.p),"valid exterior spawn")
	a.step(.1)
	check(g.s.clock==original.clock,"frozen time")
	key(KEY_ESCAPE)
	g.menu.act("trial_breach")
	check(nav.breached and nav.exits.size()==1 and not g.menu.visible,"preview a breach in the trial")
	h.hit_wall(h.find_id(rid),1,300)
	g.s.hp=2.
	g.save_game()
	check(not h.find_id(rid) and original.homes.size()==2 and (not with_save or initial_file==FileAccess.get_md5(g.save_file)),"damage isolated from original and disk")
	key(KEY_ESCAPE)
	await show("trial-running")
	g.menu.act("trial",30)
	check(g.trial.active and h.find_id(rid) and a.foes.size()==30 and not nav.breached,"restart from intact layout")
	key(KEY_ESCAPE)
	g.menu.act("end_trial")
	check(not g.trial.active and a.raid<0. and a.foes.is_empty() and is_same(g.s,original) and g.s.hp==83. and h.history==history,"end restores hp, history and state")
	key(KEY_ESCAPE)
	g.menu.act("trial",50)
	check(a.foes.size()==50,"50 live enemies")
	for f in a.foes.duplicate():a.combat.hit(f,5.,true)
	a.step(.01)
	check(not g.trial.active and g.s.hp==83.,"last kill ends drill")
	key(KEY_ESCAPE)
	g.menu.act("trial",3)
	check(a.foes.size()==3,"three live enemies")
	var striker=a.foes[0]
	striker.p=g.xy()+Vector2(.6,0)
	striker.node.position=g.land.point(striker.p,.06)
	striker.target={"kind":"player","p":g.xy(),"range":1.48}
	g.s.hp=1.
	a.strike(striker)
	check(not g.trial.active and g.s.hp==83. and a.raid<0.,"defeat restores progress")
	if g.trial.active:g.trial.stop(g)
	a.raid=12.
	a.tide_end=48.
	a.next_wave=99.
	check(not g.trial.unavailable(g).is_empty(),"natural waves cannot be overwritten")
	room=h.find_id(rid)
	room.walls[3]=3
	h.render_all()
	a.rng.seed=7182
	await frames(3)
	var left=a.creature(Vector2(-11.6,0))
	var listener=a.creature(Vector2(-5,6))
	var remote=a.creature(Vector2(-1.4,0))
	var second=a.creature(Vector2(-10.8,0))
	for f in a.foes:f.age=1.
	nav.begin_tick()
	check(a.choose_goal(listener).kind=="wall","unaware of hidden breach before alert")
	var door=Vector2(-8,0)
	check(a.choose_goal(left).kind=="enter" and left.entry==door and a.sense.reports==1,"witness sees actual breach")
	check(a.choose_goal(second).kind=="enter" and nav.hits>0,"second agent reuses integrated route")
	check(a.choose_goal(listener).kind=="enter" and listener.entry==door,"nearby listener follows alert")
	check(a.choose_goal(remote).kind=="wall" and not remote.entry.is_finite(),"signal does not relay to opposite side")
	var snap=a.snapshot()
	check(snap.swimmers[0].entry==door and snap.swimmers[0].entry_until>1.,"memory saved per swimmer")
	a.sense.tick(nav,3.)
	var late=a.creature(Vector2(-5,6))
	check(a.choose_goal(late).kind=="wall","signal expires")
	var old=nav.revision
	room.walls[3]=0
	h.apply_changes()
	await frames(3)
	check(nav.revision>old and nav.fields.is_empty() and not nav.breached and a.choose_goal(left).kind=="wall","sealing invalidates old field")
	room.walls[3]=3
	h.apply_changes()
	a.clear_shore()
	a.raid=11.
	a.tide_end=52.
	a.next_wave=99.
	for i in 8:
		var f=a.creature(Vector2(-13.+i%2*1.4,-4.+i*1.2))
		f.age=1.
	var visits:=0
	var shared:=0
	var budget:=true
	var entered:=false
	var hp=g.s.hp
	for i in 415:
		a.patrol(1./60.)
		a.combat.step(1./60.)
		visits+=nav.requests
		shared+=nav.hits
		budget=budget and nav.expanded<=nav.QUOTA and nav.fallbacks<=2
		for f in a.foes:
			if h.rect(room).has_point(f.p):entered=true
		if i==60:
			g.message_timer=0.
			a.debug_ai=true
			g.update_ui()
			await show("flow-debug")
		if g.s.hp<hp:break
	print("FLOW lookups ",visits," ready ",shared," frames ",Engine.get_process_frames())
	check(budget and shared>0,"bounded integration, reused arrows")
	check(entered and g.s.hp<hp,"group reaches player through west breach")
	if not entered:
		for f in a.foes:print("STUCK ",f.p," ",f.target.get("p")," ",f.target.get("kind"))
	a.clear_shore()
	room=h.find_id(rid)
	room.walls[1]=3
	h.apply_changes()
	nav.begin_tick()
	nav.shared_next(Vector2(-2,0),Vector2(-7.28,0),door)
	var west=nav.fields[door]
	var east_cell:=Vector2i(-16,0)
	check(nav.exits.size()==2 and west.parent[west.index(east_cell)]==-1 and nav.fallbacks==0,"west field seals unknown east opening")
	for i in 9:
		nav.begin_tick()
		for k in 8:nav.shared_next(Vector2(-2,0),Vector2(-1,0),str(k))
		check(nav.fields.size()<=5 and nav.created<=2 and nav.expanded<=nav.QUOTA,"bounded field allocation and expansion")
	var sea=g.sea
	g.s.money=200
	sea.purchase(2)
	for port in range(1,sea.PORTS.size()):
		sea.state.port=port
		sea.moor()
		sea.ashore()
		var start:Vector3=g.body.position
		key(KEY_ESCAPE)
		g.menu.act("trial",50)
		var valid:bool=a.outer_raid and a.foes.size()==50
		var seen:=[]
		for f in a.foes:
			for p in seen:
				if f.p.distance_to(p)<1.42:valid=false
			seen.append(f.p)
		for i in 3:a.step(1./60.)
		g.trial.stop(g)
		check(valid and is_same(sea.state,g.s.voyage) and sea.state.port==port and g.body.position==start,"outer island %d, 50 spaced attackers and restore"%port)
	g.erase_save()
	print("TEST ERRORS ",errors)
	quit(errors)
