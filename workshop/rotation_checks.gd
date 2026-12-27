extends "res://workshop/breach_checks.gd"
const Shape=preload("res://demo/footprint.gd")

func wheel(up:bool,shift:=false):
	var event:=InputEventMouseButton.new()
	event.pressed=true
	event.button_index=MOUSE_BUTTON_WHEEL_UP if up else MOUSE_BUTTON_WHEEL_DOWN
	event.shift_pressed=shift
	g._unhandled_input(event)

func geometry(h):
	var far:=Vector2(-18,11)
	var a:={"id":501,"k":10,"p":Vector2.ZERO,"r":0,"fine":45}
	var b:=a.duplicate()
	b.id=502
	b.p=Vector2.ONE.normalized()*.56
	check(h.rect(a).intersects(h.rect(b)) and h.validate([a,b],501,far)=="","parallel racks separated inside overlapping broad-phase boxes")
	b.p=Vector2.ONE.normalized()*.52
	check(h.validate([a,b],501,far)!="","two centimetres of overlap rejected")
	b.p=Vector2(.61,.61)
	b.k=3
	b.erase("fine")
	check(h.validate([a,b],501,far)=="" and h.validate([b,a],501,far)=="","cardinal object fits in empty corner in either order")
	check(h.validate([a],501,Vector2(.86,.86))=="" and h.validate([a],501,Vector2.ZERO)!="","player clearance follows rotation")
	var room:={"k":0,"p":Vector2.ZERO,"r":0,"id":100,"walls":[1,0,0,0],"links":{101:3}}
	var other:=room.duplicate(true)
	other.id=101
	other.p=Vector2(4,0)
	other.links={}
	var bed:={"k":1,"id":103,"r":0,"p":Vector2(2,0),"fine":37}
	check(h.validate([room,other,bed],103,far)=="","angled bed fully supported across an open seam")
	check(h.validate([room,bed],103,far)!="","wall prevents partial support")
	room.walls[1]=3
	check(h.validate([room,bed],103,far)!="","open exterior still rejects partial floor coverage")
	bed.p=Vector2.ZERO
	bed.k=h.TURRET
	check(h.validate([room,bed],103,far)!="","rotated turret stays outside")
	a.p=Vector2(1.04,1.08)
	a.fine=45
	check(h.rect(a).intersects(Rect2(-.69,1.31,1.38,1.38)) and not h.door_clear(Vector2(0,2),[a]),"diagonal rack blocks door")
	a.r=1
	check(h.door_clear(Vector2(0,2),[a]),"same broad-phase box can leave door clear")

func run():
	if not "--demo-test" in OS.get_cmdline_user_args():quit(1);return
	g=load("res://demo/night_tide.tscn").instantiate()
	root.add_child(g)
	current_scene=g
	await frames(6)
	g.issue_kit()
	g.receipts.clear()
	var h=g.home
	var s=g.s
	s.taught=true
	s.caught=4
	s.clock=2030.
	s.kit.fill(4)
	g.life.sync()
	geometry(h)
	key(KEY_3)
	key(KEY_F3)
	await stand(Vector2(3.036,7),0.,-31.)
	h.begin(10)
	var grid:Vector2=h.aim
	key(KEY_G)
	check(h.free_place and h.aim==h.project_ground() and h.aim.distance_to(grid)>.01,"G releases position without rounding")
	wheel(false,true)
	check(h.turn==3 and h.fine==89,"negative wrap")
	wheel(true,true)
	check(h.turn==0 and h.fine==0,"positive wrap")
	wheel(true)
	wheel(true,true)
	key(KEY_R)
	check(h.turn==1 and h.fine==6 and is_equal_approx(h.preview.rotation.y,deg_to_rad(96.)),"5 + 1 + 90 degrees")
	var target:Vector2=h.aim
	var id=s.next
	await frames(2)
	h.place()
	var item=h.find_id(id)
	check(item!=null and item.p.distance_to(target)<.0001 and Shape.degrees(item)==96 and h.fine==6,"commit and repeat match preview")
	if not item:quit(1);return
	h.cancel()
	var obj=h.objects[id]
	h.begin(10,id)
	wheel(false,true)
	check(h.local_check and h.why=="" and h.candidate[0].fine==5,"local validator reads edited pose")
	h.place()
	check(h.objects[id]==obj and is_equal_approx(obj.rotation.y,deg_to_rad(95.)),"one-degree change reuses physics body")
	h.undo()
	check(Shape.degrees(h.find_id(id))==96 and is_equal_approx(obj.rotation.y,deg_to_rad(96.)),"fine rotation undo")
	h.redo()
	check(Shape.degrees(h.find_id(id))==95 and h.find_id(id).p==item.p,"fine rotation redo keeps exact position")
	if "--save-test" in OS.get_cmdline_user_args():
		g.save_game()
		s.homes.clear()
		check(g.restore() and Shape.degrees(h.find_id(id))==95 and h.find_id(id).p==target,"off-grid save round trip")
	h.begin(10,id)
	var original:Vector2=h.aim
	g.eyes.rotation.y+=.005
	h.update_ghost()
	var delta:Vector2=h.project_ground()-h.grab_origin
	check(delta.length()<.02 and delta.length()>.002 and h.aim.is_equal_approx(original+delta),"sub-grid move tracks the grab without jumping")
	h.cancel()
	h.begin(0)
	var start:int=h.turn
	wheel(true)
	key(KEY_G)
	check(h.turn==(start+1)%4 and h.fine==0 and h.aim.is_equal_approx(h.aim.snapped(Vector2.ONE*.5)),"room remains on grid")
	h.cancel()
	s.homes=[]
	add_part(0,Vector2(-6,0))
	add_part(0,Vector2(-2,0))
	add_part(10,Vector2(-2.02345,.12345))
	s.homes.back().fine=37
	var moved=h.pieces(0,Vector2(-6,4),1,s.homes[0].id)
	check(moved[1].p==Vector2(-6,0) and moved[2].p.distance_to(Vector2(-5.87655,.02345))<.00001 and Shape.degrees(moved[2])==127,"connected rooms preserve fine offset and yaw")
	s.homes[0].walls[0]=3
	h.render_all()
	var routes=g.life.routes
	s.homes.back().fine=58
	h.apply_changes()
	check(routes.breached and routes.grid_mode=="patch","rotation patches affected navigation rows")
	var bad:=0
	for x in range(-20,4):
		for y in range(-12,12):
			var cell:=Vector2i(x,y)
			if routes.grid.is_point_solid(cell)==routes.clear(routes.grid.get_point_position(cell)):bad+=1
	check(bad==0,"continuous barriers agree with patched navigation cell centers")
	if "--save-test" in OS.get_cmdline_user_args():g.erase_save()
	print("TEST ERRORS ",errors)
	quit(errors)
