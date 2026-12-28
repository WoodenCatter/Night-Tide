extends "res://demo/item_art.gd"

const Frame=preload("res://demo/menu_frame.gd")
const WATERS:=["沙地浅滩","礁外深水","北岸潮池","西侧内湾","弧沙湾","鸥岩岛礁滩","鸥岩岛外缘","鸥岩岛西礁","双鳍岛东湾","鸥岩岛东礁","琉璃湾东滩","琉璃湾东滩","断堤旧桩","断堤沙嘴","琉璃湾泻湖","断堤回水湾","琉璃湾碎贝滩","琉璃湾蓝浪礁","断堤三拍湾","断堤沉桩口"]
const SKY:=["49bbc0","358cab","50ab92","394d91","f39889","ba83bf","635ab1","987ab3","49c5c9","574484","50c8ac","6874c6","ebb55a","7ebae2","59d9cd","534781","ffc788","f39566","8ab4cf","302456"]
const DEPTH:=["13657c","113753","143e47","141d47","45325c","392955","153554","292354","195377","151637","18597f","292c64","155773","234365","08657e","12283c","497276","0b5684","1a394e","092638"]
var menu
var kind:=0
var hover:=-1
var age:=0.
var from_bag:=false
var gilded:=false
var web:=false
var bait_hover:=-1
var node_hover:=-1
var web_stack:=[]
const Eco=preload("res://demo/ecology.gd")
var coast:=PackedVector2Array()

func setup(panel):
	menu=panel
	face=menu.g.font
	position=Frame.RAIL.position
	# The list lives in the rail. Chart, food web and bait hit areas also
	# need the content column inside this Control's input rectangle.
	size=Frame.CONTENT.end-Frame.RAIL.position
	mouse_exited.connect(leave_web_hover)
	for p in menu.g.land.border:coast.append(project(p))

func water_label()->String:
	var rod=menu.g.school
	var port:int=rod.target_port(kind)
	if port==Eco.PORT[kind]:return WATERS[kind]
	return Eco.Regions.PLACE[port]+rod.site_label(kind,port)

func show_entry():
	var g=menu.g
	g.normalize_records()
	var s=g.s
	var rod=g.school
	var bait:int=Eco.bait_for(kind,s.supply)
	var tracked:bool=s.tracked==kind
	var stock:bool=s.supply[bait]>0
	var label:String=rod.FISH[kind]+"    /    "+water_label()
	menu.page("钓鱼图鉴","FIELD NOTES",label,"↑ ↓  切换种类     ·     J  关闭图鉴",
		"已收录   %d / %d"%[s.best.size()-s.best.count(0.),rod.FISH.size()])
	if s.gold_count.get(kind,0)>0:
		menu.button(menu.top_actions,"查看原色" if gilded else "查看鎏金","coat",-1,gilded)
	else:gilded=false
	menu.button(menu.top_actions,"钓点与纪录" if web else "食物网","web",-1,web)
	menu.button(menu.top_actions,"返回背包" if from_bag else "查看背包","bag")
	var option:=bait
	var ready:bool=s.bait==option and s.supply[option]>0
	var caption:String=("已装 " if ready else "换用")+rod.BAIT[option]
	if s.supply[option]<=0:caption="缺少"+rod.BAIT[option]
	var equip=menu.button(menu.footer,caption,"fit_bait",option)
	if ready or s.supply[option]<=0:
		equip.disabled=true
		equip.mouse_default_cursor_shape=Control.CURSOR_ARROW
		equip.add_theme_stylebox_override("disabled",equip.get_theme_stylebox("normal"))
		equip.add_theme_color_override("font_disabled_color",Color(Frame.SOFT))
	menu.button(menu.footer,"取消标记" if tracked else "标记钓点","mark",kind,not tracked)
	if not stock:
		menu.note("没有合适的饵，先补充"+rod.BAIT[bait]+"再试试")
	elif Eco.bait_response(kind,bait)=="轻带":menu.note("使用"+rod.BAIT[bait]+"时，等漂稍稳按 X 轻带一次")
	elif Eco.bait_response(kind,bait)=="迎面":menu.note("使用"+rod.BAIT[bait]+"时，把饵投在目标游动路线前方")
	elif Eco.INTEREST[kind][bait]<65:menu.note("可以用"+rod.BAIT[bait]+"，查看食物网了解其他选择")
	elif s.tracked>=0:menu.note("正在追踪   "+rod.FISH[s.tracked]+"    ·    M 地图查看钓点")
	if web:web_note(-1,-1)
	age=0.
	queue_redraw()

