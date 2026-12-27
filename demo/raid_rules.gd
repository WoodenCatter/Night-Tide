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

func duration(rng:RandomNumberGenerator)->float:
	return rng.randf_range(minimum,maximum)
