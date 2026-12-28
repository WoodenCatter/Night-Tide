extends "res://workshop/feeding_checks.gd"

const Gear=preload("res://demo/tackle.gd")

func reel_sample()->float:
	rod.reset()
	rod.state=rod.REEL
	rod.next_run=10.
	rod.cast_distance=7.
	rod.strength=.7
	rod.fight(.1,true)
	var result:float=rod.progress
	rod.reset()
	return result

func land_one():
	rod.press()
	rod.release_cast()
	check(rod.state==rod.WAITING,"tap launches with upgraded gear")
	advance_to_bite(rod)
	if rod.state!=rod.BITE:return
	check(is_equal_approx(rod.wait,2.1),"actual extended bite window")
	rod.step(1.76)
	check(rod.state==rod.BITE,"late strike still available")
	rod.press()
	var size_before:int=s.bag.size()
	var mass:float=rod.weight_kg
	check(rod.clutch_ready,"clutch armed")
	rod.tension=.9999
	rod.fight(.016,true)
	check(not rod.clutch_ready and rod.state==rod.REEL and rod.tension<.4 and "泄力" in rod.hint(),"clutch prevents one line break")
	g.update_ui()
	await wait(2)
	for i in 1000:
		rod.fight(.016,rod.tension<.55 or (not rod.burst and rod.tension<.72))
		if rod.state==rod.IDLE:break
	check(s.bag.size()==size_before+1 and s.bag.back().kg==mass,"fish landed with mass intact")
	rod.dismiss_card()
	rod.press()
	rod.release_cast()
	advance_to_bite(rod)
	if rod.state!=rod.BITE:return
	rod.press()
	check(rod.clutch_ready,"next fight rearms")
	rod.progress=.5
	rod.tension=.9999
	rod.fight(.016,true)
	var peak:float=rod.progress
	rod.fight(.05,true)
	check(is_equal_approx(peak-rod.progress,.008),"gradual payout instead of float teleport")
	for i in 4:rod.fight(.05,true)
	check(is_equal_approx(peak-rod.progress,.04),"payout limited to four percent")
	rod.tension=.9999
	rod.fight(.016,true)
	check(rod.state==rod.IDLE and s.bag.size()==size_before+1 and "断" in g.message,"second overload breaks line")

