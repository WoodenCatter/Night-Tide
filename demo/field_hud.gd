extends "res://demo/item_art.gd"
var g
var last:=[]
var sync_sequence:=-1
func sync(game,viewport:Vector2):
	g=game
	size=viewport
	face=g.font
	var s=g.s
	if g.home.debug_build and (g.home.chosen>=0 or sync_sequence!=g.home.syncer.sequence):
		sync_sequence=g.home.syncer.sequence
		queue_redraw()
	var snapshot:=[size,g.sea.state.afloat,g.sea.state.port,g.day(),g.time_text(),ceili(s.hp),ceili(s.food),ceili(g.energy()),g.hands.current,g.hands.use_progress,s.issued,g.has_laser(),s.caught,s.meals,s.med,s.bait,s.supply[s.bait],s.rod,g.school.state,g.school.observing,g.school.landed_timer,g.school.release_time,g.home.chosen,s.kit[g.home.chosen] if g.home.chosen>=0 else 0,g.home.moving_rooms,g.home.why,g.home.tool,s.patches,g.home.held,g.home.finish,g.home.table_id,g.seat.active,g.seat.fast,g.seat.quiet,g.home.anchored,g.home.turn,g.home.snapped_room,g.life.raid>=0.,g.life.combat.hurt>0.]
	snapshot.append_array([g.home.fine,g.home.free_place,g.home.snap_hint,g.home.support,Tackle.level(s),s.laser_tier])
	if snapshot!=last or g.school.observing or g.sea.state.afloat or g.sea.far_island() or g.school.state or g.hands.current==2 or g.life.raid>=0. or g.life.combat.hurt>0. or g.life.combat.confirmed>0.:
		last=snapshot
		queue_redraw()

var fades:Dictionary={}

func shade(area:Rect2,origin:Vector2,end:Vector2,strength:float):
	var key:=[origin,end]
	if not fades.has(key):
		var tex:=GradientTexture2D.new()
		tex.width=128
		tex.height=96
		tex.fill=GradientTexture2D.FILL_RADIAL
		tex.fill_from=origin
		tex.fill_to=end
		tex.gradient=Gradient.new()
		tex.gradient.colors=PackedColorArray([Color("0b2338"),Color("0b233800")])
		tex.gradient.interpolation_mode=Gradient.GRADIENT_INTERPOLATE_CUBIC
		fades[key]=tex
	draw_texture_rect(fades[key],area,false,Color(1,1,1,strength))

func readout(x:float,y:float,value:String,pt:int,w:float,align:=HORIZONTAL_ALIGNMENT_LEFT,col:="fffaf0"):
	draw_string_outline(face,Vector2(x,y+1),value,align,w,pt,4,Color("10293d73"))
	title(x,y,value,pt,col,w,align)

func moon(x:float,y:float,r:float,c:String):
	var points:=[]
	for j in 25:
		var v:=Vector2.from_angle(PI*(-.5-1.5*j/24.))*r
		points.append(Vector2(x+v.x,y+v.y))
	for j in range(1,21):
		var v:=Vector2.from_angle(.44+3.83*j/21.)*r*.75
		points.append(Vector2(x+r*.32+v.x,y-r*.32+v.y))
	draw_colored_polygon(PackedVector2Array(points),Color(c))

func status():
	var h:=size.y
	shade(Rect2(0,0,548,197),Vector2.ZERO,Vector2.RIGHT,.64)
	shade(Rect2(size.x-275,0,275,149),Vector2.RIGHT,Vector2.ZERO,.56)
	shade(Rect2(0,h-192,385,192),Vector2.DOWN,Vector2.ZERO,.78)
	readout(35,54,g.time_text(),31,162)
	# The amber section marks 06–18 on the small 24-hour scale.
	var t:float=g.minute()/1440.
	rect(36,68,144,3,"142e4699")
	rect(72,68,72,3,"ffd088")
	for i in 5:rect(36+36*i,66,1,7,"fff9dcbd")
	dot(36+144*t,69,5,INK)
	dot(36+144*t,69,3.4,WHITE)
	var x:=size.x-154
	if g.night():
		moon(x,45,14,"c4caff")
		star(x+5,39,5,WHITE)
	else:
		dot(x,45,9,GOLD)
		for i in 8:
			var v:=Vector2.from_angle(PI*.25*i)
			stroke(x+v.x*12,45+v.y*12,x+v.x*17,45+v.y*17,GOLD,2.5)
	readout(x+25,51,"DAY",16,42)
	readout(x+67,55,"%02d"%g.day(),28,87)
	for j in 3:
		var tint:String=[RED,GOLD,"b6b8ff"][j]
		var amount:int=ceili([g.s.hp,g.s.food,g.energy()][j])
		var y:=h-112+j*33
		if j==0:
			dot(41,y-3,5.8,tint)
			dot(50,y-3,5.8,tint)
			poly([36,y,55,y,45.5,y+10],tint)
		elif j==1:
			arc(46,y,9,0,TAU,tint,2.5)
			dot(46,y,5,tint)
		else:
			poly([47,y-12,37,y+2,44,y+2,42,y+12,55,y-3,48,y-3,51,y-12],tint)
		rect(68,y-4,134,9,"122738a8")
		if amount>0:rect(69,y-3,1.32*amount,7,tint)
		for k in range(1,4):rect(69+33*k,y-3,1,7,"13293669")
		readout(205,y+6,str(amount),16,37,HORIZONTAL_ALIGNMENT_RIGHT)

