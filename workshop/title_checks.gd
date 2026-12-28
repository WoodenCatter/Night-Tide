extends SceneTree

const Slots=preload("res://demo/save_slots.gd")
var errors:=0
var slots=Slots.new()

func _initialize():
	call_deferred("run")

func check(ok:bool,what:String):
	if not ok:errors+=1
	print("OK " if ok else "FAIL ",what)

func click(p:Vector2):
	for i in 3:await process_frame
	p=current_scene.canvas.get_global_transform()*p
	for down in [true,false]:
		var e:=InputEventMouseButton.new()
		e.position=p
		e.global_position=p
		e.pressed=down
		e.button_index=MOUSE_BUTTON_LEFT
		root.push_input(e,true)
	await process_frame

func next_page():
	for i in 5:await process_frame
	return current_scene

func run():
	var flags:=OS.get_cmdline_user_args()
	if not "--demo-test" in flags or not "--save-test" in flags or slots.legacy==Slots.LEGACY:
		quit(1)
		return
	if not slots.entries().is_empty():
		print("Use an empty test folder")
		quit(1)
		return
	root.content_scale_size=Vector2i(1440,810)
	change_scene_to_file(Slots.TITLE)
	var menu=await next_page()
	await click(Vector2(220,465))
	check(menu.canvas.get_child(-1).text=="新游戏","empty library")
	await click(Vector2(720,482))
	for i in 2:
		var help:=Vector2(668+570*i,220)
		await click(help)
		check(menu.hints[i].visible and menu.mode==-1,"help stays on mode card")
		await click(help)
		check(not menu.hints[i].visible and menu.mode==-1,"help toggles off")
	await click(Vector2(900,350))
	for i in 7:await process_frame
	check(menu.cards[1].position.x>0. and menu.cards[1].position.x<570.,"combat card slides left")
	menu.leave_setup()
	await menu.motion.finished
	check(menu.mode==-1 and menu.cards[1].position.x==570. and not menu.form.visible,"reverse while sliding")
	await click(Vector2(300,350))
	await menu.motion.finished
	check(menu.peace.visible and not menu.cards[1].visible,"peace available for leisure")
	await click(Vector2(833,500))
	menu.name_field.text="海边"
	menu.seed_field.text="567"
	await click(Vector2(1190,100))
	await menu.motion.finished
	check(menu.mode==-1 and menu.cards[1].visible and menu.calm,"return from leisure")
	await click(Vector2(903,350))
	await menu.motion.finished
	check(menu.mode==1 and not menu.peace.visible and menu.cards[1].position.x==0. and menu.form.position.x==570.,"combat setup without peace")
	check(menu.name_field.text=="海边" and menu.seed_field.text=="567","form survives mode change")
	if not menu.name_field:quit(1);return
	menu.seed_field.text="xyz"
	await click(Vector2(868,628))
	check(not menu.notice.text.is_empty() and slots.entries().is_empty(),"invalid seed blocked")
	menu.seed_field.text="87654321"
	menu.name_field.text="同名 / 甲"
	await click(Vector2(868,628))
	var game=await next_page()
	if game==null or not game.has_method("save_game"):
		check(false,"enter game")
		quit(1)
		return
	var first:String=game.save_file
	check(game.s.mode==1 and not game.s.calm and game.s.market_seed==87654321 and not game.s.issued,"combat cannot inherit leisure peace")
	game.menu.open("pause")
	check(not game.menu.list.get_children().any(func(n):return n is Button and "和平" in n.text),"no peace button for combat")
	game.menu.act("calm")
	check(not game.s.calm,"combat rejects peace action")
	game.s.clock=2520.
	game.s.taught=true
	game.s.money=159
	game.life.begin_raid()
	game.life.patrol(10.02)
	check(game.life.rules.strikes==0 and game.life.pending_landings.size()==2,"campaign combat stagger")
	var queue=game.life.pending_landings.duplicate()
	game.menu.act("title")
	menu=await next_page()
	var old_combat:=Slots.read(first)
	old_combat.calm=true
	check(Slots.write(first,old_combat) and not slots.entries()[0].calm,"old peaceful combat slot normalized")
	menu.library()
	await click(Vector2(466,280))
	game=await next_page()
	check(game.life.pending_landings==queue and game.life.foes.size()==1 and game.s.money==159,"resume between two landings")
	game.set_process(false)
	game.life.patrol(2.6)
	check(game.life.foes.size()==3 and game.life.pending_landings.is_empty(),"queued arrivals delivered once")
	game.menu.open("pause")
	game.menu.act("calm")
	check(game.life.raid>=0. and not game.s.calm,"cannot skip combat raid")
	game.life.finish(false)
	game.menu.act("practice")
	game=await next_page()
	var original:=FileAccess.get_file_as_bytes(first)
	game.s.money=2000
	check(game.practice and not game.save_game() and FileAccess.get_file_as_bytes(first)==original,"practice isolated")
	game.switch_practice()
	game=await next_page()
	check(game.save_file==first and game.s.money==159 and game.s.mode==1,"practice returns to correct slot")
	game.menu.open("pause")
	game.menu.act("trial",3)
	check(game.trial.active and not game.save_game(),"temporary battle cannot save")
	game.trial.stop(game)
	game.return_to_title()
	menu=await next_page()
	menu.new_game()
	await click(Vector2(300,350))
	await menu.motion.finished
	check(menu.name_field.text=="新游戏" and menu.seed_field.text.is_valid_int(),"initial defaults")
	await click(Vector2(833,500))
	menu.name_field.text="同名 / 甲"
	menu.seed_field.text="0"
	menu.create_slot()
	game=await next_page()
	var second:String=game.save_file
	check(first!=second and game.s.mode==0 and game.s.market_seed==0 and game.s.calm and game.s.money==6,"same display name, independent leisure progress")
	game.menu.open("pause")
	game.menu.act("calm")
	check(not game.s.calm,"leisure can disable peace")
	game.s.clock=2520.
	game.life.begin_raid()
	game.menu.act("calm")
	check(game.life.raid<0. and game.s.calm,"peace ends leisure raid")
	game.return_to_title()
	menu=await next_page()
	menu.library()
	var rows:=slots.entries()
	var idx:=0 if rows[0].path==second else 1
	await click(Vector2(1185,285+88*idx))
	menu.name_field.text="一尾鱼"
	await click(Vector2(1150,282))
	check(Slots.read(second).slot_name=="一尾鱼" and Slots.read(first).money==159,"rename one slot only")
	menu.details(slots.entries()[idx])
	menu.confirm_delete()
	menu.back.call()
	check(Slots.exists(second),"cancel delete")
	menu.confirm_delete()
	await click(Vector2(850,495))
	check(not Slots.exists(second) and Slots.exists(first) and slots.entries().size()==1,"delete only selected slot and its backup")
	var legacy=Slots.initial_state()
	legacy.money=87
	legacy.calm=true
	legacy.market_seed=279
	legacy.records.resize(4)
	var old:=FileAccess.open(slots.legacy+".bak",FileAccess.WRITE)
	old.store_var(legacy)
	old.close()
	var bad:=FileAccess.open(slots.legacy,FileAccess.WRITE)
	for ship in [{"tier":9},{"hp":NAN},{"afloat":true,"tier":0},{"p":Vector2(INF,0)},{"yaw":"bad"},{"tier":1,"port":null}]:
		var broken:=legacy.duplicate()
		broken.voyage=ship
		broken.money=0
		bad.store_var(broken)
		bad.close()
		check(Slots.read_file(slots.legacy).is_empty() and Slots.read(slots.legacy).get("money")==87,"invalid voyage uses backup "+str(ship))
		bad=FileAccess.open(slots.legacy,FileAccess.WRITE)
	check(Slots.valid_voyage({"tier":1,"hp":70}) and Slots.valid_voyage({}),"old boat defaults accepted")
	bad.store_string("truncated")
	bad.close()
	var row=slots.entries().filter(func(r):return r.path==slots.legacy)[0]
	check(row.recovered and row.mode==0 and row.seed==279,"legacy backup detected")
	menu.resume_game(row)
	game=await next_page()
	check(game.s.money==87 and game.s.calm and game.s.issued and game.s.mode==0 and game.s.records.size()==20,"legacy migration preserves progress")
	game.s.money=88
	check(game.save_game() and Slots.read(slots.legacy).money==88 and Slots.read(slots.legacy+".bak").money==87,"recovery keeps last good backup")
	game.active=false
	var interrupted:=slots.allocate()
	var tmp:=FileAccess.open(interrupted+".tmp",FileAccess.WRITE)
	tmp.store_var(legacy)
	tmp.close()
	var invalid:=legacy.duplicate()
	invalid.mode=7
	check(not Slots.write(interrupted,invalid) and Slots.read(interrupted).money==87,"failed write preserves recovered temporary file")
	Slots.erase(interrupted)
	for p in [first,second,slots.legacy]:Slots.erase(p)
	check(slots.entries().is_empty(),"no orphan slots")
	print("TEST ERRORS ",errors)
	quit(errors)
