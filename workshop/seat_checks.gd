extends "res://workshop/furniture_checks.gd"

func prepare():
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
	m=g.menu
	h=g.home
	s=g.s
	s.clock=2880.+968.
	s.taught=true
	s.last_tide=2
	s.calm=true
	s.food=94.
	s.caught=17
	s.kit[7]=1
	g.life.sync()
	add_unit(0,-18,0)
	add_unit(0,-14,0)
	for room in s.homes:
		for id in room.links:room.links[id]=3
	s.homes[0].walls=[2,2,2,2]
	add_unit(8,-18.95,0,0,1)
	add_unit(3,-19.62,1.51,0,1)
	add_unit(9,-19.35,-1.27)
	add_unit(1,-13,-.8)
	h.render_all()
	await stand(Vector2(-17.95,1.12),0.,-42.)
	check(h.validate(s.homes,-1,g.xy())=="","seating layout "+h.validate(s.homes,-1,g.xy()))
	g.hands.equip(3,false)
	g.eyes.look_at(Vector3(-17.95,4.,0.))
	h.begin(7)
	tap(KEY_X)
	check(h.table_id==h.first(8).id and h.turn==3 and h.why=="","align towards round table "+h.why)
	tap(KEY_R)
	check(h.why=="" and h.table_id>=0 and h.turn==2,"cycle skips blocked spots")
	tap(KEY_X)
	check(h.table_id<0,"release alignment")
	tap(KEY_X)
	await settle()
	await picture("chair-snap")
	mouse()
	await wait(5)
	if not h.first(7):
		print("FAIL could not place: ",h.why)
		quit(1)
		return
	check(h.first(7).r==3 and h.chosen<0 and h.table_id<0,"place oriented chair")
	g.eyes.look_at(Vector3(-17.95,4.43,0.))
	g.message_timer=0.
	await wait(6)

func run():
	await prepare()
	var pos:Vector3=g.body.position
	var fatigue:float=s.fatigue
	tap(KEY_E)
	await wait(43)
	var chair=h.first(7)
	var dest:Vector3=h.objects[chair.id].to_global(Vector3(0,1.22,.025))
	check(g.seat.active and g.hands.current==0 and g.eyes.global_position.distance_to(dest)<.01,"sit with tool put away")
	check(g.body.position.distance_to(pos)<.01 and absf(g.eyes.rotation.y-PI*.5)<.01,"reserved exit and correct facing")
	g.seat.look(Vector2(149.,-40.))
	s.clock=2880.+1052.
	g.life.sync()
	key(KEY_SPACE)
	await wait(10)
	check(g.seat.fast and s.clock>3934. and absf(s.fatigue-fatigue)<.01,"time passes without fatigue")
	await picture("seat-dusk")
	key(KEY_SPACE,false)
	tap(KEY_H)
	check(g.seat.quiet and not g.seat.fast,"hide HUD and release wait")
	s.clock=2880.+1067.
	g.life.sync()
	await picture("seat-window")
	key(KEY_SPACE)
	await wait(48)
	check(not g.seat.fast and s.last_tide==3 and g.seat.active and not g.seat.quiet,"calm sunset stops wait")
	key(KEY_SPACE,false)
	s.alarm=s.clock+2.
	key(KEY_SPACE)
	await wait(13)
	check(not g.seat.fast and s.alarm<0,"stop for alarm")
	key(KEY_SPACE,false)
	s.food=20.2
	key(KEY_SPACE)
	await wait(16)
	check(not g.seat.fast and absf(s.food-20.)<.04,"stop for hunger")
	key(KEY_SPACE,false)
	s.food=93.
	s.clock=4320.+388.
	key(KEY_SPACE)
	await wait(14)
	check(not g.seat.fast and g.docked(),"stop for morning delivery")
	key(KEY_SPACE,false)
	key(KEY_SPACE)
	check(g.seat.fast and g.seat.stop_at==4800.,"fresh press waits until departure")
	key(KEY_SPACE,false)
	s.clock=4320.+479.
	key(KEY_SPACE)
	await wait(8)
	check(not g.seat.fast and not g.docked(),"stop when delivery leaves")
	key(KEY_SPACE,false)
	s.clock=4320.+620.
	key(KEY_SPACE)
	tap(KEY_TAB)
	check(not g.seat.fast and m.visible and g.seat.active,"inventory cancels wait")
	key(KEY_SPACE,false)
	g.close_panel()
	key(KEY_SPACE)
	tap(KEY_M)
	check(g.in_map and not g.seat.fast,"map cancels waiting")
	key(KEY_SPACE,false)
	tap(KEY_M)
	tap(KEY_W)
	await wait(24)
	check(not g.seat.active and g.hands.current==3 and g.eyes.position==g.seat.standing,"restore standing view and tool")
	g.eyes.look_at(Vector3(-17.95,4.43,0.))
	tap(KEY_E)
	await wait(42)
	s.clock=4320.+1078.
	s.calm=false
	key(KEY_SPACE)
	await wait(12)
	check(not g.seat.active and not g.seat.fast and g.life.raid>=0.,"patrol starts at sunset")
	key(KEY_SPACE,false)
	g.life.finish(true)
	await stand(Vector2(-13.61,1.1),0.,-37.)
	var exact=h.focus()
	var near=h.focus(true)
	check((not exact or exact.k==0) and near and near.k==1,"only E assists at bed edge")
	tap(KEY_E)
	check(m.visible and m.mode=="sleep","sleep along bed edge")
	g.close_panel()
	await stand(Vector2(-14,.9),-29.,-38.)
	tap(KEY_E)
	check(m.visible and m.mode=="sleep","direct bed interaction")
	g.close_panel()
	await stand(Vector2(-13,-2.5),180.,-39.)
	var blocked=h.focus(true)
	check(not blocked or blocked.k==0,"wall blocks bed interaction")
	if "--save-test" in OS.get_cmdline_user_args():g.erase_save()
	print("TEST ERRORS ",errors)
	quit(errors)
