extends "res://island/shore_base.gd"

const DARK:="233c48"
const BRASS:="f2b04f"
const RUSSET:="a54b33"
const LIGHT:="ff7455"
var glass:=false
const SAMPLES:=109
var seabed:=Image.create(SAMPLES,SAMPLES,false,Image.FORMAT_RF)
var parts:=Parts.new()
var cable:Node3D
var prism:MeshInstance3D

func build():
	glass=port==Regions.GLASS
	rng.seed=32601+port*271
	terrain()
	pier(port)
	if glass:arch()
	else:shipyard()
	dress()
	south_banks()
	parts.finish(self,"CrystalGarden" if glass else "SalvageYard")
	finish_routes()

func terrain():
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const STEPS:=SAMPLES-1
	var sand:=Color("ffe8c7" if glass else "d79a67")
	var grass:=Color("60c8af" if glass else "8f975b")
	var rock:=Color("6091ab" if glass else "4a5060")
	if port==Regions.BELL:
		sand=Color("bd926d")
		grass=Color("7daf7b")
		rock=Color("43566a")
	elif port==Regions.MOON:
		sand=Color("ffeed0")
		grass=Color("c2de91")
		rock=Color("679aa0")
	elif port==Regions.PRISM:
		sand=Color("a6cdd6")
		grass=Color("67a4b1")
		rock=Color("565997")
	for z in STEPS+1:
		for x in STEPS+1:
			var q:=Vector2(x-54,z-54)*.75
			var h:=ground_at(center+q)
			seabed.set_pixel(x,z,Color(h,0,0))
			var field:=h+.19*sin(q.x*.62+q.y*.36)+.24*sin(q.y*.61)
			var tint:=sand.lerp(grass,smoothstep(.78,2.12,field))
			tint=tint.lerp(rock,smoothstep(2.58,4.1,field))
			if port==Regions.MOON:tint=sand.lerp(grass,smoothstep(.68,1.61,field)*.64)
			if port==Regions.BELL:tint=tint.lerp(rock,smoothstep(1.35,2.6,field)*.52)
			var path:=absf(q.x-1.6*sin(q.y*.28))
			if q.y<4.:tint=tint.lerp(sand,.9*(1.-smoothstep(.92,2.16,path)))
			tint=tint.lerp(rock,.85*(1.-smoothstep(-2.,.06,h)))
			st.set_color((tint*(.95+.047*sin(x*.88-z*.12)+.034*cos(.56*z+x*.36))).srgb_to_linear())
			st.add_vertex(Vector3(q.x,h,q.y))
			if x and z:
				var i:=z*(STEPS+1)+x
				for d in [-STEPS-2,-STEPS-1,0,-STEPS-2,0,-1]:st.add_index(i+d)
	st.generate_normals()
	var terrain_mesh:=MeshInstance3D.new()
	terrain_mesh.mesh=st.commit()
	var material:=StandardMaterial3D.new()
	material.vertex_color_use_as_albedo=true
	terrain_mesh.material_override=material
	add_child(terrain_mesh)
	terrain_mesh.create_trimesh_collision()

func foot(x:float,z:float)->Vector3:
	return Vector3(x,ground_at(center+Vector2(x,z)),z)

func crystal(p:Vector3,tip:Vector3,r:float,tint:String):
	var axis:=tip-p
	var neck:=p+axis*.78
	parts.tube(p,neck,r,tint,r*.72,5)
	parts.tube(neck,tip,r*.72,"cbfcf7",.012,5)
	parts.tube(p+axis*.73,neck,r*.75,Parts.ICE,r*.735,5)

