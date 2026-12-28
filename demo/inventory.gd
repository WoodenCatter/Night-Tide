extends "res://demo/menu_frame.gd"

const CATEGORIES:=["全部","鱼类","鱼饵","装备","补给","模块"]
var menu
var category:=0
var page:=0
var pick:=0
var items:=[]
var zones:={}
var over:=""
var confirm:=false
var sorting:=0
const ORDER:=["原始顺序","体长优先","重量优先","价格优先"]
var printing:=false
var feedback:=""

func setup(parent_menu):
	menu=parent_menu
	configure(menu.g)

func entry(cat:int,id:int,key:String,name_text:String,count:="",desc:=""):
	if (printing and cat!=5) or (not printing and category!=0 and category!=cat):return
	items.append({"cat":cat,"id":id,"key":key,"label":name_text,"count":count,"desc":desc})

func refresh(reset:=false):
	printing=menu.mode=="print"
	var s=g.s
	confirm=false
	feedback=""
	if reset:
		page=0
		pick=0
		over=""
	items.clear()
	for i in s.bag.size():
		var f=s.bag[i]
		entry(1,i,catch_icon(f),("鎏金 · " if f.get("gold",false) else "")+g.school.FISH[f.kind])
	if not printing and category==1 and sorting>0:
		items.sort_custom(fish_before)
	for i in s.supply.size():
		if not s.issued:break
		if i and s.supply[i]<=0:continue
		entry(2,i,"bait"+str(i),g.school.BAIT[i],"×"+str(s.supply[i]) if i else "∞",["可以反复使用","适合浅滩与深水区","白天在北侧潮池使用","入夜后在西侧内湾使用","浮游生物的替代饵，吸引回声鱼","制饵机切制，适合轻带诱捕掠食鱼"][i])
	if s.issued:entry(3,1,Tackle.icon(s),Tackle.label(s),"","轻抛 %d m    /    满蓄力 %d m"%[g.school.TAP_LIMIT,g.school.rod_range()])
	if g.has_laser():
		var description:String="随渔线打捞上来的旧武器"
		if s.laser_tier:description=Laser.EFFECTS[s.laser_tier-1]
		entry(3,2,Laser.icon(s.laser_tier),"激光器"+(" · "+Laser.PARTS[s.laser_tier-1] if s.laser_tier else ""),"",description)
	if s.issued:entry(3,3,"print","打印枪","","左键选择建筑，Z 打开目录")
	entry(3,0,"suit","海岸工作服","","公司配发的防护服")
	if s.meals:entry(4,4,"meal","口粮","×"+str(s.meals),"饱食 +40")
	if s.med:entry(4,5,"med","急救包","×"+str(s.med),"生命 +50")
	var materials=g.remnants
	for i in materials.NAMES.size():
		if s.remnants[i]>0:
			entry(4,6+i,"scale"+str(i),materials.NAMES[i],"×"+str(s.remnants[i]),g.school.FISH[materials.FISH[i]]+" · 涉岸体")
	for i in s.kit.size():
		if s.kit[i]:entry(5,i,"kit"+str(i),g.home.NAMES[i],"×"+str(s.kit[i]),["相邻舱体自动吸附","放在舱内，可设置闹钟","最多存放 30 条鱼","照亮附近，无需燃料","烤制原生鱼，恢复饱食","可展示 4 条鱼","用原生鱼制作饵料","按 E 坐下，长按空格等待","摆放木椅时按 X 对齐圆桌","装饰用的海岛植物","自动展示图鉴中的鱼种","舱外自动射击，受损后用套件修补"][i])
	pick=clampi(pick,0,maxi(0,items.size()-1))
	page=pick/24
	queue_redraw()

func fish_before(a,b)->bool:
	var x=g.s.bag[a.id]
	var y=g.s.bag[b.id]
	var va:float=x.cm
	var vb:float=y.cm
	if sorting==2:
		va=x.kg
		vb=y.kg
	elif sorting==3:
		va=g.school.price(x)
		vb=g.school.price(y)
	return a.id<b.id if va==vb else va>vb

func locate(p:Vector2)->String:
	for key in zones:
		if zones[key].has_point(p):return key
	return ""

