extends Node3D

const Parts=preload("res://island/parts.gd")
const Laser=preload("res://demo/laser_tuning.gd")
const SPOT:=Vector2(14.,6.)
const STOCK:=[
	["聚焦镜","满伤射程  8 → 14 米",28,"focus"],
	["冷却鳍片","脉冲间隔  0.15 → 0.10 秒",36,"cooling"],
	["双芯电容","单发威力  1 → 2",65,"capacitor"],
	["夜光虾 × 6","夜间内湾用饵",4,"bait3"],
	["浮游饵 × 6","西岬礁口用饵",5,"bait4"],
	["岸防炮台","打印模块   ·   室外自动防御",18,"kit11"],
	["藻团 × 10","北侧潮池用饵",4,"bait2"],
	["急救包 × 2","恢复生命值",9,"med"],
	["口粮 × 3","补充饱食度",6,"meal"]]
var g
var actor:=Node3D.new()
var next_day:=2
var banner:MeshInstance3D
var caller:=AudioStreamPlayer.new()
var stock:Array[int]=[]
var stocked_day:=-1

func restock(day:int):
	var rng:=RandomNumberGenerator.new()
	rng.seed=hash([day,g.s.market_seed,1007])
	stock.clear()
	var pool:=[3,4,6,7,8]
	var consumables:=pool.size()
	for i in 3:
		if not g.s.mods[i]:pool.append(i)
	# Keep the same catalogue for this visit, even after a purchase or a reload.
	if g.s.get("stock_date",-1)==day:
		stock.assign(g.s.offers)
	else:
		if day==2 or rng.randf()<.62:stock.append(5)
		var count:=rng.randi_range(4,5)
		# Reserve one place for an unowned part. Never alter an already
		# generated visit, including when restoring an older campaign.
		if pool.size()>consumables:
			stock.append(pool.pop_at(rng.randi_range(consumables,pool.size()-1)))
		while stock.size()<count and not pool.is_empty():
			stock.append(pool.pop_at(rng.randi_range(0,pool.size()-1)))
		g.s.offers=stock.duplicate()
		g.s.stock_date=day
	stocked_day=day

func setup(game):
	g=game
	position=g.land.point(SPOT)
	add_child(caller)
	caller.stream=preload("res://art/market_call.ogg")
	caller.volume_db=3.
	add_child(actor)
	actor.add_to_group("speakers")
	actor.set_meta("role","流浪商人")
	actor.set_meta("talk",chat)
	var k:=Parts.new()
	const cape="ae4d38"
	const trim="ebb760"
	const teal="326974"
	const ink="192c3a"
	for s in [-1.,1.]:
		var foot:=Vector3(.14*s,.09,.02)
		k.box(foot,Vector3(.225,.18,.354),ink,.04)
		k.tube(foot,Vector3(s*.12,.78,0),.095,teal,.118)
		k.tube(foot+Vector3.UP*.1,foot+Vector3.UP*.2,.115,trim)
		var elbow:=Vector3(.356*s,.924,.068)
		k.tube(Vector3(.25*s,1.203,0),elbow,.119,cape,.127)
		k.tube(elbow,Vector3(.263*s,.873,.265),.099,ink,.077)
		k.box(Vector3(.256*s,.871,.267),Vector3(.145,.143,.13),teal,.051)
	k.box(Vector3(0,1.,-.269),Vector3(.67,.77,.322),teal,.073)
	k.tube(Vector3(-.413,1.386,-.29),Vector3(.413,1.386,-.29),.108,trim)
	for x in [-.26,.26]:
		k.tube(Vector3(x,1.386,-.29),Vector3(x+.066,1.386,-.29),.116,ink)
	k.tube(Vector3.UP*.579,Vector3.UP*1.21,.37,cape,.258,10)
	k.tube(Vector3.UP*.598,Vector3.UP*.64,.372,trim,.361,10)
	k.tube(Vector3.UP*.788,Vector3.UP*.869,.344,ink,.327,10)
	k.box(Vector3(.045,.828,.328),Vector3(.208,.143,.074),trim,.026)
	k.tube(Vector3.UP*1.174,Vector3.UP*1.32,.382,teal,.262,10)
	k.tube(Vector3.UP*1.318,Vector3.UP*1.711,.22,ink,.231,14)
	k.box(Vector3(0,1.525,.193),Vector3(.378,.149,.117),k.RUBBER,.046)
	for s in [-1.,1.]:
		k.box(Vector3(.077*s,1.533,.254),Vector3(.044,.073,.018),k.ICE,.012)
	k.tube(Vector3.UP*1.284,Vector3.UP*1.417,.278,"de7740",.245,12)
	k.tube(Vector3.UP*1.414,Vector3.UP*1.448,.251,trim,.236)
	k.tube(Vector3.UP*1.644,Vector3.UP*1.71,.449,trim,.395,16)
	k.tube(Vector3.UP*1.71,Vector3.UP*1.87,.395,teal,.182,16)
	k.tube(Vector3.UP*1.731,Vector3.UP*1.755,.379,trim,.346,16)
	k.finish(actor,"TravellingOutfitter")
	var stall:=Parts.new()
	for j in 2:
		var p:=Vector3(.942,.201+.416*j,.12)
		stall.box(p,Vector3(.815,.406,.52),ink,.062)
		stall.box(p,Vector3(.844,.201,.543),teal if j else cape,.041)
		for x in [-.252,.252]:stall.box(p+Vector3.RIGHT*x,Vector3(.065,.428,.561),trim,.014)
	stall.tube(Vector3(.91,0,-.163),Vector3(.91,2.71,-.163),.032,ink)
	stall.tube(Vector3(.91,2.71,-.163),Vector3(.91,2.82,-.163),.065,k.ICE)
	stall.box(Vector3(1.227,2.334,-.163),Vector3(.626,.625,.031),cape)
	for y in [2.146,2.288,2.43]:
		stall.box(Vector3(1.22,y,-.163),Vector3(.365,.061,.044),trim)
	banner=stall.finish(self,"TradingPost")
	hide()

