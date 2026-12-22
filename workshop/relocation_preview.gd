extends "res://workshop/breach_checks.gd"

func hold(count:int):
	for i in count:await process_frame

func run():
	g=load("res://demo/night_tide.tscn").instantiate()
	root.add_child(g)
	current_scene=g
	if not g.test_mode:quit(1);return
	await hold(4)
	g.eyes.rotation.x-=.07
	g.eyes.rotation.y+=.23
	await hold(17)
	var pose:Transform3D=g.eyes.global_transform
	key(KEY_E)
	await hold(38)
	key(KEY_1)
	await hold(39)
	key(KEY_ESCAPE)
	await hold(20)
	check(g.eyes.current and g.eyes.global_transform.is_equal_approx(pose),"return to initial pose")
	g.issue_kit()
	g.receipts.clear()
	g.s.caught=2
	add_part(0,Vector2(-10,0))
	add_part(1,Vector2(-11.1,0))
	add_part(2,Vector2(-8.8,0))
	g.home.render_all()
	g.body.position=g.land.point(Vector2(-31,9),.09)
	g.eyes.rotation_degrees=Vector3(-14.,90.,0.)
	key(KEY_1)
	await hold(15)
	mouse(true)
	mouse(false)
	while g.school.state==g.school.WAITING:await process_frame
	mouse(true)
	await hold(155)
	mouse(false)
	check(g.has_laser() and g.s.caught==2 and g.s.bag.is_empty(),"single recovered laser")
	await hold(22)
	g.receipts.clear()
	g.s.clock=2010.
	g.s.caught=3
	g.s.taught=true
	g.s.kit[0]=2
	g.life.sync()
	g.body.position=g.land.point(Vector2(-6,6),.09)
	g.eyes.rotation_degrees=Vector3(-15.,0.,0.)
	key(KEY_3)
	await hold(10)
	key(KEY_Z)
	await hold(38)
	g.menu.inventory.activate("cell0")
	await hold(27)
	mouse(true)
	mouse(false)
	await hold(19)
	check(g.home.chosen==0,"repeat active")
	key(KEY_ESCAPE)
	await hold(12)
	mouse(true)
	mouse(false)
	await hold(15)
	check(g.home.moving_rooms==2,"grab building")
	for i in 57:
		var t:=smoothstep(0.,1.,float(i)/56.)
		g.eyes.rotation_degrees=Vector3(-15.+4.*t,-76.*t,0.)
		await process_frame
	key(KEY_R)
	await hold(30)
	check(g.home.why=="","rotated move valid "+g.home.why)
	mouse(true)
	mouse(false)
	await hold(29)
	print("TEST ERRORS ",errors)
	quit(errors)
