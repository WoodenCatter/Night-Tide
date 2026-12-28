extends "res://island/twinfin.gd"

const Slots=preload("res://demo/save_slots.gd")
var save_file:=""
const Home=preload("res://demo/home.gd")
const School=preload("res://demo/school.gd")
const Life=preload("res://demo/life.gd")
const Menu=preload("res://demo/panel.gd")
var seat=preload("res://demo/seat.gd").new()
var hands=preload("res://demo/hands.gd").new()
var belt=preload("res://demo/field_hud.gd").new()
var door_hint=null
var sea=preload("res://demo/navigation.gd").new()
var home=Home.new()
var school=School.new()
var life=Life.new()
var rover=preload("res://demo/rover.gd").new()
var menu=Menu.new()
var dialogue=preload("res://demo/dialogue.gd").new()
var s:Dictionary=Slots.initial_state()
var test_mode:=false
var practice:=false
var trial=preload("res://demo/raid_trial.gd").new()
const PRACTICE_SLOT:=&"night_tide_practice"
var active:=false
var objective:Label
var toast:Label
var prompt:Label
var fish_card=preload("res://demo/catch_card.gd").new()
var receipts=preload("res://demo/receipts.gd").new()
var remnants=preload("res://demo/remnants.gd").new()
var induction=preload("res://demo/induction.gd").new()
var compass=preload("res://demo/compass.gd").new()
var reticle:Label
var rest=preload("res://demo/rest_view.gd").new()
var message:=""
var message_timer:=0.
var save_timer:=0.
var ticks:=0.
var target_item=null
var print_target=null
var print_face:=-1
var sensor:=0.
var mute:=false

func normalize_records():
	if not s.has("sightings"):s.sightings={}
	# Preserve the indices and personal bests from older field journals.
	while s.supply.size()<School.BAIT.size():s.supply.append(0)
	while s.best.size()<School.FISH.size():s.best.append(0.)
	while s.records.size()<School.FISH.size():s.records.append({})

func normalize_modules():
	normalize_records()
	while s.kit.size()<Home.NAMES.size():s.kit.append(0)

func _ready() -> void:
	test_mode="--demo-test" in OS.get_cmdline_user_args() or "--demo-proof" in OS.get_cmdline_user_args()
	if test_mode:save_file="user://night-tide-scratch.save"
	mute=DisplayServer.get_name()=="headless"
	var session:Dictionary=get_tree().get_meta(Slots.SESSION,{})
	if not session.is_empty():
		save_file=session.path
		get_tree().remove_meta(Slots.SESSION)
	var trip:Dictionary=get_tree().get_meta(PRACTICE_SLOT,{})
	practice=has_meta("crowd_lab") or trip.get("active",false)
	var loaded:=false
	if not practice:
		if trip.has("progress"):
			s=trip.progress
			save_file=trip.path
			get_tree().remove_meta(PRACTICE_SLOT)
			loaded=true
		elif not session.is_empty():
			s.merge(session.progress,true)
			loaded=true
		elif not test_mode:
			# F6 on the island is a preview and must never overwrite a campaign.
			practice=true
	if not s.has("mode"):s.mode=0
	life.rules=life.PROFILES[s.mode]
	trial.profile=s.mode
	# Earlier saves already had the starter tools, and the third catch
	# automatically included the laser. Keep both entitlements on migration.
	if not s.has("issued"):s.issued=loaded
	if not s.has("handover"):s.handover=loaded and (s.caught>=3 or day()>1)
	if not s.issued:
		s.kit.fill(0)
		s.supply[1]=0
	if not s.has("salvaged"):s.salvaged=s.handover or s.caught>=3 or day()>1
	normalize_modules()
	super._ready()
	decor.toggle_cabin()
	decor.marks.show()
	for pin in pins:
		pin.mouse_filter=Control.MOUSE_FILTER_IGNORE
		pin.mouse_default_cursor_shape=Control.CURSOR_ARROW
	seat.setup(self)
	hands.setup(self)
	for part in [home,school,rover,life,menu]:
		add_child(part)
		part.setup(self)
	menu.add_child(dialogue)
	dialogue.setup(self)
	create_hud()
	safe_return()
	add_child(sea)
	sea.setup(self)
	add_child(remnants)
	remnants.setup(self)
	if not s.issued:
		body.position.z=life.host.position.z
		eyes.look_at(life.host.global_position+Vector3.UP*1.38)
	if day()>1 and not s.taught and home.claw_mark().is_empty():
		home.mark_exterior()
	if loaded and trip.has("position"):
		body.position=trip.position
		eyes.rotation=trip.look
	active=true
	update_ui()
	if loaded and not session.get("fresh",false):
		if s.get("raid_open",false):
			s.last_tide=day()-1
			life.begin_raid(true)
		else:note("欢迎回来    ·    进度已恢复")
	else:close_panel()
	if "--demo-proof" in OS.get_cmdline_user_args():take_proof()

