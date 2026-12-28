extends Node3D
const FISH:=["圆尾鱼","涡纹回声鱼","藻背鱼","灯纱鱼","霞翼鱼","珊冠鱼","流光带鱼","星斑回声鱼","日伞水母","星环螺","镜吻鱼","琉璃翼鱼","铆钉鱼","梭针鱼","砂瓷贝","钩足虾","砾颚鱼","彩釉鲹","圆舞回声鱼","锚尾鲈"]
const Eco=preload("res://demo/ecology.gd")
const EchoStock=preload("res://demo/echo_stock.gd")
const Tackle=preload("res://demo/tackle.gd")
const BAIT:=Eco.BAITS
var toxic_catch:=false
const VALUE:=[2,15,3,3,3,4,6,15,4,6,3,5,3,4,3,3,4,6,15,6]
const WING:=4
const ECHO:=1
const MAX_BONUS:=10

# Prices use the same hundredths of a kilogram shown on the catch card.
func price(f:Dictionary)->int:
	if Eco.toxic(f):return 0
	var base:int=VALUE[f.kind]
	if not Eco.is_echo(f.kind):return base
	var units:=roundi(f.kg*100.)
	return base+clampi((units/50-3)*2,0,MAX_BONUS)

func price_label(kind:int)->String:
	if Eco.is_echo(kind):return "%d – %d CR"%[VALUE[kind],VALUE[kind]+MAX_BONUS]
	return "%d CR"%VALUE[kind]

const CLUE:=["沙地浅水 · 全天 · 任意基础饵","西岬礁口 · 浮游饵或基础饵","北侧潮池 · 白天用藻团","西侧内湾 · 入夜用夜光虾","弧沙湾 · 晨昏用基础饵或浮游饵","鸥岩岛 · 拟饵或藻团","鸥岩岛 · 入夜用夜光虾","鸥岩西礁 · 晨昏浮游饵","东侧小湾 · 日间浮游饵","鸥岩东礁 · 夜间虾饵","琉璃湾东滩 · 白天藻团","琉璃湾东滩 · 深夜夜光虾","断堤旧桩 · 基础饵或藻团","断堤沙嘴 · 浮游饵或拟饵","琉璃湾泻湖 · 白天沉浮游饵","断堤回水湾 · 夜间虾饵","碎贝滩 · 基础饵近底","蓝浪礁 · 晨昏鱼肉条","三拍湾 · 晨昏浮游饵","沉桩口 · 夜间鱼肉条"]
# Index into the island's named, walkable landmarks (two species share a shore).
const SPOTS:=[3,2,4,3,3,7,7,7,6,7,7,7,7,7,7,7,7,7,7,7]
const HOURS:=["全天","全天","06:00 – 18:00","18:00 – 06:00","06:00 – 09:00  /  16:00 – 18:00","全天","18:00 – 06:00","05:00 – 10:00  /  16:00 – 20:00","06:00 – 18:00","18:00 – 06:00","06:00 – 18:00","22:00 – 04:00","全天","05:00 – 09:00  /  15:00 – 20:00","06:00 – 18:00","18:00 – 06:00","全天","05:00 – 08:00  /  17:00 – 21:00","04:00 – 07:00  /  17:00 – 23:00","18:00 – 02:00"]
const DIRECTIONS:=["向西轻抛，落在沙滩边的浅水里","白天留意西岬的背鳍，等银鱼靠岸","西池藻背鱼可食，东池个体带毒","夜间找虾群，试饵两次后等漂沉没","在弧沙湾向西，把基础饵抛进跃鱼的水花","从南岸乘船到鸥岩岛，在礁滩抛拟饵","在鸥岩岛入夜后用夜光虾","晨昏在鸥岩西礁找断续的银斑","白天在东侧小湾找漂浮的金伞","夜访鸥岩东礁，留意水下双环","东滩找银白刮痕，让藻团沉下","夜钓虾影湾，留意双闪和两次短冲","旧桩北侧静等，连续点漂后再提","西岸泡沫外缘，追白色尾环","东侧泻湖找细泡，等瓷壳自己张开","向西抛入回水湾，留意扇尾倒弹","东南岸等砂尘腾起，沉饵静置","西南礁边轻带，首冲放线","西南回流处，等三下点漂","东南沉桩慢带，留意折返"]
var g
var shoal=preload("res://demo/shoal.gd").new()
var motion=preload("res://demo/fish_motion.gd").new()
var leader:Array[MeshInstance3D]=[]
var spray:Array[MeshInstance3D]=[]
var spray_start:=Vector3.ZERO
var spray_age:=1.
var splash_force:=0.
var flex_rate:=0.
var returning:=false
var landing:={}
var last_fish:={}
var pool_return=null
var previous_take:=-100.
var lure:MeshInstance3D
const CARD_TIME:=4.2
const FADE_TIME:=.62
var landed_timer:=0.
const RELEASE_HOLD:=.85
var release_time:=-1.
var escape_age:=-1.
var escape_start:=Vector3.ZERO
var escape_end:=Vector3.ZERO
var feeding=preload("res://demo/feeding.gd").new()
var gilded:=false
var resident=null
var feeding_id:=-1
var feeding_cycle:=-1
var float_tip:MeshInstance3D
var line_segments:Array[MeshInstance3D]=[]
var rod_segments:Array[MeshInstance3D]=[]
var spool:=preload("res://demo/baitcaster.gd").new()
var guides:Array[MeshInstance3D]=[]
const GUIDE_IDS:=[0,2,5,8]
var ripple:MeshInstance3D
var ripple_age:=1.
var hooked:MeshInstance3D
var catch_models:Array[MeshInstance3D]=[]
var pole_tip:=Vector3.ZERO
enum {IDLE, WAITING, BITE, REEL, WINDUP}
const WINDUP_DELAY:=.18
const THROW_TIME:=1.1
const TAP_LIMIT:=7.
const BASIC_RANGE:=12.
const UPGRADED_RANGE:=Tackle.RANGE_M[0]
const MIN_DEPTH:=.16
const BANK_REACH:=3.25
const SAMPLE_STEP:=.2
const GRAVITY:=9.81
const RUN_INTERVAL:=[2.8,2.35,3.2,1.95,1.67,2.85,1.79,2.25,3.6,2.86,2.65,1.8,2.9,1.55,3.4,1.6,3.1,2.6,2.45,3.2]
const RUN_DURATION:=[.45,.88,1.04,.54,.49,.59,.84,.78,.35,1.24,0.47,0.59,0.64,0.41,0.46,0.39,0.92,1.12,0.73,1.35]
var length_cm:=0.
var weight_kg:=0.
var cast_distance:=0.
var flight:=0.
var launch:=Vector3.ZERO
var direction:=Vector3.ZERO
var shore:=Vector3.ZERO
var next_run:=0.
var run_left:=0.
var side_sign:=1.
var slack:=0.
var nibbles:=[]
var dip:=0.
var strength:=0.
var charge:=0.
var flex:=0.
var reel_click:=0.
var pole:Node3D
var state:=0
var wait:=0.
var chosen:=0
var tension:=0.
var progress:=0.
var elapsed:=0.
var target:=Vector3.ZERO
var assist:=true
var clutch_ready:=false
var clutch_flash:=0.
var castable:=false
var cast_problem:=""
var near_bank:=false
var water_band:=Vector2.ZERO
var depth_at_aim:=0.
var aim:=Vector3.ZERO
var burst:=false
var show_rod:=false
var snag:=false
var recovered:MeshInstance3D
var hoist:=0.
var observing:=false
var normal_fov:=62.
var view_scale:=1.
var current:=0

func model(kind:int):
	return shoal.create(kind)

func shaft(parent:Node,a:Vector3,b:Vector3,w:float,tone:String):
	var tube:=CylinderMesh.new()
	tube.height=a.distance_to(b)
	tube.top_radius=w*.61
	tube.bottom_radius=w
	var o=g.decor.piece(parent,tube,(a+b)*.5,tone)
	o.quaternion=Quaternion(Vector3.UP,(b-a).normalized())
	return o