func _gui_input(event:InputEvent):
	if event is InputEventMouseMotion:
		var hit:=locate(event.position)
		if over!=hit:
			over=hit
			if printing and hit.begins_with("cell"):pick=int(hit.substr(4))
			mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND if hit!="" else Control.CURSOR_ARROW
			queue_redraw()
	if event is InputEventMouseButton and event.pressed:
		accept_event()
		match event.button_index:
			MOUSE_BUTTON_RIGHT:finish()
			MOUSE_BUTTON_LEFT:activate(locate(event.position))
			MOUSE_BUTTON_WHEEL_UP:activate("prev")
			MOUSE_BUTTON_WHEEL_DOWN:activate("next")

func finish():
	g.close_panel()

func activate(key:String):
	if key=="":return
	feedback=""
	if not key.begins_with("free"):confirm=false
	if printing and key.begins_with("tool"):
		select_tool(int(key.right(1)))
		return
	if key.begins_with("tab"):
		category=int(key.right(1))
		refresh(true)
	elif key.begins_with("cell"):
		pick=int(key.substr(4))
		if printing:use_item()
	elif key.begins_with("slot"):
		finish()
		g.shortcut(int(key.right(1)))
	else:
		match key:
			"next","prev":
				var dest:=clampi(page+(1 if key=="next" else -1),0,maxi(0,(items.size()-1)/24))
				if page==dest:
					queue_redraw()
					return
				page=dest
				pick=page*24
			"sort":
				sorting=(sorting+1)%ORDER.size()
				refresh(true)
			"journal":menu.open("journal")
			"exit":finish()
			"undo","redo":menu.act(key)
			"use":use_item()
			"lock":menu.act("lock",items[pick].id)
			"free":
				if confirm:menu.act("release",items[pick].id)
				else:confirm=true
	queue_redraw()

func use_item():
	if items.is_empty():return
	var it=items[pick]
	match it.cat:
		2:
			g.s.bait=it.id
			g.save_game()
			finish()
			g.hands.equip(1,false)
		3:
			finish()
			g.hands.equip(it.id,false)
		4:
			if it.id>=6:
				var kind:int=it.id-6
				if g.remnants.craft(kind):
					refresh()
					feedback="已制作%s × %d"%[g.remnants.PRODUCT[kind],g.remnants.YIELD[kind]]
					for i in items.size():
						if items[i].key==it.key:
							pick=i
							page=pick/24
							break
				else:feedback="演练中不可制作"
			elif it.id==4 and g.s.food>=100.:feedback="已经吃饱了"
			elif it.id==5 and g.s.hp>=100.:feedback="生命值已满"
			else:menu.act("eat" if it.id==4 else "med")
		5:
			if g.sea.state.afloat or g.sea.far_island():feedback="仅限双鳍岛住宅区"
			elif g.life.raid>=0.:feedback="潮鸣结束后可以建造"
			else:menu.act("place",it.id)

func btn(key:String,r:Rect2,value:String,style:=""):
	zones[key]=r
	var tones:=colors(style,over==key)
	plate(r,tones[0])
	title(r.position.x,r.get_center().y+6,value,16,tones[1],r.size.x,HORIZONTAL_ALIGNMENT_CENTER)

