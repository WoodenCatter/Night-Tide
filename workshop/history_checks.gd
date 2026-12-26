extends "res://workshop/breach_checks.gd"

var h
var s
var history

func control(code:Key,echo:=false):
	var event:=InputEventKey.new()
	event.keycode=code
	event.pressed=true
	event.ctrl_pressed=true
	event.echo=echo
	g._unhandled_input(event)

func run():
	if not "--demo-test" in OS.get_cmdline_user_args():quit(1);return
	shots="--screens" in OS.get_cmdline_user_args()
	g=load("res://demo/night_tide.tscn").instantiate()
	root.add_child(g)
	current_scene=g
	await frames(6)
	g.issue_kit()
	g.receipts.clear()
	s=g.s
	h=g.home
	history=h.history
	s.taught=true
	s.caught=4
	s.clock=2030.
	s.kit[0]=2
	s.kit[2]=2
	s.kit[3]=3
	g.life.sync()
	key(KEY_3)
	await stand(Vector2(-6,5),0.,-18.)
	h.begin(0)
	h.place()
	await stand(Vector2(-2,5),0.,-18.)
	h.place(true)
	check(s.homes.size()==2 and history.past.size()==2 and s.kit[0]==0,"one command per printed room")
	if s.homes.size()!=2:quit(1);return
	var first=s.homes[0].id
	var second=s.homes[1].id
	var next_id=s.next
	check(h.wall_at(s.homes[0],1,s.homes)==3,"second room joined")
	h.begin_tool(2)
	control(KEY_Z)
	check(h.tool<0 and not g.menu.visible and s.homes.size()==1 and s.kit[0]==1 and h.find_id(first).links.is_empty(),"Ctrl+Z during wall targeting refunds exactly one")
	control(KEY_Z,true)
	check(s.homes.size()==1 and history.future.size()==1,"held key cannot repeat")
	control(KEY_Z)
	check(s.homes.is_empty() and s.kit[0]==2,"second press removes first room")
	control(KEY_Y)
	check(s.homes.size()==1 and history.past.size()==1 and history.future.size()==1,"redo one step")
	key(KEY_Z)
	await frames(3)
	check(g.menu.visible and g.menu.mode=="print","plain Z opens catalogue")
	await show("history-catalogue")
	g.menu.inventory.activate("redo")
	check(not g.menu.visible and s.homes.size()==2 and s.next==next_id and h.find_id(second)!=null and h.wall_at(h.find_id(first),1,s.homes)==3,"catalogue restores same IDs and shared opening")
	h.change_wall(second,3,2)
	control(KEY_Z)
	check(h.wall_at(h.find_id(first),1,s.homes)==3,"undo non-owner wall edit")
	var active=g.body.position
	var center:Vector2=(h.find_id(first).p+h.find_id(second).p)*.5
	g.body.position=Vector3(center.x,4.1,center.y)
	control(KEY_Y)
	check(history.future.size()==1 and h.wall_at(h.find_id(first),1,s.homes)==3,"player blocks restoring a wall, redo retained")
	g.body.position=active
	control(KEY_Y)
	check(h.wall_at(h.find_id(first),1,s.homes)==2,"redo after stepping away")
	h.change_wall(second,3,2)
	check(history.past.size()==3,"no-op ignored")
	h.begin(0,first)
	key(KEY_R)
	await stand(Vector2(5,10),0.,-11.)
	h.place()
	var moved:Vector2=h.find_id(first).p
	check(history.past.size()==4 and history.past.back().before.size()==2,"single command for entire building")
	h.undo()
	h.redo()
	check(h.find_id(first).p==moved and h.find_id(second).r==1 and h.syncer.moved==2,"whole building redo reuses both roots")
	h.undo()
	h.undo()
	check(history.future.size()==2,"two edits available to redo")
	h.change_wall(first,1,3)
	check(history.future.size()==2,"unchanged wall preserves redo")
	h.change_wall(first,2,2)
	check(history.future.is_empty() and history.past.size()==3,"successful branch clears redo")
	await stand(Vector2(3,7),0.,-31.)
	h.begin(2)
	h.place()
	var chest=h.first(2)
	if not chest:check(false,"chest placement "+h.why);quit(1);return
	var chest_id:int=chest.id
	chest.stored.append({"kind":0,"cm":24.,"kg":.3})
	control(KEY_Z)
	check(h.chosen==2 and not g.menu.visible and h.find_id(chest_id).stored.size()==1 and s.kit[2]==1,"full chest prevents deletion and keeps preview")
	chest.stored.clear()
	control(KEY_Z)
	check(h.chosen<0 and h.first(2)==null and s.kit[2]==2,"one shortcut cancels preview and undoes placement")
	s.kit[2]+=4
	active=g.body.position
	g.body.position=Vector3(chest.p.x,4.1,chest.p.y)
	h.redo()
	check(h.first(2)==null and history.future.size()==1 and s.kit[2]==6,"blocked redo spends nothing")
	g.body.position=active
	control(KEY_Y)
	check(h.first(2).id==chest_id and s.kit[2]==5,"replay preserves subsequently acquired kits")
	h.begin(2,chest_id)
	h.cycle_finish()
	h.place()
	h.find_id(chest_id).stored.append({"kind":1,"cm":44.,"kg":1.})
	check(not history.past.back().before[chest_id].has("stored"),"edit history stores no cargo")
	h.undo()
	h.redo()
	check(h.first(2).stored.size()==1 and h.first(2).stored[0].cm==44. and h.first(2).finish==1,"later cargo survives color undo and redo")
	h.first(2).stored.clear()
	h.pack(chest_id)
	check(h.first(2)==null and s.kit[2]==6,"pack returns module")
	s.kit[2]=0
	h.undo()
	check(h.first(2)==null and s.kit[2]==0 and history.future.is_empty(),"no module cannot unpack")
	s.kit[2]=6
	h.undo()
	check(h.first(2).finish==1 and s.kit[2]==5,"undo pack restores appearance")
	h.first(2).stored.append({"kind":1,"cm":44.,"kg":1.})
	h.redo()
	check(h.first(2).stored.size()==1 and s.kit[2]==5 and history.future.size()==1,"redo cannot pack a newly filled chest")
	h.first(2).stored.clear()
	h.redo()
	h.begin(3)
	h.place()
	var lamp_id:int=h.first(3).id
	h.first(3).lit=false
	h.refresh_furniture(h.first(3))
	control(KEY_Z)
	control(KEY_Y)
	check(h.first(3).id==lamp_id and not h.first(3).lit and s.kit[3]==2,"lamp switch survives replay")
	h.begin(3,lamp_id)
	h.place()
	control(KEY_Z)
	check(h.first(3)==null,"confirming an unchanged item does not consume undo")
	key(KEY_Z)
	control(KEY_Y)
	check(not g.menu.visible and h.first(3)!=null,"shortcut in print catalogue")
	g.life.raid=1.
	control(KEY_Z)
	check(h.first(3)!=null and history.future.is_empty(),"raid lock")
	g.life.raid=-1.
	h.hit_wall(h.find_id(first),2,5)
	control(KEY_Z)
	check(h.loss(h.find_id(first))==5,"undo does not repair unrelated damage")
	h.destroy_room(h.find_id(second))
	check(history.past.is_empty() and history.future.is_empty(),"destruction clears both stacks")
	var versions:=[]
	for i in 72:
		match i%4:
			0:
				h.begin(3)
				h.place()
				h.cancel()
			1:h.change_wall(first,2,0)
			2:h.pack(h.first(3).id)
			3:h.change_wall(first,2,2)
		versions.append([s.homes.duplicate(true),s.kit.duplicate()])
	check(history.past.size()==history.LIMIT,"bounded history")
	var high_water:int=s.next
	var mismatches:=0
	for i in history.LIMIT:
		control(KEY_Z)
		if [s.homes,s.kit]!=versions[-2-i] or s.next!=high_water:mismatches+=1
	control(KEY_Z)
	check(mismatches==0 and history.future.size()==history.LIMIT and [s.homes,s.kit]==versions[-1-history.LIMIT],"64 undo states, old entries evicted")
	for i in history.LIMIT:
		control(KEY_Y)
		if [s.homes,s.kit]!=versions[versions.size()-history.LIMIT+i] or s.next!=high_water:mismatches+=1
	check(mismatches==0 and history.future.is_empty() and history.past.size()==history.LIMIT,"64 redo states, IDs and stock preserved")
	if "--save-test" in OS.get_cmdline_user_args():
		h.undo()
		g.save_game()
		check(g.restore() and history.past.is_empty() and history.future.is_empty(),"load cannot replay previous session")
		g.erase_save()
	print("TEST ERRORS ",errors)
	quit(errors)