func setup(game):
	g=game
	normal_fov=g.eyes.fov
	var parts=g.hands.Kit.new()
	parts.laser()
	recovered=parts.finish(self,"LostLaser")
	recovered.hide()
	for k in FISH.size():
		var fish=model(k)
		fish.hide()
		add_child(fish)
		catch_models.append(fish)
	feeding.setup(self)
	pole=Node3D.new()
	g.eyes.add_child(pole)
	shaft(pole,Vector3(.34,-.38,-.41),Vector3(.32,-.218,-.65),.027,"bc7945")
	# The handle pivots inside the glove instead of swinging around the camera.
	var grip:=Node3D.new()
	pole.add_child(grip)
	grip.position=Vector3(.33,-.287,-.555)
	grip.rotation.x=.61
	var glove=g.hands.Kit.new()
	glove.box(Vector3(.032,-.026,.106),Vector3(.136,.147,.205),"213749",.039)
	glove.box(Vector3(.032,-.026,.085),Vector3(.147,.153,.036),"f7a840",.04)
	glove.box(Vector3(.022,-.017,0),Vector3(.115,.103,.122),"304b60",.028)
	for j in 4:
		glove.box(Vector3(-.019,.004,.04-j*.027),Vector3(.058,.078,.025),"425f72",.015)
	glove.box(Vector3(.019,.031,-.009),Vector3(.052,.044,.079),"233a4c",.013,.22)
	glove.box(Vector3(.019,.053,-.009),Vector3(.035,.006,.039),"567285",.002,.22)
	glove.finish(grip,"Glove",true)
	for i in 9:
		var part=shaft(pole,Vector3.ZERO,Vector3.UP,lerpf(.014,.005,i/8.),"ffad45" if i in [2,7,8] else "223748")
		part.mesh.top_radius=part.mesh.bottom_radius*.92
		rod_segments.append(part)
		var wire=g.decor.box(self,Vector3.ZERO,Vector3.ONE,"ffdfb5")
		wire.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		line_segments.append(wire)
	for i in 6:
		var thread=g.decor.box(self,Vector3.ZERO,Vector3.ONE,"cfdfd4")
		thread.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		leader.append(thread)
	var bead:=SphereMesh.new()
	bead.radial_segments=6
	bead.rings=3
	for i in 12:
		var droplet=g.decor.piece(self,bead,Vector3.ZERO,"d2fff6")
		droplet.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		spray.append(droplet)
	var bead_lure:=SphereMesh.new()
	bead_lure.radial_segments=7
	bead_lure.rings=4
	lure=g.decor.piece(self,bead_lure,Vector3.ZERO,"dfbe75")
	lure.scale=Vector3(.052,.028,.039)
	lure.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pole.add_child(spool)
	# A baitcasting reel sits above the blank on a fixed saddle.
	var mount=g.hands.Kit.new()
	mount.tube(Vector3(.325,-.236,-.624),Vector3(.317,-.208,-.664),.028,"233a4c")
	for side in [-1.,1.]:
		var upper:=spool.position+Vector3(.044*side,0,0)
		mount.tube(Vector3(.32,-.214,-.65),upper,.013,"304b60",.009)
	mount.finish(pole,"ReelSeat",true)
	for i in GUIDE_IDS:
		var cord=g.decor.box(pole,Vector3.ZERO,Vector3.ONE,"c7ece8")
		cord.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		guides.append(cord)
		var guide=g.hands.Kit.new()
		var r:float=.016-i*.00095
		guide.tube(Vector3(0,.43,0),Vector3(0,.43,r*1.6),.003,"cba15c")
		guide.tube(Vector3(0,.401,r*1.75),Vector3(0,.46,r*1.75),r,"304c5b",-1.,12,r*.68)
		guide.finish(rod_segments[i],"Guide",true)
	pole.hide()
	float_tip=MeshInstance3D.new()
	float_tip.mesh=SphereMesh.new()
	add_child(float_tip)
	float_tip.scale=Vector3(.13,.24,.13)
	float_tip.material_override=g.decor.paint("ff6242")
	shaft(float_tip,Vector3.UP*.2,Vector3.UP*.69,.24,"fff4c4")
	var tip=shaft(float_tip,Vector3.UP*.69,Vector3.UP*.98,.2,"ff8c38")
	tip.material_override.emission_enabled=true
	tip.material_override.emission=Color("ffd39c")
	ripple=MeshInstance3D.new()
	var ring:=TorusMesh.new()
	ring.inner_radius=.936
	ring.outer_radius=1.
	ring.rings=48
	ring.ring_segments=6
	ripple.mesh=ring
	ripple.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat:=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	ripple.material_override=mat
	add_child(ripple)
	refresh_tackle()
	reset()

func refresh_tackle():
	var tier:=Tackle.level(g.s)
	spool.trim.albedo_color=Color(Tackle.TINT[tier])
	spool.clutch.visible=tier==4
	for i in rod_segments.size():
		var trim:bool=i in [2,7,8] or (tier>=3 and i==4)
		var color:String=Tackle.TINT[tier] if trim else ("253e61" if tier==4 else "223748")
		rod_segments[i].material_override=g.decor.paint(color)

# Fade out glare with the visor zoom. Observation never moves the camera or the shoal.
func observe_step(dt:float):
	var blocked:bool=not show_rod or g.menu.visible or g.in_map or g.life.scene_mode
	if blocked or state not in [IDLE,WINDUP,WAITING]:observing=false
	var target_scale:=.51 if observing else 1.
	if view_scale==target_scale:return
	view_scale=move_toward(view_scale,target_scale,dt*2.55) if not blocked else 1.
	g.water.material_override.set_shader_parameter("polarization",clampf((1.-view_scale)/.49,0.,1.))
	var angle:=tan(deg_to_rad(normal_fov)*.5)
	g.eyes.fov=normal_fov if view_scale==1. else rad_to_deg(2.*atan(angle*view_scale))

# -1 is the original free drift. Shallow pools collapse all three settings.
var rig:=-1
func rig_label()->String:
	return "随流" if rig<0 else Eco.LAYER_NAME[rig]

func switch_rig():
	if not show_rod or state!=IDLE or g.s.caught<3:return
	rig=(rig+2)%4-1
	g.tone(390.+70.*rig,.052)
	g.note("钓组  ·  "+rig_label()+"    /    G 换水层")

func layer_gap(k:int)->int:
	if rig<0 or depth_at_aim<1.:return 0
	return absi(rig-Eco.LAYERS[k])

func hook_depth()->float:
	if rig<0 or depth_at_aim<1.:return .245
	return minf([.18,.55,.91][rig],depth_at_aim-.14)

var run_count:=0
var turned:=false
var second_run:=false
var inspecting:=false
var tug_start:=-1.
var tug_from:=Vector3.ZERO
var tug_to:=Vector3.ZERO

func needs_pull(f,bait:int,q:Vector2)->bool:
	if not f or f==feeding.tag.fish:return false
	return Eco.interest(f.kind,bait,f.on_path(q),feeding.patches[f.site_id].active,false,true)<Eco.TAKE

func can_tug()->bool:
	return state==WAITING and not snag and g.s.caught>=3 and elapsed>=flight+.35 and tug_start<0. and wait>3.1 and target.distance_to(shore)>.16

func tug():
	if not can_tug():return
	tug_from=target
	tug_to=target.move_toward(shore,.46)
	for i in range(1,6):
		if motion.floor_at(tug_from.lerp(tug_to,i*.2))>-.12:return
	tug_start=elapsed
	if inspecting or chosen in Eco.CHASERS:
		inspecting=false
		wait=maxf(3.,wait-.85)
		motion.cruise=maxf(motion.time+.35,motion.cruise-.85)
	elif chosen==Eco.FAN:
		wait+=2.15
		motion.cruise+=2.15
	elif chosen in [Eco.KELP,Eco.CROWN,Eco.SUNBELL,Eco.MIRROR,Eco.RIVET,Eco.SHINGLE]:
		wait+=1.4
		motion.cruise+=1.4
	g.tone(273.,.06)

