extends "res://demo/item_art.gd"

# Only presentation lives here. Actors supply a fresh snapshot on approach.
# Each page holds a line of dialogue and [caption, next page] pairs.
var game
var speaker:Node3D
var story:Dictionary
var page:String
var selected:=0
var text_box:=Label.new()
var view:=Camera3D.new()
var hover:=-1
var buttons:Array[Rect2]=[]
var elapsed:=0.
var blend:=0.
var leaving:=false
var visit_shop:=false
var start_pose:Transform3D
var end_pose:Transform3D
var start_fov:float
var end_fov:float
var card:=Rect2()
var closed:=Rect2()
var shade:=GradientTexture2D.new()
var inset:=0.

func setup(g):
	game=g
	face=g.font
	shade.fill_to=Vector2.DOWN
	shade.gradient=Gradient.new()
	shade.gradient.offsets=PackedFloat32Array([0.,.44,1.])
	shade.gradient.colors=PackedColorArray([Color("00000000"),Color("00000065"),Color("00000092")])
	text_box.add_theme_color_override("font_outline_color",Color("00000099"))
	text_box.add_theme_constant_override("outline_size",4)
	text_box.add_theme_constant_override("line_spacing",5)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	game.add_child(view)
	text_box.add_theme_font_override("font",face)
	text_box.add_theme_font_size_override("font_size",21)
	text_box.add_theme_color_override("font_color",Color(WHITE))
	text_box.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	text_box.mouse_filter=MOUSE_FILTER_IGNORE
	add_child(text_box)
	resized.connect(arrange)
	mouse_exited.connect(clear_hover)
	hide()

func start(actor:Node3D,conversation:Dictionary):
	speaker=actor
	story=conversation
	leaving=false
	visit_shop=false
	blend=0.
	start_pose=game.eyes.global_transform
	start_fov=game.eyes.fov
	view.near=game.eyes.near
	view.far=game.eyes.far
	game.menu.mode="dialogue"
	game.menu.screen.hide()
	game.menu.show()
	game.overlay.hide()
	game.message_timer=0.
	game.life.combat.held=false
	game.school.observing=false
	game.school.observe_step(0.)
	game.school.pole.hide()
	game.hands.hide()
	game.body.velocity=Vector3.ZERO
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	page=story.start
	show()
	display(story.start)
	compose()
	end_pose=view.global_transform
	end_fov=view.fov
	blend_view()
	view.make_current()

func compose():
	if story.has("mark"):
		view.global_position=story.mark+story.normal*1.95
		view.fov=57.
		view.look_at(story.mark-Vector3.UP*.24)
		return
	var face_at:Vector3=speaker.global_position+Vector3.UP*story.get("height",1.56)
	var ray:Vector3=face_at-game.eyes.global_position
	ray.y=0.
	var distance:=maxf(1.26,ray.length())
	var forward:=ray.normalized()
	if forward.is_zero_approx():forward=-game.eyes.global_basis.z
	view.global_position=face_at-forward*distance+Vector3.UP*.035
	view.fov=rad_to_deg(2.*atan(.98/distance))
	view.look_at(face_at-Vector3.UP*.39)

func display(key:String):
	page=key
	text_box.text=story.pages[key][0]
	selected=0
	elapsed=0.
	clear_hover()
	arrange()
	game.tone(386.,.048)

func arrange():
	if not visible or story.is_empty():return
	inset=roundf(size.x*.085)
	var compact:=size.y<635.
	var h:=clampf(roundf(size.y*.245),142.,230.)
	card=Rect2(0,size.y-h,size.x,h)
	text_box.add_theme_font_size_override("font_size",18 if compact else 23)
	text_box.position=Vector2(inset,card.position.y+46.)
	text_box.size=Vector2(size.x-2.*inset,h-49.)
	closed=Rect2(size.x-inset-122.,card.position.y-1.,122.,42.)
	var options:Array=story.pages[page][1]
	var row:=44. if compact else 52.
	var w:=minf(412.,size.x*.378)
	var top:=card.position.y-row*options.size()-13.
	buttons.clear()
	for i in options.size():
		buttons.append(Rect2(roundf(size.x-w-size.x*.058),top+i*row,w,row-5.))
	queue_redraw()

func blend_view():
	var t:=smoothstep(0.,1.,blend)
	view.global_transform=start_pose.interpolate_with(end_pose,t)
	view.fov=lerpf(start_fov,end_fov,t)
	modulate.a=smoothstep(.08,.83,blend)

