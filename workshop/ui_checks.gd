extends "res://workshop/layout_checks.gd"

var m
var s
var h

func settle():
	for i in 5:await process_frame

func snap_page(page:String,shot:String,id:=-1):
	m.open(page,id)
	await settle()
	check(m.shell.position==m.inventory.position and m.shell.scale==m.inventory.scale,shot+" frame")
	if m.shell.visible:
		check(m.shell.size==m.Frame.PANEL and m.list.size.x==m.WIDTH and m.close_button.get_rect()==m.Frame.CLOSE,shot+" width & close")
		check(m.footer.size.x==372 and m.top_actions.size.x==432 and m.sub.get_minimum_size().x<=m.sub.size.x,shot+" actions fit")
	await picture(shot)

func press_button(b:Button):
	mouse(MOUSE_BUTTON_LEFT,b.get_global_rect().get_center())
	await settle()

func sample(kind:int,locked:=false):
	return {"kind":kind,"cm":[26.1,55.8,39.6,34.5][kind],"kg":[.26,1.78,.72,.43][kind],"locked":locked,"day":2,"bait":1}

func run():
	shots="--screens" in OS.get_cmdline_user_args()
	g=load("res://demo/night_tide.tscn").instantiate()
	root.add_child(g)
	current_scene=g
	if "--small-window" in OS.get_cmdline_user_args():root.content_scale_size=Vector2i(960,540)
	if not g.test_mode:
		quit(1)
		return
	await wait(5)
	m=g.menu
	h=g.home
	s=g.s
	check(not m.visible,"start directly on island")
	g.issue_kit()
	await stand(Vector2(-6,6),-12.,-11.)
	s.taught=true
	s.claim=0
	s.clock=1855.
	s.caught=14
	s.money=286
	s.food=46.
	s.best=[27.5,55.8,39.6,0.]
	s.alarm=2100.
	for i in [0,1,2,3,0,2,1,1]:
		s.bag.append(sample(i,i==7))
	for a in [[0,Vector2(-6,0),1],[0,Vector2(-2,0),0],[0,Vector2(-6,-4),2],[1,Vector2(-7,0),0],[4,Vector2(4,1),0],[6,Vector2(2,1),0],[5,Vector2(4,-1),0],[2,Vector2(2,-1),0]]:
		s.homes=h.pieces(a[0],a[1],a[2],-1)
		s.next+=1
	check(h.validate(s.homes,-1,g.xy())=="","valid test plot "+h.validate(s.homes,-1,g.xy()))
	h.first(5).stored=[sample(1,true),sample(2)]
	h.first(2).stored=[sample(3)]
	h.render_all()
	g.life.sync()
	await wait(5)
	await snap_page("store","bait-maker",6)
	var col=m.list.get_child(0).get_child(0)
	var aligned:=true
	for card in m.list.get_children().slice(1):
		var boxes=card.get_child(0)
		for i in col.get_child_count():
			var ref=col.get_child(i).get_global_rect()
			var r=boxes.get_child(i).get_global_rect()
			if not (is_equal_approx(r.position.x,ref.position.x) and is_equal_approx(r.size.x,ref.size.x)):aligned=false
	check(aligned,"columns align across species")
	check(not m.scroll.get_v_scroll_bar().visible and m.list.size.y<=m.scroll.size.y,"five complete fish rows")
	var old_bait:int=s.supply[1]
	await press_button(m.list.get_child(1).get_child(0).get_child(-1))
	check(s.supply[1]==old_bait+8 and s.bag.size()==7 and "基础饵 × 8" in m.sub.text,"click bait recipe")
	await snap_page("store","grill",5)
	await press_button(m.list.get_child(1).get_child(0).get_child(-1))
	check(g.hands.consuming==7 and s.bag.size()==7 and not m.visible,"grill starts eating before removing fish")
	await wait(96)
	check(ceili(s.food)==91 and s.bag.size()==6,"click grill")
	await snap_page("store","aquarium",7)
	await press_button(m.list.get_child(2).get_child(0).get_child(-1))
	check(s.bag.size()==7 and s.bag[-1].locked,"withdraw locked fish")
	await snap_page("store","chest",8)
	await snap_page("print","fabrication-grid")
	for i in 5:
		var zone=m.inventory.zones["tool%d"%m.inventory.ORDER_TOOLS[i]]
		var module=m.inventory.zones["cell%d"%i]
		check(zone.size==module.size and zone.position.x==module.position.x,"tool matches module column "+str(i))
	g.close_panel()
	h.change_wall(1,1,3)
	check(h.wall_at(h.first(0),1,s.homes)==3,"north linked after cabin rotated")
	h.change_wall(1,0,2)
	check(h.wall_at(h.first(0),0,s.homes)==2,"east window after cabin rotated")
	h.hit_wall(h.first(0),0,10)
	h.repair(h.first(0))
	check(not h.first(0).scratched,"repair")
	await snap_page("sleep","rest",4)
	await snap_page("journal","guide")
	check(s.best.slice(0,3)==[27.5,55.8,39.6] and s.best.count(0.)==g.school.FISH.size()-3,"journal pads legacy four-species list")
	await snap_page("trade","shop")
	check(m.list.get_child(4).get_rect().end.y==m.scroll.size.y,"five rows in view")
	var balance:int=s.money
	var count:int=s.supply[1]
	var buy:Button=m.list.get_child(1).get_child(0).get_child(-1)
	await press_button(buy)
	check(buy.text=="确认购买" and s.money==balance and s.supply[1]==count,"physical click changes label only")
	await picture("confirm-supply")
	await press_button(buy)
	check(s.money==balance-1 and s.supply[1]==count+10,"second click buys one bundle")
	await press_button(m.list.get_child(1).get_child(0).get_child(-1))
	await press_button(m.top_actions.get_child(-1))
	check(m.shop_tab==1 and m.pending==null and s.money==balance-1,"supplier tabs cancel pending purchase")
	await press_button(m.list.get_child(0).get_child(0).get_child(-1))
	check(s.claim==g.day(),"claim supplies")
	await snap_page("sell","market")
	await snap_page("pause","pause")
	check(m.shell.visible,"pause panel visible")
	check(m.footer.get_child(-1).text=="保存并返回主界面","pause returns to title without resetting")
	await press_button(m.close_button)
	check(not m.visible,"close action")
	await snap_page("bag","cargo")
	await snap_page("print","catalog")
	for i in 23:s.bag.append(sample(i%4))
	s.capacity=32
	m.open("store",6)
	await settle()
	m.scroll.scroll_vertical=9999
	await settle()
	check(m.scroll.scroll_vertical>0 and m.list.get_child(-1).get_global_rect().end.y<=m.scroll.get_global_rect().end.y+.5,"scroll to final recipe")
	s.bag=[]
	await snap_page("store","empty",6)
	print("TEST ERRORS ",errors)
	quit(errors)
