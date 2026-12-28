extends SceneTree

const Life=preload("res://demo/life.gd")
var errors:=0

func _initialize():
	call_deferred("run")

func check(ok:bool,msg:String):
	if not ok:
		errors+=1
		print("FAIL ",msg)

func sample(mode:int,day:int):
	var rng:=RandomNumberGenerator.new()
	var rules=Life.PROFILES[mode]
	var low:=1000
	var high:=0
	var total:=0
	var previous:=0
	var shortest:=INF
	for world_seed in 1000:
		rng.seed=hash([world_seed,day,"shore"])
		if day!=2:rng.randf()
		var duration:float=rules.duration(rng,day)
		var count:=0
		var last:=-10.
		for wave in ceili(duration/rules.period):
			for arrival in rules.arrivals(rng,day,wave,wave*rules.period,duration):
				shortest=minf(shortest,arrival.x-last)
				last=arrival.x
				rng.randf_range(0.,TAU) # phase in Life.creature
				count+=1
		low=mini(low,count)
		high=maxi(high,count)
		total+=count
		var reference:=RandomNumberGenerator.new()
		reference.seed=hash([world_seed,day,"shore"])
		if day!=2:reference.randf()
		previous+=ceili(rules.duration(reference)/rules.period)*rules.batch
	print("STATS ",rules.title," day ",day," min ",low," max ",high," avg ",total/1000.," previous ",previous/1000.," closest ",shortest)
	if mode==0:
		check(high*rules.strikes*rules.DAMAGE<rules.WALL_HP and low>=3,"leisure damage budget")
	else:
		check(shortest>=.449 and high<=31,"combat pacing")
		if day==2:check(high<=15,"first night cap")
		if day>=4:check(total>previous,"larger later waves")

func run():
	if not "--demo-test" in OS.get_cmdline_user_args():quit(1);return
	for mode in 2:
		for day in [2,3,4]:sample(mode,day)
	var g=load("res://demo/night_tide.tscn").instantiate()
	root.add_child(g)
	current_scene=g
	g.set_process(false)
	g.set_physics_process(false)
	g.issue_kit()
	g.s.taught=true
	g.s.caught=4
	g.s.salvaged=true
	g.s.market_seed=441
	g.hands.equip(2,false)
	var life=g.life
	for i in 7:
		var day:=2 if i<2 else 4
		g.s.mode=0 if i==0 else 1
		g.s.clock=(day-1)*1440.+1080.
		g.s.hp=100.
		g.s.last_tide=day-1
		g.s.mods=[i in [4,6],i in [4,6],i in [4,6]]
		g.s.laser_tier=4 if i==6 else 0
		g.hands.mount_mods()
		g.body.position=g.land.point(Vector2(-6,0),.07)
		life.combat.scatter.seed=313
		life.combat.shots=0
		life.combat.heat=0.
		life.combat.locked=false
		life.combat.hurt=0.
		life.delay=0.
		life.begin_raid()
		var peak:=0
		var elapsed:=0.
		var min_hp:=100.
		var dead:=false
		var dt:=1./60.
		for step in 6000:
			if life.raid<0.:break
			elapsed+=dt
			life.delay=maxf(life.delay-dt,0.)
			life.patrol(dt)
			peak=maxi(peak,life.foes.size())
			if g.s.hp>min_hp:dead=true
			min_hp=minf(min_hp,g.s.hp)
			var target=life.closest()
			if target and i!=5 and g.xy().distance_to(target.p)<=life.combat.reach() and step%3==0:
				g.eyes.look_at(target.node.global_position+Vector3.UP*.61)
				if i==3 and life.combat.shots%4==3:g.eyes.rotate_y(.65)
				life.combat.fire()
			life.combat.step(dt)
		print("STATS scenario ",i," day ",day," peak ",peak," seconds ",snappedf(elapsed,.1)," shots ",life.combat.shots," min HP ",min_hp," defeated ",dead)
		check(life.raid<0. and life.pending_landings.is_empty(),"encounter ends")
		if i==5:check(dead and g.s.hp==100.,"defeat clears combat")
		if i in [0,1,4,6]:check(not dead,"clear with aimed shots")
		life.clear_shore()
		await process_frame
	print("TEST ERRORS ",errors)
	quit(errors)
