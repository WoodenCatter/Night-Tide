extends "res://demo/title_frame.gd"

const Slots=preload("res://demo/save_slots.gd")
const SCENES:=[preload("res://art/leisure.png"),preload("res://art/combat.png")]
const TONES:=[MINT,GOLD]
const DESCRIPTIONS:=[
	["钓鱼、造屋，慢慢探索群岛。","夜里只有少量涉岸体上岸。","每只攻击得手 5 次后就会退海。","开启和平模式可跳过夜袭和海袭。"],
	["入夜后，守住你的海岸。","涉岸体分批上岸，第 4 天起增援更多。","最后一波上岸后，它们仍会追击。","用激光器和炮台守到最后。"]
]
var strip:Control
var cards:Array[Button]=[]
var hints:Array[Control]=[]
var form:Control
var peace:Button
var motion:Tween
var returning:=false
var slots:=Slots.new()
var back:Callable
var selected:Dictionary
var mode:=-1
var calm:=false
var name_field:LineEdit
var seed_field:LineEdit
var notice:Label
var opening:=false

func _ready():
	setup()
	home()

func _unhandled_key_input(event:InputEvent):
	if event.is_action_pressed("ui_cancel") and back.is_valid() and not opening:
		get_viewport().set_input_as_handled()
		back.call()

func home():
	back=Callable()
	clear_page(true)
	crest()
	caption(canvas,"夜 潮",Rect2(235,125,315,118),88)
	caption(canvas,"N I G H T    T I D E",Rect2(118,247,380,53),32,MINT)
	var actions:=[new_game,library,Callable(),get_tree().quit]
	for i in 4:
		action(canvas,["新游戏","继续游戏","设置","退出游戏"][i],Rect2(118,355+79*i,346,66),actions[i],"hot" if i==0 else "glass",22)

func new_game():
	back=leave_setup
	header("新游戏",back)
	mode=-1
	calm=false
	cards.clear()
	hints.clear()
	strip=Control.new()
	strip.clip_contents=true
	place(canvas,strip,Rect2(160,178,1120,510))
	form=Control.new()
	place(strip,form,Rect2(570,0,550,510))
	form.hide()
	build_form()
	for i in 2:
		var card:=action(strip,"",Rect2(570*i,0,550,510),configure_slot.bind(i),"row")
		cards.append(card)
		picture(card,SCENES[i],Rect2(4,4,542,408))
		fill(card,Rect2(4,412,542,4),TONES[i])
		caption(card,Slots.MODES[i]+"模式",Rect2(0,416,550,94),30,CREAM,HORIZONTAL_ALIGNMENT_CENTER)
		var hint:=Control.new()
		hint.mouse_filter=MOUSE_FILTER_IGNORE
		place(card,hint,Rect2(4,4,542,408))
		fill(hint,Rect2(0,0,542,408),"071d2bea")
		var lines:Array=DESCRIPTIONS[i]
		caption(hint,lines[0],Rect2(38,92,465,58),27,TONES[i])
		for j in 3:
			caption(hint,lines[j+1],Rect2(38,165+j*43,470,43),19)
		hint.hide()
		hints.append(hint)
		var help:=action(card,"?",Rect2(486,20,44,44),toggle_hint.bind(i),"glass",24)
		help.accessibility_name=Slots.MODES[i]+"模式介绍"

func toggle_hint(index:int):
	var hint:=hints[index]
	hint.visible=not hint.visible

func build_form():
	fill(form,Rect2(0,0,550,510),"0b2638fc")
	caption(form,"存档名称",Rect2(40,40,470,32),18,SOFT)
	name_field=input(form,"新游戏",Rect2(40,84,470,56),24)
	caption(form,"种子",Rect2(40,167,470,32),18,SOFT)
	seed_field=input(form,str(randi()),Rect2(40,211,341,56),18)
	action(form,"随机",Rect2(393,211,117,56),func():seed_field.text=str(randi()))
	peace=action(form,"和平模式     关",Rect2(40,297,208,52),toggle_peace)
	notice=caption(form,"",Rect2(40,355,470,40),17,RED)
	action(form,"进入游戏",Rect2(40,406,470,64),create_slot,"hot",21)

func toggle_peace():
	if mode!=0:return
	calm=not calm
	peace.text="和平模式     "+("开" if calm else "关")

func configure_slot(index:int):
	if mode!=-1:return
	mode=index
	for hint in hints:hint.hide()
	notice.text=""
	peace.visible=mode==0
	form.show()
	slide(true)

