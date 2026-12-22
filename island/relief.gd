extends Node3D
# Metres, +X east, -Z north. Outline controls are rounded before sampling.
const Channels=preload("res://island/tidal_channels.gd")
const SHORE := [
	[-60,-21],[-55,-26],[-51,-32],[-38,-31],[-30,-40],[-20,-42],
	[-13,-37],[-6,-40],[1,-37],[9,-45],[21,-45],[28,-39],
	[39,-38],[41,-32],[52,-27],[50,-18],[55,-10],[60,-3],
	[59,8],[53,16],[44,11],[38,16],[39,23],[46,27],[54,26],
	[51,35],[37,42],[26,40],[17,45],[7,45],[-3,40],[-14,43],
	[-22,37],[-37,37],[-50,28],[-49,23],[-40,22],[-32,13],
	[-33,5],[-30,1],[-34,-6],[-46,-10],[-56,-11],[-60,-16]
]
const R := 140
const C := R*2+1
const H := 114
const STEP := .5
const PLOT := Vector2(-6,0)
const PORT := Vector2(24,1)
const PEAK := Vector2(27,-24)
const ROUTES := [
	[Vector2(-9,1),Vector2(-28,-5),Vector2(-44,-12.8)],
	[Vector2(-9,1),Vector2(-31,9)],
	[Vector2(-9,1),Vector2(-7,-28)],
	[Vector2(-9,1),Vector2(24,1)],
	[Vector2(24,1),Vector2(27,-24)],
	[Vector2(24,1),Vector2(36,17)],
	[Vector2(-7,-28),Vector2(14,-25),Vector2(27,-24)],
	[Vector2(-31,9),Vector2(-20,25),Vector2(5,30),Vector2(36,17)]
]
var border := PackedVector2Array()
var heights := PackedFloat32Array()
var terrain_material := ShaderMaterial.new()
var land_size := Vector2.ZERO
var top := 0.0

func trail(p: Vector2) -> float:
	var d := 1e5
	for line in ROUTES:
		for i in range(1,line.size()):
			d = minf(d,Geometry2D.get_closest_point_to_segment(p,line[i-1],line[i]).distance_squared_to(p))
	return sqrt(d)

func edge(p: Vector2) -> float:
	var d := 1e6
	for i in border.size():
		d = minf(d,Geometry2D.get_closest_point_to_segment(p,border[i-1],border[i]).distance_squared_to(p))
	return sqrt(d) * (1. if Geometry2D.is_point_in_polygon(p,border) else -1.)

func flat(p: Vector2,center: Vector2,span: Vector2) -> float:
	var q := (p-center).abs()-span*.5
	return maxf(q.x,q.y)

func relief(p:Vector2) -> float:
	var coast := edge(p)
	var x:=p.x
	var z:=p.y
	var west := (1.-smoothstep(-45.,-31.,x))*(1.-smoothstep(-10.,-4.,z))
	var east := smoothstep(39.,51.,x)*(1.-smoothstep(5.,16.,z))
	var steep := maxf(west,east)
	if coast<0.:
		return Channels.carve(p,coast*(.24+steep*.32)+.16*sin(x*.64+z)*smoothstep(.0,4.,-coast))
	var ripples := .34*sin(x*.44+z*.28)+.19*cos(z*.58-x*.35)
	var y := lerpf(4.*smoothstep(.0,14.,coast),4.15*smoothstep(.0,3.2,coast),steep)
	y+=ripples*smoothstep(1.,8.,coast)*smoothstep(1.,4.,trail(p))
	y+=smoothstep(2.,13.,coast)*(9.65*exp(-p.distance_squared_to(PEAK)/179.)+4.3*exp(-p.distance_squared_to(Vector2(8,29))/155.))
	y=lerpf(4.,y,smoothstep(.6,6.,flat(p,PLOT,Vector2(35,30))))
	y=lerpf(4.,y,smoothstep(.4,5.,flat(p,PORT,Vector2(16,16))))
	# Ease out of the north side of the pad across a continuous ramp.
	var track:=Geometry2D.get_closest_point_to_segment(p,PORT,PEAK)
	var ramp:=4.+9.65*smoothstep(7.8,25.,1.-z)
	var fade:=(1.-smoothstep(2.4,7.5,p.distance_to(track)))*smoothstep(-29.,-24.,z)
	y=lerpf(y,ramp,fade)
	# Two shallow, rock-rimmed pools below the northern terrace.
	for center in [Vector2(-12,-32),Vector2(-3,-33)]:
		var local:Vector2=p-center
		var r:float = (local*Vector2(.84,1.2)).length()
		# A gently scalloped rim, with a shallower shelf on the lee side.
		var rim:=.26*sin(x*1.36+z*.72)+.15*cos(z*2.7-x)+.095*sin(x*3.33)
		r+=rim*smoothstep(1.75,2.8,r)*(1.-smoothstep(3.5,5.,r))
		y=lerpf(-.43,y,smoothstep(1.8,5.4,r))
	return Channels.carve(p,y)

