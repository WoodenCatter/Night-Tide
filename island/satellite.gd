extends "res://island/outer_island.gd"

# Each shore inherits the common terrain samples, pier and boarding rules.
var bell:Node3D
var chime:AudioStreamPlayer3D
var last_strike:=-1
var facets:Array[Node3D]=[]

func build():
	rng.seed=90331+port*211
	glass=Regions.REGION_ID[port]==1
	terrain()
	pier(port)
	match port:
		Regions.BELL:channel_bell()
		Regions.MOON:coral_cay()
		Regions.PRISM:spire()
	dress()
	parts.finish(self,Regions.EN[port])
	finish_routes()

func bell_wave()->AudioStreamWAV:
	var audio:=AudioStreamWAV.new()
	audio.format=AudioStreamWAV.FORMAT_16_BITS
	audio.mix_rate=22050
	var data:=PackedByteArray()
	var samples:=audio.mix_rate*3
	data.resize(samples*2)
	for j in samples:
		var t:=float(j)/audio.mix_rate
		var tone:=sin(228.*TAU*t)+.54*sin(229.4*TAU*t)
		tone+=exp(-1.3*t)*(.57*sin(461.*TAU*t)+.42*sin(626.8*TAU*t)+.2*sin(948.*TAU*t))
		var env:=smoothstep(.0,.009,t)*exp(-1.66*t)*(1.-smoothstep(2.6,3.,t))
		data.encode_s16(j*2,roundi(11000.*env*tone))
	audio.data=data
	return audio

func channel_bell():
	var base:=foot(-5.,1.)-Vector3.UP*.41
	var axle:=base+Vector3.UP*10.1
	parts.tube(base,base+Vector3.UP*1.1,3.6,"294b5d",3.21,12)
	parts.tube(base+Vector3.UP*1.1,base+Vector3.UP*1.37,3.36,"ef623b",3.36,12)
	solid(base+Vector3.UP*1.,Vector3(5.8,2.1,5.6))
	for sign_x in [-1.,1.]:
		var cap:Vector3=axle+Vector3.RIGHT*2.27*sign_x
		for sign_z in [-1.,1.]:
			var bottom:=base+Vector3(sign_x*2.13,1.03,sign_z*1.94)
			parts.tube(bottom,cap,.34,DARK,.2,8)
			for step in [0,2,4]:
				var a:float=.25+.099*step
				parts.tube(bottom.lerp(cap,a),bottom.lerp(cap,a+.078),.343,Parts.SHELL,.337,8)
			parts.tube(bottom.lerp(cap,.77),cap,.29,"f55b32",.285,8)
		parts.tube(cap-Vector3.BACK*.29,cap+Vector3.BACK*.28,.56,BRASS,.56,10)
		parts.tube(cap-Vector3.BACK*.35,cap-Vector3.BACK*.31,.29,Parts.ICE,.29,12)
	parts.tube(axle-Vector3.RIGHT*2.85,axle+Vector3.RIGHT*2.85,.206,DARK)
	parts.box(axle+Vector3.UP*.8,Vector3(5.93,.42,2.5),"c74934",.1)
	parts.box(axle+Vector3.UP*1.08,Vector3(5.1,.22,2.1),BRASS,.1)
	for i in 7:
		parts.box(axle+Vector3(-2.49+i*.83,.795,-1.26),Vector3(.41,.35,.06),Parts.SHELL)
	var mast:=axle+Vector3.UP
	parts.tube(mast,mast+Vector3.UP*4.1,.178,DARK,.079)
	for j in 3:
		var p:=mast+Vector3.UP*(1.21+j*.87)
		parts.tube(p,p+Vector3.UP*.37,.37,LIGHT,.37,10)
		parts.tube(p+Vector3.UP*.38,p+Vector3.UP*.50,.48,DARK,.41,10)
	parts.tube(mast+Vector3.UP*4.,mast+Vector3.UP*4.72,.05,BRASS,.05,6)
	var cast:=Parts.new()
	var lip:=Vector3.DOWN*4.3
	cast.tube(Vector3.ZERO,Vector3.DOWN*.82,.22,DARK,.22)
	cast.tube(Vector3.DOWN*.62,Vector3.DOWN*1.47,.42,"ccb56f",1.02,16)
	cast.tube(Vector3.DOWN*1.47,Vector3.DOWN*3.4,1.02,"428884",1.28,16)
	cast.tube(Vector3.DOWN*3.4,lip,1.28,"35837e",1.83,16)
	cast.tube(lip,lip+Vector3.DOWN*.19,1.91,BRASS,1.97,16,1.48)
	cast.tube(lip-Vector3.UP*.03,lip+Vector3.DOWN*.04,1.55,DARK,1.56,16)
	for j in 3:
		var p:=Vector3.DOWN*(2.5+j*.22)
		cast.tube(p,p+Vector3.DOWN*.07,1.24+j*.023,"dbb460",1.25+j*.023,16)
	cast.tube(lip,lip+Vector3.DOWN*.69,.092,DARK)
	cast.tube(lip+Vector3.DOWN*.59,lip+Vector3.DOWN*1.02,.34,BRASS,.27,10)
	bell=cast.finish(self,"BronzeBell")
	bell.position=axle
	light(axle+Vector3(0,-3.,-2.2),"ffca74",9.)
	if not get_parent().g.mute:
		chime=AudioStreamPlayer3D.new()
		add_child(chime)
		chime.stream=bell_wave()
		chime.position=axle-Vector3.UP*4.3
		chime.unit_size=12.
		chime.max_distance=68.
		chime.volume_db=-7.
	for i in 7:
		var p:=foot(-11.-.66*i,-15.+.94*i)
		post(p,.94+.34*sin(i*3.47),false)
	for side in [-1.,1.]:
		for i in 3:
			post(south_edge(6.+side*(3.89+i*.73)),.62+.33*i,true)
	# Salvaged orange floats mark the lee side, away from the landing channel.
	for j in 6:
		var p:=foot(7.8+j*.87,3.8+.45*sin(j))
		parts.tube(p-Vector3.UP*.11,p+Vector3.UP*.58,.28,"e95837",.365,9)
		parts.tube(p+Vector3.UP*.58,p+Vector3.UP*.71,.37,Parts.SHELL,.22,9)
		parts.tube(p+Vector3.UP*.71,p+Vector3.UP*.82,.16,DARK,.16,9,.09)