func safe_return():
	seat.finish()
	body.position=land.point(Vector2(19,1),.22)
	body.velocity=Vector3.ZERO
	eyes.rotation_degrees=Vector3(-8,90,0)

func xy() -> Vector2:
	return Vector2(body.position.x,body.position.z)
# Keep the original fatigue field for saved games and sleep calculations.
func energy()->float:
	return clampf(100.-s.fatigue,0.,100.)

func day() -> int:
	return floori(s.clock/1440.)+1
func minute() -> float:
	return fmod(s.clock,1440.)
func night() -> bool:
	return minute()<360. or minute()>=1080.
func docked() -> bool:
	return day()>1 and minute()>=390. and minute()<480.
func terminal_ready() -> bool:
	return docked() and life.carrier.position.y<=5.7

func format_time(value:float)->String:
	var m:=floori(value)%1440
	return "%02d:%02d"%[m/60,m%60]
func time_text()->String:return format_time(s.clock)

# A rehearsal runs in a fresh scene. The original state stays in memory
# while both autosave and disk writes are disabled for the practice island.
func switch_practice():
	var tree:=get_tree()
	if practice:
		if not tree.has_meta(PRACTICE_SLOT):
			tree.change_scene_to_file(Slots.TITLE)
			return
		var trip:Dictionary=tree.get_meta(PRACTICE_SLOT)
		trip.active=false
	else:
		if not save_game() and not test_mode:
			menu.warn("保存失败，暂时无法进入练习")
			return
		tree.set_meta(PRACTICE_SLOT,{"active":true,"path":save_file,"progress":s.duplicate(true),"position":body.position,"look":eyes.rotation})
	active=false
	if tree.reload_current_scene()!=OK:
		active=true
		if practice:tree.get_meta(PRACTICE_SLOT).active=true
		else:tree.remove_meta(PRACTICE_SLOT)
		note("切换失败，请稍后重试")

func save_game()->bool:
	if trial.active or practice or not active or life.scene_mode or (test_mode and not "--save-test" in OS.get_cmdline_user_args()):return false
	s.raid_open=life.raid>=0.
	s.assault=life.snapshot()
	s.saved_at=int(Time.get_unix_time_from_system())
	save_timer=0.
	if not Slots.write(save_file,s):
		note("存档写入失败，请检查本地磁盘")
		return false
	return true

func return_to_title():
	if not save_game():
		menu.warn("保存失败，仍留在当前游戏")
		return
	active=false
	if get_tree().change_scene_to_file(Slots.TITLE)!=OK:
		active=true
		menu.warn("无法打开主界面")

func restore()->bool:
	if test_mode and (not active or not "--save-test" in OS.get_cmdline_user_args()):return false
	if practice or trial.active:return false
	var loaded:=Slots.read(save_file)
	if loaded.is_empty():return false
	home.history.clear()
	s.merge(loaded,true)
	normalize_modules()
	if active:
		sea.restore_voyage()
		remnants.rebuild()
		school.refresh_tackle()
		hands.mount_mods()
	return true

func erase_save():
	if practice or not test_mode:return
	active=false
	Slots.erase(save_file)

func _notification(what:int):
	if what==NOTIFICATION_WM_CLOSE_REQUEST and active:save_game()
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		life.combat.held=false
		seat.fast=false
		school.observing=false
		school.release_time=-1.

func note(text:String):
	message=text
	message_timer=3.45

func changed(text:String):
	note(text)
	tone(626,.11)
	save_game()

func tone(hz:float,length:float):
	if mute:return
	var wav:=AudioStreamWAV.new()
	wav.format=AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate=22050
	var count:=roundi(length*22050.)
	var bytes:=PackedByteArray()
	bytes.resize(count*2)
	for i in count:
		var u:=float(i)/count
		var phase:=TAU*hz*i/22050.
		var amp:=minf(1.,u*22.)*pow(1.-u,1.6)
		bytes.encode_s16(i*2,int(6400.*amp*(sin(phase)+.26*sin(phase*2.03))))
	wav.data=bytes
	var fx:=AudioStreamPlayer.new()
	add_child(fx)
	fx.stream=wav
	fx.finished.connect(fx.queue_free)
	fx.play()