func chat(_game)->Dictionary:
	return {"name":"流浪商人","role":"TRAVELLING OUTFITTER","start":"hello","pages":{
		"hello":["哟，你这把老款式哪儿捡的？枪身上还有盐花。给它换片散热鳍，还能再用几年。",[["看看你带来的东西。","shop"],["夜里有什么要留心的？","tips"],["下次什么时候来？","route"],["一路顺风。",""]]],
		"tips":["看到它张开鳍，身边亮起橙光，就先往旁边让一步。等它扑空了再打，别跟它硬碰硬。",[["帮我改装一下。","shop"],["再聊两句。","hello"]]],
		"route":["下一趟是第 %d 天。上午九点到，下午五点半走。找起降坪边那面橙旗就行。"%next_day,[["看看货。","shop"],["回见。",""]]]
	}}

func sync():
	# A saved itinerary keeps the same arrival dates across reloads.
	var today:int=g.day()
	var visit:int=g.s.get("market_day",2)
	while visit<today:visit+=gap(visit)
	g.s.market_day=visit
	next_day=visit+gap(visit) if visit==today else visit
	var open:bool=g.s.taught and today==visit and g.minute()>=540. and g.minute()<1050.
	if open and stocked_day!=today:restock(today)
	if open and g.s.get("heard_day",-1)!=today:
		g.s.heard_day=today
		if not g.mute:caller.play()
		g.note("流浪商人   「新货到喽！快来橙旗这边看看吧！」")
	if not open and caller.playing:caller.stop()
	visible=open

func gap(day:int)->int:
	return 5+posmod(hash([day,g.s.market_seed]),4)

func shop(menu):
	menu.page("流浪商人","OUTFITTER","随行货箱","","下次到访  ·  第 %d 天"%next_day)
	if g.sea.state.tier<2:
		menu.purchase_row("远航艇  ·  抗浪加固  /  耐久 180","boat",g.sea.PRICE[2],"boat",2)
	var i_next:int=g.s.laser_tier
	if g.has_laser() and i_next<Laser.PRICES.size():
		menu.purchase_row(Laser.PARTS[i_next]+"  ·  "+Laser.EFFECTS[i_next],Laser.icon(i_next+1),Laser.PRICES[i_next],"tune",i_next+1)
	for i in stock:
		var entry:Array=STOCK[i]
		var b=menu.purchase_row(entry[0]+"  ·  "+entry[1],entry[3],entry[2],"outfit",i)
		if i<3 and g.s.mods[i]:
			b.text="已装配"
			b.disabled=true
			b.add_theme_color_override("font_disabled_color",Color("6be5ca"))

func buy(i:int)->String:
	if not visible or not stock.has(i):return ""
	if i<3 and g.s.mods[i]:return ""
	var entry:Array=STOCK[i]
	if g.s.money<entry[2]:return "余额不足"
	g.s.money-=entry[2]
	g.receipts.gain(entry[3],entry[0].get_slice(" ×",0),[1,1,1,6,6,1,10,2,3][i])
	if i<3:
		g.s.mods[i]=true
		g.hands.mount_mods()
	elif i==5:g.s.kit[g.home.TURRET]+=1
	elif i==6:g.s.supply[2]+=10
	elif i==7:g.s.med+=2
	elif i==8:g.s.meals+=3
	else:g.s.supply[i]+=6
	return ("已装配  " if i<3 else "已购入  ")+entry[0]
