extends Node3D

const SKY = preload("res://shore/apricot.gdshader")
const SEA = preload("res://shore/lagoon.gdshader")
const LEAVES = preload("res://shore/leaf.gdshader")
const SHORE = preload("res://shore/land.gdshader")
const VIEWPOINTS = [
	[Vector3(0,0.48,1.25), -4.35, 0.85],
	[Vector3(-5.65,2.23,-13.35), -16.0, 48.0],
	[Vector3(7.8,3.0,-12.06), 1.0, -24.0],
	[Vector3(1.4,0.23,-1.7), -23.0, 41.0]
]
var diver := CharacterBody3D.new()
var cam := Camera3D.new()
var swimmers: Array[MeshInstance3D] = []
var seconds := 0.0
var capturing := false

func material(shader: Shader) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader
	return m

func _ready() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = material(SKY)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("b7caff")
	env.ambient_light_energy = 0.43
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 4.5
	env.tonemap_exposure = .76
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.16
	env.adjustment_contrast = 1.075
	env.glow_enabled = true
	env.glow_intensity = 0.29
	env.glow_bloom = 0.06
	env.ssao_enabled = true
	env.ssao_radius = 1.2
	env.ssao_intensity = 2.5
	env.fog_enabled = true
	env.fog_density = 0.0048
	env.fog_light_color = Color("bd8baf")
	env.fog_sky_affect = 0.0
	env.fog_sun_scatter = 0.0
	get_world_3d().environment = env
	var sun := DirectionalLight3D.new()
	add_child(sun)
	sun.look_at(Vector3(0.93,-0.41,0.48))
	sun.light_color = Color("ffae74")
	sun.light_energy = 1.79
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 74.0
	sun.shadow_bias = 0.055
	sun.light_angular_distance = 1.5
	for part in $Bay.get_children():
		if part is MeshInstance3D:
			match part.name:
				"Littoral":
					# WalkSurface-colonly is imported as the ground collider.
					part.material_override = material(SHORE)
				"Grass","Fans":
					part.material_override = material(LEAVES)
					part.material_override.set_shader_parameter("grass",part.name=="Grass")
				"Basalt","Shingle":
					part.material_override = material(preload("res://shore/basalt.gdshader"))
					if part.name == "Basalt":
						part.create_trimesh_collision()
				"Shell","Jetty","Sunchair","Lounge","Trunks":
					part.create_trimesh_collision()
				"Minnow":
					for i in range(11):
						var fish := MeshInstance3D.new()
						fish.mesh = part.mesh
						add_child(fish)
						swimmers.append(fish)
					part.hide()
	var sea := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(450,450)
	plane.subdivide_depth = 500
	plane.subdivide_width = 500
	sea.mesh = plane
	sea.material_override = material(SEA)
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sea)
	for x in [-2.,2.]:
		var pane := MeshInstance3D.new()
		var glass := StandardMaterial3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(3.29,2.78)
		glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		glass.albedo_color = Color(.69,.79,.98,.086)
		glass.roughness = .17
		glass.cull_mode = BaseMaterial3D.CULL_DISABLED
		pane.mesh = quad
		pane.material_override = glass
		pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		$Bay/Shell.add_child(pane)
		pane.position = Vector3(x,1.62,1.98)
		var window := StaticBody3D.new()
		var frame := CollisionShape3D.new()
		var panel := BoxShape3D.new()
		panel.size = Vector3(3.31,2.8,.045)
		frame.shape = panel
		window.add_child(frame)
		pane.add_child(window)
	for x in [-2.53,-0.9,1.92]:
		var light := OmniLight3D.new()
		$Bay/Shell.add_child(light)
		light.position = Vector3(x,2.13,0.38)
		light.light_color = Color("ff923b")
		light.light_energy = 1.73
		light.omni_range = 3.85
	var blue := OmniLight3D.new()
	$Bay/Shell.add_child(blue)
	blue.position = Vector3(2,1.81,1.03)
	blue.light_color = Color("22caff")
	blue.light_energy = 1.15
	blue.omni_range = 1.7
	add_child(diver)
	var collider := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.height = 1.73
	shape.radius = .29
	collider.shape = shape
	collider.position.y = .88
	diver.add_child(collider)
	diver.floor_max_angle = deg_to_rad(54.)
	diver.floor_snap_length = .42
	diver.floor_constant_speed = true
	diver.add_child(cam)
	cam.position.y = 1.62
	cam.fov = 59
	cam.far = 410
	cam.near = .046
	cam.current = true
	go(0)
	capturing = "--proof" in OS.get_cmdline_user_args()
	if capturing:
		proof()
	elif DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func go(i: int) -> void:
	diver.position = VIEWPOINTS[i][0]
	diver.velocity = Vector3.ZERO
	cam.rotation_degrees = Vector3(VIEWPOINTS[i][1], VIEWPOINTS[i][2],0)

func _unhandled_input(event: InputEvent) -> void:
	if capturing: return
	if event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		cam.rotation.y -= event.relative.x*.0022
		cam.rotation.x = clampf(cam.rotation.x-event.relative.y*.0022,-1.48,1.48)
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ESCAPE: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			KEY_1,KEY_2,KEY_3,KEY_4: go(event.keycode-KEY_1)
			KEY_R: go(0)
			KEY_SPACE:
				if diver.is_on_floor(): diver.velocity.y = 6.0

func _physics_process(delta: float) -> void:
	var x := float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A))
	var z := float(Input.is_key_pressed(KEY_S))-float(Input.is_key_pressed(KEY_W))
	var v := Vector3(x,0,z).normalized().rotated(Vector3.UP,cam.rotation.y)
	v *= 6.5 if Input.is_key_pressed(KEY_SHIFT) else 3.8
	diver.velocity = Vector3(v.x,diver.velocity.y-17.*delta,v.z)
	diver.move_and_slide()
	# Keep the viewer wading inside the study area.
	diver.position.x = clampf(diver.position.x,-10.,21.)
	diver.position.z = clampf(diver.position.z,-30.,10.)
	if diver.position.y < -.72:
		diver.position.y = -.72
		diver.velocity.y = 0.

func _process(delta: float) -> void:
	seconds += delta
	for i in range(swimmers.size()):
		var a := .215*seconds+.69+i*.25+.12*sin(i*3.6)
		var bank := 0 if i<4 else 1
		var pos := Vector3(-2.73+cos(a)*1.65+sin(i*4.4)*.57,-.23-.053*sin(2.*a),-3.18-.73*i+sin(a)*.57)
		pos+=bank*Vector3(-4,-.24,-4.1)
		swimmers[i].position = pos
		swimmers[i].scale = Vector3(1.2,.9,.96)*(.95+.13*cos(i*1.78))
		swimmers[i].rotation.y = atan2(cos(a)*.57,sin(a)*1.52)+sin(a*21.)*.084

func proof() -> void:
	for i in range(VIEWPOINTS.size()):
		go(i)
		for frame in range(24):
			await get_tree().physics_frame
		await RenderingServer.frame_post_draw
		var path := "res://docs/twinfin-view%d.png" % (i+1)
		var result := get_viewport().get_texture().get_image().save_png(path)
		print(path," ",result," feet=",diver.position," ground=",diver.is_on_floor())
	get_tree().quit()

