extends "res://workshop/ui_checks.gd"

func run():
	shots="--screens" in OS.get_cmdline_user_args()
	g=load("res://demo/night_tide.tscn").instantiate()
	root.add_child(g)
	current_scene=g
	if "--small-window" in OS.get_cmdline_user_args():root.content_scale_size=Vector2i(960,540)
	if not g.test_mode:
		quit(1)
		return
	await settle()
	g.issue_kit()
	g.receipts.pending.clear()
	g.close_panel()
	m=g.menu
	s=g.s
	h=g.home
	var f=g.school
	s.taught=true
	s.clock=3450.
	s.caught=8
	s.money=135
	s.last_tide=2
	s.best=[28.6,60.1,0.,0.]
	g.normalize_modules()
	s.supply=[1,8,5,0]
	for a in [[0,Vector2(-6,0)],[1,Vector2(-7,0)],[2,Vector2(-5,0)]]:
		s.homes=h.pieces(a[0],a[1],0,-1)
		s.next+=1
	h.render_all()
	g.life.sync()
	await stand(Vector2(-6,6),0.,-8.)
	tap(KEY_J)
	await settle()
	check(m.mode=="journal" and m.book.is_visible_in_tree(),"J opens journal")
	tap(KEY_LEFT)
	await settle()
	check(m.book.kind==f.FISH.size()-1,"previous wraps")
	m.book.select_kind(f.Eco.LANTERN)
	await settle()
	await picture("notes-night")
	await press_button(m.footer.get_child(0))
	check(s.bait==1 and "基础饵" in m.sub.text and m.footer.get_child(0).disabled,"missing shrimp suggests basic bait")
	s.supply[1]=0
	m.fill()
	await settle()
	check(not m.footer.get_child(0).disabled and "拟饵" in m.footer.get_child(0).text and "轻带" in m.sub.text,"twitchable lure substitutes when no shrimp or worms")
	m.book.select_kind(f.Eco.GLASSWING)
	await settle()
	check("拟饵" in m.footer.get_child(0).text,"glasswing never suggests inedible worms")
	s.supply[2]=0
	m.book.select_kind(f.Eco.SUNBELL)
	await settle()
	check(m.footer.get_child(0).disabled and "缺少" in m.footer.get_child(0).text,"empty bait refused")
	s.supply[1]=8
	s.supply[2]=5
	m.book.select_kind(f.Eco.LANTERN)
	await settle()
	mouse(MOUSE_BUTTON_LEFT,m.book.get_global_transform()*m.book.row_area(2).get_center())
	await settle()
	check(m.book.kind==2,"click selects species")
	await press_button(m.footer.get_child(0))
	check(s.bait==2 and s.supply[2]==5,"change bait without consuming")
	await press_button(m.footer.get_child(-1))
	check(s.tracked==2 and not m.visible and g.hint_target()[1]=="北侧潮池","mark habitat")
	tap(KEY_M)
	await settle()
	check(g.in_map and "藻背鱼" in g.pins[4].text,"map shows species")
	await picture("notes-map")
	tap(KEY_M)
	await wait(4)
	g.message_timer=0.
	await picture("notes-waypoint")
	tap(KEY_J)
	await settle()
	check(m.book.kind==2,"recall tracked")
	tap(KEY_M)
	check(g.in_map and not m.visible,"map from journal")
	tap(KEY_J)
	await settle()
	check(not g.in_map and m.visible and m.mode=="journal","journal from map")
	await press_button(m.footer.get_child(-1))
	check(s.tracked==-1 and not m.visible,"cancel marker")
	tap(KEY_1)
	for i in 4:
		s.bait=i
		s.clock=3450. if i!=3 else 4050.
		s.last_tide=3 if i==3 else 2
		var origin:Vector2=g.LOCATIONS[f.SPOTS[i]][0]
		await stand(origin,0.,0.)
		var q:Vector2=[Vector2(-35,9),Vector2(-56,-4),Vector2(-12,-32),Vector2(-43,9)][i]
		g.eyes.look_at(Vector3(q.x,0.,q.y))
		f.aim_water()
		check(f.castable and f.aim_advice(i)=="钓点合适","cast from landmark "+str(i)+" "+str(f.aim)+" "+f.aim_advice(i))
	s.clock=3450.
	s.last_tide=2
	s.tracked=2
	s.bait=2
	g.life.sync()
	await stand(Vector2(-7,-28),0.,0.)
	g.eyes.look_at(Vector3(-12,0,-32))
	f.press()
	f.step(.34)
	g.update_ui()
	check(f.aim_advice(2)=="钓点合适","charge matches preferred location")
	await picture("notes-cast")
	f.release_cast()
	check(f.state==f.WAITING and f.chosen==2,"real bait and target agree")
	f.length_cm=46.8
	f.weight_kg=1.22
	f.landed()
	check(s.tracked==-1 and s.records[2].kg==1.22 and f.landing.matched,"landed clears target and records")
	await wait(20)
	await picture("notes-caught")
	tap(KEY_J)
	await settle()
	check(m.book.kind==2,"new catch opens its page")
	await wait(24)
	await picture("notes-record")
	tap(KEY_J)
	s.bag.clear()
	var copy:Dictionary=s.records[2].duplicate()
	f.length_cm=36.4
	f.weight_kg=.61
	f.landed()
	check(s.records[2]==copy,"smaller fish preserves best after sale")
	s.tracked=3
	g.save_game()
	if "--save-test" in OS.get_cmdline_user_args():
		s.records[2]={}
		s.tracked=-1
		check(g.restore() and s.records[2]==copy and s.tracked==3,"journal save and restore")
	s.clock=3450.
	s.bait=3
	check(f.aim_advice(3)=="时段不符","time guidance")
	s.bait=0
	check(f.aim_advice(2)=="需要换饵","bait guidance")
	s.tracked=-1
	s.bag=[sample(0,true),sample(1),sample(3),sample(2)]
	for i in 13:
		var item=sample(i%4,i==3)
		item.cm+=i*.6
		item.kg+=i*.02
		s.bag.append(item)
	var original:Array=s.bag.duplicate(true)
	tap(KEY_TAB)
	await click_ui(Vector2(433,119))
	await click_ui(Vector2(361,530))
	await settle()
	var ui=m.inventory
	check(ui.sorting==1 and is_equal_approx(s.bag[ui.items[0].id].cm,61.2) and original==s.bag,"size sort leaves bag intact")
	await picture("notes-fish")
	await click_ui(Vector2(915,530))
	check(s.bag[13].locked and s.bag[0].locked,"lock acts on actual fish")
	tap(KEY_J)
	await settle()
	check(m.book.kind==1 and m.mode=="journal","bag opens selected entry")
	await press_button(m.top_actions.get_child(-1))
	check(m.mode=="bag" and ui.category==1 and ui.sorting==1,"return preserves fish list")
	await click_ui(Vector2(361,530))
	await settle()
	check(ui.sorting==2 and ui.items[0].id==13,"weight sort")
	await click_ui(Vector2(361,530))
	await settle()
	check(ui.sorting==3 and ui.items[0].id==1,"stable price sort")
	tap(KEY_ESCAPE)
	var chest=h.first(2)
	for i in 25:chest.stored.append(sample(i%4,i==1))
	m.open("store",chest.id)
	await settle()
	await picture("notes-chest")
	await press_button(m.footer.get_child(-1))
	check(chest.stored.size()==30 and s.bag.size()==12 and s.bag[0].locked,"batch respects chest capacity")
	await press_button(m.top_actions.get_child(-1))
	await press_button(m.footer.get_child(-1))
	check(s.bag.size()==24 and chest.stored.size()==18 and chest.stored[0].locked,"batch respects bag capacity")
	check(s.bag.filter(func(it):return it.locked).size()==3,"locked catches stay")
	if "--save-test" in OS.get_cmdline_user_args():g.erase_save()
	print("TEST ERRORS ",errors)
	quit(errors)
