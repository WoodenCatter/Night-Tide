extends "res://workshop/breach_checks.gd"

const Tuning=preload("res://demo/laser_tuning.gd")
var s
var a
var c

func stock_checks():
	var okay:=true
	var vendor=g.rover
	for world_seed in 1000:
		s.market_seed=world_seed
		s.mods=[false,false,false]
		s.erase("stock_date")
		var day:=2
		for visit in 3:
			vendor.restock(day)
			var offers:Array=vendor.stock.duplicate()
			if day==2 and 5 not in offers:okay=false
			if offers.size() not in [4,5]:okay=false
			for i in offers:
				if offers.count(i)!=1:okay=false
				if i<3:
					if s.mods[i]:okay=false
					s.mods[i]=true
			vendor.restock(day)
			if offers!=vendor.stock:okay=false
			day+=vendor.gap(day)
		if false in s.mods:okay=false
	check(okay,"1000 seeds: three funded visits cover all mods, no repeated or rerolled items")
	s.mods=[false,false,false]
	s.stock_date=2
	s.offers=[5,3,4,7]
	vendor.restock(2)
	check(vendor.stock==[5,3,4,7],"old visit without a part preserved")

func test_shop():
	var m=g.menu
	s.money=3335
	var legacy:Dictionary=s.duplicate(true)
	legacy.erase("laser_tier")
	var file:=FileAccess.open(g.save_file,FileAccess.WRITE)
	file.store_var(legacy)
	file.close()
	s.laser_tier=3
	check(g.restore() and s.laser_tier==0,"legacy laser restored")
	for invalid in [-1,5,"2"]:
		legacy.laser_tier=invalid
		file=FileAccess.open(g.save_file+".tmp",FileAccess.WRITE)
		file.store_var(legacy)
		file.close()
		check(g.Slots.read_file(g.save_file+".tmp").is_empty(),"invalid tier rejected "+str(invalid))
	s.clock=1981.
	a.sync()
	m.open("outfitter")
	check(m.offers.has("tune1") and not m.offers.has("tune2"),"only next stage offered")
	check(not Tuning.install(s,3) and s.money==3335,"no skipping")
	s.money=94
	m.act("tune",1)
	m.act("tune",1)
	check(s.laser_tier==0 and s.money==94,"insufficient funds")
	s.money=3335
	for tier in range(1,5):
		var price:int=Tuning.PRICES[tier-1]
		var cash:int=s.money
		var row=m.offers["tune"+str(tier)].get_parent()
		await frames(3)
		check(Tuning.PARTS[tier-1] in row.get_child(1).text and row.get_child(-2).text=="%d CR"%price,"quote "+str(tier))
		check(row.get_parent().get_combined_minimum_size().x<=m.WIDTH,"fits row "+str(tier))
		m.act("tune",tier)
		check(m.pending.text=="确认购买" and s.money==cash,"preview "+str(tier))
		m.act("tune",tier)
		m.act("tune",tier)
		check(s.money==cash-price and s.laser_tier==tier and not m.pending,"single charge "+str(tier))
		s.laser_tier=0
		check(g.restore() and s.laser_tier==tier and s.money==cash-price,"purchase saved "+str(tier))
		check(g.hands.models[2].has_node("Upgrade"),"mounted after restore "+str(tier))
	check(s.money==0 and not m.offers.has("tune5") and s.mods==[false,false,false],"independent of legacy components")
	m.open("bag")
	m.inventory.activate("tab3")
	m.inventory.activate("cell1")
	await frames(2)
	check(m.inventory.items[1].key=="laser4" and "折光" in m.inventory.items[1].label,"inventory reflects emitter")
	g.close_panel()

func test_trial():
	c.heat=.57
	check(g.trial.start(g,3)=="","upgraded emitter trial starts")
	if not g.trial.active:return
	var snapshot:=FileAccess.get_file_as_bytes(g.save_file)
	c.heat=.45
	c.hit(a.foes[0],10.,true)
	check(g.s.laser_tier==4 and is_equal_approx(c.heat,.37),"trial uses purchased vent")
	g.s.laser_tier=0
	check(not g.save_game() and FileAccess.get_file_as_bytes(g.save_file)==snapshot,"trial cannot save equipment")
	g.trial.stop(g)
	check(g.s.laser_tier==4 and is_equal_approx(c.heat,.57) and a.foes.is_empty(),"trial restores tier and heat")