func select_kind(index:int,tracing:=false):
	index=posmod(index,menu.g.school.FISH.size())
	if index==kind:return
	if not tracing:web_stack.clear()
	node_hover=-1
	bait_hover=-1
	kind=index
	gilded=false
	menu.fill()
	menu.g.tone(610.,.045)

func page_first()->int:
	return kind-kind%7

func row_area(i:int)->Rect2:
	return Rect2(16,64+(i%7)*58,236,54)

const PORT_MARKS:=[Vector2(902,128),Vector2(892,215),Vector2(1057,177),Vector2(774,143),Vector2(794,225),Vector2(984,226),Vector2(1009,119)]
func chart_target(pos:Vector2)->int:
	if web or not Eco.outer(kind):return -1
	for id in PORT_MARKS.size():
		if not Eco.has_port(kind,id):continue
		if pos.distance_to(PORT_MARKS[id])<=34.:return id
	return -1

func bait_rect(index:int)->Rect2:
	var step:=810./Eco.BAITS.size()
	return Rect2(308+index*step,427,step-6.,47)

# The four nodes aren't always prey -> target -> predator. A top
# predator is the last node. Use the displayed diet to resolve links.
func species_at(column:int)->int:
	return menu.g.school.FISH.find(Eco.PLATES[kind][column])

func web_hit(pos:Vector2)->int:
	if not web:return -1
	for j in 4:
		if Rect2(326+200*j,140,168,137).has_point(pos):return j
	return -1

func switch_link(index:int):
	if index<0 or index==kind:return
	if web_stack.size()>=16:web_stack.pop_front()
	web_stack.append(kind)
	select_kind(index,true)

func leave_web_hover():
	if web and (node_hover>=0 or bait_hover>=0):web_note(-1,-1)
	node_hover=-1
	bait_hover=-1
	hover=-1
	mouse_default_cursor_shape=Control.CURSOR_ARROW
	queue_redraw()

func ingredients(bait:int)->Array:
	var result:=[]
	if bait<=0:return result
	for k in Eco.RECIPE.size():
		if Eco.RECIPE[k]==bait and k!=kind:result.append(k)
	return result

func web_note(node:int,bait:int):
	var rod=menu.g.school
	if bait>=0:
		var terms:={"忽略":"不追这种饵","喜食":"静置即可","可用":"可静置","轻带":"X 轻带后停","迎面":"抛到前方"}
		var text:String=terms[Eco.bait_response(kind,bait)]
		var feeds:=ingredients(bait)
		if not feeds.is_empty():
			var k:int=feeds[0]
			text+="   ·   右键看原料   "+rod.FISH[k]+" → "+Eco.BAITS[bait]+" ×"+str(Eco.YIELD[k])
		elif bait==0:text+="   ·   永久拟饵可以反复使用"
		menu.note(text)
	elif node>=0 and species_at(node)>=0:
		var selected:=species_at(node)
		var note:String="当前物种" if selected==kind else "点击查看"+rod.FISH[selected]
		menu.note(note+"   ·   "+rod.CLUE[selected])
	elif not web_stack.is_empty():menu.note("右键返回"+rod.FISH[web_stack.back()]+"   ·   点击生物继续查看")
	else:menu.note("点击生物查看关联图鉴   ·   左键装饵   ·   右键查原料")

func passage_label(port:int)->String:
	var field=menu.g.school.feeding
	for spec in field.PATCHES:
		if spec[1]!=kind or spec.size()<4:continue
		if Eco.Regions.local_port(spec[0])==port:
			return "%s  ·  每 20 分钟过境率 %.2f%%"%[Eco.rarity(kind),100.*Eco.visit_chance(kind,spec[3])]
	return Eco.rarity(kind)+"  ·  "+("潮汐补充" if kind==Eco.KELP else "本地常驻")

