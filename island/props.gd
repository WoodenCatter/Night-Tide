extends Node3D

const Relief=preload("res://island/relief.gd")
var land: Relief
var rng:=RandomNumberGenerator.new()
var cabin:=Node3D.new()
var marks:=Node3D.new()
var sea: MeshInstance3D
var paints:={}
const SNOW="f1ecda"
const SUN="ffaf39"
const INK="304658"
const BLUE="54cfcc"

func paint(h:String) -> StandardMaterial3D:
	if not paints.has(h):
		var m:=StandardMaterial3D.new()
		m.albedo_color=Color(h)
		m.roughness=.83
		paints[h]=m
	return paints[h]

func piece(parent:Node, mesh:Mesh, pos:Vector3, tone:String) -> MeshInstance3D:
	var item:=MeshInstance3D.new()
	item.mesh=mesh
	item.position=pos
	item.material_override=paint(tone)
	parent.add_child(item)
	return item

func box(parent:Node,pos:Vector3,size:Vector3,tone:String) -> MeshInstance3D:
	var mesh:= BoxMesh.new()
	mesh.size=size
	return piece(parent,mesh,pos,tone)

func pad() -> void:
	var p:=land.point(land.PORT)
	box(self,p,Vector3(16,.078,16),INK)
	for i in 4:
		for j in 4:
			box(self,p+Vector3(i*4-6,.04,j*4-6),Vector3(3.96,.024,3.96),"75878a")
	for s in [-1,1]:
		for k in [-1,1]:
			box(self,p+Vector3(6.3*s,.059,k*7.45),Vector3(2.5,.01,.19),SUN)
			box(self,p+Vector3(7.45*s,.059,k*6.3),Vector3(.19,.01,2.5),SUN)
			box(self,p+Vector3(7.82*s,.23,7.82*k),Vector3(.25,.5,.25),INK)
			box(self,p+Vector3(7.82*s,.51,7.82*k),Vector3(.25,.09,.25),BLUE)
		box(self,p+Vector3(1.37*s,.059,0),Vector3(.55,.01,4.12),SNOW)
	box(self,p+Vector3(0,.059,0),Vector3(2.7,.01,.54),SNOW)
	var ring:=TorusMesh.new()
	ring.inner_radius=4.26
	ring.outer_radius=4.52
	ring.rings=80
	piece(self,ring,p+Vector3(0,.057,0),SNOW).scale.y=.06
	# A 1.75 m survey staff beside the pad.
	staff(p+Vector3(-7.4,0,-4.3),1.75,BLUE)

const Parts=preload("res://island/parts.gd")

func staff(p:Vector3,h:float,tone:String) -> void:
	var kit:=Parts.new()
	var up:=Vector3.UP
	var lamp:=Parts.ICE if tone==BLUE else "ff7455"
	kit.tube(-up*.13,up*.16,.19,INK,.145,8)
	kit.tube(up*.16,up*.215,.147,tone,.115,8)
	kit.tube(up*.215,up*(h-.26),.078,Parts.STEEL,.052,10)
	for y in [.26,h-.41,h-.32]:
		kit.tube(up*y,up*(y+.053),.084,tone)
	kit.tube(up*(h-.26),up*(h-.17),.107,INK,.137,8)
	kit.tube(up*(h-.17),up*(h+.04),.118,lamp,-1.,8)
	for j in 4:
		var r:=Vector3.RIGHT.rotated(up,j*PI*.5)*.113
		kit.tube(r+up*(h-.18),r+up*(h+.05),.016,INK,-1.,6)
	kit.tube(up*(h+.04),up*(h+.118),.146,SNOW,.099,8)
	kit.tube(up*(h+.118),up*(h+.14),.076,tone,-1.,8)
	kit.finish(marks,"SurveyLight").position=p

