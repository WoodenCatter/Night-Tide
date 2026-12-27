extends "res://workshop/playthrough.gd"

func wheel(code:int,at:Vector2):
	var ev:=InputEventMouseButton.new()
	ev.button_index=code
	ev.pressed=true
	ev.position=at
	g._unhandled_input(ev)

func run():
	shots="--screens" in OS.get_cmdline_user_args()
	g=load("res://demo/night_tide.tscn").instantiate()
	root.add_child(g)
	current_scene=g
	if not g.test_mode:
		quit(1)
		return
	await frames(5)
	g.issue_kit()
	var s=g.s
	var a=g.life
	var sea=g.sea
	var atlas=g.atlas
	s.taught=true
	s.caught=4
	s.money=200
	s.clock=2200.
	s.homes=g.home.pieces(0,Vector2(-6,0),0,-1)
	s.next+=1
	s.homes=g.home.pieces(1,Vector2(-7,0),0,-1)
	s.next+=1
	g.home.render_all()
	sea.purchase(2)
	g.receipts.clear()
	a.sync()
	var smooth:=true
	for i in 90:
		var before:Vector3=g.sunlight.basis.z
		a.step(1./60.)
		var diff:float=g.sunlight.basis.z.distance_to(before)
		if diff<.00001 or diff>.0001:smooth=false
	check(smooth,"fractional solar position over minute boundary")
	var initial:float=s.clock
	var sun:Vector3=g.sunlight.basis.z
	key(KEY_M)
	check(g.in_map and not atlas.wide and atlas.island==0,"M opens local map")
	check(g.pins[0].get_theme_stylebox("normal") is StyleBoxEmpty and g.controls.z_index>g.pins[7].z_index,"outline labels and raised footer")
	await show("atlas-home")
	key(KEY_TAB)
	check(atlas.wide and g.cursor.visible,"regional map from shore")
	await show("atlas-shelf")
	wheel(MOUSE_BUTTON_WHEEL_UP,atlas.project(sea.Rock.CENTER))
	check(not atlas.wide and atlas.island==1 and not g.cursor.visible,"zoom into remote island")
	key(KEY_T)
	key(KEY_T)
	check(atlas.preview==2 and s.clock==initial and sun.distance_to(g.sunlight.basis.z)>.1,"preview night without advancing time")
	await show("atlas-gull")
	wheel(MOUSE_BUTTON_WHEEL_DOWN,Vector2.ZERO)
	check(atlas.wide,"zoom out")
	key(KEY_LEFT)
	check(not atlas.wide and atlas.island==0,"browse two islands")
	key(KEY_M)
	check(not g.in_map and not atlas.visible and sun.is_equal_approx(g.sunlight.basis.z),"restore actual sunlight")
	s.clock=2700.
	s.last_tide=2
	a.sync()
	sea.ashore()
	g.eyes.rotation_degrees=Vector3(-2,180,0)
	g.ticks=4.9
	g.message_timer=0.
	await frames(10)
	await show("light-distant")
	sea.state.port=1
	sea.moor()
	sea.ashore()
	g.ticks=7.1
	g.eyes.rotation_degrees=Vector3(13,180,0)
	await frames(16)
	await show("light-near")
	key(KEY_M)
	check(atlas.island==1 and not atlas.wide and g.cursor.visible,"Gull local map")
	key(KEY_TAB)
	check(atlas.wide,"regional map from Gull")
	key(KEY_M)
	s.clock=3959.98
	a.sync()
	await frames(6)
	check(a.raid>=0. and a.outer_raid and a.foes.is_empty(),"natural dusk on Gull starts warning")
	check(g.hint_target()[2].y>180.,"local compass bearing")
	var data=s.homes.duplicate(true)
	for i in 310:a.patrol(1./30.)
	check(a.foes.size()==2 and a.foes[0].p.y>180.,"two local attackers")
	var snap=a.snapshot()
	a.clear_shore()
	s.assault=snap
	a.begin_raid(true)
	check(a.outer_raid and a.foes.size()==2 and is_equal_approx(a.raid,snap.time),"resume outer raid")
	key(KEY_E)
	check(not sea.state.afloat,"cannot board during a wave")
	for i in 210:a.patrol(1./30.)
	check(a.foes.size()==3,"one leisure reinforcement after first pair")
	for i in 150:
		if a.foes[0].p.distance_to(g.xy())<5.:break
		a.patrol(1./30.)
	g.eyes.look_at(a.foes[0].node.position+Vector3.UP*.55)
	g.hands.equip(2)
	g.message_timer=0.
	await frames(5)
	await show("gull-tide")
	check(data==s.homes,"no remote base damage")
	for f in a.foes:
		check(f.target.get("kind","") not in ["wall","turret"],"no home target")
	a.finish(false)
	s.clock=4800.
	a.sync()
	sea.ashore()
	key(KEY_F)
	check(a.outer_raid and a.raid>=0. and g.minute()==1080.,"waiting for dark triggers a local warning")
	a.from_beach=true
	a.next_wave=0.
	a.tide_end=1.
	# A faster swimmer may already have landed a hit in the previous wave.
	# Only a new hit proves the approach from this side of the island.
	var pier_hp:float=s.hp
	print("BEFORE PIER ",pier_hp)
	for i in 800:
		if s.hp<pier_hp:break
		a.step(1./30.)
	var attacker=a.closest()
	check(s.hp<pier_hp and attacker!=null and sea.rock.on_deck(attacker.p),"attack via deck from the inland end")
	print("PIER ",s.hp," ",g.xy()," ",a.foes[0].p if a.foes else null)
	if a.foes:
		s.hp=1.
		a.combat.hurt=0.
		for i in 300:
			if not sea.far_island():break
			a.step(1./30.)
	check(not sea.far_island() and s.hp==100. and a.raid<0. and a.foes.is_empty(),"defeat returns to main with boat and clears encounter")
	s.calm=true
	sea.state.port=1
	sea.moor()
	sea.ashore()
	s.clock=6200.
	key(KEY_F)
	check(a.raid<0. and g.night(),"calm mode remains peaceful")
	if "--save-test" in OS.get_cmdline_user_args():g.erase_save()
	print("TEST ERRORS ",errors)
	quit(errors)
