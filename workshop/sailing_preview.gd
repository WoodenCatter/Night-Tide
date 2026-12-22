extends "res://workshop/playthrough.gd"

func hold(count:int):
	for i in count:await process_frame

func pan(to:Vector3,count:int):
	var start:Vector3=g.eyes.rotation
	for i in count:
		var t:=smoothstep(0.,1.,float(i+1)/count)
		g.eyes.rotation=Vector3(lerp_angle(start.x,to.x,t),lerp_angle(start.y,to.y,t),0.)
		await process_frame

func run():
	g=load("res://demo/night_tide.tscn").instantiate()
	root.add_child(g)
	current_scene=g
	if not g.test_mode:
		quit(1)
		return
	g.issue_kit()
	var sea=g.sea
	var s=g.s
	s.homes=g.home.pieces(0,Vector2(-6,0),0,-1)
	s.next+=1
	s.homes=g.home.pieces(1,Vector2(-7,0),0,-1)
	s.next+=1
	g.home.render_all()
	s.taught=true
	s.caught=3
	s.money=145
	s.clock=2558.
	s.last_tide=2
	g.life.sync()
	sea.purchase(2)
	g.receipts.clear()
	g.message_timer=0.
	sea.ashore()
	g.body.position.z-=3.7
	g.eyes.rotation_degrees=Vector3(-20,216,0)
	await hold(30)
	await pan(Vector3(-.1,PI,0),38)
	key(KEY_E)
	check(sea.state.afloat,"cast off")
	sea.state.attack=10.4
	await hold(18)
	walk_key(KEY_W,true)
	for j in 500:
		if not sea.foes.is_empty():break
		await process_frame
	check(not sea.foes.is_empty(),"encounter")
	key(KEY_2)
	for j in 194:
		if sea.foes.is_empty():break
		var at:Vector3=sea.foes[0].node.position+Vector3.UP*.61
		var look:=Basis.looking_at(at-g.eyes.global_position)
		g.eyes.global_basis=g.eyes.global_basis.slerp(look,.26)
		if j==97:mouse(true)
		await process_frame
	mouse(false)
	check(sea.foes.is_empty(),"repelled attacker while underway")
	await hold(10)
	await pan(Vector3(-.08,PI,0),29)
	key(KEY_2)
	for j in 260:
		if sea.state.p.y>=175.:break
		await process_frame
	walk_key(KEY_W,false)
	walk_key(KEY_SPACE,true)
	await hold(28)
	walk_key(KEY_SPACE,false)
	check(sea.berth()==1,"brake at pier")
	key(KEY_E)
	check(sea.far_island(),"landed")
	walk_key(KEY_W,true)
	await pan(Vector3(.21,PI,0),64)
	await hold(45)
	walk_key(KEY_W,false)
	await pan(Vector3(.06,PI,0),31)
	await hold(24)
	print("CUT ",Engine.get_process_frames())
	# Cut to the shrimp beds on the western side of the pier.
	g.body.position=g.land.point(Vector2(-19.,191.6),.1)
	g.body.velocity=Vector3.ZERO
	g.eyes.rotation_degrees=Vector3(-14,0,0)
	s.supply[3]=5
	s.bait=3
	key(KEY_1)
	await hold(37)
	var rod=g.school
	mouse(true)
	mouse(false)
	for j in 610:
		if rod.state!=rod.WAITING:break
		await process_frame
	check(rod.state==rod.BITE and rod.chosen==6,"ribbon bite")
	await hold(10)
	mouse(true)
	for j in 580:
		if rod.state!=rod.REEL:break
		var pull:bool=rod.tension<.64 and (not rod.burst or rod.tension<.15)
		if pull!=Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):mouse(pull)
		await process_frame
	mouse(false)
	await hold(60)
	check(s.best[6]>0.,"landed ribbon")
	key(KEY_J)
	g.menu.book.select_kind(6)
	await hold(80)
	print("TEST ERRORS ",errors)
	quit(errors)
