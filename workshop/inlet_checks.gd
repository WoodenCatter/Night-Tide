extends "res://workshop/ecology_checks.gd"

const Channels=preload("res://island/tidal_channels.gd")

func update_water(clock:float):
	s.clock=clock
	rod.swim(clock,.033)
	rod.step(.033)
	g.update_ui()

func count_stock(p)->int:
	var n:=0
	for fish in p.residents:
		if fish.mesh.visible and not fish.incoming:n+=1
	return n

func run():
	await prepare()
	g.set_process(false)
	seed(742)
	g.mute=true
	s.tracked=-1
	s.clock=3447.
	s.bait=2
	s.supply[2]=12
	g.life.sync()
	var sea=rod.feeding
	for east in [false,true]:
		var high:=-INF
		for i in 141:
			var q:=Channels.course(east,i*.1)
			high=maxf(high,g.land.height(q))
		print("highest depth along channel ",east," ",high)
		check(high<-.29,"continuous passable channel "+str(east))
	await aim(Vector2(-7,-28),Channels.WEST)
	var saved:Transform3D=g.eyes.global_transform
	g.eyes.global_position=Vector3(-7.5,9.7,-24.)
	g.eyes.look_at(Vector3(-7.45,0.,-35.5))
	g.overlay.hide()
	rod.pole.hide()
	rod.ripple.hide()
	await picture("inlets")
	g.eyes.global_transform=saved
	g.overlay.show()
	rod.pole.show()
	for i in 2:
		var centre:Vector2=Channels.EAST if i else Channels.WEST
		var p=sea.pool_patch(centre)
		var base:float=3447.+i*180.
		await aim(Vector2(-7,-28),centre)
		update_water(base)
		check(count_stock(p)==3,"three residents "+str(i))
		var arrivals:=[]
		var first=null
		for j in 3:
			update_water(base+j*9.)
			rod.press()
			rod.release_cast()
			check(rod.state==rod.WAITING and rod.resident!=null and rod.toxic_catch==(i==1),"pool casts use a local fish "+str(j))
			if rod.resident==null:
				quit(1)
				return
			var picked=rod.resident
			if j==0:first=picked
			rod.landed()
			rod.dismiss_card()
			arrivals.append(s.pool_entries[picked.key])
			rod.swim(base+j*9.)
			check(count_stock(p)==2-j,"deplete one at a time "+str(j))
		check(arrivals[0]>=base+42. and arrivals[1]-arrivals[0]>=22. and arrivals[2]-arrivals[1]>=22.,"spaced arrivals")
		var left:int=s.supply[2]
		var basics:int=s.supply[1]
		for bait in [0,1,2]:
			s.bait=bait
			rod.press()
			rod.release_cast()
			check(rod.state==rod.IDLE and "没鱼" in g.message and rod.species(centre,bait)==-1,"no fallback fish with bait "+str(bait))
		check(s.supply[2]==left and s.supply[1]==basics,"empty pool costs nothing")
		s.bait=2
		if i==0:
			g.message_timer=0.
			g.update_ui()
			await picture("inlet-empty")
		if "--save-test" in OS.get_cmdline_user_args():
			s.pool_entries={}
			check(g.restore() and s.pool_entries[first.key]==arrivals[0],"entry time saved")
		update_water(arrivals[0]-.1)
		check(count_stock(p)==0 and not first.mesh.visible,"no instant refill")
		var previous:=Vector3.ZERO
		var safe:=true
		var max_step:=0.
		for n in 541:
			s.clock=arrivals[0]+n/30.
			rod.swim(s.clock,.033)
			var pos:Vector3=first.mesh.position
			if n==0:check(pos.z< -44. and pos.y< -1.,"newcomer begins offshore")
			if not first.mesh.visible or pos.y<g.land.height(Vector2(pos.x,pos.z)):safe=false
			if n>0:max_step=maxf(max_step,previous.distance_to(pos))
			previous=pos
			if n==345:
				check(sea.select_fish(centre,2)==null and "游入" in rod.feeding_tip(),"no catching before entry")
				if i==0:
					g.eyes.look_at(Vector3(-12.4,0,-34.5))
					g.update_ui()
					await picture("inlet-arrival")
					g.eyes.global_transform=saved
		print("max entry step ",max_step)
		check(safe and max_step<.17,"unbroken swim from sea through channel")
		check(count_stock(p)==1 and sea.select_fish(centre,2)==first,"first newcomer can bite")
		update_water(arrivals[2]+19.)
		check(count_stock(p)==3,"pool gradually fills")
		# An immediate release restores this resident instead of creating a fourth.
		var catch_time:float=s.clock
		rod.press()
		rod.release_cast()
		var released=rod.resident
		if released:
			var cm:float=released.cm
			rod.landed()
			rod.last_fish.locked=false
			rod.swim(catch_time)
			rod.start_release()
			rod.tick_card(.9)
			update_water(catch_time+1.)
			check(count_stock(p)==3 and released.cm==cm and not s.pool_entries.has(released.key),"release restores original and cancels arrival")
		else:check(false,"release cast in full pool")
		s.clock=base+145.
	s.clock=3451.
	s.bait=1
	s.supply[1]=99
	await aim(Vector2(-31,9),Vector2(-35,9))
	var good_starts:=true
	var real_contacts:=true
	var low:=INF
	var high:=0.
	for trial in 12:
		rod.reset()
		rod.swim(1.)
		rod.step(.016)
		rod.press()
		rod.release_cast()
		var source:Vector3=rod.motion.fish.position
		var from_float:=Vector2(source.x-rod.target.x,source.z-rod.target.z).length()
		if trial==0:print("offshore ",source," to ",rod.target)
		if rod.resident or from_float<6. or source.y> -1.45:good_starts=false
		var expected:float=rod.wait-rod.flight
		low=minf(low,expected)
		high=maxf(high,expected)
		var seen:=false
		var taps:=0
		var wandered:=false
		for n in 1300:
			var before:float=rod.dip
			rod.step(1./60.)
			if not seen and rod.motion.fish.visible:
				seen=true
				if rod.motion.fish.position.distance_to(source)>.08:good_starts=false
			if rod.state==rod.WAITING and rod.elapsed>rod.flight+1. and rod.wait>3.:
				if rod.motion.fish.position.distance_to(source)>.8 and rod.motion.fish.position.distance_to(rod.target)>1. and rod.lure.visible:wandered=true
			if rod.dip>before:
				taps+=1
				if not rod.motion.at_bait(rod.target):real_contacts=false
			if rod.state!=rod.WAITING:break
		if not wandered or rod.state!=rod.BITE or taps<1 or not rod.motion.at_bait(rod.target):
			print("bad bite ",trial," taps ",taps," state ",rod.state," distance ",rod.motion.mouth.distance_to(rod.target))
			real_contacts=false
	check(good_starts,"open-water starts deep and distant")
	check(low>=10. and high<16.01 and high-low>1.,"long varied waits")
	check(real_contacts,"touch before trial dips and final take")
	rod.withdraw()
	check(rod.escape_age>=0. and rod.state==rod.IDLE,"withdrawal sends fish swimming away")
	if "--save-test" in OS.get_cmdline_user_args():g.erase_save()
	print("TEST ERRORS ",errors)
	quit(errors)
