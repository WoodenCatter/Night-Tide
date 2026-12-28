extends "res://workshop/cabin_checks.gd"

var sea
var scope
var atlas

func check_receiver():
	var instrument:Node3D=sea.rock.receiver
	check(instrument.get_child_count()==5,"only five model meshes, no studio camera or light")
	var total:=0
	var palette:Dictionary={}
	for part in instrument.get_children():
		check(part is MeshInstance3D and part.mesh.get_surface_count()==1,"one surface "+part.name)
		var data:Array=part.mesh.surface_get_arrays(0)
		total+=data[Mesh.ARRAY_INDEX].size()
		if part.name in ["Housing","FocusWheel","TwinOptics"]:
			var enamel:StandardMaterial3D=part.get_active_material(0)
			check(enamel.vertex_color_use_as_albedo,"vertex enamel "+part.name)
			if data[Mesh.ARRAY_COLOR]:
				for color in data[Mesh.ARRAY_COLOR]:palette[color]=true
	print("SAMPLE receiver palette ",palette.size()," triangles ",total/3)
	check(palette.size()>=10 and total<=39000,"color range and mesh budget")
	var point:Vector3=instrument.to_global(Vector3(0,.09,.47))
	check(point.distance_to(sea.rock.to_global(sea.rock.eyepiece))<.001,"physical lens and interaction origin agree")
	var another:Node3D=sea.rock.RECEIVER.instantiate()
	sea.rock.set_alignment(0)
	check(another.get_node("ReturnSignal").material_override==null,"calibration never mutates shared resource")
	another.free()
	sea.rock.set_alignment(scope.initial_offset(g))

func action(area:Rect2):
	var ev:=InputEventMouseButton.new()
	ev.button_index=MOUSE_BUTTON_LEFT
	ev.position=(area.get_center()-scope.SCREEN*.5)*scope.layout_scale()+scope.size*.5
	ev.pressed=true
	root.push_input(ev,true)
	ev=ev.duplicate()
	ev.pressed=false
	root.push_input(ev,true)

func approach():
	var s=g.s
	s.voyage.port=1
	s.voyage.tier=1
	s.voyage.hp=80.
	s.voyage.waypoint=2
	sea.restore_voyage()
	await wait(18)
	check(sea.near_pier() and not scope.in_reach(g),"no tower from pier")
	var point:Vector3=sea.rock.to_global(sea.rock.eyepiece)
	g.eyes.look_at(point)
	key(KEY_W)
	for i in 640:
		if g.xy().distance_to(Vector2(point.x,point.z))<1.85:break
		await physics_frame
	key(KEY_W,false)
	await wait(3)
	g.eyes.look_at(point)
	g.update_ui()
	print("SAMPLE eye ",g.eyes.global_position," instrument ",point)
	check(g.body.is_on_floor() and scope.in_reach(g) and "校正" in g.prompt.text,"instrument reachable on foot from pier")
	g.eyes.rotate_y(PI)
	check(not scope.in_reach(g),"no interaction behind player")
	g.eyes.look_at(point)
	var player:Vector3=g.body.position
	key(KEY_W)
	await wait(53)
	key(KEY_W,false)
	await wait(3)
	var gap:float=point.z-g.eyes.global_position.z
	print("SAMPLE lens clearance ",gap," eye ",g.eyes.global_position)
	check(gap>.42 and gap<1.1 and scope.in_reach(g),"walking up to the hatch keeps the scope usable")
	g.body.position.z=point.z+1.
	g.eyes.look_at(point)
	check(not scope.in_reach(g),"cannot see through tower")
	g.body.position=player
	g.eyes.look_at(point)
	s.taught=false
	check(not scope.in_reach(g),"locked during tutorial")
	s.taught=true
	g.practice=true
	check(not scope.in_reach(g),"practice isolated")
	g.practice=false
	g.trial.active=true
	check(not scope.in_reach(g),"trial isolated")
	g.trial.active=false
	g.life.raid=2.
	check(not scope.in_reach(g),"cannot pause raid with telescope")
	g.life.raid=-1.

