extends Control
const Tackle=preload("res://demo/tackle.gd")
const Laser=preload("res://demo/laser_tuning.gd")
# Shared 64-unit illustrations for the field HUD, cargo grid and catalogue.
const INK="102b3c"
const DEEP="0b2232"
const WHITE="fff4dc"
const MINT="68e3ca"
const GOLD="ffc269"
const TIDE="328ba1"
const BLUE="294e62"
const RED="ff7969"
var face:Font
var symbol:=""

func _draw():
	if symbol!="":icon(symbol,size*.5,minf(size.x,size.y)/64.)

func plate(r:Rect2,tint:String,edge:="",width:=1):
	draw_rect(r,Color(tint))
	if edge!="":
		var half:=float(width)*.5
		draw_rect(r.grow(-half),Color(edge),false,float(width))

# The illustrated objects can have curved forms. Interface panels always use plate().
func rect(x:float,y:float,w:float,h:float,c:String,r:=0):
	var area:=Rect2(x,y,w,h)
	if r==0:
		plate(area,c)
		return
	var style:=StyleBoxFlat.new()
	style.bg_color=Color(c)
	style.set_corner_radius_all(r)
	draw_style_box(style,area)

func dot(x:float,y:float,r:float,c:String):
	draw_circle(Vector2(x,y),r,Color(c),true,-1,true)

func stroke(x:float,y:float,a:float,b:float,c:String,w:=2.):
	draw_line(Vector2(x,y),Vector2(a,b),Color(c),w,true)

func arc(x:float,y:float,r:float,start:float,end:float,c:String,w:=2.):
	draw_arc(Vector2(x,y),r,start,end,48,Color(c),w,true)

func poly(points:Array,color:String):
	var a:=PackedVector2Array()
	for j in range(0,points.size(),2):a.append(Vector2(points[j],points[j+1]))
	draw_colored_polygon(a,Color(color))

func title(x:float,y:float,value:String,pt:=16,c:=WHITE,w:=-1.,align:=HORIZONTAL_ALIGNMENT_LEFT):
	draw_string(face,Vector2(x,y),value,align,w,pt,Color(c))

static func catch_icon(f)->String:
	return ("goldfish" if f.get("gold",false) else "fish")+str(f.kind)

