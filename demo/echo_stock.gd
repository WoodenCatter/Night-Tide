extends RefCounted

# Each coast stores the game minute when its fishing pressure will reach zero.
# A voyage, a night's sleep and an afternoon on shore all use the same clock.
const RETURN_MINUTES:=180.
const ARRIVAL_GAP:=240.
const LIMIT:=8.
const WINDOW:=20.
const RELEASE_MINUTES:=10.

# The three reef slots share one incoming shoal. One replacement swims in
# at a time, even if the whole pod was taken during a single feeding rush.
static func vacate(s:Dictionary,key:String):
	var next:float=s.clock+RETURN_MINUTES
	for arrival in s.echo_returns.values():next=maxf(next,arrival+ARRIVAL_GAP)
	s.wild_taken[key]=s.clock
	s.echo_returns[key]=next

static func coast(q:Vector2)->int:
	if absf(q.x)>=absf(q.y):return 0 if q.x<0. else 1
	return 2 if q.y<0. else 3

static func pressure(s:Dictionary,q:Vector2)->float:
	return clampf((s.echo_stock.get(coast(q),0.)-s.clock)/RETURN_MINUTES,0.,LIMIT)

static func present(s:Dictionary,q:Vector2,base:float,plankton:=false)->bool:
	# A rejected plankton cast costs nothing. Recasting or reloading in the
	# same feeding window must not roll another fish.
	var rng:=RandomNumberGenerator.new()
	rng.seed=hash([s.market_seed,"echo",coast(q),floori(s.clock/WINDOW),-1 if plankton else s.caught])
	return rng.randf()<base*maxf(.05,1.-pressure(s,q)/LIMIT)

static func take(s:Dictionary,q:Vector2,fish:Dictionary):
	var before:=pressure(s,q)
	var after:=minf(LIMIT,before+1.)
	var area:=coast(q)
	s.echo_stock[area]=s.clock+after*RETURN_MINUTES
	fish.echo_coast=area
	fish.echo_time=s.clock
	fish.echo_credit=(after-before)*RETURN_MINUTES

static func release(s:Dictionary,fish:Dictionary):
	if not fish.has("echo_coast"):return
	var elapsed:float=s.clock-fish.echo_time
	if elapsed<0. or elapsed>RELEASE_MINUTES:return
	var area:int=fish.echo_coast
	if not s.echo_stock.has(area):return
	s.echo_stock[area]-=fish.echo_credit
	if s.echo_stock[area]<=s.clock:s.echo_stock.erase(area)
