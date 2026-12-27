extends "res://workshop/siege_checks.gd"

# Same positions, wave seed, decisions and movement for both modes.
# Swap which mode runs the even ticks on each repetition.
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
	print("processors=",OS.get_processor_count()," cutoff=",a.crowd.AUTO_LIMIT)
	for n in [10,50,100,200,500]:await compare(n,n==200)
	await compare(200,false)
	a.clear_shore()
	print("TEST ERRORS ",errors)
	quit(errors)

func compare(n:int,row:bool):
	var data:=[[],[]]
	var expected:=[]
	var aligned:=true
	for rep in 4:
		layout(CENTER+Vector2(0,4))
		if row:
			for j in range(-2,3):add_part(0,CENTER+Vector2(j*4,0))
		h.render_all()
		await frames(3)
		var width:=mini(25,ceili(sqrt(2.*n)))
		for i in n:
			spawn(CENTER+Vector2((i%width-(width-1)*.5)*1.4,-4.-floorf(float(i)/width)*1.4))
		for tick in 150:
			var id:=(tick+rep)%2
			a.crowd.mode=a.crowd.SERIAL if id==0 else a.crowd.WORKER
			a.patrol(1./30.)
			if tick>=18:
				data[id].append([a.patrol_us,a.crowd.published.compute_us,a.decision_us,a.crowd.wait_us,a.motion_us,a.crowd.dispatch_us+a.crowd.commit_us])
			if tick%30==0:await frames(1)
			if tick%15==14:
				var values:=PackedVector2Array()
				for f in a.foes:values.append(f.p)
				if rep==0:expected.append(values)
				elif values!=expected[floori(tick/15.)]:aligned=false
	check(aligned and a.foes.size()==n,"matching positions for n=%d row=%s"%[n,row])
	for id in 2:
		var samples:Array=data[id]
		var summary:=[]
		for j in 6:
			var column:=[]
			for sample in samples:column.append(sample[j])
			column.sort()
			summary.append(column[column.size()>>1])
			if j==0:summary.append(column[ceili(column.size()*.95)-1])
		print("n=%d row=%s mode=%s samples=%d p50/p95/solve/decision/wait/motion/io_us="%[n,row,"worker" if id else "serial",samples.size()],summary)
