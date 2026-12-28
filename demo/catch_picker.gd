extends "res://demo/item_art.gd"

# Each slot refers to one individual. Never sort or edit the live bag while
# drafting a sale, a bait recipe or a transfer.
const Frame=preload("res://demo/menu_frame.gd")
const SELL:="sell"
const BAIT:="bait"
const PUT:="put"
const TAKE:="take"
const ACTIONS:={SELL:"出售",BAIT:"制作",PUT:"存入",TAKE:"取回"}
var menu
var rod
var job:=""
var snapshot:Array=[]
var selected:={}
const PER_PAGE:=7
var page:=0
var groups:=[]
func page_count()->int:
	return maxi(1,ceili(groups.size()/float(PER_PAGE)))

func page_range()->Array:
	return range(page*PER_PAGE,mini((page+1)*PER_PAGE,groups.size()))

func page_turn(direction:int):
	page=posmod(page+direction,page_count())
	dragging=false
	focus_cell(-1)
	queue_redraw()
var available:=[]
var limit:=0
var total_available:=0
var drag_at:=Vector2.ZERO
var hover:=-1
var dragging:=false
var adding:=false
var confirm:Button
var income:=0
var weight:=0.
var yield_by_bait:=[]
var counts:=[]

func setup(panel):
	menu=panel
	rod=menu.g.school
	face=menu.g.font
	size=Vector2(1160,576)
	mouse_exited.connect(func():focus_cell(-1))
	hide()

func source(item)->Array:
	return item.stored if job==TAKE else menu.g.s.bag

func capacity(item)->int:
	var s=menu.g.s
	if job==TAKE:return s.capacity-s.bag.size()
	if job==PUT:return 30-item.stored.size()
	return s.bag.size()

func eligible(f)->bool:
	if f.locked:return false
	if job==BAIT:return rod.Eco.can_process(f)
	return job!=SELL or not rod.Eco.toxic(f)

func start(action:String,item):
	job=action
	snapshot=source(item).duplicate()
	selected.clear()
	hover=-1
	dragging=false
	page=0
	groups=range(rod.FISH.size())
	if job==BAIT:groups=groups.filter(func(k):return not rod.Eco.is_echo(k))
	available.resize(rod.FISH.size())
	available.fill(0)
	total_available=0
	for f in snapshot:
		if eligible(f):
			total_available+=1
			available[f.kind]+=1
	# Start on the first page with something the player can act on.
	for j in groups.size():
		if available[groups[j]]>0:
			page=floori(j/float(PER_PAGE))
			break
	limit=mini(total_available,capacity(item))
	match job:
		SELL:menu.page("出售渔获","FISH MARKET","背包渔获")
		BAIT:menu.page("批量制饵","BAIT MAKER","选择原料")
		PUT:menu.page("存入储藏箱","STORAGE","从背包存入")
		TAKE:menu.page("取回渔获","STORAGE","从储藏箱取回")
	menu.button(menu.top_actions,"全选" if limit==total_available else "选至装满","pick_all")
	menu.button(menu.top_actions,"清空","pick_none")
	menu.button(menu.footer,"返回补给站" if job==SELL else "返回列表","pick_back")
	confirm=menu.button(menu.footer,"确认","pick_confirm",-1,true)
	var disabled:StyleBoxFlat=confirm.get_theme_stylebox("normal").duplicate()
	disabled.bg_color=Color(Frame.SECONDARY)
	confirm.add_theme_stylebox_override("disabled",disabled)
	confirm.add_theme_color_override("font_disabled_color",Color(Frame.SOFT))
	show()
	update_summary()

func update_summary():
	income=0
	weight=0.
	yield_by_bait.resize(rod.BAIT.size())
	yield_by_bait.fill(0)
	counts.resize(rod.FISH.size())
	counts.fill(0)
	for i in selected:
		var f=snapshot[i]
		counts[f.kind]+=1
		weight+=f.kg
		income+=rod.price(f)
		if job==BAIT:yield_by_bait[menu.BAIT_TYPE[f.kind]]+=menu.BAIT_YIELD[f.kind]
	menu.counter.text="已选   %d / %d 条"%[selected.size(),limit]
	menu.counter.show()
	confirm.text="确认"+ACTIONS[job]
	if selected.size():confirm.text+="   %d 条"%selected.size()
	confirm.disabled=selected.is_empty()
	confirm.mouse_default_cursor_shape=Control.CURSOR_ARROW if confirm.disabled else Control.CURSOR_POINTING_HAND
	describe()
	queue_redraw()

