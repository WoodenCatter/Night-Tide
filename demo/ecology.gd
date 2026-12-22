extends RefCounted

# Slot indices are part of the save format. A bait can imitate a food source
# shared by several fish without having the same index as its consumer.
const PEBBLE:=0
const ECHO:=1
const KELP:=2
const LANTERN:=3
const WING:=4
const PLANKTON:=4
const CROWN:=5
const RIBBON:=6
const FRECKLE:=7
const SUNBELL:=8
const ORBIT:=9
const MIRROR:=10
const GLASSWING:=11
const RIVET:=12
const SHUTTLE:=13
const FAN:=14
const HOOKFOOT:=15
const SHINGLE:=16
const GLAZE:=17
const WALTZ:=18
const ANCHOR:=19
const STRIP:=5
const PORT:=[0,0,0,0,0,1,1,1,0,1,2,2,3,3,2,3,2,2,3,3]
const HOURS_ACTIVE:=[
	[[0,24]],[[0,24]],[[6,18]],[[0,6],[18,24]],[[6,9],[16,18]],[[0,24]],
	[[0,6],[18,24]],[[5,10],[16,20]],[[6,18]],[[0,6],[18,24]],
	[[6,18]],[[0,4],[22,24]],[[0,24]],[[5,9],[15,20]],
	[[6,18]],
	[[0,6],[18,24]],
	[[0,24]],
	[[5,8],[17,21]],
	[[4,7],[17,23]],
	[[0,2],[18,24]]
]
static func in_hours(kind:int,minute:float)->bool:
	for span in HOURS_ACTIVE[kind]:
		if minute>=span[0]*60. and minute<span[1]*60.:return true
	return false

# Primary port stays stable for pre-atlas saves. The rest are alternate shores.
const OTHER_PORTS:={
	FRECKLE:[2],MIRROR:[5,6],GLASSWING:[6],RIVET:[4],SHUTTLE:[4],
	FAN:[5],SHINGLE:[5],GLAZE:[6],WALTZ:[4]
}
const COMPARISONS:={FRECKLE:[1,2],WALTZ:[3,4]}

static func has_port(kind:int,where:int)->bool:
	return PORT[kind]==where or (OTHER_PORTS.has(kind) and where in OTHER_PORTS[kind])

static func port_for(kind:int,local:=0,waypoint:=-1)->int:
	if has_port(kind,waypoint):return waypoint
	return local if has_port(kind,local) else PORT[kind]

static func mass(kind:int,cm:float,condition:float)->float:
	if kind<MIRROR:return snappedf(pow(cm*.01,3)*12.*condition,.01)
	var base:float=[.27,.78,.38,.31,0.24,0.14,0.82,2.42,1.89,4.8][kind-MIRROR]
	return snappedf(base*pow(cm/SIZE_CM[kind],3)*condition,.01)
const RANKS:=["常见","偶见","少见","稀有","极稀有"]
const RANK_COLOR:=["a7c3cc","74e5c2","86caff","e2a3ff","ffcb6d"]
const RARITY:=[0,1,0,1,2,0,1,3,2,4,0,3,0,1,2,1,1,2,2,3]
const TYPE:=["原生鱼","回声鱼","原生鱼","原生鱼","原生鱼","原生鱼","原生鱼","回声鱼","浮游水母","游泳头足类","原生鱼","原生鱼","原生鱼","原生鱼","游泳双壳类","钩足甲壳类","原生鱼","原生鱼","回声鱼","原生鱼"]
const VISIT_CHANCE:=[1.,.72,.35,.12,.05]
const INTEREST:=[
	[65,80,35,30,20,45],[35,55,15,25,80,0],[10,50,80,0,25,0],
	[30,50,0,80,25,35],[20,65,0,20,75,10],[65,50,80,10,25,0],
	[45,35,0,75,10,70],[25,50,15,35,80,0],[10,55,35,20,80,0],[40,45,0,80,15,55],
	[20,55,80,0,25,0],
	[35,20,0,75,10,45],
	[30,80,65,40,10,25],
	[55,45,0,40,75,15],
	[10,52,35,0,80,0],
	[35,55,20,80,15,40],
	[30,75,15,45,10,70],
	[55,25,0,40,10,80],
	[30,55,10,25,80,0],
	[45,25,0,50,0,80]
]