func arch():
	# Two offset ribs catch the light, with an open passage along the sand path.
	for j in 2:
		var center_of_arc:=Vector3(-3.+j*2.,3.2,4.+j*3.8)
		var radius:=10.-j*1.62
		var height:=15.6-j*1.8
		var prev:=Vector3.ZERO
		for i in 17:
			var a:=PI*i/16.
			var pos:=center_of_arc+Vector3(cos(a)*radius,height*sin(a),-2.*cos(a))
			var r:=(1.2+absf(cos(a))*.78)*(1.-.38*j)
			if i>0:
				parts.tube(prev,pos,r,["4f83ab","72c4d1","72a6d6","7896c2"][(i+j)%4],r*1.16,6)
				parts.tube(prev.lerp(pos,.82),pos,r*1.18,Parts.ICE if i%4==1 else "bceae8",r*1.21,6)
				if i%2:
					var axis:=Vector3(cos(a),sin(a),-.29)
					crystal(pos,pos+axis*rng.randf_range(2.4,5.9),r*.63,"8494e2")
			if i in [0,16]:
				var base:=foot(pos.x,pos.z)
				parts.tube(base-Vector3.UP,base+Vector3.UP*3.9,r*1.34,"426c92",r*.87,6)
				solid(base+Vector3.UP*1.7,Vector3(r*1.69,4.4,r*1.69))
				if not j:light(base+Vector3.UP*3.,Parts.ICE,9.)
			prev=pos
	var jewel:=Parts.new()
	jewel.tube(Vector3.DOWN*2.9,Vector3.ZERO,.02,"65d9ec",1.32,5)
	jewel.tube(Vector3.ZERO,Vector3.UP*2.1,1.32,"b4d8ff",.02,5)
	jewel.tube(Vector3.DOWN*.06,Vector3.UP*.06,1.37,Parts.ICE,1.37,5)
	prism=jewel.finish(self,"SuspendedPrism")
	prism.position=Vector3(-3.,12.,4.)
	for side in [-1.,1.]:
		for i in 7:
			var x:float=side*rng.randf_range(10.7,17.)
			var p:=foot(x,rng.randf_range(-7.,14.))
			if p.y<.6:continue
			for k in 4:
				var tip:=p+Vector3(rng.randf_range(-1.7,1.7),rng.randf_range(2.2,7.),rng.randf_range(-1.,1.))
				crystal(p-Vector3.UP*.53,tip,rng.randf_range(.43,1.1),["70c3de","728acc","33a7b4"][k%3])
			solid(p+Vector3.UP*1.3,Vector3(1.52,3.6,1.55))

func shipyard():
	# A disused lattice crane, its load hook still moving in the wind.
	var base:=foot(-6.,4.)-Vector3.UP*.55
	parts.tube(base,base+Vector3.UP*2.1,3.33,DARK,3.13,12)
	parts.tube(base+Vector3.UP*2.1,base+Vector3.UP*2.46,3.19,BRASS,3.19,12)
	solid(base+Vector3.UP*5.,Vector3(5.,11.,5.))
	for i in 4:
		var a:=PI*.5*i+PI*.25
		var b:=a+PI*.5
		var u:=Vector3(cos(a),0,sin(a))
		var v:=Vector3(cos(b),0,sin(b))
		parts.tube(base+u*2.5,base+u*1.5+Vector3.UP*15.,.31,RUSSET,.19,7)
		for step in 4:
			var low:=base+Vector3.UP*(2.+step*3.1)
			var r:=2.36-step*.225
			parts.tube(low+u*r,low+v*r,.15,DARK,.15,6)
			parts.tube(low+u*r,low+v*(r-.22)+Vector3.UP*3.1,.115,"d37a47",.115,6)
	var top:=base+Vector3.UP*15.
	parts.box(top,Vector3(5.2,1.3,4.4),BRASS,.17)
	parts.box(top+Vector3(-3.14,1.4,0),Vector3(4.2,3.96,3.6),RUSSET,.22)
	for j in 5:parts.box(top+Vector3(-4.65+j*.76,2.,-1.82),Vector3(.64,1.32,.1),DARK,.08)
	parts.box(top+Vector3(-3.,3.47,0),Vector3(4.95,.29,4.15),DARK,.12)
	var peak:=top+Vector3(0,6.,0)
	for side in [-1.,1.]:
		parts.tube(top+Vector3(side*1.6,0,0),peak,.22,BRASS)
		parts.tube(peak,top+Vector3(side*5.,2.,0),.068,DARK)
	var end:=top+Vector3(17.5,3.,0)
	parts.tube(peak,end,.072,DARK)
	for j in 10:
		var a:=top.lerp(end,j*.1)
		var b:=top.lerp(end,(j+1)*.1)
		var spine:=Vector3.UP*1.68
		parts.tube(a+spine,b+spine,.14,BRASS)
		for side in [-.82,.82]:
			var pad:Vector3=Vector3.BACK*side
			parts.tube(a+pad,b+pad,.17,BRASS)
			parts.tube(a+pad,b+spine,.097,RUSSET)
			parts.tube(a+pad,a+spine,.075,RUSSET)
	parts.tube(peak,peak+Vector3.UP*.53,.18,LIGHT)
	parts.tube(end,end+Vector3.UP*1.95,.22,LIGHT)
	var hook:=Parts.new()
	for side in [-.24,.24]:hook.tube(Vector3(side,0.,0),Vector3(side,-7.,0),.047,DARK)
	hook.box(Vector3(0,-7.2,0),Vector3(1.08,.94,.77),BRASS,.17)
	for i in 10:
		var a:=i*.47
		var b:=a+.47
		hook.tube(Vector3(-.48*sin(a),-8.18+.48*cos(a),0),Vector3(-.48*sin(b),-8.18+.48*cos(b),0),.14,DARK)
	cable=hook.finish(self,"Hook")
	cable.position=end
	light(base+Vector3(0,4,-3),BRASS,8.)
	for i in 11:
		var p:=foot(15.+.44*sin(i),-8.+i*2.2)-Vector3.UP*.48
		var h:=rng.randf_range(1.83,3.92)
		parts.box(p+Vector3.UP*h*.5,Vector3(3.,h,2.1),"4b5a62",.27)
		parts.box(p+Vector3.UP*(h-.21),Vector3(3.1,.17,2.16),BRASS)
		solid(p+Vector3.UP*h*.5,Vector3(3.,h,2.1))
	for j in 6:
		var p:=foot(12.+j*.95,-18.7+j*.55)-Vector3.UP*.55
		parts.tube(p,p+Vector3.UP*2.4,.32,RUSSET,.29,9)
		parts.tube(p+Vector3.UP*2.4,p+Vector3.UP*2.57,.32,Parts.ICE,.32,9)
		parts.tube(p+Vector3.UP*2.57,p+Vector3.UP*2.74,.35,DARK,.35,9)
	for i in 4:
		var p:=foot(5.2+(i%2)*3.1,9.+floori(i*.5)*4.)+Vector3.UP*.79
		parts.box(p,Vector3(2.8,2.6,3.8),[RUSSET,"257781",BRASS,DARK][i],.18)
		solid(p,Vector3(2.8,2.6,3.8))
		for side in [-1.2,1.2]:
			parts.box(p+Vector3(side,0,0),Vector3(.18,2.69,3.9),DARK)
		parts.box(p+Vector3(.62,.46,-1.94),Vector3(.74,.37,.08),Parts.SHELL)

