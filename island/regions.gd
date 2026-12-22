extends RefCounted

# Stable IDs and sea coordinates. Regional conditions are independent of
# the local Weave traces left by individual incidents.
const GULL_CENTER:=Vector2(-12.,211.)
const GULL_RADIUS:=46.
const GLASS:=2
const YARD:=3
const GLASS_CENTER:=Vector2(250.,176.)
const YARD_CENTER:=Vector2(-238.,94.)
const BELL:=4
const MOON:=5
const PRISM:=6
const BELL_CENTER:=Vector2(-187.,229.)
const MOON_CENTER:=Vector2(152.,244.)
const PRISM_CENTER:=Vector2(205.,-5.)
const DOCKS:=[Vector2(-12.,50.),Vector2(-12.,180.),GLASS_CENTER+Vector2.UP*31.,YARD_CENTER+Vector2.UP*31.,BELL_CENTER+Vector2.UP*31.,MOON_CENTER+Vector2.UP*31.,PRISM_CENTER+Vector2.UP*31.]
const CENTERS:=[Vector2.ZERO,GULL_CENTER,GLASS_CENTER,YARD_CENTER,BELL_CENTER,MOON_CENTER,PRISM_CENTER]
const ANCHORAGE:=[66.,43.,46.,46.,43.,44.,44.]
const KEYS:=["twinfin","gull_rock","glass_bay","breakwater","bell_buoy","halfmoon","prism"]
const PLACE:=["双鳍岛","鸥岩岛","琉璃湾岛","断堤岛","鸣标屿","弦月沙洲","棱镜屿"]
const EN:=["TWINFIN","GULL ROCK","GLASS BAY","BREAKWATER","BELL BUOY","HALFMOON CAY","PRISM KEY"]
const REGION_ID:=[0,0,1,2,2,1,1]
const REACHES:=["双鳍陆架","琉璃礁群","断堤海峡"]
const HINTS:=["南岸栈桥","夜光虾钓夜行鱼    ·    拟饵钓礁鱼","晨昏看西侧银斑，入夜到东湾找虾群","西侧沙嘴找细泡，夜里沿旧桩追虾","南岸看三拍回流，东侧听风辨浪","北滩沉饵钓贝，内湾沿藻觅食","西北夜钓翼鱼，东北晨昏看鱼群"]
const WATER_BOUNDS:=Rect2(-349.,-102.,710.,416.)
const CHANNELS:=[[0,1],[1,2],[0,3],[3,4],[2,5],[2,6]]
const GULL_EAST:=Vector2(-5.,185.8)
const GULL_WEST:=Vector2(-19.,187.8)
const TWINFIN_SHELF={
	"name":"双鳍陆架","en":"TWINFIN SHELF","center":Vector2(-7,97),
	"span":372.,"islands":["twinfin","gull_rock"]
}
const ISLANDS={
	"twinfin":{"name":"双鳍岛","center":Vector2.ZERO,"span":138.,
		"habitat":"环礁浅滩与潮池","weave":"涡纹回声鱼"},
	"gull_rock":{"name":"鸥岩岛","center":GULL_CENTER,"span":86.,
		"habitat":"玄武岩礁与紫晶藻床","weave":"星斑回声鱼"},
	"glass_bay":{"name":"琉璃湾岛","center":GLASS_CENTER,"span":90.,
		"habitat":"白砂泻湖与折光拱礁","weave":"星斑回声鱼"},
	"breakwater":{"name":"断堤岛","center":YARD_CENTER,"span":90.,
		"habitat":"锈蚀船坞与回流沙嘴","weave":"圆舞回声鱼"},
	"bell_buoy":{"name":"鸣标屿","center":BELL_CENTER,"span":84.,
		"habitat":"旧航标与三拍缓流","weave":"圆舞回声鱼"},
	"halfmoon":{"name":"弦月沙洲","center":MOON_CENTER,"span":86.,
		"habitat":"珊瑚沙洲与月牙浅湾","weave":""},
	"prism":{"name":"棱镜屿","center":PRISM_CENTER,"span":88.,
		"habitat":"柱状晶岩与深色礁壁","weave":""}
}
const GULL_SITES=[
	[DOCKS[1],"北岸栈桥"], [Vector2(-10,216),"旧灯塔"],
	[GULL_WEST,"西滩"],[GULL_EAST,"东滩"],
	[Vector2(-26,208),"玄武岩柱"],[Vector2(-5,202),"伞树林"]
]

const WORLD={"name":"三海航图","en":"COASTAL ROUTES","center":Vector2(6.,106.),"span":480.}
const GLASS_SITES:=[
	[DOCKS[2],"珍珠栈桥"],[GLASS_CENTER+Vector2(-5,5),"折光拱礁"],
	[GLASS_CENTER+Vector2(-9,-24),"银斑礁"],[GLASS_CENTER+Vector2(9,-24),"虾影湾"],
	[GLASS_CENTER+Vector2(14,10),"镜膜藻床"],[GLASS_CENTER+Vector2(15.8,1.),"白砂泻湖"],
	[GLASS_CENTER+Vector2(9,23),"碎贝滩"],[GLASS_CENTER+Vector2(-10,25),"蓝浪礁"]]