static func is_echo(kind:int)->bool:
	return kind in [ECHO,FRECKLE,WALTZ]

static func outer(kind:int)->bool:
	return PORT[kind]!=0

static func rarity(kind:int)->String:
	return RANKS[RARITY[kind]]

static func visit_chance(kind:int,abundance:float)->float:
	return clampf(VISIT_CHANCE[RARITY[kind]]*abundance,0.,1.)

static func visits(seed_value:int,site:int,cycle:int,kind:int,abundance:float)->bool:
	# Stable for an entire feeding window. Recasting never rerolls a visit.
	var chance:=visit_chance(kind,abundance)
	return posmod(hash([seed_value,site,cycle,kind,"migration"]),100000)<roundi(chance*100000.)


const Regions=preload("res://island/regions.gd")

static func gull(q:Vector2)->bool:
	return q.distance_to(Regions.GULL_CENTER)<Regions.GULL_RADIUS
const SIZE_CM:=[24.,52.,39.,31.,42.,30.,46.,48.,33.,39.,26,43,28,34,19,24,36,61,54,72]
const BAITS:=["永久拟饵","基础饵","藻团","夜光虾","浮游饵","鱼肉条"]
# A faint scent can work in the path of a feeding animal. Ambush hunters
# follow a moving lure, grazers and filter feeders prefer an undisturbed drift.
const TAKE:=65
const CHASERS:=[RIBBON,ORBIT,GLASSWING,HOOKFOOT,GLAZE,ANCHOR]
const DISTANCE:=[1.8,2.6,1.6,2.4,3.,1.7,3.2,2.7,2.,2.9,2.2,3.5,1.6,3.3,1.8,2.6,1.7,4,2.8,3.8]
const LAYERS:=[2,1,2,1,0,2,1,1,0,1,2,1,2,0,2,1,2,1,1,2]
const LAYER_NAME:=["表层","中层","近底"]

static func interest(kind:int,bait:int,direct:bool,feeding:bool,twitch:bool,patient:bool)->int:
	var base:int=INTEREST[kind][bait]
	if base<25:return base
	# The glow of a hovering shrimp also works for a hunter at rest.
	var method:bool=twitch if kind in CHASERS else not twitch
	if kind==LANTERN and bait==0:method=twitch
	return base+(20 if direct else 0)+(10 if feeding else 0)+(15 if method else 0)+(10 if patient else 0)

static func possible(kind:int,bait:int,direct:=true,feeding:=true)->bool:
	return maxi(interest(kind,bait,direct,feeding,true,true),interest(kind,bait,direct,feeding,false,true))>=TAKE
# Ordered by how forgiving each presentation is at a feeding site.
static func bait_response(kind:int,bait:int)->String:
	if not possible(kind,bait):return "忽略"
	if INTEREST[kind][bait]>=75:return "喜食"
	if interest(kind,bait,false,true,false,true)>=TAKE:return "可用"
	if interest(kind,bait,false,true,true,true)>=TAKE:return "轻带"
	return "迎面"

static func alternatives(kind:int)->Array:
	var order:=range(BAITS.size())
	order.sort_custom(func(a,b):return INTEREST[kind][a]>INTEREST[kind][b])
	return order.filter(func(b):return possible(kind,b))

