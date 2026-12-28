extends "res://workshop/ecology_checks.gd"

const Stock=preload("res://demo/echo_stock.gd")
const WEST:=Vector2(-49,-8)
const EAST:=Vector2(45,17)

func sample_echo():
	var shallow:=Vector2(-36,6.3)
	check(not rod.habitat(shallow,1) and rod.habitat(WEST,1),"sample depths")
	var hits:=[0,0,0,0]
	var ordinary:=true
	for i in 10000:
		s.market_seed=i
		var k:int=rod.species(shallow,1)
		var deep:int=rod.species(WEST,1)
		if k not in [0,1] or deep not in [0,1]:ordinary=false
		if k==1:hits[0]+=1
		if deep==1:hits[1]+=1
		if rod.species(WEST,4)==1:hits[2]+=1
		if rod.species(WEST,0)==1:hits[3]+=1
	print("SAMPLE 10000 basic shallow, basic deep, plankton, permanent deep ",hits)
	check(ordinary and abs(hits[0]-300)<80 and abs(hits[1]-1200)<140 and abs(hits[2]-4500)<200 and abs(hits[3]-672)<110,"blind cast distribution and ordinary fallback")

func run():
	await prepare()
	g.set_process(false)
	if "--save-test" in OS.get_cmdline_user_args():
		var legacy:Dictionary=s.duplicate(true)
		legacy.erase("echo_stock")
		legacy.erase("echo_returns")
		var file:=FileAccess.open(g.save_file,FileAccess.WRITE)
		file.store_var(legacy)
		file.close()
		check(g.restore() and s.echo_stock.is_empty(),"legacy save starts without pressure")
	s.clock=3449.5
	s.caught=0
	check(rod.species(WEST,1)==0,"first catch")
	s.caught=1
	check(rod.species(WEST,1)==1,"teaching echo")
	s.caught=14
	s.supply[4]=9
	s.bait=4
	s.tracked=1
	s.bag=[]
	sample_echo()
	var pod=rod.feeding.patches[1]
	await aim(Vector2(-44,-12.8),WEST)
	rod.press()
	rod.release_cast()
	check(rod.state==rod.WAITING and rod.resident!=null,"visible echo takes plankton")
	rod.reset()
	check(s.echo_stock.is_empty() and s.wild_taken.is_empty(),"cancel keeps resident and pressure")
	rod.press()
	rod.release_cast()
	var fish=rod.resident
	if fish==null:
		quit(1)
		return
	rod.landed()
	check(Stock.pressure(s,WEST)==1. and Stock.pressure(s,EAST)==0.,"landing affects only the original coast")
	rod.start_release()
	rod.tick_card(2.)
	check(s.bag.is_empty() and Stock.pressure(s,WEST)==0.,"quick release reverses pressure")
	rod.swim(6.)
	check(not fish.mesh.visible,"released fish takes time to return")
	for i in 120:
		rod.swim(6.+i*.1)
		if rod.feeding.select_fish(WEST,4):break
	rod.press()
	rod.release_cast()
	check(rod.state==rod.WAITING and rod.resident!=null,"other residents remain")
	if rod.resident==null:
		quit(1)
		return
	rod.landed()
	rod.dismiss_card()
	var supply:Array=s.supply.duplicate()
	m.open("bag")
	m.act("release",0)
	check(s.bag.is_empty() and s.supply==supply and Stock.pressure(s,WEST)==0.,"bag release returns stock without crafting bait")
	s.bag.append({"kind":0,"locked":false})
	m.act("release",0)
	check(s.bag.is_empty() and s.supply==supply,"ordinary release never crafts bait")
	g.close_panel()
	for f in pod.residents:
		if f.mesh.visible:rod.feeding.landed(f)
	rod.swim(7.)
	check(not pod.active and not pod.food_visible and not pod.surface,"empty pod has no feeding signal")
	for i in 100:
		s.market_seed=i
		if rod.species(WEST,4)==-1:break
	rod.press()
	rod.release_cast()
	check(rod.state==rod.IDLE and s.supply==supply and "已收回" in g.message,"blind miss refunds plankton")
	check(rod.species(WEST,4)==-1 and rod.species(WEST+Vector2.ONE,4)==-1,"no instant reroll in the same window")
	for i in 4:Stock.take(s,WEST,{})
	check(Stock.pressure(s,WEST)==4. and Stock.pressure(s,EAST)==0.,"separate coast pressure")
	var seed_before:int=s.market_seed
	var depleted:=0
	for i in 10000:
		s.market_seed=i
		if rod.species(WEST,1)==1:depleted+=1
	print("SAMPLE 10000 basic deep, pressure 4 ",depleted)
	check(abs(depleted-600)<100,"four catches halve further blind chance")
	s.market_seed=seed_before
	if "--save-test" in OS.get_cmdline_user_args():
		g.sea.state.port=1
		g.sea.ashore()
		rod.swim(7.5)
		check(g.save_game(),"save depleted coast")
		s.echo_stock={}
		s.echo_returns={}
		s.wild_taken={}
		check(g.restore() and g.sea.far_island() and Stock.pressure(s,WEST)==4. and s.wild_taken.has(fish.key) and rod.species(WEST,4)==-1,"restore pressure, residents and missed window offshore")
		g.sea.return_home()
		await aim(Vector2(-44,-12.8),WEST)
		check(g.sea.state.port==0 and Stock.pressure(s,WEST)==4. and not fish.mesh.visible,"return trip cannot refresh stock")
	s.clock+=90.
	rod.swim(8.)
	check(Stock.pressure(s,WEST)==3.5 and not fish.mesh.visible,"half step in game minutes")
	s.clock+=90.
	rod.swim(9.)
	check(Stock.pressure(s,WEST)==3. and fish.mesh.visible,"resident returns in three game hours")
	var arrivals:Array=s.echo_returns.values()
	arrivals.sort()
	check(arrivals.size()==3 and arrivals[0]==s.clock and arrivals[1]-arrivals[0]==Stock.ARRIVAL_GAP and arrivals[2]-arrivals[1]==Stock.ARRIVAL_GAP,"three return slots staggered across reload")
	check(pod.fish.filter(func(model):return model.visible).size()==1,"one replacement at first arrival")
	var old:={}
	Stock.take(s,WEST,old)
	s.clock+=90.
	Stock.release(s,old)
	check(Stock.pressure(s,WEST)==3.5,"old release cannot refill a later catch")
	for i in 12:Stock.take(s,WEST,{})
	check(Stock.pressure(s,WEST)==Stock.LIMIT,"pressure capped")
	s.clock+=1440.
	check(Stock.pressure(s,WEST)==0.,"full recovery within one game day")
	if "--save-test" in OS.get_cmdline_user_args():g.erase_save()
	print("TEST ERRORS ",errors)
	quit(errors)