const Regions=preload("res://island/regions.gd")
const Gull=preload("res://island/gull_rock.gd")
func height(p:Vector2) -> float:
	if absf(p.x)>103.:return Regions.coastal_floor(p)
	if p.y>150.:return Gull.altitude(p)
	if absf(p.x)>R*STEP or absf(p.y)>H*STEP:return -6.
	var uv:=p/STEP+Vector2(R,H)
	var i:=clampi(floori(uv.x),0,2*R-1)
	var j:=clampi(floori(uv.y),0,2*H-1)
	var k:=i+C*j
	return lerpf(lerpf(heights[k],heights[k+1],uv.x-i),lerpf(heights[k+C],heights[k+C+1],uv.x-i),uv.y-j)

func point(p:Vector2,h:=0.) -> Vector3:
	return Vector3(p.x,height(p)+h,p.y)

func build() -> void:
	for i in SHORE.size():
		var a:=Vector2(SHORE[i-1][0],SHORE[i-1][1])
		var b:=Vector2(SHORE[i][0],SHORE[i][1])
		border.append(a.lerp(b,.22))
		border.append(a.lerp(b,.78))
	var bounds:=Rect2(border[0],Vector2.ZERO)
	for p in border: bounds=bounds.expand(p)
	land_size=bounds.size
	var vertices:=PackedVector3Array()
	var normals:=PackedVector3Array()
	var indices:=PackedInt32Array()
	var colors:=PackedColorArray()
	for z in range(-H,H+1):
		for x in range(-R,R+1):
			var p:=Vector2(x,z)*STEP
			var y:=relief(p)
			top=maxf(top,y)
			vertices.append(Vector3(p.x,y,p.y))
			heights.append(y)
			colors.append(Color(1.-smoothstep(.72,1.52,trail(p)),0,0,1))
			var k:=heights.size()-1
			if x>-R and z>-H:
				indices.append_array(PackedInt32Array([k-C-1,k-C,k,k-C-1,k,k-1]))
	for k in heights.size():
		var n:=Vector3.UP
		if k>C and k<heights.size()-C:
			n=Vector3(heights[k-1]-heights[k+1],2*STEP,heights[k-C]-heights[k+C]).normalized()
		normals.append(n)
	var data:=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=vertices
	data[Mesh.ARRAY_NORMAL]=normals
	data[Mesh.ARRAY_INDEX]=indices
	data[Mesh.ARRAY_COLOR]=colors
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	var land:=MeshInstance3D.new()
	land.name="Twinfin"
	land.mesh=mesh
	terrain_material.shader=preload("res://island/coast.gdshader")
	land.material_override=terrain_material
	add_child(land)
	land.create_trimesh_collision()
	print("Twinfin extent ",land_size," summit ",top)
