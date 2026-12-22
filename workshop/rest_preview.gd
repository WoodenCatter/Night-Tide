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
	g.salvage_laser()
	g.report_shift()
	g.receipts.pending.clear()
	g.s.clock=1040.
	g.life.sync()
	g.message_timer=0.
	g.menu.open("sleep",g.home.first(1).id)
	print("START ",Engine.get_process_frames())
	await frames(23)
	g.menu.act("sleep")
	await frames(175)
	print("END ",Engine.get_process_frames())
	quit()
