extends RefCounted

# Static habitats use one mesh each. All the moving food in one shoal shares
# one instanced mesh and follows the same clock as the feeding fish.
const Eco=preload("res://demo/ecology.gd")
const COLOR_SHADER=preload("res://demo/forage.gdshader")
var beds:=[]
var clouds:=[]
var grazers:=[]
var rng:=RandomNumberGenerator.new()

func point(st:SurfaceTool,p:Vector3,c:Color,h:=0.):
	st.set_color(c)
	st.set_uv(Vector2(0.,h))
	st.add_vertex(p)

func finish(st:SurfaceTool,grass:=false)->ArrayMesh:
	st.generate_normals()
	var mat:=ShaderMaterial.new()
	mat.shader=COLOR_SHADER
	mat.set_shader_parameter("fronds",grass)
	st.set_material(mat)
	return st.commit()

func cushion(st:SurfaceTool,p:Vector3,s:Vector3,c:Color):
	for i in 7:
		var a:=TAU*i/7.
		var b:=TAU*(i+1)/7.
		var left:=Vector3(cos(a),0,sin(a))*s
		var right:=Vector3(cos(b),0,sin(b))*s
		for dir in [-1.,1.]:
			point(st,p+left,c)
			point(st,p+right,c)
			point(st,p+Vector3.UP*s.y*dir,c.lerp(Color.WHITE,.22 if dir>0 else .03))

func bed(rod,center:Vector2,red:bool,shells:bool):
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var root:=Color("086657").srgb_to_linear()
	var tip:=Color("a9f461").srgb_to_linear()
	if Eco.gull(center):
		root=Color("523484").srgb_to_linear()
		tip=Color("fe93f0").srgb_to_linear()
	elif Eco.Regions.local_port(center)==Eco.Regions.GLASS:
		root=Color("147880").srgb_to_linear()
		tip=Color("cbfff0").srgb_to_linear()
	elif Eco.Regions.local_port(center)==Eco.Regions.YARD:
		root=Color("763928").srgb_to_linear()
		tip=Color("fdb544").srgb_to_linear()
	for j in (19 if shells else 22):
		# Uneven ribbons along the bottom, with gaps between the clumps.
		var along:=rng.randf_range(-2.45,2.45)
		var cross_offset:=sin(along*1.85)*.59+rng.randf_range(-.51,.51)
		var q:=center+(Vector2(cross_offset,along) if shells else Vector2(along,cross_offset))
		var y:float=rod.g.land.height(q)
		if y>-.14:continue
		var base:=Vector3(q.x,y,q.y)
		if shells:
			for k in rng.randi_range(1,4):
				var at:=base+Vector3(rng.randf_range(-.16,.16),0,rng.randf_range(-.19,.19))
				at.y=rod.g.land.height(Vector2(at.x,at.z))+.018
				var shell:=Color(["b6829a","edbd8c","488caa"][k%3]).srgb_to_linear()
				cushion(st,at,Vector3(.109,.079,.072),shell)
				cushion(st,at+Vector3.UP*.021,Vector3(.092,.053,.082),shell.lightened(.25))
			continue
		cushion(st,base,Vector3(.146,.065,.145),root)
		for blade in rng.randi_range(4,8):
			var d:=Vector3(cos(blade*2.4),0,sin(blade*2.4))
			var w:=d.cross(Vector3.UP)*rng.randf_range(.027,.061)
			var height:=minf(.43,-y+.035)*rng.randf_range(.55,1.)
			var prev:=base+d*.064
			var prev_w:=w*.48
			var leaf:=tip.lerp(root,rng.randf_range(0.,.41))
			for step in range(1,5):
				var u:=step*.25
				var next:=base+d*(.065+.19*u*u)+Vector3.UP*height*u
				var next_w:=w*(.06+.94*sin(PI*pow(u,1.35)))
				var low:=root.lerp(leaf,u-.25)
				var high:=root.lerp(leaf,u)
				if red and (j+blade*3)%7<3 and step>=3:
					var film:=Color("ee683e").srgb_to_linear()
					if step==4:low=low.lerp(film,.54)
					high=high.lerp(film,.54 if step==3 else .96)
				point(st,prev-prev_w,low,u-.25)
				point(st,prev+prev_w,low,u-.25)
				point(st,next-next_w,high,u)
				point(st,next-next_w,high,u)
				point(st,prev+prev_w,low,u-.25)
				point(st,next+next_w,high,u)
				prev=next
				prev_w=next_w
	var node:=MeshInstance3D.new()
	node.mesh=finish(st,not shells)
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rod.add_child(node)
	beds.append(node)

