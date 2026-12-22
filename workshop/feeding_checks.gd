extends "res://workshop/furniture_checks.gd"
var rod
func prepare():
	shots="--screens" in OS.get_cmdline_user_args()
	g=load("res://demo/night_tide.tscn").instantiate()
	root.add_child(g)
	current_scene=g
	if not g.test_mode:
		quit(1)
		return
	await wait(5)
	g.issue_kit()
	g.receipts.pending.clear()
	g.close_panel()
	m=g.menu
	s=g.s
	h=g.home
	rod=g.school
	s.caught=14
	s.taught=true
	s.clock=3900.
	s.last_tide=2
	s.tracked=4
	s.supply[1]=30
	s.bait=1
	s.best=[31.,52.2,43.,33.]
	s.records=[{},{},{},{}]
	if "--save-test" in OS.get_cmdline_user_args():
		var legacy:Dictionary=s.duplicate(true)
		legacy.erase("gold_count")
		legacy.erase("gold_windows")
		legacy.tracked=2
		var file:=FileAccess.open(g.save_file,FileAccess.WRITE)
		file.store_var(legacy)
		file.close()
		check(g.restore() and s.tracked==2 and s.gold_count.is_empty() and s.gold_windows.is_empty(),"load v0.11 without gold metadata")
		s.tracked=4
	else:g.normalize_modules()
	add_unit(0,-6,0)
	add_unit(1,-7,0)
	add_unit(10,-4.78,-1.38)
	add_unit(5,-4.69,.34)
	h.render_all()
	g.life.sync()
	await stand(Vector2(-31,9),90.,-10.)
	tap(KEY_1)
	g.eyes.look_at(Vector3(-38,0.,10.))
	await wait(5)

func run():
	await prepare()
	g.set_process(false)
	var f=rod
	var patches=f.feeding.patches
	var w=patches[5]
	check(s.best.size()==g.school.FISH.size() and s.records.size()==g.school.FISH.size() and s.best[1]==52.2,"preserve original four records")
	for data in [[359,false],[360,true],[539,true],[540,false],[959,false],[960,true],[1079,true],[1080,false]]:
		s.clock=2880.+data[0]
		check(f.in_season(4)==data[1],"season "+str(data[0]))
	s.clock=3900.
	g.life.sync()
	f.swim(3.39)
	f.step(.02)
	g.update_ui()
	check(f.castable and w.active and w.gold and w.wake.visible,"gold window")
	check(w.fish[0].position.y>.24 and w.fish[1].position.y<-.18,"one jumper, neighbour stays submerged")
	check(f.aim_advice(4)=="钓点合适" and "鎏金" in f.feeding_tip(),"matching preview")
	check(f.feeding.spray.visible_instance_count>0,"takeoff spray")
	await picture("wing-jump")
	s.bait=0
	check(f.feeding_match(w.center,0)==null and f.aim_advice(4)=="换用基础饵","reject artificial lure")
	s.bait=1
	s.caught=1
	check(f.feeding_match(w.center,1)==null and f.species(w.center,1)==1,"preserve onboarding")
	s.caught=14
	check(f.feeding_match(w.center+Vector2(2.1,0),1)==null,"outside patch")
	f.press()
	f.release_cast()
	check(f.state==f.WAITING and f.chosen==4 and f.gilded and f.wait-f.flight>=5. and f.wait-f.flight<=11.01,"bonus cast and faster bite")
	check(s.supply[1]==29,"one bait used")
	f.reset()
	f.swim(3.39)
	check(w.gold and s.gold_count.is_empty(),"cancel leaves rare available")
	f.press()
	f.release_cast()
	for i in 940:
		f.step(.016)
		if f.state==f.BITE:break
	f.press()
	check(f.state==f.REEL,"wing hooked")
	for i in 720:
		f.fight(.016,f.tension<.48 or (not f.burst and f.tension<.8))
		if f.state==f.IDLE:break
	if not s.bag.size():
		print("FAIL lost wing")
		quit(1)
		return
	var fish=s.bag[0]
	check(fish.kind==4 and fish.locked and fish.gold and s.gold_count[4]==1,"auto lock and collection")
	check(s.tracked==-1 and s.records[4].gold and s.best[4]==fish.cm,"wing record")
	f.swim(4.)
	check(not w.gold and w.active,"gold claimed only once")
	f.tick_card(.32)
	g.update_ui()
	await picture("wing-card")
	tap(KEY_J)
	await settle()
	check(m.book.kind==4,"journal shortcut")
	g.update_ui()
	await picture("wing-notes")
	check(m.book.gilded,"show gold on direct jump")
	await press_button(m.top_actions.get_child(1))
	check(not m.book.gilded,"journal color toggle")
	g.close_panel()
	m.open("sell")
	m.picker.choose_group()
	check(m.picker.selected.is_empty(),"gold protected from bulk sale")
	g.close_panel()
	var tank=h.first(5)
	m.open("store",tank.id)
	m.act("put",0)
	check(s.bag.is_empty() and h.tank_fish[0][0].get_instance_shader_parameter("gilded"),"gold aquarium")
	m.act("take",0)
	g.close_panel()
	var rack=h.first(10)
	var stand_node=h.objects[rack.id].get_node("Trophies")
	check(stand_node.get_child_count()==12 and stand_node.get_child(9).get_instance_shader_parameter("gilded"),"fifth display")
	await stand(Vector2(-4.78,-.37),0.,-25.)
	g.eyes.look_at(h.objects[rack.id].to_global(Vector3(0.,.915,0.)))
	tap(KEY_E)
	check(m.mode=="journal" and m.visible and m.book.kind==4,"fifth rack interaction")
	g.close_panel()
	g.save_game()
	if "--save-test" in OS.get_cmdline_user_args():
		s.gold_count={}
		s.gold_windows={}
		check(g.restore() and s.gold_count[4]==1 and s.bag[0].gold,"persistence")
		f.swim(5.)
		check(not w.gold,"reload cannot farm rare")
	s.clock=3912.
	f.swim(4.)
	check(not w.active and not w.wake.visible and f.feeding_match(w.center,1)==null,"quiet interval")
	s.clock=3961.
	f.swim(4.)
	check(not w.fish[0].visible and patches[4].active and f.feeding_match(patches[4].center,3).kind==3,"night shift")
	s.clock=3900.
	f.swim(4.)
	m.open("bag")
	m.act("lock",0)
	g.close_panel()
	add_unit(6,3,1)
	m.open("store",h.first(6).id)
	m.act("pick")
	m.picker.choose_group()
	check(m.picker.yield_by_bait[4]==4,"new bait recipe")
	var plankton:int=s.supply[4]
	m.act("pick_confirm")
	check(s.supply[4]==plankton+4 and s.bag.is_empty() and s.gold_count[4]==1,"collection survives processing")
	if "--save-test" in OS.get_cmdline_user_args():g.erase_save()
	print("TEST ERRORS ",errors)
	quit(errors)
