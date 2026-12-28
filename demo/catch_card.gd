extends "res://demo/item_art.gd"

const LINE_EDGE="6998a16b"
var rod

func sync(game):
	rod=game.school
	face=game.font
	size=game.belt.size
	visible=rod.landed_timer>0.
	if visible:
		modulate.a=smoothstep(0.,rod.FADE_TIME,rod.landed_timer)
		queue_redraw()

func _draw():
	if not rod or rod.landed_timer<=0.:return
	var it=rod.last_fish
	var x:=size.x-362.
	var y:=97.+(1.-smoothstep(0.,.24,rod.CARD_TIME+rod.FADE_TIME-rod.landed_timer))*(-8.)
	var badge:="首次钓获" if rod.landing.first else ("个人纪录" if rod.landing.best else "已入背包")
	if rod.Eco.RARITY[it.kind]>=3:badge=rod.Eco.rarity(it.kind)
	if it.get("gold",false):badge="鎏金个体"
	if it.has("recovery_tag"):badge=it.recovery_tag
	if rod.Eco.toxic(it):badge="有毒"
	plate(Rect2(x,y,337,127),"0b2334f5",LINE_EDGE)
	dot(x+56,y+62,40,"1e4655")
	icon(catch_icon(it),Vector2(x+56,y+62),1.24)
	title(x+112,y+32,rod.FISH[it.kind],20)
	title(x+245,y+31,badge,14,RED if rod.Eco.toxic(it) else (GOLD if rod.landing.best or it.get("gold",false) else MINT),74,HORIZONTAL_ALIGNMENT_RIGHT)
	title(x+112,y+61,"%.1f cm  /  %.2f kg"%[it.cm,it.kg],16)
	title(x+252,y+61,"禁售" if rod.Eco.toxic(it) else "%d CR"%rod.price(it),16,RED if rod.Eco.toxic(it) else GOLD,67,HORIZONTAL_ALIGNMENT_RIGHT)
	if it.has("recovery_tag"):
		plate(Rect2(x,y+127,337,36),GOLD)
		title(x,y+151,"回收签已复制    ·    M 航图查看",16,DEEP,337,HORIZONTAL_ALIGNMENT_CENTER)
	elif rod.Eco.toxic(it):
		plate(Rect2(x,y+127,337,36),RED)
		title(x,y+151,"东池绯膜藻    ·    烤食仍会扣血",16,DEEP,337,HORIZONTAL_ALIGNMENT_CENTER)
	elif rod.landing.get("compared",false):
		plate(Rect2(x,y+127,337,36),GOLD)
		title(x,y+151,"两岛对照完成    ·    J 查看"+("三拍记录" if it.kind==rod.Eco.WALTZ else "星斑记录"),16,DEEP,337,HORIZONTAL_ALIGNMENT_CENTER)
	elif rod.landing.get("matched",false):
		plate(Rect2(x,y+127,337,36),MINT)
		title(x,y+151,"目标钓获    ·    J  查看图鉴",16,DEEP,337,HORIZONTAL_ALIGNMENT_CENTER)
	if rod.state!=rod.IDLE:
		title(x+112,y+92,"已存入背包",15,MINT)
	else:
		rect(x+112,y+75,24,23,MINT)
		title(x+112,y+92,"L",14,DEEP,24,HORIZONTAL_ALIGNMENT_CENTER)
		title(x+145,y+92,"已锁定 · 再按解锁" if it.locked else "锁定",15,MINT)
		if not it.locked:
			rect(x+203,y+75,24,23,GOLD)
			title(x+203,y+92,"V",14,DEEP,24,HORIZONTAL_ALIGNMENT_CENTER)
			title(x+236,y+92,"松开取消" if rod.release_time>=0. else "长按放生",15,GOLD)
	rect(x+19,y+114,299,3,BLUE)
	if rod.release_time>=0.:rect(x+19,y+113,299*rod.release_time/rod.RELEASE_HOLD,5,GOLD)
	else:rect(x+19,y+114,299*clampf((rod.landed_timer-rod.FADE_TIME)/rod.CARD_TIME,0.,1.),3,MINT)