func fish(i:int,gold:=false):
	if i in [8,9]:
		var rim:="fff6a6" if gold else "93fff2"
		var tint:="ffbd36" if gold else ("ff9362" if i==8 else "a17be2")
		var shade:="cf681a" if gold else ("e55674" if i==8 else "54369a")
		if i==8:
			for j in 5:
				var x:float=(j-2)*8
				var y:float=22.+5.*cos(j*2.)
				stroke(x,-5,x+3,9,shade,4)
				stroke(x+3,9,x-2,y,rim,2.6)
				dot(x-2,y,2.2,rim)
			poly([-23,0,-20,-12,-11,-21,0,-24,11,-21,20,-12,23,0],shade)
			poly([-21,-6,-16,-15,-9,-21,0,-24,10,-21,16,-13,15,-7,4,-4],tint)
			arc(0,-4,16,3.69,4.88,"fff7bb",3.4)
			for j in 5:arc(-18+9*j,-2,4.5,0,PI,rim,3.4)
		else:
			dot(5,-3,21,shade)
			dot(6,-6,18,tint)
			arc(6,-5,14,2.96,TAU+2.1,rim,3.4)
			arc(5,-5,8,2.09,TAU+.77,rim,2.8)
			dot(7,-4,3,rim)
			poly([-18,10,-6,7,28,-12,26,-8,-5,11,-19,13],GOLD)
			for j in 3:stroke(-11,9,-27+j*7,13+j*6,rim,3.3)
			dot(-14,6,8,shade)
			dot(-16,5,5,WHITE)
			dot(-18,5,3,INK)
		if gold:star(19,-20,6,rim)
		return
	if i in [14,15]:
		var shell:="ffcc55" if gold else "ff8e63"
		var shade:="d66c18" if gold else "b74d5c"
		var pearl:="fff7cc" if gold else "85ffea"
		if i==14:
			poly([-7,20,-22,23,-15,10,14,10,22,23,7,20],shade)
			for j in 9:
				var a:float=-1.04+j*.26
				var b:=a+.26
				var u:=Vector2(0,18)+Vector2(sin(a),-cos(a))*(42.-9.*a*a)
				var v:=Vector2(0,18)+Vector2(sin(b),-cos(b))*(42.-9.*b*b)
				poly([0,20,u.x,u.y,v.x,v.y],shell if j%2 else shade)
				stroke(u.x,u.y,v.x,v.y,pearl,3.1)
				stroke(0.,17.,v.x*.84,18.+(v.y-18.)*.84,"ffddac",1.9)
			dot(0,14,6,pearl)
			dot(-1,12,3,WHITE)
		else:
			for j in 3:stroke(-6+j*6,1,-12+j*6,11,pearl,2.)
			poly([17,6,29,12,21,19,11,19,15,9],pearl)
			for j in 6:
				var a:=j*.31
				dot(-6.+24.*sin(a),8.-18.*cos(a),8.-.52*j,shell if j%2 else shade)
				stroke(-8.+23.*sin(a),5.-18.*cos(a),-3.+23.*sin(a),3.-18.*cos(a),"ffdfad",2.)
			poly([-30,0,-18,-13,-7,-14,-4,-3,-16,6],shell)
			arc(-19,5,8,.12,3.4,shade,4.)
			arc(-21,-12,9,PI*1.12,PI*1.92,pearl,2.)
			dot(-19,-6,4.3,INK)
			dot(-20,-7,1.7,WHITE)
		if gold:star(20,-19,6,pearl)
		return
	var extra:=i>=10 and i<=13
	var model_id:=i
	if extra:i=[0,4,0,1][i-10]
	if i in [16,17,18,19]:i=[0,1,1,1][i-16]
	var freckles:=i==7
	if freckles:i=1
	var base:String=["ffac48","67d9e4","94cd65","87aaff","ff8b9c","ff7858","53e4d7"][i]
	var fin:String=["ec653d","218caa","3b9677","676ac8","c83a69","bc3154","394aae"][i]
	var light:String=["ffe485","c1ffed","d9ef87","ffc2e4","ffe4ac","ffce55","a4fffe"][i]
	if extra:
		base=["69f0c5","adcaff","ad704a","4fb4da"][model_id-10]
		fin=["207d80","6152c8","493d48","153f65"][model_id-10]
		light=["e4fff9","ffc0f6","ffd16e","eaffeb"][model_id-10]
	if model_id in [16,17,18,19]:
		base=["e5ba84","397abf","c3e9ef","286878"][model_id-16]
		fin=["845747","ff9c36","20354c","093148"][model_id-16]
		light=["fff6c8","ffd771","8affeb","59d7ba"][model_id-16]
	if freckles:
		base="cfddff"
		fin="684caa"
		light="ffddac"
	if gold:
		base="ffbd36"
		fin="cf681a"
		light="fff6a6"
	if i==0:
		dot(18,0,11,fin)
		dot(22,0,7,base)
	else:
		poly([10,0,29,-14,25,0,30,15],fin)
		poly([18,0,29,-14,25,0,30,15],base)
	if i==4:
		poly([-15,-6,9,-26,17,-26,8,-4],light)
		poly([-13,-7,13,-24,4,-6],fin)
	else:poly([-13,-9,-4,-22,10,-18,3,-7],fin)
	poly([-12,9,4,19,6,9],fin)
	if i==5:
		for x in [-18,-12,-6,0,6]:poly([x,-8,x+3,-27+(x+18)*.4,x+7,-6],light)
	if i==6:
		for side in [-1,1]:poly([12,0,28,15*side,34,10*side],light)
	if i==2:
		for x in [-12,-4,4]:poly([x,-10,x+9,-23,x+6,-7],light)
	if i==3:
		arc(-14,-12,11,PI,TAU,light,1.7)
		dot(-25,-12,4,GOLD)
		poly([-10,6,12,23,2,6,23,18,12,0],light)
	poly([-29,0,-25,-7,-15,-13,-4,-14,6,-10,17,0,6,10,-6,14,-19,11,-26,6],base)
	poly([-29,0,-18,6,-4,7,12,3,6,10,-6,14,-19,11,-26,6],light)
	if model_id==10:
		dot(-5,-2,14,base)
		arc(-3,0,10,PI*.59,PI*1.45,fin,3.)
		arc(-25,-1,5,1.31,4.9,light,4.4)
	elif model_id==11:
		poly([-10,1,11,-25,28,-21,8,3],light)
		poly([-9,1,12,-22,24,-20,8,1],fin)
		stroke(-5,-1,19,-20,"79fff6",2.)
	elif model_id==12:
		for j in 4:
			var x:float=-11.+6.7*j
			dot(x,-3,3.,fin)
			dot(x,-3,1.91,light)
		for j in 3:poly([-13+6*j,-11,-8+6*j,-19,-6+6*j,-10],light)
	elif model_id==13:
		poly([-32,0,-23,-3,-23,2],light)
		stroke(-11,-3,16,0,fin,3.)
		stroke(12,-4,12,4,light,3.)
	elif model_id==16:
		poly([-30,0,-17,3,-7,12,-21,11,-31,6],light)
		poly([-14,2,0,6,3,16,-7,17],fin)
		for j in 5:dot(-11+5*j,-5+4*sin(j*2.),2.4,fin)
	elif model_id==17:
		poly([-21,1,0,-10,14,-2,1,5],light if gold else "94fff6")
		for d in [-1,1]:poly([12,0,31,21*d,22,1*d,24,8*d],fin)
	elif model_id==18:
		for x in [-4,3,10]:
			arc(x,-1,8,2.11,4.32,fin,3.4)
			dot(x-6,-4,1.2,light)
	elif model_id==19:
		poly([-31,0,-16,3,-14,9,-27,8,-32,5],light)
		for d in [-1,1]:poly([12,0,31,d*16,22,d*20,21,d*14,26,d*15],light)
		for x in [-9,-3,3]:poly([x,-10,x+5,-20,x+8,-10],fin)
	elif freckles:
		for j in 5:
			var p:=Vector2(-12.+5.6*j,-4.+3.*sin(j*1.9))
			dot(p.x,p.y,2.7,fin)
			dot(p.x,p.y,1.32,WHITE)
	elif i==1:
		arc(-3,-2,7,0,TAU* .87,fin,2.5)
		arc(-3,-2,3.5,PI,TAU+1.,WHITE,2.)
	elif i==0:
		for x in [-11,0]:poly([x,-12,x+5,-12,x+8,0,x+4,8,x,6,x+3,0],WHITE)
	elif i==2:
		for x in [-12,-4,4]:poly([x,-11,x+4,-10,x+2,1,x-1,-2],fin)
	else:
		for x in [-10,-4,2,8]:dot(x,-3,1.6,WHITE)
	if i==4:
		poly([-15,0,17,16,11,25,-8,11],fin)
		poly([-13,1,15,17,11,22,-6,10],light)
		stroke(-7,7,11,19,base,1.6)
	else:poly([-11,1,2,4,-5,10],fin)
	if gold:star(19,-20,6,"fff6a6")
	dot(-19,-2,4,WHITE)
	dot(-20,-2,2.5,DEEP)
	dot(-20.7,-3,.8,WHITE)

