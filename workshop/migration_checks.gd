extends "res://workshop/feeding_checks.gd"

func run():
	await prepare()
	g.set_process(false)
	s.market_seed=4281
	var f=rod.feeding
	for id in range(10,f.PATCHES.size()):
		var p=f.patches[id]
		if not p.visitor:continue
		var spec=f.PATCHES[id]
		var k:int=p.kind
		g.body.position=Vector3(spec[0].x,1.5,spec[0].y)
		var previous:=[]
		var stable:=true
		var varied:=false
		var approaches:=true
		var steps:=0
		for cycle in range(240,2600):
			s.clock=20.*cycle-spec[2]-2.96
			if not f.visiting(id,cycle) or not rod.in_season(k) or not rod.in_season(k,18.):continue
			f.update(125.,.016)
			var r=p.residents[0]
			var individual:=[r.cohort,r.cm,r.kg]
			if not previous.is_empty() and previous[1]!=r.cm:varied=true
			previous=individual
			if not p.gathering or not r.mesh.visible:approaches=false
			var last:Vector3=r.mesh.position
			var start:Vector3=last
			for j in 89:
				s.clock+=1./30.
				f.update(125.+(j+1)/30.,1./30.)
				if last.distance_to(r.mesh.position)>.28 or r.mesh.position.y<g.land.height(r.last_point)-.02:approaches=false
				last=r.mesh.position
			if not p.active or start.y>last.y+.06:approaches=false
			if individual!=[r.cohort,r.cm,r.kg]:stable=false
			f.update(150.,.016)
			if individual!=[r.cohort,r.cm,r.kg]:stable=false
			steps+=1
			if steps>=5:break
		check(steps==5 and varied,"distinct visitor windows "+str(id))
		check(stable,"no reroll in same window "+str(id))
		check(approaches,"continuous wet approach "+str(id))
		var r=p.residents[0]
		var measured:=[r.cohort,r.cm,r.kg]
		if "--save-test" in OS.get_cmdline_user_args():
			g.save_game()
			check(g.restore(),"save sighting "+str(id))
			f.update(151.,.016)
			check([r.cohort,r.cm,r.kg]==measured and p.active,"same visitor after reload "+str(id))
		f.landed(r)
		s.clock+=7.
		if "--save-test" in OS.get_cmdline_user_args():
			g.save_game()
			check(g.restore(),"save harvest "+str(id))
		f.update(158.,.016)
		check(not r.mesh.visible and not p.active and not p.gold,"harvest survives normal respawn and reload "+str(id))
	if "--save-test" in OS.get_cmdline_user_args():g.erase_save()
	print("TEST ERRORS ",errors)
	quit(errors)