func reset():
	run_count=0
	turned=false
	second_run=false
	inspecting=false
	tug_start=-1.
	snag=false
	hoist=0.
	recovered.hide()
	observing=false
	escape_age=-1.
	release_time=-1.
	state=IDLE
	gilded=false
	toxic_catch=false
	resident=null
	feeding_id=-1
	float_tip.hide()
	lure.hide()
	ripple.hide()
	ripple_age=1.
	for wire in line_segments:wire.hide()
	for wire in leader:wire.hide()
	for drop in spray:drop.hide()
	spray_age=1.
	float_tip.rotation=Vector3.ZERO
	float_tip.scale=Vector3(.13,.24,.13)
	if is_instance_valid(motion.fish):motion.fish.hide()
	if is_instance_valid(hooked):
		hooked.hide()
		hooked=null
	pole.rotation=Vector3.ZERO
	pole.visible=show_rod
	flex=0.
	flex_rate=0.
	returning=false
	progress=0.
	tension=0.
	clutch_ready=false
	clutch_flash=0.
	charge=0.
	burst=false
	dip=0.
	bend_rod()

func hint()->String:
	if snag and state==BITE:return "线挂住了    ·    按住左键慢慢收线"
	if snag and state==REEL:return "打捞中" if progress>=1. else "按住左键收线    ·    右键放弃"
	var bait_name:String=BAIT[g.s.bait]
	if g.s.bait:bait_name+=" ×%d"%g.s.supply[g.s.bait]
	if g.s.caught>=3 and state==IDLE and castable:bait_name+="   ·   G "+rig_label()
	match state:
		WINDUP:return "松开左键抛竿    ·    右键取消" if castable else cast_problem
		WAITING:
			if elapsed<flight:return "抛投中    %.1f m"%cast_distance
			if chosen==Eco.FAN:
				if tug_start>=0. and elapsed-tug_start<2.:return "瓷壳紧闭    ·    等它重新张开"
				if wait>1.85:return "砂瓷贝正在滤食    ·    让饵静置"
			if chosen==Eco.WALTZ and wait<2.45:return "三拍点漂    ·    等浮漂沉下再提竿"
			if chosen==Eco.SHINGLE and wait<1.83:return "缓慢压漂    ·    等它吞下"
			if can_tug():
				if inspecting:return "它跟着饵转圈    /    X 轻带一下，再停住"
				return "等漂下沉   /   X 轻带   /   按住 C 观察   /   右键收竿"
			if tug_start>=0. and elapsed-tug_start<1.:return "轻带后停住    ·    留意浮漂"
			if dip>0.:return "鱼在试饵   ·   先别提竿"
			return "等浮漂完全下沉    /    "+("松开 C 退出" if observing else "按住 C 观察")+"    /    右键收竿"
		BITE:return "浮漂下沉！    左键提竿"
		REEL:
			if clutch_flash>0.:return "自动泄力  ·  松开左键"
			if slack>.38 and not burst:return "线松了！按住左键收紧"
			if tension>.72:return "拉力过大！松开左键"
			if burst and chosen==Eco.ANCHOR:return "锚尾鲈折返    ·    准备收紧" if turned else "向桩下猛冲    ·    放线等它调头"
			if burst and chosen==Eco.GLAZE and run_count==1:return "彩釉鲹长冲    ·    松开放线"
			if burst and chosen==Eco.WALTZ and second_run:return "第一拍冲刺    ·    留力应对第二拍"
			if burst and chosen==Eco.HOOKFOOT:return "钩足虾倒弹    ·    松开放线"
			if burst and chosen==Eco.FAN:return "砂瓷贝合壳    ·    松开放线"
			if burst:return "鱼在冲刺   ·   松开放线"
			if next_run<.42:return "鱼要发力了   ·   准备放线"
			return "按住左键收线"
	if castable:
		var info:=feeding_tip()
		if observing:
			if observation():return "Q 换饵    /    G 水层  ·  "+rig_label()+"    /    松开 C 退出观察"
			if info=="":info="看鱼头方向，向前留半米"
			if depth_at_aim<1.:info="浅水通层  ·  "+info
			return "%s   /   %s   /   松开 C 退出"%[bait_name,info]
		if info!="":return "%s    /    Q 换饵    /    %s"%[bait_name,info]
		if g.s.caught>=3:return "%s   /   Q 换饵   /   按住 C 观察   /   轻抛 %.1f m"%[bait_name,cast_distance]
	return "%s    /    Q 换饵    /    %s"%[bait_name,"轻抛 %.1f m   ·   长按蓄力"%cast_distance if castable else cast_problem]

func rod_range()->float:
	return Tackle.RANGE_M[Tackle.level(g.s)] if g.s.rod else BASIC_RANGE

func bite_window()->float:
	if g.s.caught<3:return 2.8
	return 1.65+(Tackle.BITE_EXTRA if Tackle.level(g.s)>=3 else 0.)

func aim_water() -> void:
	var p:Vector3=g.eyes.global_position
	var d:Vector3=-g.eyes.global_basis.z
	var origin:Vector2=g.xy()
	var flat:=Vector2(d.x,d.z)
	var heading:=flat.normalized()
	var limit:=rod_range()
	# A short click reaches the crosshair up to seven metres. Charging always
	# starts there, so the landing marker never jumps backwards on a long press.
	var tap:=clampf(p.y*flat.length()/maxf(.03,-d.y),2.,TAP_LIMIT)
	cast_distance=lerpf(tap,limit,charge)
	var q:=origin+heading*cast_distance
	aim=Vector3(q.x,0.,q.y)
	castable=false
	near_bank=false
	water_band=Vector2.ZERO
	depth_at_aim=-g.land.height(q)
	if g.sea.state.afloat:
		near_bank=absf(g.sea.speed)<.2 and d.y<.1
		castable=near_bank and depth_at_aim>.55
		for i in range(1,ceili(cast_distance/.5)):
			if g.land.height(origin+heading*(i*.5))>0.:
				castable=false
				break
		cast_problem="停船，朝开阔水面抛竿"
		return
	if not g.body.is_on_floor():
		cast_problem="先站稳再抛竿"
		return
	var ground:float=g.land.height(origin)
	if ground<-.32:
		cast_problem="水太深了，先退回岸边"
		return
	# Measure the bank along the cast, not the distance to an arbitrary
	# nearby pool. Higher banks have a horizontal slope below the lip.
	var reach:=BANK_REACH+clampf(ground*.45,0.,1.75)
	var start:=-1.
	var end:=limit
	var previous:=ground
	var samples:=ceili(limit/SAMPLE_STEP)
	for i in range(samples+1):
		var metres:=i*SAMPLE_STEP
		var bottom:float=g.land.height(origin+heading*metres)
		if not near_bank:
			if metres>reach:
				cast_problem="靠近岸边，朝近处水面抛竿"
				return
			if bottom>0.:
				previous=bottom
				continue
			near_bank=true
		# Only the first connected body of water is reachable. A float
		# cannot be retrieved over an intervening sandbar or pond rim.
		if start<0.:
			if bottom< -MIN_DEPTH:
				start=0. if i==0 else metres-SAMPLE_STEP*inverse_lerp(bottom,previous,-MIN_DEPTH)
			elif bottom>.05:
				end=metres-SAMPLE_STEP
				break
		elif bottom>= -MIN_DEPTH:
			end=metres-SAMPLE_STEP*inverse_lerp(bottom,previous,-MIN_DEPTH)
			break
		previous=bottom
	if d.y>=.1:
		cast_problem="压低竿尖，对准水面"
		return
	if start>=0. and end>=tap:
		water_band=Vector2(maxf(tap,start)-tap,end-tap)/(limit-tap)
	if cast_distance>end:
		cast_problem="越过了水域，低头近抛" if end<=tap else "越过了水域，等蓄力条回落"
		return
	if depth_at_aim<=MIN_DEPTH or start<0. or cast_distance<start:
		cast_problem="落点太浅，蓄力抛远一点" if start>=0. else "水域太浅，换个方向"
		return
	# Even if the float clears the bank, the line must clear it on the return.
	for i in range(1,ceili(cast_distance/SAMPLE_STEP)):
		var t:=i*SAMPLE_STEP/cast_distance
		if g.land.height(origin.lerp(q,t))>=p.y*(1.-t):
			cast_problem="前方地势遮挡，向岸边移动"
			return
	if g.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p,aim,2,[g.body.get_rid()])):
		cast_problem="鱼线被挡住了，换个方向"
		return
	cast_problem=""
	castable=true