func _gui_input(event:InputEvent):
	if not event is InputEventMouse:return
	hover=-1
	for i in range(page_first(),mini(page_first()+7,menu.g.school.FISH.size())):
		if row_area(i).has_point(event.position):hover=i
	var pager:=Rect2(133,19,119,38).has_point(event.position)
	var port:=chart_target(event.position)
	var prior_node:=node_hover
	var prior_bait:=bait_hover
	node_hover=web_hit(event.position)
	bait_hover=-1
	if web:
		for b in Eco.BAITS.size():
			if bait_rect(b).has_point(event.position):bait_hover=b
	var link:=species_at(node_hover) if node_hover>=0 else -1
	if web and (prior_node!=node_hover or prior_bait!=bait_hover):web_note(node_hover,bait_hover)
	mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND if hover>=0 or pager or port>=0 or bait_hover>=0 or (link>=0 and link!=kind) else Control.CURSOR_ARROW
	if event is InputEventMouseButton and event.pressed:
		if event.button_index==MOUSE_BUTTON_RIGHT and web:
			var feeds:=ingredients(bait_hover)
			if not feeds.is_empty():switch_link(feeds[0])
			elif not web_stack.is_empty():select_kind(web_stack.pop_back(),true)
		if event.button_index==MOUSE_BUTTON_LEFT:
			if link>=0:switch_link(link)
			elif bait_hover>=0:
				menu.act("fit_bait",bait_hover)
			elif port>=0:
				menu.g.sea.waypoint(port)
				menu.heading.text=menu.g.school.FISH[kind]+"    /    "+water_label()
				menu.note("航标已取消" if menu.g.sea.state.waypoint<0 else "已设置航标   ·   "+Eco.Regions.PLACE[port])
				queue_redraw()
			elif hover>=0:select_kind(hover)
			elif pager:
				var pages:=ceili(menu.g.school.FISH.size()/7.)
				select_kind(7*posmod(floori(kind/7.)+(-1 if event.position.x<192 else 1),pages))
		if event.button_index==MOUSE_BUTTON_WHEEL_DOWN:select_kind(kind+1)
		if event.button_index==MOUSE_BUTTON_WHEEL_UP:select_kind(kind-1)
		accept_event()

func _process(delta:float):
	if not is_visible_in_tree():return
	age+=delta
	queue_redraw()

func _draw():
	if not menu:return
	var g=menu.g
	var s=g.s
	var rod=g.school
	plate(Rect2(Vector2.ZERO,Frame.RAIL.size),Frame.CARD)
	title(22,45,"海洋生物",19)
	plate(Rect2(133,19,119,38),Frame.ROW)
	title(133,45,"‹   %d / %d   ›"%[1+floori(kind/7.),ceili(rod.FISH.size()/7.)],17,MINT,119,HORIZONTAL_ALIGNMENT_CENTER)
	for i in range(page_first(),mini(page_first()+7,menu.g.school.FISH.size())):
		var area:=row_area(i)
		var y:=area.position.y
		var selected:bool=kind==i
		plate(area,"26556a" if selected else ("24495d" if i==hover else Frame.ROW))
		if selected:rect(16,y,4,54,MINT)
		icon("fish"+str(i),Vector2(59,y+27),.86)
		title(100,y+22,rod.FISH[i],17)
		title(100,y+43,"%.1f cm"%s.best[i] if s.best[i]>0 else "尚未钓获",15,GOLD if s.best[i]>0 else Frame.SOFT)
		if s.tracked==i:star(230,y+22,7,MINT)
		else:dot(230,y+22,4,Eco.RANK_COLOR[Eco.RARITY[i]])
	if web:
		food_web()
		return
	habitat(s.best[kind]>0)
	chart(g)
	record(s)
	stroke(710,323,710,462,Frame.LINE,1)
	var bait:int=Eco.bait_for(kind,s.supply)
	title(734,341,"出没时间",16,Frame.SOFT)
	title(824,341,rod.HOURS[kind],17,WHITE if rod.in_season(kind) else GOLD,288,HORIZONTAL_ALIGNMENT_RIGHT)
	# Three periods share the same boundaries as the fishing simulation.
	rect(734,359,378,6,"395669")
	for span in Eco.HOURS_ACTIVE[kind]:
		var tint:=MINT
		if kind in [Eco.WING,Eco.SHUTTLE,Eco.FRECKLE,Eco.GLAZE,Eco.WALTZ]:tint=GOLD
		elif kind in [Eco.LANTERN,Eco.GLASSWING,Eco.ANCHOR,Eco.ORBIT,Eco.RIBBON]:tint="b1abff"
		rect(734+span[0]*15.75,359,(span[1]-span[0])*15.75,6,tint)
	var now:float=734+378*g.minute()/1440.
	rect(now-1.5,353,3,18,GOLD)
	title(734,397,"推荐鱼饵",16,Frame.SOFT)
	icon("bait"+str(bait),Vector2(933,390),.62)
	title(958,397,rod.BAIT[bait],17)
	title(1032,397,"× %d"%s.supply[bait] if bait else "∞",17,MINT if s.supply[bait]>0 else GOLD,80,HORIZONTAL_ALIGNMENT_RIGHT)
	stroke(734,419,1112,419,Frame.LINE,1)
	var port:int=rod.target_port(kind)
	var advice:String=rod.DIRECTIONS[kind]
	if port!=Eco.PORT[kind]:advice=rod.site_label(kind,port)+"   ·   "+Eco.CUES[kind].get_slice(" · ",0)
	title(734,455,Eco.LAYER_NAME[Eco.LAYERS[kind]]+"  ·  "+advice,15)

