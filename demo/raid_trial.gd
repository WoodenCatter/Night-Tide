extends RefCounted

# A trial uses a temporary copy of the live island, including its exact
# wall layout. Nothing in the trial may become a campaign save.
const COUNTS:=[3,10,30,50,0] # zero runs full waves
enum { CURRENT, COURT, ROW, WEAK, WRECK, SPLIT, CROSSFIRE }
const TITLES:=["当前基地","封闭院子","完好长排","残损长排","报废炮台","分兵围攻","交叉火力"]
const TIPS:=["沿用当前建筑和位置","八间舱围成口字，观察连续破墙","五间舱排成一行，观察两侧绕行","中间一间舱的前后墙各剩 10 点耐久","炮台已离线，观察近距离绕障","中段双墙各剩 70 点，观察分兵","两侧炮台开火，后撤到屋后观察搜索"]
const CENTER:=Vector2(-6.,0.)
var layout:=CURRENT
var profile:=0
var count:=0
var saved:={}
var active:=false

func unavailable(g)->String:
	if g.has_meta("crowd_lab"):return "独立场景用方括号切换怪群"
	if g.sea.state.afloat:return "靠岸后再测试刷怪"
	if g.life.raid>=0. and not active:return "本次潮鸣结束后可测试刷怪"
	if g.life.scene_mode or g.dialogue.visible or g.hands.consuming or g.school.state:return "请先结束当前动作"
	return ""

func positions(g,count:int)->Array[Vector2]:
	var result:Array[Vector2]=[]
	if g.sea.far_island():
		var coast=g.sea.coast()
		for i in 240:
			var p:Vector2=coast.landing(i%2==0,(i%10-4.5)*.81)
			p+=Vector2(0.,floori(i/10.)*1.25)
			if p.distance_to(g.xy())<4. or not coast.routes.clear(p) or coast.ground_at(p)<-.5:continue
			var free:=true
			for other in result:
				if p.distance_squared_to(other)<1.42*1.42:free=false;break
			if free:result.append(p)
			if result.size()==count:break
		return result
	var ahead:=Vector2(-g.eyes.global_basis.z.x,-g.eyes.global_basis.z.z).normalized()
	if ahead.is_zero_approx():ahead=Vector2.UP
	var rooms:=[]
	for item in g.s.homes:
		if item.k==0:rooms.append(g.home.rect(item).grow(.5))
	# Try the forward arc first, then widen it if the player faces the sea.
	for arc in [1.05,PI]:
		for ring in 5:
			var radius:=7.5+ring*1.75
			var slots:=floori(arc*radius/1.52)
			for j in range(2*slots+1):
				var offset:=ceili(j*.5)*(-1. if j%2 else 1.)
				var p:Vector2=g.xy()+ahead.rotated(offset*1.52/radius)*radius
				if g.land.height(p)<.45 or not g.life.routes.clear(p):continue
				var free:=true
				for area in rooms:
					if area.has_point(p):free=false;break
				if not free:continue
				for other in result:
					if p.distance_squared_to(other)<1.42*1.42:free=false;break
				if free:result.append(p)
				if result.size()==count:return result
	return result

func part(g,kind:int,at:Vector2):
	g.s.homes=g.home.pieces(kind,at,0,-1)
	g.s.next+=1

# Called only on the detached trial state. No commands, module purchases
# or edits to the player's real building history.
func load_layout(g):
	g.s.homes=[]
	g.s.drops=[]
	g.life.debug_ai=true
	g.life.from_beach=layout==COURT
	var player:=CENTER+Vector2.DOWN*4.
	var yaw:=0.
	match layout:
		COURT:
			for z in range(-1,2):
				for x in range(-1,2):
					if x or z:part(g,0,CENTER+Vector2(x,z)*4.)
			player=CENTER
			yaw=90.
		ROW,WEAK,SPLIT:
			for x in range(-2,3):part(g,0,CENTER+Vector2.RIGHT*x*4.)
			if layout in [WEAK,SPLIT]:
				var middle=g.s.homes[2]
				var wear:int=g.home.Rules.WALL_HP-(70 if layout==SPLIT else g.home.Rules.DAMAGE)
				middle.wear={0:wear,2:wear}
				middle.scratched=true
				if layout==SPLIT:
					# A sightline through both windows lets the player see the
					# front line before the first fracture. Both faces stay solid.
					middle.walls[0]=2
					middle.walls[2]=2
		CROSSFIRE:
			player=CENTER+Vector2.DOWN*2.
			part(g,0,CENTER+Vector2.DOWN*6.)
			for side in [-1.,1.]:part(g,g.home.TURRET,CENTER+Vector2(4.9*side,1.))
		WRECK:
			part(g,g.home.TURRET,CENTER)
			g.s.homes[0].dents=g.life.Sentry.LIMIT
	g.body.position=g.land.point(player,.12)
	g.body.velocity=Vector3.ZERO
	g.eyes.rotation_degrees=Vector3(-12.,yaw,0.)

