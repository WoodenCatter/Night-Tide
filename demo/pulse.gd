extends RefCounted
const Laser=preload("res://demo/laser_tuning.gd")
var life
var game
var marked=null
var confirmed:=0.
var hurt:=0.
var held:=false
var heat:=0.
var locked:=false
var shots:=0
var scatter:=RandomNumberGenerator.new()

func setup(owner):
	life=owner
	game=owner.g
	scatter.randomize()

func reach()->float:
	return 14. if game.s.mods[0] else 8.

func interval()->float:
	return .104 if game.s.mods[1] else .145

func obstacle(a:Vector3,b:Vector3,ignore:Array=[])->Dictionary:
	var skip:Array[RID]=[game.body.get_rid()]
	for rid in ignore:skip.append(rid)
	var ray:=PhysicsRayQueryParameters3D.create(a,b,3,skip)
	return game.get_world_3d().direct_space_state.intersect_ray(ray)

func spread()->float:
	var thermal:=.055*heat*heat
	if game.s.laser_tier>=1:thermal*=.75
	return .002+thermal+(.013 if game.body.velocity.length()>1. else 0.)

func damage(distance:float)->float:
	return (2. if game.s.mods[2] else 1.)*lerpf(1.,.35,smoothstep(reach(),reach()+12.,distance))

# Sight line and actual shot share the same hit test. The shot includes
# dispersion and checks for obstructions between barrel and impact.
func trace(dir:Vector3)->Dictionary:
	var eye:Vector3=game.eyes.global_position
	var muzzle:Vector3=game.hands.muzzle()
	var blocked:=obstacle(eye,muzzle)
	if blocked:return {"foe":null,"point":blocked.position,"blocked":true}
	var end:=eye+dir*32.
	var wall:=obstacle(eye,end)
	if wall:end=wall.position
	var near:=eye.distance_to(end)
	var foe=null
	for f in (game.sea.foes if game.sea.state.afloat else life.foes):
		var center:Vector3=f.node.global_position+Vector3.UP*.61
		var d:float=(center-eye).dot(dir)
		if d<=0. or d>=near:continue
		var offset:=eye+dir*d-center
		offset.y*=1.14
		if offset.length()>.66:continue
		near=d
		foe=f
		end=eye+dir*d
	var cover:=obstacle(muzzle,end)
	if cover:
		end=cover.position
		foe=null
	return {"foe":foe,"point":end,"blocked":false}

func target():
	return trace(-game.eyes.global_basis.z).foe

func step(dt:float):
	confirmed=maxf(0.,confirmed-dt)
	hurt=maxf(0.,hurt-dt)
	var cooling:=.31 if locked else (.255 if not held else .035)
	if game.s.laser_tier>=2 and (locked or not held):cooling*=1.5
	heat=maxf(0.,heat-dt*cooling)
	if locked and heat<=.24:
		locked=false
		game.tone(829.,.06)
	if game.hands.current!=2:held=false
	if held and not locked and life.delay<=0.:fire()
	marked=target() if game.hands.current==2 and (not life.foes.is_empty() or not game.sea.foes.is_empty()) else null

func beam(muzzle:Vector3,point:Vector3,radius:float,tint:="43deed"):
	if muzzle.distance_to(point)<.04:return
	var arc=game.school.shaft(life,muzzle,point,radius,tint)
	arc.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Move a short tracer along the ray. Keep both ends inside the hit segment.
	var fraction:=clampf(2.6/muzzle.distance_to(point),.16,.68)
	arc.scale.y=fraction
	arc.position=muzzle.lerp(point,fraction*.5)
	var tween=life.create_tween()
	tween.tween_property(arc,"position",muzzle.lerp(point,1.-fraction*.5),.068)
	tween.parallel().tween_property(arc,"scale",Vector3(.64,fraction,.64),.068)
	tween.tween_property(arc,"scale",Vector3(.08,fraction,.08),.025)
	tween.tween_callback(arc.queue_free)

func fire():
	if game.hands.current!=2 or life.delay>0. or locked:return
	var view:Basis=game.eyes.global_basis
	var cone:=Vector2.from_angle(scatter.randf()*TAU)*spread()*sqrt(scatter.randf())
	var result:=trace((-view.z+cone.x*view.x+cone.y*view.y).normalized())
	if result.blocked:
		life.delay=.12
		game.note("枪口被挡住了")
		return
	shots+=1
	life.delay=interval()
	life.flash=.12
	heat=minf(1.,heat+(.071 if game.s.mods[1] else .087))
	var muzzle:Vector3=game.hands.muzzle()
	beam(muzzle,result.point,.024 if game.s.mods[2] else .017,Laser.TINT[game.s.laser_tier])
	game.tone(730. if result.foe else 425.,.08)
	if result.foe:
		hit(result.foe,damage(game.eyes.global_position.distance_to(result.point)),true)
	# Resolve a lethal shot's heat recovery before testing the lockout.
	if heat>=1.:
		locked=true
		game.tone(163.,.31)

