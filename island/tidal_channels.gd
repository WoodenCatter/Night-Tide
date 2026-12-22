extends RefCounted
# Terrain, fishing and immigration share these two channel centrelines.
const WEST:=Vector2(-12.,-32.4)
const EAST:=Vector2(-3.,-33.)
const LENGTH:=14.
const PASSAGE:=18.

static func course(east:bool,run:float)->Vector2:
	var origin:=EAST if east else WEST
	var side:=1. if east else -1.
	var bend:=.27*run+.66*sin(run*.78)+.24*sin(run*1.34)
	return origin+Vector2(side*bend,-run)

static func width(east:bool,run:float)->float:
	return (.55 if east else .82)+.19*cos(run*1.1)+.42*smoothstep(4.4,7.5,run)

static func carve(p:Vector2,y:float)->float:
	if p.y> -32. or p.y< -44. or p.x< -19. or p.x>4.:return y
	for east in [false,true]:
		var run:float=(EAST.y if east else WEST.y)-p.y
		if run<0.:continue
		var gap:=absf(p.x-course(east,run).x)
		var edge:=width(east,run)
		var blend:=smoothstep(0.,1.6,run)*(1.-smoothstep(8.,11.,run))
		blend*=1.-smoothstep(edge*.62,edge+1.04,gap)
		var floor_y:=(-.51 if east else -.66)+.045*sin(run*1.2)
		y=lerpf(y,minf(y,floor_y),blend)
	return y

# Returns the basin index, including the throat up to the surf line.
static func basin(q:Vector2)->int:
	if q.y> -28. or q.y< -39.:return -1
	for i in 2:
		var origin:Vector2=EAST if i else WEST
		var run:=origin.y-q.y
		if ((q-origin)*Vector2(.84,1.12)).length_squared()<3.55*3.55:return i
		if run>0. and absf(q.x-course(i==1,run).x)<width(i==1,run)+1.04:return i
	return -1