func belt_icons():
	var x:=roundf((size.x-436.)*.5)
	var y:=size.y-91.
	var keys:=shortcut_keys(g)
	shade(Rect2(x-164,y-100,764,214),Vector2(.5,.60),Vector2(1.,.60),.54)
	for i in 6:
		var l:=x+74*i
		var active:bool=g.hands.current==i+1
		var locked:bool=i==1 and not g.has_laser()
		var top:=y-5 if active else y
		plate(Rect2(l,top,66,65),"1f5266c5" if active else "0b233472",GOLD if active else "fff9df59",2 if active else 1)
		icon(keys[i],Vector2(l+34,top+32),.72)
		if locked:
			rect(l,top,66,65,"0b22328c")
			icon("lock",Vector2(l+49,top+47),.38)
		readout(l+7,top+17,str(i+1),13,17,HORIZONTAL_ALIGNMENT_LEFT,GOLD if active else WHITE)
		if i>=3:
			var n:String=[str(g.s.meals),str(g.s.med),str(g.s.supply[g.s.bait]) if g.s.bait else "∞"][i-3]
			readout(l,top+60,n,13,59,HORIZONTAL_ALIGNMENT_RIGHT)
		if active:rect(l+19,top+69,28,3,GOLD)

func _draw():
	if not g:return
	var h:=size.y
	if g.seat.active:
		seat_panel()
		return
	status()
	if g.sea.state.afloat:
		var sea=g.sea
		var ship=sea.state
		var goal:int=sea.destination()
		var destination:String=sea.Regions.PLACE[goal]
		var fraction:float=ship.hp/sea.MAX_HP[ship.tier]
		var col:=MINT if fraction>.3 else RED
		plate(Rect2(32,96,312,121),"0b2334db","477885")
		title(50,125,sea.NAMES[ship.tier],18,WHITE)
		var reverse:bool=sea.speed<=-.05
		var speed_label:="%.1f m/s"%absf(sea.speed)
		title(170,125,"倒车  "+speed_label if reverse else speed_label,17,GOLD if reverse else MINT,155,HORIZONTAL_ALIGNMENT_RIGHT)
		title(50,154,"船体  %d / %d"%[ceili(ship.hp),sea.MAX_HP[ship.tier]],15,col)
		var warning:bool=not g.night() and sea.exposed()
		title(161,154,"毒雾" if warning else ("外海" if sea.exposed() else "近岸"),15,RED if warning else WHITE,164,HORIZONTAL_ALIGNMENT_RIGHT)
		rect(50,165,274,5,"375267")
		if fraction>0.:rect(50,165,274*fraction,5,col)
		title(50,198,destination+"泊位   %d m"%ship.p.distance_to(sea.PORTS[goal]),16,GOLD)
		title(218,198,"向前看  F",14,WHITE,107,HORIZONTAL_ALIGNMENT_RIGHT)
		if sea.danger>0.:draw_rect(Rect2(Vector2.ZERO,size),Color(1.,.28,.1,sea.danger),false,12.)
	elif g.sea.far_island() and g.life.raid<0.:
		readout(34,112,g.sea.Regions.PLACE[g.sea.state.port]+"    /    "+g.sea.Regions.EN[g.sea.state.port],18,315,HORIZONTAL_ALIGNMENT_LEFT,GOLD)
		readout(34,141,g.sea.Regions.HINTS[g.sea.state.port],15,320)
	if g.s.issued:belt_icons()
	g.life.combat.draw(self)
	if g.hands.consuming:
		var mid:=size.x*.5
		var text:String={4:"正在进食",5:"正在治疗",7:"正在吃烤鱼"}[g.hands.consuming]
		var top:=roundf(h*.375)
		readout(mid-140,top,text+"   ·   右键取消",17,280,HORIZONTAL_ALIGNMENT_CENTER)
		rect(mid-99,top+13,198,6,DEEP)
		rect(mid-98,top+14,196.*g.hands.use_progress,4,MINT if g.hands.consuming==5 else GOLD)
	var rod=g.school
	if rod.observing and rod.state==rod.IDLE and rod.landed_timer<=0.:
		var seen=rod.observation()
		if seen:observe_body(rod,seen)
	if rod.state==rod.WINDUP and rod.castable and rod.elapsed>rod.WINDUP_DELAY:
		marker(rod.aim,MINT)
	elif rod.state==rod.BITE:
		marker(rod.float_tip.position,GOLD)
	if rod.state==rod.WINDUP and rod.elapsed>rod.WINDUP_DELAY:
		cast_gauge(rod)
	elif rod.state==rod.REEL:
		reel_gauge(rod)

	if g.life.debug_ai:shore_inspector(g.life)
	elif g.hands.current==3 and g.home.debug_build:sync_inspector(g.home.syncer)
	if g.home.tool>=0 or (g.hands.current==3 and (not g.induction.visible or g.home.chosen>=0)):
		var b=g.home
		var moving:bool=b.held>=0
		var rows:=[]
		var name_text:="打印枪"
		if b.tool>=0:
			name_text=b.TOOLS[b.tool]+("  × %d"%g.s.patches if b.tool==b.REPAIR else "    /    舱壁")
			rows=[["左键","修补" if b.tool==b.REPAIR else "应用样式"],["Z","更换工具"],["右键","取消选择"]]
		elif b.chosen<0:
			rows=[["左键","选择物件"],["Z","打印目录"],["右键","收起"]]
		else:
			name_text=b.NAMES[b.chosen]+"    "+str(b.turn*90+b.fine)+"°"
			if not moving:name_text+="   ×%d"%g.s.kit[b.chosen]
			elif b.chosen==0:name_text=("原地旋转" if b.anchored else "整栋搬迁")+"   %d 间   %d°"%[b.moving_rooms,b.turn*90]
			if b.support>=0:name_text=("台灯" if b.chosen==3 else "桌面盆栽")+"    %d°"%(b.turn*90+b.fine)
			rows=[["左键","确认换色" if b.confirming_finish() else ("确认移动" if b.held>=0 else "放置")],["R","换边" if b.table_id>=0 else "旋转"]]
			if b.chosen==0:
				if b.anchored:rows[0][1]="确认旋转"
				rows[1]=["滚轮","双向旋转 90°"]
				rows.append(["R","转动 90°"])
			if b.chosen>0:
				if b.table_id<0:
					rows.append(["滚轮","旋转 5°"])
					rows.append(["Shift + 滚轮","微调 1°"])
					rows.append(["G","自由摆放" if b.free_place else ("桌面吸附 5 cm" if b.support>=0 else "吸附 10 cm")])
				rows.append(["C","换色  "+b.FINISHES[b.finish]])
			if b.chosen==b.CHAIR:rows.append(["X","解除对齐" if b.table_id>=0 else "对齐圆桌"])
			if moving and b.cargo.is_empty():rows.append(["T","回收此空舱" if b.chosen==0 else "收回模块"])
			if b.snapped_room:rows.append(["X","直接联通"])
			rows.append(["右键","取消选择"])
		var pos:=size.x-271
		var step:=clampf((h-175.)/maxi(1,rows.size()),28.,35.)
		var top:=minf(h*.46-90,h-105-rows.size()*step)
		shade(Rect2(size.x-552,top-132,552,338+rows.size()*36),Vector2(1,.5),Vector2(.5,.5),.88)
		if b.chosen==0:floor_plan(b,Vector2(pos+122,top-62))
		if b.debug_build and b.chosen>=0 and b.inspected:build_inspector(b)
		readout(pos+18,top+33,name_text,18,218,HORIZONTAL_ALIGNMENT_LEFT,MINT)
		stroke(pos+16,top+47,pos+238,top+47,"44717c",1)
		for i in rows.size():
			var yy:=top+57+step*i
			plate(Rect2(pos+16,yy,98,26),"18394ebd","d9fdf385")
			title(pos+16,yy+18,rows[i][0],14,WHITE,98,HORIZONTAL_ALIGNMENT_CENTER)
			readout(pos+126,yy+19,rows[i][1],16,135)
			if rows[i][0]=="C":rect(pos+218,yy+6,14,14,b.Furnishings.TRIM[b.finish])

