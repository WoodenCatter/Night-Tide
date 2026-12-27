extends "res://workshop/siege_checks.gd"

func photo(label:String):
	if not shots:return
	g.message_timer=0.
	g.update_ui()
	await frames(65)
	g.update_ui()
	await show(label)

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
	g.receipts.clear()
	g.set_process(false)
	g.set_physics_process(false)
	a=g.life
	h=g.home
	a.sync()
	var clue:=CENTER+Vector2(3.05,-3.)
	layout(clue)
	add_part(0,CENTER)
	h.render_all()
	await frames(4)
	var f=spawn(CENTER+Vector2(0,-5))
	check(a.choose_goal(f).kind=="player" and f.last_seen==clue,"sighting records a position")
	g.body.position=g.land.point(CENTER+Vector2(0,4),.12)
	await frames(3)
	var aim=a.choose_goal(f)
	check(aim.kind=="investigate" and aim.p==clue,"wall occludes player, pursue old location")
	g.body.position=g.land.point(CENTER+Vector2(-1,4),.12)
	await frames(3)
	aim=a.choose_goal(f)
	check(aim.kind=="investigate" and aim.p==clue,"hidden movement does not move clue")
	var turned:=false
	var yaw:=0.
	var scanning:=false
	for i in 100:
		a.patrol(1./30.)
		if f.target.kind=="scan":
			if scanning and absf(angle_difference(yaw,f.yaw))>.48:turned=true
			if not scanning:yaw=f.yaw
			scanning=true
		if turned:break
	print("search ",f.p," ",f.target.kind," ",f.memory," ",f.scan_end)
	check(scanning and turned and g.s.hp==100. and h.loss(h.first(0))==0,"search at clue turns the body without hitting walls")
	var state=a.snapshot()
	check(state.swimmers[0].scan_end==f.scan_end and state.swimmers[0].last_seen==clue,"search snapshot")
	a.clear_shore()
	g.s.assault=state
	a.begin_raid(true)
	f=a.foes[0]
	check(a.choose_goal(f).kind=="scan" and f.last_seen==clue,"resume keeps the hidden player hidden during search")
	g.s.assault={}
	g.body.position=g.land.point(f.p+Vector2(1.1,0),.12)
	await frames(3)
	check(a.choose_goal(f).kind=="player" and f.scan_end==0.,"visible player interrupts search")
	layout(CENTER)
	add_part(0,CENTER)
	h.render_all()
	await frames(4)
	f=spawn(CENTER+Vector2(0,-4))
	check(a.choose_goal(f).kind=="wall","an unseen resident can still be besieged")
	g.body.position=g.land.point(CENTER+Vector2(0,5.6),.12)
	await frames(3)
	check(a.choose_goal(f).kind=="wall" and f.last_seen==CENTER,"no live tracking behind opaque house")
	f.age=f.pulse_at+.01
	aim=a.choose_goal(f)
	check(f.last_seen==CENTER+Vector2(0,6) and aim.kind=="detour","new pulse estimates a two-metre area")
	var delayed=spawn(CENTER+Vector2(1,-4))
	delayed.last_seen=CENTER
	delayed.pulse_at=delayed.age+1.
	check(a.signals.observe(delayed,a,g.xy(),false)==CENTER,"shared lookup cannot update an actor whose timer is not due")
	delayed.age+=1.
	check(a.signals.observe(delayed,a,g.xy(),false)==f.last_seen,"same-tick lookup shared only when both timers are due")
	layout(CENTER)
	add_part(0,CENTER)
	var room=h.first(0)
	room.walls[3]=3
	h.render_all()
	await frames(4)
	var caller=spawn(CENTER+Vector2(-5.6,0))
	var friend=spawn(CENTER+Vector2(1,6))
	var other=spawn(CENTER+Vector2(.8,6))
	var distant=spawn(CENTER+Vector2(4.6,0))
	a.routes.begin_tick()
	a.choose_goal(caller)
	a.choose_goal(friend)
	a.choose_goal(other)
	check(a.sense.reports==1 and a.sense.answers==0 and friend.entry==caller.entry,"call heard at one breach")
	a.sense.tick(a.routes,.35,a)
	check(a.sense.answers==1 and a.choose_goal(distant).kind=="wall","one acknowledgment, no relay")
	a.sense.tick(a.routes,.4,a)
	check(a.sense.answers==1,"multiple nearby listeners do not echo repeatedly")
	room.walls[3]=0
	h.apply_changes()
	a.sense.tick(a.routes,.01,a)
	check(a.sense.calls.is_empty(),"sealing cancels call")
	layout(CENTER+Vector2(0,6))
	add_part(0,CENTER+Vector2(0,-4))
	h.render_all()
	await frames(4)
	var hit=spawn(CENTER)
	var left=spawn(CENTER+Vector2(-1.4,0))
	var right=spawn(CENTER+Vector2(1.4,0))
	var sheltered=spawn(CENTER+Vector2(0,-3.1))
	var retired=spawn(CENTER+Vector2(-2.5,0))
	a.Intent.disengage(retired)
	var far=spawn(CENTER+Vector2(-6,0))
	a.combat.hit(hit,.1,true)
	check(left.spread_end==0.,"single hit does not scatter a group")
	a.raid+=1.5
	a.combat.hit(hit,.1,true)
	check(left.spread_end==0.,"isolated shots decay")
	a.combat.hit(hit,.1,true)
	check(left.spread_end>left.age and left.spread_side==-right.spread_side,"repeated hits fan out both sides")
	check(far.spread_end==0. and retired.spread_end==0. and sheltered.spread_end==0.,"far, retiring and shielded individuals unaffected")
	var chosen:Vector2=left.spread_from
	a.signals.impact(a,17,CENTER+Vector2(-7,0),hit.p)
	a.signals.impact(a,17,CENTER+Vector2(-7,0),hit.p)
	check(left.spread_from==chosen,"crossing beams do not reverse the first dodge")
	var blocked=preload("res://demo/breach_paths.gd").new()
	blocked.barriers.append(Rect2(CENTER+Vector2(1.6,-.35),Vector2(.9,4)))
	var rush={"kind":"player","p":g.xy(),"range":1.48}
	check(a.Signals.spread(right,rush,blocked)==rush and right.spread_start>right.age,"local reaction delay precedes sidestep")
	var probe=right.duplicate()
	probe.age=probe.spread_start
	var steer=a.Signals.spread(probe,rush,blocked)
	check(steer.kind=="player" or blocked.direct(right.p,steer.p),"blocked side reduces sidestep or keeps straight course")
	await simulate(.52,false)
	check(left.p.x<CENTER.x-1.62 and right.p.x>CENTER.x+1.62 and left.p.y>0. and right.p.y>0.,"sidestep retains forward progress")
	await simulate(1.2,false)
	check(left.target.kind!="spread" and right.target.kind!="spread","spread expires automatically")
	a.clear_shore()
	check(a.signals.bursts.is_empty(),"prior burst cannot affect next raid")
	g.trial.profile=1
	key(KEY_ESCAPE)
	g.menu.act("trial_layout",g.trial.CROSSFIRE)
	await photo("signal-menu")
	g.menu.act("trial",10)
	await frames(4)
	check(g.trial.active and g.s.homes.size()==3 and a.foes.size()==10,"crossfire fixture from pause")
	var peak:=0
	for j in 110:
		a.patrol(1./30.)
		a.combat.step(1./30.)
		var split:=0
		for member in a.foes:
			if member.target.get("kind")=="spread":split+=1
		peak=maxi(peak,split)
		if peak>=4:break
	print("scatter peak ",peak)
	check(peak>=2,"real sentry beams cause group to spread")
	await photo("signal-crossfire")
	g.trial.stop(g)
	layout(CENTER)
	add_part(0,CENTER)
	h.first(0).walls[3]=3
	h.render_all()
	a.clear_shore()
	await frames(4)
	g.eyes.rotation_degrees=Vector3(-9.,90.,0.)
	g.trial.start(g,3)
	a.debug_ai=true
	var formation=[Vector2(-5.6,0),Vector2(1,6),Vector2(7.6,0)]
	for i in 3:
		var unit=a.foes[i]
		unit.p=CENTER+formation[i]
		unit.node.position=a.shore_position(unit.p,.065)
		unit.yaw=atan2(CENTER.x-unit.p.x,CENTER.y-unit.p.y)
	await simulate(.43,false)
	check(a.sense.reports==1 and a.sense.answers==1,"live breach receives one local reply")
	check(not a.foes[2].entry.is_finite(),"out-of-range swimmer stays unaware after reply")
	if not g.mute:check(a.sense.cry and a.sense.cry.get_length()>.35,"spatial cry generated in rendered session")
	await photo("signal-call")
	g.trial.stop(g)
	g.erase_save()
	print("TEST ERRORS ",errors)
	quit(errors)