func dress():
	for i in 420:
		var p:=foot(rng.randf_range(-24.,24.),rng.randf_range(-19.,21.))
		if absf(p.x)<2.5 or p.y<.08:continue
		if i%6==0 and p.y>1.2:
			var height:=rng.randf_range(.36,1.13)
			var tip:=p+Vector3(.12,height,0)
			parts.tube(p-Vector3.UP*.12,tip,.076,"3d7375",.039,6)
			for k in 5:
				var leaf:=Vector3(.39*height,.14,0).rotated(Vector3.UP,k*TAU*.2)
				parts.tube(tip+leaf*.28,tip+leaf,.128,"fdb992" if glass else BRASS,.029,4)
			parts.tube(tip,tip+Vector3.UP*.18,.113,Parts.ICE if glass else LIGHT,.043,5)
		elif i%5:
			for k in 4:
				var tip:=p+Vector3(.24,rng.randf_range(.26,.63),.2).rotated(Vector3.UP,k*2.37)
				parts.tube(p-Vector3.UP*.1,tip,.093,"2caaa1" if glass else "967133",.016,4)
		else:
			parts.tube(p-Vector3.UP*.15,p+Vector3.UP*.18,.46,"c5dfdb" if glass else "575956",.21,6)

# Find the local wet edge, leaving a clear casting lane on either side
# of each marker and keeping solid art outside the boat's water envelope.
func south_edge(x:float)->Vector3:
	var z:=27.
	while z>8. and ground_at(center+Vector2(x,z))<.08:z-=.12
	return foot(x,z)

