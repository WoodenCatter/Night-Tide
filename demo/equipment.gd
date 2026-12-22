extends "res://island/parts.gd"
# One baked mesh per tool. Wrist and trigger grip use the same worn blue fabric.
const CLOTH="344f64"
const CLAY="db6334"
const MED="d24248"

func palm():
	tube(Vector3(.025,-.16,.205),Vector3(.006,-.097,.056),.095,CLOTH,.071,10)
	tube(Vector3(.015,-.127,.11),Vector3(.01,-.114,.08),.092,DARK,.089,10)
	tube(Vector3(.01,-.114,.08),Vector3(.007,-.107,.066),.089,AMBER,.084,10)
	box(Vector3(.018,-.073,.007),Vector3(.109,.102,.127),CLOTH,.028)
	for i in 3:
		box(Vector3(-.037,-.107+.031*i,-.014),Vector3(.048,.03,.088),STEEL,.011)
	box(Vector3(-.043,-.033,.034),Vector3(.045,.043,.081),DARK,.015,.39)

# Cross sections on the Z axis allow a swept, tapered shell with
# separate nose, receiver and butt profiles.
func hull(rows:Array,c:String):
	var prev:=[]
	for row in rows:
		var x:float=row[1]
		var h:float=row[2]
		var k:float=row[3]
		var center:=Vector3(0,row[4],row[0])
		var rim:=[]
		for v in [Vector3(k-x,-h,0),Vector3(x-k,-h,0),Vector3(x,k-h,0),Vector3(x,h-k,0),Vector3(x-k,h,0),Vector3(k-x,h,0),Vector3(-x,h-k,0),Vector3(-x,k-h,0)]:
			rim.append(center+v)
		if prev:bridge(prev,rim,c)
		else:
			var cap:=rim.duplicate()
			cap.reverse()
			face(cap,c)
		prev=rim
	face(prev,c)

func laser():
	const GRAPHITE="172337"
	const PEARL="d5dede"
	const TRIM="e58944"
	# Pistol frame under the floating emitter.
	box(Vector3(0,-.018,.008),Vector3(.067,.158,.093),RUBBER,.017,-.22)
	hull([[-.34,.032,.026,.009,.014],[-.133,.048,.042,.014,.018],[.038,.045,.041,.013,.021],[.081,.034,.033,.011,.024]],GRAPHITE)
	tube(Vector3(0,.05,-.352),Vector3(0,.05,-.084),.033,STEEL,-1.,16)
	for band in [[-.404,-.386,.044,GRAPHITE],[-.386,-.379,.041,ICE],[-.379,-.35,.046,STEEL],[-.35,-.334,.042,GRAPHITE]]:
		tube(Vector3(0,.05,band[0]),Vector3(0,.05,band[1]),band[2],band[3],-1.,16,.028)
	hull([[-.352,.043,.038,.015,.049],[-.315,.052,.048,.016,.049],[-.23,.055,.05,.018,.049],[-.204,.04,.04,.015,.048]],"376577")
	for j in 5:box(Vector3(0,.099,-.3+j*.014),Vector3(.052,.004,.007),GRAPHITE)
	# An open slot exposes the lit coil. Both rails terminate in sloped ends.
	for j in 6:
		var at:=Vector3(0,.05,-.199+.014*j)
		tube(at,at+Vector3.BACK*.008,.036,ICE if j%2==0 else GRAPHITE)
	box(Vector3(0,.094,-.161),Vector3(.047,.017,.135),GRAPHITE,.006)
	hull([[-.128,.044,.044,.02,.044],[-.091,.059,.057,.021,.043],[.036,.057,.055,.021,.041],[.074,.048,.045,.018,.04]],PEARL)
	hull([[.07,.049,.045,.017,.04],[.093,.042,.038,.013,.04],[.097,.036,.032,.013,.04]],GRAPHITE)
	# Recessed rear charge window and side rail.
	tube(Vector3(0,.04,.096),Vector3(0,.04,.102),.028,STEEL,-1.,24)
	tube(Vector3(0,.04,.102),Vector3(0,.04,.105),.022,ICE,-1.,24,.017)
	tube(Vector3(0,.04,.102),Vector3(0,.04,.106),.011,RUBBER,-1.,20)
	for side in [-1.,1.]:
		box(Vector3(side*.058,.04,-.03),Vector3(.006,.04,.113),GRAPHITE,.002)
		box(Vector3(side*.062,.042,-.031),Vector3(.003,.006,.087),ICE)
		for j in 3:box(Vector3(side*.054,.045,-.274+j*.015),Vector3(.005,.029,.008),TRIM,.002,-.38)
		box(Vector3(side*.028,.108,.023),Vector3(.014,.025,.041),GRAPHITE,.005)
		box(Vector3(side*.028,.112,.044),Vector3(.008,.006,.003),TRIM)
	box(Vector3(0,.103,-.304),Vector3(.011,.021,.014),TRIM,.004)
	box(Vector3(0,.1,-.032),Vector3(.031,.01,.116),GRAPHITE,.004)
	box(Vector3(0,.106,-.048),Vector3(.012,.003,.049),TRIM)

