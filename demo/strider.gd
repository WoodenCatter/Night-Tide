extends RefCounted
# A low swimming mantle, two flared fins and four articulated paddles.
const Parts=preload("res://island/parts.gd")
const INK="14264c"
const BACK="235182"
const DUSK="5055a2"
const TEAL="278a99"
const GLOW=Parts.ICE

static func oval(kit,p:Vector3,r:Vector3,c:String):
	var prev:=[]
	for i in 8:
		var angle:float=lerpf(-1.53,1.53,i/7.)
		var row:Array=kit.circle(Vector3.ZERO,Vector3.UP,cos(angle),14)
		for j in row.size():row[j]=p+row[j]*r+Vector3.UP*sin(angle)*r.y
		if prev:kit.bridge(prev,row,c)
		prev=row

static func model(parent:Node,at:Vector3)->Dictionary:
	var root:=Node3D.new()
	parent.add_child(root)
	root.position=at
	var k:=Parts.new()
	oval(k,Vector3(0,.56,0),Vector3(.54,.317,.72),INK)
	oval(k,Vector3(0,.665,-.073),Vector3(.565,.318,.729),BACK)
	oval(k,Vector3(0,.581,.395),Vector3(.495,.19,.396),INK)
	for j in 6:
		var z:=.34-.19*j
		var p:=Vector3(0,.902-.32*z*z,z)
		k.tube(p,p+Vector3(0,.256-j*.019,-.156),.102,DUSK,.018,8)
		k.tube(p+Vector3(0,.185-j*.016,-.129),p+Vector3(0,.286-j*.019,-.185),.041,GLOW,.008,7)
	var wings:=[]
	var legs:=[]
	for s in [-1.,1.]:
		var side:float=s
		var eye:=Vector3(.237*side,.61,.716)
		oval(k,eye,Vector3(.098,.042,.049),GLOW)
		for j in 3:
			var a:=Vector3((.178+j*.044)*side,.933-j*.047,.153-j*.173)
			k.tube(a,a+Vector3(.186*side,-.161,.033),.021,GLOW,.012,6)
		var flap:=Parts.new()
		var center:=Vector3.ZERO
		var edge:=[Vector3(.03,.01,.34),Vector3(.357,.144,.185),Vector3(.581,.241,-.12),Vector3(.75,.294,-.557),Vector3(.348,.135,-.493),Vector3(.071,0,-.516)]
		for j in edge.size():
			var a:Vector3=edge[j-1]*Vector3(side,1,1)
			var b:Vector3=edge[j]*Vector3(side,1,1)
			var ridge:=Vector3(.23*side,.196,-.122)
			flap.face([ridge,a,b] if side>0 else [ridge,b,a],[BACK,TEAL,BACK,DUSK,BACK,TEAL][j])
			flap.face([center,b,a] if side>0 else [center,a,b],INK)
			flap.tube(a,b,.018,GLOW if j in [2,3] else TEAL,.012,6)
		var wing:=flap.finish(root,"Fin")
		wing.name="Wing"+str(wings.size())
		wing.position=Vector3(.311*side,.642,0)
		wings.append(wing)
		for j in 2:
			var leg:=Parts.new()
			var knee:=Vector3(.296*side,-.093,.117)
			var tip:=Vector3(.367*side,-.437,.308)
			leg.tube(Vector3.ZERO,knee,.143,BACK,.111,8)
			leg.tube(knee,tip,.135,TEAL,.055,8)
			leg.tube(knee,knee.lerp(tip,.17),.144,GLOW,.124,8)
			leg.tube(tip,tip+Vector3(-.065*side,-.026,.186),.082,INK,.014,7)
			var joint:=leg.finish(root,"Paddle")
			joint.name="Leg"+str(legs.size())
			joint.position=Vector3(.31*side,.447,.27-.66*j)
			legs.append(joint)
	k.finish(root,"Mantle")
	var light:=OmniLight3D.new()
	light.name="Halo"
	light.position=Vector3(0,1.18,.24)
	light.omni_range=3.5
	root.add_child(light)
	return {"node":root,"halo":light,"fins":wings,"claws":legs}

static func bind_model(root:Node3D)->Dictionary:
	var legs:=[]
	for j in 4:legs.append(root.get_node("Leg"+str(j)))
	return {"node":root,"halo":root.get_node("Halo"),"fins":[root.get_node("Wing0"),root.get_node("Wing1")],"claws":legs}

static func pose(f,t:float):
	var alert:float=f.windup/.72
	var flinch:float=f.stun/.16
	var gait:float=t*10.+f.phase
	for j in 2:
		var side:=1. if j else -1.
		f.fins[j].rotation.z=side*(.43*alert+.12*sin(gait*.47)-.2*flinch)
		for i in 2:
			var swing:=sin(gait+PI*(j+i))
			var joint:MeshInstance3D=f.claws[j*2+i]
			joint.rotation.x=swing*.35*(1.-alert)-(.94*alert if i==0 else 0.)
			joint.position.y=.44+maxf(0.,-swing)*.104
	f.halo.light_color=Color("28cefb").lerp(Color("ff7235"),minf(1.,alert*4.))
	f.halo.light_energy=.94+alert*3.7+flinch*2.
	f.node.rotation.x=.20*flinch-.175*alert+.043*sin(gait*.5)
	f.node.rotation.z=.044*sin(gait)
