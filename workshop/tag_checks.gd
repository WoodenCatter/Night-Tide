extends "res://workshop/angling_checks.gd"

var rod
var tag
var s
const NIGHT:=2.*1440.+19.*60.

func sample(at:float)->bool:
	s.clock=at
	rod.swim(10.,.016)
	return tag.beacon.visible

func windows():
	s.market_seed=60
	s.last_tide=2
	check(not sample(NIGHT-1440.+8.) and not sample(NIGHT-660.+8.),"no case on second evening or early third day")
	check(not sample(NIGHT+8.),"wait for local tide")
	s.last_tide=3
	g.life.raid=2.
	check(not sample(NIGHT+8.),"silent during shore battle")
	g.life.raid=-1.
	check(sample(NIGHT+8.),"visitor after battle")
	s.calm=true
	check(sample(NIGHT+8.),"peaceful evening also works")
	check(sample(NIGHT+360.+8.),"same evening across midnight")
	check(not sample(NIGHT+660.+8.),"daylight closes encounter")
	check(not sample(NIGHT+38.),"submerged between visits")
	s.taught=false
	check(not sample(NIGHT+8.),"no invite during lessons")
	s.taught=true
	g.practice=true
	check(not sample(NIGHT+8.),"no practice signal")
	g.practice=false
	check(g.trial.start(g,3)=="","trial opens")
	if g.trial.active:
		check(not sample(NIGHT+8.),"no trial signal")
		g.trial.stop(g)
	g.hands.equip(1,false)
	var low:=0.
	var visible_ticks:=0
	var reachable:=0
	for i in 600:
		if not sample(NIGHT+i*.1):continue
		visible_ticks+=1
		var p:Vector3=tag.fish.mesh.position
		low=maxf(low,g.land.height(tag.fish.last_point)-p.y)
		g.eyes.look_at(Vector3(p.x,0.,p.z))
		rod.aim_water()
		if rod.castable and tag.nearby(Vector2(rod.aim.x,rod.aim.z)):reachable+=1
	print("SAMPLE visible ",visible_ticks," reachable ",reachable," of 600")
	check(visible_ticks>180 and visible_ticks<=250 and low==0.,"wet surfacing path with quiet gaps")
	check(reachable>=visible_ticks*.85,"basic rod reaches signal from Arc Bay")

func target()->Vector2:
	sample(NIGHT+8.)
	var q:Vector2=tag.fish.last_point
	g.eyes.look_at(Vector3(q.x,0.,q.y))
	rod.step(.016)
	rod.aim_water()
	return Vector2(rod.aim.x,rod.aim.z)

func fish_once():
	s.bait=0
	var q:=target()
	check(rod.castable and tag.nearby(q),"tap lands beside the fish")
	for bait in [0,1,4]:
		check(rod.feeding.select_fish(q,bait)==tag.fish,"close approach "+str(bait))
	check(rod.feeding.select_fish(q,3)!=tag.fish and rod.feeding.select_fish(q+Vector2(5.,0.),0)!=tag.fish,"no remote capture or wrong bait")
	rod.observing=true
	check(rod.observation()==tag.fish and "橙" in rod.feeding_tip(),"visible clue through C")
	g.update_ui()
	await wait(2)
	rod.observing=false
	var capacity:int=s.capacity
	s.capacity=0
	rod.press()
	check(rod.state==rod.IDLE and s.tag_day==0 and tag.beacon.visible,"full bag keeps opportunity")
	s.capacity=capacity
	rod.press()
	rod.release_cast()
	check(rod.resident==tag.fish and rod.chosen==1 and tag.hook_tag.visible,"same individual reserved by normal cast")
	advance_to_bite(rod)
	rod.step(rod.wait+.1)
	check(rod.state==rod.IDLE and s.tag_day==0 and s.bag.is_empty(),"missed bite copies nothing")
	rod.swim(10.,.016)
	check(not tag.beacon.visible and tag.fish.return_time>2. and not tag.nearby(q),"escaping fish cannot immediately rehook")
	var remaining:float=tag.fish.return_time
	rod.swim(11.,0.)
	check(tag.fish.return_time==remaining,"paused game freezes escape")
	for i in 145:rod.swim(11.+i/60.,1./60.)
	check(tag.beacon.visible and tag.fish.return_time==0.,"tag resurfaces for another attempt")
	q=target()
	rod.press()
	rod.release_cast()
	advance_to_bite(rod)
	rod.press()
	for i in 1200:
		if rod.state!=rod.REEL:break
		var pull:bool=rod.tension<.68 and (not rod.burst or rod.tension<.16)
		if pull!=Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):click(pull)
		rod.step(.016)
	click(false)
	check(rod.state==rod.IDLE and s.bag.size()==1 and s.tag_day==3,"real bite and retrieve copy tag without extra slot")
	check(s.echo_returns.is_empty() and s.wild_taken.is_empty() and not s.echo_stock.is_empty(),"coastal pressure with no reef vacancy")
	check(not g.menu.visible and not g.in_map and not g.dialogue.visible,"no modal or forced map")
	g.update_ui()
	await wait(3)

