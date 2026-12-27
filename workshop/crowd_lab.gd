extends "res://workshop/playthrough.gd"

func press(code:Key):
	var event:=InputEventKey.new()
	event.keycode=code
	event.pressed=true
	Input.parse_input_event(event)
	await frames(2)
	event=event.duplicate()
	event.pressed=false
	Input.parse_input_event(event)
	await frames(2)

func run():
	if not "--demo-test" in OS.get_cmdline_user_args():quit(1);return
	var lab=load("res://demo/crowd_lab.tscn").instantiate()
	root.add_child(lab)
	current_scene=lab
	g=lab.g
	await frames(6)
	check(g.practice and g.s.homes.size()==1 and g.life.foes.size()==1,"isolated sentry drill")
	shots="--screens" in OS.get_cmdline_user_args()
	if shots:
		key(KEY_F4)
		g.message_timer=0.
		await frames(24)
		await g.snap("ai-approach")
		await frames(24)
		await g.snap("ai-recoil")
	else:await frames(54)
	check(g.life.foes.size()==1 and g.life.foes[0].react>0.,"side hit")
	if shots:
		await frames(15)
		await g.snap("ai-turn")
		await frames(22)
		await g.snap("ai-counter")
		lab.level=1
		lab.reset_wave(false)
		g.message_timer=0.
		await frames(72)
		await g.snap("ai-live")
		lab.level=3
		lab.reset_wave(false)
		g.message_timer=0.
		await frames(36)
		await g.snap("thread-hud")
		print("TEST ERRORS ",errors)
		quit(errors)
		return
	for i in lab.COUNTS.size():
		await press(KEY_BACKSLASH if i==0 else KEY_BRACKETRIGHT)
		check(g.life.foes.size()==lab.COUNTS[i] and g.life.crowd.points.size()==lab.COUNTS[i],"live actors %d"%lab.COUNTS[i])
	var grid=g.life.crowd
	if grid.can_thread:
		check(grid.parallel,"auto selects worker for 500")
		await press(KEY_P)
		check(not grid.parallel and g.life.foes.size()==500,"force serial without reset")
		await press(KEY_P)
		check(grid.parallel and g.life.foes.size()==500,"force worker without reset")
		await press(KEY_P)
		check(grid.mode==grid.AUTO,"return to automatic")
	await press(KEY_BRACKETLEFT)
	check(g.life.foes.size()==200,"downshift")
	await press(KEY_T)
	await frames(6)
	check(g.life.foes.size()==1 and g.home.first(11)!=null,"restart after stress test")
	await press(KEY_ESCAPE)
	check(g.menu.visible and g.menu.mode=="pause","practice-only pause menu")
	print("TEST ERRORS ",errors)
	quit(errors)
