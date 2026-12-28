extends Node3D

const Eco=preload("res://demo/ecology.gd")
const FISH:=[Eco.ECHO,Eco.FRECKLE,Eco.WALTZ]
const NAMES:=["涡纹甲片","星斑晶屑","圆舞凝胶"]
const TINT:=["67e3cd","ffca71","c7a2ff"]
const PRODUCT:=["修补套件","浮游饵","急救包"]
const ICON:=["patch","bait4","med"]
const YIELD:=[2,4,1]
const SHORE_CHANCE:=.10
const FISH_CHANCE:=.25
var g

static func lineage(port:int)->int:
	# Prefer the local echo species. Satellite islands without a native
	# school share the lineage of their region's main port.
	for i in FISH.size():
		if Eco.has_port(FISH[i],port):return i
	return Eco.Regions.REGION_ID[port]

static func rolled(parts:Array,chance:float)->bool:
	var rng:=RandomNumberGenerator.new()
	rng.seed=hash(parts)
	return rng.randf()<chance

static func shore_roll(world_seed:int,day:int,port:int,phase:float)->bool:
	# Phase is created once per swimmer and persists in the raid snapshot.
	# Keep this stream independent of wave timings, hit order and turrets.
	return rolled([world_seed,"shore_scale",day,port,phase],SHORE_CHANCE)

func setup(game):
	g=game
	rebuild()

func rebuild():
	for model in get_children():
		remove_child(model)
		model.queue_free()
	for item in g.s.shore_finds:display(item)

func display(item:Dictionary):
	var cluster:=Node3D.new()
	add_child(cluster)
	cluster.position=item.at
	var material:=StandardMaterial3D.new()
	material.albedo_color=Color(TINT[item.kind])
	material.emission_enabled=true
	material.emission=material.albedo_color
	material.emission_energy_multiplier=.85
	var shard:PrimitiveMesh
	match item.kind:
		0:
			var plate:=CylinderMesh.new()
			plate.radial_segments=7
			plate.rings=0
			plate.top_radius=.13
			plate.bottom_radius=.14
			plate.height=.055
			shard=plate
		1:
			var crystal:=PrismMesh.new()
			crystal.size=Vector3(.16,.34,.11)
			shard=crystal
		_:
			var bead:=SphereMesh.new()
			bead.radial_segments=10
			bead.rings=5
			bead.radius=.125
			bead.height=.27
			shard=bead
	shard.material=material
	for j in [-1,0,1]:
		var piece:=MeshInstance3D.new()
		piece.mesh=shard
		piece.position=Vector3(j*.095,.16-absf(j)*.03,0.)
		piece.rotation.z=-j*.53
		if item.kind==0:
			piece.rotation.x=.45
			piece.position.y=.12-j*.035
		if item.kind==2:
			piece.position.y=.26 if j==0 else .115
			piece.position.z=j*.06
		piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cluster.add_child(piece)
	var mote:=MeshInstance3D.new()
	var glint:=BoxMesh.new()
	glint.size=Vector3.ONE*.09
	glint.material=material
	mote.mesh=glint
	mote.position.y=.54
	mote.rotation=Vector3(.52,0.,PI*.25)
	cluster.add_child(mote)

func defeated(foe):
	if g.practice or g.trial.active or g.life.raid<0. or foe.leaving:return
	var port:int=g.sea.state.port
	if not shore_roll(g.s.market_seed,g.day(),port,foe.phase):return
	var at:Vector3=g.life.shore_position(foe.p,.05)
	at.y=maxf(.04,at.y)
	for other in g.s.shore_finds:
		if other.port==port and other.at.distance_squared_to(at)<.64:
			other.amount+=1
			return
	var item:={"at":at,"port":port,"kind":lineage(port),"amount":1}
	g.s.shore_finds.append(item)
	display(item)

func gain(kind:int,amount:int):
	g.s.remnants[kind]+=amount
	g.receipts.gain("scale"+str(kind),NAMES[kind],amount)

func landed(fish_kind:int):
	if g.practice or g.trial.active or g.s.caught<3:return
	var kind:=FISH.find(fish_kind)
	if kind<0:return
	if rolled([g.s.market_seed,"shed",g.s.caught,fish_kind],FISH_CHANCE):gain(kind,1)

func collect():
	if g.s.shore_finds.is_empty() or g.practice or g.trial.active or g.sea.state.afloat:return
	var picked:=false
	for i in range(g.s.shore_finds.size()-1,-1,-1):
		var item=g.s.shore_finds[i]
		if item.port!=g.sea.state.port:continue
		var target:Vector3=item.at+Vector3.UP*.23
		if g.body.position.distance_squared_to(target)>2.56:continue
		var ray:=PhysicsRayQueryParameters3D.create(g.eyes.global_position,target,3,[g.body.get_rid()])
		if get_world_3d().direct_space_state.intersect_ray(ray):continue
		var model:=get_child(i)
		remove_child(model)
		model.queue_free()
		g.s.shore_finds.remove_at(i)
		gain(item.kind,item.amount)
		picked=true
	if picked:g.save_game()

func craft(kind:int)->bool:
	if g.practice or g.trial.active or kind<0 or kind>=FISH.size() or g.s.remnants[kind]<=0:return false
	g.s.remnants[kind]-=1
	match kind:
		0:g.s.patches+=YIELD[kind]
		1:g.s.supply[Eco.PLANKTON]+=YIELD[kind]
		2:g.s.med+=YIELD[kind]
	g.receipts.gain(ICON[kind],PRODUCT[kind],YIELD[kind])
	g.save_game()
	return true