func icon(key:String,p:Vector2,factor:=1.):
	draw_set_transform(p,0,Vector2.ONE*factor)
	if key.begins_with("fish") or key.begins_with("goldfish"):fish(int(key.get_slice("fish",1)),key.begins_with("gold"))
	match key:
		"scale0":
			poly([-23,-10,-3,-23,21,-12,18,9,2,25,-18,13],TIDE)
			poly([-23,-10,-3,-23,21,-12,7,7,-12,11],MINT)
			arc(-1,-2,14,-2.8,2.4,INK,3)
			arc(-1,-2,8,.8,PI*2.,BLUE,3)
			dot(1,-3,3,WHITE)
			stroke(-15,-12,-4,-18,WHITE,2)
		"scale1":
			poly([-24,12,-15,-11,-5,-4,8,-25,18,-9,13,4,23,3,10,19,-6,23],GOLD)
			poly([-6,23,8,-25,18,-9,9,10],"db8548")
			poly([-6,23,-5,-4,8,-25],WHITE)
			poly([-24,12,-15,-11,-13,7],"ffecb6")
			star(17,4,8,WHITE)
			star(-20,-17,5,GOLD)
		"scale2":
			for p2 in [Vector2(-10,8),Vector2(10,9),Vector2(0,-9)]:
				dot(p2.x,p2.y,14,"8059ba")
				dot(p2.x-2,p2.y-2,11,"c7a2ff")
				arc(p2.x-2,p2.y-1,8,3.45,4.95,WHITE,3)
			dot(16,-16,3,"e1ccff")
			dot(-19,-9,2,WHITE)
		"rod","rodplus","rod1","rod2","rod3","rod4":
			var tier:int=0 if key in ["rod","rodplus"] else int(key.right(1))
			var trim:String=Tackle.TINT[tier] if tier else WHITE
			stroke(-23,25,12,-24,trim,3)
			stroke(-23,25,-11,8,GOLD,7)
			stroke(12,-24,24,10,MINT,1.8)
			arc(18,10,6,0,PI,WHITE,2.)
			dot(-5,14,8,BLUE)
			dot(-5,14,6,MINT)
			dot(-5,14,3,TIDE)
			if key=="rodplus":star(-15,-15,8,GOLD)
			if tier:
				arc(-5,14,8,0.,TAU,trim,2.)
				for i in tier:stroke(-26+6*i,-16,-23+6*i,-22,trim,3.)
		"focus":
			dot(4,-4,21,BLUE)
			dot(-2,1,20,WHITE)
			dot(-2,1,16,TIDE)
			dot(-2,1,13,INK)
			dot(-2,1,10,MINT)
			dot(-5,-3,4,WHITE)
			star(15,-16,7,GOLD)
		"cooling":
			rect(-24,6,48,10,TIDE)
			for i in 5:
				var x:float=-22+i*9
				poly([x,6,x+5,-15,x+11,-15,x+6,6],GOLD)
				rect(x+5,-15,6,4,WHITE)
			rect(-19,10,38,3,MINT)
		"capacitor":
			for x in [-11,10]:
				rect(x-9,-17,18,37,WHITE,4)
				rect(x-5,-22,10,5,GOLD)
				rect(x-7,-12,14,25,TIDE)
				rect(x-4,-9,8,19,MINT)
				rect(x-7,15,14,3,BLUE)
		"laser","laser1","laser2","laser3","laser4":
			var level:int=0 if key=="laser" else int(key.right(1))
			var shade_color:String=Laser.TINT[level] if level else MINT
			poly([-25,23,-19,0,-4,0,-11,23],TIDE)
			rect(-27,-12,50,19,WHITE,5)
			rect(15,-10,14,15,shade_color)
			rect(-21,-16,26,5,GOLD)
			rect(-22,-7,21,8,BLUE)
			rect(-19,-5,12,3,shade_color)
			for j in level:stroke(-4+j*7,18,-1+j*7,11,shade_color,3.)
		"print":
			rect(-18,10,36,17,GOLD,5)
			rect(-23,-23,46,40,"ed8844",7)
			rect(-23,-25,46,38,GOLD,7)
			rect(-19,-21,38,30,INK,5)
			poly([0,-18,13,-12,0,-6,-13,-12],MINT)
			poly([-13,-10,-1,-4,-1,6,-13,0],TIDE)
			poly([13,-10,1,-4,1,6,13,0],WHITE)
			rect(-6,18,12,4,INK)
		"med","meal":
			if key=="med":
				rect(-11,-23,22,14,WHITE)
				rect(-7,-19,14,9,BLUE)
				rect(-26,-15,52,38,"c34849",7)
				rect(-26,-17,52,34,RED,7)
				rect(-4,-11,8,22,WHITE,1)
				rect(-11,-4,22,8,WHITE,1)
			else:
				rect(-19,-26,38,52,"f28945",4)
				rect(-19,-15,38,32,WHITE)
				rect(-16,-22,32,3,GOLD)
				dot(0,0,13,GOLD)
				stroke(-3,-7,-3,8,INK,3)
				stroke(4,-6,4,8,INK,3)
				dot(4,-4,3.5,INK)
				stroke(-6,-7,-6,0,INK,1.6)
				stroke(-6,0,-3,0,INK)
		"bait0":
			stroke(11,-16,-15,15,WHITE,3)
			arc(-16,16,7,0,PI+1,WHITE,2.5)
			poly([-12,8,-7,-10,12,-23,21,-18,16,-1,-3,13],RED)
			poly([-9,11,-3,-2,17,-15,16,-1,-3,13],GOLD)
			dot(12,-13,4,WHITE)
			dot(12,-13,2,INK)
		"bait1":
			for p2 in [Vector2(0,-9),Vector2(-12,9),Vector2(12,9)]:
				dot(p2.x,p2.y,12,"c56842")
				dot(p2.x,p2.y-3,10,GOLD)
				dot(p2.x-3,p2.y-6,3,WHITE)
				dot(p2.x+4,p2.y,2,"e99141")
		"litter":
			for j in 3:
				var x:=j*14-17
				poly([x,16,x-8,-8,x+4,-19+j*4,x+6,6],["c47b43","e5b861","a3b563"][j])
				stroke(x,16,x,-6,INK,1.6)
			for j in 7:dot(-22+j*7,18+4*sin(j),2.7,GOLD)
		"worm":
			for j in 19:
				dot(-23+j*2.5,10*sin(j*.43),5,"c15948")
				dot(-23+j*2.5,10*sin(j*.43)-2,3.8,"ffb476" if j%2 else "ff905b")
			dot(-23,-2,1.7,INK)
		"sun":
			dot(0,0,15,GOLD)
			for j in 10:
				var d:=Vector2.from_angle(j*TAU/10.)
				stroke(20*d.x,20*d.y,26*d.x,26*d.y,GOLD,3.)
		"dust":
			for j in 13:
				var d:=Vector2.from_angle(2.4*j)*sqrt(float(j))*6.7
				dot(d.x,d.y,5,"e4b94b")
				dot(d.x-1,d.y-1,3.6,"fff4ac")
		"flea":
			for side in [-1,1]:
				poly([-7,0,-17,21*side,5,16*side,10,0],"7ddec7")
				stroke(-12,0,-25,15*side,WHITE,1.8)
				stroke(9,0,23,9*side,MINT,2)
			dot(5,0,10,"299997")
			dot(-7,0,12,"a8fbe4")
			dot(-11,-2,6,INK)
			dot(-12,-3,2,WHITE)
		"shelljaw":
			poly([-28,1,-16,-14,3,-15,17,-5,27,-13,26,15,12,6,2,15,-15,12],"af6961")
			poly([-26,1,-10,-4,18,1,10,9,-13,14],"ffd185")
			dot(-14,-6,4,WHITE)
			dot(-15,-6,2.5,INK)
		"sail":
			poly([-21,-3,-4,-24,5,-19,13,-2],"4b82ce")
			for j in 4:stroke(-16+j*7,-5,-5+j*4,-21+j*3,"8ed6f9",1.5)
			poly([11,0,28,-17,24,0,28,16],"6485dd")
			poly([-30,0,-12,-10,4,-7,21,0,1,9,-16,7],"83c2f3")
			poly([-26,2,20,0,1,9,-16,7],WHITE)
			dot(-14,-2,3,INK)
		"rotifer":
			poly([-12,-11,7,-9,16,2,16,16,25,22,13,20,3,10,-10,8],"6bdcd1")
			for x in [-10,6]:
				dot(x,-9,10,"467caa")
				arc(x,-9,8,0,TAU,"bffff4",2.)
				dot(x,-10,4,GOLD)
			stroke(0,3,9,13,WHITE,2)
		"bait5":
			for j in 2:
				var dx:=j*10
				var dy:=j*14-6
				poly([-26+dx,dy+4,-13+dx,dy-9,15+dx,dy-12,11+dx,dy,-11+dx,dy+12],"f38376")
				poly([-26+dx,dy+4,-11+dx,dy+7,11+dx,dy,15+dx,dy+5,-12+dx,dy+14],"ffeac5")
				for k in 3:stroke(-14+dx+7*k,dy-5-k,-10+dx+7*k,dy+4-2*k,"fff0ca",1.8)
		"bait4":
			arc(0,0,23,0,TAU,"478b9b",2.)
			for bead in [Vector2(0,-11),Vector2(-12,5),Vector2(10,9)]:
				dot(bead.x,bead.y,9,"46b8b4")
				dot(bead.x,bead.y,6,"ffe28d")
				stroke(bead.x,bead.y-4,bead.x+8,bead.y-12,WHITE,2)
				dot(bead.x-2,bead.y-2,2,WHITE)
		"bait2":
			dot(0,3,21,"338d79")
			for j in 3:
				var x:=j*11-16
				poly([x,17,x-4,0,x+3,-11,x+1,-23,x+12,-12,x+6,4,x+9,17],["a1d766","5cbd64","c2e374"][j])
			rect(-18,3,37,5,GOLD)
		"bait3":
			arc(0,1,19,-PI*.9,PI*.44,"ff9cc6",11)
			for j in range(-4,3):
				stroke(12*cos(j*.55),1+12*sin(j*.55),25*cos(j*.55),1+25*sin(j*.55),WHITE,2)
			poly([8,15,0,28,-4,21,-14,21,-5,14],MINT)
			dot(-15,-7,9,"ffb1bd")
			dot(-17,-9,3,INK)
			arc(-17,7,11,-3.,-1.4,MINT)
		"carrier":
			for side in [-1,1]:
				rect(side*19-7,-8,14,17,WHITE,2)
				rect(side*19-5,8,10,3,MINT)
				rect(side*19-11,-13,22,4,GOLD,1)
				rect(side*19-2,-16,4,3,WHITE)
				stroke(9*side,5,14*side,18,"84b3bb",2)
				rect(14*side-5,17,10,3,WHITE)
			rect(-20,-4,40,7,"72a8b3")
			poly([-13,-5,-8,-14,8,-14,13,-5,11,12,-11,12],WHITE)
			poly([-11,-5,-7,-11,7,-11,11,-5],BLUE)
			rect(-12,0,24,4,GOLD)
			rect(-5,6,10,3,TIDE)
		"boat":
			poly([-28,0,29,0,16,16,-18,16],GOLD)
			poly([-18,-3,-12,-17,5,-17,16,-3],WHITE)
			rect(-9,-14,13,9,BLUE)
			rect(-25,18,46,3,MINT)
			rect(-7,24,32,2,TIDE)
			rect(-23,-11,5,10,INK)
		"wall","window","door":
			rect(-25,-23,50,46,BLUE)
			rect(-22,-20,44,40,WHITE)
			rect(-22,9,44,4,GOLD)
			for x in [-21,18]:rect(x,-20,3,40,INK)
			if key=="window":
				rect(-18,-14,36,29,INK)
				rect(-15,-11,30,23,TIDE)
				stroke(-10,6,0,-6,MINT,3)
				stroke(-1,7,9,-5,WHITE,2)
			if key=="door":
				rect(-13,-16,26,38,INK)
				for x in [-10,1]:
					rect(x,-13,9,33,BLUE)
					rect(x,-10,9,8,TIDE)
					rect(x+3,1,3,9,MINT)
		"link":
			for x in [-26,13]:
				rect(x,-21,13,42,WHITE)
				rect(x,-12,13,24,INK)
			stroke(-19,0,19,0,MINT,4)
			for k in [-1,1]:poly([20*k,0,9*k,-9,9*k,9],MINT)
			rect(-2,-20,4,9,GOLD)
			rect(-2,11,4,9,GOLD)
		"patch":
			rect(-12,-21,24,9,GOLD)
			rect(-8,-17,16,6,INK)
			rect(-25,-13,50,34,WHITE)
			rect(-25,-2,50,10,BLUE)
			for x in [-21,16]:rect(x,-13,5,34,GOLD)
			dot(0,3,13,INK)
			stroke(-6,10,5,-2,MINT,5)
			dot(5,-2,6,MINT)
			dot(8,-5,4,INK)
		"kit0":
			poly([-26,-15,12,-15,26,-24,-13,-24],"fff6da")
			poly([12,-15,26,-24,26,12,12,22],"9dc1c5")
			rect(-26,-15,39,37,"ecd7ae")
			rect(-22,-9,16,31,BLUE)
			rect(-19,-6,10,9,MINT)
			rect(-3,-9,13,14,TIDE)
			rect(-26,14,39,4,GOLD)
			stroke(20,-14,20,13,TIDE,4)
		"kit1":
			for j in [-22,19]:rect(j,6,5,14,BLUE)
			rect(-27,-20,7,31,"b56640")
			rect(-23,-13,16,11,WHITE)
			rect(-22,-6,49,15,WHITE)
			rect(-7,-8,34,18,TIDE)
			rect(-3,-8,5,18,MINT)
			rect(-27,9,54,6,GOLD)
		"kit2":
			rect(-25,-15,50,36,TIDE,6)
			rect(-25,6,50,11,BLUE)
			rect(-27,-19,54,15,WHITE,5)
			for j in [-19,13]:rect(j,-19,6,40,"83b2bd")
			rect(-7,-8,14,12,GOLD)
			rect(-4,-4,8,3,INK)
		"kit3":
			rect(-3,-9,6,32,WHITE)
			rect(-15,20,30,6,TIDE)
			dot(0,-10,17,"ffde7e44")
			dot(0,-5,9,GOLD)
			poly([-17,-4,-11,-24,11,-24,17,-4],"ffe099")
			rect(-16,-8,32,4,WHITE)
		"kit4":
			for j in [-17,12]:rect(j,4,6,19,WHITE)
			poly([-24,-6,24,-6,21,10,15,15,-15,15,-21,10],RED)
			rect(-25,-11,50,11,BLUE)
			for j in 6:stroke(-22+j*8,-1,-18+j*8,-11,GOLD,3)
			for j in [-9,4]:
				arc(j,-21,4,-1.4,1.4,WHITE,1.6)
				arc(j+1.25,-14,3,PI,PI+1.7,WHITE,1.6)
			rect(-6,6,12,3,"9d4d40")
			dot(-15,6,1.6,WHITE)
			dot(15,6,1.6,WHITE)
		"kit5":
			rect(-27,-22,54,44,WHITE,5)
			rect(-24,-18,48,31,TIDE)
			rect(-23,-13,46,24,"56c9cb")
			poly([6,0,17,-8,17,7],RED)
			dot(-3,-1,9,GOLD)
			dot(-6,-3,2,INK)
			dot(-15,-10,2,WHITE)
			rect(-19,16,38,3,BLUE)
		"kit6":
			rect(-15,-23,30,17,GOLD)
			rect(-20,-24,40,6,WHITE)
			rect(-22,-9,44,33,TIDE,6)
			rect(-19,-5,38,20,BLUE)
			for j in [-10,0,10]:dot(j,5,4,"b1df76")
		"kit7","kit8":
			for j in [-16,11]:rect(j,4,5,20,WHITE)
			if key=="kit7":
				rect(-19,-23,38,22,"bf6945")
				rect(-16,-20,32,12,GOLD)
				rect(-21,-2,42,10,GOLD)
			else:
				rect(-27,-13,54,19,"ae6042",9)
				rect(-27,-17,54,16,GOLD,8)
				stroke(-16,-12,16,-12,WHITE,2)
		"kit9":
			for i in 5:
				var x:float=(i-2)*10.
				var y:float=-29+absf(x)*.7
				poly([-4,11,x-6,y+8,x,y,x+6,y+9,4,11],["38a282","b6d970","64d598"][i%3])
			for x in [-8,9]:dot(x,-21,4,GOLD)
			poly([-16,7,16,7,12,26,-12,26],TIDE)
			rect(-18,5,36,7,WHITE)
		"kit11":
			rect(-9,0,18,18,TIDE)
			poly([-24,22,-16,12,16,12,24,22],WHITE)
			rect(-21,-17,30,22,GOLD,4)
			rect(6,-12,21,10,BLUE)
			rect(23,-14,6,14,MINT)
			dot(-9,-6,7,INK)
			dot(-9,-6,4,MINT)
		"kit10":
			rect(-25,-25,50,52,"98553d")
			for i in 4:
				var x:float=-11 if i%2==0 else 11
				var y:float=-13 if i<2 else 6
				rect(x-10,y-8,20,16,INK)
				poly([x-8,y,x-3,y-5,x+3,y-2,x+8,y-5,x+8,y+5,x+3,y+2,x-3,y+5],[GOLD,MINT,"add466","ada1ff"][i])
			rect(-21,17,42,7,TIDE)
			rect(-4,19,8,3,WHITE)
		"suit":
			poly([-25,-14,-10,-24,0,-17,10,-24,25,-14,22,5,14,4,16,22,-16,22,-14,4,-22,5],WHITE)
			rect(-11,-11,22,18,TIDE)
			rect(-15,10,30,6,GOLD)
		"bag":
			rect(-12,-26,24,10,GOLD)
			rect(-21,-21,42,45,TIDE,8)
			rect(-17,-3,34,23,GOLD)
			rect(-12,2,24,4,INK)
		"lock":
			arc(0,-5,13,PI,TAU,GOLD,6)
			rect(-20,-5,40,28,GOLD)
			dot(0,7,5,INK)
	draw_set_transform(Vector2.ZERO)