func reel_color()->String:
	if state==BITE:return g.belt.GOLD
	if state!=REEL:return ""
	if snag:return g.belt.MINT
	if tension>.72 or slack>.38:return g.belt.RED
	if burst or next_run<.42 or clutch_flash>0.:return g.belt.GOLD
	return g.belt.MINT

func bend_rod():
	const GRIP=Vector3(.33,-.287,-.555)
	pole.position=GRIP-pole.basis*GRIP
	var base:=Vector3(.32,-.218,-.65)
	var prev:=base
	var sway:=0.
	if state==REEL:
		var local:=pole.to_local(float_tip.position)
		sway=clampf(local.x*.047,-.17,.17)
	for i in rod_segments.size():
		var t:=float(i+1)/rod_segments.size()
		var end:=base+Vector3(-.08*t+sway*t*t,.408*t-flex*t*t,-1.03*t)
		var piece:=rod_segments[i]
		piece.position=(prev+end)*.5
		piece.quaternion=Quaternion(Vector3.UP,(end-prev).normalized())
		piece.scale.y=prev.distance_to(end)+.001
		prev=end
	# Thread from the drum over the rod through each moving guide.
	var clutch_tone:String=g.belt.MINT if clutch_ready else (g.belt.GOLD if clutch_flash>0. else "39546a")
	spool.indicate(reel_color(),clutch_tone)
	prev=spool.position+spool.OUTLET
	for j in GUIDE_IDS.size():
		var idx:int=GUIDE_IDS[j]
		var tip:=rod_segments[idx].transform*Vector3(0,.43,(.016-idx*.00095)*1.75)
		var wire:=guides[j]
		wire.position=prev.lerp(tip,.5)
		wire.quaternion=Quaternion(Vector3.UP,(tip-prev).normalized())
		wire.scale=Vector3(.0016,prev.distance_to(tip),.0016)
		prev=tip
	pole_tip=pole.to_global(prev)

func draw_line_to_float():
	var sag:float=minf(.56,pole_tip.distance_to(float_tip.position)*.043)*(1.-tension)
	curve(line_segments,pole_tip,float_tip.position,sag,.005,.95)
	lure.visible=state==WAITING and elapsed>=flight
	if lure.visible:
		var sink:=smoothstep(0.,.58+maxf(0.,motion.hook-.245)*1.1,elapsed-flight)
		var bait:=Vector3(target.x,maxf(-.42,g.land.height(Vector2(target.x,target.z))+.04),target.z) if snag else motion.bait_point(target)
		lure.position=float_tip.position.lerp(bait,sink)
		lure.rotation.y=elapsed*.82
		curve(leader,float_tip.position,lure.position,.011,.002)
	if snag and state in [BITE,REEL]:
		curve(leader,float_tip.position,recovered.position,.006,.004)
	elif state in [BITE,REEL]:
		var span:=float_tip.position.distance_to(motion.mouth)
		curve(leader,float_tip.position,motion.mouth,maxf(0.,motion.LEADER-span)*.24,.003)

func curve(pieces:Array[MeshInstance3D],a:Vector3,b:Vector3,sag:float,width:float,min_pixels:=0.):
	# Preserve the distant line at full casting range without thickening the
	# submerged leader. Use the current FOV while the visor zooms.
	var per_metre:=0.
	if min_pixels>0.:
		var height:=maxf(1.,get_viewport().get_visible_rect().size.y)
		per_metre=min_pixels*2.*tan(deg_to_rad(g.eyes.fov*.5))/height
	var prev:=a
	for i in pieces.size():
		var t:=float(i+1)/pieces.size()
		var end:=a.lerp(b,t)-Vector3.UP*(4.*t*(1.-t)*sag)
		var diff:=end-prev
		var wire:=pieces[i]
		wire.visible=diff.length_squared()>.000001
		if wire.visible:
			wire.position=prev+diff*.5
			wire.quaternion=Quaternion(Vector3.UP,diff.normalized())
			var thickness:=width
			if per_metre>0.:thickness=maxf(width,per_metre*wire.position.distance_to(g.eyes.global_position))
			wire.scale=Vector3(thickness,.001+diff.length(),thickness)
		prev=end

func in_season(kind:int,ahead:=0.)->bool:
	var minute:=fposmod(g.minute()+ahead,1440.)
	return Eco.in_hours(kind,minute)

func habitat(q:Vector2,kind:int)->bool:
	if kind>=Eco.FRECKLE:return feeding.visitor_site(kind,Eco.Regions.local_port(q)).distance_to(q)<3.8
	if Eco.Regions.local_port(q) in [Eco.Regions.GLASS,Eco.Regions.MOON,Eco.Regions.PRISM]:return kind==Eco.LANTERN
	if Eco.Regions.local_port(q) in [Eco.Regions.YARD,Eco.Regions.BELL]:return kind==Eco.PEBBLE
	if Eco.outer(kind) or Eco.gull(q):return Eco.outer(kind) and Eco.gull(q)
	if kind==WING:return q.distance_to(Vector2(-38,10))<2.5
	if kind==2:return Eco.grass(q)
	if kind==3:return Eco.inlet(q)
	var deep:bool=g.land.height(q)<-2.2 or Eco.reef(q)
	return deep if kind==1 else not deep

func target_port(kind:int)->int:
	return Eco.port_for(kind,g.sea.state.port,g.sea.state.waypoint)

func site_label(kind:int,port:int)->String:
	if port<1:return ""
	var q:=feeding.visitor_site(kind,port)
	for site in Eco.Regions.SITES[port]:
		if site[0]==q:return site[1]
	return ""

func tracking_hint(kind:int)->String:
	var tip:String=DIRECTIONS[kind]
	var port:=target_port(kind)
	if port!=Eco.PORT[kind]:
		tip=Eco.Regions.PLACE[port]+" · "+site_label(kind,port)+"    "+Eco.LAYER_NAME[Eco.LAYERS[kind]]
	if not in_season(kind):tip="出没时间  "+HOURS[kind]
	elif g.s.supply[g.s.bait]<=0:tip="鱼饵用完了，按 J 选择鱼饵"
	elif not Eco.possible(kind,g.s.bait):tip=Eco.recommendation(kind,g.s.supply)+"，按 J 查看"
	return "%s   ·   %s"%[FISH[kind],tip]

