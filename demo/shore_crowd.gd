extends RefCounted

# Main owns the actor list. A worker gets only one private batch of numbers.
# Public readers see the previous completed batch until the same-tick join.
const RANGE:=1.6
const COMFORT:=1.36
const CELLS:=[Vector2i(-1,-1),Vector2i(0,-1),Vector2i(1,-1),
	Vector2i(-1,0),Vector2i.ZERO,Vector2i(1,0),
	Vector2i(-1,1),Vector2i(0,1),Vector2i(1,1)]
const AUTO_LIMIT:=96
enum { AUTO, SERIAL, WORKER }
var mode:=AUTO
var can_thread:=OS.get_processor_count()>=4 and not OS.has_feature("web")
var published:=Batch.new()
var writing:=Batch.new()
var job:=-1
var parallel:=false
var elapsed_us:=0
var wait_us:=0
var dispatch_us:=0
var commit_us:=0
var points:PackedVector2Array:
	get:return published.points
var forces:PackedVector2Array:
	get:return published.forces
var checks:int:
	get:return published.checks
var neighbors:int:
	get:return published.neighbors
var crowded:int:
	get:return published.crowded

class Batch:
	var points:=PackedVector2Array()
	var forces:=PackedVector2Array()
	var heads:Dictionary[Vector2i,int]={}
	var tail:=PackedInt32Array()
	var links:=PackedInt32Array()
	var checks:=0
	var neighbors:=0
	var crowded:=0
	var compute_us:=0

	static func pressure(gap:float)->float:
		return maxf(0.,RANGE-gap)*.25+maxf(0.,COMFORT-gap)*1.55+maxf(0.,1.06-gap)*3.1

	func compute():
		var start:=Time.get_ticks_usec()
		checks=0
		neighbors=0
		crowded=0
		heads.clear()
		var count:=points.size()
		links.resize(count)
		links.fill(-1)
		tail.resize(count)
		forces.resize(count)
		forces.fill(Vector2.ZERO)
		for i in count:
			var p:=points[i]
			var key:=Vector2i((p/RANGE).floor())
			var sum:=Vector2.ZERO
			for offset in CELLS:
				var j:int=heads.get(key+offset,-1)
				while j>=0:
					checks+=1
					var diff:=p-points[j]
					if diff.length_squared()<RANGE*RANGE:
						neighbors+=1
						var gap:=diff.length()
						if gap<.85:crowded+=1
						var normal:=diff/gap if gap>.0001 else Vector2.from_angle(i*2.4+j*1.6)
						var force:=normal*pressure(gap)
						sum+=force
						forces[j]-=force
					j=links[j]
			forces[i]=sum
			# Append, never prepend. Keep the old per-cell summation order.
			var head:int=heads.get(key,-1)
			if head<0:
				heads[key]=i
				tail[i]=i
			else:
				links[tail[head]]=i
				tail[head]=i
		compute_us=Time.get_ticks_usec()-start

func begin(agents:Array):
	# Small packs finish before the cost of handing work to the pool pays off.
	assert(job<0)
	var start:=Time.get_ticks_usec()
	var n:=agents.size()
	writing.points.resize(n)
	for i in n:writing.points[i]=agents[i].p
	parallel=n>0 and can_thread and (mode==WORKER or (mode==AUTO and n>=AUTO_LIMIT))
	if parallel:
		job=WorkerThreadPool.add_task(writing.compute,true,"Night Tide avoidance")
		if job<0:parallel=false
	dispatch_us=Time.get_ticks_usec()-start
	if not parallel:writing.compute()

func join():
	wait_us=0
	if job>=0:
		var start:=Time.get_ticks_usec()
		WorkerThreadPool.wait_for_task_completion(job)
		wait_us=Time.get_ticks_usec()-start
		job=-1

func finish(agents:Array):
	join()
	var start:=Time.get_ticks_usec()
	var previous:=published
	published=writing
	writing=previous
	assert(agents.size()==published.forces.size())
	for i in agents.size():
		if agents[i]!=null:agents[i].avoid=published.forces[i].limit_length(1.8)
	commit_us=Time.get_ticks_usec()-start
	elapsed_us=dispatch_us+published.compute_us+commit_us

func reset():
	# Defeat can stop a trial from inside strike(), before the normal join.
	join()
	published.points.clear()
	published.compute()
	parallel=false
	elapsed_us=0
	wait_us=0
	dispatch_us=0
	commit_us=0

func gather(agents:Array):
	begin(agents)
	finish(agents)

func solve(positions:PackedVector2Array):
	assert(job<0)
	published.points=positions
	published.compute()

# Soft personal space at fin tips, much firmer when bodies overlap.
static func pressure(gap:float)->float:
	return Batch.pressure(gap)