func has_laser()->bool:
	return s.salvaged or day()>1

func issue_kit():
	if s.issued:return
	s.issued=true
	receipts.gain("rod","近岸竿")
	receipts.gain("print","打印枪")
	s.supply[1]+=12
	receipts.gain("bait1","基础饵",12)
	for i in 5:
		s.kit[i]+=1
		receipts.gain("kit"+str(i),home.NAMES[i]+"模块")
	save_game()

func salvage_laser():
	if has_laser() or not s.issued or s.caught<2:return
	s.salvaged=true
	receipts.gain("laser","旧激光器")
	changed("捞起一把旧激光器，握柄上还刻着工号。")

func report_shift():
	if s.handover or not s.issued or s.caught<3:return
	s.handover=true
	hands.equip(0)
	save_game()

func close_panel():
	if not trial.active:trial.layout=trial.CURRENT
	menu.clear_confirmation()
	menu.visible=false
	if not mute and not test_mode:Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	save_game()

var atlas=preload("res://demo/sea_chart.gd").new()

func create_hud():
	atlas.setup(self)
	belt.mouse_filter=Control.MOUSE_FILTER_IGNORE
	overlay.add_child(belt)
	objective=tag("",16)
	toast=tag("",18,true)
	prompt=tag("",17)
	belt.add_child(fish_card)
	fish_card.mouse_filter=Control.MOUSE_FILTER_IGNORE
	belt.add_child(receipts)
	receipts.setup(self)
	belt.add_child(induction)
	induction.setup(self)
	belt.add_child(compass)
	compass.mouse_filter=Control.MOUSE_FILTER_IGNORE
	for label in [prompt,objective,toast]:
		label.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
		label.add_theme_color_override("font_color",Color("ffdb88" if label==toast else "fffbed"))
		label.add_theme_color_override("font_outline_color",Color("10273daf"))
		label.add_theme_color_override("font_shadow_color",Color("0b2135b0"))
		label.add_theme_constant_override("outline_size",4)
		label.add_theme_constant_override("shadow_offset_y",2)
	reticle=tag("＋",24)
	reticle.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
	reticle.add_theme_color_override("font_outline_color",Color("152c40"))
	reticle.add_theme_constant_override("outline_size",4)
	overlay.add_child(rest)
	rest.setup(self)

func line(label:Label,text:String,p:Vector2,pivot:=Vector2(.5,.5)):
	label.visible=text!=""
	if not label.visible:return
	label.text=text
	label.reset_size()
	label.position=(p-label.size*pivot).round()

func hint_target()->Array:
	var room=home.first(0)
	var bed=home.first(1)
	if life.raid>=0.:
		var foe=life.closest()
		if foe:
			var goal=life.combat.marked if life.combat.marked else foe
			var line_text:="潮鸣   ·   2 取出激光器"
			if hands.current==2:line_text="潮鸣   ·   按住左键连射"
			if life.raid>=life.tide_end:line_text="潮鸣已停   ·   岸上仍有涉岸体"
			return [line_text,"涉岸体",goal.p]
		var notice:="潮鸣已停   ·   涉岸体正在退去"
		if life.raid<life.WARNING:notice="潮鸣   ·   %d 秒后上岸"%ceili(life.WARNING-life.raid)
		elif life.raid<life.tide_end:notice="潮鸣持续中   ·   留意海岸"
		return [notice,"上岸点",life.landing_point()]
	if day()>1 and not s.taught and s.claim!=day():return ["首次补给   ·   到起降坪按 E，领取免费配给","补给机",land.PORT]
	if not room:return ["3 拿出打印枪   ·   Z 选居住舱，在白框内打印","住宅区",land.PLOT]
	if not bed:return ["3 打印枪   ·   Z 选床，在舱内靠墙放置","居住舱",room.p]
	if s.caught<3:return ["试钓   %d / 3     去沙滩按 1 拿出鱼竿"%s.caught,"弧沙湾",Vector2(-31,9)]
	if s.tracked>=0 and school.Eco.outer(s.tracked):
		var dest:int=school.Eco.port_for(s.tracked,sea.state.port,sea.state.waypoint)
		var pos:Vector2=sea.PORTS[dest] if sea.state.afloat else sea.PORTS[sea.state.port]
		if sea.far_island() and sea.state.port==dest:pos=school.feeding.visitor_site(s.tracked,dest)
		return [school.tracking_hint(s.tracked),sea.Regions.PLACE[dest],pos]
	if s.tracked>=0:
		var i:int=s.tracked
		var point=LOCATIONS[school.SPOTS[i]]
		return [school.tracking_hint(i),point[2],point[0]]
	if day()==1:return ["收工   ·   回到床边按 E 休息","床",bed.p]
	if docked():return ["补给停靠至 08:00    ·    E 交易","补给机",land.PORT]
	if rover.visible:return ["流浪商人   ·   17:30 收摊","流浪商人",rover.SPOT]
	if room.scratched:return ["外墙有刮痕   ·   3 拿打印枪，Z 选修补套件","居住舱",room.p]
	return ["夜钓时间   ·   回床边可休息" if night() else "自由活动   ·   日落 18:00", "家",bed.p]

