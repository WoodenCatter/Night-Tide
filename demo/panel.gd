extends CanvasLayer
const Frame=preload("res://demo/menu_frame.gd")
const ItemArt=preload("res://demo/item_art.gd")
const WIDTH:=804
const COLUMNS:=[196,98,102,166,162]
const Eco=preload("res://demo/ecology.gd")
const Tackle=preload("res://demo/tackle.gd")
const Laser=preload("res://demo/laser_tuning.gd")
const PURCHASES:=["buy","tackle","module","outfit","tune","patch","boat"]
const MERCHANT_GAP:=6
const MERCHANT_HEIGHT:=48
const BAIT_TYPE:=Eco.RECIPE
const BAIT_YIELD:=Eco.YIELD
var risky_fish=null
const MEAL_FOOD:=45
var g
var screen:ColorRect
var list:VBoxContainer
var scroll:ScrollContainer
var heading:Label
var sub:Label
var counter:Label
var mode:=""
var ident:=-1
var wake:=390
var shop_tab:=0
var withdrawing:=false
var inventory=preload("res://demo/inventory.gd").new()
var picker=preload("res://demo/catch_picker.gd").new()
var art=preload("res://demo/station_art.gd").new()
var shell=Frame.new()
var book=preload("res://demo/field_notes.gd").new()
var offers:Dictionary={}
var pending:Button
var close_button:Button
var footer:HBoxContainer
var top_actions:HBoxContainer

func setup(game):
	g=game
	layer=5
	screen=ColorRect.new()
	screen.color=Color("05192db5")
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(screen)
	screen.add_child(inventory)
	inventory.setup(self)
	inventory.hide()
	screen.add_child(shell)
	shell.configure(g)
	art.menu=self
	art.face=g.font
	art.clip_contents=true
	art.mouse_filter=Control.MOUSE_FILTER_IGNORE
	shell.add_child(art)
	art.position=Frame.RAIL.position
	art.size=Frame.RAIL.size
	shell.add_child(book)
	book.setup(self)
	book.hide()
	shell.add_child(picker)
	picker.setup(self)
	close_button=button(shell,"关闭    Esc","close")
	close_button.position=Frame.CLOSE.position
	close_button.size=Frame.CLOSE.size
	heading=label(shell,"",21)
	heading.position=Vector2(332,104)
	heading.size=Vector2(372,44)
	top_actions=action_bar(704,104,432)
	counter=label(top_actions,"",16,Frame.SOFT)
	scroll=ScrollContainer.new()
	scroll.position=Vector2(332,180)
	scroll.size=Vector2(WIDTH+16,372)
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	shell.add_child(scroll)
	var bar=scroll.get_v_scroll_bar()
	for state in ["scroll","grabber","grabber_highlight","grabber_pressed"]:
		var style:=StyleBoxFlat.new()
		style.bg_color=Color({"scroll":Frame.DEEP,"grabber":"497687","grabber_highlight":Frame.MINT,"grabber_pressed":Frame.WHITE}[state])
		style.set_content_margin_all(3)
		bar.add_theme_stylebox_override(state,style)
	list=VBoxContainer.new()
	list.custom_minimum_size.x=WIDTH
	list.add_theme_constant_override("separation",8)
	scroll.add_child(list)
	sub=label(shell,"",16,Frame.SOFT)
	sub.position=Vector2(308,622)
	sub.size=Vector2(472,44)
	sub.clip_text=true
	footer=action_bar(788,622,372)
	visible=false

func action_bar(x:int,y:int,w:int):
	var bar:=HBoxContainer.new()
	bar.alignment=BoxContainer.ALIGNMENT_END
	bar.add_theme_constant_override("separation",12)
	bar.position=Vector2(x,y)
	bar.size=Vector2(w,44)
	shell.add_child(bar)
	return bar

func label(parent,value:String,pt:=17,color:=Frame.WHITE):
	var node:=Label.new()
	node.text=value
	node.add_theme_font_size_override("font_size",pt)
	node.add_theme_font_override("font",g.font)
	node.add_theme_color_override("font_color",Color(color))
	node.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	node.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(node)
	return node

