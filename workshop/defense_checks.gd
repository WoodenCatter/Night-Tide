extends "res://workshop/cabin_checks.gd"

func run():
	shots="--screens" in OS.get_cmdline_user_args()
	g=load("res://demo/night_tide.tscn").instantiate()
	root.add_child(g)
	current_scene=g
	if not g.test_mode:
		quit(1)
		return
	await wait(6)
	g.issue_kit()
	g.receipts.pending.clear()
	g.close_panel()
	var s=g.s
	var a=g.life
	var c=a.combat
	var h=g.home
	s.clock=1981.
	s.taught=true
	s.caught=4
	a.sync()
	check(s.heard_day==2 and g.rover.caller.stream.get_length()>4.,"global market voice")
	var samples:={}
	for day in range(3,45):
		g.rover.restock(day)
		samples[str(g.rover.stock)]=1
	check(samples.size()>15,"varied stock by visit")
	await stand(Vector2(-6,5),0,-18.)
	h.begin(0)
	h.place()
	var room=h.first(0)
	check(room!=null,"home")
	if not room:quit(1);return
	var inside=h.pieces(11,room.p,0,-1)
	check("舱外" in h.validate(inside,s.next,g.xy()),"outdoor only")
	s.kit[11]=1
	await stand(Vector2(-11,5),0,-24.)
	h.begin(11)
	h.place()
	var turret=h.first(11)
	check(turret!=null,"printed turret")
	if not turret:quit(1);return
	print("turret ",turret.p)
	await stand(turret.p+Vector2(-1.15,3.8),-17.,-13.)
	g.message_timer=0.
	await picture("sentry")
	var hp:float=s.hp
	tap(KEY_2)
	await wait(19)
	var ev:=InputEventMouseButton.new()
	ev.button_index=MOUSE_BUTTON_LEFT
	ev.pressed=true
	g._unhandled_input(ev)
	for j in 160:
		if c.locked:break
		await process_frame
	check(c.locked and c.shots>=11 and a.raid<0.,"continuous fire and overheat outside raid")
	check(s.hp==hp and not room.scratched and turret.get("dents",0)==0,"no friendly damage")
	await picture("sentry-heat")
	ev.pressed=false
	g._unhandled_input(ev)
	var total:int=c.shots
	c.step(3.)
	check(not c.held and not c.locked and c.shots==total,"release and cool")
	check(c.damage(5.)>c.damage(14.) and c.damage(14.)>c.damage(24.),"falloff")
	tap(KEY_2)
	s.clock=1980.
	s.fatigue=58.
	a.begin_sleep(2160.)
	check(g.rest.arc_position(1980.).x<.5 and g.rest.arc_position(2160.).is_equal_approx(Vector2(.5,.15)),"morning to noon arc")
	g.rest.animate(1.)
	await picture("sleep-day")
	g.rest.animate(3.)
	g.rest.start=2160.
	g.rest.finish=2520.
	check(g.rest.arc_position(2520.).x>.91,"sun reaches western horizon at dusk")
	check(g.rest.arc_position(2880.).is_equal_approx(Vector2(.5,.15)),"midnight moon at zenith")
	s.clock=2520.
	a.sync()
	a.begin_raid()
	await stand(room.p,90.,-8.)
	g.set_process(false)
	a.patrol(9.99-a.raid)
	check(a.foes.is_empty(),"waves begin after warning")
	a.patrol(.02)
	check(a.foes.size()==2,"two at once")
	var st=a.snapshot()
	var until:float=a.tide_end
	a.finish(false)
	s.assault=st
	a.begin_raid(true)
	check(a.foes.size()==2 and a.tide_end==until and a.next_wave==16.,"restore wave in progress")
	var expected:int=ceili((a.tide_end-10.)/6.)+1
	while a.raid<until:a.patrol(.05)
	print("duration ",until," expected ",expected)
	check(a.next_wave>=until and a.raid>=0. and not a.foes.is_empty(),"stop spawning with survivors")
	var last_wave:float=a.next_wave
	for i in 1600:
		if a.raid<0.:break
		a.patrol(.05)
	check(a.next_wave==last_wave and a.raid<0.,"raid ends without intervention")
	check(s.hp==hp,"protected indoors")
	await wait(5)
	a.raid=30.
	a.tide_end=29.
	a.next_wave=35.
	room=h.first(0)
	var f=a.creature(room.p+Vector2(2.75,.65))
	check(a.choose_goal(f).kind=="wall","wall shields player")
	var anger:int=f.anger
	for j in 250:
		a.advance(f,.05)
		if f.leaving:break
	check(f.leaving and f.anger==0 and room.scratched and room.has("wear"),"limited anger and wall wear")
	var face:int=room.wear.keys()[0]
	check(h.objects[room.id].get_node("Wall%d"%face).has_meta("scuffed"),"marks on attacked wall")
	a.finish(false)
	h.repair(room)
	check(not room.scratched and not room.has("wear"),"wall repaired")
	g.close_panel()
	await wait(6)
	turret=h.first(11)
	a.raid=30.
	a.next_wave=35.
	a.tide_end=29.
	f=a.creature(turret.p+Vector2(-9.,0.))
	for i in 45:
		a.patrol(.033)
		if f.strength<3.:break
	check(f.strength<3. and f.threat>0. and a.choose_goal(f).kind=="turret","sentry hits and draws aggro")
	for i in 100:
		if a.raid<0.:break
		a.patrol(.033)
	check(a.foes.is_empty(),"sentry wins")
	await wait(4)
	a.raid=30.
	f=a.creature(turret.p+Vector2(-1.3,0))
	turret.dents=14
	for i in 23:a.advance(f,.045)
	check(turret.dents==15,"turret disabled")
	a.finish(false)
	g.set_process(true)
	await stand(turret.p+Vector2(0,1.83),0.,-24.)
	g.eyes.look_at(g.home.objects[turret.id].position+Vector3.UP)
	tap(KEY_E)
	check(turret.dents==15,"inspection is free")
	s.patches=1
	tap(KEY_3)
	tap(KEY_Z)
	g.menu.inventory.activate("tool4")
	h.apply_tool()
	check(turret.dents==0 and s.patches==0,"printer repairs turret")
	if "--save-test" in OS.get_cmdline_user_args():g.erase_save()
	print("TEST ERRORS ",errors)
	quit(errors)
