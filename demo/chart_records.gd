extends Control

const Tag=preload("res://demo/recovery_tag.gd")
const Scope=preload("res://demo/gull_scope.gd")
const ORANGE:=Color("ffaf63")
const INK:=Color("0a2435")
const PAPER:=Color("fff6db")
const SEA:=Color("85ead5")
const TAB:=Rect2(0,0,208,36)
const BEARING_TAB:=Rect2(0,200,302,38)
var opened:=false
var day:=0
var tower:=false
var bearing:=false
var face:Font

func setup(atlas):
	face=atlas.g.font
	atlas.add_child(self)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	z_index=6
	position=Vector2(36,73)

func sync(g):
	day=g.s.get("tag_day",0)
	tower=g.s.get("gull_optics",false)
	visible=(day>0 or tower) and not g.practice and not g.trial.active
	queue_redraw()

func clicked(event:InputEvent)->bool:
	return event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT and TAB.has_point(event.position-position)

func bearing_click(event:InputEvent)->bool:
	if not event is InputEventMouseButton or not event.pressed or event.button_index!=MOUSE_BUTTON_LEFT:return false
	var area:=BEARING_TAB if opened else Rect2(0,40,208,36)
	return (opened or bearing) and area.has_point(event.position-position)

func line(x:int,y:int,label:String,ink:Color,font_size:=16):
	draw_string(face,Vector2(x,y),label,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,ink)

func _draw():
	draw_rect(TAB,INK)
	draw_rect(Rect2(0,0,4,36),ORANGE)
	draw_rect(Rect2(13,7,22,22),ORANGE)
	line(18,24,"R",INK,15)
	line(46,24,("回收签   " if day else "旧灯塔   ")+Tag.CODE,ORANGE)
	line(185,24,"−" if opened else "+",PAPER)
	if bearing:
		draw_rect(Rect2(0,40,208,36),INK)
		line(13,64,"B    实验艇 07    /    %d°"%Scope.BEARING,SEA)
	if not opened:return
	draw_rect(Rect2(0,38,302,157),INK)
	if day:
		line(16,65,"佩拉戈斯渔业   /   复捕前三周",ORANGE,15)
		line(16,90,"断堤岛交货    ·    规格不符，已销毁",PAPER)
		draw_dashed_line(Vector2(16,106),Vector2(286,106),Color("53727a"),1.,5.)
		line(16,132,"鸥岩岛旧灯塔   /   复捕前一夜",SEA,15)
		line(16,155,"23:14    同号活体通过监测网",PAPER)
		line(16,182,"第 %d 天    双鳍岛复捕"%day,SEA,14)
	else:
		line(16,65,"鸥岩岛旧灯塔   /   停航日",SEA,15)
		line(16,92,"18:03    栈桥下有银影，岸上无警报",PAPER)
		line(16,132,"回收签   "+Tag.CODE,ORANGE,15)
		line(16,158,"夜间去向    ·    双鳍岛弧沙湾",PAPER)
	if tower:
		draw_rect(BEARING_TAB,INK)
		line(16,225,"B    实验艇 07    ·    21:40 信号中断",SEA)