func button(parent,value:String,code:String,arg:=-1,hot:=false):
	var node:=Button.new()
	node.text=value
	node.focus_mode=Control.FOCUS_NONE
	node.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	node.add_theme_font_override("font",g.font)
	node.add_theme_font_size_override("font_size",16)
	var kind:="hot" if hot else ""
	if code in ["release","risk","eat_risk"]:kind="danger"
	var width:=0
	if parent==footer:width=180
	elif code in PURCHASES or code in ["claim","take","put","cook","bait","risk"]:width=COLUMNS[-1]
	node.custom_minimum_size=Vector2(width,48 if parent==list else 44)
	if mode=="outfitter" and code in PURCHASES:node.custom_minimum_size.y=40
	node.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	for state in ["normal","hover","pressed"]:
		var tones:=Frame.colors(kind,state!="normal",state=="pressed")
		var style:=StyleBoxFlat.new()
		style.bg_color=Color(tones[0])
		style.content_margin_left=9 if code=="trial_layout" else 14
		style.content_margin_right=style.content_margin_left
		node.add_theme_stylebox_override(state,style)
		node.add_theme_color_override("font_color" if state=="normal" else "font_"+state+"_color",Color(tones[1]))
	if code in PURCHASES:
		node.set_meta("caption",value)
		offers[code+str(arg)]=node
	node.pressed.connect(act.bind(code,arg))
	parent.add_child(node)
	return node

func icon(parent,symbol:String,width:=44):
	var graphic=ItemArt.new()
	graphic.symbol=symbol
	graphic.custom_minimum_size=Vector2(width,width)
	graphic.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(graphic)

func strip(height:=60,tint:=Frame.ROW):
	var card:=PanelContainer.new()
	var bg:=StyleBoxFlat.new()
	bg.bg_color=Color(tint)
	bg.content_margin_left=16
	bg.content_margin_right=16
	bg.content_margin_top=7 if height==58 else 8
	if mode=="outfitter":bg.content_margin_top=4
	bg.content_margin_bottom=bg.content_margin_top
	card.add_theme_stylebox_override("panel",bg)
	card.custom_minimum_size=Vector2(WIDTH,height)
	list.add_child(card)
	var r:=HBoxContainer.new()
	r.add_theme_constant_override("separation",12)
	card.add_child(r)
	return r

func row(text:String,symbol:=""):
	var r=strip(MERCHANT_HEIGHT if mode=="outfitter" else (68 if mode=="trade" else 60))
	if symbol!="":icon(r,symbol,40 if mode=="outfitter" else 44)
	var left=label(r,text)
	left.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	return r

func trial_buttons():
	var reason:String=g.trial.unavailable(g)
	if not reason.is_empty():
		label(row("测试刷怪"),reason,15,Frame.SOFT)
		return
	for i in g.life.PROFILES.size():
		var rules=g.life.PROFILES[i]
		var caption:String=rules.title+(" · %d 击"%rules.strikes if rules.strikes else " · 持续")
		var pick=button(top_actions,caption,"trial_profile",i,g.trial.profile==i)
		pick.tooltip_text="切换后重开本轮测试" if g.trial.active else "仅影响刷怪测试"
	if not g.sea.far_island():
		var scenes=row("测试布局")
		scenes.add_theme_constant_override("separation",5)
		for i in g.trial.TITLES.size():
			var scene=button(scenes,g.trial.TITLES[i],"trial_layout",i,i==g.trial.layout)
			scene.custom_minimum_size.x=91
			scene.tooltip_text=g.trial.TIPS[i]
	var options=row("重新刷怪" if g.trial.active else "测试刷怪")
	for n in g.trial.COUNTS:
		var option=button(options,"%d 只"%n if n else "完整潮鸣","trial",n,g.trial.active and n==g.trial.count)
		option.custom_minimum_size.x=95 if n else 124
		option.tooltip_text="临时战斗，结束后恢复建筑、物品和生命值"

func section(text:String):
	var t=label(list,text,16,Frame.SOFT)
	t.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	t.add_theme_constant_override("line_spacing",4)
	t.custom_minimum_size.y=32

func note(value:String,accent:=Frame.SOFT):
	sub.text=value
	sub.add_theme_color_override("font_color",Color(accent))

func page(name_text:String,slug:String,caption:String,tip:="",status:=""):
	shell.page_title=name_text
	shell.english=slug
	heading.text=caption
	counter.text=status
	counter.visible=status!=""
	note(tip)
	shell.queue_redraw()

