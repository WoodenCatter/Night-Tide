extends "res://workshop/ui_checks.gd"

var picker

func press_button(b:Button):
	var motion:=InputEventMouseMotion.new()
	motion.position=b.get_global_rect().get_center()
	root.push_input(motion,true)
	await process_frame
	await super.press_button(b)

func tap_at(p:Vector2):
	mouse(MOUSE_BUTTON_LEFT,picker.get_global_transform()*p)
	await settle()

func sweep(a:int,b:int):
	var start:Vector2=picker.get_global_transform()*picker.slot(a).get_center()
	var end:Vector2=picker.get_global_transform()*picker.slot(b).get_center()
	for down in [true,false]:
		var e:=InputEventMouseButton.new()
		e.button_index=MOUSE_BUTTON_LEFT
		e.position=start if down else end
		e.pressed=down
		e.button_mask=MOUSE_BUTTON_MASK_LEFT if down else 0
		root.push_input(e,true)
		if down:
			var motion:=InputEventMouseMotion.new()
			motion.position=end
			motion.relative=end-start
			motion.button_mask=MOUSE_BUTTON_MASK_LEFT
			root.push_input(motion,true)
	await settle()

func run():
	shots="--screens" in OS.get_cmdline_user_args()
	g=load("res://demo/night_tide.tscn").instantiate()
	root.add_child(g)
	current_scene=g
	if not g.test_mode:
		quit(1)
		return
	if "--small-window" in OS.get_cmdline_user_args():root.content_scale_size=Vector2i(960,540)
	await settle()
	g.issue_kit()
	g.receipts.pending.clear()
	g.close_panel()
	m=g.menu
	h=g.home
	s=g.s
	picker=m.picker
	s.taught=true
	s.caught=20
	s.clock=1850.
	s.money=163
	s.supply=[1,16,4,2]
	s.best=[25.2,67.7,42.4,32.1]
	for a in [[2,Vector2(-5,0)],[6,Vector2(-3,0)]]:
		s.homes=h.pieces(a[0],a[1],0,-1)
		s.next+=1
	h.render_all()
	g.life.sync()
	await stand(Vector2(-7,6),-25.,-12.)
	var test_f=sample(1)
	for data in [[1.99,15],[2.,17],[2.49,17],[2.50,19],[3.99,23],[4.,25],[6.,25]]:
		test_f.kg=data[0]
		check(g.school.price(test_f)==data[1],"echo quote "+str(data[0]))
	test_f.kind=0
	check(g.school.price(test_f)==2,"native fish remain inexpensive")
	for k in [1,0,2,1,1,0,3,1,2,0,0,3,1,2,0,1,0,3]:
		var i:int=s.bag.size()
		var f=sample(k,i in [4,9])
		if i in [0,1,2,3,7,11,12,14,15,16,17]:
			var factor:=.8+.035*i
			f.cm=snappedf(f.cm*factor,.1)
			f.kg=snappedf(f.kg*factor*factor*factor,.01)
		s.bag.append(f)
	var original:Array=s.bag.duplicate()
	m.open("trade")
	await settle()
	await press_button(m.footer.get_child(-1))
	check(picker.visible and picker.selected.size()==16 and s.money==163 and s.bag.size()==18,"preview all without sale")
	check(not picker.selected.has(4) and not picker.selected.has(9),"locks excluded")
	await press_button(m.top_actions.get_child(-1))
	check(picker.selected.is_empty() and picker.confirm.disabled,"clear disables confirmation")
	await sweep(0,7)
	check(picker.selected.size()==7 and not picker.selected.has(4),"fast drag selects intervening catches")
	await sweep(7,0)
	check(picker.selected.is_empty(),"reverse drag removes selection")
	await tap_at(picker.group_rect(1).get_center())
	check(picker.selected.size()==5 and picker.counts[1]==5,"select only echo fish")
	var quoted:int=picker.income
	await picture("sort-sell")
	await press_button(m.footer.get_child(0))
	check(m.mode=="trade" and s.bag==original and s.money==163,"cancel leaves inventory alone")
	await press_button(m.footer.get_child(0))
	await tap_at(picker.group_rect(1).get_center())
	await press_button(picker.confirm)
	check(m.mode=="trade" and s.money==163+quoted and s.bag.size()==13,"selected sale settles quote once")
	check(s.bag.filter(func(f):return f.kind==1).size()==1 and is_same(original[4],s.bag[2]),"locked echo retained")
	m.open("store",h.first(6).id)
	await settle()
	await press_button(m.footer.get_child(0))
	check(picker.job=="bait" and picker.limit==11,"eligible bait only")
	await tap_at(picker.group_rect(1).get_center())
	await tap_at(picker.group_rect(2).get_center())
	await tap_at(picker.slot(0).get_center())
	await picture("sort-bait")
	await settle()
	check(picker.yield_by_bait==[0,8,15,9,0,0],"mixed recipe preview")
	await press_button(picker.confirm)
	check(s.bag.size()==6 and s.supply==[1,24,19,11,0,0],"mixed recipe inventory")
	check(is_same(s.bag[0],original[4]) and is_same(s.bag[1],original[5]),"survivor order and identity")
	var chest=h.first(2)
	for i in 28:chest.stored.append(sample(i%4,i==1))
	m.open("store",chest.id)
	await settle()
	await press_button(m.footer.get_child(0))
	check(picker.job=="put" and picker.limit==2,"deposit respects remaining space")
	await tap_at(picker.slot(3).get_center())
	await tap_at(picker.slot(4).get_center())
	await tap_at(picker.slot(1).get_center())
	check(picker.selected.size()==2 and not picker.selected.has(1),"full selection cannot overflow")
	await picture("sort-transfer")
	await settle()
	await press_button(picker.confirm)
	check(s.bag.size()==4 and chest.stored.size()==30 and is_same(chest.stored[28],original[10]) and is_same(s.bag[1],original[5]),"identical fish distinguished")
	await press_button(m.top_actions.get_child(-1))
	await press_button(m.footer.get_child(0))
	await press_button(m.top_actions.get_child(1))
	check(picker.job=="take" and picker.selected.size()==20 and not picker.selected.has(1),"take fits bag and skips lock")
	await press_button(picker.confirm)
	check(s.bag.size()==24 and chest.stored.size()==10 and chest.stored[0].locked,"withdrawal completed")
	s.capacity=32
	for i in 8:s.bag.append(sample(1))
	m.open("sell")
	await settle()
	await tap_at(picker.slot(31).get_center())
	check(picker.selected.has(31) and picker.slot(31).end==Vector2(1136,552),"expanded bag last cell")
	s.bag[31].locked=true
	var before:int=s.money
	await press_button(picker.confirm)
	check(s.money==before and s.bag.size()==32,"late lock rejected")
	for f in s.bag:f.locked=true
	m.open("sell")
	await settle()
	check(picker.limit==0 and picker.confirm.disabled,"all locked")
	s.bag=[]
	m.open("sell")
	await settle()
	check(picker.limit==0 and picker.confirm.disabled,"empty bag")
	if "--save-test" in OS.get_cmdline_user_args():g.erase_save()
	print("TEST ERRORS ",errors)
	quit(errors)