func aim_advice(kind:int)->String:
	if g.s.caught<3:return "试钓中"
	if not in_season(kind):return "时段不符"
	if kind!=WING and not Eco.possible(kind,g.s.bait):return "需要换饵"
	var pool_issue:String=feeding.pool_problem(Vector2(aim.x,aim.z),g.s.bait)
	if pool_issue!="":return pool_issue
	if feeding.alarm_at(Vector2(aim.x,aim.z)):return "鱼群受惊 · 稍等再抛"
	if kind>=Eco.FRECKLE:
		var port:=target_port(kind)
		if port!=Eco.PORT[kind] and not habitat(Vector2(aim.x,aim.z),kind):return site_label(kind,port)
		if not habitat(Vector2(aim.x,aim.z),kind):return ["鸥岩或琉璃湾西礁","东侧小湾","鸥岩东礁","琉璃湾东滩","琉璃湾东滩","断堤旧桩","断堤沙嘴","琉璃湾泻湖","断堤回水湾","琉璃湾东南碎贝滩","琉璃湾西南蓝浪礁","断堤西南三拍湾","断堤东南沉桩口"][kind-Eco.FRECKLE]
		var visitor=feeding.select_fish(Vector2(aim.x,aim.z),g.s.bait)
		return "钓点合适" if visitor and visitor.kind==kind else ("瞄准觅食的鱼影" if kind in [Eco.MIRROR,Eco.RIVET] else "留意过境生物")
	if kind==WING:
		if not Eco.possible(kind,g.s.bait) or g.s.supply[g.s.bait]<=0:return "换用基础饵"
		var patch=feeding_match(Vector2(aim.x,aim.z),g.s.bait)
		if patch and patch.kind==WING:return "钓点合适"
		return "等霞翼鱼跃出水面" if habitat(Vector2(aim.x,aim.z),kind) else "瞄准跃鱼水花"
	var feeding_here=feeding_match(Vector2(aim.x,aim.z),g.s.bait)
	if feeding_here:return "钓点合适" if feeding_here.kind==kind else "其他鱼群在觅食"
	if kind==ECHO and g.s.bait==Eco.PLANKTON and not Eco.reef(Vector2(aim.x,aim.z)):return "去西岬礁口"
	if kind==ECHO and Eco.reef(Vector2(aim.x,aim.z)) and g.s.bait==Eco.PLANKTON and species(Vector2(aim.x,aim.z),g.s.bait)<0:return "等下一波鱼影"
	if kind==ECHO and EchoStock.pressure(g.s,Vector2(aim.x,aim.z))>=3.:return "鱼群稀疏 · 试试别处"
	if habitat(Vector2(aim.x,aim.z),kind):return "钓点合适"
	return ["试试浅水","试试深水","偏离潮池","偏离内湾","","前往鸥岩岛","前往鸥岩岛"][kind]

func feeding_match(q:Vector2,bait:int):
	var pick=feeding.select_fish(q,bait)
	return feeding.site(pick) if pick else null

func float_food_tip(q:Vector2)->String:
	if Eco.reef(q):return "礁口暂时没有鱼影"
	for k in [Eco.FRECKLE,Eco.SUNBELL,Eco.WING,Eco.SHUTTLE,Eco.FAN,Eco.WALTZ]:
		if not habitat(q,k):continue
		if not in_season(k):return FISH[k]+"  ·  "+HOURS[k]
		return "等跃鱼的水花" if k==Eco.WING else "留意"+FISH[k]+"过境"
	return "浮游饵  ·  去西岬礁口或等浮游群"

func observation():
	if not observing or state!=IDLE or not castable or g.s.caught<3:return null
	var q:=Vector2(aim.x,aim.z)
	# Identification follows the visible body, independently of the equipped bait.
	# A future visit or a hidden model must never show up in the viewer.
	var gap:=2.1*2.1
	var seen=null
	if feeding.tag.nearby(q):return feeding.tag.fish
	for p in feeding.patches:
		if p.fright>0. or p.gathering or (p.visitor and not p.active):continue
		for f in p.residents:
			if f.incoming or not f.mesh.visible or f.mesh.position.y< -1.46:continue
			var dist:float=f.distance_squared(q)
			if dist>=gap:continue
			gap=dist
			seen=f
	return seen

func feeding_tip()->String:
	if g.s.caught<3 or not castable:return ""
	var q:=Vector2(aim.x,aim.z)
	var bait:int=g.s.bait if g.s.supply[g.s.bait]>0 else 0
	var pool_issue:String=feeding.pool_problem(q,bait)
	if pool_issue!="":return pool_issue
	if feeding.alarm_at(q):return "鱼群受惊 · 稍等再抛"
	if feeding.tag.nearby(q):return "橙色闪光  ·  回声鱼" if feeding.tag.accepts(bait) else "橙色闪光  ·  试试拟饵"
	if bait==Eco.PLANKTON and not Eco.reef(q) and not (feeding.select_fish(q,bait) or feeding.nearest(q,true)):return float_food_tip(q)
	if Eco.red_pool(q) and in_season(Eco.KELP):return "绯膜藻  ·  藻背鱼有毒"
	if Eco.reef(q) and feeding.hunter.phase>=0. and feeding.hunter.phase<6.:
		return "风帆鱼过境 · 看近岸"
	var pick=feeding.select_fish(q,bait)
	if pick:
		var site=feeding.site(pick)
		var gold:bool=site.gold and pick.slot==0
		if site.rush:return "近岸抢食 · "+("鎏金" if gold else "")+"回声鱼"
		var direct:bool=pick.on_path(q)
		if observing and layer_gap(pick.kind)>0:return FISH[pick.kind]+"  ·  偏好"+Eco.LAYER_NAME[Eco.LAYERS[pick.kind]]
		if needs_pull(pick,bait,q):return "轻带后停  ·  "+FISH[pick.kind]+"  "+pick.estimate()
		if pick.kind>=Eco.FRECKLE:return Eco.rarity(pick.kind)+"  ·  "+FISH[pick.kind]+"  "+pick.estimate()
		if observing and direct:
			return ("鎏金" if gold else "")+FISH[pick.kind]+" · "+pick.estimate()
		var mode:="迎面" if direct else "觅食"
		return mode+" · "+("鎏金" if gold else pick.size_hint)+FISH[pick.kind]
	var patch=feeding.nearest(q)
	if patch and not Eco.possible(patch.kind,bait):
		return "鱼群  ·  "+Eco.recommendation(patch.kind,g.s.supply)
	var coming=feeding.nearest(q,true)
	if coming:return Eco.CUES[coming.kind]
	if bait==Eco.PLANKTON:return "礁口  ·  回声鱼滤食" if species(q,bait)==ECHO else float_food_tip(q)
	if Eco.grass(q) and in_season(Eco.KELP):return "西池  ·  藻背鱼"
	return ""

func species(q:Vector2,bait:int)->int:
	var port:=Eco.Regions.local_port(q)
	if bait==Eco.STRIP:
		if port==0 and not Eco.grass(q):return Eco.LANTERN if g.night() and Eco.inlet(q) else Eco.PEBBLE
		if port==1 and g.night():return Eco.RIBBON
		if port==Eco.Regions.GLASS and g.night() and Eco.in_hours(Eco.LANTERN,g.minute()) and q.distance_to(Eco.Regions.GLASS_CENTER+Vector2(13.,-21.))<3.:return Eco.LANTERN
		return -1
	if port in [Eco.Regions.GLASS,Eco.Regions.MOON,Eco.Regions.PRISM]:
		if g.night():return Eco.LANTERN if bait in [1,3] else -1
		return Eco.MIRROR if bait in [1,2] else -1
	if port in [Eco.Regions.YARD,Eco.Regions.BELL]:
		if bait in [1,2,3]:return Eco.RIVET
		return Eco.PEBBLE if bait==0 else -1
	if port<0 and absf(q.x)>110.:return -1
	if Eco.gull(q):
		if g.night() and (bait==3 or (bait==1 and randf()<.48)):return Eco.RIBBON
		return Eco.CROWN if bait in [0,1,2] else -1
	if Eco.grass(q):return Eco.KELP if feeding.select_fish(q,bait) else -1
	if g.s.caught<2:return g.s.caught
	var bay:=habitat(q,3) and in_season(3)
	var deep:=habitat(q,1)
	if bait==Eco.PLANKTON:return ECHO if Eco.reef(q) and EchoStock.present(g.s,q,.45,true) else -1
	if bait==2:return -1
	if bait==3:return 3 if bay else -1
	if bait==1:
		if bay and randf()<.64:return 3
	var chance:float=(.12 if deep else .03)*(.56 if bait==0 else 1.)*(.58 if g.night() else 1.)
	if EchoStock.present(g.s,q,chance):return ECHO
	return 0

func withdraw():
	var returning_fish=resident
	var swimming:bool=state in [WAITING,BITE,REEL] and motion.fish!=null and motion.fish.visible
	var pos:Vector3=motion.fish.position if swimming else Vector3.ZERO
	reset()
	if not swimming:return
	if returning_fish:
		returning_fish.rejoin=pos
		returning_fish.return_time=2.2
	else:
		escape_age=0.
		escape_start=pos
		escape_end=motion.offshore(Vector3(pos.x,0.,pos.z),side_sign)
		motion.fish.show()
	if pos.y>-.4:splash(pos,.45)