func test_heat():
	g.hands.equip(2,false)
	g.body.velocity=Vector3.ZERO
	s.laser_tier=0
	c.heat=.8
	var baseline:float=c.spread()
	s.laser_tier=1
	check(is_equal_approx(c.spread()-.002,(baseline-.002)*.75),"stabilizer affects thermal spread")
	c.held=false
	c.step(.4)
	check(is_equal_approx(c.heat,.698),"base cooling unchanged")
	s.laser_tier=2
	c.heat=.8
	c.step(.4)
	check(is_equal_approx(c.heat,.647),"improved cooling on release")
	c.heat=1.
	c.locked=true
	c.step(1.6)
	check(c.locked,"lock enforced")
	c.step(.05)
	check(not c.locked,"heat lock ends after 1.64 seconds")
	s.mods=[true,true,true]
	s.laser_tier=4
	g.hands.mount_mods()
	check(c.reach()==14. and c.damage(6.)==2. and c.interval()==.104,"legacy mods stack without one-shot damage")

func test_targets():
	var p:=Vector2(-14.,1.)
	g.body.position=g.land.point(p+Vector2.DOWN*3.,.08)
	a.raid=22.
	var target=a.creature(p)
	var next=a.creature(p+Vector2.LEFT*1.6)
	var third=a.creature(p+Vector2.LEFT*2.8)
	var retreat=a.creature(p+Vector2.RIGHT*.95)
	a.Intent.disengage(retreat)
	c.heat=.8
	c.hit(target,2.,true)
	check(c.heat==.8 and next.strength==3.,"no proc on nonlethal hit")
	next.strength=1.
	c.hit(target,2.,true)
	check(is_equal_approx(c.heat,.72) and a.foes.size()==2,"one cooling event on reflected double kill")
	check(retreat.strength==3. and third.strength==3.,"no recursive bounce or retreat targeting")
	c.hit(retreat,4.,true)
	check(is_equal_approx(c.heat,.72) and third.strength==3.,"retreat kill grants no bonuses")
	var tower_target=a.creature(p)
	c.hit(tower_target,3.,false)
	check(is_equal_approx(c.heat,.72) and third.strength==3.,"turret cannot trigger personal effects")
	target=a.creature(p)
	target.strength=1.
	g.eyes.look_at(target.node.global_position+Vector3.UP*.61)
	c.heat=.96
	c.scatter.seed=3
	a.delay=0.
	c.fire()
	check(not c.locked and is_equal_approx(c.heat,.92) and third.strength==2.,"aimed finisher vents before heat lock and bounces once")
	a.delay=0.
	g.eyes.rotation=Vector3(.8,0.,0.)
	c.fire()
	check(not c.locked and is_equal_approx(c.heat,.991) and third.strength==2.,"a missed shot adds normal heat")
	a.delay=0.
	c.fire()
	check(c.locked and third.strength==2.,"continued misses still overheat")
	a.clear_shore()
	a.raid=22.
	target=a.creature(p)
	next=a.creature(p+Vector2.LEFT*4.6)
	c.hit(target,3.,true)
	check(next.strength==3.,"outside reflection radius")
	a.clear_shore()
	add_part(0,Vector2(-6.,0.))
	g.home.render_all()
	await frames(4)
	a.raid=22.
	target=a.creature(Vector2(-6.,-1.))
	next=a.creature(Vector2(-6.,-3.))
	check(not c.obstacle(target.node.global_position+Vector3.UP*.61,next.node.global_position+Vector3.UP*.61).is_empty(),"real wall separates targets")
	c.hit(target,3.,true)
	check(next.strength==3.,"no reflection through cabin wall")
	a.clear_shore()

func run():
	var flags:=OS.get_cmdline_user_args()
	if not "--demo-test" in flags or not "--save-test" in flags:quit(1);return
	g=load("res://demo/night_tide.tscn").instantiate()
	root.add_child(g)
	current_scene=g
	await frames(5)
	g.set_process(false)
	g.set_physics_process(false)
	g.issue_kit()
	g.close_panel()
	s=g.s
	s.caught=4
	s.taught=true
	s.salvaged=true
	a=g.life
	c=a.combat
	stock_checks()
	await test_shop()
	test_trial()
	test_heat()
	await test_targets()
	g.erase_save()
	print("TEST ERRORS ",errors)
	quit(errors)
