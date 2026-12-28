extends "res://island/shore_base.gd"

const CENTER:=Regions.GULL_CENTER
const CHALK:="e8dcc3"
const RUST:="cf5c39"
const RECEIVER=preload("res://art/gull_receiver.glb")
var beacon:=Node3D.new()
var beam:=Node3D.new()
var eyepiece:=Vector3.ZERO
var receiver:Node3D
var wheel:MeshInstance3D
var return_signal:MeshInstance3D

func set_alignment(notches:int):
	# Change just this instance, never the GLB's shared emissive material.
	wheel.rotation.z=deg_to_rad(-9.*notches)
	return_signal.material_override=receiver.get_node("Reference").mesh.surface_get_material(0) if notches==0 else null

func ground_at(p:Vector2)->float:
	return altitude(p)

static func altitude(p:Vector2)->float:
	var q:=p-CENTER
	var radius:=(q*Vector2(.88,1.)).length()
	var edge:=23.+1.45*sin(q.x*.33)+1.9*sin(q.y*.37)+.75*cos(q.x*.5+q.y*.41)
	var h:=clampf((edge-radius)*.41,-6.,2.4)
	h+=5.2*(1.-smoothstep(0.,16.,q.distance_to(Vector2(2,5))))
	h+=.21*sin(q.x*.56)*sin(q.y*.6)
	return h

func terrain():
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z in range(-80,81):
		for x in range(-80,81):
			var q:=Vector2(x,z)*.5
			var h:=altitude(CENTER+q)
			var tint:=Color("24324d").lerp(Color("635379"),smoothstep(.32,2.,h))
			tint=tint.lerp(Color("ce9480"),1.-smoothstep(.15,1.45,h))
			var path:=absf(q.x-1.25*sin(q.y*.26))
			if q.y<4.:tint=tint.lerp(Color("edb686"),.82*(1.-smoothstep(1.,2.,path)))
			var light:=.89+.05*sin(x*.63+z*.24)+.04*cos(z*.64)
			st.set_color((tint*light).srgb_to_linear())
			st.add_vertex(Vector3(q.x,h,q.y))
			if x> -80 and z> -80:
				var k:=(z+80)*161+x+80
				for j in [k-162,k-161,k,k-162,k,k-1]:st.add_index(j)
	st.generate_normals()
	var ground:=MeshInstance3D.new()
	ground.mesh=st.commit()
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	ground.material_override=mat
	add_child(ground)
	ground.create_trimesh_collision()

func lighthouse(parts):
	var foot:=Vector3(2,altitude(CENTER+Vector2(2,5))-.6,5)
	solid(foot+Vector3.UP*9.,Vector3(4.2,18.,4.2))
	for section in [[0.,1.2,3.65,3.48,INK],[1.2,2.,3.35,3.12,RUST],[2.,7.,3.12,2.72,CHALK],[7.,10.,2.72,2.48,RUST],[10.,15.,2.48,2.08,CHALK],[15.,18.,2.08,1.84,RUST],[18.,19.,1.84,3.12,INK],[19.,19.34,3.12,3.12,GOLD],[19.34,19.7,2.14,2.14,INK],[19.7,22.6,1.76,1.76,"185166"],[22.6,22.96,2.6,2.6,INK],[22.96,24.8,2.64,.25,RUST],[24.8,26.,.16,.08,Parts.ICE]]:
		parts.tube(foot+Vector3.UP*section[0],foot+Vector3.UP*section[1],section[2],section[4],section[3],20)
	for i in 16:
		var n:=Vector3.FORWARD.rotated(Vector3.UP,TAU*i/16.)
		var at:Vector3=foot+n*2.9+Vector3.UP*19.3
		parts.tube(at,at+Vector3.UP*1.08,.055,INK)
		parts.tube(at+Vector3.UP,foot+n.rotated(Vector3.UP,TAU/16.)*2.9+Vector3.UP*20.3,.05,CHALK)
		parts.tube(foot+n*1.77+Vector3.UP*19.5,foot+n*1.77+Vector3.UP*22.62,.082,INK)
	parts.box(foot+Vector3(0,2.,-3.13),Vector3(1.55,3.45,.26),INK,.14)
	# The north service hatch faces the path from the landing.
	var panel:=foot+Vector3(0,1.58,-3.54)
	# Keep the rear face fixed against the tower. The forward limit follows
	# the knee rail so the player's camera cannot pass through the lenses.
	const BACK:=1.535
	const GUARD:=.805
	solid(panel+Vector3(0,-.28,(BACK-GUARD)*.5),Vector3(1.42,2.56,BACK+GUARD))
	eyepiece=panel+Vector3(0,.09,-.47)
	receiver=RECEIVER.instantiate()
	add_child(receiver)
	receiver.position=panel
	receiver.rotation.y=PI
	wheel=receiver.get_node("FocusWheel")
	return_signal=receiver.get_node("ReturnSignal")
	# Only the two signal channels use the imported emissive shaders.
	var enamel:=StandardMaterial3D.new()
	enamel.vertex_color_use_as_albedo=true
	enamel.metallic=.12
	enamel.roughness=.46
	for part in ["Housing","FocusWheel","TwinOptics"]:
		receiver.get_node(part).material_override=enamel
	for mesh in receiver.get_children():
		mesh.visibility_range_end=48.
		mesh.visibility_range_end_margin=3.
	for y in [5.,11.6,16.]:
		parts.box(foot+Vector3(0,y,-3.28+y*.08),Vector3(.56,1.29,.2),INK,.06)
		parts.box(foot+Vector3(0,y,-3.4+y*.08),Vector3(.37,1.,.09),Parts.ICE)
	add_child(beacon)
	beacon.position=foot+Vector3.UP*21.
	beacon.add_child(beam)
	for halo in [false,true]:
		var shaft:=MeshInstance3D.new()
		shaft.mesh=QuadMesh.new()
		var glass:=ShaderMaterial.new()
		glass.shader=preload("res://island/beacon.gdshader")
		glass.set_shader_parameter("halo",halo)
		shaft.material_override=glass
		shaft.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shaft.extra_cull_margin=54.
		beam.add_child(shaft)
	var optic=Parts.new()
	for sign_z in [-1.,1.]:
		optic.tube(Vector3(0,0,sign_z*1.7),Vector3(0,0,sign_z*1.93),.94,Parts.ICE)
	optic.finish(beacon,"Lenses")
	light(foot+Vector3(0,4,-5),GOLD,10.)