func south_banks():
	if glass:
		for side in [-1.,1.]:
			var base:=south_edge(9.+3.62*side)
			shell_fan(base,.9 if side<0 else 1.22,side*.33)
			for j in 4:
				var x:float=9.+side*rng.randf_range(1.8,5.4)
				var p:=south_edge(x)
				shell_fan(p,.15+.065*j,side*float(j)*.38)
			for j in 3:
				# A row of blue blades curling in the direction of the current.
				var x:float=-10.+side*(3.54+j*.72)
				var p:=south_edge(x)
				var height:float=(1.4+.74*j)*(1. if side<0. else .78)
				var knee:=p+Vector3(-side*.22,height*.56,.18)
				var crest:=p+Vector3(-side*.79,height*.93,.57)
				parts.tube(p-Vector3.UP*.41,knee,.48,"305780",.38,6)
				parts.tube(knee,crest,.38,"398bcb",.25,6)
				crystal(crest,crest+Vector3(-side*.67,.09,.17),.267,"8ecffc")
				crystal(p,p+Vector3(.16*side,height*.67,-.62),.29,"5d90ca")
				solid(p+Vector3.UP*(height*.46),Vector3(.78,height+.3,.76))
			light(south_edge(9.+3.55*side)+Vector3.UP,Parts.ICE,4.)
		for j in 76:
			var x:=rng.randf_range(4.,14.)
			var z:=south_edge(x).z+rng.randf_range(-1.8,.69)
			var p:=foot(x,z)
			var r:=rng.randf_range(.033,.138)
			parts.tube(p-Vector3.UP*r*.6,p+Vector3.UP*r*.31,r,["eb9977","ffe5c4","ffc5c6","87cdd1"][j%4],r*.78,5)
	else:
		for side in [-1.,1.]:
			for j in 3:
				var p:=south_edge(-9.+side*(3.31+j*.71))
				post(p,.73+.29*j,true)
			for j in 4:
				var p:=south_edge(9.+side*(3.5+j*.78))
				post(p,[1.65,.53,.94,1.15][j]*(.74 if side>0 else 1.),false)
			var p:=south_edge(9.+3.5*side)
			light(p+Vector3.UP*1.7,"ff9157",4.5)

func shell_fan(p:Vector3,r:float,angle:float):
	var turn:=Basis(Vector3.UP,angle)
	var origin:=p-Vector3.UP*r*.23
	var last:=origin
	for i in 13:
		var a:float=(i-6)*.184
		var v:=Vector3(sin(a)*.76,cos(a),.13+.34*absf(a))
		var lip:=origin+turn*v*r*(1. if i%2 else 1.064)
		if i>0:
			var prev:=origin.lerp(last,.78)
			var mid:=origin.lerp(lip,.78)
			var tint:="eb825d" if i%2 else "ffb579"
			parts.face([origin,prev,mid],tint)
			parts.face([origin,mid,prev],"fff0d3")
			parts.face([prev,last,lip,mid],"ffe1b1")
			parts.face([mid,lip,last,prev],"ffdeb6")
			parts.tube(last,lip,r*.023,"a0ebd4",r*.024,4)
		last=lip
		if i%2==0:parts.tube(origin,lip,r*.039,"ffcab0",r*.018,4)
	if r>.8:solid(p+Vector3.UP*r*.28,Vector3(1.2*r,.91*r,.42*r))

func post(p:Vector3,h:float,eddy:bool):
	var cap:=p+Vector3(.11*h,h,0)
	parts.tube(p-Vector3.UP*.67,cap,.287,"674436",.224,8)
	parts.tube(cap-Vector3.UP*.35,cap-Vector3.UP*.12,.258,DARK,.258,8)
	parts.tube(cap-Vector3.UP*.24,cap-Vector3.UP*.17,.26,Parts.ICE if eddy else BRASS,.26,8)
	parts.tube(cap-Vector3.UP*.04,cap+Vector3.UP*.058,.25,RUSSET,.25,8)
	if not eddy:
		for i in 3:
			var spike:=Vector3(.175,0,0).rotated(Vector3.UP,TAU*i/3.)
			parts.tube(cap+spike,cap+spike+Vector3(.017,.18+.135*i,0),.039,"6b4d40",.022,6)
	elif h>1.16:
		light(cap+Vector3.UP*.2,Parts.ICE,4.)
	solid(p+Vector3.UP*h*.45,Vector3(.47,h+.31,.47))

func animate(t:float):
	if glass:
		prism.rotation.y=t*.38
		prism.position.y=12.+.39*sin(t*.91)
	else:
		cable.rotation.z=.077*sin(t*.66)+.024*cos(t*1.12)
