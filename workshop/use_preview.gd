extends "res://workshop/cabin_checks.gd"

func frames(n:int):
	for i in n:await process_frame

func run():
	g=load("res://demo/night_tide.tscn").instantiate()
	root.add_child(g)
	current_scene=g
	await frames(5)
	if not g.test_mode:quit(1);return
	tap(KEY_E)
	await frames(42)
	tap(KEY_1)
	await frames(40)
	tap(KEY_2)
	await frames(49)
	tap(KEY_1)
	await frames(12)
	g.s.clock=2020.
	g.s.taught=true
	g.s.fatigue=22.
	g.s.food=39.
	g.s.hp=36.
	g.s.caught=3
	g.s.handover=true
	g.life.sync()
	g.receipts.clear()
	g.message_timer=0.
	g.body.position=g.land.point(Vector2(-31,9),.1)
	g.eyes.rotation_degrees=Vector3(-6.,83.,0.)
	var initial:float=g.energy()
	await frames(14)
	tap(KEY_4)
	await frames(15)
	g.hands.use()
	await frames(19)
	check(g.s.meals==2 and g.s.food<40.,"ration deferred")
	await frames(35)
	check(g.s.meals==1 and g.s.food>77.,"one ration")
	tap(KEY_5)
	await frames(17)
	g.hands.use()
	await frames(72)
	check(g.s.med==0 and g.s.hp==86.,"one treatment")
	check(g.energy()<initial,"energy decreases while awake")
	var fish={"kind":0,"locked":false,"cm":32.,"kg":.56}
	g.s.bag.append(fish)
	g.hands.begin_use(g.hands.GRILLED,fish)
	await frames(63)
	check(g.s.bag.is_empty() and g.s.food>99.,"fish meal")
	print("TEST ERRORS ",errors)
	quit(errors)