func flow_overlay(paths,mid:Vector2,player:Vector2):
	var flow=null
	for field in paths.fields.values():
		if not flow or field.touched>flow.touched:flow=field
	if flow:
		for x in range(-4,5):
			for y in range(-5,6):
				var shift:=Vector2(x,y)*4.
				var cell:=Vector2i(((player+shift)*paths.SCALE).floor())
				if not paths.grid.region.has_point(cell):continue
				var idx:int=flow.index(cell)
				var parent:int=flow.parent[idx]
				if parent<=0 or parent==idx:continue
				var direction:=Vector2(flow.cell(parent)-cell)
				var p:=mid+shift*3.2
				var wing:=direction.orthogonal()*1.75
				var tip:=p+direction*2.5
				draw_line(p-direction*2.5,tip,Color("56979b"))
				draw_line(p+wing,tip,Color("56979b"))
				draw_line(p-wing,tip,Color("56979b"))
	for door in paths.exits:
		var at:Vector2=mid+(door-player)*3.2
		if absf(at.x-mid.x)>56. or absf(at.y-mid.y)>68.:continue
		var axis:Vector2=paths.exits[door].normal.orthogonal()*5.
		draw_line(at-axis,at+axis,Color(GOLD),2.)

func shore_inspector(life):
	if g.trial.active and not life.outer_raid and size.x>=1024. and size.y>=540.:
		preload("res://demo/siege_view.gd").draw(self,life)
	var y:=roundf(size.y-454.)
	var grid=life.crowd
	var nearest=life.closest()
	var mid:=Vector2(108,y+119)
	plate(Rect2(32,y,284,304),"081e30ec","457883")
	title(46,y+24,"%d 只   ·   %s"%[life.foes.size(),"并行" if grid.parallel else "串行"],16,MINT)
	title(176,y+24,"%d FPS    F4 收起"%Engine.get_frames_per_second(),13,WHITE,126,HORIZONTAL_ALIGNMENT_RIGHT)
	plate(Rect2(45,y+42,126,152),"102f42","406376")
	for i in range(-3,4):
		var k:=float(i*16)
		draw_line(mid+Vector2(k,-74),mid+Vector2(k,74),Color("284759"))
		draw_line(mid+Vector2(-62,k),mid+Vector2(62,k),Color("284759"))
	var player:Vector2=g.xy()
	var paths=life.active_paths()
	flow_overlay(paths,mid,player)
	var aware:=0
	dot(mid.x,mid.y,4.,MINT)
	var d:Vector3=-g.eyes.global_basis.z
	draw_line(mid,mid+Vector2(d.x,d.z)*11.,Color(MINT),2.)
	for f in life.foes:
		var knows:bool=not f.leaving and f.entry_until>f.age and paths.exits.has(f.entry)
		if knows:aware+=1
		var p:Vector2=mid+(f.p-player)*3.2
		if absf(p.x-mid.x)>58. or absf(p.y-mid.y)>70.:continue
		var tint:String=SOFT_BLUE if f.leaving else (GOLD if f.threat>0. else RED)
		draw_line(p,p+f.velocity*1.8,Color(tint),1.)
		if knows:draw_arc(p,3.8,0.,TAU,12,Color(GOLD))
		dot(p.x,p.y,2.,tint)
	var mode:="等待潮鸣" if life.raid<0. else "登陆中"
	if nearest:
		mode={"turret":"反击炮台","wall":"破坏外墙","investigate":"追查踪迹","scan":"原地搜索","trail":"追踪气息","spread":"分散接近","player":"追击玩家","detour":"绕障","enter":"接近入口","flank":"抢占站位","wait":"规划路线","queue":"等待空位"}.get(nearest.target.get("kind",""),"登陆中")
		if nearest.target.get("siege",false):mode="接近弱墙"
		if nearest.target.has("crossing"):mode="穿过缺口"
		if nearest.windup>0.:mode="蓄力攻击"
		if nearest.react>0.:mode="受击转身"
		mode+="  %d/%d"%[nearest.anger,life.rules.strikes] if life.rules.strikes else "  ∞"
	elif life.foes.size():mode="正在退去"
	var lines:=[mode,"检测  %d 对"%grid.checks,"邻近  %d 对"%grid.neighbors,"拥挤  %d 对"%grid.crowded,"求解  %.3f ms"%(grid.published.compute_us*.001),"潮鸣  %.3f ms"%(life.patrol_us*.001 if life.raid>=0. else 0.)]
	for i in lines.size():title(184,y+60+i*25,lines[i],14,GOLD if i==0 else WHITE)
	title(46,y+218,"流场 %d    复用 %d / %d    展开 %d"%[paths.fields.size(),paths.total_hits,paths.total_requests,paths.expanded],14,WHITE)
	title(46,y+240,"知晓缺口 %d    呼应 %d    姿态 %d/%d"%[aware,life.sense.reports,mini(life.poses,life.foes.size()),life.foes.size()],14,GOLD if aware else WHITE)
	title(46,y+262,"占位 %d  等待 %d  过墙 %d  规划 %d  待算 %d"%[maxi(0,life.slots.claims.size()-life.slots.waiting),life.slots.waiting,life.slots.crossing,paths.planner.searches,paths.planner.pending.size()],14,MINT)
	var current:bool=life.raid>=0.
	title(46,y+285,"决策 %.2f   同步等待 %.2f   移动 %.2f ms"%[life.decision_us*.001 if current else 0.,grid.wait_us*.001,life.motion_us*.001 if current else 0.],13,WHITE)

