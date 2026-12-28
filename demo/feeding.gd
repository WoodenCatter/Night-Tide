extends RefCounted

# The surface sign, casting feedback and catch roll share one moving feeding patch.
const PATCHES:=[
	[Vector2(-36.,6.3),0,6.], [Vector2(-49.,-8.),1,12.],
	[Eco.WEST,2,4.], [Eco.EAST,2,15.],
	[Vector2(-38.,10.),3,1.], [Vector2(-38.,10.),4,3.],
	[Vector2(-40.,14.),3,11.], [Vector2(44.,17.),0,8.],
	[Eco.Regions.GULL_EAST,5,7.], [Eco.Regions.GULL_WEST,6,5.],
	[Vector2(-20.,184.6),Eco.FRECKLE,14.,.68],
	[Vector2(42.6,17.),Eco.SUNBELL,10.,.87],
	[Vector2(-5.,183.1),Eco.ORBIT,2.,.95],
	[Eco.Regions.GLASS_SITES[2][0],Eco.FRECKLE,7.,2.4],
	[Eco.Regions.GLASS_SITES[3][0],Eco.MIRROR,4.],
	[Eco.Regions.GLASS_SITES[3][0],Eco.GLASSWING,16.,.86],
	[Eco.Regions.GLASS_CENTER+Vector2(13.,-21.),Eco.LANTERN,8.],
	[Eco.Regions.YARD_SITES[3][0],Eco.RIVET,11.],
	[Eco.Regions.YARD_SITES[2][0],Eco.SHUTTLE,1.,.94],
	[Eco.Regions.YARD_CENTER+Vector2(-13.,-21.),Eco.PEBBLE,10.],
	[Eco.Regions.GLASS_SITES[5][0],Eco.FAN,3.,.78],
	[Eco.Regions.YARD_SITES[5][0],Eco.HOOKFOOT,9.,.69],
	[Eco.Regions.GLASS_SITES[6][0],Eco.SHINGLE,2.,.88],
	[Eco.Regions.GLASS_SITES[7][0],Eco.GLAZE,13.,.92],
	[Eco.Regions.YARD_SITES[6][0],Eco.WALTZ,7.,1.12],
	[Eco.Regions.YARD_SITES[7][0],Eco.ANCHOR,17.,.82],
	[Eco.Regions.BELL_SITES[2][0],Eco.RIVET,1.],
	[Eco.Regions.BELL_SITES[3][0],Eco.SHUTTLE,11.,.78],
	[Eco.Regions.BELL_SITES[4][0],Eco.WALTZ,5.,.54],
	[Eco.Regions.MOON_SITES[2][0],Eco.SHINGLE,8.,1.14],
	[Eco.Regions.MOON_SITES[3][0],Eco.FAN,4.,1.32],
	[Eco.Regions.MOON_SITES[4][0],Eco.MIRROR,16.],
	[Eco.Regions.PRISM_SITES[2][0],Eco.GLASSWING,14.,1.29],
	[Eco.Regions.PRISM_SITES[3][0],Eco.GLAZE,11.,.67],
	[Eco.Regions.PRISM_SITES[4][0],Eco.MIRROR,7.]
]
const PERIOD:=20.

func visitor_site(kind:int,port:=-1)->Vector2:
	for spec in PATCHES:
		if spec[1]==kind and (port<0 or Eco.Regions.local_port(spec[0])==port):return spec[0]
	return Vector2.INF

func visiting(id:int,cycle:int)->bool:
	var spec=PATCHES[id]
	return spec.size()<4 or Eco.visits(rod.g.s.market_seed,id,cycle,spec[1],spec[3])

const Channels=preload("res://island/tidal_channels.gd")
const Patrol=preload("res://demo/patrol.gd")
const Eco=preload("res://demo/ecology.gd")
var hunter=preload("res://demo/stormsail.gd").new()
var forage=preload("res://demo/forage.gd").new()
const RANGE:=1.9
const RECOVER:=3.2
const WAKE=preload("res://demo/feeding.gdshader")
var rod
var tag=preload("res://demo/recovery_tag.gd").new()
var patches:=[]
var spray:=MultiMesh.new()
var droplets:=0