func clear_nodes(parent,keep=null):
	for child in parent.get_children():
		if child==keep:continue
		parent.remove_child(child)
		child.queue_free()

func cell(parent,text:String,index:int,align:=HORIZONTAL_ALIGNMENT_RIGHT,head:=false):
	var t=label(parent,text,15 if head else 16,Frame.SOFT if head else Frame.WHITE)
	t.custom_minimum_size.x=COLUMNS[index]
	if index==3:t.custom_minimum_size.x-=16
	t.horizontal_alignment=align
	if index==3:
		var inset:=Control.new()
		inset.custom_minimum_size.x=4
		parent.add_child(inset)
	return t

func table_head(result:String):
	var r=strip(40,Frame.DEEP)
	cell(r,"鱼种",0,HORIZONTAL_ALIGNMENT_LEFT,true)
	cell(r,"体长",1,HORIZONTAL_ALIGNMENT_RIGHT,true)
	cell(r,"重量",2,HORIZONTAL_ALIGNMENT_RIGHT,true)
	cell(r,result,3,HORIZONTAL_ALIGNMENT_RIGHT,true)
	cell(r,"操作",4,HORIZONTAL_ALIGNMENT_CENTER,true)

func fish_row(f,i:int,code:String):
	var r=strip(58)
	var name_box:=HBoxContainer.new()
	name_box.custom_minimum_size.x=COLUMNS[0]
	name_box.add_theme_constant_override("separation",10)
	r.add_child(name_box)
	icon(name_box,ItemArt.catch_icon(f))
	label(name_box,g.school.FISH[f.kind])
	if f.locked:icon(name_box,"lock",22)
	cell(r,"%.1f cm"%f.cm,1)
	cell(r,"%.2f kg"%f.kg,2)
	var result:="%d CR"%g.school.price(f)
	if code=="cook":result="饱食  +%d"%MEAL_FOOD
	if code=="bait":result="%s  × %d"%[g.school.BAIT[BAIT_TYPE[f.kind]],BAIT_YIELD[f.kind]]
	if Eco.toxic(f):
		cell(r,"饱食 +%d  生命 −%d"%[Eco.TOXIC_MEAL,Eco.TOXIC_DAMAGE] if code=="cook" else "有毒 · 禁售",3).add_theme_color_override("font_color",Color(Frame.RED))
		if code=="cook":
			button(r,"查看风险","risk",i)
			return
	var amount=cell(r,result,3) if not Eco.toxic(f) else null
	if amount:amount.add_theme_color_override("font_color",Color(Frame.GOLD if code in ["put","take"] else Frame.MINT))
	var caption:String={"cook":"烤制并食用","bait":"制作鱼饵","take":"取回","put":"存入"}[code]
	button(r,caption,code,i,code!="take")

func catch_list(item):
	var s=g.s
	var code:String={2:"put",4:"cook",5:"put",6:"bait"}[item.k]
	var slug:String={2:"STORAGE",4:"GRILL",5:"AQUARIUM",6:"BAIT MAKER"}[item.k]
	var name_text:String={2:"仓储管理",4:"烤鱼",5:"观赏鱼管理",6:"制作鱼饵"}[item.k]
	var title_text:String={2:"存取渔获",4:"选择食材",5:"存取观赏鱼",6:"选择原料"}[item.k]
	page(name_text,slug,title_text,"仅可加工未锁定的原生渔获" if code!="put" else "转存后保留每条鱼的尺寸与锁定状态")
	if item.k==2:
		chest(item)
		return
	if item.k==5:
		section("观赏鱼缸    %d / 4"%item.stored.size())
		if not item.stored.is_empty():
			table_head("收购价")
			for i in item.stored.size():fish_row(item.stored[i],i,"take")
		section("背包    %d / %d"%[s.bag.size(),s.capacity])
	var ids:=[]
	for i in s.bag.size():
		var it=s.bag[i]
		if code!="put" and it.locked:continue
		if code in ["cook","bait"] and Eco.is_echo(it.kind):continue
		if code=="bait" and not Eco.can_process(it):continue
		ids.append(i)
	counter.text=("背包渔获    %d 条" if code=="put" else "背包可用    %d 条")%ids.size()
	counter.show()
	if ids.is_empty():
		var empty:="背包里还没有鱼，去弧沙湾试试吧。"
		if not s.bag.is_empty():empty="带毒的鱼、回声鱼和已锁定的鱼不能制饵。" if code=="bait" else "回声鱼和已锁定的渔获无法加工。"
		row(empty,"rod")
		return
	if code=="bait":
		note("过滤带毒、锁定和回声鱼。砾颚鱼可制鱼肉条。")
		button(footer,"批量制饵","pick")
	if code=="cook":
		if risky_fish:
			note("绯膜毒素烤后仍在，生命 −%d，饱食 +%d。"%[Eco.TOXIC_DAMAGE,Eco.TOXIC_MEAL],Frame.RED)
			button(footer,"取消","cancel_risk")
			button(footer,"仍要食用","eat_risk")
		else:note("普通烤鱼恢复 45 饱食，红字标记的鱼有毒。")
	table_head({"cook":"效果","bait":"产出"}.get(code,"收购价"))
	for i in ids:fish_row(s.bag[i],i,code)

