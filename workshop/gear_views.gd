extends "res://workshop/story_views.gd"

func run():
	var flags:=OS.get_cmdline_user_args()
	if not "--demo-test" in flags or not "--save-test" in flags:quit(1);return
	shots=DisplayServer.get_name()!="headless"
	g=load("res://demo/night_tide.tscn").instantiate()
	root.add_child(g)
	current_scene=g
	await wait(4)
	g.issue_kit()
	g.close_panel()
	g.receipts.clear()
	g.set_process(false)
	var s=g.s
	var m=g.menu
	s.caught=30
	s.taught=true
	s.salvaged=true
	s.money=3412
	s.remnants=[3,2,1]
	s.market_seed=60
	s.rod=true
	s.rod_tier=3
	s.laser_tier=3
	s.homes=g.home.pieces(0,Vector2(-6,0),0,-1)
	s.next+=1
	s.homes=g.home.pieces(1,Vector2(-7,0),0,-1)
	s.next+=1
	g.home.render_all()
	s.clock=1840.
	g.life.sync()
	g.life.carrier.position.y=5.64
	m.open("trade")
	await wait(3)
	m.scroll.scroll_vertical=1000
	m.act("tackle",4)
	check(m.pending!=null,"confirmation before rod purchase")
	await frame("shop")
	m.act("tackle",4)
	check(s.rod_tier==4 and s.money==1212,"buy rod")
	m.act("shop_tab",1)
	await frame("cabin")
	g.close_panel()
	s.clock=2100.
	s.money=2360
	g.life.sync()
	m.open("outfitter")
	g.rover.stock.assign([5,1,2,3,8])
	m.fill()
	await wait(3)
	check(m.list.get_child_count()==7 and m.list.get_combined_minimum_size().y<=m.scroll.size.y,"seven full merchant rows")
	check(m.list.get_combined_minimum_size().x<=m.WIDTH,"merchant width")
	for i in g.rover.stock:
		var b:Button=m.offers["outfit"+str(i)]
		check(b.text=="购买" and b.get_parent().get_child(-2).text=="%d CR"%g.rover.STOCK[i][2],"fixed quote "+str(i))
	m.act("tune",4)
	check(m.pending!=null,"confirmation before emitter purchase")
	await frame("rover")
	m.act("tune",4)
	check(s.laser_tier==4 and s.money==210,"buy emitter")
	m.open("trade")
	check(m.list.get_theme_constant("separation")==8,"merchant spacing does not leak to supply")
	m.open("bag")
	var inv=m.inventory
	inv.activate("tab3")
	inv.activate("cell0")
	await frame("rod")
	inv.activate("cell1")
	await frame("laser")
	inv.activate("tab4")
	for j in inv.items.size():
		if inv.items[j].key=="scale1":
			inv.activate("cell"+str(j))
			break
	await frame("craft")
	inv.activate("use")
	check(s.remnants==[3,1,1],"use one regional component")
	await frame("crafted")
	g.close_panel()
	s.mods=[true,true,true]
	g.hands.mount_mods()
	g.receipts.clear()
	await stand(Vector2(-31,9),90.,-8.)
	g.hands.equip(2,false)
	g.hands.animate(.3)
	g.message_timer=0.
	await frame("emitter")
	g.erase_save()
	# Leave the scene before shutting down the audio server, including when
	# a fast GPU completes this whole sequence during the merchant's call.
	g.rover.caller.stop()
	g.queue_free()
	for i in 32:await process_frame
	print("TEST ERRORS ",errors)
	quit(errors)