const RECIPE:=[1,-1,2,3,4,2,3,-1,4,3,2,3,1,4,4,3,5,5,-1,5]
const YIELD:=[8,0,5,3,4,6,5,0,6,8,6,7,8,5,5,6,4,6,0,6]
const TOXIC_DAMAGE:=18
const TOXIC_MEAL:=20
const Channels=preload("res://island/tidal_channels.gd")
const EAST:=Channels.EAST
const WEST:=Channels.WEST
const PLATES:=[
	["沉降碎屑","沙针虫","圆尾鱼","风帆鱼"],
	["金尘藻","帆足蚤","涡纹回声鱼","风帆鱼"],
	["阳光","缎带草与附藻","藻背鱼","风帆鱼"],
	["金尘藻","夜光虾","灯纱鱼","风帆鱼"],
	["金尘藻","帆足蚤","霞翼鱼","风帆鱼"],
	["阳光","紫晶藻","珊冠鱼","流光带鱼"],
	["紫晶藻","夜光虾","流光带鱼","风帆鱼"],
	["金尘藻","帆足蚤","星斑回声鱼","风帆鱼"],
	["金尘藻","帆足蚤","日伞水母","星环螺"],
	["紫晶藻","夜光虾","星环螺","风帆鱼"],
	["日光","镜膜藻","镜吻鱼","彩釉鲹"],
	["珠尘藻","夜光虾","琉璃翼鱼","彩釉鲹"],
	["日光","铜丝藻","铆钉鱼","锚尾鲈"],
	["浮游硅藻","轮足虫","梭针鱼","锚尾鲈"],
	["日光","珠尘藻","砂瓷贝","砾颚鱼"],
	["铜丝藻","藻屑","钩足虾","梭针鱼"],
	["珠尘藻","砂瓷贝","砾颚鱼","彩釉鲹"],
	["阳光","镜膜藻","镜吻鱼","彩釉鲹"],
	["浮游硅藻","轮足虫","圆舞回声鱼","锚尾鲈"],
	["铜丝藻","钩足虾","铆钉鱼","锚尾鲈"]
]
const ICONS:=[
	["litter","worm","fish0","sail"],
	["dust","flea","fish1","sail"],
	["sun","bait2","fish2","sail"],
	["dust","bait3","fish3","sail"],
	["dust","flea","fish4","sail"],
	["sun","bait2","fish5","fish6"],
	["bait2","bait3","fish6","sail"],
	["dust","flea","fish7","sail"],
	["dust","flea","fish8","fish9"],
	["bait2","bait3","fish9","sail"],
	["sun","bait2","fish10","fish17"],
	["dust","bait3","fish11","fish17"],
	["sun","bait2","fish12","fish19"],
	["dust","rotifer","fish13","fish19"],
	["sun","dust","fish14","fish16"],
	["bait2","litter","fish15","fish13"],
	["dust","fish14","fish16","fish17"],
	["sun","bait2","fish10","fish17"],
	["dust","rotifer","fish18","fish19"],
	["bait2","fish15","fish12","fish19"]
]
const CUES:=["细泡上升 · 圆尾鱼将至","浮游群 · 回声鱼将至","草丛微动 · 藻背鱼将至","虾群上浮 · 灯纱鱼将至","帆足蚤上浮 · 霞翼鱼将至","紫晶藻微动 · 珊冠鱼将至","虾群上浮 · 流光带鱼将至","斜向银线 · 星斑群过境","金粉聚拢 · 日伞水母将至","双环微光 · 星环螺浮起","镜膜藻闪白 · 镜吻鱼将至","虾群折返 · 琉璃翼鱼将至","藻丝微动 · 铆钉鱼将至","碎泡上浮 · 梭针鱼将至","白砂冒细泡 · 砂瓷贝开壳","藻屑打旋 · 钩足虾游出","沙尘断续 · 砾颚鱼掘砂","小鱼惊散 · 彩釉鲹游近","三拍水纹 · 圆舞群过境","桩影下有伏击者 · 锚尾鲈"]
const ROLE:=["翻沙觅食","随流滤食","沿草刮食","夜间伏击","晨昏追食","礁缘刮藻","循光追虾","洄游滤食","舒伞捕食","喷射巡猎","沿礁刮食","折光伏击","桩间啄食","逆流截食","拍壳滤食","抱藻拾食","掘砂碎贝","围猎小鱼","回旋滤食","堤下伏击"]
const HABITS:=[
	["缎带草的落叶埋进沙床，沙针虫在碎叶间钻行。","圆尾鱼贴底找虫，也会啄食沙铃贝的幼贝。"],
	["礁口的水流把帆足蚤聚在一起，银色鱼群逆流滤食。","它和霞翼鱼吃同一种小虫，入夜后较少单独活动。"],
	["两池都长缎带草。藻背鱼沿水道游入，刮食附藻。","东池水道窄，叶尖易附着绯膜藻。鱼带毒。"],
	["夜光虾白天藏在草根，夜间零星上浮觅食。","灯纱鱼追着光点进湾，碰两次饵才会吞下。"],
	["早晚帆足蚤升到表层，偶尔有霞翼鱼跃出水面。","看到翼鳍露出水面，把基础饵投向附近。"],
	["鸥岩岛的黑礁长满紫晶藻。","珊冠鱼啃食岩面，受惊时竖起一排橙色硬棘。"],
	["夜光虾在暮色中漂出石缝。","流光带鱼借尾鳍转向，突然加速穿过虾群。"],
	["晨昏偶过鸥岩西礁，琉璃湾西侧更常见。","在两地各钓一尾，试着对照鳃边的斑点。"],
	["东湾日光下，伞缘伸出的金丝网住帆足蚤。","伞一收一放，看起来像一朵会呼吸的花。"],
	["鸥岩东礁有时浮起两圈冷光。它靠喷水倒游，","用腕足捕捉夜光虾，偶尔也会追逐漂来的水母。"],
	["镜膜藻贴着白砂礁长，扁圆的鱼嘴刮过岩面，","会露出一小片银白色。它常会游回来。"],
	["白天双翼收紧，藏在折光拱礁下。","深夜开鳍追逐落单的夜光虾，双翼连闪两次。"],
	["断堤的桩脚长着铜丝藻。它啄食藻膜，","也会把夹在藻丝里的钩足虾一起吞掉。"],
	["直流把轮足虫推至沙嘴外缘。","它的尾柄有一道白环，在水纹间左右穿梭。"],
	["白砂上偶尔升起细泡。两瓣瓷壳拍合，","它便会离开砂面，过滤水里的珠尘藻。"],
	["断堤西岸的回水带会留住铜丝藻碎屑。","钩足虾用两只长钩夹住藻丝，遇险时倒弹。"],
	["砂瓷贝幼体埋在浅砂下。砾颚鱼用铲状胸鳍","拂开砂层，宽厚的下颌能咬碎瓷壳。"],
	["黄昏的礁影刚好遮住钴蓝色的背。","等镜吻鱼散开，才看得见那道琥珀色的尾光。"],
	["轮足虫在桩间打转。每游完三拍，它都会","慢下来。离开水流后仍然保持这个节奏。"],
	["藏在沉桩背流处，尾端像两枚外翻的钩。","过路的小鱼稍有停顿，它就会冲出桩影。"]
]
const NOTES:=[
	["按住 C 看鱼头朝向，把饵投到前方半米。","制成基础饵，可在晨昏引来霞翼鱼。"],
	["霞翼鱼可制浮游饵，在西岬能引来回声鱼。","风帆鱼过境后，近岸用拟饵也能迅速中鱼。"],
	["白天用藻团。池空时去另一池，等海鱼游入。","带毒鱼禁售、不能制饵，烤食扣 %d 生命。"%TOXIC_DAMAGE],
	["入夜看虾群的亮点。等漂完全沉没。","虾味与发光材料可以制成仿虾饵。"],
	["基础饵或浮游饵投向弧沙湾的跃鱼水花。","提取帆足蚤的气味，制成浮游饵后到西岬钓回声鱼。"],
	["在鸥岩岛的海滩轻抛拟饵或藻团。","制成藻团，可在双鳍岛的潮池引来藻背鱼。"],
	["夜光虾可静等。用拟饵或基础饵时轻带一下。","拉力升得快。制成仿虾饵可钓灯纱鱼。"],
	["背阴海面出现碎银光时，抛浮游饵到前方。","基础饵也能引来。等连续点漂后再提竿。"],
	["白天到双鳍岛东侧小湾，观察水面下的金伞。","浮游饵比基础饵更合适。可制成六份浮游饵。"],
	["虾饵静置在双环前。拟饵可轻带后停。","罕见的游泳螺。收线时留意突然的喷射。"],
	["琉璃湾岛东滩。让藻团沉到水下，先别动。","基础饵也有效。可制成六份藻团。"],
	["虾影湾深夜偶有双闪。用夜光虾静候，","或轻带拟饵后停。提竿后留意两次短冲。"],
	["从断堤岛东岸旧桩向北抛基础饵或藻团。","它会连续点漂。可制成八份基础饵。"],
	["晨昏去断堤西岸找泡沫，投浮游饵或拟饵。","抢食后左右冲刺。可制成五份浮游饵。"],
	["白天从东侧泻湖朝海湾轻抛。让浮游饵下沉，","等它开壳，轻带会让它闭紧。可制浮游饵 ×5。"],
	["夜间向西抛虾饵，基础饵也能吸引它。","看见扇尾倒弹时放线。可制夜光虾 ×6。"],
	["在东南岸把基础饵沉到细沙边，静等重压。","制鱼肉条 ×4，可用来追钓西南岸的彩釉鲹。"],
	["晨昏在西南礁边轻带拟饵或鱼肉条。","第一轮冲刺最猛，稍松线。制鱼肉条 ×6。"],
	["晨曦或傍晚到西南湾，浮游饵顺流漂入。","等第三下点漂过后再提竿。公司高价收购。"],
	["夜访东南沉桩，鱼肉条或拟饵缓带再停。","长冲末尾会调头，及时收紧。制鱼肉条 ×6。"]
]

