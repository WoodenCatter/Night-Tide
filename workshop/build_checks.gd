extends "res://workshop/build_bench.gd"

# Compare the fast path with a fresh, fully validated plan on identical poses.
func check(ok:bool,reason:String):
	if not ok:
		if errors<10:printerr("FAIL ",reason)
		errors+=1

func _initialize():
	h.g=Player.new()
	h.preview=Node3D.new()
	h.add_child(h.preview)
	h.add_child(h.tracing)
	h.add_child(h.salvage)
	fixture(7)
	var s:Dictionary=h.g.s
	var original:Array=s.homes.duplicate(true)
	var rng:=RandomNumberGenerator.new()
	rng.seed=73817
	var trials:=0
	var valid:=0
	for k in range(1,h.SIZE.size()):
		h.invalidate_preview()
		h.chosen=k
		for i in 64:
			h.target=Vector2(rng.randf_range(-25.,6.),rng.randf_range(-15.,-6.))
			h.turn=i%4
			h.update_ghost()
			var full:=h.pieces(k,h.aim,h.turn,-1)
			var reason:=h.validate(full,s.next,h.g.pos)
			check(h.local_check and (h.why=="")==reason.is_empty(),"kind %d trial %d: %s / %s"%[k,i,h.why,reason])
			if h.why=="":valid+=1
			trials+=1
	check(valid>0 and valid<trials,"both legal and illegal poses")
	check(s.homes==original,"no writes to live plan")
	h.invalidate_preview()
	h.chosen=3
	h.held=2
	h.target=s.homes[1].p
	h.update_ghost()
	check(h.why=="" and not h.inspected_ids.has(2),"exclude original footprint on move")
	h.update_ghost()
	check(h.reused,"stationary hover hits cache")
	h.g.pos=h.target
	h.update_ghost()
	check(not h.reused and "往后退" in h.why,"moving player invalidates pose")
	h.g.pos=Vector2(10,14)
	h.target=Vector2(-20,-12)
	h.update_ghost()
	check(h.why=="" and s.homes==original,"moving a lamp is speculative")
	s.homes[1].lit=false
	h.update_ghost(true)
	check(not h.reused and not h.local_check and not h.candidate[1].lit,"commit reads current state")
	h.invalidate_preview()
	h.held=-1
	h.chosen=0
	h.target=s.homes[0].p
	h.update_ghost()
	check("重叠" in h.why,"duplicate room centers rejected")
	var plan:Array=s.homes.duplicate(true)
	for it in plan:
		if it.k==0:it.walls=[0,0,0,0]
	check("外门" in h.validate(plan,-1,h.g.pos),"sealed building rejected")
	plan[30].walls[0]=1
	check(h.validate(plan,-1,h.g.pos)=="","exit reaches other end of L")
	plan[0].links[31]=0
	check("没有出口" in h.validate(plan,-1,h.g.pos),"a disconnected cluster needs its own exit")
	s.homes=plan
	h.invalidate_preview()
	h.chosen=3
	h.target=Vector2(6,6)
	h.update_ghost()
	check(not h.local_check and "没有出口" in h.why,"invalid base falls back to full checks")
	h.free()
	print("Preview comparisons ",trials," legal ",valid," rejected ",trials-valid)
	print("TEST ERRORS ",errors)
	quit(1 if errors else 0)
