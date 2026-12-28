extends Node3D

const Relief=preload("res://island/relief.gd")
const Props=preload("res://island/props.gd")
const LOCATIONS=[
	[Vector2(-9,1),61.,"住宅台地","35 × 30 m"],
	[Vector2(24,1),90.,"起降坪","16 × 16 m"],
	[Vector2(-44,-12.8),118.,"西岬钓位","双鳍礁"],
	[Vector2(-31,9),135.,"弧沙湾","浅滩"],
	[Vector2(-7,-28),12.,"北侧潮池","双池"],
	[Vector2(27,-24),119.,"观景山脊","制高点"],
	[Vector2(36,17),-103.,"东侧小湾","林间小径"],
	[Vector2(5,30),73.,"南岸林地","环岛路"]
]
@onready var land: Relief=$Relief
@onready var decor: Props=$Props
@onready var body: CharacterBody3D=$Walker
@onready var eyes: Camera3D=$Walker/Eyes
@onready var chart: Camera3D=$Overview
@onready var overlay: CanvasLayer=$Overlay
var pins:Array[Label]=[]
var readout:Label
var controls:Label
var cursor:Label
var in_map:=false
var guides:=true
var trip:=0.
var distance:=0.
var recording:=false
var proof:=false
var env:=Environment.new()
var water:MeshInstance3D
var sunlight:DirectionalLight3D
var font:=SystemFont.new()

func _ready() -> void:
	land.build()
	decor.build(land)
	lighting()
	var shape:=CapsuleShape3D.new()
	shape.height=1.73
	shape.radius=.29
	var collider:=CollisionShape3D.new()
	collider.shape=shape
	collider.position.y=.88
	body.add_child(collider)
	body.floor_max_angle=deg_to_rad(52.)
	body.floor_snap_length=.38
	body.floor_constant_speed=true
	body.floor_stop_on_slope=true
	setup_ui()
	visit(0)
	proof="--island-proof" in OS.get_cmdline_user_args()
	if proof: capture()
	elif DisplayServer.get_name()!="headless" and not "--demo-test" in OS.get_cmdline_user_args():
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func lighting() -> void:
	env.background_mode=Environment.BG_SKY
	env.sky=Sky.new()
	env.sky.sky_material=ShaderMaterial.new()
	env.sky.sky_material.shader=preload("res://shore/apricot.gdshader")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("c7dcff")
	env.ambient_light_energy=.52
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.tonemap_white=4.5
	env.tonemap_exposure=.8
	env.adjustment_enabled=true
	env.adjustment_saturation=1.13
	env.adjustment_contrast=1.06
	env.ssao_enabled=true
	env.ssao_intensity=2.1
	env.fog_enabled=true
	env.fog_light_color=Color("c4adc3")
	env.fog_density=.0034
	env.fog_sky_affect=0
	env.fog_sun_scatter=0.
	get_world_3d().environment=env
	sunlight=DirectionalLight3D.new()
	add_child(sunlight)
	sunlight.look_at(Vector3(.77,-.65,.69))
	sunlight.light_color=Color("ffca98")
	sunlight.light_energy=1.82
	sunlight.shadow_enabled=true
	sunlight.directional_shadow_max_distance=112.
	sunlight.light_angular_distance=0.
	sunlight.shadow_blur=1.35
	water=MeshInstance3D.new()
	var plane:=PlaneMesh.new()
	plane.size=Vector2(590,590)
	plane.subdivide_depth=590
	plane.subdivide_width=590
	water.mesh=plane
	water.material_override=ShaderMaterial.new()
	water.material_override.shader=preload("res://shore/lagoon.gdshader")
	water.material_override.set_shader_parameter("full_island",true)
	var heightmap:=Image.create_from_data(2*Relief.R+1,2*Relief.H+1,false,Image.FORMAT_RF,land.heights.to_byte_array())
	water.material_override.set_shader_parameter("seafloor",ImageTexture.create_from_image(heightmap))
	water.material_override.set_shader_parameter("bounds",Vector2(heightmap.get_size())*Relief.STEP)
	water.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)

func tag(s:String, size:int, highlight:=false) -> Label:
	var lbl:=Label.new()
	var panel:=StyleBoxFlat.new()
	panel.set_content_margin_all(8)
	panel.content_margin_left=14
	panel.content_margin_right=14
	panel.bg_color=Color("ffd387") if highlight else Color("102638db")
	lbl.add_theme_stylebox_override("normal",panel)
	lbl.add_theme_font_override("font",font)
	lbl.add_theme_font_size_override("font_size",size)
	lbl.add_theme_color_override("font_color",Color("193042") if highlight else Color("f7f4df"))
	lbl.text=s
	lbl.mouse_filter=Control.MOUSE_FILTER_IGNORE
	overlay.add_child(lbl)
	lbl.reset_size()
	return lbl

func setup_ui() -> void:
	font.font_names=PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","Noto Sans CJK SC","PingFang SC"])
	font.font_weight=600
	readout=tag("",17)
	controls=tag("",15)
	for i in LOCATIONS.size():
		var item=LOCATIONS[i]
		var pin:=tag("%d   %s" % [i+1,item[2]],16,i==0)
		pin.mouse_filter=Control.MOUSE_FILTER_STOP
		pin.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
		pin.gui_input.connect(pin_clicked.bind(i))
		pins.append(pin)
	cursor=tag("●",15,true)
	cursor.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
	cursor.add_theme_color_override("font_color",Color("ffdd80"))
	cursor.add_theme_color_override("font_outline_color",Color("123348"))
	cursor.add_theme_constant_override("outline_size",6)
	cursor.reset_size()
	chart.position=Vector3(0,110,55)
	chart.look_at(Vector3.ZERO)
	get_viewport().size_changed.connect(adapt)
	adapt()