func miss(message:String):
	# Only alarm the local school that took the bait. Cancel, tutorial and
	# ordinary open-water catches never start a recovery period.
	if feeding_id>=0 and g.s.caught>=3:feeding.startle(feeding_id,Vector2(target.x,target.z))
	withdraw()
	g.note(message)

func press():
	if g.s.caught<3 and not g.home.first(1):
		g.note("先在舱里安好床，再去试钓")
		return
	match state:
		IDLE:
			if g.s.bag.size()>=g.s.capacity:
				g.note("背包已满 · 先转存或放生鱼")
				return
			# Reject inland attempts before the windup can freeze walking or a jump.
			aim_water()
			if not near_bank:
				g.note(cast_problem)
				return
			if g.s.supply[g.s.bait]<=0:g.s.bait=0
			if escape_age>=0.:reset()
			elapsed=0.
			release_time=-1.
			state=WINDUP
			g.message_timer=0.
		WAITING:
			if elapsed>=flight:
				miss("已收线" if snag else "提竿太早了   ·   等浮漂完全没入水中")
		BITE:
			state=REEL
			clutch_ready=Tackle.level(g.s)==4 and not snag and g.s.caught>=3
			progress=0.
			tension=.21
			elapsed=0.
			burst=false
			slack=0.
			next_run=randf_range(1.,1.5)
			run_left=0.
			reel_click=0.
			if not snag:hooked=motion.fish
			flex_rate=2.2
			splash(float_tip.position,1.)
			g.tone(655,.15)

func release_cast():
	if state!=WINDUP:return
	aim_water()
	if not castable:
		reset()
		g.note(cast_problem)
		return
	current=g.s.bait
	var q:=Vector2(aim.x,aim.z)
	if g.day()==1 and g.s.caught==2 and not g.has_laser():
		launch_cast()
		snag=true
		wait=flight+2.6
		return
	var issue:String=feeding.pool_problem(q,current)
	if issue!="":
		reset()
		g.note(issue+"  ·  未消耗鱼饵")
		return
	if feeding.alarm_at(q):
		reset()
		g.note("鱼群还没回来   ·   已收回鱼饵")
		return
	resident=feeding.select_fish(q,current)
	feeding_id=resident.site_id if resident else -1
	var patch=feeding.site(resident) if resident else null
	gilded=patch!=null and patch.gold and resident.slot==0
	if patch:feeding_cycle=patch.cycle
	chosen=patch.kind if patch else species(q,current)
	if chosen<0:
		reset()
		var port:=Eco.Regions.local_port(q)
		if port<0 and absf(q.x)>110.:g.note("深水航道  ·  靠近岛礁再试，已收回鱼饵")
		elif current==Eco.STRIP:g.note("没有追饵的鱼影  ·  试试晨昏礁边或夜间沉桩，已收回鱼饵")
		elif current==Eco.PLANKTON:g.note(float_food_tip(q)+"  ·  已收回鱼饵")
		elif port in [Eco.Regions.GLASS,Eco.Regions.MOON,Eco.Regions.PRISM]:g.note("白天试试藻团或基础饵，夜间试夜光虾")
		elif port in [Eco.Regions.YARD,Eco.Regions.BELL]:g.note("旧桩边试试基础饵或藻团")
		elif Eco.gull(q):g.note("白天试试拟饵或藻团，夜间还可用夜光虾")
		else:g.note("这里没有合适的鱼 · "+CLUE[2 if current==2 else 3])
		return
	toxic_catch=chosen==Eco.KELP and Eco.red_pool(q)
	if current:g.s.supply[current]-=1
	# Open-water casts roll an unseen fish. A visible one already has a body.
	length_cm=resident.cm if resident else snappedf(randf_range(.72,1.38)*Eco.SIZE_CM[chosen],.1)
	weight_kg=resident.kg if resident else Eco.mass(chosen,length_cm,randf_range(.8,1.2))
	strength=clampf(.22+sqrt(weight_kg)*.45,.28,1.21)
	launch_cast()
	# Flight is separate from cruising, inspection and the final take.
	var watch:=randf_range(10.,16.)
	if g.s.caught<3:watch=randf_range(6.,8.)
	elif resident:
		watch=randf_range(7.,11.)
		if resident.on_path(q):watch=randf_range(5.,7.)
		if patch.rush:watch=randf_range(4.,5.5)
		inspecting=needs_pull(resident,current,q)
		var rating:=Eco.interest(chosen,current,resident.on_path(q),patch.active,false,false)
		if inspecting:watch=maxf(watch,9.)
		elif rating<Eco.TAKE:watch+=1.3
		elif rating>=90 and not patch.rush:watch=maxf(5.,watch-.65)
	if rig>=0 and depth_at_aim>=1. and g.s.caught>=3:
		var gap:=layer_gap(chosen)
		watch=maxf(5.,watch-.85) if gap==0 else watch+gap*1.45
	wait=flight+watch
	nibbles=[randf_range(.74,1.04)]
	if chosen==Eco.SHINGLE:nibbles=[1.8,.66]
	elif chosen==Eco.GLAZE:nibbles=[.57]
	elif chosen==Eco.WALTZ:nibbles=[2.31,1.69,1.07]
	elif chosen==Eco.ANCHOR:nibbles=[.44]
	elif chosen==Eco.FAN:nibbles=[1.84]
	elif chosen==Eco.HOOKFOOT:nibbles=[1.28,.62]
	elif chosen==Eco.GLASSWING:nibbles=[1.52,1.06]
	elif chosen==Eco.MIRROR:nibbles=[1.38]
	elif chosen==Eco.RIVET:nibbles=[2.02,1.57,1.11,.69]
	elif chosen==Eco.SHUTTLE:nibbles=[.53]
	elif chosen==Eco.SUNBELL:nibbles=[1.72]
	elif chosen==Eco.FRECKLE:nibbles=[2.45,1.88,.94]
	elif chosen==Eco.ORBIT:nibbles=[1.28,.56]
	elif g.s.caught>=3 and chosen==Eco.LANTERN:
		nibbles=[2.15,.78]
	elif g.s.caught>=3 and chosen==Eco.WING:
		nibbles=[.66]
	elif chosen==Eco.PEBBLE or randf()<.45:nibbles.push_front(randf_range(2.15,2.62))
	motion.approach(self)
	feeding.tag.hook_tag.visible=resident==feeding.tag.fish
	motion.fish.set_instance_shader_parameter("gilded",gilded)
	motion.fish.set_instance_shader_parameter("toxic",toxic_catch)

func launch_cast():
	cast_distance=g.xy().distance_to(Vector2(aim.x,aim.z))
	target=aim
	direction=(target-Vector3(g.body.position.x,0.,g.body.position.z)).normalized()
	# Stop the retrieve just offshore, even from a raised fishing spot.
	shore=target
	for i in range(1,41):
		var test:=target-direction*((cast_distance-1.45)*i/40.)
		if g.land.height(Vector2(test.x,test.z))>-.12:break
		shore=test
	side_sign=-1. if randf()<.5 else 1.
	state=WAITING
	observing=false
	launch=pole_tip
	# Time to rise above the rod, then fall from the apex to sea level.
	var lift:=.34+.055*cast_distance
	flight=sqrt(2.*lift/GRAVITY)+sqrt(2.*(launch.y+lift)/GRAVITY)
	elapsed=0.
	lure.material_override=g.decor.paint(["d9eefa","e19f54","86b842","ff9684","efda7b","ff8677"][current])
	float_tip.position=launch
	float_tip.show()
	ripple.hide()
	g.tone(310,.14)

func compared(kind:=Eco.FRECKLE)->bool:
	if not Eco.COMPARISONS.has(kind):return false
	var history:Dictionary=g.s.sightings.get(kind,{})
	for port in Eco.COMPARISONS[kind]:
		if not history.has(port):return false
	return true