func chest(item):
	var s=g.s
	var source:Array=item.stored if withdrawing else s.bag
	var room:int=s.capacity-s.bag.size() if withdrawing else 30-item.stored.size()
	button(top_actions,"背包   %d / %d"%[s.bag.size(),s.capacity],"source",0,not withdrawing)
	button(top_actions,"储藏箱   %d / 30"%item.stored.size(),"source",1,withdrawing)
	heading.text="从储藏箱取回" if withdrawing else "从背包存入"
	if source.is_empty():
		row("储藏箱里还没有鱼" if withdrawing else "背包里还没有鱼","kit2" if withdrawing else "bag")
		return
	table_head("收购价")
	var batch:=0
	for i in source.size():
		fish_row(source[i],i,"take" if withdrawing else "put")
		if not source[i].locked and batch<room:batch+=1
	if batch>0:button(footer,"挑选转存","pick")
	if room<=0:
		note("背包已满" if withdrawing else "储藏箱已满",Frame.GOLD)
	elif batch>0:
		note("批量操作按列表顺序进行，跳过已锁定的鱼")
		button(footer,("批量取回" if withdrawing else "批量存入")+"   × %d"%batch,"batch",-1,true)
	else:note("已锁定的鱼可以逐条转存")

func transfer_batch(item)->int:
	var s=g.s
	var source:Array=item.stored if withdrawing else s.bag
	var target:Array=s.bag if withdrawing else item.stored
	var cap:int=s.capacity if withdrawing else 30
	var before:=target.size()
	var i:=0
	while i<source.size() and target.size()<cap:
		if source[i].locked:i+=1
		else:target.append(source.pop_at(i))
	return target.size()-before