func samples() -> void:
	add_child(cabin)
	cabin.name="ReferenceCabin"
	cabin.position=land.point(Vector2(-15,-9),.24)
	cabin.rotation.y=-.49
	var original:=preload("res://art/cove.glb").instantiate()
	for part in original.get_children():
		if part.name in ["Shell","Lounge","Details","Objects","Twins"]:
			var copy:=MeshInstance3D.new()
			copy.mesh=part.mesh
			copy.name=part.name
			if part.name=="Twins":
				add_child(copy)
				copy.position=Vector3(-59,0,9)
			else:
				cabin.add_child(copy)
	original.free()
	var block:=StaticBody3D.new()
	var proxy:=CollisionShape3D.new()
	var shape:=BoxShape3D.new()
	shape.size=Vector3(8,3.6,4)
	proxy.shape=shape
	proxy.position.y=1.55
	block.add_child(proxy)
	cabin.add_child(block)
	for x in [-2,2]:
		var light:=OmniLight3D.new()
		cabin.add_child(light)
		light.position=Vector3(x,2,0)
		light.light_color=Color("ffae67")
		light.omni_range=3.7
		light.light_energy=2.4

func toggle_cabin() -> void:
	cabin.visible=not cabin.visible
	for child in cabin.get_children():
		if child is StaticBody3D:
			child.collision_layer=1 if cabin.visible else 0

func instances(mesh:Mesh, poses:Array[Transform3D],color:String) -> void:
	if poses.is_empty():return
	var group:=MultiMeshInstance3D.new()
	group.multimesh=MultiMesh.new()
	group.multimesh.transform_format=MultiMesh.TRANSFORM_3D
	group.multimesh.mesh=mesh
	group.multimesh.instance_count=poses.size()
	for i in poses.size():group.multimesh.set_instance_transform(i,poses[i])
	if color!="":group.material_override=paint(color)
	add_child(group)

func plant_mesh() -> ArrayMesh:
	var tool:=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(11):
		var t:=i*.1
		var end:=Vector3(cos(t*PI)*.47,.18+.28*sin(t*PI),.13*sin(i*11.))
		var direction:=Vector3(sin(t*PI),-cos(t*PI),.55*cos(i*7.))
		var bend:=end*.61+Vector3.UP*.12
		var l:=bend-direction*.082
		var r:=bend+direction*.082
		for pt in [Vector3.ZERO,l,bend,Vector3.ZERO,bend,r,l,end,bend,r,bend,end]:
			tool.add_vertex(pt)
	tool.generate_normals()
	return tool.commit()

