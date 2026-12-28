extends "res://workshop/cabin_checks.gd"

# Optional visual regression. Only the game viewport is read, and all frames
# land in the QA profile rather than replacing any art or documentation.
func frame(label:String):
	g.update_ui()
	await process_frame
	await process_frame
	check(g.test_mode and Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED,label+" leaves desktop pointer alone")
	if not shots:return
	await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	if image==null or image.is_empty():
		check(false,label+" render")
		return
	var path:="user://"+label+".png"
	print("VIEW ",ProjectSettings.globalize_path(path)," ",image.get_size())
	check(image.save_png(path)==OK,label+" write")

func run():
	var flags:=OS.get_cmdline_user_args()
	if not "--demo-test" in flags or not "--save-test" in flags:quit(1);return
	shots=DisplayServer.get_name()!="headless"
	seed(17)
	g=load("res://demo/night_tide.tscn").instantiate()
	root.add_child(g)
	current_scene=g
	await wait(5)
	g.issue_kit()
	g.close_panel()
	g.receipts.clear()
	var s=g.s
	s.homes=g.home.pieces(0,Vector2(-6,0),0,-1)
	s.next+=1
	s.homes=g.home.pieces(1,Vector2(-7,0),0,-1)
	s.next+=1
	g.home.render_all()
	s.market_seed=60
	s.caught=4
	s.salvaged=true
	s.taught=true
	s.bait=0
	s.clock=4026.23
	s.last_tide=3
	g.life.sync()
	await stand(Vector2(-31,9),90.,-12.)
	g.set_process(false)
	g.set_physics_process(false)
	g.message_timer=0.
	var rod=g.school
	g.hands.equip(1,false)
	s.clock=4026.23
	rod.swim(g.ticks,.016)
	var tag=rod.feeding.tag
	var q:Vector2=tag.fish.last_point
	g.eyes.look_at(Vector3(q.x,0.,q.y+.42))
	rod.step(.016)
	check(tag.beacon.visible,"bright pulse")
	await frame("bay")
	g.eyes.look_at(Vector3(q.x,0.,q.y))
	rod.observing=true
	rod.observe_step(.3)
	rod.step(.016)
	check(rod.observation()==tag.fish,"visor identifies fish")
	await frame("visor")
	rod.observing=false
	rod.observe_step(.3)
	rod.press()
	rod.release_cast()
	if rod.resident!=tag.fish:
		check(false,"missed target")
		quit(1)
		return
	advance_to_bite(rod)
	rod.press()
	rod.landed()
	check(s.tag_day==3,"tag awarded")
	await frame("receipt")
	rod.dismiss_card()
	g.hands.equip(0,false)
	s.voyage.tier=1
	s.voyage.hp=80.
	s.voyage.port=1
	g.sea.restore_voyage()
	var rock=g.sea.rock
	var p:Vector3=rock.to_global(rock.eyepiece)
	var at:=Vector2(p.x,p.z-2.25)
	g.body.position=Vector3(at.x,rock.ground_at(at)+.03,at.y)
	g.eyes.look_at(p)
	g.life.sync()
	g.sea.lights(true)
	check(g.atlas.scope.in_reach(g),"instrument in reach")
	await frame("lens")
	var approach:Vector3=g.body.position
	for dist in [.63,6.]:
		var mark:=Vector2(p.x,p.z-dist)
		g.body.position=Vector3(mark.x,rock.ground_at(mark)+.03,mark.y)
		g.eyes.look_at(p)
		await frame("lens_close" if dist<1. else "lens_path")
	g.body.position=approach
	g.eyes.look_at(p)
	var night:float=s.clock
	s.clock=3600.
	g.life.sync()
	g.sea.lights(false)
	at=Vector2(p.x+1.52,p.z-2.25)
	g.body.position=Vector3(at.x,rock.ground_at(at)+.03,at.y)
	g.eyes.look_at(p)
	await frame("lens_day")
	g.body.position=approach
	g.eyes.look_at(p)
	s.clock=night
	g.life.sync()
	g.sea.lights(true)
	tap(KEY_E)
	check(g.atlas.scope.visible,"telescope open")
	await frame("dial")
	for i in absi(g.atlas.scope.offset):tap(KEY_LEFT if g.atlas.scope.offset>0 else KEY_RIGHT)
	tap(KEY_ENTER)
	g.atlas.scope.elapsed=4.
	check(g.atlas.scope.replay,"signal unlocked")
	await frame("signal")
	tap(KEY_ENTER)
	await frame("bearing")
	tap(KEY_R)
	check(g.atlas.records.opened,"combined record")
	await frame("record")
	tap(KEY_M)
	await frame("aligned")
	g.erase_save()
	print("TEST ERRORS ",errors)
	quit(errors)