func adapt() -> void:
	var size:=get_viewport().get_visible_rect().size
	chart.fov=clampf(rad_to_deg(2.*atan(maxf(.455,.704*size.y/size.x))),44.,103.)

func pin_clicked(event:InputEvent,i:int) -> void:
	if in_map and event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
		visit(i)
		get_viewport().set_input_as_handled()

func show_map(enabled:bool) -> void:
	in_map=enabled
	if enabled: chart.make_current()
	else: eyes.make_current()
	env.fog_enabled=not enabled
	decor.get_node("Twins").visible=not enabled
	water.material_override.set_shader_parameter("overview",enabled)
	land.terrain_material.set_shader_parameter("guides",enabled or guides)
	decor.marks.visible=enabled or guides
	if not proof and DisplayServer.get_name()!="headless" and not "--demo-test" in OS.get_cmdline_user_args():
		Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if enabled else Input.MOUSE_MODE_CAPTURED
	update_ui()

func visit(i:int) -> void:
	var pt=LOCATIONS[i]
	body.position=land.point(pt[0],.17)
	body.velocity=Vector3.ZERO
	eyes.rotation_degrees=Vector3(-23. if i in [2,4] else -9.,pt[1],0.)
	recording=false
	trip=0.
	distance=0.
	show_map(false)

func update_ui() -> void:
	var size:=get_viewport().get_visible_rect().size
	overlay.visible=guides or in_map
	if not overlay.visible:return
	var pos:=Vector2(body.position.x,body.position.z)
	for i in pins.size():
		var pin:=pins[i]
		pin.visible=in_map
		if in_map:
			pin.position=chart.unproject_position(land.point(LOCATIONS[i][0]))-pin.size*.5-Vector2(0,29)
	cursor.visible=in_map
	if in_map:
		cursor.position=chart.unproject_position(body.position)-cursor.size*.5
		readout.text="TWINFIN    /    双鳍岛      120 × 90 m      ↑ 北"
		controls.text="点击地名或按 1 – 8 前往     ·     M  返回原位     ·     B  样板舱"
	else:
		var near:=0
		for i in LOCATIONS.size():
			if pos.distance_to(LOCATIONS[i][0])<pos.distance_to(LOCATIONS[near][0]):near=i
		var place=LOCATIONS[near]
		var meters:=pos.distance_to(place[0])
		var note:String=place[3] if meters<3. else "距标记 %.0f m" % meters
		readout.text="TWINFIN    /    %s     %s     海拔 %.1f m" % [place[2],note,body.position.y]
		if recording or trip>0.:
			readout.text+="     %s %.1f s  ·  %.1f m" % ["计时" if recording else "用时",trip,distance]
		controls.text="M  全岛地图     1 – 8  传送     B  样板舱     T  计时     H  隐藏标记"
	controls.reset_size()
	readout.reset_size()
	controls.position=Vector2((size.x-controls.size.x)*.5,size.y-controls.size.y-20)
	readout.position=Vector2(22,20)

func _unhandled_input(event:InputEvent) -> void:
	if proof:return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode>=KEY_1 and event.keycode<=KEY_8:
			visit(event.keycode-KEY_1)
			return
		match event.keycode:
			KEY_M: show_map(not in_map)
			KEY_R: visit(0)
			KEY_H:
				guides=not guides
				show_map(in_map)
			KEY_ESCAPE:
				if in_map:show_map(false)
				else:Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
			KEY_B:
				var local:=decor.cabin.to_local(body.position)
				if not decor.cabin.visible and absf(local.x)<4.4 and absf(local.z)<2.4:
					visit(0)
				decor.toggle_cabin()
			KEY_T:
				if not in_map:
					recording=not recording
					if recording:
						trip=0.
						distance=0.
			KEY_SPACE:
				if not in_map and body.is_on_floor():body.velocity.y=6.
	if in_map:return
	if event is InputEventMouseButton and event.pressed:Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	if event is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
		eyes.rotation.y-=event.relative.x*.0022
		eyes.rotation.x=clampf(eyes.rotation.x-event.relative.y*.0022,-1.48,1.48)

func _physics_process(delta:float) -> void:
	if in_map:return
	var x:=float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A))
	var z:=float(Input.is_key_pressed(KEY_S))-float(Input.is_key_pressed(KEY_W))
	var v:=Vector3(x,0,z).normalized().rotated(Vector3.UP,eyes.rotation.y)
	v*=6.5 if Input.is_key_pressed(KEY_SHIFT) else 3.8
	body.velocity=Vector3(v.x,body.velocity.y-17.*delta,v.z)
	var last:=body.position
	body.move_and_slide()
	body.position.x=clampf(body.position.x,-65.,65.)
	body.position.z=clampf(body.position.z,-51.,51.)
	if body.position.y<-.72:
		body.position.y=-.72
		body.velocity.y=0.
		var p:=Vector2(body.position.x,body.position.z)
		if land.height(p)<-.73 and land.height(p)<land.height(Vector2(last.x,last.z)):
			body.position.x=last.x
			body.position.z=last.z
	if recording:
		trip+=delta
		distance+=last.distance_to(body.position)

func _process(_delta:float) -> void:
	update_ui()

func capture() -> void:
	for i in [-1,0,1,2,3,4,5,6,7]:
		if i<0:
			for frame in 24:await get_tree().physics_frame
			show_map(true)
		else:visit(i)
		for frame in 24:await get_tree().physics_frame
		await RenderingServer.frame_post_draw
		var path:="res://docs/island-%d.png"%(i+1)
		var result:=get_viewport().get_texture().get_image().save_png(path)
		print(path," ",result," ",body.position," grounded=",body.is_on_floor())
	get_tree().quit()
