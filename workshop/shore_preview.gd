extends "res://workshop/angling_checks.gd"

# Render with --write-movie and --fixed-fps 30. All actions use the demo save.
func frames(n:int):
	for i in n:await process_frame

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
	s.clock=3450.
	s.caught=8
	s.taught=true
	s.last_tide=2
	s.rod=true
	s.supply[2]=6
	s.bait=2
	s.tracked=2
	for a in [[0,Vector2(-6,0)],[1,Vector2(-7,0)]]:
		s.homes=g.home.pieces(a[0],a[1],0,-1)
		s.next+=1
	g.home.render_all()
	g.life.sync()
	await stand(Vector2(-7,-19),0.,-16.)
	tap(KEY_1)
	await frames(27)
	var f=g.school
	click(true)
	await frames(18)
	click(false)
	check(f.state==f.IDLE and s.supply[2]==6,"inland cast blocked")
	await frames(15)
	key(KEY_W,true)
	await frames(71)
	key(KEY_W,false)
	await frames(4)
	var start:Quaternion=g.eyes.quaternion
	g.eyes.look_at(Vector3(-10.5,0.,-33))
	var goal:Quaternion=g.eyes.quaternion
	for i in 33:
		g.eyes.quaternion=start.slerp(goal,smoothstep(0.,32.,i))
		await process_frame
	await frames(20)
	seed(475)
	click(true)
	await frames(64)
	check(f.returning and f.castable,"ready on return "+str(g.xy())+" "+str(f.cast_distance)+" "+f.cast_problem)
	click(false)
	if f.state!=f.WAITING:
		quit(1)
		return
	while f.state==f.WAITING:await process_frame
	await frames(13)
	click(true)
	for i in 620:
		if f.state!=f.REEL:break
		var pull:bool=f.tension<.68 and (not f.burst or f.tension<.16)
		if pull!=Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):click(pull)
		await process_frame
	click(false)
	await frames(64)
	check(s.bag.size()==1 and s.bag[0].kind==2,"caught after walking to shore")
	print("TEST ERRORS ",errors)
	quit(errors)
