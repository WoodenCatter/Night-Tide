extends "res://workshop/feeding_checks.gd"

# Isolate the production feeding update, including nearby swimmer poses,
# patrol, predator and forage state. No casting, GPU or physics step.
func run():
	if not "--demo-test" in OS.get_cmdline_user_args():quit(1);return
	await prepare()
	g.set_process(false)
	g.set_physics_process(false)
	s.market_seed=17019
	s.taught=true
	s.caught=24
	var total:=0
	var feed=rod.feeding
	for patch in feed.patches:total+=patch.residents.size()
	print("patches=",feed.patches.size()," residents=",total)
	for id in [-1,0,1,2,3,4,5,6]:
		var p:=Vector2(95.,85.) if id<=0 else Vector2(rod.Eco.Regions.SITES[id][2][0])
		if id==0:p=Vector2(-31.,9.)
		g.body.position=Vector3(p.x,4.,p.y)
		g.sea.state.port=maxi(0,id)
		var samples:Array[int]=[]
		var peak:=0
		var day_start:=2880.
		for j in 780:
			var t:=j/60.
			s.clock=day_start+fposmod(j*2.,1440.)
			var start:=Time.get_ticks_usec()
			rod.swim(t,1./60.)
			var cost:=Time.get_ticks_usec()-start
			if j<60:continue
			samples.append(cost)
			var visible:=0
			for patch in feed.patches:
				for fish in patch.fish:
					if fish.visible:visible+=1
			peak=maxi(peak,visible)
			if j%120==0:await wait(1)
		samples.sort()
		print("site=%d visible_peak=%d samples=%d median_us=%d p95_us=%d"%[id,peak,samples.size(),samples[360],samples[683]])
		check(peak==0 if id<0 else peak>0,"site %d visibility"%id)
	print("TEST ERRORS ",errors)
	quit(errors)