const YARD_SITES:=[
	[DOCKS[3],"北侧泊位"],[YARD_CENTER+Vector2(-7,4),"停工吊车"],
	[YARD_CENTER+Vector2(-9,-24),"回流沙嘴"],[YARD_CENTER+Vector2(9,-24),"旧桩列"],
	[YARD_CENTER+Vector2(14,8),"断堤"],[YARD_CENTER+Vector2(-18.,0.),"回水湾"],
	[YARD_CENTER+Vector2(-9,24),"三拍湾"],[YARD_CENTER+Vector2(9,24),"沉桩口"]]
const BELL_SITES:=[
	[DOCKS[BELL],"引航栈桥"],[BELL_CENTER+Vector2(-5.,1.),"旧雾钟"],
	[BELL_CENTER+Vector2(-8.,-23.),"锈桩滩"],[BELL_CENTER+Vector2(8.,-23.),"顺风口"],
	[BELL_CENTER+Vector2(6.,23.),"缓流岸"]]
const MOON_SITES:=[
	[DOCKS[MOON],"珊瑚栈桥"],[MOON_CENTER+Vector2(-12.,-8.),"鹿角林"],
	[MOON_CENTER+Vector2(-9.,-23.),"砾砂滩"],[MOON_CENTER+Vector2(9.,-23.),"瓷贝滩"],
	[MOON_CENTER+Vector2(0.,1.7),"弦月内湾"]]
const PRISM_SITES:=[
	[DOCKS[PRISM],"石英栈桥"],[PRISM_CENTER+Vector2(4.,1.),"折光台"],
	[PRISM_CENTER+Vector2(-9.,-23.),"背光崖"],[PRISM_CENTER+Vector2(9.,-23.),"朝霞礁"],
	[PRISM_CENTER+Vector2(0.,24.),"光斑滩"]]
const SITES:=[[],GULL_SITES,GLASS_SITES,YARD_SITES,BELL_SITES,MOON_SITES,PRISM_SITES]

static func coastal_floor(p:Vector2)->float:
	for i in range(GLASS,CENTERS.size()):
		if p.distance_squared_to(CENTERS[i])<42.*42.:return bed(i,p)
	return -6.

static func local_port(p:Vector2)->int:
	for id in CENTERS.size():
		if p.distance_squared_to(CENTERS[id])<ANCHORAGE[id]*ANCHORAGE[id]:return id
	return -1

# Both the collision mesh and live bait use the same shore profile.
static func bed(port:int,p:Vector2)->float:
	var q:Vector2=p-CENTERS[port]
	if port==BELL:
		var coast:=20.8-q.length()+1.4*sin(q.x*.32)*sin(q.y*.3)
		var cut:=(q-Vector2(-21.,7.)).length()-10.8
		var h:=minf(coast,cut)*.41
		return clampf(h,-6.,1.8)+.13*sin(q.y*.41)*sin(q.x*.92)
	if port==MOON:
		var coast:=21.4-(q*Vector2(.76,1.)).length()+.47*sin(q.x*.38)
		var lagoon:=((q-Vector2(1.,13.))*Vector2(.87,1.)).length()-15.6
		var h:=minf(coast,lagoon)*.32
		return clampf(h,-6.,1.32)+.108*cos(q.x*.53)*sin(q.y*.51)
	if port==PRISM:
		var span:=maxf(absf(q.x)*.88,absf(q.y))
		var chamfer:=(absf(q.x)*.86+absf(q.y))*.713
		var edge:=20.4-maxf(span,chamfer)+.56*sin(q.x*.51+q.y*.088)
		var crest:=1.-smoothstep(0.,17.,q.distance_to(Vector2(3.,3.)))
		return clampf(edge*.51,-6.,2.5)+crest*5.3
	var glass:=port==GLASS
	var r:=(q*Vector2(.83 if glass else .91,1.)).length()
	var edge:=21.2+smoothstep(2.,14.,absf(q.x))*(1.34*sin(q.x*.41)+1.55*cos(q.y*.46))
	var h:=clampf((edge-r)*.37,-6.,2.25)
	if q.y> -13.:
		var erode:=smoothstep(-13.,-3.,q.y)
		var inlet:=q.distance_to(Vector2(24.,-1.) if glass else Vector2(-23.,-1.))
		h=minf(h,lerpf(4.,(inlet-(13. if glass else 9.))*.46,erode))
		h+=erode*(4.8 if glass else 2.4)*(1.-smoothstep(0.,14.,q.distance_to(Vector2(-7.,9.) if glass else Vector2(10.,7.))))
		h+=.12*erode*sin(q.x*.56)*sin(q.y*.64)
	return maxf(-6.,h)
