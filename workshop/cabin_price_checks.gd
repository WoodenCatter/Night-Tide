extends "res://workshop/breach_checks.gd"

func run():
	var flags:=OS.get_cmdline_user_args()
	if not "--demo-test" in flags or not "--save-test" in flags:quit(1);return
	g=load("res://demo/night_tide.tscn").instantiate()
	root.add_child(g)
	current_scene=g
	await frames(5)
	g.issue_kit()
	var s=g.s
	var h=g.home
	var menu=g.menu
	s.taught=true
	s.clock=1850.
	s.money=29
	g.life.sync()
	menu.open("trade")
	menu.act("shop_tab",1)
	check(s.kit[0]==1 and h.module_price(0)==30,"free starter and first expansion")
	menu.act("module",0)
	menu.act("module",0)
	check(s.kit[0]==1 and s.money==29,"insufficient balance")
	s.money=1000
	for price in [30,40,50,65,80,100,120,135,150,150]:
		var amount:int=s.money
		var count:int=s.kit[0]
		var row=menu.offers["module0"].get_parent()
		check(row.get_child(-2).text=="%d CR"%price,"quoted %d"%price)
		menu.act("module",0)
		check(s.money==amount and s.kit[0]==count,"first click only confirms")
		menu.act("module",0)
		check(s.money==amount-price and s.kit[0]==count+1,"charged %d"%price)
	check(s.money==80 and h.module_price(2)==4,"cap and fixed furniture price")
	g.close_panel()
	s.kit[0]=1
	add_part(0,Vector2(-6,0))
	add_part(2,Vector2(0,0))
	h.render_all()
	check(h.module_price(0)==40,"placed cabin plus stored cabin, exclude furniture")
	h.pack(h.first(0).id)
	check(s.kit[0]==2 and h.module_price(0)==40,"packing cannot reset price")
	h.replay(false)
	check(s.kit[0]==1 and h.first(0)!=null and h.module_price(0)==40,"undo keeps price")
	check(g.save_game(),"save mixed ownership")
	s.kit[0]=7
	check(g.restore() and h.module_price(0)==40,"derive count on restore")
	h.destroy_room(h.first(0))
	check(h.module_price(0)==30,"destroyed cabin no longer counts")
	s.kit[0]=0
	check(h.module_price(0)==30,"replacement after losing last cabin")
	g.erase_save()
	print("TEST ERRORS ",errors)
	quit(errors)
