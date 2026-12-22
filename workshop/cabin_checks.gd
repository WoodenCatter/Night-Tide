extends SceneTree

func advance_to_bite(rod):
	# The approach may overshoot the estimate until the mouth reaches the bait.
	for i in 660:
		if rod.state!=rod.WAITING:break
		rod.step(1./30.)
	check(rod.state==rod.BITE,"fish takes bait before strike window is tested")

var g
var errors:=0
var shots:=false

func _initialize():
	call_deferred("run")

func check(ok:bool,text:String):
	if not ok:errors+=1
	print("OK " if ok else "FAIL ",text)

func wait(n:int):
	for i in n:await physics_frame

func key(code:Key,down:=true):
	var e:=InputEventKey.new()
	e.keycode=code
	e.physical_keycode=code
	e.pressed=down
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func tap(code:Key):
	key(code)
	key(code,false)

func stand(p:Vector2,yaw:float,pitch:float):
	g.body.position=g.land.point(p,.13)
	g.body.velocity=Vector3.ZERO
	g.eyes.rotation_degrees=Vector3(pitch,yaw,0.)
	await wait(17)

func picture(which:String):
	if shots:
		await wait(4)
		await g.snap(which)

func run():
	shots="--screens" in OS.get_cmdline_user_args()
	g=load("res://demo/night_tide.tscn").instantiate()
	root.add_child(g)
	current_scene=g
	if not g.test_mode:
		quit(1)
		return
	await wait(3)
	g.issue_kit()
	g.receipts.pending.clear()
	g.close_panel()
	var h=g.home
	var s=g.s
	tap(KEY_2)
	check(g.hands.current==0,"locked before handover")
	s.kit[0]=2
	await stand(Vector2(-6,5),0,-18.)
	h.begin(0)
	h.place()
	await stand(Vector2(-1.2,5),0,-18.)
	h.begin(0)
	check(h.snapped_room and h.aim==Vector2(-2,0),"snap")
	h.place()
	await wait(3)
	check(s.homes.size()==2,"placed adjacent")
	if s.homes.size()<2:
		quit(1)
		return
	check(h.wall_at(s.homes[0],1,s.homes)==1 and h.wall_at(s.homes[1],3,s.homes)==1,"shared door both directions")
	check(h.doors.size()==3,"no duplicate shared door")
	await stand(Vector2(-6,0),-90.,-6.)
	await picture("sliding")
	key(KEY_W)
	await wait(44)
	key(KEY_W,false)
	check(g.body.position.x< -4.25,"closed door blocks")
	tap(KEY_E)
	await wait(26)
	check(h.aim_door()!=null and h.aim_door().open,"opened")
	key(KEY_W)
	await wait(6)
	key(KEY_W,false)
	tap(KEY_E)
	await wait(25)
	check(g.message=="请先离开门口","close prevented in threshold")
	await stand(Vector2(-2,0),90.,-6.)
	tap(KEY_E)
	await wait(26)
	check(h.aim_door()!=null and not h.aim_door().open,"can close from opposite side")
	tap(KEY_X)
	check(not g.menu.visible and h.doors.size()==3,"X does not bypass editor")
	tap(KEY_3)
	g.hands.use()
	check(not g.menu.visible and h.moving_rooms==2,"printer selects both rooms")
	tap(KEY_Z)
	g.menu.inventory.activate("tool3")
	h.apply_tool()
	h.cancel()
	await wait(6)
	check(h.wall_at(s.homes[0],1,s.homes)==3 and h.doors.size()==2,"partition removed")
	key(KEY_W)
	await wait(57)
	key(KEY_W,false)
	check(g.body.position.x< -5.25,"walk through seam")
	await stand(Vector2(-7.4,1.16),-76.,-7.)
	await picture("connected")
	h.begin_tool(1)
	await picture("walls")
	h.cancel()
	var cross_plan=h.pieces(1,Vector2(-4,-.65),0,-1)
	check(h.validate(cross_plan,s.next,g.xy())=="","bed spans the opened seam")
	s.homes=cross_plan
	s.next+=1
	h.render_all()
	h.change_wall(1,1,1)
	check(h.wall_at(s.homes[0],1,s.homes)==3,"cannot build through bed")
	h.pack(3)
	h.change_wall(2,3,1)
	check(h.wall_at(s.homes[1],3,s.homes)==1,"restore partition")
	await stand(Vector2(-6,0),-90.,-4.)
	tap(KEY_E)
	await wait(25)
	g.save_game()
	check(g.restore(),"restore slot")
	h.render_all()
	await wait(2)
	check(h.aim_door()!=null and h.aim_door().open,"open state restored")
	var door=h.aim_door()
	h.slide(3.)
	check(door.open,"delay before automatic close")
	await stand(Vector2(-4,0),-90.,-4.)
	h.slide(6.)
	check(door.open and door.block.disabled,"threshold holds the door open")
	await stand(Vector2(-6,0),-90.,-4.)
	h.slide(2.)
	check(door.open,"full delay after passage")
	h.slide(2.1)
	check(not door.open and not door.block.disabled and not h.first(0).opened[door.key],"automatic close updates collision and room")
	await stand(Vector2(-1,6),0,-18.)
	h.pack(2)
	check(h.wall_at(s.homes[0],1,s.homes)==2,"exterior window restored")
	h.begin(0)
	tap(KEY_X)
	await wait(4)
	check(s.homes.size()==2 and h.wall_at(s.homes[0],1,s.homes)==3,"direct join")
	s.caught=3
	g.salvage_laser()
	s.clock=1050.
	g.life.sync()
	await stand(Vector2(-5,7),-6.,-7.)
	for i in range(1,5):
		tap(KEY_1+i-1)
		await wait(18)
		check(g.hands.current==i and (g.school.pole.visible if i==1 else g.hands.models[i].visible),"slot "+str(i))
		if i==2:await picture("slot2")
	tap(KEY_4)
	check(g.hands.current==0,"stow")
	s.clock=1830.
	s.taught=true
	g.menu.open("trade")
	g.menu.act("shop_tab",1)
	await picture("trade")
	g.erase_save()
	print("TEST ERRORS ",errors)
	quit(errors)