func formation(amount:int)->Array[Vector2]:
	var result:Array[Vector2]=[]
	var columns:=mini(9,ceili(sqrt(amount*2.)))
	for i in amount:
		var depth:=floorf(float(i)/columns)*1.58
		var side:=(i%columns-(columns-1)*.5)*1.58
		if layout==COURT:result.append(CENTER+Vector2(-9.-depth,side))
		elif layout==CROSSFIRE:result.append(CENTER+Vector2(side,-7.-depth))
		else:result.append(CENTER+Vector2(side,-4.-depth))
	return result

func start(g,amount:int,scenario:=-1)->String:
	if amount not in COUNTS:return "请选择怪群数量"
	var reason:=unavailable(g)
	if not reason.is_empty():return reason
	var pick:int=layout if scenario<0 else scenario
	if g.sea.far_island():pick=CURRENT
	if pick>=TITLES.size():return "未知测试场景"
	if active:stop(g)
	layout=pick
	count=amount
	var points:Array[Vector2]=[]
	if count:points=positions(g,count) if layout==CURRENT else formation(count)
	if count and points.is_empty():return "附近没有安全落点，请换个位置"
	g.seat.finish()
	g.home.cancel()
	g.save_game()
	var a=g.life
	saved={"rules":a.rules,"progress":g.s,"history":g.home.history,"position":g.body.position,"look":g.eyes.rotation,
		"slot":g.hands.current,"state":a.rng.state,"heat":a.combat.heat,"locked":a.combat.locked,
		"scatter":a.combat.scatter.state,"shots":a.combat.shots,"hurt":a.combat.hurt,"delay":a.delay,"beach":a.from_beach,"debug":a.debug_ai}
	active=true
	g.remnants.hide()
	g.s=g.s.duplicate(true)
	g.sea.state=g.s.voyage
	g.s.hp=100.
	g.s.salvaged=true
	g.home.history=preload("res://demo/build_history.gd").new()
	if layout!=CURRENT:load_layout(g)
	g.home.render_all()
	a.outer_raid=g.sea.far_island()
	a.changed_walls=false
	a.rules=a.PROFILES[profile]
	a.raid=a.WARNING
	a.rng.seed=421
	a.next_wave=INF if count else a.WARNING
	a.tide_end=a.raid+(35. if count else a.rules.duration(a.rng,g.day()))
	a.delay=0.
	a.combat.heat=0.
	a.combat.hurt=0.
	a.combat.locked=false
	g.hands.equip(2,false)
	for i in points.size():
		var p:=points[i]
		var f=a.creature(p)
		# In the comparison fixture, guarantee all three temperaments even
		# when testing a single batch of three. All use normal AI.
		if layout==SPLIT:
			f.style=[a.Intent.FLANKER,a.Intent.BREAKER,a.Intent.HUNTER][i%3]
		f.age=1.
		f.node.position=a.shore_position(p,.065)
		f.origin=a.water_return(a.landing_point(sin(f.phase)*2.))
	g.close_panel()
	if count:g.note("已生成 %d 只涉岸体    ·    Esc 可结束测试"%points.size())
	else:g.note("%s潮鸣    ·    每 %d 秒一波"%[a.rules.title,a.rules.period])
	return ""

# Open the exterior face closest to the first attacker, preferring
# the occupied building. Keep the original layout and inventory intact.
func breach(g)->String:
	if not active or g.life.outer_raid:return "请在主岛基地内测试"
	var occupied:Dictionary=g.life.occupied_home(g.xy())
	var best:=INF
	var room:={}
	var side:=-1
	var from:Vector2=g.life.foes[0].p if g.life.foes else g.xy()
	for it in g.s.homes:
		if it.k!=0 or (occupied and not occupied.has(it.id)):continue
		for i in 4:
			if g.home.partition(it,i,null)==3 or g.home.neighbor(it,i,g.s.homes):continue
			var center:Vector2=it.p+g.home.side(it,i)*2.
			var cost:=center.distance_to(from)
			if cost>=best:continue
			best=cost
			room=it
			side=i
	if room.is_empty():return "没有可打开的外墙，请先建造房间"
	if g.home.weakest(room)>=0 and g.home.broken(room,g.home.weakest(room)):
		return "这间舱已经破损，再破一面会坍塌"
	g.home.hit_wall(room,side,g.home.Rules.WALL_HP)
	for f in g.life.foes:f.think=0.
	g.close_panel()
	g.note("已打开一面外墙    ·    F4 查看缺口感知")
	return ""

func stop(g):
	if not active:return
	var a=g.life
	a.clear_shore()
	g.hands.cancel_use()
	g.s=saved.progress
	g.sea.state=g.s.voyage
	g.home.history=saved.history
	g.home.render_all()
	g.body.position=saved.position
	g.body.velocity=Vector3.ZERO
	g.eyes.rotation=saved.look
	g.hands.equip(saved.slot,false)
	a.rules=saved.rules
	a.rng.state=saved.state
	a.debug_ai=saved.debug
	a.from_beach=saved.beach
	a.changed_walls=false
	a.combat.heat=saved.heat
	a.combat.locked=saved.locked
	a.combat.scatter.state=saved.scatter
	a.combat.shots=saved.shots
	a.combat.hurt=saved.hurt
	a.delay=saved.delay
	a.combat.confirmed=0.
	saved.clear()
	active=false
	g.remnants.show()
	layout=CURRENT
	g.note("测试结束    ·    已恢复测试前的进度")