# Front elevation of the station suit. Colour bands match the first person gloves.
func portrait():
	draw_set_transform(Vector2(153,265),0,Vector2.ONE*1.11)
	for radius in [73,89,105]:arc(0,-17,radius,0,TAU,"235061",1)
	stroke(-94,0,94,0,"346071",1)
	stroke(0,-108,0,112,"346071",1)
	for x in [-92,82]:
		for j in 13:stroke(x,j*14-84,x+(10 if j%3==0 else 5),j*14-84,"4b7581",1)
	rect(-54,107,108,8,"0b2636",4)
	rect(-44,-52,88,80,DEEP,12)
	rect(-40,-47,80,66,"508291",8)
	for side in [-1,1]:
		draw_set_transform(Vector2(153,265),0,Vector2(side*1.11,1.11))
		poly([1,15,30,15,27,59,23,96,6,96,7,62],BLUE)
		poly([3,21,28,20,25,49,8,49],WHITE)
		rect(6,52,21,14,INK,5)
		rect(8,54,15,10,TIDE,4)
		poly([6,67,26,67,24,90,8,90],WHITE)
		rect(5,85,21,10,"e59b48")
		rect(5,93,26,16,DEEP,5)
		rect(6,97,24,8,"467281")
		poly([24,-41,43,-39,52,3,40,18,25,0],INK)
		rect(29,-42,18,24,GOLD,7)
		rect(32,-39,12,10,WHITE)
		poly([31,-16,47,-19,51,-4,35,0],WHITE)
		rect(36,1,17,23,"dbe7da",5)
		rect(36,15,18,7,GOLD)
		rect(38,23,15,18,BLUE,6)
		rect(34,24,7,10,"507484")
	draw_set_transform(Vector2(153,265),0,Vector2.ONE*1.11)
	poly([-30,-40,0,-50,30,-40,24,20,0,25,-24,20],WHITE)
	poly([-26,-36,-10,-24,-5,14,-21,12],"c1d0c5")
	rect(-23,-28,46,28,TIDE,6)
	rect(-19,-24,38,19,DEEP)
	rect(-14,-19,19,4,MINT)
	dot(12,-17,3,RED)
	rect(-28,5,56,12,INK,4)
	rect(-9,5,18,12,GOLD)
	rect(-34,-72,68,24,GOLD,6)
	rect(-29,-95,58,61,"aac1b9",22)
	rect(-28,-100,56,59,WHITE,22)
	rect(-26,-86,52,36,DEEP,16)
	rect(-22,-83,44,27,"20637b",12)
	poly([-21,-67,-16,-79,14,-80,19,-77,-4,-68],"61ced1")
	stroke(-14,-76,-4,-77,WHITE,2)
	star(12,-68,4,WHITE)
	rect(-15,-47,30,5,GOLD)
	draw_set_transform(Vector2.ZERO)

func left_side():
	title(44,133,"值班装备",18)
	title(214,133,"07",16,MINT,48,HORIZONTAL_ALIGNMENT_RIGHT)
	portrait()
	var s=g.s
	var rows:=[["suit","工作服","海岸型"]]
	if s.issued:rows.append_array([[Tackle.icon(s),"鱼竿",Tackle.label(s)],["print","工具","打印枪"]])
	for j in rows.size():
		var y:=403+53*j
		rect(44,y,218,46,ROW)
		icon(rows[j][0],Vector2(68,y+23),.58)
		title(94,y+29,rows[j][1],15,SOFT)
		title(152,y+29,rows[j][2],16,WHITE,96,HORIZONTAL_ALIGNMENT_RIGHT)

const ORDER_TOOLS:=[1,2,0,3,4]
const SYMBOLS:=["wall","door","window","link","patch"]
const TIPS:=["封上缺口或隔开两间舱","替换舱壁，按 E 开关","在这一面安装玻璃窗","移除两间舱的共享墙","恢复一面舱壁或一座炮台的耐久"]

func tools():
	for j in ORDER_TOOLS.size():
		var style:int=ORDER_TOOLS[j]
		var key:="tool%d"%style
		var cell:=Rect2(316+j*86,162,79,79)
		zones[key]=cell
		var active:=key==over
		plate(cell,"325d67" if active else "183e50",MINT if active else "497387",2 if active else 1)
		icon(SYMBOLS[style],cell.get_center()-Vector2(0,3),.77)
		title(cell.position.x,cell.end.y-8,g.home.TOOLS[style],13,WHITE,79,HORIZONTAL_ALIGNMENT_CENTER)
		if style==4:title(cell.position.x,cell.position.y+17,"×%d"%g.s.patches,12,WHITE,72,HORIZONTAL_ALIGNMENT_RIGHT)

func select_tool(style:int):
	finish()
	if style==g.home.REPAIR or g.hands.current!=2:g.hands.equip(3,false)
	g.home.begin_tool(style)

