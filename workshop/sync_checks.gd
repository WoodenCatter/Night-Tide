extends "res://workshop/breach_checks.gd"

var h
var s
var routes

func grid_snapshot()->PackedByteArray:
	var result:=PackedByteArray()
	var region:Rect2i=routes.grid.region
	result.resize(region.get_area())
	var i:=0
	for x in range(region.position.x,region.end.x):
		for y in range(region.position.y,region.end.y):
			result[i]=int(routes.grid.is_point_solid(Vector2i(x,y)))
			i+=1
	return result

func shape_snapshot()->Dictionary:
	var state:={}
	for id in h.objects:
		var node=h.objects[id]
		var data:=[node.transform,node.get_child_count(),node.get_shape_owners().size()]
		for i in 4:
			var wall=node.get_node_or_null("Wall%d"%i)
			if wall:data.append([i,wall.transform,wall.get_meta("style"),wall.get_meta("neighbor"),wall.get_shape_owners().size()])
		state[id]=data
	return state

func run():
	if not "--demo-test" in OS.get_cmdline_user_args():quit(1);return
	g=load("res://demo/night_tide.tscn").instantiate()
	root.add_child(g)
	current_scene=g
	await frames(6)
	g.issue_kit()
	g.receipts.clear()
	s=g.s
	h=g.home
	routes=g.life.routes
	s.taught=true
	s.caught=4
	s.clock=2030.
	g.life.sync()
	g.body.position=g.land.point(Vector2(9,10),.16)
	add_part(0,Vector2(-6,0))
	add_part(0,Vector2(-2,0))
	add_part(7,Vector2(-7,-1.2))
	add_part(5,Vector2(4,7))
	add_part(5,Vector2(7,7))
	add_part(3,Vector2(3,0))
	add_part(11,Vector2(8,0))
	add_part(2,Vector2(-.72,1))
	for id in [4,5]:h.find_id(id).stored=[{"kind":1,"cm":32.}]
	var problem:String=h.validate(s.homes,-1,g.xy())
	check(problem=="","initial plan "+problem)
	if problem!="":quit(1);return
	h.render_all()
	var roots:Dictionary=h.objects.duplicate()
	var floor_body=h.objects[1]
	var wall=floor_body.get_node("Wall2")
	var seat_body=h.objects[3]
	var collision=seat_body.get_child(0)
	var door=h.doors[0]
	var rail=door.rail
	var fish=h.tank_fish[0][0]
	var pivot=h.objects[7].get_node("Pivot")
	h.objects[7].set_meta("reload",.27)
	h.toggle_door(door)
	h.slide(.11)
	var gap:float=door.slide
	door.countdown=2.6
	s.homes=h.pieces(7,Vector2(-7.2,-1.2),1,3)
	h.apply_changes()
	check(h.objects==roots and h.syncer.moved==1 and h.syncer.faces==0,"one transform with identical bodies")
	check(seat_body.get_child(0)==collision and seat_body.position.x< -7.1 and is_equal_approx(seat_body.rotation.y,PI*.5),"live collision moved and rotated")
	check(h.doors[0].rail==rail and h.doors[0].slide==gap and h.doors[0].countdown==2.6,"door slide and countdown preserved")
	check(h.tank_fish[0][0]==fish and h.objects[7].get_node("Pivot")==pivot and h.objects[7].get_meta("reload")==.27,"fish and turret runtime state preserved")
	h.apply_changes()
	check(h.syncer.created+h.syncer.removed+h.syncer.moved+h.syncer.faces+h.syncer.visuals==0 and routes.changed_shapes==0,"no-op is idempotent")
	h.find_id(3).finish=1
	h.apply_changes()
	check(h.syncer.visuals==1 and seat_body.get_child(0)==collision and routes.changed_shapes==0,"recolor keeps collision and barriers")
	h.find_id(6).lit=false
	h.refresh_furniture(h.find_id(6))
	check(h.objects==roots and h.objects[6].find_children("*","OmniLight3D",true,false).is_empty(),"switching lamp only refreshes its visuals")
	h.find_id(5).stored[0].gold=true
	h.refresh_furniture(h.find_id(5))
	check(h.tank_fish.size()==2 and h.tank.streams.size()==16 and h.tank_fish[0][0]==fish and h.tank_fish[1][0].get_instance_shader_parameter("gilded"),"one tank updates, no stale callbacks")
	h.find_id(5).stored.clear()
	h.pack(5)
	check(h.syncer.removed==1 and h.tank_fish.size()==1 and h.tank.streams.size()==8,"tank removal unregisters only its animation")
	h.change_wall(2,3,3)
	check(h.syncer.faces==1 and h.objects[1]==floor_body and floor_body.get_node("Wall2")==wall and not floor_body.has_node("Wall1") and h.doors.size()==2,"edit from non-owner updates one shared face")
	h.undo()
	check(floor_body.has_node("Wall1") and h.doors.size()==3 and h.syncer.faces==1,"undo restores exactly one slider")
	h.change_wall(1,1,3)
	h.destroy_room(h.find_id(2))
	check(h.syncer.removed==2 and routes.breached and routes.grid_mode=="full" and h.salvage.get_child_count()==1,"collapse removes cabin and chest, opens route")
	h.find_id(6).p=Vector2(-8.35,-1.1)
	h.apply_changes()
	check(routes.grid_mode=="patch" and routes.grid.is_point_solid(Vector2i(-35,-5)),"new obstacle rasterized")
	h.find_id(6).p=Vector2(4,0)
	h.apply_changes()
	check(routes.grid_mode=="patch" and not routes.grid.is_point_solid(Vector2i(-35,-5)) and routes.grid.is_point_solid(Vector2i(-33,-5)),"old footprint cleared, overlapping wall retained")
	var first_drop=h.salvage.get_child(0)
	add_part(3,Vector2(6,-2))
	h.apply_changes()
	check(h.syncer.created==1 and h.salvage.get_child(0)==first_drop,"addition preserves existing salvage")
	var shapes:=shape_snapshot()
	var grid:=grid_snapshot()
	var blocks:Dictionary=routes.occupied.duplicate()
	h.render_all()
	check(shapes==shape_snapshot() and blocks==routes.occupied,"cold rebuild agrees on geometry and barriers")
	check(grid.size()==328*328 and grid==grid_snapshot(),"all 107584 A* cells match cold rebuild")
	h.change_wall(1,1,0)
	check(not routes.breached and not h.unsafe(Vector2(-6,0)),"closing breach retires active grid")
	await frames(3)
	h.swim(2.)
	h.slide(.1)
	check(h.tank.streams.size()==8 and h.tank_fish.size()==1 and h.doors.size()==1,"animation registries survive deferred frees")
	print("TEST ERRORS ",errors)
	quit(errors)
