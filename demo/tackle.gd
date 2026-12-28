extends RefCounted

# A saved rod flag still distinguishes the two original rods. Only the
# four subsequent upgrades cost an entry in this table.
const PRICES:=[120,390,1040,2200]
const NAMES:=["远岸竿","轻浪竿","寻迹竿","听潮竿","逐浪竿"]
const TINT:=["ffad45","68e3ca","72c9ff","bfabff","ffcf6b"]
const RANGE_M:=[18.,18.,18.,21.,24.]
const REEL_RATE:=1.12
const BITE_EXTRA:=.45
const PERKS:=["","收线加快 12%","观察时显示鱼路与估重","21 米 · 提竿时限 +0.45 秒","24 米 · 每次搏鱼自动泄力一次"]

static func level(s:Dictionary)->int:
	return s.get("rod_tier",0) if s.rod else 0

static func label(s:Dictionary)->String:
	return NAMES[level(s)] if s.rod else "近岸竿"

static func icon(s:Dictionary)->String:
	if not s.rod:return "rod"
	return "rodplus" if level(s)==0 else "rod"+str(level(s))

static func upgrade(s:Dictionary,tier:int)->bool:
	if not s.rod or tier!=level(s)+1 or tier>PRICES.size():return false
	var price:int=PRICES[tier-1]
	if s.money<price:return false
	s.money-=price
	s.rod_tier=tier
	return true