func fill(reset:=false):
	picker.hide()
	pending=null
	offers.clear()
	inventory.visible=mode in ["bag","print"]
	shell.visible=not inventory.visible
	if inventory.visible:
		inventory.refresh(reset)
		return
	book.visible=mode=="journal"
	art.visible=not book.visible
	scroll.visible=not book.visible
	clear_nodes(list)
	# The largest travelling stock is five goods, a boat and an upgrade.
	list.add_theme_constant_override("separation",MERCHANT_GAP if mode=="outfitter" else 8)
	clear_nodes(top_actions,counter)
	clear_nodes(footer)
	var s=g.s
	var kit=g.home
	var item=kit.find_id(ident)
	art.page=mode
	art.queue_redraw()
	close_button.visible=true
	if mode in ["sleep","store","pick"] and not item:
		g.close_panel()
		return
	match mode:
		"outfitter":g.rover.shop(self)
		"pause":
			if g.has_meta("crowd_lab"):
				page("涉岸体测试","AI LAB","独立场景","测试进度不保存")
				button(list,"继续测试","close",-1,true)
				section("T   重播炮台侧击      F4   群体分析      P   自动 / 串行 / 并行")
				section("[ / ]   选择 10、50、100、200 或 500 只      反斜杠   重置怪群")
				section("按 F8 停止测试，按 F5 启动正常游戏。")
				return
			if g.trial.active:
				page("刷怪测试","AI TEST","测试中","结束后恢复原进度，测试期间不保存")
				button(list,"继续战斗","close",-1,true)
				trial_buttons()
				if not g.life.outer_raid and g.trial.layout!=g.trial.WRECK:button(list,"模拟外墙缺口","trial_breach")
				button(list,"结束测试并恢复进度","end_trial")
				return
			page("暂停值班","PAUSE","游戏选项","练习进度不保存" if g.practice else "%s模式   ·   %s"%[g.Slots.MODES[s.mode],s.get("slot_name","原有存档")])
			var actions=HBoxContainer.new()
			actions.add_theme_constant_override("separation",10)
			list.add_child(actions)
			var resume=button(actions,"继续值班","close",-1,true)
			var save=button(actions,"结束练习" if g.practice else "手动保存","practice" if g.practice else "save")
			for action in [resume,save]:
				action.custom_minimum_size.y=48
				action.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			button(top_actions,"测试   +1,000 CR","test_credit")
			trial_buttons()
			if s.mode==0:button(list,"和平模式    "+("开" if s.calm else "关"),"calm")
			button(list,"返回起降坪","rescue")
			if not g.practice:
				button(footer,"重温入职","practice",-1,true)
				button(footer,"保存并返回主界面","title")
		"store":catch_list(item)
		"sell","pick":
			art.hide()
			scroll.hide()
			if mode=="sell":picker.start(picker.SELL,null)
			elif item.k==6:picker.start(picker.BAIT,item)
			elif item.k==2:picker.start(picker.TAKE if withdrawing else picker.PUT,item)
		"sleep":
			page("休息","REST","睡眠安排","闹钟、潮鸣和补给机都可能提前叫醒你")
			if g.day()==1:
				note("明早 06:30，补给机会叫醒你。")
				button(list,"睡一大觉","sleep",-1,true)
			else:
				var r=row(("次日 " if wake<=g.minute() else "今天 ")+"%02d:%02d"%[wake/60,wake%60])
				button(r,"− 30 分","alarm",-30)
				button(r,"+ 30 分","alarm",30)
				button(list,"设置闹钟并睡觉","timed",-1,true)
				button(list,"睡到自然醒"+("  ·  保留已有闹钟" if s.alarm>0 else ""),"sleep")
				if s.alarm>0:button(list,"取消闹钟  "+g.format_time(s.alarm),"off")
				if g.minute()<1080:button(list,"休息至日落  18:00","dusk")
		"journal":book.show_entry()
		"trade":
			page("补给站","SUPPLY","补给与交易","停靠时间    06:30 – 08:00")
			if s.claim!=g.day():
				var supply=row("口粮 ×1   基础饵 ×20   修补套件 ×1","meal")
				label(supply,"免费配给",16,Frame.MINT)
				button(supply,"领取","claim",-1,true)
			var trading:bool=s.taught or s.claim==g.day()
			if not trading:
				section("领完配给，回去看看昨晚舱外的动静留下了什么。")
			else:
				button(footer,"挑选出售","sell")
				for it in s.bag:
					if not it.locked and not Eco.toxic(it):
						button(footer,"预选全部","sellall")
						break
				for i in 2:
					button(top_actions,["渔具与补给","扩建与家具"][i],"shop_tab",i,shop_tab==i)
			var stock=["基础饵 ×10","藻团 ×10","夜光虾 ×5","口粮","急救包","远岸竿  ·  %d 米"%g.school.UPGRADED_RANGE,"背包扩至 32 格"]
			for i in (stock.size() if shop_tab==0 and trading else 0):
				if i==5 and s.rod:
					var tier:=Tackle.level(s)+1
					if tier<=Tackle.PRICES.size():
						purchase_row(Tackle.NAMES[tier]+"  ·  "+Tackle.PERKS[tier],"rod"+str(tier),Tackle.PRICES[tier-1],"tackle",tier)
					continue
				if i==6 and s.capacity==32:continue
				var key:String=["bait1","bait2","bait3","meal","med","rodplus","bag"][i]
				purchase_row(stock[i],key,COST[i],"buy",i,false)
				if i==0 and g.sea.state.tier==0:
					purchase_row("近岸艇  ·  外海易损  /  耐久 100","boat",g.sea.PRICE[1],"boat",1)
			if trading and shop_tab==1:
				purchase_row("修补套件","patch",2,"patch",0)
				for i in kit.TURRET:
					purchase_row(kit.NAMES[i],"kit"+str(i),kit.module_price(i),"module",i)