func log_site(it:Dictionary)->bool:
	var port:=Eco.Regions.local_port(Vector2(target.x,target.z))
	if port<0:return false
	it.port=port
	var before:=compared(it.kind)
	if not g.s.sightings.has(it.kind):g.s.sightings[it.kind]={}
	var history:Dictionary=g.s.sightings[it.kind]
	var site:Dictionary=history.get(port,{"count":0,"best":0.,"day":it.day})
	site.count+=1
	site.best=maxf(site.best,it.cm)
	history[port]=site
	return not before and compared(it.kind)

func landed():
	var length:=length_cm
	var mass:=weight_kg
	var it:={"kind":chosen,"cm":length,"kg":mass,"gold":gilded,"toxic":toxic_catch,"locked":gilded or Eco.RARITY[chosen]>=3,"day":g.day(),"bait":current}
	var pair:=log_site(it)
	if gilded:
		g.s.gold_windows[feeding_id]=feeding_cycle
		g.s.gold_count[chosen]=g.s.gold_count.get(chosen,0)+1
	pool_return=resident if chosen==Eco.KELP else null
	if pool_return:previous_take=pool_return.taken
	feeding.landed(resident)
	if resident==feeding.tag.fish:feeding.tag.record(g,it)
	if chosen==ECHO and g.s.caught>=3:EchoStock.take(g.s,Vector2(aim.x,aim.z),it)
	if Eco.is_echo(chosen):g.remnants.landed(chosen)
	g.s.bag.append(it)
	g.s.caught+=1
	var first:bool=g.s.best[chosen]<=0.
	var record:bool=length>g.s.best[chosen]
	g.s.best[chosen]=maxf(length,g.s.best[chosen])
	if record or gilded:g.home.refresh_racks()
	if record:
		# Store a separate snapshot so selling or moving the fish cannot erase the record.
		g.s.records[chosen]={"kg":mass,"day":it.day,"time":g.time_text(),"bait":current,"distance":cast_distance,"gold":gilded,"port":it.get("port",-1)}
	var matched:bool=g.s.tracked==chosen
	if matched:g.s.tracked=-1
	last_fish=it
	landing={"best":record,"first":first,"matched":matched,"compared":pair}
	reset()
	landed_timer=CARD_TIME+FADE_TIME
	g.message_timer=0.
	if g.s.caught==3 and g.day()==1:
		g.s.clock=maxf(g.s.clock,1050.)
	g.save_game()
	g.tone(880,.24)

func dismiss_card():
	landed_timer=0.
	release_time=-1.

func start_release():
	if landed_timer>0. and not last_fish.locked:
		release_time=0.

func tick_card(delta:float):
	if landed_timer<=0.:return
	if release_time<0.:
		landed_timer=maxf(0.,landed_timer-delta)
		return
	release_time+=delta
	if release_time<RELEASE_HOLD:return
	dismiss_card()
	if last_fish.locked:return
	for i in g.s.bag.size():
		if not is_same(g.s.bag[i],last_fish):continue
		g.s.bag.remove_at(i)
		EchoStock.release(g.s,last_fish)
		if pool_return:
			# Return the original size/seed and cancel just this vacancy.
			g.s.pool_entries.erase(pool_return.key)
			g.s.wild_taken[pool_return.key]=previous_take
			pool_return.rejoin=shore.lerp(target,.32)
			pool_return.rejoin.y=-.12
			pool_return.return_time=2.2
		g.changed("已放生%s   ·   背包 %d / %d"%[FISH[last_fish.kind],g.s.bag.size(),g.s.capacity])
		# Stay inside the segment already checked for rocks during retrieval.
		if motion.fish and g.xy().distance_to(Vector2(shore.x,shore.z))<7.:
			escape_age=0. if not pool_return else -1.
			escape_start=shore.lerp(target,.23)
			escape_end=target
			splash(escape_start,.86)
			g.tone(268.,.12)
		return

func swim_away(delta:float):
	escape_age+=delta
	water_fx(delta)
	var u:=clampf(escape_age/1.35,0.,1.)
	var fish:MeshInstance3D=motion.fish
	if u>=1.:
		fish.hide()
		escape_age=-1.
		return
	var d:=(escape_end-escape_start).normalized()
	var p:=escape_start.lerp(escape_end,1.-pow(1.-u,2.))
	fish.position=motion.submerge(p,lerpf(maxf(.09,-escape_start.y),2.55,u))
	fish.set_instance_shader_parameter("beat",motion.beat+escape_age*20.)
	fish.rotation=Vector3(0,motion.heading(d)+sin(escape_age*18.)*.19,-.22*u)
	fish.visible=true

func lock_last():
	release_time=-1.
	if landed_timer<=0.:return
	for item in g.s.bag:
		if is_same(last_fish,item):
			item.locked=not item.locked
			g.tone(690.,.09)
			g.save_game()
			return
	landed_timer=0.

func splash(at:Vector3,force:=0.):
	if force>0.:
		spray_age=0.
		spray_start=Vector3(at.x,.05,at.z)
		splash_force=force
	ripple_age=0.
	ripple.position=Vector3(at.x,.068,at.z)
	ripple.show()

func fight(dt:float,pulling:bool):
	# Let the spool pay out over a quarter second. A single-frame 4% drop
	# in retrieval progress would jerk the float nearly a metre on a long cast.
	var payout:=minf(dt,maxf(0.,clutch_flash-.35))
	clutch_flash=maxf(0.,clutch_flash-dt)
	if burst:
		run_left-=dt
		if chosen==Eco.ANCHOR and run_left<.39 and not turned:
			turned=true
			side_sign=-side_sign
			g.tone(235.,.09)
		if run_left<=0.:
			burst=false
			next_run=.35 if second_run else RUN_INTERVAL[chosen]*randf_range(.78,1.17)
	else:
		next_run-=dt
		if next_run<=0.:
			burst=true
			run_left=RUN_DURATION[chosen]*randf_range(.89,1.14)
			run_count+=1
			turned=false
			if chosen in [Eco.GLASSWING,Eco.WALTZ]:
				second_run=not second_run
				run_left*=.5 if chosen==Eco.GLASSWING else (.63 if second_run else .48)
			elif chosen==Eco.GLAZE and run_count>1:run_left*=.53
			side_sign=-side_sign
			splash(float_tip.position,.52+strength*.34)
			flex_rate+=1.2
			g.tone(174,.23)
	# A fish tires on its way back. Stronger fish take line out during a run.
	var load:=strength*(1.-.35*progress)
	var gain:=1./(2.25+1.42*strength+.058*cast_distance)
	var rate:=Tackle.REEL_RATE if Tackle.level(g.s)>=1 else 1.
	gain*=rate
	if payout>0.:
		progress-=payout*.16
		tension-=payout*.18
		spool.pay_out(payout*16.)
	elif pulling:
		var force:float=.068+.077*load+.048*motion.pressure+((.70+.49*load) if burst else 0.)
		tension+=dt*force*(.70 if g.s.rod else 1.)
		progress+=dt*gain*(.15 if burst else 1.)
		reel_click-=dt
		if reel_click<=0.:
			reel_click=.18 if burst else .12
			g.tone(280.+100.*tension,.032)
		spool.retrieve(dt*rate*(2.4 if burst else 6.))
	else:
		tension-=dt*(.48 if burst else .85)
		progress-=dt*(.05*load if burst else .009)
		if burst:spool.pay_out(dt*6.)
	tension=clampf(tension,0.,1.)
	progress=clampf(progress,0.,1.)
	slack=slack+dt if tension<.055 and not pulling else 0.
	if slack>1.65:
		miss("鱼挣脱了   ·   放线后记得重新收紧")
	elif tension>=1.:
		if assist and g.s.caught==1:
			assist=false
			tension=.12
			g.note("专员帮你放了一次线 · 鱼发力时松开左键")
		elif clutch_ready:
			clutch_ready=false
			clutch_flash=.6
			tension=.32
			g.tone(540.,.1)
		else:
			miss("线断了 · 鱼冲刺时松开左键")
	elif progress>=1.:landed()

