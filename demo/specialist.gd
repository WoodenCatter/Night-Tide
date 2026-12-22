extends "res://island/parts.gd"

func suit(parent:Node3D):
	var up:=Vector3.UP
	box(Vector3(0,.735,0),Vector3(.47,.182,.344),DARK,.055)
	box(Vector3(0,.981,0),Vector3(.492,.475,.336),STEEL,.08)
	box(Vector3(0,1.091,0),Vector3(.529,.333,.384),SHELL,.073)
	box(Vector3(0,.841,0),Vector3(.522,.084,.376),DARK,.025)
	box(Vector3(.035,.84,.197),Vector3(.12,.07,.02),AMBER,.014)
	box(Vector3(0,1.08,.195),Vector3(.332,.132,.042),DARK,.018)
	for i in 3:box(Vector3(-.11+i*.038,1.08,.219),Vector3(.022,.065,.009),ICE,.003)
	box(Vector3(.072,1.08,.219),Vector3(.092,.028,.009),AMBER)
	box(Vector3(0,1.07,-.218),Vector3(.372,.482,.22),DARK,.05)
	tube(up*1.241,up*1.334,.212,RUBBER)
	tube(up*1.271,up*1.31,.235,AMBER)
	for side in [-1,1]:
		var hip:=Vector3(.129*side,.71,0)
		var knee:=Vector3(.145*side,.415,0)
		var foot:=Vector3(.152*side,.124,.032*side)
		tube(hip,knee,.117,DARK,.101)
		tube(knee,foot,.103,STEEL,.085)
		tube(foot+up*.131,foot+up*.173,.109,AMBER)
		box(knee+Vector3(0,0,.055),Vector3(.176,.146,.145),SHELL,.033)
		box(foot,Vector3(.215,.198,.325),SHELL,.039)
		box(foot-up*.092,Vector3(.228,.067,.353),RUBBER,.014)
		box(foot+Vector3(0,-.01,.149),Vector3(.211,.107,.09),DARK,.024)
		var a:=Vector3(.316*side,1.194,0)
		var b:=Vector3(.361*side,.946,0)
		var c:=Vector3(.345*side,.743,.086)
		tube(a,b,.092,DARK,.081)
		tube(a+up*.037,a-up*.124,.105,SHELL,.11)
		tube(a-up*.086,a-up*.126,.114,AMBER)
		tube(b,c,.086,SHELL,.069)
		tube(c.lerp(b,.31),c,.082,DARK)
		box(c-up*.052,Vector3(.142,.172,.16),STEEL,.043,.23)
		box(c+Vector3(-.056*side,-.04,.072),Vector3(.062,.108,.084),DARK,.018)
	finish(parent,"FlightSuit")

func helmet(head:Node3D):
	for side in [-1,1]:
		var x:Vector3=Vector3.RIGHT*side
		tube(x*.201,x*.273,.119,DARK,.11)
		tube(x*.273,x*.291,.091,AMBER,.082)
		tube(x*.291,x*.298,.047,STEEL)
	tube(Vector3(.246,.053,-.021),Vector3(.246,.251,-.058),.013,DARK)
	tube(Vector3(.246,.239,-.055),Vector3(.246,.27,-.062),.017,ICE)
	for i in 3:box(Vector3(-.067+.037*i,-.106,.254),Vector3(.018,.013,.008),ICE)
	finish(head,"Comms")

# The same conversation view can present another speaker and another set of pages.
static func conversation(g)->Dictionary:
	if not g.s.issued:
		return {"name":"入职专员","start":"arrival","pages":{
			"arrival":["欢迎来双鳍岛。一路颠得够呛吧？我负责带你上第一班。",[["我来报到。今天先干什么？","brief"],["这岛上就咱们俩？","alone"]]],
			"alone":["等你收工，我就搭机回去。往后每天早晨六点半，无人机会来送补给、收渔获。",[["那我今晚住哪儿？","brief"]]],
			"brief":["看见身后草地上的白线了吗？挑块喜欢的地方，先打印一间居住舱，进去把床放好。",[["打印枪怎么用？","tools"],["住处安顿好以后呢？","gear"]]],
			"tools":["先装上居住舱模块，找块平地。看见那道金框了吗？那是门。给自己留条回家的路，别让它朝着悬崖。",[["记住了。鱼竿也在这儿领吗？","gear"]]],
			"gear":["鱼竿、饵、打印枪和屋里的东西都在这儿。安顿好就去西边弧沙湾钓三条鱼，再回来找我。",[["我收下了。钓完来找你。","issue"]]]
		}}
	if g.s.caught>=3 and not g.s.handover:
		return {"name":"入职专员","start":"return","pages":{
			"return":["三条，够了。签个字，明天就由你独立值班。还有什么事？",[["我钓起了一把枪。那上面的工号……","warning"],["这把激光器还能用吗？","weapon"]]],
			"weapon":["……灯还亮着。海水泡了这么久，居然还能用。你自己留着吧，交班单上别写。",[["岛上有什么危险吗？","warning"]]],
			"warning":["海里捞上来的东西，公司只登记鱼。回舱睡吧。夜里听见动静别开门，明早到这儿领补给。",[["……知道了。","handover"]]]
		}}
	if g.s.handover:
		return {"name":"入职专员","start":"off","pages":{
			"off":["我还得在这儿核对几箱货。你先回去睡吧，明早醒了记得来领补给。",[["补给机几点到？","supply"],["好，明天见。",""]]],
			"supply":["六点半。你听到旋翼声就往起降坪走，口粮和鱼饵都是免费的。",[["知道了，你也早点休息。",""]]]
		}}
	var task:="先挑块能看见海的地方。晚上躺下的时候，你会感谢自己的。"
	var build:="白线里那块地都是你的。我会把门朝着小路开，天黑了也好找。"
	if g.home.first(0):
		task="屋子搭得不错。给自己留条摸黑也能走到床边的路。"
		build="床靠里摆吧。海风大的时候，门边那道缝会响，吵得人睡不着。"
	if g.home.first(1):
		task="还差 %d 条。弧沙湾的水浅，你能看清鱼什么时候靠过来。慢慢来，我等你收竿。"%(3-g.s.caught)
		build="我以前在西墙开了扇窗。躺着就能看日落，就是下午晒得厉害。"
	return {"name":"入职专员","role":"PELAGOS   /   FIELD OPERATIONS","start":"hello","pages":{
		"hello":[task,[["我想问问住处。","home"],["怎么知道鱼咬钩了？","fish"],["交班以后呢？","shift"],["我先去忙了。",""]]],
		"home":[build,[["那钓鱼呢？","fish"],["还有件事。","hello"],["知道了，谢谢。",""]]],
		"fish":["漂尖点一下，别急，那是鱼在尝。等整支漂没入水里再提竿。它往外冲的时候，记得松松手。",[["要用什么饵？","bait"],["还有件事。","hello"],["我去试试。",""]]],
		"bait":["先用发给你的基础饵。用完了换拟饵，那东西结实，能反复用。等你有了制饵机，小鱼也能派上用场。",[["回头再聊。",""],["还有件事。","hello"]]],
		"shift":["钓满三条记得回来找我交班。明早六点半，听到旋翼声就来这儿领补给。别睡过头，八点它就飞走了。",[["晚上只有我一个人？","night"],["还有件事。","hello"],["好，我会准时到。",""]]],
		"night":["嗯。夜班没有随行人员。今晚要是听见外头有动静……先别急着开门。",[["还有件事。","hello"],["我记住了。",""]]]
	}}
