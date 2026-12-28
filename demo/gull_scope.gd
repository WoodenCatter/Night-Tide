extends Control

const Tag=preload("res://demo/recovery_tag.gd")
const INK:=Color("071b2a")
const SEA:=Color("7af3d1")
const GOLD:=Color("ffb969")
const PAPER:=Color("edf8e9")
const GRID:=Color("386773")
const CENTER:=Vector2(480,245)
const SCREEN:=Vector2(960,540)
const BEARING:=342
const BACK:=Rect2(41,468,110,44)
const LEFT:=Rect2(269,459,70,55)
const RIGHT:=Rect2(621,459,70,55)
const ACTION:=Rect2(355,459,250,55)
var face:Font
var offset:=0
var elapsed:=0.
var replay:=false
var fault:=false
var hover:=Vector2.INF
var previous_offset:=0.
var slide:=0.
var error_flash:=0.

func setup(atlas):
	atlas.add_child(self)
	z_index=15
	face=atlas.g.font
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	hide()

func in_reach(g)->bool:
	if g.sea.state.get("port",0)!=1 or g.sea.state.afloat or g.life.raid>=0.:return false
	if g.trial.active or g.practice or not g.s.taught or g.school.state or g.hands.consuming or g.home.chosen>=0:return false
	var point:Vector3=g.sea.rock.to_global(g.sea.rock.eyepiece)
	var delta:Vector3=point-g.eyes.global_position
	return delta.z>.15 and delta.length_squared()<3.*3. and -g.eyes.global_basis.z.dot(delta.normalized())>.71

func initial_offset(g)->int:
	if g.s.gull_optics:return 0
	var steps:=4+posmod(g.s.market_seed,4)
	return -steps if g.s.market_seed%2 else steps

func start(g):
	offset=initial_offset(g)
	previous_offset=offset
	hover=Vector2.INF
	slide=0.
	error_flash=0.
	fault=false
	replay=g.s.gull_optics
	elapsed=0.
	show()
	queue_redraw()

func layout_scale()->float:
	return minf(size.x/SCREEN.x,size.y/SCREEN.y)

func handle(g,event:InputEvent,key:int):
	if event is InputEventMouseMotion:
		hover=(event.position-size*.5)/layout_scale()+SCREEN*.5
		return
	if event is InputEventMouseButton and event.pressed:
		var p:Vector2=(event.position-size*.5)/layout_scale()+SCREEN*.5
		if event.button_index==MOUSE_BUTTON_RIGHT:key=KEY_ESCAPE
		elif event.button_index==MOUSE_BUTTON_LEFT:
			if LEFT.has_point(p):key=KEY_LEFT
			elif RIGHT.has_point(p):key=KEY_RIGHT
			elif ACTION.has_point(p):key=KEY_ENTER
			elif BACK.has_point(p):key=KEY_ESCAPE
		elif event.button_index==MOUSE_BUTTON_WHEEL_UP:key=KEY_RIGHT
		elif event.button_index==MOUSE_BUTTON_WHEEL_DOWN:key=KEY_LEFT
	if key in [KEY_ESCAPE,KEY_M]:
		g.show_map(false)
		return
	if key in [KEY_ENTER,KEY_KP_ENTER,KEY_E,KEY_SPACE]:
		if replay:
			hide()
			g.atlas.show_bearing()
			return
		if offset!=0:
			error_flash=.28
			g.tone(210.,.085)
			return
		if not in_reach(g):g.show_map(false);return
		g.s.gull_optics=true
		if not g.save_game():
			g.s.gull_optics=false
			fault=true
			queue_redraw()
			return
		g.sea.rock.set_alignment(0)
		g.tone(810.,.14)
		replay=true
		elapsed=0.
	elif not replay and key in [KEY_LEFT,KEY_A,KEY_RIGHT,KEY_D]:
		previous_offset=reading()
		slide=.15
		error_flash=0.
		offset=clampi(offset+(1 if key in [KEY_RIGHT,KEY_D] else -1),-9,9)
		g.tone(675. if offset==0 else 385.,.04)
	else:return
	queue_redraw()

func _process(dt:float):
	if not visible:return
	slide=maxf(0.,slide-dt)
	error_flash=maxf(0.,error_flash-dt)
	elapsed=fposmod(elapsed+dt,9.)
	queue_redraw()