static func red_pool(p:Vector2)->bool:
	return Channels.basin(p)==1

static func grass(p:Vector2)->bool:
	return Channels.basin(p)>=0

static func reef(p:Vector2)->bool:
	return p.x< -38. and p.y<0. and p.y> -18.

static func inlet(p:Vector2)->bool:
	return p.x< -24. and p.y> -9. and p.y<23.

static func active_minutes(k:int)->float:
	return [11.,14.,15.,13.,13.,14.,13.,16.,17.,17.,14,16,14,15,16,14,14,13,15,14][k]

static func toxic(f)->bool:
	return f.get("toxic",false)

static func can_process(f)->bool:
	return not is_echo(f.kind) and not toxic(f)

static func bait_for(kind:int,stock:Array)->int:
	if kind in [GLAZE,ANCHOR] and stock.size()>STRIP and stock[STRIP]>0:return STRIP
	if kind in [ECHO,FRECKLE,SUNBELL,SHUTTLE,FAN,WALTZ] and stock.size()>PLANKTON and stock[PLANKTON]>0:return PLANKTON
	var usual:int=[0,1,2,3,1,0,3,1,1,3,2,3,1,0,1,3,1,0,1,0][kind]
	if usual<stock.size() and stock[usual]>0:return usual
	for b in alternatives(kind):
		if b<stock.size() and stock[b]>0:return b
	return usual

static func recommendation(kind:int,stock:Array)->String:
	var best:=bait_for(kind,stock)
	if best>=stock.size() or stock[best]<=0:return "缺少"+BAITS[best]
	return "换用"+BAITS[best]
