extends "res://workshop/story_views.gd"

# Repeatable dock and helm references at the same tide for both hulls.
func run():
	var flags:=OS.get_cmdline_user_args()
	if not "--demo-test" in flags or not "--save-test" in flags:quit(1);return
	shots=DisplayServer.get_name()!="headless"
	g=load("res://demo/night_tide.tscn").instantiate()
	root.add_child(g)
	current_scene=g
	g.mute=true
	await wait(4)
	g.issue_kit()
	g.close_panel()
	g.set_process(false)
	g.set_physics_process(false)
	var s=g.s
	var sea=g.sea
	s.caught=4
	s.salvaged=true
	s.taught=true
	s.market_seed=60
	s.homes=g.home.pieces(0,Vector2(-6,0),0,-1)
	s.next+=1
	s.homes=g.home.pieces(1,Vector2(-7,0),0,-1)
	s.next+=1
	g.receipts.clear()
	g.hands.equip(0,false)
	for tier in [1,2]:
		var name_text:="company" if tier==1 else "merchant"
		s.clock=2160.
		s.last_tide=1
		s.voyage.afloat=false
		s.voyage.tier=tier
		s.voyage.hp=sea.MAX_HP[tier]
		sea.restore_voyage()
		sea.ashore()
		g.body.position.z-=2.85
		g.eyes.look_at(sea.hull.position+Vector3.UP*.63)
		g.life.sync()
		sea.lights(false)
		g.message_timer=0.
		check(sea.near_pier() and sea.hull.visible,"docked "+name_text)
		check(sea.hull.get_child_count()==2 and sea.wheel.position.is_equal_approx(Vector3(-.21,.98,-.18)),"one helm on original axis "+name_text)
		check(is_equal_approx(sea.speed_needle.rotation.z,deg_to_rad(115.)) and is_equal_approx(sea.hull_needle.rotation.z,deg_to_rad(-115.)),"rest and full hull "+name_text)
		check(not "修补" in sea.hint(),"no repair prompt at full hp "+name_text)
		var transom:Node3D=sea.outboard.get_parent()
		var ring:MeshInstance3D=transom.get_node("LifeRing")
		check(is_equal_approx(transom.position.z,sea.Skiff.LENGTH[tier]) and ring.visible==(tier==2),"outboard and safety rack "+name_text)
		var bottom:float=(ring.transform*ring.get_aabb()).position.y
		check(absf(bottom-.15)<.005 and sea.propeller.global_position.y<-.2,"rack on planks, prop below water "+name_text)
		check(sea.outboard.get_node("Livery").material_override.albedo_color.is_equal_approx(Color("ea8244" if tier==1 else "188589")),"engine livery "+name_text)
		await frame(name_text+"_dock")
		g.body.position=sea.hull.to_global(Vector3(-1.35,.45,sea.Skiff.LENGTH[tier]+1.76))
		g.eyes.look_at(transom.to_global(Vector3(0,.58,-.17)))
		await frame(name_text+"_engine")
		sea.ashore()
		tap(KEY_E)
		g.message_timer=0.
		check(s.voyage.afloat and sea.wheel.is_inside_tree(),"board "+name_text)
		g.eyes.rotation.x=-.59
		await frame(name_text+"_helm")
		g.eyes.look_at(transom.to_global(Vector3(-.22,.49,.02)))
		await frame(name_text+"_aft")
		tap(KEY_F)
		s.clock=2660.
		s.last_tide=2
		g.life.sync()
		sea.lights(true)
		g.eyes.rotation.x=-.23
		await frame(name_text+"_night")
		s.patches=1
		sea.hit(sea.MAX_HP[tier]*.75)
		check(is_equal_approx(sea.hull_needle.rotation.z,deg_to_rad(57.5)),"quarter hull "+name_text)
		# Turn away from the pier into the clear side of the channel.
		for i in 16:sea.drive(.05,1.,.45 if i>=11 else 0.,false)
		check(sea.speed>2. and not "修补" in sea.hint(),"under way "+name_text)
		check(is_equal_approx(sea.wheel.rotation.z,sea.yaw_input*.98) and sea.wheel.rotation.z>.38,"steering follows input "+name_text)
		check(is_equal_approx(sea.outboard.rotation.y,-sea.yaw_input*.44) and not is_zero_approx(sea.propeller.rotation.z),"drive pivots and prop turns "+name_text)
		check(is_equal_approx(sea.speed_needle.rotation.z,deg_to_rad(115.-230.*sea.speed/sea.SPEED[tier])),"forward dial "+name_text)
		g.eyes.rotation.x=-.48
		sea.danger=0.
		await frame(name_text+"_turn")
		for i in 8:sea.drive(.05,0.,-.3,true)
		check(is_zero_approx(sea.speed) and "修补" in sea.hint(),"repair available at rest "+name_text)
		check(g.save_game(),"save damaged boat "+name_text)
		sea.state.hp=sea.MAX_HP[tier]
		check(g.restore(),"load voyage "+name_text)
		check(is_equal_approx(sea.hull_needle.rotation.z,deg_to_rad(57.5)) and is_zero_approx(sea.wheel.rotation.z),"restored damage with straight wheel "+name_text)
		for i in 6:sea.drive(.05,-1.,0.,false)
		check(sea.speed<-.5 and is_equal_approx(sea.speed_needle.rotation.z,deg_to_rad(115.+230.*sea.speed/sea.SPEED[tier])),"reverse dial "+name_text)
		g.eyes.rotation.x=-.45
		await frame(name_text+"_reverse")
		tap(KEY_E)
		check(not s.voyage.afloat and sea.near_pier(),"land "+name_text)
		check(is_equal_approx(sea.speed_needle.rotation.z,deg_to_rad(115.)),"zero on mooring "+name_text)
		check(is_zero_approx(sea.outboard.rotation.y),"outboard centered at berth "+name_text)
		s.patches=0
		check("缺修补套件" in sea.hint(),"no kit "+name_text)
		s.patches=1
		tap(KEY_R)
		check(s.patches==0 and is_equal_approx(sea.hull_needle.rotation.z,deg_to_rad(-115.)),"repair resets dial "+name_text)
		check(not sea.wake.visible and sea.wake.cursor==0,"mooring removes wake "+name_text)
		tap(KEY_E)
		for i in 70:sea.drive(.05,1.,0.,false)
		var trail=sea.wake
		var recent:int=(trail.cursor+trail.CAPACITY-3)%trail.CAPACITY
		var patch:Vector3=trail.multimesh.get_instance_transform(recent).origin
		check(trail.visible and trail.multimesh.visible_instance_count==trail.CAPACITY,"wake bounded at full speed "+name_text)
		for i in 15:sea.drive(.05,1.,.55,false)
		check(trail.multimesh.get_instance_transform(recent).origin.is_equal_approx(patch),"old wake stays in channel after turn "+name_text)
		g.eyes.look_at(sea.hull.to_global(Vector3(0,0,5.8)))
		g.message_timer=0.
		await frame(name_text+"_wake")
		s.clock=2160.
		g.life.sync()
		sea.drive(.01,1.,.55,false)
		g.body.position=sea.hull.to_global(Vector3(-4.2,3.81,5.6))
		g.eyes.look_at(sea.hull.to_global(Vector3(0,0,2.2)))
		await frame(name_text+"_curve")
		for i in 65:sea.drive(.05,0.,0.,true)
		check(not trail.visible and trail.multimesh.visible_instance_count==0,"wake fades after braking "+name_text)
		sea.drive(.4,-1.,0.,false)
		check(trail.visible and trail.cursor<=12,"limited wake after frame stall "+name_text)
		sea.restore_voyage()
		check(not trail.visible and trail.cursor==0,"load clears wake "+name_text)
	s.voyage.tier=0
	sea.restore_voyage()
	check(not sea.hull.visible and not sea.wheel and not sea.hull_needle and not sea.speed_needle and not sea.outboard and not sea.propeller,"empty berth releases rig")
	g.erase_save()
	g.queue_free()
	for i in 8:await process_frame
	print("TEST ERRORS ",errors)
	quit(errors)
