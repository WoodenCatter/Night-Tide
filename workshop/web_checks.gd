extends "res://workshop/feeding_checks.gd"

func point(at:Vector2,button:=0):
	var screen:Vector2=m.book.get_global_transform()*at
	var move:=InputEventMouseMotion.new()
	move.position=screen
	move.global_position=screen
	root.push_input(move,true)
	await wait(2)
	if not button:return
	for state in [true,false]:
		var click:=InputEventMouseButton.new()
		click.button_index=button
		click.position=screen
		click.global_position=screen
		click.pressed=state
		root.push_input(click,true)
		await wait(2)

func run():
	await prepare()
	m.open("journal")
	m.book.select_kind(19)
	await settle()
	await press_button(m.top_actions.get_child(-2))
	check(m.book.web,"journal header opens food web")
	var book=m.book
	var stock=s.supply.duplicate()
	s.bait=0
	var held:int=s.bait
	check(book.species_at(3)==19 and book.species_at(2)==12,"apex predator focus")
	check("9.84%" in book.passage_label(3),"anchor local rate")
	await point(Vector2(610,192))
	check(book.node_hover==1 and "钩足虾" in m.sub.text,"hover prey")
	await picture("web-branch")
	await point(Vector2(610,192),MOUSE_BUTTON_LEFT)
	check(book.kind==15 and book.web,"follow prey")
	await point(Vector2(1010,192),MOUSE_BUTTON_LEFT)
	check(book.kind==13 and book.web_stack.size()==2,"follow other predator")
	await point(Vector2(720,235),MOUSE_BUTTON_RIGHT)
	check(book.kind==15,"back one step")
	await point(Vector2(720,235),MOUSE_BUTTON_RIGHT)
	check(book.kind==19 and book.web_stack.is_empty(),"return to start")
	var strip:Vector2=book.bait_rect(5).get_center()
	await point(strip)
	check("砾颚鱼" in m.sub.text,"stock recipe hint")
	await picture("web-recipe")
	await point(strip,MOUSE_BUTTON_RIGHT)
	check(book.kind==16,"open bait source")
	await point(Vector2(610,192),MOUSE_BUTTON_LEFT)
	check(book.kind==14 and "27.30%" in book.passage_label(2),"trace back to filter feeder")
	await picture("web-source")
	check(s.supply==stock and held==s.bait,"navigation never spends or equips bait")
	book.select_kind(7)
	check(book.web_stack.is_empty() and "8.16%" in book.passage_label(1) and "28.80%" in book.passage_label(2),"manual selection and lineage rates")
	await point(book.bait_rect(1).get_center(),MOUSE_BUTTON_LEFT)
	check(s.bait==1 and book.web,"viewport can equip field bait")
	await settle()
	var back=m.top_actions.get_child(-2)
	var inside:Vector2=book.get_global_transform().affine_inverse()*back.get_global_rect().get_center()
	await point(inside)
	await point(inside,MOUSE_BUTTON_LEFT)
	await settle()
	check(not book.web,"journal header returns to map")
	await point(book.PORT_MARKS[2],MOUSE_BUTTON_LEFT)
	check(g.sea.state.waypoint==2,"viewport can mark alternate island")
	await point(book.PORT_MARKS[2],MOUSE_BUTTON_LEFT)
	check(g.sea.state.waypoint<0,"viewport can clear alternate island")
	m.act("web")
	for k in rod.FISH.size():
		book.select_kind(k)
		var present:=false
		var consistent:=true
		for j in 4:
			var other:int=book.species_at(j)
			if k==other:present=true
			if other>=0 and rod.Eco.ICONS[k][j]!="fish"+str(other):consistent=false
		check(present and consistent,"food web icons "+str(k))
	await settle()
	g.close_panel()
	await settle()
	if "--save-test" in OS.get_cmdline_user_args():g.erase_save()
	print("TEST ERRORS ",errors)
	quit(errors)