func choose_group(kind:=-1):
	var remove:bool=kind>=0 and counts[kind]==available[kind]
	for i in snapshot.size():
		var f=snapshot[i]
		if not eligible(f) or (kind>=0 and f.kind!=kind):continue
		if remove:selected.erase(i)
		elif selected.size()<limit:selected[i]=true
	update_summary()

func describe():
	if hover>=0 and hover<snapshot.size():
		var f=snapshot[hover]
		var info:String="%s   %.1f cm   /   %.2f kg"%[rod.FISH[f.kind],f.cm,f.kg]
		if f.has("recovery_tag"):info+="    ·    "+str(f.recovery_tag)
		if rod.Eco.toxic(f):info+="    ·    有毒 · 不能出售或制饵"
		elif f.locked:info+="    ·    已锁定"
		elif not eligible(f):info+="    ·    无法制饵"
		elif job==BAIT:info+="    ·    %s × %d"%[rod.BAIT[menu.BAIT_TYPE[f.kind]],menu.BAIT_YIELD[f.kind]]
		else:
			info+="    ·    %d CR"%rod.price(f)
			if rod.price(f)>rod.VALUE[f.kind]:info+="（含加价）"
		menu.note(info)
	elif limit==0:
		menu.note("背包里还没有鱼，去弧沙湾试试吧" if snapshot.is_empty() else "无可用渔获，请检查锁定与毒性标记")
	elif job in [TAKE,PUT] and selected.size()==limit and limit<total_available:
		menu.note("已达到剩余容量，取消勾选可以换一条鱼",GOLD)
	else:
		menu.note("点击或拖动多选    ·    左侧按种类选择    ·    跳过已锁定")

func slot(i:int)->Rect2:
	return Rect2(332+(i%8)*101.5,180+(i/8)*95,93.5,87)

func group_rect(i:int)->Rect2:
	var step:=30. if job==BAIT else 36.
	return Rect2(40,155+(i%PER_PAGE)*step,236,step-3.)

func locate(p:Vector2)->int:
	for i in page_range():
		if group_rect(i).has_point(p) and available[groups[i]]:return 32+groups[i]
	for i in snapshot.size():
		if slot(i).has_point(p):return i
	return -1

func focus_cell(i:int):
	if hover==i or not visible:return
	hover=i
	mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND if i>=32 or (i>=0 and eligible(snapshot[i])) else Control.CURSOR_ARROW
	describe()
	queue_redraw()

func paint(i:int):
	if i<0 or i>=snapshot.size() or not eligible(snapshot[i]):return
	if adding and selected.size()<limit:selected[i]=true
	elif not adding:selected.erase(i)
	update_summary()

func _gui_input(event:InputEvent):
	if event is InputEventMouseMotion:
		var index:=locate(event.position)
		if not (event.button_mask&MOUSE_BUTTON_MASK_LEFT):dragging=false
		if dragging:
			# Traverse intermediate cells even when a fast swipe skips input frames.
			var steps:=maxi(1,ceili(drag_at.distance_to(event.position)/28.))
			for j in range(1,steps+1):
				var hit:=locate(drag_at.lerp(event.position,float(j)/steps))
				if hit!=hover and selected.has(hit)!=adding:paint(hit)
			drag_at=event.position
		focus_cell(index)
	elif event is InputEventMouseButton:
		accept_event()
		if event.pressed and event.position.x<287 and page_count()>1:
			if event.button_index in [MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_UP]:
				page_turn(1 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1)
				return
			if event.button_index==MOUSE_BUTTON_LEFT and Rect2(150,106,125,45).has_point(event.position):
				page_turn(-1 if event.position.x<212 else 1)
				return
		if event.pressed and event.button_index==MOUSE_BUTTON_RIGHT:
			back()
			return
		if event.button_index!=MOUSE_BUTTON_LEFT:return
		dragging=false
		if not event.pressed:return
		var index:=locate(event.position)
		focus_cell(index)
		if index>=32:choose_group(index-32)
		elif index>=0 and eligible(snapshot[index]):
			dragging=true
			drag_at=event.position
			adding=not selected.has(index)
			paint(index)

