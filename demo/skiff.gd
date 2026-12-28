extends RefCounted
const Parts=preload("res://island/parts.gd")
const COMPANY=preload("res://art/company_helm.glb")
const MERCHANT=preload("res://art/merchant_helm.glb")
const STERN=preload("res://art/stern_gear.glb")
const LENGTH:=[0.,2.04,2.35]
const BEAM:=[0.,.98,1.14]
const DARK:="193449"
const RIM:="c1d3cf"
const CREAM:="f8e7bd"

static func section(y:float,w:float,l:float)->Array:
	var points:=[]
	for p in [[-.76,1.],[-1.,.79],[-1.,-.37],[-.73,-.77],[-.19,-1.],[.19,-1.],[.73,-.77],[1.,-.37],[1.,.79],[.76,1.]]:
		points.append(Vector3(p[0]*w,y+.19*maxf(-p[1],0.),p[1]*l))
	return points

static func deck(part:Parts,beam:float,length:float):
	# Trim the aft planks to the same taper as the inside of the transom.
	var aft:=length-.258
	var boards:=roundi((aft+1.37)/.274)
	var pitch:=(aft+1.37)/boards
	for j in boards:
		var z:=aft-(j+.5)*pitch
		var color:="aa6746" if j%2 else "be8050"
		var edge:=[]
		for dir in [-1.,1.]:
			var end:float=z+dir*(pitch-.009)*.5
			var w:float=(beam-.245)*(1.-.24*clampf((end/aft-.79)/.21,0.,1.))
			edge.append([Vector3(-w,.085,end),Vector3(w,.085,end),Vector3(w,.15,end),Vector3(-w,.15,end)])
		part.bridge(edge[0],edge[1],color)
		edge[0].reverse()
		part.face(edge[0],color)
		part.face(edge[1],color)
		if z>-.2:
			for dir in [-1.,1.]:
				var head:=Vector3(dir*(beam-.47),.15,z)
				part.tube(head,head+Vector3.UP*.003,.013,Parts.STEEL,-1.,6)

