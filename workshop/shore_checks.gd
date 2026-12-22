extends "res://workshop/angling_checks.gd"

var rod

func look(q:Vector2):
	g.eyes.look_at(Vector3(q.x,0.,q.y))
	rod.step(.016)
	g.update_ui()

func test_shore(p:Vector2,q:Vector2,label:String):
	await stand(p,0.,0.)
	look(q)
	var spot:Vector3=rod.aim
	var stock:int=g.s.supply[1]
	check(rod.castable and rod.cast_distance<=7. and rod.ripple.visible,label+" short preview")
	click(true)
	click(false)
	check(rod.state==rod.WAITING and spot.is_equal_approx(rod.target) and g.s.supply[1]==stock-1,label+" short cast")
	rod.reset()

func run():
	shots="--screens" in OS.get_cmdline_user_args()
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
	s.caught=10
	s.clock=3450.
	s.taught=true
	s.last_tide=2
	s.supply[1]=30
	g.life.sync()
	tap(KEY_1)
	g.set_process(false)
	rod=g.school
	var f=rod
	# Before the shore check, both original casts landed despite the dry approach.
	for data in [[Vector2(-6,0),Vector2(-48,0),true],[Vector2(-19,9),Vector2(-40,9),false],[Vector2(-24,9),Vector2(-37,9),true],[Vector2(-27,9),Vector2(-37,9),false]]:
		s.rod=data[2]
		await stand(data[0],0.,0.)
		look(data[1])
		var stock:int=s.supply[1]
		click(true)
		check(f.state==f.IDLE and not f.near_bank and not f.ripple.visible,"no inland windup "+str(data[0]))
		f.step(1.28)
		click(false)
		check(f.state==f.IDLE and s.supply[1]==stock and not f.float_tip.visible,"no inland bait cost")
	s.rod=false
	await test_shore(Vector2(-31,9),Vector2(-35,9),"beach")
	await test_shore(Vector2(-44,-12.8),Vector2(-56,-4),"cliff")
	await test_shore(Vector2(36,17),Vector2(48,12),"east inlet")
	await test_shore(Vector2(-7,-28),Vector2(-3,-33),"east pool")
	await test_shore(Vector2(-7,-28),Vector2(-12,-32),"west pool")
	s.rod=true
	look(Vector2(-11.1,-33))
	var left:int=s.supply[1]
	click(true)
	f.step(f.WINDUP_DELAY+.23)
	g.update_ui()
	check(f.castable and f.water_band.y>f.charge and f.water_band.y<.5,"short green band over pool")
	await picture("shore-pool")
	f.step(f.THROW_TIME-.23)
	g.update_ui()
	check(not f.castable and f.depth_at_aim>.16 and "越过" in f.cast_problem,"ocean across pond rim blocked "+str(f.aim)+" depth "+str(f.depth_at_aim)+" "+f.cast_problem)
	await picture("shore-bank")
	click(false)
	check(f.state==f.IDLE and s.supply[1]==left,"pond overshoot costs nothing")
	look(Vector2(-11.1,-33))
	click(true)
	f.step(f.WINDUP_DELAY+2.*f.THROW_TIME-.15)
	check(f.returning and f.castable,"return to pond on downswing")
	click(false)
	check(f.state==f.WAITING and s.supply[1]==left-1,"release after overshoot")
	f.reset()
	await stand(Vector2(-31,9),90.,-3.)
	f.step(.02)
	check(is_equal_approx(f.cast_distance,7.),"level view cannot bypass tap cap")
	g.update_ui()
	await picture("shore-tap")
	left=s.supply[1]
	click(true)
	f.step(.22)
	check(f.cast_distance>=7. and f.cast_distance<7.1,"no backward jump on hold")
	g.eyes.rotation_degrees.y=-90.
	click(false)
	check(f.state==f.IDLE and s.supply[1]==left,"release rechecks direction")
	g.eyes.rotation_degrees.y=90.
	click(true)
	f.step(f.WINDUP_DELAY+f.THROW_TIME)
	check(f.castable and f.cast_distance==18. and f.water_band==Vector2(0,1),"open ocean full sweep")
	click(false)
	var start:Vector3=f.launch
	var duration:float=f.flight
	f.step(duration*.5)
	check(f.float_tip.position.y>start.lerp(f.target,.5).y and duration>.7,"float follows airborne arc")
	f.step(duration*.5+.001)
	check(f.float_tip.position.distance_to(f.target)<.12 and f.ripple.visible,"splash at preview")
	f.reset()
	tap(KEY_SPACE)
	await wait(4)
	click(true)
	check(f.state==f.IDLE and "站稳" in f.cast_problem,"jump cannot suspend player to cast")
	click(false)
	await wait(55)
	print("TEST ERRORS ",errors)
	quit(errors)