func setup(owner):
	rod=owner
	tag.setup(rod)
	var beads:=MultiMeshInstance3D.new()
	var shape:=SphereMesh.new()
	shape.radial_segments=6
	shape.rings=3
	var foam:=StandardMaterial3D.new()
	foam.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	foam.albedo_color=Color("e2ffff")
	shape.material=foam
	spray.transform_format=MultiMesh.TRANSFORM_3D
	spray.mesh=shape
	spray.instance_count=PATCHES.size()*2*10
	spray.visible_instance_count=0
	beads.multimesh=spray
	beads.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rod.add_child(beads)
	var plane:=PlaneMesh.new()
	plane.size=Vector2(1.6,1.6)
	for i in PATCHES.size():
		var spec=PATCHES[i]
		var wake:=MeshInstance3D.new()
		wake.mesh=plane
		wake.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat:=ShaderMaterial.new()
		mat.shader=WAKE
		mat.render_priority=2
		wake.material_override=mat
		rod.add_child(wake)
		var group:=[]
		var residents:=[]
		var kind:int=spec[1]
		for j in [2,3,3,2,2,2,2,1,1,1,2,1,2,2,1,1,1,1,1,1][kind]:
			var fish:MeshInstance3D=rod.model(kind)
			residents.append(Patrol.new(i,kind,j,fish))
			rod.add_child(fish)
			group.append(fish)
		patches.append({"id":i,"kind":spec[1],"center":spec[0],"fish":group,"residents":residents,"basin":Channels.basin(spec[0]),"wake":wake,"active":false,"gold":false,"cycle":-1,"fright":0.,"alarm_clock":-1.,"visitor":spec.size()>=4})
	hunter.setup(rod)
	forage.setup(rod,patches)
	update(0.)

func startle(id:int,at:Vector2):
	if id<0:return
	var p=patches[id]
	p.alarm_pos=at
	p.fright=RECOVER
	p.alarm_clock=rod.g.s.clock
	p.wake.hide()

func alarm_at(q:Vector2):
	for p in patches:
		if p.fright>0. and rod.in_season(p.kind) and (q.distance_squared_to(p.center)<RANGE*RANGE or q.distance_squared_to(p.alarm_pos)<1.44):
			return p
	return null

func nearest(q:Vector2,upcoming:=false):
	var distance:=RANGE*RANGE
	var found=null
	for p in patches:
		if p.fright>0. or not (p.gathering if upcoming else p.active):continue
		var d:float=q.distance_squared_to(p.center)
		if d<RANGE*RANGE and p.visitor:return p
		if d<distance:
			distance=d
			found=p
	return found

func pool_patch(q:Vector2):
	var basin:=Channels.basin(q)
	if basin<0:return null
	for p in patches:
		if p.basin==basin:return p
	return null

func pool_problem(q:Vector2,bait:int)->String:
	var p=pool_patch(q)
	if p==null:return ""
	if rod.g.s.caught<3:return "先到弧沙湾完成试钓"
	if q.distance_to(PATCHES[p.id][0])>3.55:return "这里是进水道，朝池里抛"
	if not rod.in_season(Eco.KELP):return "藻背鱼夜里停食，白天再来"
	if p.fright>0.:return "鱼群受惊 · 稍等再抛"
	var entering:=false
	var available:=false
	for f in p.residents:
		if not f.mesh.visible:continue
		if f.incoming:entering=true
		else:available=true
	if not available:return "有鱼游入 · 等它进池" if entering else "池里暂时没鱼 · 等海鱼游入"
	if not Eco.possible(Eco.KELP,bait):return "潮池用藻团或基础饵"
	return ""

func site(f):
	return tag.patch if f==tag.fish else patches[f.site_id]