func grid():
	var suggested:int=g.induction.module() if printing else -1
	if printing:
		title(316,133,"舱壁与维护",19,MINT)
		tools()
		if suggested>=0:
			title(465,132,"入职指引    ·    点击「%s」开始预览"%g.home.NAMES[suggested],15,GOLD)
		else:title(465,132,"对准舱壁  ·  左键应用  /  右键取消",15,SOFT)
	else:
		for j in CATEGORIES.size():
			btn("tab"+str(j),Rect2(316+86*j,108,79,40),CATEGORIES[j],"hot" if j==category else "")
	for j in (18 if printing else 24):
		var i:=page*24+j
		var r:=Rect2(316+86*(j%6),(248 if printing else 162)+86*(j/6),79,79)
		plate(r,"102c3c","2a4d5e")
		if i>=items.size():continue
		var item=items[i]
		var k:="cell"+str(i)
		zones[k]=r
		var active:=i==pick
		plate(r,"345764" if active else "21485a",GOLD if active else (MINT if k==over else "395f6c"),2 if active or k==over else 1)
		var center:=r.get_center()
		icon(item.key,center-Vector2(0,3),.77 if printing else .92)
		if item.cat==1:
			var f=g.s.bag[item.id]
			if g.school.Eco.toxic(f):title(center.x-32,center.y-17,"毒",15,RED)
			if f.locked:icon("lock",center+Vector2(25,-24),.34)
			if category==1:
				var value:="%.1f cm"%f.cm
				if sorting==2:value="%.2f kg"%f.kg
				elif sorting==3:value="%d CR"%g.school.price(f)
				title(r.position.x,center.y+33,value,13,WHITE,79,HORIZONTAL_ALIGNMENT_CENTER)
		if item.cat==2 and item.id==g.s.bait:dot(center.x-27,center.y-26,4,MINT)
		if printing:
			if item.id==suggested:
				draw_rect(r.grow(2.),Color(GOLD),false,2.)
				poly([center.x-7,r.position.y-12,center.x+7,r.position.y-12,center.x,r.position.y-4],GOLD)
			title(r.position.x,center.y+32,item.label,13,WHITE,79,HORIZONTAL_ALIGNMENT_CENTER)
			title(r.position.x,center.y-22,item.count,12,WHITE,72,HORIZONTAL_ALIGNMENT_RIGHT)
		elif item.count!="":
			title(r.position.x,center.y+33,item.count,14,WHITE,72,HORIZONTAL_ALIGNMENT_RIGHT)
	var text:="本页  %d 项"%mini(items.size()-24*page,24)
	if items.is_empty():text="这一栏暂时是空的"
	elif over.begins_with("cell") and int(over.substr(4))<items.size():text=items[int(over.substr(4))].label
	elif printing:text="住宅区白框以内可建造"
	else:text="渔获独占格子，其他物品单独计数"
	if not printing and category==1 and items.size()>0:
		btn("sort",Rect2(316,515,144,39),"排序  "+ORDER[sorting])
		title(474,542,"共 %d 条"%items.size(),15,SOFT)
	else:title(316,542,text,15,SOFT)
	if items.size()>24:
		btn("prev",Rect2(663,515,43,39),"‹")
		title(707,541,"%d / %d"%[page+1,ceili(items.size()/24.)],15,WHITE,72,HORIZONTAL_ALIGNMENT_CENTER)
		btn("next",Rect2(781,515,43,39),"›")

