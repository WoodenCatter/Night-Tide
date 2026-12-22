extends RefCounted
# All fixed parts of a design share a single vertex-coloured surface. Dimensions
# in metres, origin at the centre of the footprint, front facing local +Z.
const FINISHES:=["海蓝","珊瑚","苔绿"]
const PAINT:=["247e92","ce5544","58835d"]
const TRIM:=["6fd4c6","ffae6e","c5d576"]
const MILK:="fff0cf"
const NAVY:="253e51"
const DARK:="182c3d"
const OAK:="ce8151"
const WALNUT:="88482f"
const BRASS:="ffb752"
const METAL:="769397"
var cache:={}
var surface:=SurfaceTool.new()
var material:=StandardMaterial3D.new()
var main:String
var edge:String

func _init():
	material.vertex_color_use_as_albedo=true
	material.roughness=.72

func tri(a:Vector3,b:Vector3,c:Vector3):
	surface.set_normal((c-a).cross(b-a).normalized())
	for v in [a,b,c]:surface.add_vertex(v)

func quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3):
	tri(a,b,c)
	tri(a,c,d)

func bridge(a:PackedVector3Array,b:PackedVector3Array):
	for i in a.size():
		quad(a[i-1],a[i],b[i],b[i-1])

func caps(a:PackedVector3Array,b:PackedVector3Array):
	for i in range(2,a.size()):
		tri(a[0],a[i],a[i-1])
		tri(b[0],b[i-1],b[i])

func box(x:float,y:float,z:float,w:float,h:float,d:float,tone:String,cut:=.0):
	surface.set_color(Color(tone).srgb_to_linear())
	var p:=Vector3(x,y,z)
	var a:=w*.5
	var b:=d*.5
	var corner:=minf(cut,minf(a,b)*.8)
	var profile:=[Vector3(-a,0,-b),Vector3(a,0,-b),Vector3(a,0,b),Vector3(-a,0,b)]
	if corner>0.:
		profile=[]
		for i in 4:
			var sx:=1. if i in [1,2] else -1.
			var sz:=1. if i>1 else -1.
			var c:=Vector3(a*sx,0,b*sz)
			var first:=c-Vector3(corner*sx,0,0)
			var last:=c-Vector3(0,0,corner*sz)
			profile.append_array([last,first] if i%2==0 else [first,last])
	var bevel:=minf(h*.22,corner*.42)
	var lower:=PackedVector3Array()
	var upper:=PackedVector3Array()
	var bottom:=PackedVector3Array()
	var top:=PackedVector3Array()
	for v:Vector3 in profile:
		lower.append(p+v-Vector3.UP*(h*.5-bevel))
		upper.append(p+v+Vector3.UP*(h*.5-bevel))
		if bevel>0.:
			var inset:=v-Vector3(signf(v.x),0,signf(v.z))*bevel
			bottom.append(p+inset-Vector3.UP*h*.5)
			top.append(p+inset+Vector3.UP*h*.5)
	bridge(lower,upper)
	if bevel>0.:
		bridge(bottom,lower)
		bridge(upper,top)
		caps(bottom,top)
	else:caps(lower,upper)

func tube(a:Vector3,b:Vector3,r:float,tone:String,r2:=-1.,sides:=10):
	surface.set_color(Color(tone).srgb_to_linear())
	var axis:=(b-a).normalized()
	var right:=axis.cross(Vector3.BACK if absf(axis.z)<.95 else Vector3.UP).normalized()
	var back:=right.cross(axis)
	var lower:=PackedVector3Array()
	var upper:=PackedVector3Array()
	for i in sides:
		var t:=TAU*i/sides
		var n:=right*cos(t)+back*sin(t)
		lower.append(a+n*r)
		upper.append(b+n*(r if r2<0. else r2))
	bridge(lower,upper)
	caps(lower,upper)

func disc(x:float,y:float,z:float,r:float,h:float,tone:String,r2:=-1.,sides:=16):
	tube(Vector3(x,y-h*.5,z),Vector3(x,y+h*.5,z),r,tone,r2,sides)

func bed():
	box(0,.17,0,1.02,.28,1.87,NAVY,.06)
	box(0,.315,0,1.15,.12,2.,OAK,.045)
	box(0,.465,-.947,1.14,.57,.092,WALNUT,.035)
	box(0,.615,-.889,1.04,.21,.055,OAK,.024)
	box(0,.453,0,1.11,.17,1.88,MILK,.065)
	box(0,.57,-.642,.81,.163,.391,"fff7e5",.096)
	box(0,.524,.302,1.135,.185,1.335,main,.055)
	box(0,.613,-.241,1.124,.065,.235,edge,.031)
	for z in [.504,.577,.758,.831]:
		box(0,.618,z,1.064,.006,.022,MILK)
		for s in [-1.,1.]:box(.568*s,.527,z,.004,.137,.022,MILK)
	box(0,.62,.668,1.063,.009,.091,edge)
	for x in [-.25,.25]:
		box(x,.183,.939,.47,.183,.022,"b9683e",.008)
		box(x,.208,.969,.154,.032,.046,BRASS,.009)

