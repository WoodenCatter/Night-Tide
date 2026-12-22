extends "res://demo/item_art.gd"
const POINTS:=["北","东北","东","东南","南","西南","西","西北"]
const TINT:={"home":MINT,"ship":"c6e2ff","shop":GOLD,"foe":RED,"goal":GOLD,"boat":"78f3e3","tower":"ffb750"}
var g
var marks:=[]
var heading:=0.
var previous:=[]
var width:=0.

func sync(game):
	g=game
	face=g.font
	size=g.belt.size
	width=minf(size.x*.39,592.)
	heading=wrapf(-g.eyes.rotation.y,0.,TAU)
	marks=[]
	var room=g.home.first(0)
	if room:add_mark("home",room.p)
	if g.docked():add_mark("ship",g.land.PORT)
	if g.rover.visible:add_mark("shop",g.rover.SPOT)
	if g.sea.state.tier:
		if not g.sea.state.afloat:add_mark("boat",g.sea.PORTS[g.sea.state.port])
		else:
			var dest:int=g.sea.destination()
			add_mark("tower" if dest==1 else "boat",g.sea.PORTS[dest])
			if dest!=0:add_mark("boat",g.sea.PORTS[0])
		for foe in g.sea.foes:add_mark("foe",foe.p)
	var info:Array=g.hint_target()
	if g.induction.visible:
		if g.induction.target.is_finite():add_mark("goal",g.induction.target)
	elif info[1]=="上岸点" or (g.s.tracked>=0 and g.life.raid<0.):add_mark("goal",info[2])
	for f in g.life.foes:
		if not f.leaving:add_mark("foe",f.p)
	var key:=[size,heading,marks]
	if key!=previous:
		previous=key
		queue_redraw()

func add_mark(kind:String,world:Vector2):
	var delta:Vector2=world-g.xy()
	if delta.length_squared()<.25:return
	var bearing:=atan2(delta.x,-delta.y)
	var d:=angle_difference(heading,bearing)
	var x:=roundf(clampf(d/(PI*.5),-1.,1.)*(width*.5-11.))
	var band:=1 if kind=="foe" else 0
	for mark in marks:
		if mark[0]==kind and absf(mark[1]-x)<21.:
			mark[3]+=1
			return
		if absf(mark[1]-x)<23. and mark[2]==band:band+=1
	marks.append([kind,x,band,1,absf(d)>PI*.5])

func _draw():
	var mid:=size.x*.5
	var w:=width*.5
	for i in 56:
		var x:=i*width/56.
		var fog:=Color("0e283e")
		fog.a=sin(PI*(i+.5)/56.)*.25
		draw_rect(Rect2(roundf(mid-w+x),9,roundf(mid-w+x+width/56.)-roundf(mid-w+x),47),fog)
	for i in 72:
		var d:=angle_difference(heading,i*TAU/72.)
		if absf(d)>PI*.49:continue
		var x:=roundf(mid+d/(PI*.5)*(w-11.))
		var color:=MINT if i==0 else WHITE
		if i%9==0:
			var label:String=POINTS[i/9]
			var pt:=18 if i%18==0 else 13
			draw_string_outline(face,Vector2(x-23,34),label,HORIZONTAL_ALIGNMENT_CENTER,46,pt,4,Color("102639a4"))
			title(x-23,33,label,pt,color,46,HORIZONTAL_ALIGNMENT_CENTER)
		rect(x,39,1.4,10 if i%3==0 else 4,"fff8dfc9")
	poly([mid-6,53,mid+6,53,mid,44],GOLD)
	for mark in marks:
		var x:float=mid+mark[1]
		var y:float=69.+mark[2]*21.
		var color:String=TINT[mark[0]]
		if mark[4]:
			var s:=signf(x-mid)
			poly([x+s*12,y-4,x+s*17,y,x+s*12,y+4],color)
		dot(x,y,10.7,"0a253cce")
		match mark[0]:
			"boat":
				poly([x-8,y,x+8,y,x+5,y+5,x-5,y+5],color)
				rect(x-4,y-5,8,4,color)
			"tower":
				poly([x-4,y+6,x-2,y-2,x+2,y-2,x+4,y+6],color)
				rect(x-4,y-6,8,3,color)
			"home":
				poly([x-8,y,x,y-7,x+8,y,x+6,y,x+6,y+6,x-6,y+6,x-6,y],color)
				rect(x-2,y+1,4,5,INK)
			"ship":
				rect(x-4,y-3,8,8,color)
				for side in [-1,1]:
					stroke(x,y,x+side*7,y-3,color,2)
					rect(x+side*6-3,y-5,6,2,color)
			"shop":
				poly([x-8,y,x-5,y-6,x+5,y-6,x+8,y],color)
				plate(Rect2(x-5,y,10,6),INK,color,2)
			"foe":
				poly([x-8,y-5,x,y-1,x+8,y-5,x+5,y+4,x,y+7,x-5,y+4],color)
				dot(x,y+2,2,INK)
			"goal":poly([x-6,y,x,y-7,x+6,y,x,y+7],color)
		if mark[3]>1:
			draw_string_outline(face,Vector2(x+6,y-2),str(mark[3]),HORIZONTAL_ALIGNMENT_LEFT,-1,12,3,Color(INK))
			title(x+6,y-2,str(mark[3]),12,WHITE)
