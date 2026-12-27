extends SceneTree

const Crowd=preload("res://demo/shore_crowd.gd")
var grid=Crowd.new()
var errors:=0

# Full reference using exactly the same pressure curve for correctness.
func reference(points:PackedVector2Array):
	var expected:=PackedVector2Array()
	expected.resize(points.size())
	var count:=0
	for i in points.size():
		for j in i:
			var delta:=points[i]-points[j]
			var d:=delta.length()
			if d>=Crowd.RANGE:continue
			count+=1
			var normal:=delta/d if d>.0001 else Vector2.from_angle(i*2.4+j*1.6)
			var impulse:=normal*Crowd.pressure(d)
			expected[i]+=impulse
			expected[j]-=impulse
	grid.solve(points)
	if count!=grid.neighbors:errors+=1
	for i in points.size():
		if expected[i].distance_to(grid.forces[i])>.0001:errors+=1

# Original life.advance separation loop, including both directions.
# Every agent is moving. No targeting, terrain, animation or rendering.
func old_loop(agents:Array):
	for f in agents:
		var dir:=Vector2.RIGHT
		for other in agents:
			if is_same(f,other):continue
			var off:Vector2=f.p-other.p
			if off.length_squared()<1.85:dir+=off.normalized()*(1.36-off.length())*.96
		f.avoid=dir

func measure(n:int,compact:=false):
	var agents:=[]
	var coords:=PackedVector2Array()
	var rng:=RandomNumberGenerator.new()
	rng.seed=17019
	var span:=3. if compact else 30.
	for i in n:
		var p:=Vector2(rng.randf()-.5,rng.randf()-.5)*span
		coords.append(p)
		agents.append({"p":p,"avoid":Vector2.ZERO})
	reference(coords)
	var old:=[]
	var new_time:=[]
	for loop in 24:
		for k in 2:
			var fast:=(loop+k)%2==0
			var start:=Time.get_ticks_usec()
			if fast:grid.gather(agents)
			else:old_loop(agents)
			var elapsed:=Time.get_ticks_usec()-start
			if loop>=3:
				if fast:new_time.append(elapsed)
				else:old.append(elapsed)
	old.sort()
	new_time.sort()
	print("agents=%d span=%d old_checks=%d new_checks=%d neighbors=%d old_us=%d new_us=%d p95_us=%d"%[n,int(span),n*(n-1),grid.checks,grid.neighbors,old[10],new_time[10],new_time[19]])

func _initialize():
	reference(PackedVector2Array([Vector2.ZERO,Vector2.ZERO,Vector2(-.01,-.1),Vector2(-1.6,-.5),Vector2(1.6,0)]))
	for n in [10,50,100,200,500]:measure(n)
	measure(200,true)
	print("TEST ERRORS ",errors)
	quit(errors)