func archive():
	var saved:Dictionary=g.Slots.read(g.save_file)
	check(saved.tag_day==3 and saved.bag[0].recovery_tag==tag.CODE,"tag in autosave")
	var it:Dictionary=s.bag[0]
	check(not it.locked and it.cm==tag.fish.cm and it.recovery_tag==tag.CODE,"standard catch with orange clip")
	rod.start_release()
	rod.tick_card(.9)
	check(s.bag.is_empty() and s.tag_day==3 and s.echo_stock.is_empty(),"release leaves copy and refunds fishing pressure")
	s.tag_day=0
	check(g.restore() and s.tag_day==3 and s.bag.is_empty(),"restore after release")
	check(not sample(NIGHT+68.) and not tag.fish.mesh.visible,"no duplicate after release and reload")
	var dest:int=g.sea.state.waypoint
	tap(KEY_M)
	check(g.in_map and g.atlas.records.visible and not g.atlas.records.opened,"optional records on chart")
	tap(KEY_R)
	await wait(2)
	check(g.atlas.records.opened and g.atlas.island==1 and "GR-017" in g.pins[1].text,"record points at Gull lighthouse")
	var event:=InputEventMouseButton.new()
	event.pressed=true
	event.button_index=MOUSE_BUTTON_LEFT
	event.position=g.atlas.records.position+Vector2(26,10)
	g.atlas.handle(event,0)
	check(not g.atlas.records.opened and g.atlas.island==0 and g.sea.state.waypoint==dest,"click returns to chart without replacing route")
	tap(KEY_M)
	check(not g.in_map,"close chart")
	# Replay the alternative sale from the same landing snapshot.
	g.Slots.write(g.save_file,saved)
	check(g.restore() and s.bag.size()==1,"restore before sale")
	s.clock=3.*1440.+395.
	var cash:int=s.money
	var price:int=rod.price(s.bag[0])
	g.menu.open("sell")
	g.menu.picker.choose_group()
	g.menu.picker.commit()
	check(s.bag.is_empty() and s.money==cash+price and price>=15,"ordinary sale price")
	g.close_panel()
	check(g.restore() and s.tag_day==3 and s.bag.is_empty(),"sale cannot erase evidence")
	s.last_tide=4
	check(not sample(NIGHT+1448.),"later evenings cannot farm tag")

func run():
	var flags:=OS.get_cmdline_user_args()
	if not "--demo-test" in flags or not "--save-test" in flags:quit(1);return
	g=load("res://demo/night_tide.tscn").instantiate()
	root.add_child(g)
	current_scene=g
	await wait(4)
	g.issue_kit()
	g.close_panel()
	s=g.s
	rod=g.school
	tag=rod.feeding.tag
	s.caught=4
	s.salvaged=true
	s.taught=true
	s.clock=3450.
	await stand(Vector2(-31,9),90.,-12.)
	g.set_process(false)
	g.set_physics_process(false)
	g.hands.equip(1,false)
	var legacy:Dictionary=s.duplicate(true)
	legacy.erase("tag_day")
	legacy.erase("gull_optics")
	var file:=FileAccess.open(g.save_file,FileAccess.WRITE)
	file.store_var(legacy)
	file.close()
	s.tag_day=3
	s.gull_optics=true
	check(g.restore() and s.tag_day==0 and not s.gull_optics,"old save has no tag or tower")
	for bad in [{"tag_day":-3},{"tag_day":2},{"tag_day":true},{"gull_optics":"yes"}]:
		file=FileAccess.open(g.save_file+".tmp",FileAccess.WRITE)
		file.store_var(legacy.merged(bad,true))
		file.close()
		check(g.Slots.read_file(g.save_file+".tmp").is_empty(),"reject invalid evidence "+str(bad))
	g.show_map(true)
	tap(KEY_R)
	check(not g.atlas.records.visible and not g.atlas.records.opened,"no placeholder before discovery")
	g.show_map(false)
	windows()
	await fish_once()
	if s.tag_day==3:await archive()
	g.erase_save()
	print("TEST ERRORS ",errors)
	quit(errors)