func leave_setup():
	if mode==-1:
		home()
	elif not returning:
		slide(false)

# Keep both cards and the form alive. Reversing midway starts at the current positions.
func slide(forward:bool):
	returning=not forward
	cards[1-mode].show()
	if motion and motion.is_running():motion.kill()
	strip.mouse_behavior_recursive=MOUSE_BEHAVIOR_DISABLED
	strip.focus_behavior_recursive=FOCUS_BEHAVIOR_DISABLED
	var start:=0. if mode==0 else 1140.
	if forward:form.position.x=start
	var distance:=absf(form.position.x-(570. if forward else start))
	var duration:=maxf(.1,.38*distance/570.)
	motion=strip.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	motion.tween_property(form,"position:x",570. if forward else start,duration)
	for i in 2:
		var destination:=0. if i==mode else (1140. if mode==0 else -570.)
		motion.tween_property(cards[i],"position:x",destination if forward else i*570.,duration)
	motion.chain().tween_callback(finish_slide.bind(forward))

func finish_slide(forward:bool):
	strip.mouse_behavior_recursive=MOUSE_BEHAVIOR_INHERITED
	strip.focus_behavior_recursive=FOCUS_BEHAVIOR_INHERITED
	cards[mode].focus_mode=FOCUS_NONE if forward else FOCUS_ALL
	cards[mode].mouse_default_cursor_shape=CURSOR_ARROW if forward else CURSOR_POINTING_HAND
	cards[1-mode].visible=not forward
	if not forward:
		form.hide()
		mode=-1
		returning=false

func illustration(index:int):
	picture(canvas,SCENES[index],Rect2(180,200,465,414))
	fill(canvas,Rect2(180,614,465,4),TONES[index])
	caption(canvas,Slots.MODES[index]+"模式",Rect2(182,632,445,48),26,TONES[index])

func create_slot():
	if opening or mode<0 or motion.is_running():return
	var title:=name_field.text.strip_edges()
	var value:=seed_field.text.strip_edges()
	if title.is_empty():
		notice.text="请输入存档名称。"
		return
	if value.is_empty() or not value.is_valid_int() or value.begins_with("-") or value.begins_with("+"):
		notice.text="种子请填写 1 到 18 位数字。"
		return
	var path:=slots.allocate()
	var data:=Slots.initial_state()
	data.merge({"slot_name":title,"market_seed":value.to_int(),"mode":mode,"calm":mode==0 and calm,
		"issued":false,"saved_at":int(Time.get_unix_time_from_system())},true)
	if path.is_empty() or not Slots.write(path,data):
		notice.text="无法创建存档，请检查本地磁盘。"
		return
	launch(path,data,true)

func launch(path:String,data:Dictionary,fresh:=false):
	if opening:return
	if data.is_empty():
		notice.text="无法读取该存档，请检查存档文件。"
		return
	opening=true
	get_tree().set_meta(Slots.SESSION,{"path":path,"progress":data,"fresh":fresh})
	if get_tree().change_scene_to_file(Slots.GAME)!=OK:
		get_tree().remove_meta(Slots.SESSION)
		opening=false
		notice.text="无法进入游戏，进度已保留。"

func time_text(row:Dictionary)->String:
	var minutes:=int(row.clock)
	return "第 %d 天    %02d:%02d"%[1+floori(minutes/1440.),floori((minutes%1440)/60.),minutes%60]

func timestamp(row:Dictionary)->String:
	var local_time:int=row.stamp+Time.get_time_zone_from_system().bias*60
	return Time.get_datetime_string_from_unix_time(local_time,true).left(16)

