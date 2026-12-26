extends "res://workshop/playthrough.gd"

# Time only the synchronous application of an already accepted layout.
# Give deferred frees a frame between samples, outside the timed section.
var samples:=21
var h

func fixture(count:int):
	var plan:=[]
	for i in count:
		var center:=Vector2(-20+4*(i%6),-12+4*floori(i/6.))
		for off in [Vector2.ZERO,Vector2(-1.2,-1.2),Vector2(1,1),Vector2(-1,1),Vector2(1,-1)]:
			var kind:=0 if off==Vector2.ZERO else (7 if off.x< -1. else 3)
			plan.append({"id":plan.size()+1,"k":kind,"p":center+off,"r":0,"walls":[1,2,0,2],"stored":[],"scratched":false})
	h.reconcile(plan)
	g.s.homes=plan
	g.s.next=plan.size()+1
	check(h.validate(plan,-1,Vector2(10,14)).is_empty(),"legal fixture "+str(count))
	h.render_all()

func measure(count:int,op:String,full:bool):
	var times:Array[int]=[]
	var unchanged:=0
	for i in range(-3,samples):
		var plan:Array=g.s.homes.duplicate(true)
		var alt:=i%2!=0
		if op=="chair":plan[1].p.x=-21.1 if alt else -21.2
		else:plan[0].walls[2]=2 if alt else 0
		g.s.homes=plan
		var old:int=h.objects[2].get_instance_id()
		var t:=Time.get_ticks_usec()
		if full:h.render_all()
		else:h.apply_changes()
		var dt:=Time.get_ticks_usec()-t
		if i>=0:
			times.append(dt)
			if h.objects[2].get_instance_id()==old:unchanged+=1
		await process_frame
	times.sort()
	print("BENCH items=%d op=%s mode=%s n=%d p50_us=%d p95_us=%d reused_chair=%d"%[
		count*5,op,"full" if full else "delta",samples,times[floori(samples*.5)],times[ceili(samples*.95)-1],unchanged])

func run():
	var args:=OS.get_cmdline_user_args()
	if not "--demo-test" in args:quit(1);return
	for arg in args:
		if arg.begins_with("--samples="):samples=clampi(arg.get_slice("=",1).to_int(),1,201)
	g=load("res://demo/night_tide.tscn").instantiate()
	root.add_child(g)
	current_scene=g
	await frames(5)
	g.process_mode=Node.PROCESS_MODE_DISABLED
	g.s.taught=true
	h=g.home
	for count in [1,6,16,30]:
		fixture(count)
		for op in ["chair","wall"]:
			if not "--delta-only" in args:await measure(count,op,true)
			if h.has_method("apply_changes"):await measure(count,op,false)
	print("TEST ERRORS ",errors)
	quit(errors)
