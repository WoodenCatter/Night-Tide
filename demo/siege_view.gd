extends RefCounted

# North-up local overlay for the optional F4 trial inspector.
const Intent=preload("res://demo/shore_intent.gd")
const SEARCH:="fff4dc"
const FAN:="f999ce"
const SCALE:=12.
const RADIUS:=132.
const DETOUR:="66ccff"
const QUEUE:="c0a4ff"

static func draw(ui,life):
	var g=life.g
	var mid:=Vector2(ui.size.x-191.,maxf(285.,ui.size.y*.49))
	var map:=Rect2(mid-Vector2.ONE*RADIUS,Vector2.ONE*RADIUS*2.)
	var player:Vector2=g.xy()
	var base:=mid-player*SCALE
	ui.plate(map.grow_individual(18,46,18,91),"071e30f5","467482")
	ui.title(map.position.x,map.position.y-18,"围攻路线",17,ui.MINT)
	ui.title(map.end.x-160,map.position.y-18,"北 ↑    每格 2 m",13,ui.WHITE,160,HORIZONTAL_ALIGNMENT_RIGHT)
	ui.plate(map,"102f42","356079")
	for i in range(-5,6):
		var shift:=i*2.*SCALE
		ui.draw_line(mid+Vector2(-RADIUS,shift),mid+Vector2(RADIUS,shift),Color("22495b"))
		ui.draw_line(mid+Vector2(shift,-RADIUS),mid+Vector2(shift,RADIUS),Color("22495b"))
	for it in g.s.homes:
		var p:Vector2=base+it.p*SCALE
		if it.k==0:
			var box:=Rect2(p-Vector2.ONE*24.,Vector2.ONE*48.).intersection(map)
			if box.has_area():ui.plate(box,"284c60")
	for obstacle in life.routes.barriers:
		var bounds:=Rect2(base+obstacle.position*SCALE,obstacle.size*SCALE).intersection(map)
		if bounds.has_area():ui.plate(bounds,"658697")
	for shape in life.routes.oblique:
		var points:PackedVector2Array=shape.corners()
		for i in points.size():points[i]=(points[i]*SCALE+base).clamp(map.position,map.end)
		ui.draw_polyline(points,Color("658697"),2.)
	for it in g.s.homes:
		var p:Vector2=base+it.p*SCALE
		if it.k==g.home.TURRET and map.grow(-9.).has_point(p):
			if it.get("dents",0)>=life.Sentry.LIMIT:
				ui.stroke(p.x-5,p.y-5,p.x+5,p.y+5,ui.INK)
				ui.stroke(p.x+5,p.y-5,p.x-5,p.y+5,ui.INK)
			else:ui.dot(p.x,p.y,5.,ui.MINT)
		if it.k!=0:continue
		for side in it.get("wear",{}):
			var n:Vector2=g.home.side(it,side)
			var center:=p+n*24.
			var half:=n.orthogonal()*20.
			if not map.grow(-1.).has_point(center):continue
			if g.home.broken(it,side):continue
			var remaining:float=1.-it.wear[side]/float(g.home.Rules.WALL_HP)
			ui.draw_line((center-half).clamp(map.position,map.end),(center+half).clamp(map.position,map.end),Color(ui.RED).lerp(Color(ui.GOLD),remaining),4.)
	for door in life.sense.calls:
		var call=life.sense.calls[door]
		var t:float=(life.sense.now+life.sense.DURATION-call.until)/life.sense.DURATION
		var origin:Vector2=base+call.at*SCALE
		var end:Vector2=base+door*SCALE
		if map.has_point(origin):
			ui.arc(origin.x,origin.y,5.+10.*fposmod(t*3.,1.),0.,TAU,ui.GOLD,1.6)
			ui.draw_dashed_line(origin,end.clamp(map.position,map.end),Color(ui.GOLD),1.2,4.)
		if call.answered:
			var reply:Vector2=base+call.reply*SCALE
			if map.has_point(reply):
				ui.arc(reply.x,reply.y,7.,0.,TAU,ui.MINT,1.4)
				ui.draw_dashed_line(reply,origin.clamp(map.position,map.end),Color(ui.MINT),1.,4.)
	var seeking:=0
	var spreading:=0
	for f in life.foes:
		var p:Vector2=base+f.p*SCALE
		var kind:String=f.target.get("kind","")
		if kind in ["investigate","scan"]:seeking+=1
		if kind=="spread":spreading+=1
		if not map.grow(-5.).has_point(p):continue
		var c:String=ui.RED
		if f.leaving:c=ui.SOFT_BLUE
		elif kind in ["investigate","scan"]:
			c=SEARCH
			var clue:Vector2=base+f.last_seen*SCALE
			if map.grow(-4.).has_point(clue):
				ui.draw_dashed_line(p,clue,Color(c,.64),1.3,4.)
				ui.arc(clue.x,clue.y,4.,0.,TAU,c,1.)
			if kind=="scan":
				var arc:float=PI*.5-f.yaw
				ui.arc(p.x,p.y,14.,arc-.55,arc+.55,c,1.6)
		elif kind=="spread":
			c=FAN
			var tip:Vector2=(base+f.target.p*SCALE).clamp(map.position,map.end)
			ui.draw_line(p,tip,Color(c),1.7,true)
			var axis:=p.direction_to(tip)
			for side in [-1.,1.]:ui.draw_line(tip,tip-axis.rotated(.62*side)*5.,Color(c),1.5,true)
		elif kind=="queue":c=QUEUE
		elif f.target.get("siege",false):c=ui.GOLD
		elif kind=="detour":c=DETOUR
		elif kind=="wall":c=ui.GOLD
		if kind=="detour" and f.get("route",{}):
			var path:PackedVector2Array=f.route.points
			var prev:=p
			for j in range(f.route.cursor,path.size(),3):
				var tip:Vector2=base+path[j]*SCALE
				if not map.has_point(tip):break
				ui.draw_line(prev,tip,Color(c,.6),1.4,true)
				prev=tip
		elif kind=="wall" or f.target.get("siege",false):
			ui.draw_line(p,(base+f.target.p*SCALE).clamp(map.position,map.end),Color(c),1.6)
		marker(ui,p,f.style,c)
		if f.windup>0.:ui.arc(p.x,p.y,5.,0.,TAU,ui.WHITE,1.)
	var forward:=Vector2(-g.eyes.global_basis.z.x,-g.eyes.global_basis.z.z).normalized()
	ui.draw_line(mid,mid+forward*13.,Color(ui.MINT),2.)
	ui.dot(mid.x,mid.y,6.5,ui.DEEP)
	ui.dot(mid.x,mid.y,5.,ui.MINT)
	for i in 5:
		var x:=map.position.x+i*54.
		var tint:String=[ui.MINT,DETOUR,ui.GOLD,QUEUE,ui.RED][i]
		ui.dot(x+4.,map.end.y+20.,3.4,tint)
		ui.title(x+13.,map.end.y+25.,["玩家","绕行","破墙","等待","接敌"][i],13,ui.WHITE)
	for i in 3:
		var x:=map.position.x+i*92.
		marker(ui,Vector2(x+5.,map.end.y+44.),i,ui.WHITE)
		ui.title(x+17.,map.end.y+49.,["追击型","破墙型","包抄型"][i],13,ui.WHITE)
	ui.title(map.position.x,map.end.y+73.,"搜索  %d"%seeking,13,SEARCH)
	ui.title(map.position.x+92.,map.end.y+73.,"散开  %d"%spreading,13,FAN)
	ui.title(map.position.x+184.,map.end.y+73.,"回应  %d"%life.sense.answers,13,ui.MINT)

static func marker(ui,p:Vector2,style:int,color:String):
	ui.dot(p.x,p.y,5.4,ui.DEEP)
	match style:
		Intent.BREAKER:
			ui.draw_rect(Rect2(p-Vector2.ONE*3.6,Vector2.ONE*7.2),Color(color))
		Intent.FLANKER:
			ui.draw_colored_polygon(PackedVector2Array([p+Vector2(0,-5),p+Vector2(4.7,3.4),p+Vector2(-4.7,3.4)]),Color(color))
		_:ui.dot(p.x,p.y,3.6,color)
