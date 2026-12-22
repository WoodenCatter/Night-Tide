extends "res://workshop/cabin_checks.gd"

func click(down:bool):
	var ev:=InputEventMouseButton.new()
	ev.button_index=MOUSE_BUTTON_LEFT
	ev.pressed=down
	Input.parse_input_event(ev)
	Input.flush_buffered_events()

func run():
	shots="--screens" in OS.get_cmdline_user_args()
	g=load("res://demo/night_tide.tscn").instantiate()
	root.add_child(g)
	current_scene=g
	if not g.test_mode:
		quit(1)
		return
	await wait(3)
	g.issue_kit()
	g.receipts.pending.clear()
	g.close_panel()
	g.s.caught=4
	g.s.clock=3450.
	g.s.taught=true
	g.s.last_tide=2
	g.life.sync()
	await stand(Vector2(-31,9),90.,-12.)
	tap(KEY_1)
	g.set_process(false)
	var f=g.school
	var s=g.s
	var stock:int=s.supply[1]
	f.step(.01)
	var near_dist:float=f.cast_distance
	click(true)
	f.step(f.WINDUP_DELAY+f.THROW_TIME)
	check(f.state==f.WINDUP and f.ripple.visible and f.cast_distance==12. and f.cast_distance>near_dist,"charging extends range")
	g.update_ui()
	await picture("windup")
	f.step(.5*f.THROW_TIME)
	check(f.returning and is_equal_approx(f.charge,.5) and f.cast_distance<12.,"charge comes back")
	var middle:float=f.cast_distance
	g.update_ui()
	await picture("return")
	f.step(.5*f.THROW_TIME)
	check(is_zero_approx(f.charge) and is_equal_approx(f.cast_distance,near_dist),"returns to near cast")
	f.step(f.THROW_TIME*2.5)
	check(is_equal_approx(f.charge,.5) and not f.returning,"continuous second cycle")
	tap(KEY_ESCAPE)
	click(false)
	check(f.state==f.IDLE and s.supply[1]==stock,"cancel windup costs no bait")
	s.rod=true
	click(true)
	f.step(f.WINDUP_DELAY+f.THROW_TIME)
	check(f.cast_distance==18.,"upgraded range")
	f.step(.5*f.THROW_TIME)
	var preview:Vector3=f.aim
	click(false)
	check(f.state==f.WAITING and f.target.is_equal_approx(preview) and f.cast_distance>middle,"release on return matches preview")
	tap(KEY_ESCAPE)
	stock=s.supply[1]
	s.rod=false
	click(true)
	f.step(.04)
	click(false)
	check(f.state==f.WAITING and is_equal_approx(f.cast_distance,near_dist) and s.supply[1]==stock-1,"tap casts once")
	for i in 1250:
		f.step(.016)
		if f.dip>0.:break
	check(f.motion.fish.visible and f.hooked==null,"fish approaches before player strikes")
	check(f.dip>0. and f.state==f.WAITING,"nibble before bite")
	g.update_ui()
	await picture("nibble")
	click(true)
	click(false)
	check(f.state==f.IDLE and s.bag.is_empty(),"early strike")
	click(true)
	click(false)
	advance_to_bite(f)
	f.step(f.wait+.01)
	check(f.state==f.IDLE and s.bag.is_empty(),"missed bite")
	click(true)
	click(false)
	advance_to_bite(f)
	click(true)
	click(false)
	for i in 150:f.step(.016)
	check(f.state==f.IDLE and s.bag.is_empty(),"slack loses fish")
	click(true)
	click(false)
	advance_to_bite(f)
	click(true)
	f.strength=1.1
	f.chosen=1
	for i in 240:
		f.step(.016)
		if f.state==f.IDLE:break
	click(false)
	check(f.state==f.IDLE and s.bag.is_empty() and "断" in g.message,"forcing a run breaks line")
	click(true)
	click(false)
	advance_to_bite(f)
	click(true)
	var cm:float=f.length_cm
	var kg:float=f.weight_kg
	var saved:=false
	var max_gap:=0.
	var max_depth:=0.
	var min_depth:=2.
	var max_length:=0.
	var max_turn:=0.
	var prev:float=f.motion.yaw
	var followed:=false
	for i in 1200:
		var pull:bool=f.tension<.68 and (not f.burst or f.tension<.16)
		if pull!=Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):click(pull)
		f.step(.016)
		if f.state==f.REEL:
			var pos:Vector3=f.hooked.position
			var gap:Vector3=pos-f.float_tip.position
			max_gap=maxf(max_gap,Vector2(gap.x,gap.z).length())
			max_depth=maxf(max_depth,-pos.y)
			min_depth=minf(min_depth,-pos.y)
			max_length=maxf(max_length,f.motion.mouth.distance_to(f.float_tip.position))
			max_turn=maxf(max_turn,absf(angle_difference(prev,f.motion.yaw)))
			prev=f.motion.yaw
			if f.motion.pressure>.08:followed=true
		if not saved and f.burst and f.run_left<.32:
			g.update_ui()
			await picture("fight")
			saved=true
		if not f.state:break
	click(false)
	print("gap ",max_gap," depth ",min_depth,"..",max_depth," leader ",max_length," max turn ",max_turn)
	check(followed and max_length<=f.motion.LEADER+.002 and max_gap>.34,"independent motion within leader length")
	check(max_depth-min_depth>.11 and max_turn<.12,"dives and turns smoothly")
	g.update_ui()
	await picture("landed")
	check(saved and s.bag.size()==1 and s.bag[0].kg==kg and s.bag[0].cm==cm,"fight and catch match")
	tap(KEY_L)
	check(s.bag[0].locked,"lock catch without opening bag")
	tap(KEY_L)
	check(not s.bag[0].locked,"undo quick lock")
	check(not f.float_tip.visible and not f.ripple.visible and not f.line_segments[0].visible and f.hooked==null,"rig resets")
	var duplicate:Dictionary=f.last_fish.duplicate()
	s.bag.push_front(duplicate)
	var log_copy:Array=s.records.duplicate(true)
	key(KEY_V)
	f.tick_card(.32)
	key(KEY_V,false)
	f.tick_card(.93)
	check(s.bag.size()==2 and f.release_time<0.,"tap V cancels without loss")
	key(KEY_V)
	f.tick_card(.44)
	tap(KEY_L)
	f.tick_card(.98)
	key(KEY_V,false)
	check(s.bag.size()==2 and f.last_fish.locked,"lock interrupts release")
	tap(KEY_L)
	key(KEY_V)
	f.tick_card(.55)
	g.update_ui()
	await picture("release-hold")
	f.tick_card(.31)
	key(KEY_V,false)
	check(s.bag.size()==1 and is_same(duplicate,s.bag[0]),"release only exact catch")
	check(s.records==log_copy and s.caught==5,"preserve record and count")
	f.step(.1)
	check(f.motion.fish.visible and f.ripple.visible and f.motion.fish.position.y<0.,"released fish swims underwater")
	for j in 96:f.step(1./60.)
	check(not f.motion.fish.visible and f.escape_age<0. and f.state==f.IDLE,"released fish clears for next cast")
	# Compare casts from a fixed spot, including the extremes at 30 and 120 Hz.
	s.bait=0
	var original_mute:bool=g.mute
	g.mute=true
	g.eyes.rotation_degrees.x=-41.
	click(true)
	f.step(.01)
	click(false)
	check(f.state==f.IDLE and not f.castable,"reject ankle-deep water")
	for fps in [30,120]:
		for pitch in [-28.,-3.]:
			g.eyes.rotation_degrees.x=pitch
			s.rod=pitch>-10.
			var dt:float=1./fps
			click(true)
			f.step((f.WINDUP_DELAY+f.THROW_TIME) if s.rod else dt)
			click(false)
			var before:int=s.bag.size()
			var dry:=false
			var led:=false
			for n in range(fps*25):
				if f.state==f.IDLE:break
				if f.state==f.BITE:click(true)
				if f.state==f.REEL:
					g.eyes.rotation_degrees.y=90.+11.*sin(n*dt)
					var pull:bool=f.tension<.63 and (not f.burst or f.tension<.13)
					if pull!=Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):click(pull)
				f.step(dt)
				if f.state==f.REEL:
					if f.motion.floor_at(f.hooked.position)>-.085:dry=true
					if absf(f.motion.steering)>.01:led=true
			click(false)
			check(s.bag.size()==before+1 and not dry and led,"shore and steering %d Hz, pitch %d"%[fps,pitch])
			g.eyes.rotation_degrees.y=90.
	g.mute=original_mute
	g.set_process(true)
	g.hands.equip(0)
	var home=g.home
	s.kit[5]=1
	await stand(Vector2(-6,5),0.,-31.)
	home.begin(5)
	home.place()
	var tank=home.first(5)
	check(tank!=null,"place tank")
	if tank:
		for k in 4:
			tank.stored.append({"kind":k,"cm":[33.,56.,46.,39.][k],"kg":.72,"locked":false})
		home.render_all()
		await stand(tank.p+Vector2(.22,1.65),7.6,-18.)
		check(home.tank_fish.size()==4 and home.tank.streams.size()==8,"four models in aquarium")
		g.overlay.hide()
		g.set_process(false)
		home.swim(2.55)
		await picture("reef")
		home.render_all()
		check(home.tank_fish.size()==4 and home.tank.streams.size()==8,"no duplicate visual effects")
	print("TEST ERRORS ",errors)
	quit(errors)