func align():
	var s=g.s
	var before:=FileAccess.get_file_as_bytes(g.save_file)
	tap(KEY_E)
	check(g.in_map and scope.visible and not scope.replay and not atlas.records.visible,"optics before fishing discovery")
	if not scope.visible:return
	var clock:float=s.clock
	await wait(4)
	check(s.clock==clock,"no time cost while examining archive")
	var initial:int=scope.offset
	check(is_equal_approx(sea.rock.wheel.rotation.z,deg_to_rad(-9.*initial)) and not sea.rock.return_signal.material_override,"physical wheel matches saved seed")
	tap(KEY_ENTER)
	check(not s.gull_optics and not scope.replay and initial!=0,"misaligned image cannot unlock history")
	tap(KEY_RIGHT)
	check(scope.offset==initial+1 and atlas.island==1,"arrows adjust mirror only")
	tap(KEY_ESCAPE)
	check(not scope.visible and not g.in_map and not s.gull_optics and FileAccess.get_file_as_bytes(g.save_file)==before,"exit without claiming evidence")
	check(is_equal_approx(sea.rock.wheel.rotation.z,deg_to_rad(-9.*initial)),"cancel leaves mechanical index intact")
	tap(KEY_E)
	check(scope.offset==initial,"same calibration after exit")
	action(scope.RIGHT if initial<0 else scope.LEFT)
	check(absi(scope.offset)==absi(initial)-1,"click rotates dial")
	for i in absi(scope.offset):tap(KEY_D if initial<0 else KEY_A)
	check(scope.offset==0 and not scope.replay,"double image aligned")
	action(scope.ACTION)
	await wait(4)
	check(scope.replay and s.gull_optics and s.tag_day==0,"unlocks independent record")
	check(is_zero_approx(sea.rock.wheel.rotation.z) and sea.rock.return_signal.material_override!=null,"aligned index and matching lamps")
	check(g.Slots.read(g.save_file).gull_optics,"calibration autosaves")
	check(s.clock==clock and s.voyage.waypoint==2 and s.money==6 and s.bag.is_empty(),"no reward or route change")
	tap(KEY_ENTER)
	check(g.in_map and not scope.visible and atlas.wide and atlas.records.bearing and atlas.records.tower,"first bearing in regional chart")
	tap(KEY_B)
	check(not atlas.records.bearing and atlas.wide,"hide bearing")
	tap(KEY_R)
	check(atlas.records.opened and atlas.island==1 and atlas.records.day==0,"read tower record first")
	tap(KEY_B)
	check(atlas.wide and atlas.records.bearing and not atlas.records.opened,"record leads to bearing")
	tap(KEY_TAB)
	check(not atlas.wide and not atlas.records.bearing,"leave regional chart")
	tap(KEY_M)
	tap(KEY_E)
	check(scope.visible and scope.replay,"automatic replay on return")
	action(scope.BACK)
	check(not g.in_map and not scope.visible,"mouse exit")
	s.gull_optics=false
	sea.rock.set_alignment(6)
	check(g.restore() and s.gull_optics and s.voyage.port==1 and sea.near_pier(),"reload keeps optics and safe position")
	check(is_zero_approx(sea.rock.wheel.rotation.z) and sea.rock.return_signal.material_override!=null,"reload reapplies physical calibration")
	tap(KEY_M)
	tap(KEY_B)
	check(atlas.records.bearing and atlas.wide and s.voyage.waypoint==2,"bearing survives reload independently of waypoint")
	tap(KEY_M)
	# Returning with the fish completes the two-source record in either order.
	s.voyage.port=0
	sea.restore_voyage()
	s.clock=4070.
	s.last_tide=3
	var tag=g.school.feeding.tag
	g.body.position=g.land.point(Vector2(-31,9),.05)
	check(tag.available(g),"tower first never blocks actual fish")
	tag.record(g,{})
	check(g.save_game() and g.restore() and s.gull_optics and s.tag_day==3,"both clues survive in one slot")
	tap(KEY_M)
	tap(KEY_R)
	await wait(3)
	check(atlas.records.opened and atlas.records.tower and atlas.records.day==3,"combined record on chart")
	var event:=InputEventMouseButton.new()
	event.position=atlas.records.position+atlas.records.BEARING_TAB.get_center()
	event.button_index=MOUSE_BUTTON_LEFT
	event.pressed=true
	root.push_input(event,true)
	check(atlas.records.bearing and atlas.wide and s.voyage.waypoint==2,"click combined record to plot line only")
	tap(KEY_M)

func run():
	var flags:=OS.get_cmdline_user_args()
	if not "--demo-test" in flags or not "--save-test" in flags:quit(1);return
	g=load("res://demo/night_tide.tscn").instantiate()
	root.add_child(g)
	current_scene=g
	await wait(5)
	g.issue_kit()
	g.close_panel()
	g.s.caught=4
	g.s.taught=true
	g.s.salvaged=true
	g.s.market_seed=17019
	g.s.clock=2450.
	g.s.last_tide=1
	g.life.sync()
	sea=g.sea
	atlas=g.atlas
	scope=atlas.scope
	check_receiver()
	await approach()
	if scope.in_reach(g):await align()
	g.erase_save()
	print("TEST ERRORS ",errors)
	quit(errors)
