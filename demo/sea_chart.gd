extends Control

const Regions=preload("res://island/regions.gd")
const REGION=Regions.WORLD
const GOLD:=Color("ffd384")
const MINT:=Color("7ff6de")
const PAPER:=Color("fff7e5")
const INK:=Color("081e35")
const TIMES:=[-1.,720.,1260.]
var g
var wide:=false
var island:=0
var preview:=0
var caption:Label
var course:=PackedVector2Array()
var points:=PackedVector2Array()
var records=preload("res://demo/chart_records.gd").new()
var scope=preload("res://demo/gull_scope.gd").new()
var previous_view:=Vector2i.ZERO

func setup(game):
	g=game
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	g.overlay.add_child(self)
	records.setup(self)
	scope.setup(self)
	hide()
	caption=g.tag("",16)
	caption.hide()
	var labels:Array=g.pins.duplicate()
	labels.append_array([g.readout,caption,g.controls])
	for label in labels:
		label.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
		label.add_theme_color_override("font_color",PAPER)
		label.add_theme_color_override("font_outline_color",INK)
		label.add_theme_constant_override("outline_size",5)
		label.z_index=3
	g.controls.z_index=10
	g.cursor.z_index=5
	g.readout.add_theme_font_size_override("font_size",23)
	get_viewport().size_changed.connect(resize_chart)

func resize_chart():
	if visible:refresh()

func open():
	records.opened=false
	records.bearing=false
	wide=g.sea.state.afloat
	island=nearest(g.xy()) if wide else g.sea.state.port
	preview=0
	g.sea.rock.beam.hide()
	show()
	refresh()

func close():
	scope.hide()
	hide()
	caption.hide()
	g.life.update_light()
	g.sea.rock.beam.visible=g.night()
	g.sea.lights(g.night())

func nearest(at:Vector2)->int:
	var result:=0
	var best:=INF
	for i in Regions.KEYS.size():
		var d:float=at.distance_squared_to(Regions.ISLANDS[Regions.KEYS[i]].center)
		if d<best:
			result=i
			best=d
	return result

func show_bearing():
	if not g.s.gull_optics or g.practice or g.trial.active:return
	records.opened=false
	records.bearing=true
	wide=true
	refresh()

func handle(event:InputEvent,key:int):
	if records.visible and records.tower and (key==KEY_B or records.bearing_click(event)):
		if not records.bearing:
			show_bearing()
			return
		records.bearing=false
	elif records.visible and (key==KEY_R or records.clicked(event)):
		records.opened=not records.opened
		if records.opened:
			previous_view=Vector2i(island,int(wide))
			wide=false
			island=1
		else:
			island=previous_view.x
			wide=bool(previous_view.y)
	elif key==KEY_TAB:wide=not wide
	elif key==KEY_E and not wide:g.sea.waypoint(island)
	elif key==KEY_T:preview=(preview+1)%TIMES.size()
	elif key==KEY_LEFT or key==KEY_RIGHT:
		island=posmod(island+(1 if key==KEY_RIGHT else -1),Regions.KEYS.size())
		wide=false
	elif event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_WHEEL_DOWN:wide=true
			MOUSE_BUTTON_RIGHT:
				var spot:Vector3=g.chart.project_ray_origin(event.position)
				var q:=Vector2(spot.x,spot.z)
				var id:=nearest(q) if wide else island
				if wide and q.distance_to(Regions.CENTERS[id])>62.:return
				g.sea.waypoint(id)
			MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_LEFT:
				if not wide:return
				var ray:Vector3=g.chart.project_ray_origin(event.position)
				island=nearest(Vector2(ray.x,ray.z))
				wide=false
			_:return
	else:return
	if wide or island!=1:records.opened=false
	if not wide:records.bearing=false
	refresh()

func project(p:Vector2)->Vector2:
	return g.chart.unproject_position(Vector3(p.x,0,p.y))