func purchase_row(name_text:String,key:String,price:int,code:String,i:int,hot:=false):
	var r=row(name_text,key)
	label(r,"%d CR"%price,17,Frame.GOLD)
	return button(r,"购买",code,i,hot)

const COST=[1,3,5,3,6,35,25]
func open(which:String,id:=-1):
	g.seat.fast=false
	risky_fish=null
	g.normalize_records()
	if which=="journal":
		book.from_bag=visible and mode=="bag"
		book.hover=-1
		book.web_stack.clear()
		book.node_hover=-1
		book.bait_hover=-1
		book.web=false
		book.gilded=false
		if book.from_bag and not inventory.items.is_empty() and inventory.items[inventory.pick].cat==1:
			var selected=g.s.bag[inventory.items[inventory.pick].id]
			book.kind=selected.kind
			book.gilded=selected.get("gold",false)
		elif g.school.landed_timer>0.:
			book.kind=g.school.last_fish.kind
			book.gilded=g.school.last_fish.get("gold",false)
		elif g.s.tracked>=0:book.kind=g.s.tracked
	g.school.dismiss_card()
	visible=true
	mode=which
	ident=id
	if mode=="sleep":wake=390
	if mode=="store":
		var unit=g.home.find_id(id)
		withdrawing=unit and unit.k==2 and not unit.stored.is_empty() and (g.s.bag.is_empty() or unit.stored.size()==30)
	scroll.scroll_vertical=0
	if DisplayServer.get_name()!="headless":Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	fill(true)

func warn(text:String):
	note(text,"ffab91")
	g.tone(155,.12)

func clear_confirmation():
	if is_instance_valid(pending):
		pending.text=pending.get_meta("caption")
		pending.remove_theme_color_override("font_color")
		pending.remove_theme_color_override("font_hover_color")
	pending=null

func confirm_offer(code:String,arg:int)->bool:
	var offer:Button=offers.get(code+str(arg))
	if not visible or not offer or offer.disabled:return false
	var confirmed:=pending==offer
	clear_confirmation()
	if not confirmed:
		pending=offer
		if code=="boat":
			note("交付至南岸栈桥   ·   "+("近岸艇在外海持续损耗" if arg==1 else "远航艇耐久 180，替换当前船只"),Frame.GOLD)
		if code=="outfit":
			var product:Array=g.rover.STOCK[arg]
			note("%s    ·    %d CR"%[product[0],product[2]],Frame.GOLD)
		if code=="tackle":
			note("%s → %s    ·    保留已有改装"%[Tackle.label(g.s),Tackle.NAMES[arg]],Frame.GOLD)
		if code=="tune":
			note("激光器  ·  "+Laser.PARTS[arg-1]+"    /    保留已有配件",Frame.GOLD)
		offer.text="确认购买"
		offer.add_theme_color_override("font_color",Color(Frame.GOLD))
		offer.add_theme_color_override("font_hover_color",Color(Frame.GOLD))
	return confirmed

