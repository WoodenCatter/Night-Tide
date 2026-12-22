extends "res://workshop/cabin_checks.gd"

func frames(count:int):
	for i in count:await process_frame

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
	await stand(Vector2(-6,5),0,-18.)
	g.home.begin(0)
	g.home.place()
	var p:Vector2=g.home.first(0).p
	await stand(p+Vector2(1,1),0,-42.)
	g.home.begin(1)
	g.home.place()
	await stand(p+Vector2(0.,.9),-29.,-38.)
	g.s.caught=3
	g.s.taught=true
	g.s.heard_day=2
	g.s.clock=1980.
	g.s.fatigue=58.
	g.life.sync()
	g.message_timer=0.
	print("START ",Engine.get_process_frames())
	await frames(7)
	g.life.begin_sleep(2160.)
	await frames(90)
	g.s.last_tide=2
	g.s.clock=2760.
	g.s.fatigue=55.
	g.life.sync()
	g.message_timer=0.
	await frames(18)
	g.life.begin_sleep(3000.)
	await frames(94)
	print("CUT ",Engine.get_process_frames())
	g.s.kit[11]=1
	g.s.clock=4020.
	g.s.last_tide=3
	g.life.sync()
	await stand(Vector2(-11,5),0,-24.)
	g.home.begin(11)
	g.home.place()
	var tower=g.home.first(11)
	await stand(tower.p+Vector2(2.4,3.2),50.,-7.)
	g.eyes.look_at(g.land.point(tower.p+Vector2(-2.8,0.),.92))
	g.message_timer=0.
	g.life.raid=30.
	g.life.next_wave=35.
	g.life.tide_end=29.
	for i in 3:
		g.life.creature(tower.p+Vector2(-10.-i,-1.75+1.75*i))
	print("START ",Engine.get_process_frames())
	await frames(98)
	tap(KEY_2)
	await frames(21)
	var event:=InputEventMouseButton.new()
	event.button_index=MOUSE_BUTTON_LEFT
	event.pressed=true
	g._unhandled_input(event)
	await frames(90)
	event.pressed=false
	g._unhandled_input(event)
	await frames(20)
	print("END ",Engine.get_process_frames())
	quit()