func hit(f,amount:float,manual:bool,source:=Vector2.INF,reflected:=false):
	if f.strength<=.001:return
	if manual:
		confirmed=.115
		f.threat=0.
	if f.has("spread_end") and not f.leaving and not life.outer_raid and life.raid>=0.:
		var origin:Vector2=game.xy() if source==Vector2.INF else source
		if manual or f.threat>0.:
			life.signals.impact(life,-1 if manual else f.provoked,origin,f.p)
	f.strength-=amount
	f.stun=.16 if manual else .06
	f.windup=0.
	f.hit=maxf(f.hit,.28)
	if f.strength>.001:
		if f.has("recoil"):
			life.Intent.interrupt(f,manual,life.rules)
			life.Motion.impact(f,game.xy() if source==Vector2.INF else source,manual)
		return
	marked=null
	var ashore:bool=life.foes.has(f)
	var direct:bool=manual and not reflected and not f.get("leaving",false)
	var origin3:Vector3=f.node.global_position+Vector3.UP*.61
	if ashore:game.remnants.defeated(f)
	dissolve(f.node.position)
	f.node.queue_free()
	life.foes.erase(f)
	game.sea.foes.erase(f)
	if direct and game.s.laser_tier>=3:
		heat=maxf(0.,heat-Laser.VENT)
		if ashore and game.s.laser_tier>=4:refract(origin3)

func refract(origin:Vector3):
	# One short, unobstructed hop. A reflected kill cannot trigger another
	# hop or cool the weapon again, and retreating swimmers are left alone.
	var nearest:=Laser.RADIUS*Laser.RADIUS
	var target_foe=null
	var end:=Vector3.ZERO
	for other in life.foes:
		if other.leaving or other.strength<=.001:continue
		var center:Vector3=other.node.global_position+Vector3.UP*.61
		var distance:=origin.distance_squared_to(center)
		if distance>nearest or not obstacle(origin,center).is_empty():continue
		nearest=distance
		target_foe=other
		end=center
	if target_foe:
		beam(origin,end,.016,Laser.TINT[4])
		hit(target_foe,1.,true,Vector2(origin.x,origin.z),true)

func dissolve(pos:Vector3):
	for j in 12:
		var shard=life.orb(life,pos+Vector3.UP*.6,Vector3(.091,.165,.076),"43deed")
		var dir:=Vector3.RIGHT.rotated(Vector3.UP,j*2.4)
		var span:=.43+j*.02
		var tween=life.create_tween()
		tween.set_parallel()
		tween.tween_property(shard,"position",pos+dir*(.58+j*.07)+Vector3.UP*(.36+.42*(j%4)),span).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(shard,"scale",Vector3.ZERO,span)
		tween.chain().tween_callback(shard.queue_free)

func draw(ui):
	var p:Vector2=ui.size*.5
	if hurt>0.:
		ui.draw_rect(Rect2(Vector2.ZERO,ui.size),Color(1.,.28,.1,hurt*.55),false,14.)
	if game.hands.current!=2 or game.home.tool>=0:return
	var radius:float=12.+spread()*ui.size.y*.76
	var color:String=ui.RED if locked else (ui.MINT if marked else ui.WHITE)
	ui.arc(p.x,p.y,radius,0,TAU,"15293cb3",3.)
	ui.arc(p.x,p.y,radius,0,TAU,color,1.5)
	ui.dot(p.x,p.y,2.4,color)
	if heat>.001:
		ui.rect(p.x-46,p.y+radius+12,92,6,"14293bdc")
		ui.rect(p.x-45,p.y+radius+13,90.*heat,4,ui.RED if heat>.78 or locked else ui.GOLD)
	if locked:ui.readout(p.x-80,p.y+radius+40,"过热 · 冷却中",15,160,HORIZONTAL_ALIGNMENT_CENTER,ui.RED)
	if confirmed>0.:
		for j in 4:
			var v:=Vector2.from_angle((j+.5)*PI*.5)
			ui.draw_line(p+v*8,p+v*14,Color(ui.GOLD),2.8,true)
	if marked and is_instance_valid(marked.node):
		var above:Vector2=game.eyes.unproject_position(marked.node.global_position+Vector3.UP*1.52)
		for j in 3:
			ui.rect(above.x-26+j*18,above.y,16,5,ui.MINT if j<marked.strength else ui.INK)
