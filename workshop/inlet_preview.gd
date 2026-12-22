extends "res://workshop/patrol_preview.gd"

func run():
	await prepare()
	s.clock=3451.
	s.tracked=-1
	s.bait=1
	s.supply[1]=8
	g.life.sync()
	g.message_timer=0.
	g.eyes.look_at(Vector3(-35.6,0.,9.5))
	await frames(6)
	seed(77)
	print("START ",Engine.get_process_frames())
	await frames(30)
	click(true)
	await frames(2)
	click(false)
	print("WAIT ",rod.wait-rod.flight," s   ",rod.motion.fish.position)
	check(rod.state==rod.WAITING and rod.resident==null,"ordinary ocean cast")
	await frames(54)
	look_closer(true)
	for i in 580:
		if rod.state!=rod.WAITING:break
		await process_frame
	check(rod.state==rod.BITE,"contact")
	await frames(8)
	click(true)
	look_closer(false)
	for i in 480:
		if rod.state!=rod.REEL:break
		var pull:bool=rod.tension<.63 and (not rod.burst or rod.tension<.18)
		if pull!=Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):click(pull)
		await process_frame
	click(false)
	check(s.bag.size()==1,"landed")
	await frames(79)
	print("END ",Engine.get_process_frames())
	# Jump cut to the last part of a real, staggered migration.
	await stand(Vector2(-7,-28),0.,-25.)
	s.clock=3580.
	s.bait=2
	s.supply[2]=6
	rod.dismiss_card()
	g.life.sync()
	var pool=rod.feeding.patches[2]
	for f in pool.residents:rod.feeding.landed(f)
	var first=pool.residents[0]
	s.clock=s.pool_entries[first.key]+4.
	g.message_timer=0.
	g.life.sync()
	g.overlay.hide()
	rod.pole.hide()
	g.set_process(false)
	print("POOL ",Engine.get_process_frames())
	for i in 515:
		var u:=smoothstep(20.,295.,float(i))
		g.ticks+=1./30.
		s.clock+=1./30.
		rod.swim(g.ticks,1./30.)
		var point:Vector3=first.mesh.position
		var from:=Vector3(-7.75,9.2,-24.5)
		var to:=Vector3(-10.65,4.7,-30.1)
		g.eyes.global_position=from.lerp(to,u)
		var look_at:=Vector3(-8.,0.,-35.)
		look_at=look_at.lerp(Vector3(point.x,0.,point.z),smoothstep(0.,198.,float(i))*.74)
		g.eyes.look_at(look_at)
		await process_frame
	check(not first.incoming and first.mesh.visible,"arrival")
	print("TEST ERRORS ",errors)
	quit(errors)
