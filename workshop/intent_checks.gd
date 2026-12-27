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
	g.s.calm=true
	g.receipts.clear()
	var h=g.home
	var a=g.life
	add_part(0,Vector2(-6,0))
	h.render_all()
	await stand(Vector2(-6,0),90.,-8.)
	g.set_process(false)
	g.set_physics_process(false)
	g.update_ui()
	key(KEY_ESCAPE)
	await show("intent-options")
	g.menu.act("trial_profile",1)
	g.menu.act("trial",0)
	check(a.rules.strikes==0 and a.tide_end-a.WARNING>=20. and a.tide_end-a.WARNING<=45.,"combat profile duration")
	a.patrol(.01)
	for enemy in a.foes:
		check(g.land.height(enemy.origin)<=-.32,"water return for northern lane")
	check(a.foes.size()==1 and a.pending_landings.size()==2 and a.next_wave==15.,"staggered combat batch")
	a.patrol(2.6)
	check(a.foes.size()==3 and a.pending_landings.is_empty(),"three land over time")
	key(KEY_ESCAPE)
	await show("intent-running")
	g.menu.act("trial_profile",0)
	a.patrol(.01)
	check(a.foes.size()==2 and a.next_wave==16. and a.tide_end-a.WARNING>=12. and a.tide_end-a.WARNING<=24.,"switch resets with leisure schedule")
	key(KEY_ESCAPE)
	g.menu.act("trial",3)
	await frames(3)
	var room=h.first(0)
	a.from_beach=true
	for lane in [-2.,0.,2.]:
		check(g.land.height(a.water_return(a.landing_point(lane)))<=-.32,"western return lane below water")
	var f=a.foes[0]
	var side:=3
	f.p=room.p+Vector2(-2.7,0.)
	f.node.position=a.shore_position(f.p,.06)
	f.yaw=PI*.5
	f.node.rotation.y=f.yaw
	a.tide_end=a.raid
	for i in 630:
		a.advance(f,1./60.)
		if f.leaving:break
	check(f.intent==a.Intent.SETTLE and f.anger==0 and h.loss(room)==50,"five strikes at ~2 s cadence even after last wave")
	var snap=a.snapshot()
	check(snap.swimmers[0].leaving and snap.swimmers[0].anger==0,"disengagement snapshot")
	for i in 63:a.advance(f,1./60.)
	check(f.intent==a.Intent.RETURN and f.tissue.albedo_color.b>f.tissue.albedo_color.r,"blue after 1 s")
	check(a.foes[1].tissue!=f.tissue and a.foes[1].tissue.albedo_color.r>a.foes[1].tissue.albedo_color.b,"per-instance glow isolation")
	var original=f.origin
	a.combat.hit(f,.3,true)
	check(not f.leaving and f.intent==a.Intent.HUNT and f.anger==5 and f.origin==original and f.recoil>0.,"manual fire re-engages")
	key(KEY_ESCAPE)
	g.menu.act("trial_profile",1)
	await frames(3)
	f=a.foes[0]
	room=h.first(0)
	f.age=90.
	a.raid=a.tide_end+50.
	f.p=room.p+Vector2(-2.7,0.)
	f.node.position=a.shore_position(f.p,.06)
	for i in 900:a.advance(f,1./60.)
	check(not f.leaving and h.loss(room)>50,"combat persists after age, tide and five strikes")
	key(KEY_ESCAPE)
	g.menu.act("end_trial")
	check(a.rules.strikes==5 and g.s.calm and h.loss(h.first(0))==0,"test profile isolated from regular game")
	g.s.calm=false
	room=h.first(0)
	g.s.patches=2
	h.hit_wall(room,2,60)
	h.hit_wall(room,side,290)
	check(not h.unsafe(room.p) and h.wall_at(room,side,g.s.homes)==2,"independent faces after 35 strikes")
	h.hit_wall(room,side,10)
	await frames(4)
	check(h.unsafe(room.p) and a.routes.breached and h.wall_at(room,side,g.s.homes)==3,"30th impact opens exactly one window")
	h.change_wall(room.id,side,0)
	check(h.unsafe(room.p),"changing style cannot bypass repair")
	g.hands.equip(3,false)
	h.begin_tool(h.REPAIR)
	h.update_tool()
	g.message_timer=0.
	g.update_ui()
	check(h.surface().get("face",-1)==side and h.outline.visible,"printer targets empty plane")
	if shots:await frames(63)
	await show("intent-repair")
	h.apply_tool()
	h.apply_tool()
	check(g.s.patches==1 and h.loss(room)==60 and not a.routes.breached and h.wall_at(room,side,g.s.homes)==2 and not h.unsafe(room.p),"restore original window only, no double use")
	h.cancel()
	h.repair(room,2)
	check(h.loss(room)==0 and g.s.patches==0,"second face needs own kit")
	h.hit_wall(room,0,300)
	var pos:Vector3=g.body.position
	g.body.position.z=2.
	g.s.patches=1
	h.repair(room,0)
	check(g.s.patches==1 and h.broken(room,0),"blocked doorway cannot trap player or charge kit")
	g.body.position=pos
	h.repair(room,0)
	check(h.wall_at(room,0,g.s.homes)==1 and g.s.patches==0,"restore door")
	add_part(11,Vector2(-12,3))
	h.render_all()
	await frames(3)
	g.body.position=g.land.point(Vector2(-12,0),.06)
	g.eyes.rotation_degrees=Vector3(-13,90,0)
	g.hands.equip(2,false)
	a.raid=12.
	a.tide_end=60.
	a.next_wave=INF
	a.debug_ai=true
	var tower=h.first(11)
	var blue=a.creature(Vector2(-16,-1.45))
	blue.age=1.
	blue.origin=Vector2(-33,9)
	a.Intent.disengage(blue)
	for i in 62:
		a.advance(blue,1./60.)
		a.Sentry.update(a,tower,1./60.)
	check(blue.strength==3. and not blue.threat>0.,"sentry ignores returning swimmer")
	var red=a.creature(Vector2(-16,1.45))
	red.age=1.
	a.advance(red,.01)
	g.message_timer=0.
	g.update_ui()
	await show("intent-colors")
	for i in 600:
		if not a.foes.has(blue):break
		a.advance(blue,1./60.)
	check(not a.foes.has(blue) and blue.p.distance_to(blue.origin)<.4,"blue reaches the coast before despawning")
	var hp:float=g.s.hp
	red.target={"kind":"player","p":g.xy(),"range":1.48}
	a.strike(red)
	check(red.anger==5 and g.s.hp==hp,"missed attack costs no intent")
	red.p=g.xy()+Vector2(-.96,0)
	red.node.position=a.shore_position(red.p,.06)
	a.strike(red)
	check(g.s.hp==hp-10. and red.anger==4,"player damage and strike budget")
	a.Intent.windup(red)
	a.combat.hit(red,.1,true)
	check(red.intent==a.Intent.HUNT and red.windup==0.,"manual hit cancels windup")
	red.target={"kind":"turret","item":tower,"p":tower.p,"range":1.43}
	red.p=tower.p+Vector2(-1,0)
	a.rules=a.PROFILES[1]
	for i in 14:a.strike(red)
	check(h.loss(tower)==140 and tower.dents<a.Sentry.LIMIT,"tower survives 14")
	a.strike(red)
	check(h.loss(tower)==150 and tower.dents==a.Sentry.LIMIT,"tower disabled on 15")
	a.clear_shore()
	a.rules=a.PROFILES[0]
	a.raid=12.
	a.tide_end=21.
	a.next_wave=16.
	var departing=a.creature(Vector2(-16.,-1.))
	departing.origin=Vector2(-33.,9.)
	a.Intent.disengage(departing)
	a.advance(departing,.3)
	var state=a.snapshot()
	a.clear_shore()
	g.s.assault=state
	a.begin_raid(true)
	check(a.foes[0].leaving and is_equal_approx(a.foes[0].temper,.7),"restored mid-transition")
	for j in 46:a.patrol(1./60.)
	check(a.foes[0].intent==a.Intent.RETURN,"retreat continues on resume")
	a.clear_shore()
	g.erase_save()
	print("TEST ERRORS ",errors)
	quit(errors)