func sync_inspector(s):
	var y:=roundf(size.y-260.)
	plate(Rect2(32,y,242,123),"091f30ef","417080")
	var mode:String={"idle":"未改","patch":"局部","full":"重建"}[s.grid_mode]
	title(48,y+23,"全量重建" if s.full_sync else "上次增量更新",15,MINT)
	title(150,y+23,"%.3f ms"%(s.elapsed_us/1000.),14,WHITE,108,HORIZONTAL_ALIGNMENT_RIGHT)
	title(48,y+48,"复用 %d    新增 %d    移除 %d"%[s.reused,s.created,s.removed],14,WHITE)
	title(48,y+70,"移动 %d    墙面 %d    外观 %d"%[s.moved,s.faces,s.visuals],14,WHITE)
	title(48,y+92,"寻路网格  "+mode,13,SOFT_BLUE)
	title(174,y+92,"F3   收起",13,SOFT_BLUE,84,HORIZONTAL_ALIGNMENT_RIGHT)
	var history=g.home.history
	title(48,y+112,"可撤销 %d    可重做 %d"%[history.past.size(),history.future.size()],13,MINT)

func draw_footprint(b,item,origin:Vector2,zoom:float,color:String):
	var points:PackedVector2Array=b.Footprint.new(item,b.dimensions(item)).corners()
	for i in points.size():points[i]=origin+points[i]*zoom
	draw_colored_polygon(points,Color(color))