func back():
	if job==SELL:menu.open("trade")
	else:
		menu.mode="store"
		menu.fill()

func commit():
	if not is_visible_in_tree() or selected.is_empty():return
	var item=menu.g.home.find_id(menu.ident)
	var s=menu.g.s
	if job!=SELL and not item:return
	var live:=source(item)
	# Validate before touching a stack. Two identical-sized catches can have
	# different lock states or histories, so compare their identities.
	var valid:=selected.size()<=capacity(item) and live.size()==snapshot.size()
	for i in selected:
		if not valid or not is_same(live[i],snapshot[i]) or not eligible(live[i]):
			menu.warn("渔获已变动，请返回重新选择")
			return
	update_summary()
	var total:=selected.size()
	if job in [PUT,TAKE]:
		var destination:Array=s.bag if job==TAKE else item.stored
		for i in live.size():
			if selected.has(i):destination.append(live[i])
	for i in range(live.size()-1,-1,-1):
		if selected.has(i):live.remove_at(i)
	var receipt:="已%s %d 条鱼"%[ACTIONS[job],total]
	if job==SELL:
		s.money+=income
		receipt+="    ·    收入 %d CR"%income
	elif job==BAIT:
		var results:=PackedStringArray()
		for b in range(1,rod.BAIT.size()):
			s.supply[b]+=yield_by_bait[b]
			menu.g.receipts.gain("bait"+str(b),rod.BAIT[b],yield_by_bait[b])
			if yield_by_bait[b]:results.append("%s × %d"%[rod.BAIT[b],yield_by_bait[b]])
		receipt="已制作    "+"    ".join(results)
	else:menu.g.home.refresh_furniture(item)
	menu.g.tone(552.,.08)
	menu.g.save_game()
	back()
	menu.note(receipt,MINT)