func finish(shop:=false):
	if leaving:return
	leaving=true
	visit_shop=shop
	if blend<=0.:restore_view()

func restore_view():
	view.clear_current()
	game.eyes.make_current()
	game.school.pole.visible=game.school.show_rod
	game.hands.show()
	hide()
	game.menu.screen.show()
	game.close_panel()
	game.overlay.show()
	game.update_ui()
	game.tone(295.,.05)
	if visit_shop:game.menu.open("outfitter")

func choose(i:int):
	if leaving or i<0 or i>=buttons.size():return
	var follow:String=story.pages[page][1][i][1]
	match follow:
		"issue" when speaker==game.life.host:
			game.issue_kit()
			finish()
		"handover" when speaker==game.life.host:
			game.report_shift()
			finish()
		"observed" when story.has("mark"):
			game.s.taught=true
			finish()
			game.changed("入职完成    ·    按 3 取出打印枪，Z 选择修补套件")
		"shop" when speaker==game.rover.actor:
			finish(true)
		"":finish()
		_:display(follow)

func step(delta:float):
	elapsed+=delta
	blend=move_toward(blend,0. if leaving else 1.,delta/(.21 if leaving else .28))
	blend_view()
	if leaving and blend<=0.:restore_view()

func handle_key(key:int):
	if leaving:return
	if key==KEY_ESCAPE:finish()
	elif key in [KEY_E,KEY_ENTER,KEY_SPACE,KEY_KP_ENTER]:choose(selected)
	elif key>=KEY_1 and key<=KEY_9:choose(key-KEY_1)
	elif key in [KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT,KEY_W,KEY_S]:
		selected=posmod(selected+(1 if key in [KEY_DOWN,KEY_RIGHT,KEY_S] else -1),buttons.size())
		clear_hover()
		queue_redraw()

func clear_hover():
	hover=-1
	mouse_default_cursor_shape=CURSOR_ARROW
	queue_redraw()

func _gui_input(event:InputEvent):
	if not (event is InputEventMouseMotion or event is InputEventMouseButton):return
	var i:=-1
	for j in buttons.size():
		if buttons[j].has_point(event.position):i=j
	if closed.has_point(event.position):i=buttons.size()
	if hover!=i:
		hover=i
		mouse_default_cursor_shape=CURSOR_ARROW if i<0 else CURSOR_POINTING_HAND
		if i>=0 and i<buttons.size():selected=i
		queue_redraw()
	if event is InputEventMouseButton and event.pressed:
		accept_event()
		if event.button_index==MOUSE_BUTTON_RIGHT or i==buttons.size():finish()
		elif event.button_index==MOUSE_BUTTON_LEFT:choose(i)

func _draw():
	if story.is_empty():return
	var y:=card.position.y
	draw_texture_rect(shade,Rect2(0,y-74.,size.x,card.size.y+74.),false)
	var pen:=Vector2(inset,y+30)
	draw_string_outline(face,pen,story.name,HORIZONTAL_ALIGNMENT_LEFT,-1,22,4,Color("00000099"))
	draw_string(face,pen,story.name,HORIZONTAL_ALIGNMENT_LEFT,-1,22,Color(MINT))
	var exit_pos:=closed.position+Vector2(0,28)
	draw_string_outline(face,exit_pos,"Esc  离开",HORIZONTAL_ALIGNMENT_RIGHT,122,15,3,Color("000000bb"))
	draw_string(face,exit_pos,"Esc  离开",HORIZONTAL_ALIGNMENT_RIGHT,122,15,Color(GOLD if hover==buttons.size() else WHITE))
	for i in buttons.size():
		var r:=buttons[i]
		var active:=i==selected
		plate(r,"091617bd" if active else "00000085")
		if active:rect(r.position.x,r.position.y,3,r.size.y,MINT)
		var pt:=16 if size.x<1100 else 18
		var base:=r.get_center().y+pt*.35
		title(r.position.x+17,base,str(i+1),16,MINT if active else "e8eae5")
		var pos:=Vector2(r.position.x+45,base)
		var label:String=story.pages[page][1][i][0]
		draw_string_outline(face,pos,label,HORIZONTAL_ALIGNMENT_LEFT,r.size.x-52,pt,3,Color("00000080"))
		draw_string(face,pos,label,HORIZONTAL_ALIGNMENT_LEFT,r.size.x-52,pt,Color(WHITE))

