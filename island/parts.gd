extends RefCounted
# Bake adjacent hard-surface pieces into one surface per finish. Positions
# are local to the moving part (tool, rotor, reel, etc.). +Z faces the player.
const ICE="65f2e2"
const SHELL="eee9da"
const DARK="20354a"
const RUBBER="102234"
const STEEL="506c7c"
const AMBER="f9a135"
const SEA="22868c"
var tools:Dictionary={}
var transform:=Transform3D.IDENTITY

func face(points:Array,c:String):
	var glow:=c==ICE or c=="ff7455"
	if not tools.has(glow):
		var builder:=SurfaceTool.new()
		builder.begin(Mesh.PRIMITIVE_TRIANGLES)
		tools[glow]=builder
	var st:SurfaceTool=tools[glow]
	var a:Vector3=transform*points[0]
	var b:Vector3=transform*points[1]
	var d:Vector3=transform*points[2]
	st.set_normal((b-a).cross(d-a).normalized())
	st.set_color(Color(c).srgb_to_linear())
	for i in range(2,points.size()):
		st.add_vertex(a)
		st.add_vertex(transform*points[i])
		st.add_vertex(transform*points[i-1])

func bridge(a:Array,b:Array,c:String,inside:=false):
	for i in a.size():
		if inside:face([a[i],a[i-1],b[i-1],b[i]],c)
		else:face([a[i-1],a[i],b[i],b[i-1]],c)

func box(p:Vector3,d:Vector3,c:String,cut:=.0,tilt:=.0):
	var x:=d.x*.5
	var y:=d.y*.5
	var k:=minf(cut,minf(x,y)*.85)
	var corners:=[Vector2(-x,-y),Vector2(x,-y),Vector2(x,y),Vector2(-x,y)]
	if k>0.:corners=[Vector2(-x+k,-y),Vector2(x-k,-y),Vector2(x,k-y),Vector2(x,y-k),Vector2(x-k,y),Vector2(k-x,y),Vector2(-x,y-k),Vector2(-x,k-y)]
	var back:=[]
	var front:=[]
	var basis:=Basis(Vector3.RIGHT,tilt)
	for v in corners:
		back.append(p+basis*Vector3(v.x,v.y,-d.z*.5))
		front.append(p+basis*Vector3(v.x,v.y,d.z*.5))
	bridge(back,front,c)
	back.reverse()
	face(back,c)
	face(front,c)

func circle(p:Vector3,axis:Vector3,r:float,n:int)->Array:
	var points:=[]
	var u:=axis.cross(Vector3.UP if absf(axis.y)<.94 else Vector3.RIGHT).normalized()*r
	for j in n:points.append(p+u.rotated(axis,TAU*j/n))
	return points

func tube(a:Vector3,b:Vector3,r:float,c:String,end:=-1.,n:=12,hole:=0.):
	var axis:=(b-a).normalized()
	var base:=circle(a,axis,r,n)
	var tip:=circle(b,axis,end if end>0. else r,n)
	bridge(base,tip,c)
	if hole>0.:
		var lower:=circle(a,axis,hole,n)
		var upper:=circle(b,axis,hole,n)
		bridge(lower,upper,c,true)
		bridge(tip,upper,c)
		bridge(lower,base,c)
	else:
		base.reverse()
		face(base,c)
		face(tip,c)

func finish(parent:Node,label:String,held:=false)->MeshInstance3D:
	var result:=MeshInstance3D.new()
	result.name=label
	var mesh:=ArrayMesh.new()
	for glow in tools:
		var st:SurfaceTool=tools[glow]
		var mat:=StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo=true
		mat.roughness=.68
		if glow:mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		if held:mat.disable_receive_shadows=true
		st.set_material(mat)
		st.index()
		st.commit(mesh)
	result.mesh=mesh
	if held:result.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(result)
	tools.clear()
	return result