func build_inspector(b):
	var index=b.inspected
	var id:int=b.held if b.held>=0 else g.s.next
	var y:=roundf(size.y-577.)
	var origin:=Vector2(48,y+49)
	var scale_px:=6.
	var lot:Rect2=b.LOT
	var tint:String=MINT if b.why.is_empty() else RED
	plate(Rect2(32,y,242,310),"091f30ef","417080")
	title(48,y+26,"建造分析",16,WHITE)
	title(161,y+26,"预览",13,SOFT_BLUE,97,HORIZONTAL_ALIGNMENT_RIGHT)
	plate(Rect2(origin,lot.size*scale_px),"102f42","417080")
	var zero:=origin-lot.position*scale_px
	var focus:=Rect2()
	var selected:Dictionary
	for it in b.candidate:
		if it.id==id:
			selected=it
			focus=b.rect(it)
			break
	var cells:=Rect2(b.LayoutIndex.cells(focus.grow(b.LayoutIndex.CLEARANCE)))
	var region:=Rect2(cells.position*b.LayoutIndex.CELL,cells.size*b.LayoutIndex.CELL).intersection(lot)
	if region.has_area():plate(Rect2(zero+region.position*scale_px,region.size*scale_px),"ffc26932")
	for x in range(-22,12,2):
		var px:=zero.x+x*scale_px
		stroke(px,origin.y,px,origin.y+180,"345367",1)
	for z in range(-14,16,2):
		var py:=zero.y+z*scale_px
		stroke(origin.x,py,origin.x+210,py,"345367",1)
	for it in b.candidate:
		if it.id==id:continue
		var r:Rect2=b.rect(it).intersection(lot)
		if not r.has_area():continue
		var color:String=GOLD if b.inspected_ids.has(it.id) else "88a9bd"
		var area:=Rect2(zero+r.position*scale_px,r.size*scale_px)
		if it.k==0:draw_rect(area,Color(color),false,1.)
		elif it.get("fine",0) and lot.encloses(b.rect(it)):draw_footprint(b,it,zero,scale_px,color)
		else:plate(area,color)
	for room in index.rooms.values():
		for face in index.sides[room.id]:
			if face.style not in [1,3]:continue
			if face.near and room.id>face.near.id:continue
			var end:Vector2=face.near.p if face.near else face.wall.get_center()
			if not lot.has_point(room.p) or not lot.has_point(end):continue
			draw_line(zero+room.p*scale_px,zero+end*scale_px,Color(MINT),1.5)
			if not face.near:dot((zero+end*scale_px).x,(zero+end*scale_px).y,2.,MINT)
	focus=focus.intersection(lot)
	if focus.has_area():
		var center:=zero+focus.get_center()*scale_px
		if b.fine and lot.encloses(b.rect(selected)):
			draw_footprint(b,selected,zero,scale_px,tint+"99")
			draw_rect(Rect2(zero+focus.position*scale_px,focus.size*scale_px),Color(tint+"77"),false,1.)
		else:plate(Rect2(zero+focus.position*scale_px,focus.size*scale_px),tint+"55",tint)
		draw_arc(center,5.,0.,TAU,18,Color(tint),1.5)
	title(48,y+251,"邻近 %d / %d"%[b.inspected_ids.size(),maxi(0,b.candidate.size()-1)],14,GOLD)
	title(147,y+251,"通路 %d   出口 %d"%[index.edge_count,index.exits.size()],13,MINT,111,HORIZONTAL_ALIGNMENT_RIGHT)
	var mode:String="局部" if b.local_check else "全量"
	title(48,y+275,mode+"校验"+("  ·  已复用" if b.reused else ""),14,WHITE)
	title(48,y+296,"上次计算   %.3f ms"%(b.last_us/1000.),14,SOFT_BLUE)

