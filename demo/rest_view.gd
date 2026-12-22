extends "res://demo/item_art.gd"

# Camera dips into a brief illustrated time lapse. Resolve the clock once
# behind the opaque frame, then return to the exact original viewpoint.
var game
var start:float
var finish:float
var elapsed:=0.
var length:=0.
var initial:Transform3D
var first:=false
var reason:=""
var sky:=GradientTexture2D.new()
var settled:=false

func setup(g):
	game=g
	face=g.font
	mouse_filter=MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sky.gradient=Gradient.new()
	sky.gradient.offsets=PackedFloat32Array([0.,.58,.94,1.])
	sky.gradient.colors=PackedColorArray([Color("08162f"),Color("214663"),Color("ce7d75"),Color("efae74")])
	sky.fill_to=Vector2.DOWN
	hide()

func begin(until:float,wake_reason:String):
	start=game.s.clock
	first=game.day()==1
	length=4.65 if first else 2.55
	finish=until
	reason=wake_reason
	initial=game.eyes.transform
	game.school.pole.hide()
	game.hands.hide()
	game.body.velocity=Vector3.ZERO
	settled=false
	elapsed=0.
	show()
	animate(0.)

func animate(dt:float):
	var prior:=elapsed
	elapsed=minf(length,elapsed+dt)
	var closed:float=smoothstep(0.,.68,elapsed)*(1.-smoothstep(length-.78,length,elapsed))
	modulate.a=smoothstep(.12,.66,elapsed)*(1.-smoothstep(length-.68,length-.05,elapsed))
	game.eyes.transform=initial*Transform3D(Basis(Vector3.FORWARD,.125*closed)*Basis(Vector3.RIGHT,-.095*closed),Vector3.ZERO)
	game.eyes.position.y-=.33*closed
	if first:
		for k in [1.07,1.39,2.1]:
			if prior<k and elapsed>=k:game.tone(69,.21)
	if not settled and elapsed>=length-.81:
		settled=true
		game.life.wake_up()
	if elapsed>=length:
		hide()
		game.eyes.transform=initial
		game.school.pole.visible=game.school.show_rod
		game.hands.show()
		game.life.scene_mode=false
		game.save_game()
	queue_redraw()

func arc_position(t:float)->Vector2:
	# 06:00 sunrise, noon at the highest point. Repeat with the moon
	# from 18:00 to 06:00, using absolute game minutes across midnight.
	var phase:=fposmod(t-360.,720.)/720.
	if at_horizon(t):phase=1.
	return Vector2(.08+.84*phase,.64-.49*sin(phase*PI))

func at_horizon(t:float)->bool:
	return t==finish and finish>start and is_zero_approx(fposmod(t-360.,720.))

func _draw():
	var u:=smoothstep(.45,length-.95,elapsed)
	var t:=lerpf(start,finish,u)
	var mid:=size*.5
	var horizon:=size.y*.64
	var minute:=fposmod(t,1440.)
	var day:=minute>=360. and minute<1080.
	if at_horizon(t):day=not day
	var light:=smoothstep(315.,423.,minute)*(1.-smoothstep(1017.,1125.,minute))
	var twilight:=1.-smoothstep(0.,117.,minf(absf(minute-1080.),absf(minute-360.)))
	sky.gradient.colors=PackedColorArray([Color("08162f").lerp(Color("256caa"),light),Color("214663").lerp(Color("76b8cb"),light),Color("285479").lerp(Color("b8e6e5"),light).lerp(Color("df8769"),twilight),Color("43688e").lerp(Color("fceac1"),light).lerp(Color("f9b16a"),twilight)])
	draw_texture_rect(sky,Rect2(0,0,size.x,horizon),false)
	for i in 87:
		var p:=Vector2(fposmod(i*117.7-u*113.,size.x),fposmod(i*i*32.12,horizon*.83))
		draw_circle(p,1.1+sin(i*4.+elapsed)*.7,Color(1.,1.,1.,(1.-light)*.77))
	var orb:=arc_position(t)*size
	dot(orb.x,orb.y,51,"fff1de18")
	dot(orb.x,orb.y,42,"ffe49a" if day else "d0e5ff")
	if not day:
		for mark in [Vector2(14,-14),Vector2(-15,9),Vector2(12,20)]:
			dot(orb.x+mark.x,orb.y+mark.y,7.,"abc4e4")
	arc(orb.x,orb.y,61,0.,TAU,"fff3d343",1.4)
	for j in 3:
		var points:=PackedVector2Array([Vector2(0,size.y)])
		for x in range(0,int(size.x)+10,9):
			var wave:=sin(x*.014+elapsed+j*2.1)*5.+sin(x*.037+elapsed*1.8)*2.
			points.append(Vector2(x,horizon+j*25.+wave))
		points.append(size)
		draw_colored_polygon(points,Color(["336776","16445b","081c30"][j]))
	for i in 9:
		var x:=orb.x+24.*sin(i+elapsed*2.)
		var w:=(10.-i)*5.
		rect(x-w,horizon+11+i*5,w*2,2,"ffdeb490" if day else "b7e8ffac")
	title(0,mid.y-95,"DAY  %02d"%[floori(t/1440.)+1],18,"123854" if light>.6 else MINT,size.x,HORIZONTAL_ALIGNMENT_CENTER)
	draw_string_outline(face,Vector2(0,mid.y-32),game.format_time(t),HORIZONTAL_ALIGNMENT_CENTER,size.x,52,5,Color("132c42a8"))
	title(0,mid.y-34,game.format_time(t),52,WHITE,size.x,HORIZONTAL_ALIGNMENT_CENTER)
	title(0,size.y*.758,game.format_time(start)+"     →     "+game.format_time(finish),17,MINT,size.x,HORIZONTAL_ALIGNMENT_CENTER)
	var line:=reason if u>.92 else "休息中"
	if first and elapsed>.96 and elapsed<3.32:line="……笃，笃。墙外有什么东西在刮擦。"
	title(0,size.y*.813,line,21,WHITE,size.x,HORIZONTAL_ALIGNMENT_CENTER)
	if not first:title(0,size.y*.9,"空格    跳过",14,"accacc",size.x,HORIZONTAL_ALIGNMENT_CENTER)