# A cast across the path of a particular fish has priority over the
# general feeding bonus. Use the same choice for the HUD and the hook.
func select_fish(q:Vector2,bait:int):
	if rod.g.s.caught<3 or alarm_at(q):return null
	if tag.nearby(q) and tag.accepts(bait) and tag.available(rod.g):return tag.fish
	var pool=pool_patch(q)
	if pool and pool_problem(q,bait)!="":return null
	var feeding_here=pool if pool else nearest(q)
	var best:float=Patrol.REACH*Patrol.REACH
	var pick=null
	var fallback=null
	var gap:=INF
	for p in patches:
		if pool and p.id!=pool.id:continue
		if p.fright>0. or (not pool and p.gathering) or not Eco.possible(p.kind,bait):continue
		if not rod.in_season(p.kind) or ((p.kind==Eco.WING or p.visitor) and not p.active):continue
		if p.kind==Eco.KELP and (not Eco.grass(q) or Eco.red_pool(p.center)!=Eco.red_pool(q)):continue
		if p.kind==Eco.LANTERN and not Eco.inlet(q) and Eco.Regions.local_port(q)!=Eco.Regions.GLASS:continue
		if p.kind==Eco.ECHO and not Eco.reef(q):continue
		if p.kind==Eco.PEBBLE and Eco.grass(q):continue
		var inside:bool=feeding_here!=null and p.id==feeding_here.id
		for f in p.residents:
			if not f.mesh.visible or f.incoming:continue
			var distance:float=f.last_point.distance_squared_to(q)
			var direct:bool=f.on_path(q)
			if not Eco.possible(p.kind,bait,direct,p.active):continue
			if inside and p.visitor and q.distance_squared_to(p.center)<1.44:return f
			if inside and (pool or distance<=pow(Eco.DISTANCE[p.kind],2)) and (fallback==null or (not p.gold and distance<gap)):
				fallback=f
				gap=distance
			if f.mesh.position.y< -1.45:continue
			var score:float=f.distance_squared(q)
			if score<best:
				pick=f
				best=score
	if fallback!=null and feeding_here.gold and q.distance_squared_to(feeding_here.center)<.36:return fallback
	return pick if pick!=null else fallback

func landed(resident):
	if resident==null:return
	if resident==tag.fish:return
	var s=rod.g.s
	# During the onboarding clock stop, a new individual can arrive immediately.
	if resident.kind==Eco.KELP:
		var now:float=s.clock+s.pool_offset
		s.wild_taken[resident.key]=now
		var start:float=now+randf_range(42.,58.)
		for other in patches[resident.site_id].residents:
			start=maxf(start,s.pool_entries.get(other.key,-100.)+randf_range(22.,30.))
		s.pool_entries[resident.key]=start
	elif resident.kind==Eco.ECHO:rod.EchoStock.vacate(s,resident.key)
	else:s.wild_taken[resident.key]=s.clock if s.taught else -101.-s.caught
	resident.mesh.hide()
	if resident.slot==0:patches[resident.site_id].gold=false