# Keep the entire moving footprint readable when one wing is out of view.
func floor_plan(b,center:Vector2):
	var bounds:=Rect2(b.aim,Vector2.ZERO)
	var members:=[]
	for it in b.candidate:
		if not b.moving_ids.has(it.id) and it.id!=g.s.next:continue
		members.append(it)
		if it.k==0:bounds=bounds.merge(b.rect(it))
	var zoom:=minf(146./bounds.size.x,102./bounds.size.y)
	var origin:=center-bounds.get_center()*zoom
	var edge:=MINT if b.why.is_empty() else RED
	plate(Rect2(center-Vector2(81,59),Vector2(162,118)),"0b2334c9","417080")
	for it in members:
		if it.k!=0:continue
		var r:Rect2=b.rect(it)
		var area:=Rect2(origin+r.position*zoom,r.size*zoom)
		plate(area,"306d78" if b.held==it.id or it.id==g.s.next else "1b4050")
		for i in 4:
			var style:int=b.wall_at(it,i,b.candidate)
			if style==3:continue
			var n:Vector2=b.side(it,i)
			var mid:=area.get_center()+n*2.*zoom
			var side:=n.orthogonal()*zoom
			var gap:=.77 if style==1 else 0.
			for sign_x in [-1.,1.]:
				draw_line(mid+side*gap*sign_x,mid+side*2.*sign_x,Color(edge),2.)
			if style==1:draw_line(mid-side*.6,mid+side*.6,Color(GOLD),3.)
			if style==2:draw_line(mid-side*.6,mid+side*.6,Color("85caff"),3.)
		if b.held==it.id or it.id==g.s.next:
			var direction:Vector2=b.side(it,0)
			var c:=area.get_center()
			var tip:=c+direction*minf(zoom,12.)
			draw_line(c,tip,Color(WHITE),2.)
			for sign_x in [-1.,1.]:draw_line(tip,tip-direction*4.+direction.orthogonal()*sign_x*4.,Color(WHITE),2.)
	for it in members:
		if it.k==0:continue
		draw_footprint(b,it,origin,zoom,"d5ede4ba")

func seat_panel():
	var x:float=roundf((size.x-506.)*.5)
	var y:float=size.y-116.
	var fast:bool=g.seat.fast
	plate(Rect2(x,y,506,90),"0b2334ee",LINE_EDGE)
	title(x+18,y+32,g.time_text(),23,WHITE)
	var status:="坐下休息" if not fast else "等待   × %d"%g.seat.SPEED
	title(x+111,y+31,status,16,MINT)
	var detail:String="饱食   %d     精力   %d"%[ceili(g.s.food),ceili(g.energy())]
	if fast:detail=g.seat.reason+"   "+g.format_time(g.seat.stop_at)
	title(x+218,y+31,detail,15,GOLD if fast else SOFT_BLUE,270,HORIZONTAL_ALIGNMENT_RIGHT)
	var p:float=g.minute()/1440.
	rect(x+18,y+44,470,4,"586b95")
	rect(x+135.5,y+44,235,4,"e9a757")
	rect(x+16+470*p,y+40,4,12,WHITE)
	title(x+18,y+76,"E   起身",15)
	title(x+109,y+76,"松开空格停止等待" if fast else "长按空格   加速等待",15,MINT if fast else WHITE)
	title(x+302,y+76,"H   隐藏界面",15,WHITE,186,HORIZONTAL_ALIGNMENT_RIGHT)

