extends "res://workshop/cabin_checks.gd"

func mouse(button:=MOUSE_BUTTON_LEFT,p:=Vector2.ZERO):
	for down in [true,false]:
		var e:=InputEventMouseButton.new()
		e.position=p
		e.global_position=p
		e.pressed=down
		e.button_index=button
		root.push_input(e,true)

func click_ui(p:Vector2):
	var ui=g.menu.inventory
	await process_frame
	await process_frame
	mouse(MOUSE_BUTTON_LEFT,ui.position+p*ui.scale)

func has_edit_buttons(n:Node)->bool:
	if n is Button and ("回收" in n.text or "旋转" in n.text or "移动" in n.text):return true
	for child in n.get_children():
		if has_edit_buttons(child):return true
	return false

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
	var h=g.home
	var m=g.menu
	var ui=m.inventory
	s.caught=3
	s.clock=3450.
	s.taught=true
	s.last_tide=2
	s.kit=[4,1,2,2,1,1,1,1,1]
	s.supply=[1,8,5,10]
	g.life.sync()
	await stand(Vector2(-6,5),0.,-18.)
	tap(KEY_3)
	mouse()
	check(not m.visible and h.chosen<0,"empty click stays in world")
	tap(KEY_Z)
	check(m.visible and m.mode=="print","Z catalogue")
	await picture("kit")
	await click_ui(Vector2(350,280))
	check(h.chosen==0 and not m.visible,"click module")
	if h.chosen!=0:
		quit(1)
		return
	mouse()
	check(h.first(0)!=null and g.hands.current==3,"place and keep tool")
	await stand(Vector2(-1.5,5),0.,-18.)
	tap(KEY_Z)
	m.act("place",0)
	mouse()
	await stand(Vector2(-1.6,9),0.,-18.)
	tap(KEY_Z)
	m.act("place",0)
	check(h.snapped_room and h.aim==Vector2(-2,4) and h.why=="","L snap "+str(h.aim)+" "+h.why)
	mouse()
	check(s.homes.size()==3 and h.neighbor(s.homes[1],0,s.homes)!=null,"L corner")
	var skew=h.pieces(0,Vector2(-10.5,4),0,-1)
	check(h.validate(skew,s.next,g.xy())!="","offset corners blocked")
	if s.homes.size()!=3:
		quit(1)
		return
	await stand(Vector2(-12,12),-36.,-15.)
	g.body.position.y=12.
	g.message_timer=0.
	g.eyes.rotation_degrees.x=-31.
	g.set_physics_process(false)
	await picture("l-shape")
	g.set_physics_process(true)
	await stand(Vector2(-6,9),0.,-18.)
	tap(KEY_Z)
	m.act("place",0)
	tap(KEY_X)
	check(s.homes.size()==4 and h.wall_at(s.homes[3],1,s.homes)==3 and h.wall_at(s.homes[3],2,s.homes)==3,"square two adjoining walls")
	await stand(Vector2(-7.3,9),0.,-6.)
	tap(KEY_E)
	tap(KEY_X)
	check(not m.visible and h.chosen<0 and not h.aim_door(),"E and X ignore plain walls with printer")
	mouse()
	check(not m.visible and h.held==4 and h.moving_rooms==4,"click wall selects square")
	tap(KEY_ESCAPE)
	await stand(Vector2(-7,4.9),0.,-45.)
	h.begin(1)
	mouse()
	await wait(4)
	await stand(Vector2(-7,5.25),0.,-32.)
	var bed=h.first(1)
	if bed==null:
		print("FAIL missing bed ",h.why)
		quit(1)
		return
	tap(KEY_E)
	check(m.visible and m.mode=="sleep" and not has_edit_buttons(m.list),"E on bed only opens sleep")
	tap(KEY_ESCAPE)
	var bed_pos:Vector2=bed.p
	mouse()
	check(h.held==bed.id and not m.visible and h.aim==bed_pos,"bed selected in place")
	tap(KEY_R)
	check(h.turn==1,"rotate")
	mouse(MOUSE_BUTTON_RIGHT)
	check(h.chosen<0 and h.first(1).r==0 and h.objects[bed.id].visible,"cancel restores bed")
	mouse()
	tap(KEY_T)
	check(h.first(1)==null and s.kit[1]==1 and h.chosen<0,"T returns bed")
	await stand(Vector2(3,6),0.,-31.)
	h.begin(2)
	mouse()
	await wait(4)
	check(h.chosen==2 and s.kit[2]==1,"continue printing spare chest")
	mouse(MOUSE_BUTTON_RIGHT)
	var chest=h.first(2)
	if not chest:
		print("FAIL chest missing")
		quit(1)
		return
	chest.stored.append({"kind":2,"locked":false,"cm":32.,"kg":.56})
	g.eyes.rotation_degrees.x=-25.
	mouse()
	check(h.held==chest.id and not m.visible,"chest selected")
	tap(KEY_T)
	check(h.held==chest.id and s.kit[2]==1 and h.first(2).stored.size()==1,"occupied chest protected")
	tap(KEY_R)
	g.eyes.rotation_degrees=Vector3(-28.,-32.,0)
	await wait(5)
	g.message_timer=0.
	await picture("move")
	mouse()
	check(h.first(2).r==1 and h.first(2).stored.size()==1 and h.first(2).p!=chest.p,"move keeps contents")
	h.undo()
	check(h.first(2).p==chest.p and h.first(2).stored.size()==1,"undo with contents")
	await stand(Vector2(6,6),0.,-32.)
	h.begin(3)
	mouse()
	check(h.chosen==3,"continue printing spare lamp")
	mouse(MOUSE_BUTTON_RIGHT)
	await wait(4)
	g.eyes.rotation_degrees.x=-12.
	tap(KEY_E)
	check(not m.visible and not h.first(3).lit,"lamp turns off with E")
	await wait(3)
	tap(KEY_E)
	check(not m.visible and h.first(3).lit,"lamp turns on with E")
	await wait(3)
	mouse()
	check(h.chosen==3 and not m.visible,"lamp selected")
	tap(KEY_T)
	check(h.first(3)==null and s.kit[3]==2,"lamp packed")
	s.bag=[{"kind":0,"locked":false,"cm":32.,"kg":.56},{"kind":2,"locked":false,"cm":36.,"kg":.63}]
	for k in [4,6,5]:
		await stand(Vector2(6,6),0.,-31.)
		h.begin(k)
		mouse()
		g.eyes.rotation_degrees.x=-25.
		await wait(5)
		tap(KEY_E)
		check(m.visible and m.mode=="store" and not has_edit_buttons(m.list),"E opens only regular actions for "+str(k))
		if k==4:
			await picture("cook")
			m.act("cook",0)
			check(s.bag.size()==2 and g.hands.consuming==7,"food reserved before eating")
			g.hands.use_step(1.6)
			check(s.bag.size()==1 and s.food==100.,"grill")
		if k==6:
			m.act("bait",0)
			check(s.bag.is_empty() and s.supply[2]==10,"bait maker")
		if m.visible:tap(KEY_ESCAPE)
		h.pack(h.first(k).id)
		await wait(3)
	g.hands.equip(0)
	await stand(Vector2(-31,9),95.,-10.)
	g.message_timer=0.
	await picture("hud")
	for i in 7:
		s.bag.append({"kind":i%4,"cm":43.6+i-1,"kg":1.82+(i-1)*.02,"locked":i==0,"day":2,"bait":1})
	s.best=[46.,47.,48.,49.]
	tap(KEY_TAB)
	await click_ui(Vector2(425,192))
	check(ui.pick==1 and ui.items.size()>20,"click fish in grid")
	await picture("inventory")
	await click_ui(Vector2(915,530))
	check(s.bag[1].locked,"lock")
	await click_ui(Vector2(915,530))
	await click_ui(Vector2(1080,530))
	check(s.bag.size()==7,"release confirmation")
	await click_ui(Vector2(1080,530))
	check(s.bag.size()==6,"release")
	for i in 24:s.bag.append(s.bag[0].duplicate())
	s.capacity=32
	m.fill()
	await click_ui(Vector2(433,119))
	await click_ui(Vector2(797,530))
	check(ui.page==1 and ui.items.size()==30,"fish page 2")
	tap(KEY_TAB)
	tap(KEY_6)
	check(m.visible and ui.category==2 and ui.items.size()==4,"6 bait list")
	await click_ui(Vector2(510,190))
	await click_ui(Vector2(900,521))
	check(s.bait==2 and g.hands.current==1 and not m.visible,"choose bait")
	tap(KEY_5)
	s.hp=40.
	mouse()
	check(g.hands.consuming==5 and s.hp==40. and s.med==1,"medkit deferred")
	await wait(47)
	await picture("treat")
	mouse(MOUSE_BUTTON_RIGHT)
	check(s.hp==40. and s.med==1 and g.hands.consuming==0,"cancel without charge")
	mouse()
	mouse()
	await wait(128)
	check(s.hp==90. and s.med==0,"5 med")
	g.erase_save()
	print("TEST ERRORS ",errors)
	quit(errors)
