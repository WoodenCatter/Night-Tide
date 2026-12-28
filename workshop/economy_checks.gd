extends "res://workshop/playthrough.gd"

# Seeded day planner, not a real-time playthrough. Use live catch tables,
# individual reef fish and the shop itinerary. Aim, missed strikes, travel
# and menu time are assumptions, grouped here so we can vary them.
const Eco=preload("res://demo/ecology.gd")
const Stock=preload("res://demo/echo_stock.gd")
const Supplies=preload("res://demo/panel.gd")
const WEST:=Vector2(-49.,-8.)
const BAY:=Vector2(-36.,6.3)
const RUNS:=64
const Tackle=preload("res://demo/tackle.gd")
const Laser=preload("res://demo/laser_tuning.gd")
const STEPS:=Tackle.PRICES
const ADVANCED:=STEPS[0]+STEPS[1]+STEPS[2]
const COMPLETE:=ADVANCED+STEPS[3]
const ROUTES:=[
	# label, profile, peace, share of day targeting reef, aim, landing, seconds between casts
	["mixed",0,false,.43,.74,.91,4.],
	["combat",1,false,.43,.74,.91,4.],
	["peace",0,true,.43,.74,.91,4.],
	["reef",0,false,1.,.90,.95,2.5],
	["blind",0,false,.43,0.,.86,5.],
	["laser",1,false,.43,.74,.91,4.],
	["laser_leisure",0,false,.43,.74,.91,4.],
]
var rng:=RandomNumberGenerator.new()
var rod
var s
var residents
var route:Array
var weapon:bool

func weight(kind:int)->float:
	var cm:=snappedf(rng.randf_range(.72,1.38)*Eco.SIZE_CM[kind],.1)
	return Eco.mass(kind,cm,rng.randf_range(.8,1.2))

func receipt(kind:int,kg:float)->int:
	# Sell every fish at the next morning stop. Assume intentional unlocking
	# of keepsakes. No processing, credit cheat, or resale of materials.
	return rod.price({"kind":kind,"kg":kg})

func cast(west:bool,ledger:Dictionary):
	var q:=WEST if west else BAY
	var resident=null
	if west and rng.randf()<route[4]:
		for fish in residents:
			if fish.refresh(s.wild_taken,s.clock,0,s.echo_returns):
				resident=fish
				break
	var bait:=1 if ledger.bait>0 else 0
	if bait:ledger.bait-=1
	var kind:int=Eco.ECHO if resident else rod.species(q,bait)
	var kg:float=resident.kg if resident else weight(kind)
	var strength:=clampf(.22+sqrt(kg)*.45,.28,1.21)
	var distance:=7. if west else 5.5
	var lift:=.34+.055*distance
	var flight:=sqrt(2.*lift/rod.GRAVITY)+sqrt(2.*(2.3+lift)/rod.GRAVITY)
	var watch:=rng.randf_range(5.,7.) if resident else rng.randf_range(10.,16.)
	var reel:=2.25+1.42*strength+.058*distance
	if not weapon and ledger.level>=1:reel/=Tackle.REEL_RATE
	# Skilled de-tensioning over one or more bursts. Includes recovery time.
	reel+=ceilf(reel/rod.RUN_INTERVAL[kind])*rod.RUN_DURATION[kind]*1.1
	s.clock+=flight+watch+reel+rng.randf_range(.5,1.5)*route[6]
	ledger.casts+=1
	if rng.randf()>route[5]:return
	if resident:Stock.vacate(s,resident.key)
	if kind==Eco.ECHO:
		Stock.take(s,q,{})
		ledger.echoes+=1
	ledger.bag+=1
	s.caught+=1
	ledger.pending+=receipt(kind,kg)

