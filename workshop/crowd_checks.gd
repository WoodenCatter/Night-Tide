extends "res://workshop/breach_checks.gd"

func photo(label:String):
	if not shots:return
	await frames(3)
	await g.snap("ai-"+label)

func run():
	if not "--demo-test" in OS.get_cmdline_user_args():quit(1);return
	shots="--screens" in OS.get_cmdline_user_args()
	g=load("res://demo/night_tide.tscn").instantiate()
	root.add_child(g)
	current_scene=g
	await frames(7)
	g.issue_kit()
	g.receipts.clear()
	g.s.taught=true
	g.s.salvaged=true
	g.s.caught=5
	g.s.clock=2460.
	g.life.sync()
	await stand(Vector2(-6,6),0.,-8.)
	g.set_process(false)
	g.set_physics_process(false)
	var a=g.life
	a.rng.seed=7
	var h=g.home
	a.raid=12.
	a.next_wave=99.
	a.tide_end=33.
	add_part(0,Vector2(-14,0))
	add_part(11,Vector2(-9.8,1.))
	h.render_all()
	var tower=h.first(11)
	await frames(6)
	var f=a.creature(Vector2(-6,1))
	f.age=2.
	a.advance(f,.016)
	check(a.choose_goal(f).kind=="player","visible player ahead of idle turret")
	var origin:Vector2=f.p
	var initial:float=f.yaw
	g.eyes.look_at(g.land.point(Vector2(-7.3,1),.71))
	key(KEY_F4)
	check(a.debug_ai,"F4 inspector")
	g.message_timer=0.
	g.update_ui()
	await photo("before")
	for i in 80:
		a.Sentry.update(a,tower,1./60.)
		if f.strength<3.:break
	check(f.strength==2. and f.threat>0. and f.provoked==tower.id,"real turret beam identifies attacker")
	for i in 4:a.advance(f,1./60.)
	check(f.p.x>origin.x+.14 and absf(f.yaw-initial)<.01,"recoil moves away before turn")
	check(f.fins[0].rotation.y!=0. and f.node.position.y>4.11,"lift and fin response")
	g.update_ui()
	await photo("hit")
	var state=a.snapshot()
	check(state.swimmers[0].kick==f.kick and state.swimmers[0].react==f.react,"impact captured")
	var peak:=0.
	for i in 17:
		a.advance(f,1./60.)
		peak=maxf(peak,absf(f.spin))
	g.update_ui()
	await photo("pivot")
	check(f.target.kind=="turret" and peak>2. and f.yaw<-.6 and f.claws[0].rotation.y!=0.,"planted pivot toward sentry")
	for i in 24:a.advance(f,1./60.)
	check(f.velocity.x<-.8 and f.p.x<origin.x and f.recoil==0.,"charge after recovery")
	g.update_ui()
	await photo("charge")
	var blocked=a.creature(Vector2(-11.54,0))
	blocked.age=2.
	a.combat.hit(blocked,1.,false,Vector2(-8,0))
	for i in 9:a.advance(blocked,1./60.)
	check(blocked.p.x>=-11.65,"recoil respects wall")
	var idle=a.creature(Vector2(-20,3))
	check(a.choose_goal(idle).kind!="wall","vacant cottage spared")
	a.clear_shore()
	g.s.homes=[]
	h.render_all()
	a.raid=12.
	a.next_wave=100.
	a.tide_end=60.
	var c=a.creature(Vector2(-6,-3))
	var d=a.creature(Vector2(-6,-3))
	for i in 50:a.patrol(1./60.)
	check(c.p.distance_to(d.p)>.82,"coincident spawns separate")
	for i in 36:
		var m=a.creature(Vector2(-12+i%9*1.5,-7.-floori(i/9.)*1.7))
		m.age=1.5
	for i in 184:a.patrol(1./60.)
	check(a.crowd.checks<38*37/2 and a.crowd.neighbors>0,"neighbor filtering in motion")
	g.eyes.look_at(g.land.point(Vector2(-6,-2),.6))
	g.update_ui()
	await photo("crowd")
	a.tide_end=a.raid
	for i in 2220:
		if a.raid<0.:break
		a.patrol(1./60.)
	check(a.foes.is_empty() and a.raid<0.,"finite staggered retreat")
	print("TEST ERRORS ",errors)
	quit(errors)