static func build(parent:Node3D,tier:int)->Node3D:
	var strong:=tier==2
	var part:=Parts.new()
	var paint:="188589" if strong else "ea8244"
	var beam:float=BEAM[tier]
	var length:float=LENGTH[tier]
	var bottom:=section(-.28,beam*.67,length*.84)
	var side:=section(.28,beam*.95,length*.98)
	var lip:=section(.57,beam,length)
	var cap:=section(.65,beam,length)
	var inner:=section(.65,beam-.14,length-.13)
	var foot:=section(.08,beam-.25,length-.28)
	part.bridge(bottom,side,DARK)
	part.bridge(side,lip,paint)
	part.bridge(lip,cap,RIM)
	part.bridge(cap,inner,DARK)
	part.bridge(inner,foot,CREAM)
	part.face(foot,"68473b")
	deck(part,beam,length)
	for i in 10:
		var j:=(i+1)%10
		part.tube(lip[i],lip[j],.061,DARK)
		if strong:
			if i!=9:part.tube(cap[i]+Vector3.UP*.23,cap[j]+Vector3.UP*.23,.024,RIM)
			part.tube(cap[i],cap[i]+Vector3.UP*.23,.024,RIM)
		if i in [1,2,7,8]:
			part.tube(cap[i],cap[i]+Vector3.UP*.038,.086,DARK)
			part.tube(cap[i]+Vector3.UP*.038,cap[i]+Vector3.UP*.096,.066,Parts.ICE)
			part.tube(cap[i]+Vector3.UP*.096,cap[i]+Vector3.UP*.11,.073,RIM,.062)
	for s in [-1.,1.]:
		# Sit the mooring cleats on the actual rising edges of the gunwale.
		var edge:=1 if s<0. else 8
		var bow:=2 if s<0. else 7
		for u in [.27,.78]:
			var foot_a:Vector3=cap[edge].lerp(inner[edge],.52)
			var foot_b:Vector3=cap[bow].lerp(inner[bow],.52)
			var base:=foot_a.lerp(foot_b,u)
			part.box(base+Vector3.UP*.011,Vector3(.112,.039,.28),DARK,.012)
			for end in [-1.,1.]:
				var root:Vector3=base+Vector3.BACK*(.05*end)
				part.tube(root,root+Vector3.UP*.069,.026,RIM,-1.,8)
				part.tube(root+Vector3.UP*.069,root+Vector3(0,.09,.085*end),.025,Parts.AMBER,.017,8)
			part.tube(base+Vector3(0,.069,-.05),base+Vector3(0,.069,.05),.025,Parts.AMBER,-1.,8)
		if strong:
			part.tube(Vector3(s*beam,.36,1.58),Vector3(s*beam,.36,-1.11),.134,DARK)
			for z in [-.88,.47,1.38]:
				part.tube(Vector3(s*beam,.36,z),Vector3(s*beam,.36,z-.092),.14,Parts.AMBER)
	part.box(Vector3(0,.46,-.52),Vector3(.94,.8,.58),paint,.086)
	part.box(Vector3(0,.87,-.55),Vector3(1.1,.18,.64),DARK,.072)
	part.box(Vector3(0,.33,-1.4),Vector3(.91,.36,.49),DARK,.048)
	part.box(Vector3(0,.59,-1.45),Vector3(1.19,.29,.62),CREAM,.048)
	part.box(Vector3(0,.757,-1.45),Vector3(1.16,.046,.6),paint)
	for x in [-.4,.4]:
		part.box(Vector3(x,.79,-1.45),Vector3(.065,.035,.607),DARK)
	if strong:
		for sign_x in [-1.,1.]:
			part.tube(Vector3(.49*sign_x,.93,-.81),Vector3(.49*sign_x,1.26,-.68),.026,RIM)
			var pillar:=Vector3(.425*sign_x,.65,length)
			part.tube(pillar,pillar+Vector3.UP*.23,.024,RIM)
			part.tube(pillar+Vector3.UP*.23,Vector3(.76*beam*sign_x,.88,length),.024,RIM)
		part.tube(Vector3(-.49,1.26,-.68),Vector3(.49,1.26,-.68),.022,RIM)
	var mesh=part.finish(parent,"Hull")
	for i in mesh.mesh.get_surface_count():
		var mat=mesh.mesh.surface_get_material(i)
		mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	var helm:Node3D=(MERCHANT if strong else COMPANY).instantiate()
	parent.add_child(helm)
	var enamel:=StandardMaterial3D.new()
	enamel.vertex_color_use_as_albedo=true
	enamel.metallic=.12
	enamel.roughness=.68
	for part_name in ["Wheel","Dashboard","Locker"]:
		helm.get_node(part_name).material_override=enamel
	for detail in helm.get_children():
		detail.visibility_range_end=40.
		detail.visibility_range_end_margin=3.
	var stern:Node3D=STERN.instantiate()
	stern.name="Stern"
	helm.add_child(stern)
	stern.position.z=length
	stern.get_node("LifeRing").visible=strong
	var finish:=enamel.duplicate() as StandardMaterial3D
	finish.albedo_color=Color(paint)
	for detail in stern.find_children("*","MeshInstance3D"):
		detail.material_override=finish if detail.name==&"Livery" else enamel
		detail.visibility_range_end=16. if detail.name==&"Propeller" else 72.
		detail.visibility_range_end_margin=2.
	return helm

static func motor_sound()->AudioStreamWAV:
	var loop:=AudioStreamWAV.new()
	loop.format=AudioStreamWAV.FORMAT_16_BITS
	loop.mix_rate=22050
	loop.loop_mode=AudioStreamWAV.LOOP_FORWARD
	loop.loop_end=loop.mix_rate
	var bytes:=PackedByteArray()
	bytes.resize(loop.mix_rate*2)
	for i in loop.mix_rate:
		var phase:=TAU*i/loop.mix_rate
		var firing:=phase*58.+sin(phase*3.)*.21
		var body:=sin(firing)+.4*sin(firing*2.)+.22*sin(firing*3.)
		var vibration:=.82+.13*sin(phase*29.)+.05*sin(phase*5.)
		bytes.encode_s16(i*2,int(16000.*body*vibration))
	loop.data=bytes
	return loop
