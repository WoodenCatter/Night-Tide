extends "res://demo/item_art.gd"
const Frame=preload("res://demo/menu_frame.gd")
const FOAM=Color("f8f6e9")
var menu
var page:=""
const POSTERS={"pause":"OFF DUTY","restart":"RESET"}

func lettering(p:Vector2,text:String,pt:int,c:Color):
	draw_string(face,p,text,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,c)

func shape(points:Array,c:Color):
	var arr:=PackedVector2Array()
	for i in range(0,points.size(),2):arr.append(Vector2(points[i],points[i+1]))
	draw_colored_polygon(arr,c)

func stratum(y:float,amp:float,phase:float,color:Color):
	var a:=PackedVector2Array([Vector2(-1,size.y)])
	for i in range(-1,int(size.x)+3,3):
		a.append(Vector2(i,y+amp*(sin(i*.027+phase)+.4*cos(.052*i+phase))))
	a.append(Vector2(size.x+1,size.y))
	draw_colored_polygon(a,color)

func poster():
	var h:=size.y
	var mid:=h*.56
	draw_rect(Rect2(Vector2.ZERO,size),Color(INK))
	for i in range(0,int(mid)+1,2):
		var t:=float(i)/mid
		var tone:=Color("0b3047").lerp(Color("288a94"),smoothstep(.07,.88,t))
		tone=tone.lerp(Color("f6ba83"),smoothstep(.71,1.,t))
		draw_rect(Rect2(0,i,size.x,2.2),tone)
	var sun:=Vector2(171,mid-43)
	draw_circle(sun,58,Color(GOLD))
	for radius in [65.,78.,100.]:
		draw_arc(sun,radius,0,TAU,128,Color("f7e4ba55"),1.1,true)
	for j in 25:
		draw_circle(Vector2(fmod(79*j+13.,247.),fmod(39*j+8.,mid-120.)+88.),.9,Color("f4f7db80"))
	draw_rect(Rect2(0,mid,size.x,h-mid),Color("4ec6bb"))
	for j in 13:
		draw_line(Vector2(128+j*3,mid+4*j),Vector2(224-j*4,mid+4*j),Color("ffdd9c"),2)
	shape([0,mid+20,0,mid-4,35,mid-10,47,mid-54,66,mid-90,91,mid-120,113,mid-135,99,mid-92,95,mid-44,110,mid-3,129,mid+8],Color("175068"))
	shape([82,mid+14,118,mid-5,132,mid-38,158,mid-65,151,mid-24,165,mid+5,201,mid+14],Color("166073"))
	stratum(mid+20,7,.8,Color("1d949b"))
	stratum(mid+39,12,4.2,Color("126478"))
	stratum(mid+69,16,2.3,Color(INK))
	for j in 3:
		var y:=mid+23+j*13
		draw_arc(Vector2(41+j*9,y+49),54,4.28,5.12,20,Color(MINT),1.5,true)
	draw_line(Vector2(23,31),Vector2(39,18),Color(MINT),3,true)
	draw_line(Vector2(34,34),Vector2(51,20),Color(MINT),3,true)
	lettering(Vector2(61,33),"NIGHT TIDE",19,FOAM)
	lettering(Vector2(24,h-76),"双鳍岛",28,FOAM)
	lettering(Vector2(24,h-49),"TWINFIN   /   STATION   07",13,Color(MINT))
	draw_line(Vector2(24,h-38),Vector2(224,h-38),Color("69bdbb66"),1.)
	lettering(Vector2(24,h-15),POSTERS[page],12,Color(GOLD))

func _draw():
	if not face or not menu:return
	if POSTERS.has(page):
		poster()
		return
	var g=menu.g
	var s=g.s
	var item=g.home.find_id(menu.ident)
	if page in ["store","sleep"] and not item:return
	var key:="bag"
	var name_text:=""
	var code:="07"
	var rows:=[]
	var unlocked:=0
	var edible:=0
	var value:=0
	for f in s.bag:
		if f.locked or g.school.Eco.toxic(f):continue
		unlocked+=1
		value+=g.school.price(f)
		if not g.school.Eco.is_echo(f.kind):edible+=1
	if page in ["store","sleep"]:
		key="kit"+str(item.k)
		name_text=g.home.NAMES[item.k]
		code="%03d"%item.id
		match item.k:
			1:rows=[["精力","%d / 100"%ceili(menu.g.energy())],["饱食","%d / 100"%ceili(s.food)],["闹钟",g.format_time(s.alarm) if s.alarm>0 else "未设置"]]
			2,5:
				var limit:=4 if item.k==5 else 30
				rows=[["容量","%d 格"%limit],["已存放","%d 条"%item.stored.size()],["剩余空间","%d 格"%(limit-item.stored.size())]]
			4:rows=[["当前饱食","%d / 100"%ceili(s.food)],["普通烤鱼","+45"],["安全食材","%d 条"%edible]]
			6:
				for b in range(1,g.school.BAIT.size()):
					rows.append([g.school.BAIT[b],"× %d"%s.supply[b]])
	elif page=="outfitter":
		name_text="激光器配件"
		key=Laser.icon(s.laser_tier)
		rows=[["满伤射程","14 m" if s.mods[0] else "8 m"],["脉冲间隔","0.10 s" if s.mods[1] else "0.15 s"],["单发威力","2" if s.mods[2] else "1"]]
		if s.laser_tier:rows.append(["改装",Laser.PARTS[s.laser_tier-1]])
	elif page=="journal":
		name_text="垂钓记录"
		key=Tackle.icon(s)
		rows=[["累计钓获","%d 条"%s.caught],["已发现","%d / %d"%[s.best.size()-s.best.count(0.),g.school.FISH.size()]],["最大体长","%.1f cm"%s.best.max()]]
	else:
		name_text="无人补给机"
		key="carrier"
		rows=[["离港时间","08:00"],["可出售","%d 条"%unlocked],["合计","%d CR"%value]]
	plate(Rect2(Vector2.ZERO,size),Frame.CARD)
	title(22,44,name_text,20)
	title(170,43,"# "+code,15,MINT,76,HORIZONTAL_ALIGNMENT_RIGHT)
	# Square registration marks around the illustration.
	rect(22,76,224,228,"0f2c3e")
	for j in 11:
		var pos:=34+j*20
		stroke(pos,76,pos,304,"204254",1.)
		stroke(22,pos+56,246,pos+56,"204254",1.)
	for x in [-1,1]:
		for y in [-1,1]:
			var a:int=134+x*112
			var b:int=190+y*114
			stroke(a,b,a-13*x,b,"6ab0b4")
			stroke(a,b,a,b-13*y,"6ab0b4")
	icon(key,Vector2(134,190),2.75)
	for i in rows.size():
		var y:=321+i*mini(48,156/rows.size())
		stroke(22,y,246,y,Frame.LINE,1.)
		title(22,y+25,rows[i][0],16,Frame.SOFT)
		title(113,y+25,rows[i][1],17,MINT if i==2 else WHITE,133,HORIZONTAL_ALIGNMENT_RIGHT)