func record(s):
	var data:Dictionary=s.records[kind]
	var best:float=s.best[kind]
	title(308,341,"最长纪录",16,Frame.SOFT)
	title(426,342,"%.1f cm"%best if best>0 else "等待首次钓获",21,GOLD if best>0 else Frame.SOFT,260,HORIZONTAL_ALIGNMENT_RIGHT)
	stroke(308,358,686,358,Frame.LINE,1)
	stroke(308,419,686,419,Frame.LINE,1)
	if data.is_empty():
		title(308,397,"下次刷新体长纪录时补全详情" if best else "钓到后会留下重量、时间和用饵记录",16,Frame.SOFT)
		title(308,455,"收购价",16,Frame.SOFT)
		title(486,455,menu.g.school.price_label(kind),17,GOLD,200,HORIZONTAL_ALIGNMENT_RIGHT)
		return
	title(308,397,"重量",16,Frame.SOFT)
	title(368,397,"%.2f kg"%data.kg,17,WHITE,114,HORIZONTAL_ALIGNMENT_RIGHT)
	title(506,397,"抛距",16,Frame.SOFT)
	title(558,397,"%.1f m"%data.distance,17,WHITE,128,HORIZONTAL_ALIGNMENT_RIGHT)
	var place:String=Eco.Regions.PLACE[data.port] if data.get("port",-1)>=0 else ""
	title(308,455,"Day %02d   %s   %s"%[data.day,data.time,place],15)
	title(487,455,"用饵   "+menu.g.school.BAIT[data.bait],16,MINT,199,HORIZONTAL_ALIGNMENT_RIGHT)

func habitat(found:bool):
	# A small illustrated window, with motes and a gentle settling motion.
	draw_set_transform(Vector2(308,92))
	var sky:=Color(SKY[kind])
	for i in range(0,212,4):
		draw_rect(Rect2(0,i,394,4.1),sky.lerp(Color(DEPTH[kind]),i/208.))
	poly([45,0,132,0,42,193,0,193,0,87],"cbfffa12")
	poly([153,0,188,0,81,205,52,205],"cbfffa0f")
	poly([225,0,358,0,248,208,141,208],"cbfffa0c")
	for i in 26:
		var x:=9.+fposmod(i*61.,372.)
		var y:=6.+fposmod(i*47.-age*(3+i%5),194.)
		if i%3:dot(x,y,1.5,"eaffff72")
		else:arc(x,y,2.+i%4,0,TAU,"d7fffb80",1.2)
	poly([0,150,47,179,88,171,197,198,306,168,327,171,394,140,394,211,0,211],"0927387c")
	for j in 2:
		draw_set_transform(Vector2(308+394*j,92),0,Vector2(1-2*j,1))
		for i in 6:
			var x:=18.+i*13.
			var h:=35.+(i*7+j*15)%5*12.
			poly([x,204,x-10,185,x-8,203-h,x+3,182,x+5,206],("204856" if i%2 else "123649"))
		poly([0,163,51,179,101,190,158,188,197,205,197,212,0,212],INK)
	draw_set_transform(Vector2.ZERO)
	var intro:=smoothstep(0.,.32,age)
	var p:=Vector2(505.+18.*(1.-intro)+sin(age*.78)*5.,198.+sin(age*1.6)*4.)
	icon(("goldfish" if gilded else "fish")+str(kind),p,3.2 if kind!=3 else 2.96)
	plate(Rect2(322,106,86,28),"0b2232cc")
	title(322,126,"No.  %02d"%(kind+1),14,WHITE,86,HORIZONTAL_ALIGNMENT_CENTER)
	plate(Rect2(474,260,212,30),"0b2232dd")
	title(482,281,Eco.TYPE[kind]+"  ·  "+Eco.rarity(kind),16,Eco.RANK_COLOR[Eco.RARITY[kind]],195,HORIZONTAL_ALIGNMENT_RIGHT)
	var rare:int=menu.g.s.gold_count.get(kind,0)
	if rare>0:
		plate(Rect2(322,260,114,30),"0b2232ee")
		star(339,275,7,GOLD)
		title(356,281,"鎏金  × %d"%rare,16,GOLD)
	if found:
		star(673,121,9,GOLD)
		star(684,132,4,WHITE)