func update_ui():
	if not active:
		super.update_ui()
		return
	var size:=get_viewport().get_visible_rect().size
	var mid:=size*.5
	overlay.visible=not menu.visible
	if not overlay.visible:return
	for label in [objective,prompt,reticle,toast]:label.hide()
	if life.scene_mode:
		belt.hide()
		return
	belt.visible=not in_map
	if not in_map:belt.sync(self,size)
	if in_map:
		return
	cursor.hide()
	for pin in pins:pin.hide()
	readout.hide()
	controls.hide()
	compass.visible=not seat.active
	if seat.active:
		belt.visible=not seat.quiet
		if not seat.quiet and message_timer>0.:line(toast,message,Vector2(mid.x,84))
		return
	fish_card.sync(self)
	induction.sync()
	var info=hint_target()
	if trial.active:
		line(objective,"%s测试    %s    %d 只    Esc 选项    F4 分析"%[life.rules.title,trial.TITLES[trial.layout] if not life.outer_raid else "外岛",life.foes.size()],Vector2(35,88),Vector2.ZERO)
	elif has_meta("crowd_lab"):
		line(objective,"AI 测试    T 侧击    [ / ] 怪群    P 线程    F4 分析",Vector2(35,88),Vector2.ZERO)
	elif life.raid>=0. or (s.taught and not sea.state.afloat and not sea.far_island() and not school.state and home.chosen<0 and (info[1] in ["住宅区","居住舱"] or s.tracked>=0)):
		line(objective,info[0],Vector2(35,88),Vector2.ZERO)
	elif practice and s.taught:line(objective,"练习结束   ·   Esc 返回原存档",Vector2(35,88),Vector2.ZERO)
	if not school.state and hands.current!=2:line(reticle,"＋",mid)
	if message_timer>0. and school.state in [School.IDLE,School.REEL]:line(toast,message,Vector2(mid.x,138))
	var goal:Vector2=info[2]
	var meters:=xy().distance_to(goal)
	compass.sync(self)
	var action:=""
	var npc:=nearby_speaker() if home.chosen<0 and not school.state else null
	if home.tool>=0:
		action=home.why
		line(reticle,"＋",mid)
	elif life.raid>=0. and hands.current==2 and life.combat.marked and life.combat.marked.get("leaving",false):
		action="正在退去   ·   射击会再次激怒它"
	elif life.raid>=0. and hands.current==2 and life.closest()!=null:
		var nearest=life.closest()
		if nearest.windup>0.:action="即将扑击   ·   侧移或命中打断"
		elif life.combat.marked:action="已瞄准   ·   左键发射"
		elif xy().distance_to(nearest.p)>life.combat.reach():action="靠近可提高伤害"
		else:action="对准涉岸体   ·   绿色准星可命中"
	elif npc:
		action="E    与%s交谈"%npc.get_meta("role")
	elif home.chosen>=0:
		action=home.why if home.why!="" else ("左键确认移动" if home.held>=0 else "左键打印")
		if home.why=="" and home.snap_hint!="":action=home.snap_hint+"    ·    "+action
		if home.why=="" and home.chosen==0 and home.anchored:action="原地旋转整栋    ·    左键确认"
		if home.why=="" and home.confirming_finish():action="左键确认换色"
		if home.snapped_room:
			if home.why=="":
				if home.held>=0:action="左键移动整栋    ·    右键取消"
				elif home.auto_open:action="门口有家具    ·    左键自动联通"
				else:action="已吸附    左键带门连接    /    X 直接联通"
			elif home.why=="请让开门口":action="家具挡住门口    /    X 尝试直接联通"
	elif not school.state and (door_hint or target_item):
		if hands.current==3 and print_target:
			if print_target.k in [0,Home.TURRET]:
				action=home.condition(print_target,print_face)+("    ·    左键移动整栋    /    Z 改墙" if print_target.k==0 else "    ·    Z 目录")
			else:action="左键  选择"+home.NAMES[print_target.k]
		var use:=use_hint(target_item,door_hint)
		if use!="":action+=("    ·    " if action!="" else "")+"E  "+use
		if action=="" and school.show_rod:action=school.hint()
	elif school.show_rod:
		action=school.hint()
		if school.state==School.REEL or (school.state==School.WINDUP and school.elapsed>School.WINDUP_DELAY):
			action=""
	elif docked() and xy().distance_to(land.PORT)<10.:
		action="E    补给机    /    免费配给与交易" if terminal_ready() else "补给机正在降落…"
	elif hands.current==5:action="左键    使用急救包"
	elif hands.current==4:action="左键    吃一份口粮"
	elif life.raid<0. and s.food<25.:action="饱食不足   ·   Tab 打开背包进食"
	elif life.raid<0. and energy()<20.:action="精力不足   ·   回床边休息"
	elif s.caught<3 and home.first(1) and meters<8.:action="1   取出鱼竿    ·    朝海面点左键"
	if induction.visible and school.state==School.BITE:action=""
	if induction.visible and not npc and not school.state and home.tool<0 and not (hands.current==3 and print_target and print_target.k==0):
		if home.chosen>=0 and home.why=="" and home.held<0 and home.chosen==induction.module():action=""
		elif door_hint and not door_hint.open:action="E    开门"
		elif target_item and target_item.k==1 and induction.stage==3:action="E    睡一大觉"
		elif induction.stage==2 and not door_hint and (target_item or not school.show_rod):action=""
		elif school.show_rod and induction.stage!=2 and not target_item and not door_hint:action=""
	if life.raid<0. and not school.state and (sea.state.afloat or sea.near_pier()) and home.chosen<0:
		action=sea.hint()
	if atlas.scope.in_reach(self):action="E    旧搜救塔  ·  "+("观测回放" if s.gull_optics else "校正观测镜")
	if trial.active and door_hint:action="E    关门" if door_hint.open else "E    开门"
	elif trial.active and life.closest()==null:action="正在退去   ·   射击会再次激怒它" if life.combat.marked else ""
	if not hands.consuming:line(prompt,action,Vector2(mid.x,size.y-132))