func update(t:float,dt:=0.):
	droplets=0
	tag.update(rod,dt)
	hunter.update(rod,t)
	var clock:float=rod.g.s.clock
	var first_day:bool=rod.g.day()==1
	# The first evening and trade lesson can stop the world clock.
	if (first_day and clock>=1075.) or (not first_day and not rod.g.s.taught):
		rod.g.s.pool_offset+=dt
	var pool_clock:float=clock+rod.g.s.pool_offset
	for p in patches:
		var i:int=p.id
		var spec=PATCHES[i]
		var k:int=p.kind
		var age:float=clock+spec[2]
		var phase:=fposmod(age,PERIOD)
		p.phase=phase
		var open:bool=rod.in_season(k)
		var cycle:=floori(age/PERIOD)
		# Re-evaluate a passage only when the local window changes.
		var seed_value:int=rod.g.s.market_seed
		if p.cycle!=cycle or p.get("migration_seed",-1)!=seed_value:
			p.migration_seed=seed_value
			p.open_window=visiting(i,cycle)
			p.next_window=visiting(i,cycle+1)
		var available:bool=open and p.open_window
		if p.fright>0.:
			p.fright=maxf(0.,p.fright-dt)
			if not open or clock-p.alarm_clock>=RECOVER or clock<p.alarm_clock:p.fright=0.
		p.cycle=floori(age/PERIOD)
		p.center=spec[0]+Vector2(.33*sin(age*.29),.24*cos(age*.34))
		p.rush=k==Eco.ECHO and hunter.rush
		if k==Eco.ECHO:p.center+=hunter.SHOREWARD*hunter.drive
		p.active=available and phase<Eco.active_minutes(k) and rod.g.s.caught>=3
		# Only one gold individual per feeding window, including across save/load.
		p.gold=p.active and (p.cycle+i*3)%7==0 and rod.g.s.gold_windows.get(i,-1)!=p.cycle
		var close:bool=rod.g.xy().distance_squared_to(p.center)<48.*48.
		var can_start:bool=clock+(PERIOD-phase)<=1075. if first_day else rod.g.s.taught
		p.gathering=can_start and close and open and phase>=PERIOD-3. and rod.g.s.caught>=3 and rod.in_season(k,PERIOD-phase) and p.next_window
		# Rise from deeper water as prey gathers, then ease back down after feeding.
		var end:=Eco.active_minutes(k)
		p.approach=1.-smoothstep(end-(2.85 if p.visitor else 1.5),end,phase) if p.active else 0.
		if p.gathering:p.approach=smoothstep(PERIOD-3.,PERIOD,phase)
		if p.visitor and rod.g.s.wild_taken.get("%d/0"%i,-100.)+spec[2]>=cycle*PERIOD:
			p.active=false
			p.gold=false
		p.food_visible=p.gathering or (p.active and close)
		var following:bool=rod.feeding_id==i and (rod.state!=rod.WAITING or rod.elapsed>=rod.flight)
		p.surface=p.active and close and p.fright<=0.
		p.wake.hide()
		var occupied:=false
		for j in p.fish.size():
			var fish:MeshInstance3D=p.fish[j]
			var resident=p.residents[j]
			var pool:=k==Eco.KELP
			var arrival:=0
			if p.visitor:
				# Recasting and restoring cannot reroll the individual that rose
				# in the three seconds before this passage.
				var wave:=cycle+(1 if p.gathering else 0)
				arrival=hash([seed_value,wave,i])
				if rod.resident==resident and rod.state!=rod.IDLE:arrival=resident.cohort
			var present:bool=resident.refresh(rod.g.s.wild_taken,pool_clock if pool else clock,arrival,rod.g.s.echo_returns)
			if present:occupied=true
			if pool:
				resident.entry_age=pool_clock-rod.g.s.pool_entries.get(resident.key,-100.)
				resident.incoming=resident.entry_age<Channels.PASSAGE
				present=present and resident.entry_age>=0.
			if j==0 and (not present or resident.incoming):p.gold=false
			fish.visible=present and (open or pool) and close and not (following and rod.resident==resident)
			if p.visitor and not (p.gathering or p.active):fish.hide()
			if fish.visible:
				resident.return_time=maxf(0.,resident.return_time-dt)
				swimmer(p,resident,t+i)
		if k==Eco.ECHO and not occupied:
			p.active=false
			p.gathering=false
			p.food_visible=false
			p.surface=false
	spray.visible_instance_count=droplets
	forage.update(t)

