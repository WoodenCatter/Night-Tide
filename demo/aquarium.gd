extends RefCounted
const INK="253e52"
const IVORY="fff2d4"
const AMBER="ffad45"
const SEA="65ebe3"
const WATER=preload("res://demo/reef.gdshader")
var stones:=SphereMesh.new()
var bubble:=SphereMesh.new()
var glow:=StandardMaterial3D.new()
var glass:=StandardMaterial3D.new()
var backing:=ShaderMaterial.new()
var plants:Mesh
var streams:=[]

func _init():
	stones.radial_segments=8
	stones.rings=4
	bubble.radial_segments=8
	bubble.rings=4
	glow.albedo_color=Color("eafffd")
	glow.emission_enabled=true
	glow.emission=Color("7efffd")
	glow.emission_energy_multiplier=1.45
	glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color=Color(.48,.94,.96,.092)
	glass.roughness=.16
	backing.shader=WATER
	plants=foliage()

func foliage()->Mesh:
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mat:=StandardMaterial3D.new()
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo=true
	mat.roughness=.67
	surface.set_material(mat)
	for i in 27:
		var side:=1. if i%2 else -1.
		var root:=Vector3((.37+.26*sin(i*2.3))*side,.69,-.23+cos(i*1.9)*.04)
		var h:=.145+.32*(.5+.5*cos(i*4.3))
		var color:=Color(["008478","2fac8c","7fcc6d","36dad1"][i%4]).srgb_to_linear()
		var left:=root
		var right:=root
		for j in range(1,8):
			var t:=j/7.
			var center:=root+Vector3(t*.085*cos(i*2.)+.024*sin(i+t*7.),t*h,.042*sin(i*3.)*t)
			var v:=Vector3(.025,0,.013*sin(i))*sin(t*PI)
			surface.set_color(color.lerp(Color(.54,1.,.28),.49*t*t))
			for p in [left,right,center+v,center+v,center-v,left]:surface.add_vertex(p)
			left=center-v
			right=center+v
	surface.generate_normals()
	return surface.commit()

func build(home,n,it,ghost:bool):
	var decor=home.g.decor
	var paint:String=home.Furnishings.PAINT[it.get("finish",0)]
	home.box(n,Vector3(0,.32,0),Vector3(1.39,.59,.62),INK)
	home.box(n,Vector3(0,.615,0),Vector3(1.46,.075,.69),IVORY)
	home.box(n,Vector3(0,.665,0),Vector3(1.43,.048,.66),INK)
	for sign_x in [-1,1]:
		home.box(n,Vector3(sign_x*.337,.309,.311),Vector3(.66,.482,.044),paint)
		home.box(n,Vector3(sign_x*.13,.466,.341),Vector3(.16,.025,.02),IVORY)
		home.box(n,Vector3(sign_x*.693,1.04,.307),Vector3(.035,.74,.048),INK)
		home.box(n,Vector3(sign_x*.693,1.04,-.30),Vector3(.065,.74,.06),INK)
		home.box(n,Vector3(sign_x*.693,.733,.308),Vector3(.044,.091,.059),AMBER)
	var back=home.box(n,Vector3(0,1.04,-.309),Vector3(1.39,.74,.035),INK)
	back.material_override=backing
	home.box(n,Vector3(0,1.428,0),Vector3(1.46,.064,.69),INK)
	home.box(n,Vector3(0,1.384,0),Vector3(1.387,.022,.641),SEA).material_override=glow
	home.box(n,Vector3(0,.69,0),Vector3(1.38,.038,.62),"edc287")
	for j in 6:home.box(n,Vector3(-.565+j*.046,.171,.337),Vector3(.019,.09,.009),INK)
	for j in 4:
		var lit:bool=j<it.stored.size()
		home.box(n,Vector3(.345+j*.067,.171,.339),Vector3(.044,.034,.009),SEA if lit else "94a8a3")
	if ghost:return
	var pane=home.box(n,Vector3(0,1.033,0),Vector3(1.381,.678,.63),INK)
	pane.material_override=glass
	pane.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	home.box(n,Vector3(0,1.35,.315),Vector3(1.37,.009,.006),SEA)
	var weed:=MeshInstance3D.new()
	weed.mesh=plants
	n.add_child(weed)
	for j in 17:
		var x:=.526*cos(j*2.4)
		var rock=decor.piece(n,stones,Vector3(x,.713,-.11+.26*sin(j*2.8)),["3d6871","709299","e79968","efceac"][j%4])
		rock.scale=Vector3(.093+.094*absf(x),.053+.102*absf(x),.089)
		rock.rotation.z=sin(j)*.42
	for j in 8:
		var bead=decor.piece(n,bubble,Vector3.ZERO,SEA)
		bead.material_override=glow
		bead.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		streams.append([bead,j])
	home.light(n,Vector3(0,1.28,.1),"8bf9ff",.53)
	for i in it.stored.size():
		var fish=home.g.school.model(it.stored[i].kind)
		fish.set_instance_shader_parameter("toxic",it.stored[i].get("toxic",false))
		fish.set_instance_shader_parameter("gilded",it.stored[i].get("gold",false))
		fish.scale=Vector3.ONE*clampf(it.stored[i].cm/101.,.32,.55)
		n.add_child(fish)
		home.tank_fish.append([fish,i,it.stored[i].kind])

func animate(t:float):
	for row in streams:
		var i:int=row[1]
		var u:=fposmod(t*(.31+.04*(i%3))+.128*i,1.)
		row[0].position=Vector3(-.549+.027*cos(t*3.+i)+u*.05,.739+u*.605,.045*sin(t*1.7+i))
		row[0].scale=Vector3.ONE*(.012+.003*(i%4))*sin(PI*u)