# A fixed weight drags along the seabed. It never reserves a fish, spends
# bait, creates a catch card or increments the angling records.
func haul(dt:float):
	if state==WAITING:
		if elapsed<flight:
			float_tip.position=launch.lerp(target,elapsed/flight)+Vector3.UP*(.5*GRAVITY*elapsed*(flight-elapsed))
		else:
			if elapsed-dt<flight:splash(target,.55)
			float_tip.position=target+Vector3.UP*(.06+.025*sin(elapsed*4.))
			if elapsed>=flight+2.6:
				state=BITE
				elapsed=0.
				g.tone(183,.24)
		return
	var pulling:=Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	if state==REEL:
		if progress>=1.:
			hoist+=dt
			if hoist>=.9:
				reset()
				g.salvage_laser()
				return
		elif pulling:
			progress=minf(1.,progress+dt/(2.6+cast_distance*.12))
			spool.retrieve(dt*4.)
		tension=move_toward(tension,.56 if pulling else .17,dt*1.6)
		pole.rotation.x=lerpf(pole.rotation.x,.16+tension*.15,dt*6.)
		flex=lerpf(flex,.08+tension*.28,dt*8.)
	var lift:=smoothstep(.68,1.,progress)
	var drift:=target.lerp(shore,smoothstep(0.,.83,progress))
	var close:Vector3=g.eyes.to_global(Vector3(-.09,.15,-1.08))
	float_tip.position=(drift+Vector3.UP*(.04+.024*sin(elapsed*3.))).lerp(close,lift)
	float_tip.rotation.z=.6*(1.-lift)
	float_tip.scale=Vector3(.13,.24,.13)*lerpf(1.,.46,lift)
	recovered.visible=progress>.58
	recovered.position=float_tip.position-Vector3.UP*lerpf(.54,.27,lift)
	recovered.rotation=Vector3(-.56,g.eyes.rotation.y+PI*.5,.16*sin(elapsed*3.))
	if lift>.05 and lift<.18 and ripple_age>=1.:splash(drift,.62)

func animate_float(dt:float):
	var p:=target
	var bob:=.072+.032*sin(elapsed*4.3)+.015*sin(elapsed*7.6)
	if state==WAITING:
		if elapsed<flight:
			var u:=elapsed/flight
			float_tip.position=launch.lerp(target,u)+Vector3.UP*(.5*GRAVITY*elapsed*(flight-elapsed))
			return
		if elapsed-dt<flight:
			motion.begin_search(self)
			splash(target,.74)
			g.tone(143,.11)
		if not nibbles.is_empty() and wait<=nibbles.front() and motion.at_bait(target):
			nibbles.pop_front()
			dip=.31
			splash(target)
			g.tone(466,.055)
		dip=maxf(0.,dip-dt)
		var wet:=elapsed-flight
		var settle:=exp(-wet*3.6)
		if tug_start>=0.:bob-=.072*sin(PI*clampf((elapsed-tug_start)/.43,0.,1.))
		if chosen==Eco.MIRROR:p+=motion.across*.18*smoothstep(.04,.25,dip)
		bob-=.106*settle*cos(12.*wet)+sin(PI*dip/.31)*.155
		var drift:Vector3=motion.across*(.047*sin(wet*1.24)+.018*sin(wet*2.11))
		float_tip.position=Vector3(p.x,bob,p.z)+drift
		float_tip.rotation.z=.056*sin(wet*3.6)+dip*.64+side_sign*settle*.82*cos(wet*7.)
	motion.fish.show()
	motion.swim(self,dt)

func water_fx(dt:float):
	if ripple.visible:
		ripple_age+=dt*1.32
		var radius:=.12+(.56+cast_distance*.016)*ripple_age
		ripple.scale=Vector3(radius,.2,radius)
		ripple.material_override.albedo_color=Color(.89,1.,.97,maxf(0.,1.-ripple_age))
		if ripple_age>=1.:ripple.hide()
	if spray_age>=1.:return
	spray_age+=dt
	for i in spray.size():
		var bead:=spray[i]
		var angle:=2.4*i
		var vy:float=(1.19+.34*(i%5))*splash_force
		var offset:=Vector3(cos(angle),0,sin(angle))*(.63+.12*(i%6))*splash_force*spray_age
		offset.y=vy*spray_age-4.9*spray_age*spray_age
		bead.visible=offset.y>=0.
		if bead.visible:
			bead.position=spray_start+offset
			bead.scale=Vector3(.028,.061,.028)*splash_force

func preview_landing(held:bool):
	ripple.visible=castable and (held or landed_timer<=0.)
	if not ripple.visible:return
	ripple.position=aim+Vector3.UP*.075
	var radius:float=(.18+cast_distance*.021) if held else (.095+cast_distance*.012)
	ripple.scale=Vector3(radius,.15,radius)
	ripple.material_override.albedo_color=Color("8cffe7" if held else "cdfff2b0")

func step(delta:float):
	# Keep contact checks in sync with motion during a slow frame.
	if state==WAITING and delta>.05:
		var slices:=ceili(delta*45.)
		for i in slices:step(delta/slices)
		return
	if state==IDLE:
		aim_water()
		if escape_age>=0.:swim_away(delta)
		else:
			if spray_age<1.:water_fx(delta)
			preview_landing(false)
		pole.rotation.x=lerpf(pole.rotation.x,.01*sin(g.ticks*2.),minf(1.,delta*8.))
		bend_rod()
		return
	if state==WAITING and elapsed<flight:
		spool.pay_out(minf(delta,flight-elapsed)*cast_distance*1.25/flight)
	elapsed+=delta
	if state==WINDUP:
		var cycle:=fposmod(maxf(0.,elapsed-WINDUP_DELAY)/THROW_TIME,2.)
		returning=cycle>=1.
		charge=.5-.5*cos(PI*cycle)
		aim_water()
		pole.rotation.x=charge*.31
		bend_rod()
		preview_landing(elapsed>WINDUP_DELAY)
		return
	if snag:
		haul(delta)
		if not snag:return
		bend_rod()
		draw_line_to_float()
		water_fx(delta)
		return
	if state==WAITING or state==BITE:
		if state==WAITING:
			if tug_start>=0.:
				var travel:=smoothstep(0.,.43,elapsed-tug_start)
				if elapsed-delta<tug_start+.43:
					spool.retrieve((travel-smoothstep(0.,.43,elapsed-delta-tug_start))*.78)
				target=tug_from.lerp(tug_to,travel)
			if inspecting and wait<=3.1:
				withdraw()
				g.note("它跟了一段就游走了  ·  下次试试轻带，或换饵")
				return
		wait-=delta
		if state==WAITING and elapsed>=flight and wait<=0. and not motion.at_bait(target):
			# The fish has to reach the bait. A blocked approach ends without
			# dragging the float or resolving a bite on the other side of a rock.
			wait=0.
			motion.chase+=delta
			if motion.chase>2.5:
				withdraw()
				g.note("鱼游远了，试试水深一些的位置")
				return
		elif wait<=0.:
			if state==BITE:
				miss("鱼脱钩了 · 浮漂完全下沉时点左键")
				return
			state=BITE
			elapsed=0.
			wait=bite_window()
			if not motion.fish.visible:float_tip.position=target
			splash(target,.48)
			g.tone(1050,.25)
	elif state==REEL:
		fight(delta,Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT))
		if state==IDLE:return
	var target_flex:=0.
	var lift:=.012*sin(elapsed*2.)
	if state==WAITING and elapsed<flight:
		lift=lerpf(charge*.31,-.14,smoothstep(0.,.24,elapsed))
	elif state==REEL:
		target_flex=.042+.26*tension+.058*motion.pressure+(.083 if burst else 0.)
		lift=.1+.14*tension+.065*exp(-elapsed*6.)
	var n:=maxi(1,ceili(minf(delta,.15)*100.))
	var dt:=minf(delta,.15)/n
	for i in n:
		flex_rate+=((target_flex-flex)*183.-flex_rate*14.)*dt
		flex+=flex_rate*dt
	pole.rotation.x=lerpf(pole.rotation.x,lift,minf(1.,delta*14.))
	bend_rod()
	animate_float(delta)
	draw_line_to_float()
	water_fx(delta)

func swim(t:float,dt:=0.):
	feeding.update(t,dt)