func _draw():
	if not visible or job=="":return
	plate(Frame.RAIL,Frame.CARD)
	title(46,133,"按种类选择",18)
	plate(Rect2(157,109,118,34),Frame.ROW)
	title(157,133,"‹   %d / %d   ›"%[page+1,page_count()],17,MINT,118,HORIZONTAL_ALIGNMENT_CENTER)
	for j in page_range():
		var k:int=groups[j]
		var r:=group_rect(j)
		var on:bool=counts[k]>0
		var y:=r.get_center().y
		plate(r,Frame.SECONDARY if hover==32+k else ("1b514f" if on else Frame.ROW),MINT if on else "")
		icon("fish"+str(k),Vector2(68,y),.5 if groups.size()>7 else .68)
		title(95,y+6,rod.FISH[k],16,WHITE if available[k] else Frame.SOFT)
		title(191,y+6,"%d / %d"%[counts[k],available[k]],16,MINT if on else Frame.SOFT,71,HORIZONTAL_ALIGNMENT_RIGHT)
	if job==BAIT:
		title(46,395,"预计产出",17)
		title(183,395,"库存变化",15,Frame.SOFT,87,HORIZONTAL_ALIGNMENT_RIGHT)
		for b in range(1,rod.BAIT.size()):
			var y:=405+b*30
			var stock:int=menu.g.s.supply[b]
			stroke(46,y-23,270,y-23,Frame.LINE,1)
			icon("bait"+str(b),Vector2(62,y-6),.52)
			title(86,y,rod.BAIT[b],16)
			title(148,y,"%d → %d"%[stock,stock+yield_by_bait[b]],16,MINT if yield_by_bait[b] else Frame.SOFT,122,HORIZONTAL_ALIGNMENT_RIGHT)
	else:
		stroke(46,428,270,428,Frame.LINE,1)
		for j in 3:
			var y:=459+j*43
			var labels:=["总重量","本次收入","成交后余额"] if job==SELL else ["总重量","收购合计","转存后余位"]
			var last:="%d CR"%(menu.g.s.money+income) if job==SELL else "%d 格"%(capacity(menu.g.home.find_id(menu.ident))-selected.size())
			title(46,y,labels[j],16,Frame.SOFT)
			title(136,y,["%.2f kg"%weight,"%d CR"%income,last][j],20 if j==1 else 17,GOLD if j==1 else WHITE,134,HORIZONTAL_ALIGNMENT_RIGHT)
	var cells:=24 if snapshot.size()<=24 else 32
	if cells==24:guide()
	for i in cells:
		var r:=slot(i)
		var c:=r.get_center()
		if i>=snapshot.size():
			plate(r,"0e293a")
			stroke(c.x-4,c.y,c.x+4,c.y,Frame.LINE,1)
			continue
		var f=snapshot[i]
		var ok:=eligible(f)
		var on:=selected.has(i)
		var border:=GOLD if hover==i else (MINT if on else "")
		plate(r,"195251" if on else (Frame.ROW if ok else DEEP),border,2)
		icon(catch_icon(f),c+Vector2(0,-1),.83)
		if not ok:
			plate(r.grow(-2),"0a223477")
			if f.locked:icon("lock",c+Vector2(31,-29),.36)
		else:
			var small:="%.2f kg"%f.kg if job!=BAIT else "%.1f cm"%f.cm
			title(r.position.x+24,r.position.y+19,small,13,Frame.SOFT,63,HORIZONTAL_ALIGNMENT_RIGHT)
			var a:=r.position+Vector2(6,6)
			plate(Rect2(a,Vector2(16,16)),MINT if on else DEEP,MINT if on else "769ba8")
			if on:
				stroke(a.x+3,a.y+8,a.x+7,a.y+12,DEEP,2)
				stroke(a.x+7,a.y+12,a.x+13,a.y+4,DEEP,2)
		var label:="%.1f cm"%f.cm
		if job==SELL:label="%d CR"%rod.price(f)
		if job==BAIT:label="%s ×%d"%[rod.BAIT[menu.BAIT_TYPE[f.kind]],menu.BAIT_YIELD[f.kind]] if ok else "不可用"
		if f.locked:label="已锁定"
		if rod.Eco.toxic(f):label="有毒"
		var tint:=GOLD if job==SELL and rod.Eco.is_echo(f.kind) else (MINT if on else WHITE)
		title(r.position.x,c.y+35,label,15,RED if rod.Eco.toxic(f) else (tint if ok else Frame.SOFT),r.size.x,HORIZONTAL_ALIGNMENT_CENTER)

func guide():
	plate(Rect2(332,465,804,87),DEEP)
	if job==SELL:
		icon("fish1",Vector2(386,509),1.25)
		title(444,502,"回声鱼类   /   重量加价",18,GOLD)
		title(444,532,"每条 15 CR，满 2 kg 加 2 CR。之后每重 0.5 kg 再加 2 CR，最高 25 CR。",16,Frame.SOFT)
	elif job==BAIT:
		for j in page_range():
			var k:int=groups[j]
			var x:int=340+(j%PER_PAGE)%4*201
			var y:=487+floori((j%PER_PAGE)/4.)*41
			var b:int=menu.BAIT_TYPE[k]
			icon("fish"+str(k),Vector2(x+22,y),.59)
			title(x+52,y+5,"→",18,Frame.SOFT)
			icon("bait"+str(b),Vector2(x+93,y),.57)
			title(x+119,y+6,"%s ×%d"%[rod.BAIT[b],menu.BAIT_YIELD[k]],15,MINT)
	else:
		var s=menu.g.s
		var item=menu.g.home.find_id(menu.ident)
		var stored:int=item.stored.size()
		var delta:=selected.size() if job==PUT else -selected.size()
		for j in 2:
			var x:=348+j*405
			icon("kit2" if j else "bag",Vector2(x+34,508),.94)
			var count:int=stored+delta if j else s.bag.size()-delta
			var cap:int=30 if j else s.capacity
			title(x+82,504,"储藏箱" if j else "背包",17)
			title(x+206,504,"%d / %d"%[count,cap],17,MINT,142,HORIZONTAL_ALIGNMENT_RIGHT)
			rect(x+82,521,266,5,Frame.SECONDARY)
			rect(x+82,521,266.*count/cap,5,MINT if count<cap else GOLD)

