extends Resource

# Immutable during a wave. Zero strikes means unlimited combat intent.
@export var title:String
@export var strikes:int
@export var batch:int
@export var period:float
@export var minimum:float
@export var maximum:float
const DAMAGE:=10
const WALL_HP:=300
const TOWER_HP:=150
const WINDUP:=.72
const RECOVERY:=1.28

func duration(rng:RandomNumberGenerator,day:=0)->float:
	# The first playable defence happens on day two, before most upgrades.
	return rng.randf_range(minimum,minf(maximum,25.) if day==2 else maximum)

# Each entry is an absolute raid time and a lateral offset along the beach.
# Generate only the current wave. Unspent entries are part of the save.
func arrivals(rng:RandomNumberGenerator,day:int,wave:int,start:float,end:float)->Array:
	var count:=batch
	if strikes>0 and wave>0:count=1
	if strikes==0 and day>=4 and wave%2==1:count+=1
	var shift:=rng.randf_range(-.72,.72)
	var result:=[]
	var at:=start
	var reverse:=rng.randf()<.5
	for i in count:
		if strikes==0 and i>0:at+=rng.randf_range(.45,1.24)
		if at>=end:break
		var lane:=(i-(count-1)*.5)*1.65
		if reverse:lane=-lane
		result.append(Vector2(at,shift+lane+rng.randf_range(-.18,.18)))
	return result
