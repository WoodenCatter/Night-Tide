extends "res://workshop/angling_checks.gd"
# Real-time input sequence for the Godot movie writer. Only the scratch world is used.
func run():
	g=load("res://demo/night_tide.tscn").instantiate()
	root.add_child(g)
	current_scene=g
	if not g.test_mode:
		quit(1)
		return
	await wait(4)
	g.issue_kit()
	g.receipts.pending.clear()
	g.close_panel()
	var s=g.s
	var home=g.home
	s.homes=home.pieces(0,Vector2(-6,0),0,-1)
	s.next+=1
	s.homes=home.pieces(1,Vector2(-7,0),0,-1)
	s.next+=1
	s.homes=home.pieces(5,Vector2(-4.9,0),3,-1)
	s.next+=1
	var tank=home.first(5)
	for k in 4:
		tank.stored.append({"kind":k,"cm":[33.,56.,46.,39.][k],"kg":.72,"locked":false})
	home.render_all()
	s.caught=1
	s.clock=911.
	g.life.sync()
	await stand(Vector2(-31,9),90.,-17.)
	tap(KEY_1)
	await wait(22)
	seed(4748)
	click(true)
	await wait(135)
	click(false)
	var f=g.school
	for i in 700:
		if f.state==f.BITE:break
		await physics_frame
	print("Bite ",f.state," ",f.cast_distance)
	await wait(26)
	click(true)
	for i in 700:
		if f.state!=f.REEL:break
		var pull:bool=not f.burst or f.tension<.095
		if f.tension>.69:pull=false
		if pull!=Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):click(pull)
		await physics_frame
	click(false)
	await wait(32)
	tap(KEY_L)
	await wait(100)
	check(s.bag.size()==1 and s.bag[0].locked,"complete catch in preview")
	g.overlay.hide()
	g.set_process(false)
	g.hands.equip(0)
	g.school.pole.hide()
	var at:Vector3=home.objects[tank.id].position
	g.set_physics_process(false)
	for i in 100:
		var u:=smoothstep(0.,1.,i/100.)
		g.body.position=at+Vector3(-1.63+.30*u,-.5,.055)
		g.eyes.rotation_degrees=Vector3(-3.,-92.,0.)
		home.swim(1.45+i/30.)
		await process_frame
	quit(errors)