func library():
	back=home
	header("继续游戏",back)
	var rows:=slots.entries()
	fill(canvas,Rect2(160,177,1120,532),"092232f7")
	notice=caption(canvas,"",Rect2(162,720,1110,42),18,RED)
	if rows.is_empty():
		caption(canvas,"还没有存档",Rect2(160,345,1120,70),29,CREAM,HORIZONTAL_ALIGNMENT_CENTER)
		action(canvas,"新游戏",Rect2(570,453,300,60),new_game,"hot",20)
		return
	for pair in [[206,"存档名称"],[520,"模式"],[695,"岛上时间"],[917,"最后保存"]]:
		caption(canvas,pair[1],Rect2(pair[0],193,210,40),17,SOFT)
	var scroll:=ScrollContainer.new()
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus=true
	place(canvas,scroll,Rect2(180,245,1084,432))
	var list:=VBoxContainer.new()
	list.add_theme_constant_override("separation",8)
	scroll.add_child(list)
	for row in rows:
		var line:=Control.new()
		line.custom_minimum_size=Vector2(1060,80)
		list.add_child(line)
		var play:=action(line,"",Rect2(0,0,945,80),resume_game.bind(row),"row")
		play.disabled=not row.valid
		play.tooltip_text="继续游戏  ·  "+row.name if row.valid else "存档无法读取"
		fill(play,Rect2(0,0,4,80),TONES[row.mode] if row.valid else RED)
		caption(play,row.name,Rect2(26,0,280,80),21)
		if row.valid:
			caption(play,Slots.MODES[row.mode]+("  ·  和平" if row.calm else ""),Rect2(340,0,160,80),18,TONES[row.mode])
			caption(play,time_text(row),Rect2(515,0,205,80),18)
			caption(play,timestamp(row),Rect2(737,0,200,80),17,SOFT)
			if row.recovered:notice.text="部分存档将从备份恢复。"
		else:caption(play,"存档损坏或版本不兼容",Rect2(340,0,540,80),18,RED)
		action(line,"设置",Rect2(953,0,107,80),details.bind(row))

func resume_game(row:Dictionary):
	launch(row.path,Slots.read(row.path))

func details(row:Dictionary):
	selected=row
	back=library
	header("存档设置",back)
	fill(canvas,Rect2(160,180,1120,534),"0a2536f7")
	if row.valid:
		illustration(row.mode)
		caption(canvas,"存档名称",Rect2(694,215,500,35),18,SOFT)
		name_field=input(canvas,row.name,Rect2(694,260,405,54),24)
		action(canvas,"改名",Rect2(1111,260,117,54),rename_slot)
		var fields:=[["岛上时间",time_text(row)],["种子",str(row.seed) if row.seed!=null else "未记录"],
			["累计渔获","%d 条"%row.caught],["余额","%d CR"%row.money],["最后保存",timestamp(row)]]
		if row.mode==0:fields.insert(2,["和平模式","开启" if row.calm else "关闭"])
		for i in fields.size():
			caption(canvas,fields[i][0],Rect2(695,331+38*i,130,36),17,SOFT)
			caption(canvas,fields[i][1],Rect2(833,331+38*i,394,36),18)
		action(canvas,"继续游戏",Rect2(922,611,306,57),resume_game.bind(row),"hot")
	else:
		caption(canvas,row.name,Rect2(217,260,1000,72),27)
		caption(canvas,"无法读取此存档，文件可能已损坏或来自其他版本。",Rect2(217,370,1000,50),20,RED)
	notice=caption(canvas,"",Rect2(694,564,536,40),17,RED)
	action(canvas,"删除存档",Rect2(694,611,202,57),confirm_delete,"danger")

func rename_slot():
	var title:=name_field.text.strip_edges()
	if title.is_empty():
		notice.text="请输入存档名称。"
		return
	var data:=Slots.read(selected.path)
	if data.is_empty():
		notice.text="无法读取原存档。"
		return
	data.slot_name=title
	data.saved_at=selected.stamp
	if Slots.write(selected.path,data):library()
	else:notice.text="改名失败，请检查本地磁盘。"

func confirm_delete():
	back=details.bind(selected)
	clear_page()
	fill(canvas,Rect2(356,232,728,346),"0b2536fc")
	fill(canvas,Rect2(356,232,728,5),RED)
	caption(canvas,"删除存档？",Rect2(404,267,625,50),29,RED)
	caption(canvas,selected.name,Rect2(404,317,625,41),22)
	if selected.valid:
		var summary:="%s模式    ·    %s    ·    种子 %s"%[Slots.MODES[selected.mode],time_text(selected),str(selected.seed) if selected.seed!=null else "未记录"]
		caption(canvas,summary,Rect2(404,362,630,34),17,SOFT)
	notice=caption(canvas,"存档和备份将一并删除，无法撤销。",Rect2(404,403,638,40),18,CREAM)
	action(canvas,"取消    Esc",Rect2(404,468,302,59),back)
	action(canvas,"确认删除",Rect2(729,468,304,59),delete_slot,"danger")

func delete_slot():
	if Slots.erase(selected.path):library()
	else:notice.text="删除失败，请检查文件权限。"
