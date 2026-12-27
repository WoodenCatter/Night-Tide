extends RefCounted

const Parts=preload("res://island/parts.gd")
const RANGE:=14.
const Rules=preload("res://demo/raid_rules.gd")
const LIMIT:=int(float(Rules.TOWER_HP)/Rules.DAMAGE)

static func build(parent:Node3D,item:Dictionary):
	var base:=Parts.new()
	var tint:String=["278194","cc593e","628852"][item.get("finish",0)]
	for j in 4:
		var v:=Vector3.RIGHT.rotated(Vector3.UP,PI*(.25+.5*j))
		base.tube(v*.53+Vector3.UP*.065,Vector3.UP*.47,.082,Parts.STEEL,.126,8)
		base.tube(v*.53,v*.53+Vector3.UP*.121,.156,Parts.DARK,.128,8)
		base.tube(v*.53+Vector3.UP*.116,v*.53+Vector3.UP*.16,.13,Parts.AMBER,.113,8)
	base.tube(Vector3.UP*.18,Vector3.UP*.8,.28,tint,.176,10)
	base.tube(Vector3.UP*.51,Vector3.UP*.69,.248,Parts.SHELL,.23)
	base.tube(Vector3.UP*.74,Vector3.UP*.92,.29,Parts.DARK)
	base.tube(Vector3.UP*.864,Vector3.UP*.907,.304,Parts.AMBER)
	base.finish(parent,"Anchor")
	var pivot:=Node3D.new()
	pivot.name="Pivot"
	parent.add_child(pivot)
	pivot.position=Vector3.UP*1.206
	var cap:=Parts.new()
	var led:="ff7455" if item.get("dents",0)>=LIMIT else Parts.ICE
	cap.box(Vector3(0,0,-.035),Vector3(.59,.554,.647),Parts.SHELL,.122)
	cap.box(Vector3(0,.099,-.056),Vector3(.634,.213,.593),tint,.061)
	cap.box(Vector3(0,.028,.29),Vector3(.452,.254,.085),Parts.DARK,.045)
	cap.tube(Vector3(0,.028,.318),Vector3(0,.028,.365),.099,led)
	for x in [-.316,.316]:
		var a:=Vector3(x,-.062,.0)
		cap.tube(a-Vector3.BACK*.239,a+Vector3.BACK*.36,.14,Parts.DARK)
		cap.tube(a+Vector3.BACK*.3,a+Vector3.BACK*.53,.087,Parts.STEEL)
		cap.tube(a+Vector3.BACK*.434,a+Vector3.BACK*.57,.118,Parts.AMBER)
		cap.tube(a+Vector3.BACK*.57,a+Vector3.BACK*.59,.076,led)
	cap.finish(pivot,"Emitter")
	if item.get("dents",0)>=LIMIT:pivot.rotation.x=.44

static func update(life,item:Dictionary,dt:float):
	var g=life.g
	if item.get("dents",0)>=LIMIT or not g.home.objects.has(item.id):return
	var base:StaticBody3D=g.home.objects[item.id]
	var pivot:Node3D=base.get_node("Pivot")
	var origin:=pivot.global_position
	var cooldown:=maxf(0.,base.get_meta("reload",0.)-dt)
	base.set_meta("reload",cooldown)
	var target=null
	var best:=INF
	for f in life.foes:
		if f.leaving:continue
		var aim:Vector3=f.node.global_position+Vector3.UP*.6
		var cost:=origin.distance_to(aim)
		if cost>RANGE or cost>=best:continue
		if not life.combat.obstacle(origin,aim,[base.get_rid()]).is_empty():continue
		target=f
		best=cost
	if not target:return
	var end:Vector3=target.node.global_position+Vector3.UP*.6
	var heading:=base.to_local(end)-pivot.position
	var angle:=atan2(heading.x,heading.z)
	pivot.rotation.y=rotate_toward(pivot.rotation.y,angle,dt*5.4)
	pivot.rotation.x=clampf(-atan2(heading.y,Vector2(heading.x,heading.z).length()),-.72,.72)
	if cooldown>0. or absf(angle_difference(pivot.rotation.y,angle))>.15:return
	var side:=1 if base.get_meta("right",false) else -1
	var muzzle:=pivot.to_global(Vector3(.316*side,-.062,.59))
	if not life.combat.obstacle(muzzle,end,[base.get_rid()]).is_empty():return
	base.set_meta("reload",.62)
	base.set_meta("right",side<0)
	life.combat.beam(muzzle,end,.026)
	if g.xy().distance_to(item.p)<19.:g.tone(438.,.07)
	target.provoked=item.id
	target.threat=3.3
	life.combat.hit(target,1.,false,item.p)