func market(day:int,ledger:Dictionary):
	# A basic kit, one small boat and one expanded cabin. Only buy once,
	# with the same limits as the real daily trading window.
	ledger.cash+=ledger.pending
	ledger.sales+=ledger.pending
	ledger.pending=0
	ledger.bag=0
	ledger.bait+=20
	ledger.meals+=1
	ledger.patches+=1
	if ledger.bait<32:
		ledger.cash-=Supplies.COST[0]
		ledger.bait+=10
	while ledger.food<70.:
		if ledger.meals>0:ledger.meals-=1
		else:ledger.cash-=Supplies.COST[3]
		ledger.food=minf(100.,ledger.food+40.)
	if ledger.med<1:
		ledger.cash-=Supplies.COST[4]
		ledger.med+=1
	if day==2 and ledger.cash>=g.sea.PRICE[1]:
		ledger.cash-=g.sea.PRICE[1]
		ledger.boat=1
	if not ledger.rod and ledger.cash>=Supplies.COST[5]:
		ledger.cash-=Supplies.COST[5]
		ledger.rod=true
	if ledger.capacity==24 and ledger.cash>=Supplies.COST[6]:
		ledger.cash-=Supplies.COST[6]
		ledger.capacity=32
	if not ledger.expanded and ledger.cash>=g.home.module_price(0):
		ledger.cash-=g.home.module_price(0)
		ledger.expanded=true
	if not weapon and ledger.rod:invest(ledger,STEPS,ledger.seconds)

func invest(ledger:Dictionary,costs:Array,seconds:float):
	while ledger.level<costs.size() and ledger.cash>=costs[ledger.level]:
		ledger.cash-=costs[ledger.level]
		ledger.level+=1
		if ledger.level==3:ledger.advanced=seconds/3600.
		if ledger.level==4:ledger.complete=seconds/3600.

func merchant(day:int,ledger:Dictionary):
	if day!=ledger.visit:return
	ledger.visit+=g.rover.gap(day)
	g.rover.restock(day)
	if route[1]==1 and not ledger.tower and ledger.cash>=g.rover.STOCK[5][2] and 5 in g.rover.stock:
		ledger.cash-=g.rover.STOCK[5][2]
		ledger.tower=true
	if ledger.boat<2 and ledger.cash>=g.sea.PRICE[2]:
		ledger.cash-=g.sea.PRICE[2]
		ledger.boat=2
	for i in g.rover.stock:
		if i>=3 or s.mods[i]:continue
		var cost:int=g.rover.STOCK[i][2]
		if ledger.cash<cost:continue
		ledger.cash-=cost
		s.mods[i]=true
	var at:float=ledger.seconds+g.minute()-390.
	if ledger.mods<0. and not false in s.mods:ledger.mods=at/3600.
	if weapon:invest(ledger,Laser.PRICES,at)