func chest():
	box(0,.101,0,1.075,.155,.628,NAVY,.057)
	box(0,.338,0,1.106,.45,.67,main,.06)
	box(0,.56,0,1.126,.055,.686,DARK,.048)
	box(0,.662,0,1.15,.167,.7,MILK,.054)
	box(0,.751,0,.557,.024,.358,edge,.045)
	box(0,.764,0,.38,.007,.035,main)
	for s in [-1.,1.]:
		var x:float=s*.391
		box(x,.35,0,.097,.514,.686,NAVY,.013)
		box(x,.671,0,.097,.181,.709,METAL,.018)
		box(x,.512,.342,.112,.17,.026,BRASS,.008)
		box(x,.514,.357,.055,.065,.009,DARK)
		for z in [-.205,.205]:
			box(.553*s,.319,z*.76,.035,.083,.053,DARK)
		tube(Vector3(.558*s,.32,-.156),Vector3(.558*s,.32,.156),.023,BRASS)
	box(0,.38,.34,.433,.137,.02,NAVY,.01)
	box(0,.393,.356,.3,.041,.035,MILK,.009)

func lamp(lit:bool):
	disc(0,.058,0,.197,.078,NAVY,.163,24)
	disc(0,.107,0,.13,.034,main)
	disc(0,.76,0,.024,1.32,OAK)
	for y in [.15,1.36]:disc(0,y,0,.035,.08,BRASS)
	disc(0,1.59,0,.198,.324,"ffe8aa" if lit else "aaa69b",.124,24)
	disc(0,1.43,0,.2,.029,main,.199,24)
	disc(0,1.75,0,.129,.03,main,.122,24)
	disc(0,1.776,0,.05,.028,BRASS)
	disc(.11,1.317,.058,.005,.224,NAVY,-1.,6)
	disc(.11,1.207,.058,.018,.05,BRASS)

func grill():
	for s in [-1.,1.]:
		for v in [-1.,1.]:
			var foot:=Vector3(s*.32,.034,v*.236)
			tube(foot,Vector3(s*.263,.62,v*.191),.028,NAVY,.042)
			disc(foot.x,.057,foot.z,.037,.063,DARK)
	box(0,.23,0,.66,.041,.47,OAK,.022)
	for i in 4:box(0,.252,-.155+.101*i,.565,.006,.016,WALNUT)
	box(0,.569,0,.683,.125,.548,DARK,.058)
	box(0,.691,0,.781,.202,.638,main,.074)
	box(0,.814,0,.84,.083,.702,NAVY,.056)
	box(0,.862,0,.723,.022,.571,DARK,.027)
	for i in 6:box(0,.878,-.218+.087*i,.62,.012,.031,"ed612e")
	for i in 10:box(-.315+.07*i,.895,0,.028,.03,.547,METAL,.006)
	for x in [-.202,.202]:
		tube(Vector3(x,.697,.308),Vector3(x,.697,.36),.067,DARK,-1.,16)
		tube(Vector3(x,.697,.336),Vector3(x,.697,.366),.052,MILK,-1.,16)
		box(x,.72,.382,.014,.038,.008,NAVY)
	box(0,.696,.319,.136,.07,.015,DARK)
	box(0,.696,.329,.086,.024,.009,BRASS)

func mill():
	box(0,.103,0,.846,.14,.653,NAVY,.047)
	box(0,.33,-.088,.799,.427,.463,main,.065)
	box(0,.556,-.052,.855,.12,.532,MILK,.045)
	box(0,.442,.141,.638,.138,.068,NAVY,.022)
	for i in 3:
		var x:float=-.213+i*.213
		var tone:String=[BRASS,"98cb64","ff857a"][i]
		tube(Vector3(x,.45,.152),Vector3(x,.45,.19),.043,tone)
		disc(x,.669,-.092,.087,.147,NAVY)
		disc(x,.801,-.092,.086,.18,tone,.103)
		disc(x,.914,-.092,.11,.049,MILK)
		disc(x,.945,-.092,.073,.018,main)
	box(0,.192,.242,.602,.042,.178,DARK,.02)
	for i in 9:box(-.24+i*.06,.215,.242,.019,.007,.144,METAL)
	box(0,.352,.204,.246,.059,.156,edge,.02)

func chair():
	for s in [-1.,1.]:
		for v in [-1.,1.]:
			tube(Vector3(s*.31,.02,v*.315),Vector3(s*.257,.444,v*.255),.027,WALNUT,.044,8)
		tube(Vector3(s*.259,.431,-.261),Vector3(s*.259,.902,-.36),.032,OAK)
	box(0,.41,0,.743,.083,.708,OAK,.057)
	box(0,.48,.014,.678,.094,.603,main,.081)
	for j in 2:box(0,.697+.149*j,-.324-.029*j,.688,.122,.072,OAK,.032)

