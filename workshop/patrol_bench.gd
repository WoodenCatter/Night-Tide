extends "res://workshop/siege_checks.gd"

# Entire patrol, including AI, crowd separation, motion and pose updates.
# Excludes scene construction, rendering and the physics server's frame.
func run():
	if not "--demo-test" in OS.get_cmdline_user_args():quit(1);return
	g=load("res://demo/night_tide.tscn").instantiate()
	root.add_child(g)
	current_scene=g
	await frames(6)
	g.issue_kit()
	g.s.taught=true
	g.s.caught=4
	g.set_process(false)
	g.set_physics_process(false)
	a=g.life
	h=g.home
	a.sync()
	for n in [50,200]:
		for mode in ["open","row","court"]:
			await measure(n,mode)
	print("TEST ERRORS ",errors)
	quit(errors)

func measure(n:int,mode:String):
	var times:Array[int]=[]
	var separation:Array[int]=[]
	var searches:=0
	var first:=0
	var max_waiting:=0
	for rep in 3:
		layout(CENTER if mode=="court" else CENTER+Vector2(0,4))
		if mode=="row":
			for j in range(-2,3):add_part(0,CENTER+Vector2(j*4,0))
		if mode=="court":
			for z in range(-1,2):
				for x in range(-1,2):
					if x or z:add_part(0,CENTER+Vector2(x,z)*4.)
		h.render_all()
		await frames(3)
		g.trial.layout=g.trial.COURT if mode=="court" else g.trial.ROW
		for p in g.trial.formation(n):spawn(p)
		for tick in 180:
			a.patrol(1./30.)
			if tick==0:first+=a.patrol_us
			if tick>=15:
				times.append(a.patrol_us)
				separation.append(a.crowd.elapsed_us)
				searches+=a.routes.planner.searches
			if tick==119 and mode!="open":
				var waiting:=0
				for f in a.foes:
					if f.target.kind=="wait" and not f.get("route",{}):waiting+=1
				max_waiting=maxi(max_waiting,waiting)
			if tick%30==0:await frames(1)
		if a.foes.size()!=n:errors+=1
	times.sort()
	separation.sort()
	var mid:=times.size()>>1
	print("patrol n=%d layout=%s samples=%d median_us=%d p95_us=%d avoidance_us=%d searches=%d first_avg_us=%d awaiting_at_4s=%d"%[n,mode,times.size(),times[mid],times[ceili(times.size()*.95)-1],separation[mid],searches,first/3.,max_waiting])