const SOFT_BLUE:="b1d3da"
func cast_gauge(rod):
	var x:=size.x*.5-184.
	var y:=size.y-204.
	var fill:=MINT if rod.castable else RED
	var progress:float=rod.charge
	plate(Rect2(x,y,368,90),"0b2334ed",LINE_EDGE)
	title(x+19,y+29,"收力" if rod.returning else "蓄力",16,fill)
	var feeding:String=rod.feeding_tip()
	if "有毒" in feeding:
		title(x+84,y+29,feeding,15,RED,200,HORIZONTAL_ALIGNMENT_CENTER)
	elif feeding!="" and ("将至" in feeding or "受惊" in feeding or "过境" in feeding or g.s.tracked<0 or rod.aim_advice(g.s.tracked)=="钓点合适"):
		title(x+84,y+29,feeding,15,GOLD,200,HORIZONTAL_ALIGNMENT_CENTER)
	elif rod.castable and g.s.tracked>=0:
		var advice:String=rod.aim_advice(g.s.tracked)
		title(x+84,y+29,advice,15,MINT if advice=="钓点合适" else GOLD,200,HORIZONTAL_ALIGNMENT_CENTER)
	elif rod.castable:
		title(x+84,y+29,"水深 %.1f m"%rod.depth_at_aim,15,SOFT_BLUE,200,HORIZONTAL_ALIGNMENT_CENTER)
	title(x+192,y+29,"%.1f m"%rod.cast_distance,18,WHITE,157,HORIZONTAL_ALIGNMENT_RIGHT)
	# The thin rail stays fixed as the handle sweeps, including on the return.
	var band:Vector2=rod.water_band
	rect(x+20,y+41,328,6,"3b5c69")
	if progress>.005:rect(x+20,y+41,328*progress,6,fill)
	rect(x+20,y+52,328,3,"884950")
	if band.y>band.x:rect(x+20+328*band.x,y+52,328*(band.y-band.x),3,MINT)
	for j in 9:
		var tick:=x+20+j*41
		stroke(tick,y+38,tick,y+40,"a6c9c8",1.5)
	var center:=x+20+328*progress
	dot(center,y+45,7,WHITE)
	var dir:float=-1. if rod.returning else 1.
	poly([center+3*dir,y+45,center-2*dir,y+41,center-2*dir,y+49],INK)
	title(x,y+78,rod.hint(),15,WHITE if rod.castable else "ffc4b3",368,HORIZONTAL_ALIGNMENT_CENTER)

const LINE_EDGE="6998a16b"
func reel_gauge(rod):
	var x:=25.
	var y:=size.y-269.
	var tint:String=rod.reel_color()
	var warn:=tint==RED
	plate(Rect2(x,y,384,113),"0b2334ed",tint if warn else LINE_EDGE)
	dot(x+23,y+24,4,tint)
	title(x+38,y+30,rod.hint(),17,tint)
	if rod.clutch_ready or rod.clutch_flash>0.:
		arc(x+359,y+24,7,0.,TAU,MINT if rod.clutch_ready else GOLD,2.)
		if rod.clutch_ready:dot(x+359,y+24,3,MINT)
	stroke(x+18,y+42,x+366,y+42,"305061",1.)
	for i in 2:
		var p:float=rod.progress if i==0 else rod.tension
		var color:=MINT if i==0 else (RED if warn else GOLD)
		var row:=y+63+27*i
		title(x+18,row+5,"收线" if i==0 else "张力",15)
		title(x+309,row+5,"%d%%"%roundi(p*100.),14,color,54,HORIZONTAL_ALIGNMENT_RIGHT)
		rect(x+68,row-4,239,8,"355463")
		if i==1:
			rect(x+240,row-4,67,8,"864f50")
			if rod.slack>.38:rect(x+18,y+104,348*clampf(1.-rod.slack/1.65,0.,1.),3,RED)
		if p>.004:rect(x+68,row-4,239*p,8,color)
		if i==1:stroke(x+240,row-7,x+240,row+7,WHITE,2.)