func reading()->float:
	return lerpf(offset,previous_offset,smoothstep(0.,.15,slide))

func text_at(at:Vector2,value:String,color:Color,px:=16,w:=320.):
	draw_string(face,at-Vector2(w*.5,0),value,HORIZONTAL_ALIGNMENT_CENTER,w,px,color)

func button(area:Rect2,label:String,lit:=false):
	var over:=area.has_point(hover)
	var edge:=GOLD if error_flash>0. and area==ACTION else (SEA if lit or over else GRID)
	draw_rect(area,SEA if lit else (Color("22505d") if over else Color("143444")))
	draw_rect(area,edge,false,1.5)
	text_at(area.get_center()+Vector2(0,6),label,INK if lit else PAPER,17,area.size.x)

func target(x:float,color:Color):
	var p:=CENTER+Vector2(x,-22)
	var intensity:=.85+.15*cos(elapsed*TAU)
	for i in range(4,0,-1):
		draw_circle(p,i*5.,Color(color,.065*intensity))
	draw_line(p,p+Vector2(0,59),color,2.)
	draw_line(p+Vector2(-18,58),p+Vector2(18,58),color,4.)
	for i in 4:
		var foot:=p+Vector2(0,18+i*10)
		var width:=2.5+i*2.
		draw_line(foot-Vector2(width,0),foot+Vector2(width+2,10),Color(color,.65),1.)
		draw_line(foot+Vector2(width,0),foot+Vector2(-width-2,10),Color(color,.65),1.)
	draw_arc(p,9.,0,TAU,32,color,2.,true)
	draw_circle(p,3.,color)
	for i in 11:
		var d:=Vector2(sin(i*1.6+elapsed*3.)*4.,64.+i*3.)
		draw_line(p+d-Vector2(6,0),p+d+Vector2(6,0),Color(color,.52-.04*i),1.)
	for side in [-1,1]:
		draw_line(p+Vector2(13*side,0),p+Vector2(26*side,0),color,1.)
		draw_line(p+Vector2(0,18),p+Vector2(10*side,57),color,2.)

func lens():
	# Graduated glass and a coastal horizon, all in the instrument's local scale.
	draw_circle(CENTER,201.,Color("061622"))
	draw_arc(CENTER,201.,0,TAU,160,Color("224b56"),1.5,true)
	var horizon:=-4. if replay else 35.
	var edge:=PackedVector2Array()
	var colors:=PackedColorArray()
	for i in 128:
		var p:=Vector2.from_angle(i*TAU/128.)*178.
		edge.append(CENTER+p)
		colors.append(Color("091c37").lerp(Color("347583"),smoothstep(-166.,35.,p.y)))
	draw_polygon(edge,colors)
	for i in 40:
		var p:=Vector2(posmod(i*73,290)-145,-posmod(i*51,175))
		if p.length_squared()<165.*165.:draw_circle(CENTER+p,.8,Color(PAPER,.39))
	# Two headlands, broken reflections and a fixed vertical datum.
	for side in [-1.,1.]:
		var shape:=PackedVector2Array()
		for i in 21:
			var u:=i/20.
			var h:float=(1.-u)*(22.+6.*sin(i*1.34)+8.*cos(i*.42+side))
			shape.append(CENTER+Vector2((173.-u*118.)*side,horizon-h))
		shape.append(CENTER+Vector2(173.*side,horizon))
		draw_colored_polygon(shape,Color("102f43"))
	edge.clear()
	var a:=asin(horizon/178.)
	for i in 81:edge.append(CENTER+Vector2.from_angle(lerpf(a,PI-a,i/80.))*178.)
	draw_colored_polygon(edge,Color("092533"))
	draw_line(CENTER+Vector2(-172,horizon),CENTER+Vector2(172,horizon),Color(SEA,.4),1.)
	for i in 57:
		var p:=Vector2(posmod(i*47,300)-150+sin(elapsed*1.4+i)*4.,horizon+posmod(i*19,106))
		if p.length_squared()<156.*156.:
			draw_line(CENTER+p,CENTER+p+Vector2(6.+i%14,0),Color(SEA,.08+.04*(i%3)),1.)
	for i in 2:
		draw_arc(CENTER,176.-i*5.,0,TAU,140,Color("05203270"),3.,true)
	draw_line(CENTER+Vector2(0,-177),CENTER+Vector2(0,-148),SEA,1.4)
	for side in [-1,1]:
		draw_line(CENTER+Vector2(178*side,0),CENTER+Vector2(154*side,0),Color(SEA,.8),1.5)
		draw_circle(CENTER+Vector2(205*side,0),2.1,GRID)