func run():
	if not "--demo-test" in OS.get_cmdline_user_args() or not "--save-test" in OS.get_cmdline_user_args():
		quit(1)
		return
	await prepare()
	g.set_process(false)
	s.clock=3290.
	g.life.sync()
	s.money=35+3750
	check(not s.rod and rod.rod_range()==12. and Gear.icon(s)=="rod","starter retained")
	m.open("trade")
	check(m.offers.has("buy5") and not m.offers.has("tackle1"),"no direct skip of 35 CR rod")
	m.act("buy",5)
	m.act("buy",5)
	check(s.money==3750 and s.rod and s.rod_tier==0 and rod.rod_range()==18.,"original price and casting range")
	var old_save:Dictionary=s.duplicate(true)
	old_save.erase("rod_tier")
	var file:=FileAccess.open(g.save_file,FileAccess.WRITE)
	file.store_var(old_save)
	file.close()
	s.rod_tier=3
	check(g.restore() and s.rod_tier==0 and s.rod and Gear.label(s)=="远岸竿","legacy rod restores at original level")
	for invalid in [-1,5,"4"]:
		old_save.rod_tier=invalid
		file=FileAccess.open(g.save_file+".tmp",FileAccess.WRITE)
		file.store_var(old_save)
		file.close()
		check(g.Slots.read_file(g.save_file+".tmp").is_empty(),"reject invalid tier "+str(invalid))
	var base:=reel_sample()
	check(not Gear.upgrade(s,3) and s.money==3750,"skip blocked even with funds")
	s.money=119
	m.act("tackle",1)
	m.act("tackle",1)
	check(s.money==119 and s.rod_tier==0,"insufficient credit")
	s.money=3750
	m.act("tackle",1)
	m.act("shop_tab",1)
	m.act("shop_tab",0)
	check(m.pending==null and s.rod_tier==0,"changing tabs clears pending purchase")
	for tier in range(1,5):
		var cash:int=s.money
		var price:int=Gear.PRICES[tier-1]
		var row:HBoxContainer=m.offers["tackle"+str(tier)].get_parent()
		check(row.get_child(-2).text=="%d CR"%price and Gear.NAMES[tier] in row.get_child(1).text,"quote "+str(tier))
		m.scroll.scroll_vertical=1000
		await wait(3)
		check(row.get_parent().get_combined_minimum_size().x<=m.WIDTH,"offer fits "+str(tier))
		m.act("tackle",tier)
		check(s.money==cash and m.pending.text=="确认购买","preview only "+str(tier))
		m.act("tackle",tier)
		m.act("tackle",tier)
		check(s.money==cash-price and s.rod_tier==tier and m.pending==null,"one charge and no stale purchase "+str(tier))
		check(rod.rod_range()==[18.,18.,21.,24.][tier-1] and is_equal_approx(rod.bite_window(),1.65 if tier<3 else 2.1),"range and timing "+str(tier))
		check(is_equal_approx(reel_sample()/base,1.12),"reel rate does not stack "+str(tier))
		check(rod.rod_segments[2].material_override.albedo_color.is_equal_approx(Color(Gear.TINT[tier])),"rod trim "+str(tier))
		s.rod_tier=0
		check(g.restore() and s.rod_tier==tier and s.money==cash-price,"load purchases "+str(tier))
	check(s.money==0 and not m.offers.has("tackle5") and not Gear.upgrade(s,5),"cap and total cost")
	m.open("bag")
	var inv=m.inventory
	inv.activate("tab3")
	check(inv.items[0].label=="逐浪竿" and inv.items[0].key=="rod4" and "24 m" in inv.items[0].desc,"inventory and equipment icon")
	await wait(2)
	g.close_panel()
	check(g.trial.start(g,3)=="","attack trial starts with upgraded gear")
	if g.trial.active:
		var snapshot:=FileAccess.get_file_as_bytes(g.save_file)
		g.s.rod_tier=0
		check(not g.save_game() and FileAccess.get_file_as_bytes(g.save_file)==snapshot,"trial writes blocked")
		g.trial.stop(g)
		check(g.s.rod_tier==4 and g.school.rod_range()==24.,"trial returns to purchased tier")
	g.hands.equip(1,false)
	s.clock=3449.5
	s.bait=1
	await stand(Vector2(-44,-12.8),0.,-15.)
	g.eyes.look_at(Vector3(-49.,0.,-8.))
	rod.swim(3.)
	rod.step(.016)
	rod.observing=true
	var seen=rod.observation()
	check(seen!=null and seen.kind==1,"lens sees a real resident")
	g.update_ui()
	await wait(3)
	rod.observing=false
	await stand(Vector2(-31,9),90.,-12.)
	rod.press()
	rod.step(rod.WINDUP_DELAY+rod.THROW_TIME)
	check(rod.castable and is_equal_approx(rod.cast_distance,24.),"full charge reaches open water")
	var preview:Vector3=rod.aim
	rod.release_cast()
	check(rod.state==rod.WAITING and rod.target.is_equal_approx(preview),"long cast lands on preview")
	s.best[rod.chosen]=0.
	advance_to_bite(rod)
	if rod.state!=rod.BITE:quit(1);return
	g.update_ui()
	await wait(2)
	rod.press()
	for i in 1000:
		if rod.state!=rod.REEL:break
		rod.fight(.016,rod.tension<.55 or (not rod.burst and rod.tension<.72))
	check(rod.state==rod.IDLE and s.bag.size()==1 and s.records[rod.chosen].get("distance",0.)>=23.99,"full range landing")
	rod.dismiss_card()
	await land_one()
	s.caught=1
	check(rod.bite_window()==2.8,"tutorial timing intact")
	g.erase_save()
	print("TEST ERRORS ",errors)
	quit(errors)
