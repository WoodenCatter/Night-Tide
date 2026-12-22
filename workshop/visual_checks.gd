extends "res://workshop/cabin_checks.gd"

func run():
	shots="--screens" in OS.get_cmdline_user_args()
	g=load("res://demo/night_tide.tscn").instantiate()
	root.add_child(g)
	current_scene=g
	await wait(4)
	if not g.test_mode:
		quit(1)
		return
	g.issue_kit()
	g.receipts.pending.clear()
	g.close_panel()
	await wait(8)
	check(g.nearby_speaker()==g.life.host,"speaker at arrival")
	g.hands.equip(1)
	await wait(15)
	check("交谈" in g.prompt.text,"prompt")
	var before:float=g.s.clock
	var rot:Vector3=g.eyes.rotation
	tap(KEY_E)
	await wait(7)
	check(g.dialogue.blend>0. and g.dialogue.blend<1. and g.dialogue.view.fov!=g.eyes.fov,"camera interpolates on entry")
	await wait(13)
	check(g.dialogue.visible and g.dialogue.view.current,"speaker camera")
	check(g.s.clock==before and not g.school.pole.visible,"world paused, rod hidden")
	await picture("field-talk")
	var click:=InputEventMouseButton.new()
	click.position=g.dialogue.buttons[1].get_center()
	click.button_index=MOUSE_BUTTON_LEFT
	click.pressed=true
	root.push_input(click,true)
	click.pressed=false
	root.push_input(click,true)
	check(g.dialogue.page=="fish" and g.hands.current==1,"choice without slot change")
	await picture("field-fish")
	tap(KEY_1)
	check(g.dialogue.page=="bait","nested page")
	tap(KEY_DOWN)
	tap(KEY_ENTER)
	check(g.dialogue.page=="hello","return to topic list")
	tap(KEY_3)
	tap(KEY_1)
	check(g.dialogue.page=="night","handoff branch")
	tap(KEY_ESCAPE)
	await wait(5)
	check(g.dialogue.leaving and g.dialogue.view.current and g.dialogue.blend<1.,"camera returns before play resumes")
	await wait(11)
	check(not g.menu.visible and g.eyes.current and g.eyes.rotation==rot and g.school.pole.visible,"restores view and gear")
	tap(KEY_E)
	tap(KEY_4)
	check(not g.menu.visible and g.hands.current==1,"choice closes")
	g.hands.equip(0)
	await stand(Vector2(17,5),17.,-8.)
	await picture("field-host")
	var grove:MultiMeshInstance3D
	for part in g.decor.get_children():
		if part.name=="PalmTrunks":grove=part
	check(grove!=null,"trunks instantiated")
	if grove:
		var tree:=grove.multimesh.get_instance_transform(0)
		var at:=tree.origin+Vector3(1.9,.1,1.8)
		await stand(Vector2(at.x,at.z),0.,0.)
		g.eyes.look_at(tree.origin)
		print(tree)
		await picture("field-bark")
	check(g.nearby_speaker()==null,"distance gate")
	await stand(Vector2(-31,9),90.,-12.)
	g.hands.equip(3)
	await wait(4)
	check(g.compass.visible and not g.compass.marks.is_empty(),"compass locates building plot")
	g.hands.equip(0)
	await stand(Vector2(-6,5),0,-18.)
	g.home.begin(0)
	g.home.place()
	await wait(4)
	var guide=g.life.Specialist.conversation(g)
	check("屋子" in guide.pages.hello[0] and "床" in guide.pages.home[0] and not "按" in guide.pages.home[0],"cabin-specific advice")
	await stand(g.home.first(0).p+Vector2(1,1),0,-42.)
	g.home.begin(1)
	g.home.place()
	g.home.cancel()
	g.s.caught=1
	guide=g.life.Specialist.conversation(g)
	check("还差 2" in guide.pages.hello[0],"remaining catch advice")
	g.s.caught=4
	g.s.taught=true
	g.s.last_tide=2
	g.message_timer=0.
	g.s.clock=3450.
	g.life.sync()
	check(not g.life.host.visible,"speaker leaves")
	await stand(Vector2(-31,9),90.,-12.)
	for i in range(1,6):
		g.hands.equip(i,false)
		await wait(20)
		check(g.hands.current==i,"slot "+str(i))
		await picture("field-"+str(i))
	g.hands.equip(0)
	await stand(Vector2(-7,-25),31.,-12.)
	await picture("field-staff")
	g.s.clock=3280.
	g.life.sync()
	await stand(Vector2(15,6),-62.,-1.)
	await wait(115)
	check(g.terminal_ready(),"carrier ready")
	check(g.life.rotors.size()==4 and g.life.rpm<138.,"fan spin down")
	await picture("field-port")
	g.s.last_tide=3
	g.s.clock=4230.
	g.life.sync()
	g.life.step(5.)
	check(not g.life.carrier.visible,"departure")
	g.hands.equip(2)
	await wait(20)
	await picture("field-night")
	if "--save-test" in OS.get_cmdline_user_args():g.erase_save()
	print("TEST ERRORS ",errors)
	quit(errors)