func film():
	# The service scope replays a short sonar sweep, not a live encounter.
	var u:=elapsed/9.
	var pos:=Vector2(490.*u-245.,47.+sin(u*TAU)*7.)
	# A large body resolves into smaller, out-of-phase silver returns.
	for i in 53:
		var x:=i/52.
		var w:=sin(sqrt(x)*PI)*16.+2.
		var y:=sin(x*8.-elapsed*3.)*11.*x
		for j in 4:
			var p:=pos+Vector2((.5-x)*132.,y+w*((j-1.5)*.58+.17*sin(i*4.+j+elapsed*2.)))
			var fade:=1.-smoothstep(135.,164.,p.length())
			if fade<=0.:continue
			var tint:=Color(SEA.lerp(PAPER,x),fade*(.68+.24*cos(x*18.-elapsed*4.+j)))
			draw_line(CENTER+p, CENTER+p+Vector2(2.8,.9*cos(i*.4-elapsed*3.)),tint,1.45)
	for x in [-96,96]:
		draw_line(CENTER+Vector2(x,-9),CENTER+Vector2(x,89),GRID,6.)
		draw_line(CENTER+Vector2(x,16),CENTER+Vector2(x*.7,-11),GRID,3.)
		draw_line(CENTER+Vector2(x,-29),CENTER+Vector2(x,-11),PAPER,2.)
		draw_circle(CENTER+Vector2(x,-29),3.,GOLD)
	draw_line(CENTER+Vector2(-127,-10),CENTER+Vector2(127,-10),PAPER,4.)
	draw_line(CENTER+Vector2(-96,-21),CENTER+Vector2(96,-21),PAPER,1.)
	for x in range(-80,96,16):draw_line(CENTER+Vector2(x,-21),CENTER+Vector2(x,-11),PAPER,1.)
	text_at(CENTER+Vector2(0,-93),"18:03:%02d"%int(elapsed),PAPER,20)
	text_at(CENTER+Vector2(0,-65),"停航日    /    北栈桥",SEA)
	text_at(CENTER+Vector2(0,123),"岸上警报    0",PAPER)
	draw_arc(CENTER,180.,-PI*.5,TAU*u-PI*.5,96,SEA,2.5,true)

func _draw():
	draw_rect(Rect2(Vector2.ZERO,size),INK)
	var k:=layout_scale()
	draw_set_transform((size-SCREEN*k)*.5,0.,Vector2.ONE*k)
	lens()
	draw_arc(CENTER,190.,0.,TAU,120,GRID,2.,true)
	for i in 80:
		var d:=Vector2.from_angle(i*TAU/80.)
		draw_line(CENTER+d*181.,CENTER+d*(195. if i%5==0 else 186.),SEA if i%5==0 else GRID,1.4)
	text_at(Vector2(480,31),"鸥岩岛   /   旧搜救塔",PAPER,21)
	button(BACK,"Esc  离开")
	if replay:
		film()
		text_at(Vector2(144,200),"回收签   "+Tag.CODE,GOLD,18,240)
		text_at(Vector2(144,233),"监测网   ·   活体",PAPER,16,240)
		text_at(Vector2(816,200),"实验艇   07",SEA,18,240)
		text_at(Vector2(816,233),"21:40    信号中断",PAPER,16,240)
		text_at(Vector2(816,275),"%d°"%BEARING,GOLD,32,240)
		button(ACTION,"Enter   查看方位线",true)
	else:
		if offset or slide>0.:target(0.,SEA)
		target(reading()*12.,GOLD if offset else PAPER)
		text_at(CENTER+Vector2(0,117),"让两盏灯重合" if offset else "灯影重合",PAPER)
		button(LEFT,"←")
		button(RIGHT,"→")
		button(ACTION,"写入失败，重试" if fault else "Enter   校正",offset==0)