func project(p:Vector2)->Vector2:
	return Vector2(915,180)+p*1.68

func chart(g):
	plate(Rect2(718,92,394,212),"0d2a3b")
	for j in range(733,1112,28):stroke(j,92,j,304,"16394b",1.)
	for j in range(102,304,28):stroke(718,j,1112,j,"16394b",1.)
	if Eco.outer(kind):
		var port:int=g.school.target_port(kind)
		var ports:=PORT_MARKS
		for link in Eco.Regions.CHANNELS:
			draw_dashed_line(ports[link[0]],ports[link[1]],Color("6a989f"),1.8,6.)
		for i in ports.size():
			var loc:Vector2=ports[i]
			dot(loc.x,loc.y,23,["217079","745b83","247c91","836049","73614e","397d88","525e95"][i])
			if Eco.has_port(kind,i):arc(loc.x,loc.y,27.+sin(age*2.),0,TAU,MINT,2.)
			title(loc.x-50,loc.y+6,Eco.Regions.PLACE[i],16,WHITE,100,HORIZONTAL_ALIGNMENT_CENTER)
			if i==g.sea.state.waypoint:arc(loc.x,loc.y,31.,0,TAU,GOLD,2.)
		var history:Dictionary=g.s.sightings.get(kind,{})
		var hint:String=["","南岸向南，循灯塔靠岸","鸥岩向东，找蓝色拱门","南岸向西，找旧船坞吊臂","断堤向东南，找橙色钟架","鸥岩向东，找白色月牙","琉璃湾向北，找紫色石柱"][port]
		if history.has(port):hint="%s   ·   %d 次   ·   最长 %.1f cm"%[Eco.Regions.PLACE[port],history[port].count,history[port].best]
		if kind==Eco.FRECKLE:
			hint="鸥岩 %d 次    /    琉璃湾 %d 次"%[history.get(1,{}).get("count",0),history.get(2,{}).get("count",0)]
			if g.school.compared():hint="两岛对照   ·   左眼下缺少同一颗斑点"
		if kind==Eco.WALTZ:
			hint="断堤 %d 次    /    鸣标 %d 次"%[history.get(3,{}).get("count",0),history.get(4,{}).get("count",0)]
			if g.school.compared(kind):hint="两岛对照   ·   第三拍总会慢一点"
		title(734,284,hint,15,GOLD if g.school.compared(kind) else MINT)
		title(990,284,"点亮圈设航标",13,Frame.SOFT,107,HORIZONTAL_ALIGNMENT_RIGHT)
		return
	draw_polyline(coast,Color("1a4a59"),16.,true)
	draw_colored_polygon(coast,Color("2a6973"))
	draw_polyline(coast,Color("62b8ad"),1.8,true)
	for route in g.land.ROUTES:
		var path:=PackedVector2Array()
		for p in route:path.append(project(p))
		draw_polyline(path,Color("64a4a7"),1.3,true)
	for east in [false,true]:
		var stream:=PackedVector2Array()
		for n in 10:stream.append(project(Eco.Channels.course(east,n)))
		draw_polyline(stream,Color("0f4256"),2. if east else 3.,true)
		dot(stream[0].x,stream[0].y,5,"0f4256")
	var spot=g.LOCATIONS[g.school.SPOTS[kind]]
	var pin:=project(spot[0])
	var away:bool=g.sea.state.port!=0 or g.sea.state.afloat
	var me:=project(g.sea.PORTS[0] if away else g.xy())
	arc(pin.x,pin.y,13.+sin(age*2.)*2.,0,TAU,MINT,1.8)
	dot(pin.x,pin.y,7,DEEP)
	dot(pin.x,pin.y,4.5,MINT)
	dot(me.x,me.y,5.8,DEEP)
	dot(me.x,me.y,3.8,GOLD)
	title(1080,120,"N",14,Frame.SOFT)
	poly([1086,129,1079,148,1086,144,1093,148],WHITE)
	dot(740,117,4,GOLD)
	title(750,122,"南岸泊位" if away else "你",14,WHITE)
	plate(Rect2(718,262,394,42),"0a2030eb")
	dot(740,283,4,MINT)
	title(754,289,spot[2],16)
	title(914,289,"距钓点  %d m"%roundi(g.xy().distance_to(spot[0])),16,MINT,181,HORIZONTAL_ALIGNMENT_RIGHT)


