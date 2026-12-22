extends "res://demo/item_art.gd"

# Derive the next action from the live scene. Picking a module, opening a menu
# or reaching a waypoint never counts as actually finishing the job.
const BAY:=Vector2(-31,9)
const TASKS:=["安置居住舱","在舱内放床","海边试钓","回舱休息","领取补给","向专员报到","找专员交班","查看舱外爪印"]
const ART:=["kit0","kit1","rod","kit1","bait1","suit","suit","kit0"]
var g
var stage:=-1
var action:=""
var key:=""
var detail:=""
var target:=Vector2.INF
var anchor:=Vector3.ZERO
var last_stage:=-1
var change:=0.
var highlight:=-1
var warning:=false

func setup(game):
	g=game
	face=g.font
	mouse_filter=MOUSE_FILTER_IGNORE
	hide()

func enabled()->bool:
	return not g.s.taught and g.s.get("guidance",true) and g.life.raid<0.

func module()->int:
	if not enabled() or g.day()!=1 or not g.s.issued:return -1
	if not g.home.first(0):return 0
	return -1 if g.home.first(1) else 1

func direct(at:Vector3):
	anchor=at
	target=Vector2(at.x,at.z)

func say(button:String,verb:String,tip:String):
	key=button
	action=verb
	detail=tip

func sync():
	visible=enabled() and not g.seat.active
	if not visible:return
	size=g.belt.size
	target=Vector2.INF
	highlight=-1
	warning=false
	guide()
	if stage!=last_stage:
		change=g.ticks
		last_stage=stage
	queue_redraw()

func guide():
	var h=g.home
	var rod=g.school
	var site:int=module()
	var p:Vector2=g.xy()
	stage=4 if g.day()>1 else (site if site>=0 else (2 if g.s.caught<3 else 3))
	if stage==4 and g.s.claim==g.day():
		stage=7
		var mark=h.claw_mark()
		if not mark.is_empty():
			direct(mark.point)
			if h.tool>=0 or h.chosen>=0:say("右键","取消当前预览","先看看昨晚留下的痕迹。")
			elif rod.state:say("右键","收竿","回住宅区查看舱外的痕迹。")
			else:say("观察","靠近有爪印的外墙","走到舱外，朝金色标记看去。")
		return
	if not g.s.issued or (g.s.caught>=3 and not g.s.handover and g.day()==1):
		stage=5 if not g.s.issued else 6
		var host:Vector3=g.life.host.global_position
		direct(host+Vector3.UP*1.87)
		if h.chosen>=0 or h.tool>=0:say("右键","取消预览","回起降坪找专员。")
		elif rod.state:say("右键","收起鱼竿","试钓已完成，回起降坪找专员。")
		elif g.nearby_speaker()==g.life.host:
			target=Vector2.INF
			say("E","和入职专员交谈","向专员领取鱼竿和打印工具。" if stage==5 else "告诉专员你在海里捞到了什么。")
		elif p.distance_to(target)<3.6:say("瞄准","看向穿白色制服的专员","把准星移到专员身上，按 E 交谈。")
		else:say("移动","前往东侧起降坪","跟随金色标记，靠近穿白色制服的专员。")
		return
	if h.chosen>=0 or h.tool>=0:
		if h.tool>=0 or h.chosen!=site or h.held>=0:
			say("右键","取消当前预览","也可以先完成摆放，再继续入职。")
			return
		if h.why!="":
			warning=true
			if site==0:
				if not h.LOT.encloses(h.rect({"k":0,"r":0,"p":h.aim})):
					direct(g.land.point(g.land.PLOT,.25))
					say("移动","让整个舱体进入白框","往草地中央走，别让边角越线。")
				else:say("后退","给舱体留出空间","稍微抬高视线，让预览离开脚下。")
			else:
				if "门口" in h.why:say("移动","把床挪到门边一侧","在门口留一条能进出的通道。")
				elif "后退" in h.why:say("后退","给床让出位置","瞄准离脚下稍远的一块地板。")
				else:say("瞄准","看向舱内空地","稍微低头，瞄准墙边的地板。")
			return
		if site==0:say("左键","确认放下居住舱","金色框是门，按 R 可以换个朝向。")
		else:say("左键","放下床","按 R 旋转床头，避开门口。")
		return
	if stage==4:
		if rod.state:
			say("右键","收竿后去领补给","领取配给前，岛上的时钟会暂停。")
		elif p.distance_to(g.land.PORT)>=10.:
			direct(g.land.point(g.land.PORT,1.6))
			say("移动","前往东侧起降坪","跟随金色标记靠近补给机。")
		elif not g.terminal_ready():say("等待","等补给机降落","领取配给前，岛上的时钟会暂停。")
		else:say("E","打开补给站","点击「领取」拿到口粮和基础饵。")
		return
	if stage==0:
		if not h.LOT.grow(-1.).has_point(p):
			direct(g.land.point(g.land.PLOT,.25))
			say("WASD","走进白线围起的草地","沿小路向西走，金色标记指向住宅区。")
		else:printer(0)
		return
	if stage==3 and rod.state:
		say("右键","收竿后回舱休息","试钓完成，也可以继续钓鱼。")
		return
	var inside=false
	for item in g.s.homes:
		if item.k==0 and h.rect(item).grow(-.08).has_point(p):
			inside=true
			break
	if stage==2 and (not inside or rod.state):
		angler(rod,p)
		return
	var leaving:bool=stage==2
	if (inside and leaving) or (not inside and not leaving):
		doorway(p,leaving)
		return
	if stage==1:
		printer(1)
		return
	var bed=h.first(1)
	if g.door_hint:
		say("瞄准","把准星从舱门移到床上","靠近床头，低头看向床垫。")
		direct(g.land.point(bed.p,.72))
	elif g.target_item and g.target_item.k==1:
		say("E","打开休息菜单","选择「睡一大觉」，明早补给机会来。")
	else:
		direct(g.land.point(bed.p,.72))
		say("瞄准","走到床边，低头看床","试钓完成，今晚可以收工了。")

