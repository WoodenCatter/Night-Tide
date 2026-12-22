extends "res://workshop/ui_checks.gd"

func add_unit(k:int,x:float,z:float,r:=0,finish:=0):
	s.homes=h.pieces(k,Vector2(x,z),r,-1)
	s.homes.back().finish=finish
	s.next+=1

func photograph(pos:Vector3,target:Vector3,shot:String):
	if not shots:return
	g.set_physics_process(false)
	g.set_process(false)
	g.overlay.hide()
	g.body.position=pos-g.eyes.position
	g.eyes.look_at(target)
	g.message_timer=0.
	await settle()
	await picture(shot)
	g.set_process(true)
	g.set_physics_process(true)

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
	m=g.menu
	h=g.home
	s=g.s
	s.clock=3450.
	s.taught=true
	s.last_tide=2
	s.caught=17
	s.money=120
	g.life.sync()
	await stand(Vector2(-5,7),0.,-15.)
	s.best=[27.5,62.8,41.1,37.3,43.]
	s.kit=[2,2,2,2,2,2,2,2,2]
	g.normalize_modules()
	check(s.kit.size()==12 and s.kit[11]==0 and s.kit[8]==2 and s.kit[9]==0 and s.kit[10]==0,"old module counts")
	m.open("trade")
	m.act("shop_tab",1)
	m.act("module",9)
	m.act("module",10)
	check(s.money==120 and m.pending.text=="确认购买","change pending item without spending")
	m.act("module",10)
	m.act("module",9)
	m.act("module",9)
	check(s.money==107 and s.kit[9]==1 and s.kit[10]==1,"purchase decor")
	g.close_panel()
	m.open("print")
	await settle()
	await picture("decor-kit")
	g.close_panel()
	for p in [Vector2(-6,0),Vector2(-2,0),Vector2(-6,4),Vector2(-2,4)]:
		add_unit(0,p.x,p.y)
	for room in s.homes:
		for key in room.links:room.links[key]=3
		room.walls=[2,2,0,2]
	s.homes[2].walls[0]=1
	add_unit(10,-4.5,-1.55)
	add_unit(3,-5.58,-1.48,0,1)
	add_unit(1,-6.61,-.78)
	add_unit(9,-3.2,-1.33,0,1)
	add_unit(8,-4.02,.27,0,1)
	add_unit(7,-4.,1.29,2)
	add_unit(4,-1.15,-1.36,0,1)
	add_unit(6,-2.17,-1.36)
	add_unit(2,-.64,-.17,3,2)
	add_unit(5,-.57,1.45,3)
	h.first(5).stored=[sample(1),sample(0),sample(2)]
	h.first(2).stored=[sample(3,true)]
	var bad:String=h.validate(s.homes,-1,g.xy())
	check(bad=="","interior fits "+bad)
	h.render_all()
	await settle()
	await photograph(Vector3(-5.68,5.54,3.35),Vector3(-4.82,4.87,-.94),"decor-home")
	await photograph(Vector3(-4.9,5.32,.81),Vector3(-4.51,5.15,-1.55),"decor-trophy")
	await photograph(Vector3(-2.92,5.63,.097),Vector3(-1.41,4.61,-1.04),"decor-kitchen")
	await photograph(Vector3(-3.15,5.38,3.82),Vector3(-1.52,4.75,.215),"decor-dining")
	s.clock=4180.
	s.last_tide=3
	g.life.sync()
	await photograph(Vector3(-4.98,5.33,2.86),Vector3(-5.6,4.82,-.83),"decor-dusk")
	# Confirm recolouring works through the same input path as moving an object.
	s.clock=3450.
	s.last_tide=2
	g.life.sync()
	await stand(Vector2(-5.17,-.16),0.,-12.)
	var rack=h.first(h.RACK)
	for slot in 4:
		var x:=(-.338 if slot%2==0 else .338)
		var y:=1.479 if slot<2 else .915
		g.eyes.look_at(h.objects[rack.id].to_global(Vector3(x,y,0)))
		tap(KEY_E)
		await settle()
		check(m.visible and m.mode=="journal" and m.book.kind==slot,"E opens species "+str(slot))
		g.close_panel()
	s.best[2]=0.
	h.refresh_racks()
	var support=h.objects[rack.id]
	check(support.get_node("Trophies").get_child_count()==11,"undiscovered fish missing")
	var f=g.school
	f.chosen=2
	f.length_cm=45.6
	f.weight_kg=1.1
	f.current=2
	f.landed()
	s.bag.clear()
	await settle()
	var plates=support.get_node("Trophies")
	check(plates.get_child_count()==12 and plates.get_child(4).text=="45.6 cm","new record and empty bag")
	tap(KEY_3)
	g.eyes.look_at(Vector3(-4.5,5.1,-1.55))
	mouse()
	check(h.chosen==10 and h.anchored,"select placed display")
	tap(KEY_C)
	check(h.finish==1 and h.anchored and h.first(10).finish==0,"preview does not write state")
	mouse(MOUSE_BUTTON_RIGHT)
	check(h.first(10).finish==0 and support.visible,"cancel restores original")
	mouse()
	tap(KEY_C)
	mouse()
	check(h.first(10).finish==1 and h.first(10).p==Vector2(-4.5,-1.55),"recolor in place")
	h.undo()
	check(h.first(10).finish==0,"undo color")
	for k in [2,5,3,7,8,6,1,4,9,10]:
		var unit=h.first(k)
		var old:int=unit.finish
		var stored:Array=unit.stored.duplicate(true)
		h.begin(k,unit.id)
		tap(KEY_C)
		check(h.why=="" and h.finish==(old+1)%3,"valid color preview "+str(k)+" "+h.why)
		mouse()
		check(h.first(k).finish==(old+1)%3 and stored==h.first(k).stored,"commit kept contents "+str(k))
		if h.chosen>=0:h.cancel()
	if "--save-test" in OS.get_cmdline_user_args():
		g.save_game()
		h.first(10).finish=2
		check(g.restore() and s.homes.size()==14 and h.first(10).finish==1 and h.first(5).stored.size()==3,"colors and tank survive reload")
		h.render_all()
	await stand(Vector2(-6.58,2.),0.,-29.)
	h.begin(9)
	tap(KEY_C)
	check(h.why=="与床重叠","conflict names obstacle "+h.why+" "+str(h.aim))
	h.cancel()
	g.eyes.look_at(Vector3(-6.48,4.52,-.47))
	mouse()
	tap(KEY_C)
	check(h.chosen==1 and h.confirming_finish(),"bed recolor by click")
	g.message_timer=0.
	await settle()
	await picture("decor-paint")
	h.cancel()
	await stand(Vector2(4,8),0.,-24.)
	h.begin(9)
	tap(KEY_C)
	tap(KEY_R)
	mouse()
	var plant=h.first(9)
	var extra=h.find_id(s.next-1)
	check(extra.k==9 and extra.r==1 and extra.finish==1 and s.kit[9]==0,"new plant rotated and printed")
	if extra.id!=plant.id:h.pack(extra.id)
	check(s.kit[9]==1,"decor module recovered")
	if "--save-test" in OS.get_cmdline_user_args():g.erase_save()
	print("TEST ERRORS ",errors)
	quit(errors)
