extends RefCounted

enum { HUNT, WINDUP, SETTLE, RETURN }
# Route preference is persistent. It cannot change damage, aggression or
# collision. Derive it from an existing save field without drawing new RNG.
enum { HUNTER, BREAKER, FLANKER }
const WALL_COST:=[1.,.48,1.65]

static func style_for(phase:float)->int:
	var roll:=fposmod(phase*7./TAU,1.)
	if roll<.25:return BREAKER
	if roll>=.75:return FLANKER
	return HUNTER

const SETTLE_TIME:=1.
const SAVED:=["intent","idle","temper","retreat","return_limit","leaving","anger"]

static func setup(f:Dictionary,rules):
	f.merge({"anger":rules.strikes,"leaving":false,"retreat":0.,"return_limit":20.,"idle":0.,"temper":1.,"intent":HUNT},true)

static func windup(f):
	f.intent=WINDUP
	f.windup=preload("res://demo/raid_rules.gd").WINDUP

static func disengage(f):
	f.leaving=true
	f.intent=SETTLE
	f.windup=0.
	f.threat=0.
	f.provoked=-1
	f.memory=0.
	f.retreat=0.
	f.return_limit=maxf(20.,8.+f.p.distance_to(f.origin)/2.8)
	f.think=0.
	f.target={"kind":"settle","p":f.p,"range":.15}

static func landed(f,rules):
	f.idle=0.
	if rules.strikes==0:return
	f.anger=maxi(0,f.anger-1)
	if f.anger==0:disengage(f)

static func interrupt(f,manual:bool,rules):
	if f.leaving:
		if not manual:return
		setup(f,rules)
		f.target={}
		f.think=0.
	f.intent=HUNT

static func tick(f,rules,dt:float,ebb:bool,outer:bool):
	# A lost target must not block sleep indefinitely in leisure mode.
	# Active attackers still get all five strikes even after the last wave.
	if not f.leaving and rules.strikes>0:
		f.idle+=dt
		if f.anger<=0 or (ebb and f.idle>(32. if outer else 18.) and f.windup<=0.):
			disengage(f)
	if f.leaving:
		f.retreat+=dt
		f.temper=move_toward(f.temper,0.,dt/SETTLE_TIME)
		if f.retreat>=SETTLE_TIME:f.intent=RETURN
