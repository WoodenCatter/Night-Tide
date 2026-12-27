extends "res://workshop/rotation_checks.gd"

func aim_top(x:float):
	g.eyes.look_at(Vector3(-6+x,4.828,0),Vector3.UP)
	await frames(3)
	g.home.update_ghost()

func run():
	if not "--demo-test" in OS.get_cmdline_user_args():quit(1);return
	shots="--screens" in OS.get_cmdline_user_args()
	g=load("res://demo/night_tide.tscn").instantiate()
	root.add_child(g)
	current_scene=g
	await frames(8)
	g.issue_kit()
	g.receipts.clear()
	var h=g.home
	var s=g.s
	s.taught=true
	s.caught=4
	s.clock=2030.
	s.kit.fill(6)
	g.life.sync()
	key(KEY_3)
	add_part(0,Vector2(-6,0))
	var root_id=s.homes.back().id
	add_part(0,Vector2(-2,0))
	var wing_id=s.homes.back().id
	add_part(8,Vector2(-6,0))
	var table=s.homes.back().id
	h.render_all()
	await stand(Vector2(-6,1.35),0.,-30.)
	h.begin(3)
	await aim_top(-.21)
	check(h.support==table and h.why=="","table interception on lamp placement "+str(h.support)+" "+h.why)
	if h.support!=table:quit(1);return
	var lamp=s.next
	h.place()
	h.cancel()
	var base=h.objects[lamp]
	check(is_equal_approx(base.position.y,4.828) and is_equal_approx(base.scale.x,.38),"table lamp physical height and size")
	h.begin(9)
	await aim_top(-.21)
	check(h.support==table and h.why!="","same spot blocked")
	await aim_top(.21)
	check(h.why=="" and h.support==table,"second position fits")
	var plant=s.next
	h.place()
	h.cancel()
	await frames(4)
	check(h.pack_problem(h.find_id(table))!="","nonempty table cannot be packed")
	h.begin(8,table)
	wheel(true)
	await frames(3)
	check(h.cargo.size()==2 and h.why=="","loaded table can rotate "+h.why)
	await show("tabletop-preview")
	h.place()
	var baseline:Vector2=h.find_id(lamp).p
	check(h.Footprint.degrees(h.find_id(lamp))==5 and base.visible and h.find_id(plant).support==table,"both children follow rotating table")
	h.undo()
	check(h.find_id(lamp).r==0 and not h.find_id(lamp).has("fine") and h.find_id(lamp).p!=baseline,"one undo restores entire group")
	h.redo()
	check(h.find_id(lamp).p==baseline,"one redo restores entire group")
	h.begin(3,lamp)
	g.eyes.look_at(Vector3(-7.22,4.,.18),Vector3.UP)
	await frames(4)
	h.update_ghost()
	check(h.support==-1 and h.why=="","drag from surface to floor "+h.why)
	h.place()
	check(not h.find_id(lamp).has("support") and is_equal_approx(base.scale.x,1.),"full-size lamp on floor")
	h.undo()
	check(h.find_id(lamp).support==table and base==h.objects[lamp] and is_equal_approx(base.scale.x,.38),"undo restores surface and physics")
	h.begin(2)
	h.aim=Vector2(-6,-1.6)
	check(h.Placement.align(h)=="贴墙" and is_equal_approx(h.aim.y,-1.48),"wall alignment")
	h.cancel()
	h.begin(8,table)
	g.eyes.look_at(Vector3(-6.91,4.,-.57),Vector3.UP)
	await frames(3)
	h.update_ghost()
	var shift:Vector2=h.aim-h.find_id(table).p
	check(shift.length()>.5 and h.why=="","legal table translation "+h.why)
	h.place()
	check(h.find_id(lamp).p.is_equal_approx(baseline+shift) and h.objects[lamp].visible,"all table items translate together")
	h.undo()
	check(h.find_id(lamp).p==baseline,"undo table translation")
	await stand(Vector2(-6,8),0.,-10.)
	h.begin(0,root_id)
	wheel(false)
	check(h.anchored and h.turn==3 and h.why=="" and h.moving_rooms==2,"anchored reverse rotation "+h.why)
	await show("whole-turn")
	check(not h.objects[root_id].visible and not base.visible,"only candidate visible during whole turn")
	h.place()
	check(h.objects[root_id].visible and base.visible,"original bodies visible after commit")
	check(h.find_id(wing_id).p==Vector2(-6,4) and h.find_id(plant).support==table and h.Footprint.degrees(h.find_id(lamp))==275,"rooms and supported items turn as one")
	h.undo()
	check(h.find_id(wing_id).p==Vector2(-2,0) and h.find_id(lamp).p==baseline,"whole house undo")
	if "--save-test" in OS.get_cmdline_user_args():
		g.save_game()
		s.homes=[]
		check(g.restore() and h.find_id(lamp).support==table,"support survives save and reload")
		h.render_all()
	h.destroy_room(h.find_id(root_id))
	check(s.drops.size()==3 and not h.find_id(table) and not h.find_id(plant) and not h.find_id(lamp),"three independent drops, no floating children")
	add_part(2,Vector2(-12,0))
	h.render_all()
	h.begin(2)
	h.aim=Vector2(-10.8,.05)
	check(h.Placement.align(h)=="并排" and h.aim.is_equal_approx(Vector2(-10.825,0)),"edge and centerline snap to neighbor")
	h.cancel()
	if "--save-test" in OS.get_cmdline_user_args():g.erase_save()
	print("TEST ERRORS ",errors)
	quit(errors)
