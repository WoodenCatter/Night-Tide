extends "res://workshop/breach_checks.gd"

func run():
	shots="--screens" in OS.get_cmdline_user_args()
	g=load("res://demo/night_tide.tscn").instantiate()
	root.add_child(g)
	current_scene=g
	if not g.test_mode:quit(1);return
	await frames(8)
	g.issue_kit()
	g.receipts.clear()
	var h=g.home
	var s=g.s
	s.taught=true
	s.clock=2030.
	s.caught=4
	g.life.sync()
	key(KEY_3)
	add_part(0,Vector2(-10,0))
	add_part(2,Vector2(-8.8,0))
	h.render_all()
	await stand(Vector2(-6,5),0,-18.)
	s.kit[0]=2
	h.begin(0)
	key(KEY_F3)
	await frames(2)
	check(h.debug_build and h.inspected.edge_count==1,"F3 shows proposed connection")
	check(h.snapped_room and h.auto_open and h.why=="","chest next to proposed door enables open connection")
	await show("auto-join")
	h.place()
	check(h.wall_at(h.first(0),1,s.homes)==3 and h.chosen==0 and s.kit[0]==1,"automatic partition and repeat")
	h.place()
	check(s.kit[0]==1,"occupied spot consumes nothing")
	await stand(Vector2(-2,9),0,-18.)
	h.place()
	check(h.chosen<0 and s.kit[0]==0 and h.find_id(4).p==Vector2(-2,4),"last module ends printing")
	add_part(1,Vector2(-8,1.15),1)
	add_part(5,Vector2(-6.8,-1.35))
	add_part(3,Vector2(-1,3))
	add_part(3,Vector2(-12.6,0))
	h.first(5).stored=[{"kind":1,"cm":42.,"kg":1.6,"locked":true}]
	h.first(2).stored=[{"kind":0,"cm":22.,"kg":.3,"locked":false}]
	h.first(5).finish=2
	h.render_all()
	h.hit_wall(h.first(0),2,15)
	check(h.validate(s.homes,-1,g.xy())=="","initial plot valid")
	await stand(Vector2(-10,4),0.,0.)
	mouse(true)
	mouse(false)
	check(h.moving_rooms==2 and h.moving_ids.size()==5 and h.held==1 and not g.menu.visible,"two edge-sharing rooms plus three furnishings")
	key(KEY_R)
	await stand(Vector2(9,11),0.,-18.)
	check(h.why=="" or "边界" in h.why,"rotated footprint evaluated")
	key(KEY_ESCAPE)
	check(h.chosen<0 and h.first(0).r==0 and h.first(2).stored.size()==1,"cancel leaves cargo in place")
	h.begin(0,1)
	key(KEY_R)
	await stand(Vector2(5,10),0.,-11.)
	check(h.why=="","valid full move "+h.why)
	var destination:Vector2=h.aim
	g.message_timer=0.
	await show("move-home")
	h.place()
	await frames(5)
	check(h.first(0).p==destination and h.first(0).r==1 and h.find_id(3).p==destination+Vector2(0,-4),"rigid translation and rotation")
	check(h.first(1).p.is_equal_approx(destination+Vector2(1.15,-2)) and h.first(1).r==2,"seam bed rotated once")
	check(h.first(5).stored[0].locked and h.first(2).stored[0].cm==22. and h.first(5).finish==2,"cargo and finish preserved")
	check(h.find_id(4).p==Vector2(-2,4) and h.find_id(7).p==Vector2(-1,3) and h.find_id(8).p==Vector2(-12.6,0),"corner house and exterior lamp stay")
	check(h.loss(h.first(0))==15 and h.wall_at(h.first(0),1,s.homes)==3,"damage and partition preserved")
	h.undo()
	check(h.first(0).p==Vector2(-10,0) and h.first(1).p==Vector2(-8,1.15) and h.find_id(3).p==Vector2(-6,0),"one undo for whole house")
	s.kit[9]=2
	await stand(Vector2(4,7),0.,-31.)
	h.begin(9)
	await frames(3)
	check(h.local_check and h.inspected!=null,"F3 furniture query")
	await show("build-index")
	key(KEY_F3)
	check(not h.debug_build,"close building inspector")
	h.cycle_finish()
	key(KEY_R)
	h.place()
	check(h.chosen==9 and h.finish==1 and h.turn==1 and s.kit[9]==1,"repeat retains color and rotation")
	await stand(Vector2(6,7),0.,-31.)
	h.place()
	check(h.chosen<0 and s.homes[-1].finish==1 and s.homes[-1].r==1 and s.kit[9]==0,"second item matches first")
	if "--save-test" in OS.get_cmdline_user_args():g.erase_save()
	print("TEST ERRORS ",errors)
	quit(errors)