func grove(parts,p:Vector3,h:float):
	var head:=p+Vector3(.23*h,h,0)
	parts.tube(p,head,.115*h,"412f56",.044*h,7)
	for j in 4:
		var at:=head+Vector3(.29*h,0,0).rotated(Vector3.UP,j*2.38)-Vector3.UP*h*.13*j
		parts.tube(head-Vector3.UP*h*(.32+.13*j),at,.145,"713c73",.08,6)
		var r:float=h*(.52-.081*j)
		parts.tube(at,at+Vector3.UP*r*.3,.11,"ef8ea2",r,11)
		parts.tube(at+Vector3.UP*r*.3,at+Vector3.UP*r*.36,r,Parts.ICE,r*.98,11)
		parts.tube(at+Vector3.UP*r*.36,at+Vector3.UP*r*.67,r,"c64b86",.18*r,11)
		for k in 4:
			var strand:=at+Vector3(r*.82,.28*r,0).rotated(Vector3.UP,k*1.7)
			parts.tube(strand,strand-Vector3.UP*(.29+.08*k),.018,Parts.ICE,.009,4)
	if h>4.:light(head-Vector3.UP*2.4,"fa7cca",6.)

func build():
	position=Vector3(CENTER.x,0,CENTER.y)
	rng.seed=4827
	terrain()
	pier(0)
	pier(1)
	var parts:=Parts.new()
	lighthouse(parts)
	# Wind-cut columns leave an open approach to the light and two fishing beaches.
	for side in [-1.,1.]:
		for i in 36:
			var x:float=side*rng.randf_range(10.,19.)
			var z:=rng.randf_range(-9.,15.)
			var p:=Vector3(x,altitude(CENTER+Vector2(x,z))-.65,z)
			var h:=rng.randf_range(1.6,4.9)+maxf(0.,1.-Vector2(absf(x)-14.,z+3.).length()/7.)*(16. if side<0 else 9.)
			var r:=rng.randf_range(.86,1.83)
			parts.tube(p,p+Vector3.UP*h,r,["312f50","3c405f","404467","202a44"][i%4],r*.84,6)
			parts.tube(p+Vector3.UP*h,p+Vector3.UP*(h+.16),r*.84,"99759c",r*.78,6)
			solid(p+Vector3.UP*h*.5,Vector3(r*1.37,h,r*1.37))
		for i in 7:
			var q:=Vector2(side*rng.randf_range(4.,10.),rng.randf_range(-14.,11.))
			grove(parts,Vector3(q.x,altitude(CENTER+q)-.15,q.y),rng.randf_range(2.5,5.8))
	for i in 290:
		var q:=Vector2(rng.randf_range(-24.,24.),rng.randf_range(-21.,22.))
		var y:=altitude(CENTER+q)
		if y<.2 or absf(q.x)<2.4:continue
		var p:=Vector3(q.x,y-.13,q.y)
		for j in 3:
			var end:=p+Vector3(.27*(j-1),rng.randf_range(.27,.85),rng.randf_range(-.2,.2))
			parts.tube(p,end,.105,"5d497f",.075,5)
			parts.tube(end,end+Vector3.UP*.16,.08,Parts.ICE if i%4==0 else "ed8ba4",.018,5)
	parts.finish(self,"Basalt")
	finish_routes()