func act(code:String,arg:=-1):
	if code in PURCHASES:
		if not confirm_offer(code,arg):return
	else:clear_confirmation()
	var s=g.s
	var kit=g.home
	var item=kit.find_id(ident)
	var receipt:=""
	match code:
		"close":
			g.close_panel()
			return
		"web":
			book.leave_web_hover()
			book.web=not book.web
			fill()
			return
		"coat":
			book.gilded=not book.gilded
			fill()
			return
		"mark":
			g.s.tracked=-1 if g.s.tracked==arg else arg
			g.close_panel()
			g.note("已取消钓点标记" if g.s.tracked<0 else "已标记   "+g.school.FISH[arg]+"   ·   M 查看地图")
			g.tone(740.,.09)
			return
		"fit_bait":
			if s.supply[arg]<=0:
				warn("用砾颚鱼、彩釉鲹或锚尾鲈制作鱼肉条" if arg==Eco.STRIP else "鱼饵不足，先到补给站购买或用制饵机制作")
				return
			s.bait=arg
			receipt="已装好"+g.school.BAIT[arg]+"    ·    下次抛竿时使用"
		"shop_tab":
			shop_tab=arg
			scroll.scroll_vertical=0
			fill()
			return
		"save":
			if g.save_game():note("已保存   ·   "+g.time_text(),Frame.MINT)
			else:warn("未能保存，请检查本地磁盘")
			return
		"bag":
			if mode=="journal" and book.from_bag:
				mode="bag"
				inventory.over=""
				fill()
			else:
				inventory.category=0
				open("bag")
			return
		"pick_all":
			picker.choose_group()
			return
		"pick_none":
			picker.selected.clear()
			picker.update_summary()
			return
		"pick_back":
			picker.back()
			return
		"pick_confirm":
			picker.commit()
			return
		"sellall":
			open("sell")
			picker.choose_group()
			return
		"trade","journal","sell","pick":
			open(code,ident)
			return
		"practice":
			if mode=="pause":g.switch_practice()
			return
		"title":
			if mode=="pause" and not g.practice and not g.trial.active:g.return_to_title()
			return
		"rescue":
			g.close_panel()
			g.sea.return_home()
			return
		"tune":
			if mode!="outfitter" or not g.rover.visible or not g.has_laser() or arg!=s.laser_tier+1:return
			if not Laser.install(s,arg):
				warn("余额不足")
				return
			g.hands.mount_mods()
			g.receipts.gain(Laser.icon(arg),Laser.PARTS[arg-1])
			receipt="已装配%s    ·    余额 %d CR"%[Laser.PARTS[arg-1],s.money]
		"outfit":
			if mode!="outfitter":return
			receipt=g.rover.buy(arg)
			if receipt=="余额不足":
				warn(receipt)
				return
			if receipt=="":return
		"trial_layout":
			if mode!="pause" or g.sea.far_island() or arg<0 or arg>=g.trial.TITLES.size() or arg==g.trial.layout:return
			if g.trial.active:
				var reason:String=g.trial.start(g,g.trial.count,arg)
				if reason!="":warn(reason)
			else:
				g.trial.layout=arg
				fill()
				note(g.trial.TIPS[arg]+"    ·    选择下方数量开始")
			return
		"trial_profile":
			if mode!="pause" or arg not in [0,1] or arg==g.trial.profile:return
			g.trial.profile=arg
			if g.trial.active:
				var reason:String=g.trial.start(g,g.trial.count)
				if reason!="":warn(reason)
			else:fill()
			return
		"trial":
			if mode!="pause":return
			var reason:String=g.trial.start(g,arg)
			if reason!="":warn(reason)
			return
		"trial_breach":
			if mode!="pause" or not g.trial.active:return
			var reason:String=g.trial.breach(g)
			if reason!="":warn(reason)
			return
		"end_trial":
			if mode!="pause" or not g.trial.active:return
			g.trial.stop(g)
			g.close_panel()
			return
		"test_credit":
			if mode!="pause":return
			s.money+=1000
			receipt="测试金币已到账    ·    余额 %d CR"%s.money
		"calm":
			if s.mode!=0:return
			s.calm=not s.calm
			if s.calm and g.life.raid>=0.:g.life.finish(false)
		"place","undo","redo":
			g.close_panel()
			if code=="place":
				g.hands.equip(3,false)
				kit.begin(arg)
			else:kit.replay(code=="redo")
			return
		"alarm":wake=posmod(wake+arg,1440)
		"off":s.alarm=-1.
		"sleep","dusk","timed":
			var t:float=1080. if code=="dusk" else wake
			if t<=g.minute():t+=1440.
			g.close_panel()
			g.life.begin_sleep(-1. if code=="sleep" else (g.day()-1)*1440.+t)
			return
		"claim":
			if s.claim==g.day():return
			g.message_timer=0.
			if not s.taught:receipt="配给已领取   ·   回居住舱外查看昨晚留下的痕迹。"
			g.receipts.gain("meal","口粮")
			g.receipts.gain("bait1","基础饵",20)
			s.patches+=1
			g.receipts.gain("patch","修补套件")
			s.claim=g.day()
			s.supply[1]+=20
			s.meals+=1
		"boat":
			if (arg==1 and mode=="trade" and g.terminal_ready()) or (arg==2 and mode=="outfitter" and g.rover.visible):
				receipt=g.sea.purchase(arg)
		"patch":
			if s.money<2:
				warn("信用点不足")
				return
			s.money-=2
			s.patches+=1
			g.receipts.gain("patch","修补套件")
			receipt="已购入修补套件   ·   持有 %d 份"%s.patches
		"tackle":
			if mode!="trade" or not s.rod or arg!=Tackle.level(s)+1:return
			if not Tackle.upgrade(s,arg):
				warn("信用点不足")
				return
			g.school.refresh_tackle()
			g.receipts.gain(Tackle.icon(s),Tackle.label(s))
			receipt="已装配%s    ·    余额 %d CR"%[Tackle.label(s),s.money]
		"buy","module":
			if code=="buy" and ((arg==5 and s.rod) or (arg==6 and s.capacity>=32)):return
			if code=="module" and arg>=kit.TURRET:return
			var price:int=COST[arg] if code=="buy" else kit.module_price(arg)
			if s.money<price:
				warn("信用点不足，卖掉几条鱼再来吧")
				return
			s.money-=price
			if code=="module":
				s.kit[arg]+=1
				g.receipts.gain("kit"+str(arg),kit.NAMES[arg]+"模块")
			else:
				var purchased:String=["基础饵","藻团","夜光虾","口粮","急救包","远岸竿","背包扩容"][arg]
				var count:int=[10,10,5,1,1,1,1][arg]
				g.receipts.gain(["bait1","bait2","bait3","meal","med","rodplus","bag"][arg],purchased,count)
				receipt="已购入%s × %d    ·    余额 %d CR"%[purchased,count,s.money]
				match arg:
					0:
						s.supply[1]+=10
					1:s.supply[2]+=10
					2:s.supply[3]+=5
					3:s.meals+=1
					4:s.med+=1
					5:s.rod=true
					6:s.capacity=32
		"eat","med":
			g.close_panel()
			g.hands.begin_use(4 if code=="eat" else 5)
			return
		"source":
			withdrawing=arg==1
			scroll.scroll_vertical=0
			fill()
			return
		"batch":
			if mode!="store" or not item or item.k!=2:return
			var count:=transfer_batch(item)
			if count:kit.refresh_furniture(item)
			receipt=("已取回" if withdrawing else "已存入")+" %d 条鱼    ·    已跳过锁定的鱼"%count
		"take":
			if s.bag.size()>=s.capacity:
				warn("背包已满")
				return
			s.bag.append(item.stored.pop_at(arg))
			kit.refresh_furniture(item)
		"lock":s.bag[arg].locked=not s.bag[arg].locked
		"put":
			if item.stored.size()>=(4 if item.k==5 else 30):
				warn("已放满")
				return
			item.stored.append(s.bag.pop_at(arg))
			kit.refresh_furniture(item)
		"cancel_risk":
			risky_fish=null
			fill()
			return
		"risk","cook","bait","release","eat_risk":
			if code=="eat_risk":
				if mode!="store" or not item or item.k!=4 or not risky_fish:return
				for i in s.bag.size():
					if is_same(s.bag[i],risky_fish):arg=i
				risky_fish=null
			if arg<0 or arg>=s.bag.size():return
			var f=s.bag[arg]
			if f.locked:return
			if code in ["cook","bait"] and Eco.is_echo(f.kind):return
			if code=="bait" and not Eco.can_process(f):return
			if code in ["risk","cook","eat_risk"] and s.food>=100.:
				warn("你已经吃饱了")
				return
			if code in ["risk","cook"] and Eco.toxic(f):
				risky_fish=f
				fill()
				return
			if code=="risk" or (code=="eat_risk" and not Eco.toxic(f)):return
			risky_fish=null
			if code in ["cook","eat_risk"]:
				g.close_panel()
				g.hands.begin_use(g.hands.GRILLED,f)
				return
			s.bag.remove_at(arg)
			if code=="release":
				g.school.EchoStock.release(s,f)
				receipt="已放生"+g.school.FISH[f.kind]
			else:
				var bait:int=BAIT_TYPE[f.kind]
				s.supply[bait]+=BAIT_YIELD[f.kind]
				g.receipts.gain("bait"+str(bait),g.school.BAIT[bait],BAIT_YIELD[f.kind])
				receipt="已制作 %s × %d    ·    库存 %d"%[g.school.BAIT[bait],BAIT_YIELD[f.kind],s.supply[bait]]
	g.tone(552,.08)
	g.save_game()
	fill()
	if code=="module":note("已购入%s    ·    可用 %d 枚    ·    余额 %d CR"%[kit.NAMES[arg],s.kit[arg],s.money],Frame.MINT)
	if receipt!="":note(receipt,Frame.MINT)