func refresh():
	records.sync(g)
	size=get_viewport().get_visible_rect().size
	scope.size=size
	var detail:Dictionary=Regions.ISLANDS[Regions.KEYS[island]]
	var frame:Dictionary=REGION if wide else detail
	var center:Vector2=frame.center
	g.chart.position=Vector3(center.x,240.,center.y)
	g.chart.rotation=Vector3(-PI*.5,0,0)
	var span:=maxf(frame.span,(752. if wide else frame.span)*size.y/size.x)
	g.chart.set_orthogonal(span,.1,600.)
	var at:float=TIMES[preview] if preview else g.minute()
	var night:bool=at<360. or at>=1080.
	g.life.update_light(TIMES[preview])
	g.sea.lights(night)
	var phase:String=g.time_text() if preview==0 else ("12:00 日间预览" if preview==1 else "21:00 夜间预览")
	var weather:="外海无雾" if night else "外海毒雾"
	var title:String=REGION.name+"    /    "+REGION.en if wide else detail.name+"    /    "+detail.habitat
	g.line(g.readout,title,Vector2(36,31),Vector2.ZERO)
	g.line(caption,phase+"    ·    "+weather+"    ↑ 北",Vector2(size.x-36,36),Vector2(1,0))
	caption.add_theme_color_override("font_color",MINT if night else GOLD)
	var legend:="滚轮 / Tab 缩放   ·   ← → 切岛   ·   "+("右键岛屿 设航标" if wide else ("E 取消航标" if g.sea.state.waypoint==island else "E 设为航标"))+"   ·   T 预览   ·   J 图鉴   ·   M 返回"
	g.line(g.controls,legend,Vector2(size.x*.5,size.y-32))
	for pin in g.pins:pin.hide()
	course.clear()
	points.clear()
	if wide:
		for i in Regions.KEYS.size():
			var item:Dictionary=Regions.ISLANDS[Regions.KEYS[i]]
			course.append(project(g.sea.PORTS[i]))
			var selected:bool=g.sea.state.waypoint==i
			var name_text:String=item.name
			if size.x>=1150.:name_text+="   /   "+Regions.REACHES[Regions.REGION_ID[i]]
			var height:=size.y/span
			var p:=project(item.center)
			var offset:float=(75. if i==0 else 46.)*height+18.
			if i in [0,3,6]:offset=-offset
			if i in [4,5]:offset=30.*height+14.
			if i==2:offset=-47.*height-9.
			if selected:name_text="◇   "+name_text
			g.line(g.pins[i],name_text,p+Vector2(0,offset))
			g.pins[i].add_theme_color_override("font_color",GOLD if selected else PAPER)
	else:
		var sites:Array=g.LOCATIONS if island==0 else Regions.SITES[island]
		for i in sites.size():
			var where:Vector2=sites[i][0]
			var label:String=sites[i][2] if island==0 else sites[i][1]
			var target:int=g.s.tracked
			var marked:bool=false
			if island==0:
				if i==7:
					where=g.sea.PORTS[0]
					label="南岸栈桥"
				marked=target>=0 and not g.school.Eco.outer(target) and g.school.SPOTS[target]==i
			elif island==1 and i in [2,3]:
				var kind:=6 if i==2 else 5
				if (i==2 and target==7) or (i==3 and target==9):kind=target
				marked=target==kind
				label+="  ·  "+g.school.FISH[kind]
				if kind in [6,9] and not night:label+="（夜）"
			elif island==Regions.GLASS and i in [2,3]:
				var kind:int=7 if i==2 else (11 if night or target==11 else 10)
				if i==3 and target==10:kind=10
				marked=target==kind
				label+=" · "+g.school.FISH[kind]
			elif island==Regions.YARD and i in [2,3]:
				var kind:int=13 if i==2 else 12
				marked=target==kind
				label+=" · "+g.school.FISH[kind]
			elif island in [Regions.GLASS,Regions.YARD] and i==5:
				var kind:int=14 if island==Regions.GLASS else 15
				marked=target==kind
				label+="  ·  "+g.school.FISH[kind]
			elif island in [Regions.GLASS,Regions.YARD] and i in [6,7]:
				var kind:int=(16 if island==Regions.GLASS else 18)+i-6
				marked=target==kind
				label+="  ·  "+g.school.FISH[kind]
			elif island>=Regions.BELL and i>=2:
				var field=g.school.feeding
				for entry in field.PATCHES:
					if entry[0]==where:
						var k:int=entry[1]
						marked=target==k
						label+=" · "+g.school.FISH[k]
						break
			if i==0 and island>0 and g.sea.state.waypoint==island:label+="  ◇"
			if island==1 and i==1 and records.opened:
				label+="   /   "+records.Tag.CODE
				marked=true
			if marked and island==0:label+="   /   "+g.school.FISH[target]
			var p:=project(where)
			points.append(p)
			var offset:=Vector2(0,-24)
			if island>=1:
				if i==2:offset=Vector2(-69,-16)
				if i==3:offset=Vector2(69,-16)
				if i==4 and island>=Regions.BELL:offset=Vector2(0,22)
				if i in [6,7]:offset=Vector2(64 if where.x>Regions.CENTERS[island].x else -64,22)
				if i==5:offset=Vector2(92 if island==Regions.GLASS else -92,-12)
			g.line(g.pins[i],label,p+offset)
			g.pins[i].add_theme_color_override("font_color",MINT if marked else PAPER)
	g.line(g.cursor,"●",project(g.xy()))
	g.cursor.visible=wide or nearest(g.xy())==island
	queue_redraw()

func _draw():
	if course.size()>=2:
		if records.bearing:
			var tower:Vector2=Regions.GULL_SITES[1][0]
			var ray:=Vector2.UP.rotated(deg_to_rad(scope.BEARING))
			var edge:=tower+ray*((Regions.WATER_BOUNDS.position.y-tower.y)/ray.y)
			draw_dashed_line(project(tower),project(edge),GOLD,2.5,10.,true)
			draw_arc(project(tower),9.,0,TAU,32,GOLD,2.,true)
		for edge in Regions.CHANNELS:
			draw_dashed_line(course[edge[0]],course[edge[1]],Color("87e5d4be"),2.,7.,true)
		if g.sea.state.waypoint>=0:
			var dest:Vector2=course[g.sea.state.waypoint]
			draw_arc(dest,12.,0,TAU,32,GOLD,2.,true)
			if g.sea.state.afloat:draw_dashed_line(project(g.xy()),dest,GOLD,1.6,5.,true)
		for p in course:
			draw_circle(p,7.,INK)
			draw_arc(p,5.,0,TAU,24,MINT,2.,true)
	for p in points:
		draw_circle(p,4.7,INK)
		draw_circle(p,2.7,MINT)
	if records.opened and not wide and island==1:
		draw_arc(points[1],11.,0.,TAU,32,records.ORANGE,2.,true)
	if g.cursor.visible:
		var at:=project(g.xy())
		draw_arc(at,11.,0,TAU,32,GOLD,1.8,true)