func use_hint(item,door)->String:
	if door:return "关门" if door.open else "开门"
	if not item:return ""
	match item.k:
		1:
			if day()==1:return "睡一大觉" if s.handover else "交班后才能休息"
			return "休息"
		2:return "打开储藏箱"
		3:return "关灯" if item.get("lit",true) else "开灯"
		4:return "烤鱼"
		5:return "管理鱼缸"
		6:return "制作鱼饵"
		Home.CHAIR:return "坐下" if xy().distance_to(item.p)<=seat.REACH else "走近木椅"
		Home.TURRET:
			if item.get("dents",0)==0:return "查看炮台   ·   状态良好"
			return "查看炮台状态"
		Home.RACK:return "查看图鉴   /   R 翻页   %d / %d"%[item.get("rack_page",0)+1,home.rack_pages()]
	return ""

func nearby_speaker()->Node3D:
	var best:Node3D
	var score:=.909
	for actor in get_tree().get_nodes_in_group("speakers"):
		if not actor.is_visible_in_tree():continue
		var to:Vector3=actor.global_position+Vector3.UP*1.41-eyes.global_position
		if to.length_squared()>13.69:continue
		var alignment:float=-eyes.global_basis.z.dot(to.normalized())
		if alignment<=score:continue
		var ray:=PhysicsRayQueryParameters3D.create(eyes.global_position,eyes.global_position+to,3,[body.get_rid()])
		if not get_world_3d().direct_space_state.intersect_ray(ray).is_empty():continue
		score=alignment
		best=actor
	return best