func printer(which:int):
	if g.hands.current!=3:
		highlight=3
		say("3","拿出打印枪","朝前方空地看，给小屋留足空间。" if which==0 else "站到一侧，面向另一侧的地板。")
	else:
		say("Z","打开打印目录","点击带金色标记的「%s」。"%g.home.NAMES[which])

func doorway(p:Vector2,leaving:bool):
	var best=null
	var dist:=INF
	for d in g.home.doors:
		if d.shared:continue
		var v:Vector3=d.rail.global_position
		var gap:=p.distance_to(Vector2(v.x,v.z))
		if gap<dist:
			dist=gap
			best=d
	if best==null:
		say("移动","靠近居住舱","从舱门进出。")
		return
	direct(best.rail.global_position+Vector3.UP*1.35)
	if best.open and dist<3.5:
		say("移动","走出居住舱" if leaving else "走进居住舱","舱门稍后会自动关闭。")
	elif g.door_hint and not g.door_hint.open:
		say("E","打开舱门","出门向西去弧沙湾。" if leaving else "开门后走进去，再操作打印枪。")
	elif dist<3.5:
		say("瞄准","把准星移到舱门上","找带有两条青色把手的那一面。")
	else:
		say("移动","前往居住舱的门口","金色标记指向舱门，沿外墙绕过去。")