func campaign(world_seed:int)->Dictionary:
	rng.seed=hash([world_seed,"economy"])
	s.market_seed=world_seed
	s.caught=3
	s.echo_stock={}
	s.echo_returns={}
	s.wild_taken={}
	s.mods=[false,false,false]
	s.erase("stock_date")
	var ledger:={"cash":6,"pending":receipt(1,weight(1))+2*receipt(0,.2),"bag":3,"capacity":24,"rod":false,"tower":false,"expanded":false,
		"bait":9,"food":65.,"meals":2,"med":1,"patches":1,"boat":0,"visit":2,"casts":0,"echoes":0,"sales":0,
		"seconds":rng.randf_range(240.,420.),"level":0,"advanced":-1.,"complete":-1.,"mods":-1.}
	for day in range(2,102):
		ledger.seconds+=rng.randf_range(24.,48.) # paused sale, supply and gear menus
		market(day,ledger)
		if ledger.complete>=0. and ledger.mods>=0.:break
		var dawn:float=(day-1)*1440.+390.
		var sunset:=dawn+690.
		s.clock=dawn+rng.randf_range(32.,66.)
		# Merchant is visited after 09:00. No money from this day's fishing
		# is spendable until the next 06:30 sales window.
		var visit:bool=day==ledger.visit
		var change:float=dawn+690.*route[3]
		var switched:=false
		while s.clock<sunset-26. and ledger.bag<ledger.capacity:
			if visit and s.clock>=dawn+150.:
				ledger.seconds+=12.
				s.clock+=35.
				merchant(day,ledger)
				visit=false
				continue
			if not switched and s.clock>=change:
				s.clock+=18.
				switched=true
			cast(not switched,ledger)
		var elapsed:float=s.clock-dawn
		ledger.seconds+=elapsed+maxf(0.,690.-elapsed)/g.seat.SPEED
		var raid:=0.
		if not route[2]:
			raid=g.life.WARNING+g.life.PROFILES[route[1]].duration(rng,day)+rng.randf_range(5.,18.)
			if route[1]==1 and rng.randf()<.45:ledger.med-=1
		# One short night run to Gull Rock every fourth day. No profit
		# assigned to exploration. Allocate one patch for the cheap hull.
		var voyage:=0.
		if day%4==0 and ledger.boat:
			var tier:int=ledger.boat
			var distance:float=g.sea.PORTS[0].distance_to(g.sea.PORTS[1])
			voyage=2.*distance/(g.sea.SPEED[tier]*(.85 if tier==1 else 1.))+90.
			if tier==1:ledger.patches-=1
		var awake:=690.+raid+voyage
		ledger.food-=(awake*g.life.FOOD_PER_HOUR+(1440.-awake))/60.
		ledger.seconds+=raid+voyage+rng.randf_range(26.,48.) # base upkeep and sleep transitions
	ledger.cr_hour=ledger.sales*3600./ledger.seconds
	ledger.echo_day=float(ledger.echoes)/maxi(1,g.day()-1)
	return ledger

func quantiles(values:Array)->Array:
	values.sort()
	var result:=[]
	for p in [.1,.5,.9]:result.append(snappedf(values[floori(p*values.size())],.01))
	return result

func run():
	if not "--demo-test" in OS.get_cmdline_user_args():quit(1);return
	g=load("res://demo/night_tide.tscn").instantiate()
	root.add_child(g)
	current_scene=g
	g.set_process(false)
	g.set_physics_process(false)
	rod=g.school
	s=g.s
	residents=rod.feeding.patches[1].residents
	check(rod.habitat(WEST,1) and not rod.habitat(BAY,1),"benchmark fishing depths")
	print("SAMPLE tackle ",ADVANCED," / ",COMPLETE," laser ",Laser.PRICES.slice(0,3).reduce(func(a,b):return a+b)," / ",Laser.PRICES.reduce(func(a,b):return a+b),". P10 P50 P90 over ",RUNS," seeds")
	for row in ROUTES:
		route=row
		weapon=route[0].begins_with("laser")
		var total:int=Laser.PRICES.reduce(func(a,b):return a+b) if weapon else COMPLETE
		var solvent:=true
		var results:={"advanced":[],"complete":[],"mods":[],"cr_hour":[],"echo_day":[]}
		for world_seed in RUNS:
			var data:=campaign(world_seed)
			if data.cash<0 or data.patches<0 or data.sales+6<total+data.cash:solvent=false
			for key in results:
				if data[key]>=0.:results[key].append(data[key])
		for key in results:
			var values:Array=results[key]
			print("SAMPLE ",route[0]," ",key," ",quantiles(values) if values else []," missing ",RUNS-values.size())
		check(results.advanced.size()==RUNS,"all routes can reach advanced gear "+route[0])
		check(results.complete.size()==RUNS,"full gear "+route[0])
		check(solvent,"purchases covered by sales "+route[0])
		if row[0] in ["mixed","combat","peace","laser","laser_leisure"] and results.complete.size()==RUNS:
			var high:float=results.advanced[RUNS/2]
			var final_time:float=results.complete[RUNS/2]
			check(high>=3. and high<=4. and absf(final_time-8.)<.8,"median progression "+route[0])
	if "--save-test" in OS.get_cmdline_user_args():g.erase_save()
	print("TEST ERRORS ",errors)
	quit(errors)