func food_web():
	plate(Rect2(308,92,804,197),DEEP)
	title(330,124,"近岸食物网",18,WHITE)
	var port:int=menu.g.school.target_port(kind)
	title(480,124,Eco.Regions.PLACE[port]+"   /   "+Eco.Regions.EN[port],14,MINT)
	title(736,124,passage_label(port),14,Frame.SOFT,352,HORIZONTAL_ALIGNMENT_RIGHT)
	for j in 4:
		var x:=410+j*200
		var key:String=Eco.ICONS[kind][j]
		var link:=species_at(j)
		var selected:=link==kind
		var tint:=GOLD if selected else MINT
		if link>=0:key=("goldfish" if selected and gilded else "fish")+str(link)
		dot(x,190,47,"4b4640" if selected else ("286b75" if node_hover==j and link>=0 else "214962"))
		if not selected and link>=0:
			arc(x,190,51,-1.1,-.45,MINT,2.)
			if node_hover==j:arc(x,190,51,0.,TAU,MINT,1.5)
		arc(x,190,47,0.,TAU,tint,1.25)
		icon(key,Vector2(x,190+sin(age*1.8+j)*2.),1.33)
		title(x-95,269,Eco.PLATES[kind][j],17,GOLD if selected else (MINT if link>=0 else WHITE),190,HORIZONTAL_ALIGNMENT_CENTER)
		if j<3:
			stroke(x+63,190,x+132,190,Frame.LINE,2)
			poly([x+137,190,x+125,184,x+125,196],MINT)
			dot(x+64+fposmod(age*.56,1.)*58,190,2.8,MINT)
	for j in 2:
		var x:=308+j*410
		var tint:=GOLD if kind==Eco.KELP and j==1 else MINT
		title(x,329,Eco.ROLE[kind] if j==0 else "垂钓与处理",18,tint)
		if j==1 and Eco.is_echo(kind):
			var supplies=menu.g.remnants
			var material:int=supplies.FISH.find(kind)
			icon("scale"+str(material),Vector2(x+253,322),.4)
			title(x+273,328,"偶获"+supplies.NAMES[material],15,supplies.TINT[material],121,HORIZONTAL_ALIGNMENT_RIGHT)
		stroke(x,345,x+394,345,Frame.LINE,1)
		var lines:Array=Eco.HABITS[kind] if j==0 else Eco.NOTES[kind]
		if kind==Eco.FRECKLE and j==0 and menu.g.school.compared():lines=["两处水域相距数百米，鱼身上的银斑","却像出自同一张底片，左眼下都缺了一点。"]
		if kind==Eco.WALTZ and j==0 and menu.g.school.compared(kind):lines=["起初以为鱼在跟着鸣标屿的雾钟绕圈。","可在听不见钟的断堤，第三拍也慢了半步。"]
		var y:=368.
		for line_text in lines:
			var text_line:=""
			for ch in line_text:
				if text_line.length()==25:
					title(x,y,text_line,16)
					text_line=""
					y+=21.
				text_line+=ch
			title(x,y,text_line,16)
			y+=23.
	bait_strip()

func bait_strip():
	var s=menu.g.s
	for b in Eco.BAITS.size():
		var area:=bait_rect(b)
		var x:=area.position.x
		var y:=area.position.y
		var label:=Eco.bait_response(kind,b)
		var active:bool=s.bait==b
		var col:=Frame.SOFT if label=="忽略" else (GOLD if label=="喜食" else MINT)
		plate(area,"28566a" if b==bait_hover else Frame.ROW,MINT if active else "")
		icon("bait"+str(b),Vector2(x+21,y+24),.48)
		title(x+42,y+20,Eco.BAITS[b],14,WHITE)
		title(x+42,y+38,"已装" if active else ("无限" if b==0 else "× %d"%s.supply[b]),12,MINT if active else Frame.SOFT)
		title(x+area.size.x-40,y+38,label,13,col,33,HORIZONTAL_ALIGNMENT_RIGHT)
