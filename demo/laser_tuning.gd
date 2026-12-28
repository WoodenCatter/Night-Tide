extends RefCounted

# Permanent work on the salvaged emitter is independent of the three
# parts in the merchant's rotating stock.
const PRICES:=[95,325,765,2150]
const PARTS:=["稳束器","导热桥","回流芯","折光阵列"]
const EFFECTS:=["热散布 −25%","停火及过热时散热 +50%","击倒敌人时降温 8%","击倒时折射至邻近目标"]
const TINT:=["43deed","73e5bf","86cfff","d4a3ff","ffd17d"]
const VENT:=.08
const RADIUS:=4.5

static func icon(tier:int)->String:
	return "laser"+str(tier) if tier else "laser"

static func install(s:Dictionary,tier:int)->bool:
	if tier<1 or tier>PRICES.size() or tier!=s.laser_tier+1:return false
	var price:int=PRICES[tier-1]
	if s.money<price:return false
	s.money-=price
	s.laser_tier=tier
	return true