func morsel(kind:int)->Mesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	match kind:
		Eco.LANTERN,Eco.RIBBON,Eco.ORBIT,Eco.GLASSWING:
			# Segmented, curled body with a bright head and paired tail fins.
			for i in 6:
				var t:=i*.2
				cushion(st,Vector3(.173*t,.05*sin(PI*t),0),Vector3(.037,.029,.026)*(1.2-.66*t),Color(.97,.27+.102*i,.42))
			for d in [-1,1]:
				cushion(st,Vector3(.19,0.,.018*d),Vector3(.026,.01,.021),Color(.22,1.,.88))
				cushion(st,Vector3(-.012,.009,.026*d),Vector3.ONE*.009,Color(.02,.05,.1))
		Eco.GLAZE,Eco.ANCHOR:
			cushion(st,Vector3.ZERO,Vector3(.079,.026,.018),Color(.29,.81,.92))
			for side in [-1.,1.]:
				cushion(st,Vector3(.074,.014*side,0),Vector3(.026,.014,.008),Color(.96,.87,.41))
				cushion(st,Vector3(-.049,.006,.013*side),Vector3.ONE*.006,Color(.009,.028,.053))
		Eco.SHINGLE:cushion(st,Vector3.ZERO,Vector3.ONE*.023,Color(.96,.79,.51))
		Eco.WALTZ:
			cushion(st,Vector3.ZERO,Vector3(.013,.026,.016),Color(.2,.73,.71))
			for side in [-1.,1.]:cushion(st,Vector3(.009*side,.021,0),Vector3.ONE*.014,Color(.77,1.,.93))
		Eco.PEBBLE,Eco.FAN:cushion(st,Vector3.ZERO,Vector3.ONE*.022,Color(.54,.89,1.))
		_:cushion(st,Vector3.ZERO,Vector3(.026,.017,.017),Color(1.,.76,.18))
	return finish(st)

func setup(rod,patches:Array):
	rng.seed=70413
	bed(rod,Eco.WEST,false,false)
	bed(rod,Eco.EAST,true,false)
	bed(rod,Vector2(-36.,6.3),false,true)
	var meshes:={}
	for p in patches:
		if p.kind in [Eco.CROWN,Eco.MIRROR,Eco.RIVET]:
			bed(rod,p.center,false,false)
			grazers.append([beds.back(),p])
			continue
		if p.kind==Eco.KELP:
			grazers.append([beds[1 if Eco.red_pool(p.center) else 0],p])
			continue
		if not meshes.has(p.kind):meshes[p.kind]=morsel(p.kind)
		var node:=MultiMeshInstance3D.new()
		var swarm:=MultiMesh.new()
		swarm.transform_format=MultiMesh.TRANSFORM_3D
		swarm.mesh=meshes[p.kind]
		swarm.instance_count=4 if p.kind in [Eco.LANTERN,Eco.RIBBON,Eco.ORBIT,Eco.GLASSWING] else 12
		if p.kind in [Eco.GLAZE,Eco.ANCHOR]:swarm.instance_count=5
		node.multimesh=swarm
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rod.add_child(node)
		clouds.append([node,p])

func update(time:float):
	for node in beds:node.set_instance_shader_parameter("tide",time)
	for pair in grazers:
		var patch=pair[1]
		var lead:Vector3=patch.fish[0].position
		pair[0].set_instance_shader_parameter("grazer",Vector3(lead.x,lead.z,patch.approach if patch.fish[0].visible else 0.))
	for entry in clouds:
		var node:MultiMeshInstance3D=entry[0]
		var p=entry[1]
		node.visible=p.food_visible
		if p.kind in [Eco.GLAZE,Eco.ANCHOR,Eco.SHINGLE] and not p.fish[0].visible:node.hide()
		if not node.visible:continue
		var m:=node.multimesh
		var shrimp:bool=p.kind in [Eco.LANTERN,Eco.RIBBON,Eco.ORBIT,Eco.GLASSWING]
		node.set_instance_shader_parameter("glow",.48+.32*sin(time*3.1+p.id) if shrimp else .21)
		for i in m.instance_count:
			var t:float=time+i*7.3+p.id*4.7
			var u:=fposmod(time*.48+i*.117,1.)
			var d:=Vector2(.45*sin(t*.61)+.23*cos(t*1.3),1.54*cos(t*.32)+.26*sin(t*.87))
			var y:float=-.18-.10*sin(t*1.83)
			var b:=Basis.IDENTITY
			if p.kind in [Eco.PEBBLE,Eco.FAN]:
				d=Vector2((i%3)-1,cos(i%3))*.48+Vector2(sin(t*3.),cos(t))*.08
				y=-.48+.58*u
				b=b.scaled(Vector3.ONE*.56*sin(u*PI))
			elif p.kind==Eco.SHINGLE:
				var lead:Vector3=p.fish[0].position
				d=Vector2(lead.x,lead.z)-p.center+Vector2(cos(t),sin(t*2.))*(.06+.3*u)
				y=lead.y+.34*u
				b=b.scaled(Vector3.ONE*sin(u*PI)*maxf(.0,sin(time*2.15+p.residents[0].seed_angle)))
			elif p.kind in [Eco.GLAZE,Eco.ANCHOR]:
				var lead:Vector3=p.fish[0].position
				d=Vector2(cos(t*.49),sin(t*.57)*.47)
				var away:Vector2=p.center+d-Vector2(lead.x,lead.z)
				var fright:=1.-smoothstep(.2,1.54,away.length())
				d+=away.normalized()*fright*.83
				b=b.rotated(Vector3.UP,atan2(away.y,-away.x)).scaled(Vector3.ONE*.76)
				y-=.075*i
			elif p.kind==Eco.WALTZ:
				d=Vector2(.57*cos(t*.91),.35*sin(t*.91))*(1.-.65*u)
				b=b.scaled(Vector3.ONE*sin(PI*u))
			elif shrimp:
				d.y+=.21*sin(2.*t)
				b=b.rotated(Vector3.UP,.57*sin(t*2.)+i).scaled(Vector3.ONE*.61)
				y-=.16*(1.+sin(t*1.31))
			else:b=b.scaled(Vector3.ONE*.66)
			var pos:=Vector3(p.center.x+d.x,y,p.center.y+d.y)
			m.set_instance_transform(i,Transform3D(b,pos))
