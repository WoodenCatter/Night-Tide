extends Control

const INK:="0a2130"
const CREAM:="fff5df"
const SOFT:="b8d4dc"
const MINT:="72e5ca"
const GOLD:="ffcb80"
const RED:="ffa490"
const BASE:=Vector2(1440,810)
var canvas:=Control.new()
var shade:=ColorRect.new()
var face:=SystemFont.new()

func setup():
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	face.font_names=PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","Noto Sans CJK SC","PingFang SC"])
	face.font_weight=600
	theme=Theme.new()
	theme.default_font=face
	theme.default_font_size=18
	var backdrop:=picture(self,preload("res://art/twinfin-dusk.png"),Rect2())
	backdrop.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var fade:=GradientTexture2D.new()
	fade.gradient=Gradient.new()
	fade.gradient.offsets=PackedFloat32Array([0.,.28,.7,1.])
	fade.gradient.colors=PackedColorArray([Color("031a2bdc"),Color("08253999"),Color("0927360c"),Color("09273600")])
	var veil:=picture(self,fade,Rect2())
	veil.stretch_mode=TextureRect.STRETCH_SCALE
	veil.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(shade)
	shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(canvas)
	canvas.size=BASE
	resized.connect(fit)
	fit()

func fit():
	canvas.scale=Vector2.ONE*minf(size.x/BASE.x,size.y/BASE.y)
	canvas.position=((size-BASE*canvas.scale)*.5).round()

func place(parent:Control,node:Control,area:Rect2):
	parent.add_child(node)
	node.position=area.position
	node.size=area.size

func picture(parent:Control,texture:Texture2D,area:Rect2)->TextureRect:
	var node:=TextureRect.new()
	node.texture=texture
	node.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	node.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	node.mouse_filter=MOUSE_FILTER_IGNORE
	place(parent,node,area)
	return node

func fill(parent:Control,area:Rect2,tint:String):
	var node:=ColorRect.new()
	node.color=Color(tint)
	node.mouse_filter=MOUSE_FILTER_IGNORE
	place(parent,node,area)

func caption(parent:Control,value:String,area:Rect2,pt:=18,tint:=CREAM,align:=HORIZONTAL_ALIGNMENT_LEFT)->Label:
	var label:=Label.new()
	label.text=value
	label.add_theme_font_size_override("font_size",pt)
	label.add_theme_color_override("font_color",Color(tint))
	label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	label.horizontal_alignment=align
	label.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	label.mouse_filter=MOUSE_FILTER_IGNORE
	place(parent,label,area)
	return label

func box(tint:String,edge:="",width:=2)->StyleBoxFlat:
	var style:=StyleBoxFlat.new()
	style.bg_color=Color(tint)
	if edge!="":
		style.border_color=Color(edge)
		style.set_border_width_all(width)
	return style

func action(parent:Control,value:String,area:Rect2,callback:Callable,kind:="",pt:=18)->Button:
	var b:=Button.new()
	b.text=value
	b.add_theme_font_size_override("font_size",pt)
	var colors:=["24495e","32657a","193c50",CREAM]
	match kind:
		"hot":colors=[MINT,"a6f6dc","4cc3b1",INK]
		"danger":colors=["583944","84434a","673345",RED]
		"glass":colors=["092335bf","255268f5","153e54",CREAM]
		"row":colors=["16374a","285268","204254",CREAM]
	for i in 3:
		var key:String=["normal","hover","pressed"][i]
		b.add_theme_stylebox_override(key,box(colors[i]))
		b.add_theme_color_override("font_color" if i==0 else "font_"+key+"_color",Color(colors[3]))
	b.add_theme_color_override("font_focus_color",Color(colors[3]))
	b.add_theme_color_override("font_disabled_color",Color("a6bbbe"))
	b.add_theme_stylebox_override("disabled",box("102a3c88"))
	b.add_theme_stylebox_override("focus",box("00000000",GOLD))
	if callback.is_valid():
		b.mouse_default_cursor_shape=CURSOR_POINTING_HAND
		b.pressed.connect(callback)
	else:b.disabled=true
	place(parent,b,area)
	return b

func input(parent:Control,value:String,area:Rect2,limit:int)->LineEdit:
	var edit:=LineEdit.new()
	edit.max_length=limit
	edit.text=value
	edit.select_all_on_focus=true
	edit.clear_button_enabled=true
	var style:=box("081f2d","416274",1)
	style.content_margin_left=16
	style.content_margin_right=12
	edit.add_theme_stylebox_override("normal",style)
	edit.add_theme_stylebox_override("focus",box("00000000",MINT))
	edit.add_theme_color_override("font_color",Color(CREAM))
	edit.add_theme_color_override("caret_color",Color(MINT))
	edit.add_theme_font_size_override("font_size",21)
	place(parent,edit,area)
	return edit

func clear_page(home:=false):
	for child in canvas.get_children():
		canvas.remove_child(child)
		child.queue_free()
	shade.color=Color("051a2b00" if home else "061a2baa")

func header(title:String,back:Callable):
	clear_page()
	fill(canvas,Rect2(160,86,6,43),MINT)
	caption(canvas,title,Rect2(186,79,400,55),36)
	action(canvas,"返回    Esc",Rect2(1140,83,140,48),back,"glass")

# The orbit and two waves echo the ringed planet above Twinfin.
func crest():
	var mark:=Control.new()
	place(canvas,mark,Rect2(112,139,105,104))
	mark.draw.connect(func():
		var c:=Vector2(52,44)
		mark.draw_arc(c,36,-PI*1.12,.38,60,Color(CREAM),5,true)
		mark.draw_circle(c+Vector2(14,-11),6,Color(GOLD))
		for i in 2:
			var points:=PackedVector2Array()
			for j in 81:
				points.append(Vector2(12+j,62+i*15+5*sin(j*TAU/64.)))
			mark.draw_polyline(points,Color(MINT),5,true)
		mark.draw_line(Vector2(1,55),Vector2(102,23),Color(CREAM),5,true)
	)
