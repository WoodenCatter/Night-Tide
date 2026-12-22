extends "res://demo/item_art.gd"

# Pause with the field HUD. Receipts from shops start when the shop closes.
var game
var pending:=[]
var active:=[]
var age:=0.
const PAGE:=4
const LIFE:=3.35

func setup(g):
	game=g
	face=g.font
	mouse_filter=MOUSE_FILTER_IGNORE
	hide()

func gain(key:String,label:String,amount:=1):
	if amount<=0:return
	for row in pending:
		if row[0]==key:
			row[2]+=amount
			return
	pending.append([key,label,amount])

func clear():
	pending.clear()
	active.clear()
	age=0.
	hide()

func tick(dt:float):
	if active.is_empty():
		if pending.is_empty():return
		for i in mini(PAGE,pending.size()):active.append(pending.pop_front())
		age=0.
		show()
		game.tone(705.,.07)
	age+=dt
	if age>=LIFE:
		active.clear()
		hide()
		return
	size=game.belt.size
	modulate.a=smoothstep(0.,.17,age)*(1.-smoothstep(LIFE-.48,LIFE,age))
	queue_redraw()

func _draw():
	var top:=276. if game.school.landed_timer>0. else 103.
	for i in active.size():
		var row:Array=active[i]
		var u:=smoothstep(i*.055,i*.055+.19,age)
		var x:=roundf(size.x-312.+(1.-u)*37.)
		var y:=top+51*i
		plate(Rect2(x,y,282,46),"0b253ae9","87cfc734")
		rect(x,y,3,46,MINT)
		icon(row[0],Vector2(x+32,y+23),.59)
		title(x+59,y+29,row[1],17,WHITE,152)
		title(x+207,y+29,"× %d"%row[2],17,MINT,58,HORIZONTAL_ALIGNMENT_RIGHT)