func interact():
	if atlas.scope.in_reach(self):
		school.dismiss_card()
		show_map(true)
		atlas.scope.start(self)
		return
	if sea.interact():return
	var npc:=nearby_speaker()
	if npc:
		dialogue.start(npc,npc.get_meta("talk").call(self))
		return
	var door=home.aim_door()
	if door:
		home.toggle_door(door)
		return
	var item=home.focus(true)
	if item:
		match item.k:
			1:
				if day()==1 and not s.handover:
					note("先去起降坪找专员交班" if s.caught>=3 else "钓满三条鱼，找专员交班后再休息")
				elif home.unsafe(item.p):note("外墙有缺口，请用修补套件或补建舱壁")
				else:menu.open("sleep",item.id)
			Home.CHAIR:seat.sit(item)
			2,4,5,6:menu.open("store",item.id)
			Home.TURRET:
				note(home.condition(item)+"    ·    Z 选择修补套件")
			Home.RACK:
				menu.open("journal")
				menu.book.select_kind(home.rack_slot(item))
			3:
				item.lit=not item.get("lit",true)
				home.refresh_furniture(item)
				tone(440,.05)
				save_game()
		return
	if docked() and xy().distance_to(land.PORT)<10.:
		if terminal_ready():menu.open("trade")
		else:note("请稍候，正在停靠")