func coral_branch(a:Vector3,v:Vector3,r:float,order:int,tint:String):
	var b:=a+v
	parts.tube(a,b,r,tint,r*.71,6)
	if order==0:
		parts.tube(b,b+v*.24,r*.94,"fff1af",r*.84,6)
		return
	for side in [-1.,1.]:
		var yaw:=rng.randf_range(-.45,.45)
		var sweep:=Vector3(.48*side,.45+rng.randf()*.22,.0).rotated(Vector3.UP,yaw)
		var next:=v*.25+sweep*v.length()*.73
		coral_branch(b,next,r*.63,order-1,tint)

func coral_cay():
	for side in [-1.,1.]:
		for j in 6:
			var x:float=side*(8.+j*2.44)
			var base:=foot(x,-10.+j*2.7)
			if base.y<.4:continue
			var size:=3.72 if j==2 else rng.randf_range(1.02,2.29)
			var tint:String=["f6696c","e78358","d94c79","fa846e"][j%4]
			parts.tube(base-Vector3.UP*.34,base+Vector3.UP*.5,size*.31,"dc9067",size*.16,8)
			for i in 3:
				var arm:=Vector3((i-1)*.46,.69+.24*(i%2),.31*sin(i*4.+j))
				coral_branch(base+Vector3.UP*.12,arm*size,size*.114,3,tint)
			solid(base+Vector3.UP*(size*.6),Vector3(size*.59,size*1.43,size*.51))
			if j==2:light(base+Vector3.UP*2., "ff9794",7.)
		for j in 6:
			var p:=foot(side*(7.2+j*2.),-16.1+j*.08)
			if p.y>.1:shell_fan(p,.19+.23*rng.randf(),side*.48)
	for i in 42:
		var x:=rng.randf_range(-21.,21.)
		var p:=foot(x,rng.randf_range(-3.,12.))
		if p.y<-.24 or p.y>.81:continue
		for j in 5:
			var turn:=TAU*j/5.+.37*i
			var v:=Vector3(cos(turn),.34,sin(turn))
			parts.tube(p,p+v*.41,.083,"f09089",.022,4)
		parts.tube(p,p+Vector3.UP*.12,.14,"ffbd7d",.08,7)

func spire():
	var focus:=foot(4.,1.)
	for side in [-1.,1.]:
		for j in 11:
			var x:float=side*(8.+2.9*sin(j*.58))
			var p:=foot(x,-11.+j*2.2)
			var scale:=1.-absf(j-5.)*.15
			for i in 3:
				var axis:=Vector3(x*.13+.47*i,scale*(6.2+rng.randf()*8.),.12*j)
				var root:=p+Vector3(side*i*.88,-1.18,.28*i)
				var tint:String=["4466a9","697fe4","a991e5","406fb4"][(j+i)%4]
				crystal(root,root+axis,1.02,tint)
			solid(p+Vector3(side*.84,3.1,.26),Vector3(3.18,8.3,1.52))
			if j%4==1:light(p+Vector3(-side*1.4,2.,0),Parts.ICE,6.)
	for j in 3:
		var obj:=Parts.new()
		obj.tube(Vector3.DOWN*2.,Vector3.ZERO,.006,"716dc0",1.17,4)
		obj.tube(Vector3.ZERO,Vector3.UP*2.74,1.17,"a78aff",.006,4)
		obj.tube(Vector3.DOWN*.06,Vector3.UP*.06,1.18,Parts.ICE,1.18,4)
		var shard:=obj.finish(self,"OrbitFacet")
		facets.append(shard)
	for side in [-1.,1.]:
		for j in 4:
			var p:=foot(side*float(12+j),-12.-j*.18)
			parts.tube(p-Vector3.UP*.81,p+Vector3.UP*(1.31+.24*j),.72,"707ba3",.72,6)
			solid(p+Vector3.UP*.56,Vector3(1.,2.6,.91))
	light(focus+Vector3.UP*4.,Parts.ICE,8.)

func animate(t:float):
	if bell:
		var strike:=floori(t/28.)
		var phase:=fposmod(t+.72,28.)-.72
		bell.rotation.x=.046*sin(t*.91)+.263*smoothstep(-.72,0.,phase)*cos(phase*2.26)*exp(-maxf(.0,phase)*.61)
		if last_strike!=strike:
			if last_strike>=0 and chime and get_parent().g.xy().distance_to(center)<68.:chime.play()
			last_strike=strike
	for i in facets.size():
		var a:=t*.13+i*TAU/3.
		var focus:=foot(4.,1.)
		facets[i].position=focus+Vector3(-2.+4.6*cos(a),11.9+1.21*sin(t*.62+2.*i),4.6*sin(a))
		facets[i].rotation=Vector3(.17*sin(a),-2.*a,.38*cos(a))