func star(x:float,y:float,r:float,c:String):
	poly([x,y-r,x+r*.28,y-r*.28,x+r,y,x+r*.28,y+r*.28,x,y+r,x-r*.28,y+r*.28,x-r,y,x-r*.28,y-r*.28],c)

func shortcut_keys(g)->Array:
	return [Tackle.icon(g.s),Laser.icon(g.s.laser_tier),"print","meal","med","bait"+str(g.s.bait)]

func shortcuts(g,x:float,y:float,hover:=-1):
	var keys:=shortcut_keys(g)
	for j in 6:
		var left:=x+j*76.
		var active:bool=g.hands.current==j+1
		var locked:bool=(j==1 and not g.has_laser()) or (j in [0,2,5] and not g.s.issued)
		var top:=y
		plate(Rect2(left,top,68,68),"245461" if active else "0b2334ee",GOLD if active or hover==j else "779da978",2 if active else 1)
		icon(keys[j],Vector2(left+35,top+34),.72)
		if locked:
			rect(left,top,68,68,"0b2232b9")
			icon("lock",Vector2(left+47,top+48),.38)
		title(left+7,top+17,str(j+1),13,GOLD if active else WHITE)
		if j>=3:
			var n:String=[str(g.s.meals),str(g.s.med),str(g.s.supply[g.s.bait]) if g.s.bait else "∞"][j-3]
			title(left,top+63,n,13,WHITE,61,HORIZONTAL_ALIGNMENT_RIGHT)
		if active:rect(left+2,top+63,64,3,GOLD)