func _unhandled_input(event:InputEvent):
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and not event.pressed:
		life.combat.held=false
	if not active or sea.wreck>0.:return
	if life.scene_mode:
		if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_SPACE and not rest.first:
			rest.animate(rest.length)
		return
	var key:=0
	if event is InputEventKey and event.pressed and not event.echo:key=event.keycode
	if not trial.active and key in [KEY_Z,KEY_Y] and event.ctrl_pressed:
		if menu.visible:
			if menu.mode=="print":menu.act("redo" if key==KEY_Y else "undo")
		elif s.issued and not in_map and not seat.active and not hands.consuming and not school.state:
			home.replay(key==KEY_Y)
		return
	if event is InputEventKey and not event.pressed:
		if event.keycode==KEY_C:school.observing=false
		if event.keycode==KEY_SPACE:seat.fast=false
		if event.keycode==KEY_V:school.release_time=-1.
	if menu.visible:
		if menu.mode=="sleep" and day()==1 and key in [KEY_E,KEY_SPACE,KEY_ENTER]:
			menu.act("sleep")
			return
		if dialogue.visible:
			dialogue.handle_key(key)
			return
		if key==KEY_M and menu.mode=="journal":
			close_panel()
			show_map(true)
		elif key==KEY_J and menu.mode=="bag":
			menu.open("journal")
		elif menu.mode=="journal" and key in [KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT]:
			menu.book.select_kind(menu.book.kind+(1 if key in [KEY_DOWN,KEY_RIGHT] else -1))
		elif (key==KEY_J and menu.mode=="journal") or key in [KEY_ESCAPE,KEY_TAB,KEY_B,KEY_E] or (key==KEY_Z and menu.mode=="print"):close_panel()
		elif menu.mode in ["bag","print"] and key>=KEY_1 and key<=KEY_6:
			close_panel()
			shortcut(key-KEY_1+1)
		return
	if in_map:
		if atlas.scope.visible:
			atlas.scope.handle(self,event,key)
			return
		if key in [KEY_ESCAPE,KEY_M]:show_map(false)
		if key==KEY_J:
			show_map(false)
			menu.open("journal")
		else:atlas.handle(event,key)
		return
	if event is InputEventMouseMotion and not test_mode and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
		if seat.active:
			seat.look(event.relative)
			return
		var sensitivity:float=.0022*school.view_scale
		eyes.rotation.y-=event.relative.x*sensitivity
		eyes.rotation.x=clampf(eyes.rotation.x-event.relative.y*sensitivity,-1.48,1.48)
	if hands.consuming:
		if key==KEY_ESCAPE or (event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_RIGHT):
			hands.cancel_use()
		elif key>=KEY_1 and key<=KEY_5:shortcut(key-KEY_1+1)
		return
	if seat.active:
		if event is InputEventMouseButton:return
		if key in [KEY_E,KEY_W,KEY_A,KEY_S,KEY_D]:
			seat.stand()
			return
		if key==KEY_SPACE:
			seat.begin_wait()
			return
		if key==KEY_H:
			seat.quiet=not seat.quiet
			return
		if key in [KEY_M,KEY_ESCAPE,KEY_J,KEY_TAB]:seat.fast=false
		elif key in [KEY_Z,KEY_Q]:return
	if event is InputEventMouseButton and not event.pressed:
		if event.button_index==MOUSE_BUTTON_LEFT:school.release_cast()
		return
	if event is InputEventMouseButton and event.pressed:
		if home.chosen>=0 and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			if home.chosen==0:
				home.turn=posmod(home.turn+(1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else -1),4)
				home.update_ghost()
				return
			var step:=1 if event.shift_pressed else 5
			home.rotate_furniture(step if event.button_index==MOUSE_BUTTON_WHEEL_UP else -step)
			return
		if trial.active:
			if event.button_index==MOUSE_BUTTON_LEFT:hands.use()
			return
		if event.button_index==MOUSE_BUTTON_RIGHT:
			if home.chosen>=0 or home.tool>=0:home.cancel()
			elif school.state:school.withdraw()
			else:hands.equip(0)
		if event.button_index==MOUSE_BUTTON_LEFT:
			if home.tool>=0:home.apply_tool()
			elif home.chosen>=0:home.place()
			else:hands.use()
		return
	if not key:return
	if key==KEY_F4 and not event.alt_pressed:
		life.debug_ai=not life.debug_ai
		belt.queue_redraw()
		return
	if key==KEY_F3 and hands.current==3:
		home.debug_build=not home.debug_build
		belt.queue_redraw()
		return
	if key==KEY_H and not s.taught and not trial.active:
		s.guidance=not s.get("guidance",true)
		note("入职指引已开启" if s.guidance else "入职指引已收起   ·   H 重新开启")
		save_game()
		return
	if key==KEY_ESCAPE:
		if home.chosen>=0 or home.tool>=0:home.cancel()
		elif school.state:school.withdraw()
		else:menu.open("pause")
		return
	if trial.active:
		if key==KEY_SPACE and body.is_on_floor():body.velocity.y=6.
		if key==KEY_E:
			var door=home.aim_door()
			if door:home.toggle_door(door)
		return
	if not s.issued and key in [KEY_1,KEY_2,KEY_3,KEY_6,KEY_B,KEY_F,KEY_Z,KEY_Q]:
		note("对准起降坪的专员，按 E 报到领取工具")
		return
	if key>=KEY_1 and key<=KEY_6:
		shortcut(key-KEY_1+1)
		return
	if sea.state.afloat or sea.far_island():
		if key in [KEY_3,KEY_B,KEY_Z]:return
		if key==KEY_F and sea.state.afloat and not school.state:
			eyes.rotation=Vector3(-.14,sea.state.yaw,0)
			return
		if key==KEY_R:
			sea.repair()
			return
		if key==KEY_F and sea.near_pier():
			sea.wait_for_dark()
			return
	if key==KEY_R and sea.near_pier() and home.chosen<0:
		sea.repair()
		return
	if key==KEY_SPACE and not sea.state.afloat and body.is_on_floor() and not school.state:body.velocity.y=6.
	if home.tool>=0:
		if key in [KEY_Z,KEY_B]:
			home.cancel()
			menu.open("print")
		elif key==KEY_E:interact()
		return
	if home.chosen>=0:
		if key==KEY_G and home.chosen>0:
			home.free_place=not home.free_place
			home.update_ghost()
			note("自由摆放" if home.free_place else "网格吸附  ·  10 cm")
		if key==KEY_C:home.cycle_finish()
		if key==KEY_R:
			if home.table_id>=0:home.align_chair(true)
			else:
				home.turn=(home.turn+1)%4
				home.update_ghost()
		if key==KEY_X and home.chosen==Home.CHAIR:home.align_chair()
		if key==KEY_T and home.held>=0:home.pack(home.held)
		if key in [KEY_B,KEY_Z]:
			home.cancel()
			menu.open("print")
		if key==KEY_X and home.snapped_room:
			home.place(true)
		return
	if key==KEY_G and school.show_rod:
		school.switch_rig()
		return
	if key==KEY_X and school.state==School.WAITING:
		school.tug()
		return
	if key==KEY_C and school.show_rod and school.state in [School.IDLE,School.WINDUP,School.WAITING]:
		school.observing=true
		return
	if school.state:return
	if key==KEY_R and not sea.state.afloat and not home.aim_door():
		var rack=home.focus(true)
		if rack and rack.k==Home.RACK:
			home.cycle_rack(rack)
			return
	if key==KEY_V and school.landed_timer>0.:
		school.start_release()
		return
	if key==KEY_L and school.landed_timer>0.:
		school.lock_last()
		return
	match key:
		KEY_F:hands.equip(1)
		KEY_Q:
			for i in s.supply.size():
				s.bait=(s.bait+1)%s.supply.size()
				if s.supply[s.bait]>0:break
			note("已换成"+school.BAIT[s.bait])
		KEY_M:
			school.dismiss_card()
			seat.fast=false
			show_map(true)
		KEY_J:menu.open("journal")
		KEY_TAB:
			menu.inventory.category=0
			menu.open("bag")
		KEY_E:interact()
		KEY_B:
			if life.raid<0.:
				hands.equip(3,false)
				menu.open("print")
		KEY_Z:
			if life.raid>=0.:return
			if hands.current in [2,3]:
				life.combat.held=false
				menu.open("print")

