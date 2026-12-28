extends RefCounted

# One individual, separate from the renewable reef population. Its path and
# surfacing windows follow game time, including a save made beside the bay.
const Patrol=preload("res://demo/patrol.gd")
const CODE:="GR-017"
const BAY:=Vector2(-37.6,9.)
const PERIOD:=60.
const SURFACE:=25.
const SITE:=-2
var fish
var patch:={"id":SITE,"kind":1,"active":false,"gold":false,"rush":false,"cycle":0}
var beacon:MeshInstance3D
var hook_tag:MeshInstance3D

func clip(body:MeshInstance3D)->MeshInstance3D:
	var mark:=MeshInstance3D.new()
	var mesh:=BoxMesh.new()
	mesh.size=Vector3(.12,.045,.034)
	mark.mesh=mesh
	mark.position=Vector3(.045,.113,0.)
	mark.rotation.z=-.28
	mark.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var paint:=StandardMaterial3D.new()
	paint.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color=Color("ff752a")
	paint.emission_enabled=true
	paint.emission=Color("ff6417")
	mark.material_override=paint
	body.add_child(mark)
	return mark

func setup(rod):
	var body:MeshInstance3D=rod.model(rod.ECHO)
	body.hide()
	rod.add_child(body)
	fish=Patrol.new(SITE,rod.ECHO,0,body)
	fish.cm=48.6
	fish.kg=rod.Eco.mass(rod.ECHO,fish.cm,1.)
	fish.size_hint="中型"
	body.scale=Vector3.ONE*(fish.cm/69.)
	clip(body)
	hook_tag=clip(rod.catch_models[rod.ECHO])
	hook_tag.hide()
	# A small reflection at the waterline keeps the double flash readable
	# through the surface shader. It casts no light on shore.
	beacon=MeshInstance3D.new()
	var glint:=PlaneMesh.new()
	glint.size=Vector2(.94,1.3)
	beacon.mesh=glint
	beacon.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var reflection:=ShaderMaterial.new()
	reflection.shader=preload("res://demo/tag_glint.gdshader")
	reflection.render_priority=3
	beacon.material_override=reflection
	beacon.hide()
	rod.add_child(beacon)

func available(g)->bool:
	if g.practice or g.trial.active or g.life.raid>=0. or g.s.get("tag_day",0)>0:return false
	if not g.s.taught or g.s.caught<3 or not g.night():return false
	var evening:int=g.day()-(1 if g.minute()<360. else 0)
	return evening>=3 and g.s.last_tide>=evening and g.xy().distance_squared_to(BAY)<48.*48.

func update(rod,dt:float):
	var g=rod.g
	patch.active=false
	fish.mesh.hide()
	beacon.hide()
	fish.return_time=maxf(0.,fish.return_time-dt)
	if not available(g):return
	if rod.resident==fish and (rod.state!=rod.WAITING or rod.elapsed>=rod.flight):return
	var clock:float=g.s.clock
	var phase:=fposmod(clock+posmod(g.s.market_seed,60),PERIOD)
	if phase>=SURFACE:return
	var near:=smoothstep(0.,3.,phase)*(1.-smoothstep(SURFACE-3.,SURFACE,phase))
	var angle:float=-clock*.46
	var pos:=BAY+Vector2(.63*cos(angle),1.85*sin(angle))
	var course:=Vector2(.63*sin(angle),-1.85*cos(angle)).normalized()
	# Continue from the actual escape point after a missed strike. The tag
	# only flashes again once the fish has rejoined its feeding route.
	var returning:=smoothstep(0.,2.2,fish.return_time)
	if returning>0.:
		var from:=Vector2(fish.rejoin.x,fish.rejoin.z)
		var back:Vector2=pos-from
		if back.length_squared()>.04:course=course.rotated(course.angle_to(back)*smoothstep(0.,.4,returning))
		pos=pos.lerp(from,returning)
	var floor_y:float=g.land.height(pos)
	if floor_y>-.3:return
	fish.last_point=pos
	fish.direction=course
	fish.ahead=pos+fish.direction*Patrol.LEAD
	var depth:=lerpf(-1.3,-.14,near)+.023*sin(clock*3.)
	depth=maxf(floor_y+.15,lerpf(depth,minf(-.13,fish.rejoin.y),returning)-.42*sin(returning*PI))
	fish.mesh.position=Vector3(pos.x,depth,pos.y)
	fish.mesh.rotation=Vector3(.08*cos(angle),atan2(fish.direction.y,-fish.direction.x),.03*sin(clock))
	fish.mesh.set_instance_shader_parameter("beat",clock*7.)
	fish.mesh.show()
	patch.active=near>.6 and returning==0.
	if not patch.active:return
	var pulse:=fposmod(clock,2.2)
	var light:=1.-smoothstep(.04,.21,minf(absf(pulse-.23),absf(pulse-.61)))
	beacon.position=Vector3(pos.x,.056,pos.y)
	beacon.rotation.y=atan2(g.eyes.global_position.x-pos.x,g.eyes.global_position.z-pos.y)
	beacon.material_override.set_shader_parameter("pulse",light)
	beacon.material_override.set_shader_parameter("phase",phase*6.)
	beacon.show()

func nearby(q:Vector2)->bool:
	return patch.active and fish.mesh.visible and fish.distance_squared(q)<.85*.85

func accepts(bait:int)->bool:
	return bait in [0,1,4]

func record(g,it:Dictionary):
	if g.practice or g.trial.active or g.s.get("tag_day",0)>0:return
	g.s.tag_day=g.day()
	it.recovery_tag=CODE
	patch.active=false
	beacon.hide()
	fish.mesh.hide()