func marker(world:Vector3,tint:String):
	if g.eyes.is_position_behind(world):return
	var p:Vector2=g.eyes.unproject_position(world)
	var x:=p.x
	var y:=p.y-14.
	poly([x-9,y-11,x+9,y-11,x,y+1],DEEP)
	poly([x-6,y-10,x+6,y-10,x,y-2],tint)
	if tint==GOLD:
		if g.school.snag:
			plate(Rect2(x-62,y-49,124,36),DEEP)
			title(x-62,y-26,"左键  收线",17,GOLD,124,HORIZONTAL_ALIGNMENT_CENTER)
			return
		if g.induction.enabled() and g.school.state==g.school.BITE:
			var fraction:=clampf(g.school.wait/2.8,0.,1.)
			plate(Rect2(x-53,y-49,106,36),DEEP)
			title(x-53,y-26,"左键  提竿",17,GOLD,106,HORIZONTAL_ALIGNMENT_CENTER)
			rect(x-53,y-16,106*fraction,3,GOLD)
			return
		plate(Rect2(x-13,y-40,26,28),GOLD)
		title(x-13,y-18,"!",21,DEEP,26,HORIZONTAL_ALIGNMENT_CENTER)
		if Tackle.level(g.s)>=3 and g.school.state==g.school.BITE:
			var remaining:float=clampf(g.school.wait/g.school.bite_window(),0.,1.)
			arc(x,y-26,21,0.,TAU,DEEP,4.)
			arc(x,y-26,21,-PI*.5,TAU*remaining-PI*.5,GOLD if remaining>.25 else RED,3.)

func observe_body(rod,seen):
	var kind:int=seen.kind
	var ink:String=rod.Eco.RANK_COLOR[rod.Eco.RARITY[kind]]
	var x:=roundf(size.x-295.)
	var y:=roundf(size.y*.47-61.)
	var danger:bool=kind==rod.Eco.KELP and rod.Eco.red_pool(seen.last_point)
	var tagged:bool=seen==rod.feeding.tag.fish
	var gilded:bool=seen.slot==0 and rod.feeding.site(seen).gold
	var b:int=g.s.bait
	var label:String=rod.Eco.bait_response(kind,b) if g.s.supply[b]>0 else "忽略"
	var action:String
	if label=="忽略":
		action=rod.Eco.recommendation(kind,g.s.supply)
	else:
		action={"喜食":"喜食","可用":"可用","轻带":"轻带后停","迎面":"投向前方"}[label]
	if tagged:
		ink=GOLD
		action="可用" if rod.feeding.tag.accepts(b) else "试试拟饵"
	shade(Rect2(x-128,y-108,497,328),Vector2(.5,.5),Vector2(.998,.5),.85)
	rect(x,y+2,3,103,ink)
	icon(("goldfish" if gilded else "fish")+str(kind),Vector2(x+37,y+24),.91)
	readout(x+74,y+23,rod.FISH[kind],18,176,HORIZONTAL_ALIGNMENT_LEFT,WHITE)
	var estimate:String=seen.estimate()
	if Tackle.level(g.s)>=2:
		estimate+="  ·  %.1f kg"%maxf(.1,seen.kg)
		observe_track(seen)
	var detail:String="橙签" if tagged else ("鎏金" if gilded else rod.Eco.rarity(kind))
	readout(x+74,y+46,detail+"   ·   "+estimate,14,176,HORIZONTAL_ALIGNMENT_LEFT,GOLD if gilded else ink)
	readout(x+18,y+75,"水深约 %.1f m"%rod.depth_at_aim+"   ·   "+("浅水通层" if rod.depth_at_aim<1. else "偏好"+rod.Eco.LAYER_NAME[rod.Eco.LAYERS[kind]]),15,240)
	readout(x+18,y+101,("带毒  ·  不宜食用" if danger else rod.BAIT[b]+"    /    "+action),15,242,HORIZONTAL_ALIGNMENT_LEFT,RED if danger else (GOLD if label=="忽略" else MINT))

func observe_track(seen):
	# Project the lead onto the water surface, where the float will land.
	var start:Vector2=seen.last_point
	var end:Vector2=start.lerp(seen.ahead,.7)
	if g.land.height(end)>=-g.school.MIN_DEPTH:return
	var world:=Vector3(end.x,0.,end.y)
	if g.eyes.is_position_behind(world):return
	var lead:Vector2=g.eyes.unproject_position(world)
	var tail:Vector2=g.eyes.unproject_position(Vector3(start.x,0.,start.y))
	for i in range(1,5):
		var p:=tail.lerp(lead,i/5.)
		if p.distance_squared_to(lead)>100.:dot(p.x,p.y,1.8,MINT)
	arc(lead.x,lead.y,7,0.,TAU,DEEP,4.)
	arc(lead.x,lead.y,7,0.,TAU,MINT,2.)