func scatter() -> void:
	var trunks:Array[Transform3D]=[]
	var leaves:Array[Transform3D]=[]
	var fronds:Array[Transform3D]=[]
	var boulders:Array[Transform3D]=[]
	var wisps:Array[Transform3D]=[]
	var gravel:Array[Transform3D]=[]
	var tree_spots:Array[Vector2]=[]
	for i in range(10500):
		var p:=Vector2(rng.randf_range(-60,60),rng.randf_range(-45,45))
		var h:=land.height(p)
		if h< -1.5 or land.flat(p,land.PLOT,Vector2(35,30))<1. or land.flat(p,land.PORT,Vector2(16,16))<1.:continue
		var d:=land.trail(p)
		var angle:=rng.randf_range(-PI,PI)
		var basis:=Basis(Vector3.UP,angle)
		var base:=land.point(p)
		if d<1.6:continue
		if h<1.4:
			if rng.randf()>.33 or (p.y< -28. and absf(p.x+7.)<2.):continue
			var w:=rng.randf_range(.06,.23)
			if (p.x< -39 and p.y< -10) or (p.y< -29) or (p.x>42 and p.y>11):
				w=rng.randf_range(.15,.92)
			# Submerged stones sit in the sediment. Keep the larger silhouettes
			# at the waterline, where the player needs solid bank obstacles.
			if h<-.08:
				var width:=minf(.34,w)
				var slab:=Vector3(width,.15*width,.78*width)
				gravel.append(Transform3D(basis*Basis.from_scale(slab),base-Vector3.UP*width*.08))
				continue
			var sx:=Vector3(w,.68*w,.88*w)
			var xf:=Transform3D(basis*Basis.from_scale(sx),base-Vector3.UP*w*.16)
			if w<.44:gravel.append(xf)
			else:boulders.append(xf)
			continue
		if h>1.6:
			var size:=rng.randf_range(.22,.74)
			wisps.append(Transform3D(basis.scaled(Vector3.ONE*size),base-Vector3.UP*.06))
		var forest:=minf(p.distance_to(Vector2(5,30)),p.distance_to(Vector2(44,-12)))
		var thicket:=minf(p.distance_to(Vector2(-30,-25)),p.distance_to(Vector2(28,30)))
		if h<2.1 or d<2.7 or (forest>12. and thicket>7.7) or rng.randf()>.29:continue
		var ok:=true
		for q in tree_spots:
			if q.distance_squared_to(p)<9.5:
				ok=false
				break
		if not ok:continue
		tree_spots.append(p)
		var height:=rng.randf_range(2.1,5.6)
		var trunk:=basis*Basis(Vector3.FORWARD,.14)
		trunks.append(Transform3D(trunk*Basis.from_scale(Vector3(.052*height,height,.052*height)),base+trunk.y*height*.47))
		var head:=base+trunk.y*height*.945
		leaves.append(Transform3D(basis.scaled(Vector3.ONE*height),head))
		fronds.append(Transform3D((basis*Basis(Vector3.UP,1.52)).scaled(Vector3.ONE*height*.72),head))
	var pebble:=SphereMesh.new()
	pebble.radius=1.
	pebble.height=2.
	pebble.radial_segments=7
	pebble.rings=3
	instances(pebble,gravel,"978579")
	instances(pebble,boulders,"53606b")
	# Trunk dimensions are baked in so the normals aren't distorted by
	# nonuniform instance scaling. Keep the original capsule transforms below.
	var stems:Array[Transform3D]=[]
	for xf in trunks:stems.append(xf.scaled_local(Vector3(1./.052,1.,1./.052)))
	var bark:=Parts.new()
	var prev:Array=[]
	for ring in [[-.5,.074,"795440"],[-.405,.055,"76513e"],[-.28,.047,"946347"],[-.258,.048,"815640"],[-.01,.041,"a27151"],[.012,.041,"85593e"],[.20,.035,"af7f58"],[.218,.035,"906345"],[.414,.026,"b0855d"],[.5,.04,"88734a"]]:
		var row:=bark.circle(Vector3.UP*ring[0],Vector3.UP,ring[1],10)
		for j in row.size():row[j].y+=.008*sin(j*1.88+ring[0]*12.)
		if prev: bark.bridge(prev,row,ring[2])
		prev=row
	bark.face(prev,"756244")
	var wood:=bark.tools[false] as SurfaceTool
	var mat:=StandardMaterial3D.new()
	wood.set_material(mat)
	mat.vertex_color_use_as_albedo=true
	# Thin trunks retain directional lighting and cast onto the ground.
	mat.disable_receive_shadows=true
	instances(wood.commit(),stems,"")
	get_child(-1).name="PalmTrunks"
	var fan:=plant_mesh()
	for c in ["438366","aab751","9da953"]:
		paint(c).cull_mode=BaseMaterial3D.CULL_DISABLED
	instances(fan,leaves,"438366")
	instances(fan,fronds,"aab751")
	instances(fan,wisps,"9da953")
	# Only solid forms block movement. Keep the low shoreline dressing clear.
	var obstacles:=StaticBody3D.new()
	add_child(obstacles)
	for rock in boulders:
		var collider:=CollisionShape3D.new()
		var sphere:=SphereShape3D.new()
		sphere.radius=rock.basis.x.length()*.64
		collider.shape=sphere
		collider.position=rock.origin
		obstacles.add_child(collider)
	for trunk in trunks:
		var collider:=CollisionShape3D.new()
		var capsule:=CapsuleShape3D.new()
		capsule.radius=trunk.basis.x.length()*.76
		capsule.height=trunk.basis.y.length()
		collider.shape=capsule
		collider.transform=trunk.orthonormalized()
		obstacles.add_child(collider)

func build(ground:Relief) -> void:
	land=ground
	rng.seed=22983
	add_child(marks)
	pad()
	for x in [-23.5,11.5]:
		for z in [-15,15]:staff(land.point(Vector2(x,z)),1.08,SUN)
	for p in [Vector2(-42,-15),Vector2(-30,11),Vector2(-9,-28),Vector2(29,-24),Vector2(36,19)]:
		staff(land.point(p),1.56,BLUE)
	samples()
	scatter()
