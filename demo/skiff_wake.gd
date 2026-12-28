extends MultiMeshInstance3D

# Three water patches per sample. A circular buffer retains the turn in world
# space, independent of the current position, heel and pitch of the boat.
const INTERVAL:=.075
const LIFETIME:=2.1
const CAPACITY:=90
var foam:=ShaderMaterial.new()
var elapsed:=0.
var next:=0.
var last:=-LIFETIME
var cursor:=0

func _init():
	var plane:=PlaneMesh.new()
	plane.size=Vector2.ONE
	foam.shader=preload("res://demo/skiff_wake.gdshader")
	foam.render_priority=1
	plane.material=foam
	multimesh=MultiMesh.new()
	multimesh.transform_format=MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data=true
	multimesh.mesh=plane
	multimesh.instance_count=CAPACITY
	extra_cull_margin=4.
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	clear()

func clear():
	hide()
	multimesh.visible_instance_count=0
	cursor=0
	elapsed=0.
	next=0.
	last=-LIFETIME

func step(dt:float,ship:Dictionary,speed:float,beam:float,hub:Vector3,steering:float):
	if absf(speed)<.55 and not visible:return
	elapsed+=dt
	if absf(speed)<.55:
		if elapsed-last>=LIFETIME:
			clear()
			return
		next=elapsed
	else:
		var basis_yaw:=Basis(Vector3.UP,ship.yaw)
		var jet:=Basis(Vector3.UP,ship.yaw+steering)
		hub.y=.062
		var power:=smoothstep(.45,4.8,absf(speed))
		var direction:=signf(speed)
		# Limit catch-up after a stall. Smaller time steps interpolate the
		# positions along the most recent leg, keeping spacing frame independent.
		next=maxf(next,elapsed-minf(dt,.225))
		while next<=elapsed:
			var backtrack:=basis_yaw.z*speed*(elapsed-next)
			var origin:=Vector3(ship.p.x,.062,ship.p.y)
			for side in [-1.,0.,1.]:
				var at:=origin+basis_yaw*Vector3(side*beam*.89,0,.43*direction) if side else hub
				var pose:=Transform3D(basis_yaw if side else jet,at+backtrack)
				multimesh.set_instance_transform(cursor,pose)
				multimesh.set_instance_custom_data(cursor,Color(next,side,power,direction))
				cursor=(cursor+1)%CAPACITY
			multimesh.visible_instance_count=mini(CAPACITY,multimesh.visible_instance_count+3)
			last=next
			next+=INTERVAL
		show()
	foam.set_shader_parameter("elapsed",elapsed)