func shortcut(slot:int):
	if slot==6:
		if school.state or not s.issued:return
		home.cancel()
		menu.inventory.category=2
		menu.open("bag")
	else:hands.equip(slot)

func _physics_process(delta:float):
	if not active or menu.visible or in_map or life.scene_mode or school.state or seat.active or sea.state.afloat:return
	var x:=float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A))
	var z:=float(Input.is_key_pressed(KEY_S))-float(Input.is_key_pressed(KEY_W))
	var v:=Vector3(x,0,z).normalized().rotated(Vector3.UP,eyes.rotation.y)
	v*=6.5 if Input.is_key_pressed(KEY_SHIFT) and s.food>0 and energy()>0. else 3.8
	body.velocity=Vector3(v.x,body.velocity.y-17.*delta,v.z)
	var last:=body.position
	body.move_and_slide()
	if body.position.y<-.72:
		body.position.y=-.72
		if land.height(xy())<land.height(Vector2(last.x,last.z)):
			body.position.x=last.x
			body.position.z=last.z
		body.velocity.y=0.
	if sea.far_island():
		if xy().distance_to(sea.Regions.CENTERS[sea.state.port])>42.:sea.ashore()
	elif absf(body.position.x)>65 or absf(body.position.z)>53:safe_return()

func _process(delta:float):
	if not active:return
	if menu.visible or in_map or life.scene_mode:
		life.combat.held=false
		if sea.motor.playing:sea.motor.stop()
	if dialogue.visible:
		dialogue.step(delta)
		var t:float=dialogue.elapsed
		if dialogue.speaker==life.host:life.helmet.rotation.x=sin(t*7.)*.081*exp(-t*1.75)+sin(t*1.91)*.016
		return
	ticks+=delta
	school.observe_step(delta)
	hands.animate(delta)
	home.swim(ticks)
	school.swim(ticks,0. if menu.visible or in_map else delta)
	if menu.visible:
		overlay.hide()
		return
	if in_map:return
	if seat.active:seat.step(delta)
	message_timer-=delta
	if not life.scene_mode:receipts.tick(delta)
	school.tick_card(delta)
	life.step(delta)
	if not life.scene_mode and not trial.active:sea.step(delta)
	home.slide(delta)
	if not life.scene_mode:
		home.update_ghost()
		if school.show_rod:school.step(delta)
		sensor-=delta
		if not seat.active and sensor<=0.:
			door_hint=home.aim_door()
			target_item=home.focus(true)
			print_target=home.focus() if hands.current==3 else null
			print_face=-1
			if hands.current==3 and home.tool<0 and home.chosen<0:
				var face:=home.surface()
				if face and print_target and face.room.id==print_target.id:print_face=face.face
			sensor=.03
			if not trial.active:
				home.collect_drops()
				remnants.collect()
				home.inspect_claws()
		save_timer+=delta
		if save_timer>30.:save_game()
		land.terrain_material.set_shader_parameter("guides",home.chosen>=0 or not home.first(0))
	update_ui()

func show_map(enabled:bool):
	if active and not enabled:atlas.close()
	super.show_map(enabled)
	if active and enabled:atlas.open()

func take_proof():
	for i in 30:await get_tree().physics_frame
	await snap("arrival")
	close_panel()
	for i in 18:await get_tree().physics_frame
	await snap("pad")
	menu.open("print")
	await snap("kit")
	get_tree().quit()

func snap(title:String):
	await RenderingServer.frame_post_draw
	var file:="res://docs/demo-"+title+".png"
	print("Saved ",file," ",get_viewport().get_texture().get_image().save_png(file))