func swimmer(p,resident,t:float):
	var fish:MeshInstance3D=resident.mesh
	var j:int=resident.slot
	var wing:bool=p.kind==Eco.WING
	var pool:bool=p.kind==Eco.KELP
	var at:=fposmod(t-1.7+3.35,6.7)-3.35
	var a:float=t*resident.speed+resident.seed_angle
	var d:Vector2=resident.offset(t)
	var panic:=0.
	if p.fright>0.:
		var age:float=RECOVER-p.fright
		panic=smoothstep(0.,.46,age)*(1.-smoothstep(.66,RECOVER,age))
	elif p.kind==Eco.ECHO:
		panic=hunter.scattering
	# A turn and a short radial burst, then bend the path back to the school.
	var flee:=Vector2.from_angle(2.4*j+.61)
	if p.kind==Eco.ECHO and p.fright<=0.:flee=Vector2.from_angle(-1.16+.58*j)
	var offset:=flee*panic*(.78 if pool else 1.46)
	var pos:Vector2=p.center+d+offset
	if p.visitor and p.approach<1.:
		var port:=Eco.Regions.local_port(p.center)
		if port>=0:
			var away:Vector2=(p.center-Eco.Regions.CENTERS[port]).normalized()
			var turn:=.34 if p.gathering else -.34
			var outward:float=.36 if p.kind==Eco.FAN and port==Eco.Regions.GLASS else (1.4 if p.kind in [Eco.HOOKFOOT,Eco.SUNBELL] else 3.28)
			pos+=away.rotated(turn)*outward*(1.-p.approach)
	var arriving:bool=pool and resident.incoming
	var deepening:=0.
	if arriving:
		var u:float=resident.entry_age/Channels.PASSAGE
		var run:=Channels.LENGTH*(1.-u)
		var channel:=Channels.course(p.basin==1,run)
		channel.x+=.085*sin(t*2.+resident.seed_angle)
		pos=channel.lerp(pos,smoothstep(.88,1.,u))
		deepening=1.-smoothstep(.0,.52,u)
	var returning:float=smoothstep(0.,2.2,resident.return_time)
	if returning>0.:pos=pos.lerp(Vector2(resident.rejoin.x,resident.rejoin.z),returning)
	var bed:float=rod.g.land.height(pos)
	# Shorten the excursion at a bank instead of snapping to the same point.
	if bed>-.26:
		var wet:Vector2=p.center
		var dry:=pos
		for n in 8:
			var mid:=wet.lerp(dry,.5)
			if rod.g.land.height(mid)<-.26:wet=mid
			else:dry=mid
		pos=wet
		bed=rod.g.land.height(pos)
	if bed>-.14:
		fish.hide()
		return
	resident.steer(pos,t)
	# Reserve clearance below the head and tail on a sloping bottom.
	var half_body:Vector2=resident.direction*(resident.cm*.004)
	var head:float=rod.g.land.height(pos+half_body)
	var tail:float=rod.g.land.height(pos-half_body)
	var bottom:float=maxf(bed,maxf(head,tail))+.062+resident.cm*.001
	bottom=minf(bottom,-.09)
	var near:float=p.approach if j==0 else 0.
	var depth:float=-.98-.24*j+.1*sin(a*2.+j)
	var pitch:=0.
	# Start a breach only when the whole arc fits inside the feeding window.
	var apex:float=p.phase-at
	var leap:bool=p.surface and j==0 and wing and apex>.65 and apex<Eco.active_minutes(p.kind)-.7
	if leap:
		var height:=.45
		var crossing:=sqrt(height/4.905)
		for side in [-1.,1.]:
			var age:float=at-crossing*side
			if age<0. or age>.88:continue
			var spot:Vector2=p.center+resident.offset(t-age)
			splash(spot,age,.68 if side<0 else .83)
			p.wake.position=Vector3(spot.x,.057,spot.y)
			p.wake.material_override.set_shader_parameter("age",age)
			p.wake.show()
		var flight:=height-4.905*at*at
		var influence:=smoothstep(-.78,-.15,flight)
		depth=lerpf(depth+.23*near,flight,influence)
		pitch=clampf(atan2(9.81*at,1.9),-.82,.83)*influence
	if p.kind==Eco.PEBBLE:
		var dig:=smoothstep(.1,.94,sin(a*3.+j))
		depth=lerpf(maxf(-.94,bed+.18),maxf(bottom,-1.23),dig)
		pitch=.44*dig
	elif pool:
		depth=-.27-.03*j+.045*cos(a*3.+j)-deepening*1.5
		if not rod.in_season(Eco.KELP):depth-=.12
		pitch=.31*maxf(0.,sin(a*4.))
	elif p.kind==Eco.ECHO:
		depth+=.52*near+.13*cos(a)+.18*hunter.drive*near
	elif p.kind==Eco.SUNBELL:
		depth=-1.9+1.55*near+.09*sin(a*3.)
	elif p.kind==Eco.ORBIT:
		depth=-1.75+1.31*near+.13*cos(a*2.)
	elif p.kind==Eco.FRECKLE:
		depth=-2.1+1.73*near+.08*sin(a*2.3)
	elif p.kind in [Eco.CROWN,Eco.MIRROR,Eco.RIVET]:
		var graze:=smoothstep(.12,.94,sin(a*3.1))
		depth=lerpf(-.47,bed+.14,graze)
		if p.kind==Eco.RIVET:depth=maxf(bottom,bed+.21+.074*sin(t*8.))
		pitch=.46*graze
	elif p.kind==Eco.FAN:
		var pulse:=pow(maxf(0.,sin(t*1.72+resident.seed_angle)),2.3)
		depth=lerpf(maxf(bottom,-2.45),-.71+.21*pulse,near)
		pitch=.12*pulse
	elif p.kind==Eco.SHINGLE:
		var sift:=smoothstep(-.2,.74,sin(t*2.15+resident.seed_angle))
		depth=lerpf(-2.25,lerpf(-.64,maxf(bottom,bed+.155),sift),near)
		pitch=.58*sift
	elif p.kind==Eco.GLAZE:
		depth=-2.16+1.81*near+.112*sin(a*2.4)
	elif p.kind==Eco.WALTZ:
		depth=-1.94+1.46*near+.1*sin(t*TAU/1.86)
		var pulse:=fposmod(t,3.72)
		if p.surface and pulse<1.86:
			p.wake.position=Vector3(pos.x,.047,pos.y)
			p.wake.material_override.set_shader_parameter("age",fposmod(pulse,.62))
			p.wake.show()
	elif p.kind==Eco.ANCHOR:
		depth=-2.39+1.5*near+.42*pow(maxf(0.,sin(t*1.1+resident.seed_angle)),4.)
	elif p.kind==Eco.HOOKFOOT:
		depth=lerpf(maxf(bottom,-1.85),-.56+.12*sin(t*2.1),near)
		pitch=.19*sin(t*2.1)
	elif p.kind==Eco.GLASSWING:
		depth=-1.96+1.44*near+.12*cos(a*2.)
	elif p.kind==Eco.SHUTTLE:
		depth=-1.86+1.62*near+.05*sin(a*4.)
	elif p.kind in [Eco.LANTERN,Eco.RIBBON]:
		depth+=.63*near+.1*sin(a*2.)
	if panic>0.:depth-=panic*(.82 if p.fright>0. else -.18)
	depth=maxf(bottom,lerpf(depth,resident.rejoin.y,returning))
	fish.position=Vector3(pos.x,depth,pos.y)
	fish.rotation=Vector3(.08*sin(a)+resident.bank,atan2(resident.direction.y,-resident.direction.x),pitch)
	fish.set_instance_shader_parameter("beat",t*4.3+resident.seed_angle*2.5 if p.kind==Eco.FAN else t*8.+j)
	fish.set_instance_shader_parameter("effort",.58 if leap else .16+.83*panic)
	fish.set_instance_shader_parameter("gilded",p.gold and j==0)
	fish.set_instance_shader_parameter("toxic",pool and Eco.red_pool(p.center))

func splash(spot:Vector2,age:float,force:float):
	for n in 10:
		var speed:float=(1.3+.39*(n%5))*force
		var height:=age*(speed-4.905*age)
		if height<0.:continue
		var size:=Vector3(.029,.074,.029)*force*(1.-age)
		var pos:=spot+Vector2.from_angle(n*2.4)*(.065+age*(.66+.21*(n%3)))
		var basis:=Basis.from_scale(size).rotated(Vector3.FORWARD,.32*sin(n*2.4))
		spray.set_instance_transform(droplets,Transform3D(basis,Vector3(pos.x,.04+height,pos.y)))
		droplets+=1
