extends "res://workshop/cabin_checks.gd"

func run():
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
	var m=g.menu
	var s=g.s
	var a=g.life
	var r=g.rover
	var c=a.combat
	s.caught=4
	s.taught=true
	s.clock=1970.
	a.sync()
	check(not r.visible,"before 09:00")
	s.clock=1981.
	a.sync()
	g.message_timer=0.
	await stand(Vector2(14,9.1),0.,-11.)
	check(r.visible and g.nearby_speaker()==r.actor,"second day vendor in reach")
	var day:int=r.next_day
	check(day in [7,8,9,10],"next gap")
	await picture("rover")
	tap(KEY_E)
	check(g.dialogue.visible,"vendor speaks")
	await wait(19)
	await picture("rover-talk")
	tap(KEY_1)
	await wait(16)
	check(m.mode=="outfitter" and not g.dialogue.visible,"shop via chat")
	s.money=0
	m.act("outfit",5)
	m.act("outfit",5)
	check(s.money==0 and not s.mods[0],"no credit")
	tap(KEY_ESCAPE)
	tap(KEY_ESCAPE)
	check(m.mode=="pause","settings")
	m.act("test_credit")
	m.act("test_credit")
	check(s.money==2000,"repeat credit")
	await picture("test-credit")
	tap(KEY_ESCAPE)
	tap(KEY_E)
	tap(KEY_1)
	await picture("outfitter")
	check(c.reach()==8. and c.interval()==.145,"base weapon")
	check(5 in r.stock and r.stock.size() in [4,5],"first visit carries a turret")
	m.act("outfit",5)
	check(m.pending.text=="确认购买" and s.money==2000 and s.kit[11]==0,"merchant asks for confirmation")
	await picture("confirm-outfitter")
	m.act("outfit",5)
	check(s.money==1982 and s.kit[11]==1,"module purchased")
	var offers:Array=r.stock.duplicate()
	r.restock(2)
	check(r.stock==offers,"consistent selection")
	# Test all upgrade effects independently of the day's random selection.
	r.stock.assign([0,1,2,3,4])
	m.fill()
	m.act("outfit",0)
	m.act("outfit",0)
	check(s.money==1954 and c.reach()==14.,"range once")
	for i in range(1,5):
		m.act("outfit",i)
		m.act("outfit",i)
	check(s.supply[3]==6 and s.supply[4]==6 and s.money==1844,"two bait bundles")
	check(c.interval()==.104 and s.mods[2],"upgrades")
	r.stock.assign(offers)
	m.fill()
	g.close_panel()
	s.mods=[false,false,false]
	s.money=0
	check(g.restore() and s.mods==[true,true,true] and s.money==1844,"purchase persistence")
	a.sync()
	check(r.next_day==day,"dates stable")
	s.clock=2490.
	a.sync()
	check(not r.visible and r.buy(3)=="","closed after 17:30")
	await stand(Vector2(-28,9),90.,-13.)
	s.fatigue=18.
	var initial:Transform3D=g.eyes.transform
	a.begin_sleep(2680.)
	check(a.scene_mode and g.rest.finish==2520.,"tide takes priority")
	g.rest.animate(.93)
	check(g.eyes.position.y<initial.origin.y and a.raid<0.,"camera settles")
	await picture("rest-transition")
	tap(KEY_SPACE)
	check(not a.scene_mode and g.eyes.transform.is_equal_approx(initial) and a.raid==0. and s.alarm==2680.,"skip restores camera with future alarm")
	tap(KEY_2)
	a.raid=9.99
	await wait(53)
	if a.foes.is_empty():
		check(false,"foe spawned")
		quit(1)
		return
	var f=a.foes[0]
	g.eyes.look_at(f.node.position+Vector3.UP*.6)
	g.message_timer=0.
	await wait(4)
	check(c.target()==f,"reticle acquires")
	await picture("pulse-aim")
	g.eyes.rotation.y+=1.4
	a.pulse()
	check(f.strength==3 and a.delay>0.,"miss respects aim")
	g.eyes.look_at(f.node.position+Vector3.UP*.6)
	a.pulse()
	check(f.strength==3,"cooldown")
	a.delay=0.
	a.pulse()
	check(f.strength==1 and f.stun>0.,"double core")
	await picture("pulse-shot")
	a.delay=0.
	a.pulse()
	check(a.raid>0. and a.foes.size()==2,"second pulse clears one enemy")
	a.finish(false)
	await wait(26)
	a.raid=12.
	a.next_wave=99.
	a.tide_end=24.
	a.creature(g.xy()+Vector2(-1.35,0))
	f=a.foes[0]
	var hp:float=s.hp
	a.patrol(.02)
	check(f.windup>0. and s.hp==hp,"telegraph before damage")
	g.body.position.x+=2.
	a.patrol(.8)
	check(s.hp==hp,"dodge")
	g.body.position.x-=2.
	f.hit=0.
	a.patrol(.02)
	g.eyes.look_at(f.node.position+Vector3.UP*.6)
	a.delay=0.
	a.pulse()
	check(f.windup==0. and f.stun>0.,"cancel attack")
	a.finish(false)
	await stand(Vector2(-6,5),0,-18.)
	g.home.begin(0)
	g.home.place()
	await wait(5)
	a.raid=12.
	a.creature(Vector2(-6,-4.))
	g.eyes.look_at(a.foes[0].node.global_position+Vector3.UP*.6)
	check(g.home.first(0)!=null and c.target()==null,"no targeting through room")
	a.finish(false)
	if "--save-test" in OS.get_cmdline_user_args():g.erase_save()
	print("TEST ERRORS ",errors)
	quit(errors)