func details():
	if printing and (over.begins_with("tool") or items.is_empty()):
		var style:=int(over.right(1)) if over.begins_with("tool") else 4
		title(878,134,g.home.TOOLS[style],23)
		title(878,160,"维护    /    REPAIR" if style==4 else "舱壁    /    PARTITION",13,MINT)
		for radius in [69,81]:arc(1009,260,radius,0,TAU,"31586a",1)
		icon(SYMBOLS[style],Vector2(1009,260),2.53)
		stroke(878,353,1140,353,LINE,1.)
		title(878,390,TIPS[style],16)
		title(878,425,"补给站可领取或购买" if style==4 else "可连续使用，不消耗模块",16,SOFT)
		title(878,533,"点击首排图标选择",16,MINT)
		return
	if items.is_empty():
		title(878,151,"暂无可用物品",18,SOFT)
		if printing:
			title(878,210,"左键选中家具，按 T 收回",16)
			title(878,245,"补给站也能购买新模块",16)
		return
	var it=items[pick]
	title(878,134,it.label,23)
	title(878,160,CATEGORIES[it.cat]+"    /    "+["","CATCH","BAIT","GEAR","SUPPLIES","MODULE"][it.cat],13,MINT)
	for r in [69,81]:arc(1009,260,r,0,TAU,"31586a",1)
	for j in 8:
		var v:=Vector2.from_angle(j*PI*.25)
		stroke(1009+v.x*76,260+v.y*76,1009+v.x*84,260+v.y*84,"638b95",2.)
	icon(it.key,Vector2(1009,260),2.53)
	stroke(878,353,1140,353,LINE,1.)
	if it.cat==1:
		var f=g.s.bag[it.id]
		var values:=[["体长","%.1f cm"%f.cm],["重量","%.2f kg"%f.kg],["收购价","%d CR"%g.school.price(f)]]
		if g.school.Eco.toxic(f):values[2]=["有毒 · 禁售","烤食 −18 生命"]
		var bonus:int=g.school.price(f)-g.school.VALUE[f.kind]
		if bonus>0:values[2][0]="收购价（含加价 %d）"%bonus
		for j in 3:
			title(878,386+32*j,values[j][0],16,SOFT)
			title(956,386+32*j,values[j][1],18,(RED if g.school.Eco.toxic(f) else GOLD) if j==2 else WHITE,184,HORIZONTAL_ALIGNMENT_RIGHT)
		var source:String="Day %d   ·   %s"%[f.get("day",1),g.school.BAIT[f.get("bait",0)]]
		if f.has("recovery_tag"):source+="   ·   "+str(f.recovery_tag)
		elif f.has("port"):source+="   ·   "+g.sea.Regions.PLACE[f.port]
		title(878,485,source,15,SOFT)
		btn("lock",Rect2(878,508,126 if not f.locked else 262,44),"解锁" if f.locked else "锁定","hot")
		if not f.locked:btn("free",Rect2(1014,508,126,44),"确认放生" if confirm else "放生","danger")
	else:
		title(878,390,it.desc,16)
		if it.cat==3 and it.id==1 and Tackle.level(g.s)>0:
			var tier:=Tackle.level(g.s)
			title(878,425,"快收线"+("   ·   鱼路与估重" if tier>=2 else ""),16,MINT)
			if tier>=3:title(878,458,"延长提竿"+("   ·   自动泄力" if tier>=4 else ""),16,MINT)
		if it.cat==3 and it.id==2 and g.s.laser_tier>1:
			title(878,425,"  ·  ".join(Laser.PARTS.slice(0,g.s.laser_tier-1)),15,MINT)
		if it.count!="":title(878,425,"持有    "+it.count,16,SOFT)
		if feedback!="":title(878,471,feedback,16,GOLD)
		if it.cat==3 and it.id==0:title(878,533,"已穿戴",17,MINT)
		else:
			var action:String=["","","装饵并取出鱼竿","拿在手中","使用一份","预览并放置"][it.cat]
			if it.cat==4 and it.id>=6:
				var kind:int=it.id-6
				action="制作%s × %d"%[g.remnants.PRODUCT[kind],g.remnants.YIELD[kind]]
			btn("use",Rect2(878,508,262,44),action,"hot")

func _draw():
	if not g:return
	zones.clear()
	frame("打印目录" if printing else "背包","FABRICATION" if printing else "INVENTORY")
	btn("exit",CLOSE,"关闭    Esc")
	for r in [Rect2(24,88,258,488),Rect2(296,88,548,488),Rect2(858,88,302,488)]:plate(r,CARD)
	left_side()
	grid()
	details()
	title(24,650,"快捷栏",18,WHITE)
	title(97,649,"QUICK ACCESS",13,SOFT)
	var hover:=-1
	if over.begins_with("slot"):hover=int(over.right(1))-1
	shortcuts(g,368,610,hover)
	for j in 6:zones["slot"+str(j+1)]=Rect2(368+j*76,610,68,68)
	if printing:
		var history=g.home.history
		if not history.past.is_empty():btn("undo",Rect2(914,606,246,36),"撤销 · "+history.past.back().label+"   Ctrl+Z")
		if not history.future.is_empty():btn("redo",Rect2(914,648,246,36),"重做 · "+history.future.back().label+"   Ctrl+Y")
	else:btn("journal",Rect2(933,622,227,44),"J   钓鱼图鉴    %d / %d"%[g.s.best.size()-g.s.best.count(0.),g.school.FISH.size()])
	if hover>=0:title(830,650,g.hands.LABELS[hover+1],15,GOLD)
