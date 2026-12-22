extends RefCounted

# Six quiet minutes between two Echofin feeding periods. The sail comes
# from deep water, banks across the reef and sounds before the next bite.
const TRAIL=preload("res://demo/stormsail.gdshader")
const START:=2.
const DURATION:=7.
const SHOREWARD:=Vector2(2.65,-.05)
var fish:MeshInstance3D
var wake:MeshInstance3D
var phase:=-1.
var drive:=0.
var rush:=false
var scattering:=0.

func path(u:float)->Vector2:
	return Vector2(-61,4).bezier_interpolate(Vector2(-55,-8),Vector2(-46,-8.4),Vector2(-42,6),u)

func tangent(u:float)->Vector2:
	return (path(u+.001)-path(u-.001)).normalized()

func setup(rod):
	fish=rod.model(rod.shoal.STORMSAIL)
	fish.scale=Vector3.ONE*4.25
	rod.add_child(fish)
	# One strip follows the entire arc. Its UVs encode time on the path
	# and distance from the centreline so old foam stays behind the tail.
	var strip:=SurfaceTool.new()
	strip.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for j in 97:
		var u:=j/96.
		for side in [-1.,1.]:
			var q:Vector2=path(u)+tangent(u).orthogonal()*side*2.
			strip.set_uv(Vector2(u*DURATION,side*2.))
			strip.add_vertex(Vector3(q.x,.062,q.y))
	wake=MeshInstance3D.new()
	wake.mesh=strip.commit()
	var mat:=ShaderMaterial.new()
	mat.shader=TRAIL
	mat.render_priority=1
	wake.material_override=mat
	wake.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rod.add_child(wake)

func update(rod,t:float):
	var g=rod.g
	# The world clock is saved, pauses in menus and advances while asleep.
	phase=fposmod(g.minute(),60.)-START if g.s.taught and g.s.caught>=3 and not g.night() else -1.
	var crossing:=phase>=0. and phase<DURATION
	var close:bool=g.xy().distance_squared_to(Vector2(-50,-6))<48.*48.
	fish.visible=close and crossing
	wake.visible=close and phase>0. and phase<DURATION+1.8
	drive=smoothstep(2.3,4.5,phase)*(1.-smoothstep(12.,17.,phase))
	scattering=smoothstep(2.25,3.25,phase)*(1.-smoothstep(3.5,5.9,phase))
	rush=phase>=6. and phase<12.
	if wake.visible:wake.material_override.set_shader_parameter("time_along",phase)
	if not fish.visible:return
	var u:=phase/DURATION
	var p:=path(u)
	var v:=tangent(u)
	var surfacing:=smoothstep(.015,.33,u)*(1.-smoothstep(.65,.99,u))
	var depth:=lerpf(-2.45,-.36,surfacing)+.035*sin(phase*4.)
	# Sample under the belly and both ends as the fish banks past the shelf.
	for distance in [-1.15,0.,1.15]:
		depth=maxf(depth,g.land.height(p+v*distance)+.48)
	var pitch:=.38*(smoothstep(.60,.8,u)-1.+smoothstep(.08,.37,u))
	fish.position=Vector3(p.x,depth,p.y)
	fish.rotation=Vector3(.36*smoothstep(.32,.67,u),atan2(v.y,-v.x),pitch)
	fish.set_instance_shader_parameter("beat",t*5.)
	fish.set_instance_shader_parameter("effort",.3+.4*surfacing)
