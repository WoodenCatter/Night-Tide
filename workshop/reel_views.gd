extends "res://workshop/story_views.gd"

func turns(node:Node3D,initial:Basis,angle:float)->bool:
	var expected:=initial.rotated(Vector3.RIGHT,angle)
	return expected.y.distance_to(node.basis.y)<.0001 and expected.z.distance_to(node.basis.z)<.0001

func run():
	var flags:=OS.get_cmdline_user_args()
	if not "--demo-test" in flags or not "--save-test" in flags:quit(1);return
	shots=DisplayServer.get_name()!="headless"
	g=load("res://demo/night_tide.tscn").instantiate()
	root.add_child(g)
	current_scene=g
	g.mute=true
	await wait(5)
	g.issue_kit()
	g.close_panel()
	g.receipts.clear()
	var s=g.s
	s.caught=8
	s.salvaged=true
	s.taught=true
	s.bait=0
	s.market_seed=60
	s.clock=3449.5
	s.last_tide=2
	s.homes=g.home.pieces(0,Vector2(-6,0),0,-1)
	s.next+=1
	s.homes=g.home.pieces(1,Vector2(-7,0),0,-1)
	s.next+=1
	g.life.sync()
	g.set_process(false)
	g.hands.equip(1,false)
	await stand(Vector2(-31,9),90.,-12.)
	g.set_physics_process(false)
	g.message_timer=0.
	g.ticks=3.
	seed(17019)
	var rod=g.school
	var reel=rod.spool
	var seat:Transform3D=reel.transform
	rod.swim(g.ticks)
	for level in 5:
		s.rod=true
		s.rod_tier=level
		rod.refresh_tackle()
		check(reel.trim.albedo_color.is_equal_approx(Color(rod.Tackle.TINT[level])) and reel.clutch.visible==(level==4),"reel level "+str(level))
	for tier in [0,4]:
		var label:="starter" if not tier else "gold"
		s.rod=tier>0
		s.rod_tier=tier
		rod.refresh_tackle()
		rod.reset()
		rod.step(.016)
		check(rod.pole.visible and rod.castable,label+" ready")
		await frame(label+"_idle")
		rod.press()
		rod.step(rod.WINDUP_DELAY+rod.THROW_TIME)
		check(rod.cast_distance==(24. if tier else 12.),label+" cast distance")
		await frame(label+"_windup")
		rod.release_cast()
		var drum:Basis=reel.drum.basis
		var crank:Basis=reel.crank.basis
		if rod.state!=rod.WAITING:
			check(false,label+" launch")
			break
		rod.step(rod.flight+.25)
		check(turns(reel.crank,crank,0.) and turns(reel.drum,drum,-rod.cast_distance*1.25),label+" cast freewheel")
		var width:float=rod.line_segments.back().scale.x
		check(width>.005 and is_equal_approx(rod.leader.back().scale.x,.002),label+" visible line and thin leader")
		await frame(label+"_waiting")
		rod.observing=true
		rod.observe_step(.25)
		rod.draw_line_to_float()
		check(rod.line_segments.back().scale.x<width,label+" zoom rescales line")
		rod.observing=false
		rod.observe_step(.25)
		rod.step(.15)
		rod.tug()
		rod.step(.55)
		check(rod.tug_start>=0. and turns(reel.crank,crank,.78),label+" gentle pull once")
		advance_to_bite(rod)
		if rod.state!=rod.BITE:break
		check(reel.indicator==g.belt.GOLD,label+" submerged cue")
		rod.press()
		drum=reel.drum.basis
		crank=reel.crank.basis
		rod.fight(.16,true)
		rod.step(.016)
		check(rod.state==rod.REEL and rod.progress>0.,label+" landed strike")
		var handle:float=.16*6.*(1.12 if tier else 1.)
		check(turns(reel.crank,crank,handle) and turns(reel.drum,drum,4.*handle),label+" four turns per crank")
		check(reel.transform.is_equal_approx(seat) and reel.indicator==g.belt.MINT,label+" fixed frame and pull cue")
		var wire:Node3D=rod.guides.front()
		check((wire.transform*(Vector3.DOWN*.5)).distance_to(reel.position+reel.OUTLET)<.0001,label+" line from old outlet")
		if tier:check(reel.ring.albedo_color.is_equal_approx(Color(g.belt.MINT)),"clutch armed")
		await frame(label+"_strike")
		rod.next_run=.25
		rod.step(.016)
		check(reel.indicator==g.belt.GOLD,label+" run warning")
		rod.burst=true
		rod.run_left=.6
		drum=reel.drum.basis
		crank=reel.crank.basis
		rod.step(.1)
		check(turns(reel.crank,crank,0.) and turns(reel.drum,drum,-.6),label+" fish takes line")
		rod.tension=.92
		rod.step(.05)
		check(reel.indicator==g.belt.RED,label+" high tension")
		await frame(label+"_tension")
		if tier:
			rod.tension=.9999
			rod.fight(.016,true)
			drum=reel.drum.basis
			crank=reel.crank.basis
			rod.step(.05)
			check(rod.clutch_flash>0. and reel.ring.albedo_color.is_equal_approx(Color(g.belt.GOLD)),"clutch opens")
			check(turns(reel.crank,crank,0.) and turns(reel.drum,drum,-.8),"automatic payout freewheel")
			await frame("gold_clutch")
		rod.withdraw()
		check(rod.state==rod.IDLE and not rod.float_tip.visible and reel.indicator=="",label+" withdraw")
	s.clock=690.
	s.caught=2
	s.salvaged=false
	s.rod=false
	s.rod_tier=0
	g.life.sync()
	rod.refresh_tackle()
	rod.press()
	rod.release_cast()
	advance_to_bite(rod)
	rod.press()
	rod.step(.05)
	check(rod.snag and rod.state==rod.REEL and reel.indicator==g.belt.MINT,"tutorial haul retains gauge")
	await frame("salvage")
	rod.withdraw()
	g.hands.equip(0,false)
	check(not reel.is_visible_in_tree(),"stowed")
	g.erase_save()
	g.queue_free()
	for i in 8:await process_frame
	print("TEST ERRORS ",errors)
	quit(errors)
