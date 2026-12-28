extends Node3D

const MODEL=preload("res://art/baitcaster.glb")
const GEAR_RATIO:=4.
const OUTLET:=Vector3(0,.03,-.021)
var drum:Node3D
var crank:Node3D
var clutch:MeshInstance3D
var trim:=StandardMaterial3D.new()
var lamp:=StandardMaterial3D.new()
var ring:=StandardMaterial3D.new()
var indicator:=""

func _init():
	position=Vector3(.331,-.118,-.632)
	scale=Vector3.ONE*.81
	var rig:Node3D=MODEL.instantiate()
	add_child(rig)
	drum=rig.get_node("Drum")
	crank=rig.get_node("Crank")
	var enamel:=StandardMaterial3D.new()
	enamel.vertex_color_use_as_albedo=true
	enamel.metallic=.14
	enamel.roughness=.56
	enamel.disable_receive_shadows=true
	trim.disable_receive_shadows=true
	trim.metallic=.23
	trim.roughness=.49
	lamp.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	lamp.albedo_color=Color("365869")
	for part in rig.get_children():
		part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.material_override=enamel
	rig.get_node("Trim").material_override=trim
	rig.get_node("Signal").material_override=lamp
	clutch=rig.get_node("Clutch")
	clutch.material_override=ring
	ring.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	clutch.hide()

func indicate(tone:String,clutch_tone:String):
	if clutch.visible and ring.albedo_color!=Color(clutch_tone):
		ring.albedo_color=Color(clutch_tone)
	if indicator==tone:return
	indicator=tone
	lamp.albedo_color=Color(tone if tone!="" else "365869")

func retrieve(angle:float):
	crank.rotate_x(angle)
	drum.rotate_x(angle*GEAR_RATIO)

func pay_out(angle:float):
	# The one-way clutch keeps the paddles still when line runs out.
	drum.rotate_x(-angle)