func printer():
	box(Vector3(0,.026,-.043),Vector3(.178,.124,.25),DARK,.029)
	box(Vector3(0,.03,-.081),Vector3(.194,.15,.13),AMBER,.036)
	for s in [-1,1]:
		var p:=Vector3(.087*s,.044,-.212)
		box(p,Vector3(.051,.088,.191),SHELL,.012)
		box(p+Vector3.FORWARD*.092,Vector3(.054,.095,.044),STEEL,.012)
		box(p+Vector3.FORWARD*.117,Vector3(.044,.07,.013),ICE,.007)
		for k in 3:box(p+Vector3(.026*s,.002,.051-.026*k),Vector3(.006,.043,.013),DARK,.002,-.36)
	tube(Vector3(0,.032,-.14),Vector3(0,.032,-.236),.049,STEEL,.025,8)
	tube(Vector3(0,.032,-.236),Vector3(0,.032,-.256),.02,ICE,-1.,8)
	transform=Transform3D(Basis(Vector3.RIGHT,-.42),Vector3(0,.069,.053))
	box(Vector3.ZERO,Vector3(.205,.155,.065),AMBER,.021)
	box(Vector3(0,0,.034),Vector3(.184,.136,.016),RUBBER,.013)
	box(Vector3(0,.005,.043),Vector3(.157,.101,.004),"164555",.005)
	# Isometric print volume and registration marks on the tool display.
	var top:=Vector3(-.016,.042,.046)
	var dx:=Vector3(.041,-.016,0)
	var dy:=Vector3(-.041,-.016,0)
	for i in 3:
		var a:=top+Vector3.DOWN*(.019*i)
		for v in [dx,dy]:
			tube(a,a+v,.0021,ICE)
			tube(a+v,a+dx+dy,.0021,ICE)
	for i in 4:box(Vector3(.057,-.021+.014*i,.047),Vector3(.019,.007,.003),AMBER if i==3 else ICE)
	for x in [-.066,-.048,-.03]:box(Vector3(x,-.055,.044),Vector3(.011,.005,.004),STEEL)

func provisions(med:bool):
	var tint:=MED if med else CLAY
	if med:
		box(Vector3(0,.052,0),Vector3(.171,.183,.087),RUBBER,.016)
		for z in [-.025,.025]:box(Vector3(0,.052,z),Vector3(.175,.188,.04),tint,.018)
		for x in [-.064,.064]:
			box(Vector3(x,.143,0),Vector3(.031,.014,.075),STEEL,.004)
			box(Vector3(x,.052,.046),Vector3(.009,.143,.005),"ed6b5e",.003)
		box(Vector3(0,.06,.046),Vector3(.095,.094,.01),SHELL,.015)
		box(Vector3(0,.06,.053),Vector3(.063,.023,.004),MED)
		box(Vector3(0,.06,.053),Vector3(.023,.063,.004),MED)
		box(Vector3(0,.154,0),Vector3(.066,.018,.055),DARK,.006)
		box(Vector3(0,.156,.028),Vector3(.032,.007,.003),ICE)
	else:
		tube(Vector3(0,-.039,0),Vector3(0,.144,0),.074,AMBER,-1.,20)
		tube(Vector3(0,.008,0),Vector3(0,.112,0),.075,SHELL,-1.,20)
		for h in [-.041,.143]:
			tube(Vector3(0,h,0),Vector3(0,h+.01,0),.077,STEEL,-1.,20)
		tube(Vector3(0,.153,0),Vector3(0,.155,0),.069,"acb9b6",-1.,20)
		tube(Vector3(0,.156,.017),Vector3(0,.161,.017),.023,DARK,-1.,12,.013)
		transform=Transform3D(Basis(Vector3.UP,-.32),Vector3.ZERO)
		tube(Vector3(0,.06,.073),Vector3(0,.06,.078),.043,CLAY,-1.,20)
		for x in [-.013,0.,.013]:
			box(Vector3(x,.06,.079),Vector3(.006,.043,.004),SHELL)
		for h in [.124,.135]:tube(Vector3(0,h,0),Vector3(0,h+.004,0),.075,CLAY,-1.,20)

func build(parent:Node,i:int):
	palm()
	match i:
		2:laser()
		3:printer()
		4,5:provisions(i==5)
	finish(parent,"FieldKit",true)

# The left sleeve slides into view under the first aid unit.
func patient_arm(parent:Node3D):
	var elbow:=Vector3(-.43,-.15,.21)
	var wrist:=Vector3(-.055,0.,0.)
	var d:=wrist.direction_to(elbow)
	tube(elbow,wrist,.115,CLOTH,.078)
	tube(wrist+d*.105,wrist+d*.035,.094,SHELL,.09)
	tube(wrist+d*.045,wrist,.09,TEAL_BAND,.086)
	box(Vector3(-.025,.005,-.015),Vector3(.186,.106,.136),RUBBER,.033)
	for i in 4:
		box(Vector3(.088,.011,-.069+.032*i),Vector3(.088,.08,.032),CLOTH,.012)
	box(Vector3(.024,.044,.057),Vector3(.105,.054,.049),STEEL,.017)
	box(Vector3(-.14,.058,.041),Vector3(.1,.036,.055),DARK,.009)
	box(Vector3(-.14,.076,.041),Vector3(.063,.005,.023),ICE)
	finish(parent,"Wrist",true)

const TEAL_BAND="299c95"
func grilled(parent:Node3D):
	palm()
	tube(Vector3(0,-.053,0),Vector3(0,.196,0),.008,"b88859")
	for i in 3:
		var center:=Vector3(.009*sin(i*3.),.05+i*.054,0)
		box(center,Vector3(.126,.052,.075),"e49256",.013)
		box(center+Vector3(0,.0,-.033),Vector3(.118,.05,.012),"815138",.005)
		for j in [-1,0,1]:
			box(center+Vector3(j*.033,0,.038),Vector3(.008,.039,.004),"a45032",.002)
	finish(parent,"Skewer",true)
