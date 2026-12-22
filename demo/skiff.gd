extends RefCounted
const Parts=preload("res://island/parts.gd")
const DARK:="193449"
const RIM:="c1d3cf"
const CREAM:="f8e7bd"

static func section(y:float,w:float,l:float)->Array:
	var points:=[]
	for p in [[-.76,1.],[-1.,.79],[-1.,-.37],[-.73,-.77],[-.19,-1.],[.19,-1.],[.73,-.77],[1.,-.37],[1.,.79],[.76,1.]]:
		points.append(Vector3(p[0]*w,y+.19*maxf(-p[1],0.),p[1]*l))
	return points

static func build(parent:Node3D,strong:bool):
	var part:=Parts.new()
	var paint:="188589" if strong else "ea8244"
	var beam:=1.14 if strong else .98
	var length:=2.35 if strong else 2.04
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
	for j in 9:
		part.box(Vector3(0,.11,.98-j*.28),Vector3(beam*1.47,.08,.265),"aa6746" if j%2 else "be8050")
	for i in 10:
		var j:=(i+1)%10
		part.tube(lip[i],lip[j],.061,DARK)
		if strong:
			part.tube(cap[i]+Vector3.UP*.23,cap[j]+Vector3.UP*.23,.024,RIM)
			part.tube(cap[i],cap[i]+Vector3.UP*.23,.024,RIM)
		if i in [1,2,7,8]:
			part.tube(cap[i],cap[i]+Vector3.UP*.09,.076,Parts.ICE)
	for s in [-1.,1.]:
		for j in 4:
			var x:float=s*(beam-.13)
			part.box(Vector3(x,.645,.74-j*.38),Vector3(.21,.061,.078),Parts.AMBER,.012)
		if strong:
			part.tube(Vector3(s*beam,.36,1.58),Vector3(s*beam,.36,-1.11),.134,DARK)
			for z in [-.88,.47,1.38]:
				part.tube(Vector3(s*beam,.36,z),Vector3(s*beam,.36,z-.092),.14,Parts.AMBER)
	part.box(Vector3(0,.46,-.52),Vector3(.94,.8,.58),paint,.086)
	part.box(Vector3(0,.87,-.55),Vector3(1.1,.18,.64),DARK,.072)
	part.box(Vector3(.255,.99,-.54),Vector3(.39,.085,.31),RIM,.024,.24)
	part.box(Vector3(.255,1.034,-.54),Vector3(.35,.032,.27),DARK,.02,.24)
	for j in 5:
		part.box(Vector3(.133+j*.06,1.069,-.52),Vector3(.035,.012,.126),Parts.ICE if j<4 else Parts.AMBER,.003,.24)
	part.box(Vector3(0,.59,-1.45),Vector3(1.19,.29,.62),CREAM,.048)
	part.box(Vector3(0,.757,-1.45),Vector3(1.16,.046,.6),paint)
	for x in [-.4,.4]:
		part.box(Vector3(x,.79,-1.45),Vector3(.065,.035,.607),DARK)
	part.box(Vector3(0,.66,length),Vector3(.57,.78,.48),DARK,.093)
	part.box(Vector3(0,1.04,length),Vector3(.55,.123,.51),paint,.045)
	if strong:
		for sign_x in [-1.,1.]:
			part.tube(Vector3(.49*sign_x,.93,-.81),Vector3(.49*sign_x,1.26,-.68),.026,RIM)
		part.tube(Vector3(-.49,1.26,-.68),Vector3(.49,1.26,-.68),.022,RIM)
		part.box(Vector3(-.69,.6,.9),Vector3(.33,.45,.84),Parts.AMBER,.04)
	var mesh=part.finish(parent,"Hull")
	for i in mesh.mesh.get_surface_count():
		var mat=mesh.mesh.surface_get_material(i)
		mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	var wheel:=Node3D.new()
	parent.add_child(wheel)
	wheel.position=Vector3(-.21,.98,-.18)
	wheel.rotation.x=-.55
	var rim:=Parts.new()
	for j in 24:
		var a:=Vector3.RIGHT.rotated(Vector3.BACK,j*TAU/24.)*.21
		var b:=a.rotated(Vector3.BACK,TAU/24.)
		rim.tube(a,b,.023,Parts.AMBER if j in [5,6] else DARK)
		if j%8==0:rim.tube(a,Vector3.ZERO,.02,RIM)
	rim.tube(Vector3.FORWARD*.11,Vector3.BACK*.043,.062,paint)
	rim.finish(wheel,"Wheel")
	return wheel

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
