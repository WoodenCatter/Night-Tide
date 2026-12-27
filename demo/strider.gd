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
		oval(k,eye,Vector3(.115,.052,.061),GLOW)
		# A band along each flank keeps the mood visible from behind as well.
		var last:=Vector3(.0,.705,.67)
		for j in range(1,13):
			var u:=PI*j/12.
			var edge:=Vector3(.567*side*sin(u),.705+.045*sin(u*2.),.735*cos(u)-.073)
			k.tube(last,edge,.029,GLOW,.029,6)
			last=edge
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
			flap.tube(a,b,.032,GLOW if j in [2,3] else TEAL,.022,6)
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
	# Retain the glowing tissue at range, fade only the local pool of light.
	light.distance_fade_enabled=true
	light.distance_fade_begin=12.
	light.distance_fade_length=8.
	root.add_child(light)
	return bind_model(root)

static func bind_model(root:Node3D)->Dictionary:
	var legs:=[]
	for j in 4:legs.append(root.get_node("Leg"+str(j)))
	# One override per swimmer. Never tint the mesh shared by cloned swimmers.
	var tissue:=StandardMaterial3D.new()
	tissue.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	tissue.albedo_color=Color("ff3542")
	for child in root.get_children():
		if not child is MeshInstance3D:continue
		for i in child.mesh.get_surface_count():
			if child.mesh.surface_get_material(i).shading_mode==BaseMaterial3D.SHADING_MODE_UNSHADED:
				child.set_surface_override_material(i,tissue)
	return {"node":root,"tissue":tissue,"halo":root.get_node("Halo"),"fins":[root.get_node("Wing0"),root.get_node("Wing1")],"claws":legs}

static func pose(f,t:float):
	var alert:float=f.windup/.72
	var flinch:float=f.stun/.16
	var land:bool=f.has("stride")
	var gait:float=f.stride if land else t*10.+f.phase
	var brace:float=smoothstep(.0,.18,f.react) if land else 0.
	var pivot:float=clampf(f.spin/6.,-1.,1.) if land else 0.
	var side_hit:float=f.lean*brace if land else 0.
	var stride:float=clampf(f.velocity.length()/2.1+absf(pivot)*.58,0.,1.) if land else 1.
	var breath:float=sin(t*3.7+f.phase)
	if land:flinch=maxf(flinch,f.recoil/.14)
	var cycle:=sin(gait)
	var tilt:float=.43*alert-.19*(1.-f.get("temper",1.))+.12*breath-.32*flinch+.13*brace
	for j in 2:
		var side:=1. if j else -1.
		f.fins[j].rotation=Vector3(0.,-side*.22*brace-.21*pivot,side*tilt+.26*pivot-.19*side_hit)
		var reach:=stride*(1.-side*pivot*.48)
		for i in 2:
			var swing:=cycle if j==i else -cycle
			var joint:MeshInstance3D=f.claws[j*2+i]
			var pitch:=swing*.35*reach*(1.-alert)-(.94*alert if i==0 else 0.)+(.30 if i==0 else -.24)*brace
			joint.rotation=Vector3(pitch,-pivot*(.48 if i==0 else -.23)+side*flinch*.16,0.)
			joint.position.y=.44+maxf(0.,-swing)*.104*reach+.07*flinch
	var temper:float=f.get("temper",1.)
	# A calm red/blue actor can go many frames without a material change.
	var signal_state:=Vector3(temper,alert,flinch)
	if f.get("last_signal",Vector3.INF)!=signal_state:
		f.last_signal=signal_state
		var aggressive:=Color("ff233b").lerp(Color("ff9a29"),clampf(alert*4.,0.,1.))
		var hue:=Color("229dff").lerp(aggressive,smoothstep(.0,1.,temper))
		var flash:=clampf((flinch-.46)*2.,0.,1.)
		f.tissue.albedo_color=hue.lerp(Color.WHITE,flash)
		f.halo.light_color=f.tissue.albedo_color
		f.halo.light_energy=.58+temper*.62+alert*3.7+flinch*2.
	f.node.rotation.x=-.29*flinch+.115*brace-.175*alert+.043*sin(gait*.5)*stride+.018*breath
	f.node.rotation.z=.044*cycle*stride-.22*side_hit-.16*pivot