func table():
	disc(0,.065,0,.322,.087,NAVY,.265,24)
	disc(0,.171,0,.175,.163,main,.082)
	disc(0,.442,0,.068,.56,OAK)
	disc(0,.664,0,.097,.105,main,.247)
	disc(0,.742,0,.482,.068,WALNUT,.495,36)
	disc(0,.785,0,.5,.046,"dfa064",.48,36)
	disc(0,.808,-.01,.335,.006,main,-1.,32)
	for i in 2:
		box(-.105,.83+i*.036,.047,.215,.034,.274,MILK,.006)
		box(-.105,.85+i*.036,.047,.231,.009,.282,edge if i else NAVY)
	disc(.177,.878,-.045,.067,.138,MILK,.077)
	disc(.177,.948,-.045,.061,.005,WALNUT)
	for y in [.842,.915]:box(.267,y,-.045,.072,.018,.019,MILK)
	box(.298,.878,-.045,.017,.087,.019,MILK)

func plant():
	disc(0,.052,0,.227,.061,NAVY)
	disc(0,.243,0,.177,.351,main,.245)
	disc(0,.398,0,.252,.094,MILK)
	disc(0,.445,0,.221,.01,WALNUT)
	for i in 17:
		var a:=i*2.4
		var out:=Vector3(cos(a),0,sin(a))
		var across:=out.cross(Vector3.UP)
		var tall:=.45+.54*(i/17.)+.063*cos(i*2.75)
		var reach:=.391-.26*i/17.
		var root:=out*.043+Vector3.UP*.428
		var tip:=root+Vector3.UP*tall+out*reach
		var center:=root+Vector3.UP*tall*.74+out*reach*.55
		var ridge:=center+out*.041
		var left:=center-across*.069
		var right:=center+across*.069
		surface.set_color(Color(["2d9273","8cb157","40b891"][i%3]).srgb_to_linear())
		quad(root,left,tip,ridge)
		surface.set_color(Color(["68b682","c8da72","338d67"][i%3]).srgb_to_linear())
		quad(root,ridge,tip,right)
	for i in 3:
		var x:=.123*(i-1)
		var p:=Vector3(x,1.38-.17*absf(x)*8.,.082)
		tube(Vector3(0,.424,.018),p,.008,"549e72",.006,6)
		disc(p.x,p.y,p.z,.024,.113,BRASS,.052,8)
		disc(p.x,p.y+.068,p.z,.052,.03,"ffe29d",.023,8)

const RACK_X:=[-.338,.338,-.432,.432,0.,-.342,.342]

static func rack_base(i:int)->float:
	return 1.776 if i>=5 else (1.213 if i<2 else .649)

func cabinet():
	box(0,.894,-.211,1.384,1.733,.062,NAVY,.022)
	for s in [-1.,1.]:
		box(s*.682,.906,0,.069,1.751,.477,OAK,.022)
		box(s*.34,.324,.219,.655,.51,.044,main,.02)
		box(s*.106,.486,.247,.114,.028,.029,BRASS)
	box(0,.321,0,1.341,.577,.421,WALNUT,.031)
	for y in [.612,1.176,1.738]:
		box(0,y,0,1.45,.075,.508,OAK,.026)
		box(0,y-.049,.165,1.253,.022,.048,MILK)
	box(0,1.455,0,.047,.55,.43,OAK)
	for x in [-.216,.216]:box(x,.888,0,.035,.55,.43,OAK)
	for i in RACK_X.size():
		var x:float=RACK_X[i]
		var y:=rack_base(i)
		disc(x,y+.034,0,.181,.062,main,.152)
		disc(x,y+.071,0,.151,.014,BRASS)
		disc(x,y+.143,0,.016,.147,BRASS)
		box(x,y+.038,.181,.258,.072,.023,NAVY,.009)

func model(k:int,finish:int,lit:bool)->ArrayMesh:
	var key:=Vector3i(k,finish,int(k==3 and lit))
	if cache.has(key):return cache[key]
	main=PAINT[finish]
	edge=TRIM[finish]
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	if k==9:
		var leaves:=material.duplicate() as StandardMaterial3D
		leaves.cull_mode=BaseMaterial3D.CULL_DISABLED
		surface.set_material(leaves)
	else:surface.set_material(material)
	match k:
		1:bed()
		2:chest()
		3:lamp(lit)
		4:grill()
		6:mill()
		7:chair()
		8:table()
		9:plant()
		10:cabinet()
	surface.index()
	var mesh:=surface.commit()
	surface.clear()
	cache[key]=mesh
	return mesh