func angler(rod,p:Vector2):
	if rod.snag:
		if rod.state==rod.WAITING:say("等待","留意浮漂","水下好像有什么东西。")
		elif rod.progress>=1.:say("观察","看看钩上挂着什么","握柄上似乎刻着一串数字。")
		else:say("按住","左键慢慢收线","很沉，像是钩住了什么硬东西。")
		return
	match rod.state:
		rod.WINDUP:
			if rod.castable:say("松开","松开左键抛竿","下方细线的绿色段是可落水范围。")
			else:say("调整","把落点移进水中","看下方提示调整，右键可以取消。")
		rod.WAITING:
			if rod.elapsed<rod.flight:say("等待","等鱼饵落水","落水后留意浮漂，不用一直按左键。")
			elif rod.dip>0.:say("等待","鱼在试探，先别提竿","等浮漂完全沉下去再点左键。")
			else:say("等待","留意浮漂","轻点几下是试饵，沉入水中才提竿。")
		rod.BITE:say("左键","现在提竿！","浮漂沉了，趁金色计时条还没走完。")
		rod.REEL:
			if rod.slack>.38 and not rod.burst:say("左键","按住收紧鱼线","鱼线太松，鱼就会挣脱。")
			elif rod.burst or rod.tension>.72:say("松开","松开左键放线","等拉力降下来，再按住左键收线。")
			elif rod.next_run<.42:say("注意","鱼要冲刺了","准备松开左键，等鱼游慢再收线。")
			else:say("按住","按住左键收线","注意左下角张力，鱼冲刺时松手。")
		_:
			if not rod.show_rod or not rod.near_bank:
				if p.distance_to(BAY)>4.5:
					direct(g.land.point(BAY,.25))
					say("移动","前往西侧弧沙湾","跟随金色标记到沙滩，按住 Shift 跑。")
					return
				if not rod.show_rod:
					highlight=1
					say("1","拿出鱼竿","面朝西边的海，抛竿时会自动挂饵。")
				else:say("瞄准","面朝海面，靠近水边","站在干沙上，别走进深水。")
			elif rod.castable:
				if g.has_laser() and g.s.caught==2:say("左键","再钓一条鱼就能交班","打捞的旧激光器已放入快捷栏 2。")
				elif rod.landed_timer>0.:say("左键","再钓 %d 条就能交班"%(3-g.s.caught),"鱼已收入背包。可以直接再抛一竿。")
				else:say("左键","轻点抛竿","先试一次近抛。想抛远就长按蓄力。")
			elif rod.water_band.y>rod.water_band.x:
				say("按住","长按左键蓄力","等落点变绿，再松开左键。")
			else:say("调整","对准前方水面",rod.cast_problem)

func _draw():
	if stage<0:return
	var age:float=g.ticks-change
	var x:=34.
	var y:=roundf(107.-7.*(1.-smoothstep(0.,.28,age)))
	var tint:=RED if warning else GOLD
	plate(Rect2(x,y,340,122),"0d283be8","c7f2f12a")
	rect(x,y,3,122,tint)
	var step:int=[1,2,3,5,6,0,4,7][stage]
	for i in 8:
		rect(x+18+38*i,y+15,33,3,MINT if i<step else (GOLD if i==step else "426171"))
	icon(ART[stage],Vector2(x+35,y+42),.55)
	title(x+61,y+49,TASKS[stage],18,WHITE)
	var count:=("练习  %02d / 08" if g.practice else "入职  %02d / 08")%(step+1)
	if stage==2:count="已钓  %d / 3"%g.s.caught
	title(x+196,y+48,count,14,MINT,124,HORIZONTAL_ALIGNMENT_RIGHT)
	rect(x+18,y+65,54,25,tint)
	title(x+18,y+83,key,14,DEEP,54,HORIZONTAL_ALIGNMENT_CENTER)
	title(x+83,y+84,action,17,WHITE)
	title(x+18,y+111,detail,15,"c5dfe6",312)
	if highlight>0:
		var left:=roundf((size.x-436.)*.5)+74*(highlight-1)
		draw_rect(Rect2(left-2,size.y-93,70,69),Color(GOLD),false,2.)
		var top:=size.y-100.+sin(g.ticks*4.)*2.
		poly([left+26,top-7,left+40,top-7,left+33,top],GOLD)
	if target.is_finite() and not g.eyes.is_position_behind(anchor):
		var pos:Vector2=g.eyes.unproject_position(anchor)
		if pos.distance_to(size*.5)<36. or not Rect2(31,122,size.x-62,size.y-269).has_point(pos):return
		if Rect2(x-18,y-18,376,160).has_point(pos):return
		pos.y-=4.*sin(g.ticks*3.)
		for c in ["0d283bda",GOLD]:
			var points:=PackedVector2Array([pos+Vector2.UP*11,pos+Vector2.RIGHT*10,pos+Vector2.DOWN*11,pos+Vector2.LEFT*10,pos+Vector2.UP*11])
			draw_polyline(points,Color(c),6. if c!=GOLD else 3.,true)
		dot(pos.x,pos.y,3,GOLD)
