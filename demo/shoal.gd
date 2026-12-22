extends RefCounted
# Each mesh faces -X. Shared by wild, feeding and aquarium fish.
const NOSE:=-.31
const SPAN:=.69
const STORMSAIL:=100  # Visible offshore only, outside the catch catalogue.
const COATS:=["ff933c","83e7ff","a7d860","9595ff","ff8697","ff7550","56edda","6ebafa"]
const FINS:=["ed5731","1c9abc","339368","6d57bf","ce3965","b72b51","3549ae","23449c"]
const EDGE:=["ffdb7b","d1fff4","edffa2","ffb2ec","ffe3a6","ffca4b","93fffd","8bfff6"]
const MOTION=preload("res://demo/shoal.gdshader")
var tool:=SurfaceTool.new()
var shapes:Dictionary={}
var paint:=Color.WHITE
var flank:=false

func tri(a:Vector3,b:Vector3,c:Vector3):
	var normal:=(c-a).cross(b-a).normalized()
	tool.set_normal(normal)
	tool.set_color(paint)
	tool.set_uv(Vector2(0,1 if flank else 0))
	for p in [a,b,c]:tool.add_vertex(p)

func quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3):
	tri(a,b,c)
	tri(a,c,d)

func disc(p:Vector3,r:float,c:Color):
	paint=c
	for i in 10:
		var a:=TAU*i/10.
		var b:=TAU*(i+1)/10.
		tri(p,p+Vector3(cos(a),sin(a),0)*r,p+Vector3(cos(b),sin(b),0)*r)

func build(kind:int)->ArrayMesh:
	if kind in [8,9,14,15]:
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		flank=false
		if kind==8:sunbell()
		elif kind==9:orbit()
		elif kind==14:porcelain()
		else:hookfoot()
		return finish_mesh(kind)
	var k:=7 if kind==STORMSAIL else (1 if kind==7 else kind)
	if kind in [10,11,12,13]:k=[0,4,0,1][kind-10]
	if kind in [16,17,18,19]:k=[0,1,1,1][kind-16]
	var base:=Color(COATS[k]).srgb_to_linear()
	var fin:=Color(FINS[k]).srgb_to_linear()
	var edge:=Color(EDGE[k]).srgb_to_linear()
	if kind==7:
		base=Color("d9e9ff").srgb_to_linear()
		fin=Color("674da9").srgb_to_linear()
		edge=Color("ffdaad").srgb_to_linear()
	var height:float=[.109,.078,.088,.074,.071,.11,.053,.062][k]
	var width:float=[.063,.055,.07,.049,.06,.076,.035,.050][k]
	if kind in [10,11,12,13]:
		var id:=kind-10
		base=Color(["69f0c5","afc9ff","9e623e","4fb4da"][id]).srgb_to_linear()
		fin=Color(["207d80","6152c8","493d48","153f65"][id]).srgb_to_linear()
		edge=Color(["e4fff9","fec0f6","ffc466","eaffeb"][id]).srgb_to_linear()
		height=[.139,.062,.115,.048][id]
		width=[.044,.047,.079,.035][id]
	if kind in [16,17,18,19]:
		var id:=kind-16
		base=Color(["e5ba84","397abf","c3e9ef","286878"][id]).srgb_to_linear()
		fin=Color(["845747","ff9c36","20354c","093148"][id]).srgb_to_linear()
		edge=Color(["fff6c8","ffd771","8affeb","59d7ba"][id]).srgb_to_linear()
		height=[.103,.084,.091,.118][id]
		width=[.093,.054,.061,.088][id]
	var rings:=[]
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	flank=true
	for pair in [[NOSE,.078],[-.276,.55],[-.216,.87],[-.126,1.],[-.058,.97],[.06,.7],[.16,.31],[.214,.18]]:
		var row:=PackedVector3Array()
		for j in 12:
			var a:=TAU*j/12.
			var p:=Vector3(pair[0],height*cos(a)*pair[1],width*sin(a)*pair[1])
			if kind in [16,19]:
				var jaw:=1.-smoothstep(-.30,-.18,p.x)
				p.z+=.049*jaw*sin(a)
				p.y+=jaw*(cos(a)*.027-.026)
				if kind==19:p.x-=.022*jaw*maxf(0.,-cos(a))
			row.append(p)
		if not rings.is_empty():
			var prev:PackedVector3Array=rings.back()
			for j in 12:
				var up:=cos(TAU*(j+.5)/12.)
				paint=base.lerp(fin,maxf(0.,up)*.59).lerp(Color("fff2cd").srgb_to_linear(),maxf(0.,-up)*.76)
				quad(prev[j],row[j],row[(j+1)%12],prev[(j+1)%12])
		rings.append(row)
	flank=false
	for j in 12:
		paint=fin
		tri(Vector3(NOSE,0,0),rings[0][j],rings[0][(j+1)%12])
		tri(Vector3(.22,0,0),rings[-1][j],rings[-1][(j+1)%12])
	# Rounded fan, fork, broad leaf and veiled tail.
	for j in 12:
		var a:=j/6.-1.
		var b:=(j+1)/6.-1.
		var v:=tail_edge(k,a)
		var w:=tail_edge(k,b)
		if kind==17:
			v=Vector3(.239+.141*absf(a),.184*a,0.)
			w=Vector3(.239+.141*absf(b),.184*b,0.)
		var root:=Vector3(.176,0.,0.)
		paint=fin.lerp(base,.48 if j%2 else .17)
		tri(root,root.lerp(v,.83),root.lerp(w,.83))
		paint=edge
		quad(root.lerp(v,.83),v,w,root.lerp(w,.83))
	paint=fin
	for sign_y in [-1.,1.]:
		var tip:float=height*sign_y
		quad(Vector3(-.18,.79*tip,0),Vector3(-.065,1.54*tip,0),Vector3(.085,1.15*tip,0),Vector3(.105,.35*tip,0))
	if k==5:
		for i in 6:
			var x:float=-.216+.048*i
			paint=edge
			tri(Vector3(x,.077,0),Vector3(x+.042,.23-.01*i,0),Vector3(x+.052,.065,0))
	if k==6:
		for sign_y in [-1.,1.]:
			paint=edge*1.7
			tri(Vector3(.228,.023*sign_y,0),Vector3(.38,.12*sign_y,0),Vector3(.58,.078*sign_y,0))
	if kind==10:
		paint=edge
		for j in 12:
			quad(rings[0][j],rings[0][(j+1)%12],rings[1][(j+1)%12]+Vector3(-.004,0,0),rings[1][j]+Vector3(-.004,0,0))
		disc(Vector3(-.294,0.,.025),.04,edge)
		disc(Vector3(-.294,0.,-.025),.04,edge)
	if kind==12:
		for j in 5:
			var x:float=-.172+.062*j
			paint=edge
			tri(Vector3(x,.092,0),Vector3(x+.051,.155-.008*j,0),Vector3(x+.062,.056,0))
	if kind==13:
		paint=edge
		tri(Vector3(-.305,.02,0),Vector3(-.402,0.,0),Vector3(-.302,-.012,0))
	if kind==19:
		for s in [-1.,1.]:
			paint=edge
			quad(Vector3(.292,.064*s,0),Vector3(.38,.134*s,0),Vector3(.312,.166*s,0),Vector3(.34,.122*s,0))
			paint=fin
			tri(Vector3(.312,.166*s,0),Vector3(.331,.13*s,0),Vector3(.288,.135*s,0))
		for j in 5:
			var x:=.042*j-.169
			tri(Vector3(x,.088,0),Vector3(x+.033,.196-.014*j,0),Vector3(x+.064,.076,0))
	if kind==18:
		for s in [-1.,1.]:
			paint=edge
			tri(Vector3(.176,0,0),Vector3(.4,.142*s,0),Vector3(.33,.087*s,0))
	if kind==STORMSAIL:
		sail(fin,base,edge)
	if k==2:
		for i in 4:
			var x:float=-.16+.073*i
			paint=edge if i%2 else fin
			tri(Vector3(x,.057,0),Vector3(x+.07,.186-i*.015,0),Vector3(x+.067,.053,0))
	if k==3:
		paint=edge
		quad(Vector3(-.04,-.054,0),Vector3(.26,-.164,0),Vector3(.15,-.083,0),Vector3(.08,-.037,0))
		quad(Vector3(-.219,.055,0),Vector3(-.232,.055,0),Vector3(-.271,.123,0),Vector3(-.262,.122,0))
		disc(Vector3(-.268,.123,0),.021,Color(1.9,1.4,.31))
	for s in [-1.,1.]:
		paint=fin
		tri(Vector3(-.165,.007,s*width),Vector3(-.093,-.036,s*width),Vector3(.036,-.072,s*.121))
		if kind==STORMSAIL:
			paint=fin
			tri(Vector3(-.16,.012,s*.045),Vector3(.09,-.022,s*.20),Vector3(-.048,-.010,s*.043))
			paint=edge
			tri(Vector3(-.16,.012,s*.045),Vector3(.09,-.022,s*.20),Vector3(.029,-.023,s*.151))
		if k==4:
			var base_point:=Vector3(-.151,.021,s*.052)
			var tip:=Vector3(.095,.112,s*.297)
			for j in 6:
				var a:=float(j)/6.
				var b:=float(j+1)/6.
				var wing_a:=tip.lerp(Vector3(.145,.044,s*.074),a)
				var wing_b:=tip.lerp(Vector3(.145,.044,s*.074),b)
				paint=edge.lerp(base,.63 if j%2 else .26)
				tri(base_point,wing_a,wing_b)
				paint=fin
				quad(base_point.lerp(wing_a,.87),wing_a,wing_b,base_point.lerp(wing_b,.87))
		if kind==11:
			paint=edge
			tri(Vector3(-.1,0,0),Vector3(.26,.14,s*.29),Vector3(.035,.04,s*.11))
		if kind==16:
			paint=edge
			var pad:=Vector3(-.086,-.108,.196*s)
			quad(Vector3(-.19,.008,.078*s),Vector3(-.172,-.098,.137*s),pad,Vector3(-.045,-.048,.101*s))
			for i in 4:
				var delta:=Vector3(.021*i,0,.013*i*s)
				paint=fin
				tri(Vector3(-.173,.01,.08*s),pad+delta-Vector3(.089,0,.052*s),pad+delta-Vector3(.08,0,.05*s))
		elif kind==17:
			paint=edge
			tri(Vector3(-.175,.032,.04*s),Vector3(.06,.015,.165*s),Vector3(-.076,-.024,.065*s))
		elif kind==19:
			paint=edge
			quad(Vector3(-.333,-.025,.012*s),Vector3(-.255,-.023,.077*s),Vector3(-.25,-.042,.078*s),Vector3(-.312,-.043,.047*s))
		var eye:=Vector3(-.23,.013,s*width*.855)
		disc(eye,.027,edge)
		disc(eye+Vector3(-.003,0,.002*s),.02,Color("0a2235").srgb_to_linear())
		disc(eye+Vector3(-.01,.008,.004*s),.006,Color.WHITE)
	return finish_mesh(kind)

func finish_mesh(kind:int)->ArrayMesh:
	var mat:=ShaderMaterial.new()
	mat.shader=MOTION
	mat.set_shader_parameter("kind",kind)
	tool.set_material(mat)
	var mesh:=tool.commit()
	tool.clear()
	return mesh

func porcelain():
	# Paired valves fan out from a shared hinge. Each rib has a pale lip.
	var satin:=Color("ff9377").srgb_to_linear()
	var coral:=Color("b64f68").srgb_to_linear()
	var ivory:=Color("ffedd1").srgb_to_linear()
	var mint:=Color("9fffee").srgb_to_linear()*1.45
	for side in [-1.,1.]:
		var last:=PackedVector3Array()
		for step in 8:
			var t:=step/7.
			var row:=PackedVector3Array()
			for j in 29:
				var a:float=-1.13+2.26*j/28.
				var r:float=.566*(1.-.29*pow(absf(a/1.13),2.))*(1. if j%2 else .958)
				var ridge:float=(.124+.018*(j%2))*sin(PI*t*.89)*(.93-.47*absf(a))
				row.append(Vector3(.243-t*r*cos(a),side*(ridge+.062*t),t*r*.73*sin(a)))
			if step>0:
				for j in 28:
					paint=satin.lerp(ivory,.22*(j%2)+.18*cos(j*.49))
					if step<=2:paint=coral.lerp(satin,step*.3)
					if step==6:paint=ivory
					if step==7:paint=mint if (j/2)%2 else ivory
					quad(last[j],row[j],row[j+1],last[j+1])
			last=row
		for side_z in [-1.,1.]:
			paint=ivory
			tri(Vector3(.26,.01*side,0.),Vector3(.22,.035*side,.139*side_z),Vector3(.064,.064*side,.11*side_z))
	for i in 20:
		var a:float=(i-9.5)*.105
		var r:=.454-.098*a*a
		var p:=Vector3(.243-r*cos(a),0.,r*.73*sin(a))
		var dir:=Vector3(-cos(a),0.,sin(a))
		var tangent:=Vector3(-dir.z,0,dir.x)
		paint=coral
		tri(p+tangent*.018,p+dir*.116+Vector3.UP*.03,p-tangent*.018)
		paint=mint
		tri(p+dir*.097+Vector3.UP*.008-tangent*.012,p+dir*.13+Vector3.UP*.039,p+dir*.097+Vector3.UP*.008+tangent*.012)

func segment(a:Vector3,b:Vector3,r:float,end:float,c:Color):
	var axis:=(b-a).normalized()
	var n:=axis.cross(Vector3.UP if absf(axis.y)<.92 else Vector3.RIGHT).normalized()
	paint=c
	for j in 7:
		var l:=n.rotated(axis,j*TAU/7.)
		var h:=n.rotated(axis,(j+1)*TAU/7.)
		quad(a+l*r,b+l*end,b+h*end,a+h*r)
		tri(a,a+h*r,a+l*r)
		tri(b,b+l*end,b+h*end)

func hookfoot():
	var ochre:=Color("ff783a").srgb_to_linear()
	var red:=Color("ac3840").srgb_to_linear()
	var milk:=Color("ffda8b").srgb_to_linear()
	var sea:=Color("5ff2d7").srgb_to_linear()*1.27
	var dark:=Color("162239").srgb_to_linear()
	var head:=Vector3(-.143,.037,0)
	segment(Vector3(-.324,.024,0),head,.003,.085,ochre)
	segment(head,Vector3(-.067,.056,0),.087,.073,red)
	var root:=Vector3(-.076,.056,0)
	for j in 7:
		var t:=(j+1)/7.
		var tip:=Vector3(-.076+.339*t,.056+.024*sin(t*PI*1.9)-.127*t*t,0)
		var r:=.077-.043*t
		segment(root,tip,r+.009,r,ochre.lerp(red,.12*j))
		segment(root.lerp(tip,.78),tip,r+.006,r+.006,milk)
		root=tip
	for j in range(-2,3):
		var tip:=root+Vector3(.118-.014*absf(j),-.063+.009*absf(j),j*.056)
		paint=sea if j%2 else milk
		quad(root,root+Vector3(.033,-.004,j*.014),tip+Vector3(.0,.0,.028),tip-Vector3(0,0,.028))
	for side in [-1.,1.]:
		var eye:=head+Vector3(-.071,.044,.068*side)
		disc(eye,.03,milk)
		disc(eye+Vector3(-.002,.0,.002*side),.021,dark)
		disc(eye+Vector3(-.01,.009,.003*side),.006,Color.WHITE)
		var antenna:=head+Vector3(-.058,.103,.075*side)
		segment(head,antenna,.01,.007,red)
		segment(antenna,Vector3(-.335,.143,.128*side),.007,.002,sea)
		var claw:=head+Vector3(-.068,-.149,.102*side)
		segment(head,claw,.029,.021,ochre)
		segment(claw,claw+Vector3(-.084,-.01,0),.023,.014,milk)
		segment(claw+Vector3(-.084,-.01,0),claw+Vector3(-.096,.068,0),.014,.002,sea)
		for j in 5:
			var hip:=head+Vector3(.031+.039*j,-.03,.024*side)
			var knee:=hip+Vector3(.021,-.072,.042*side)
			segment(hip,knee,.011,.008,milk)
			segment(knee,knee+Vector3(.036,-.04,.022*side),.008,.002,sea)

func sunbell():
	var rim:=Color("83ffeb").srgb_to_linear()*1.32
	var last:=PackedVector3Array()
	for layer in [[.001,.27,"fffccb"],[.09,.25,"ffdd81"],[.173,.193,"ffac54"],[.216,.106,"fc7356"],[.226,.07,"e65473"],[.23,.044,"84ffe6"],[.156,.071,"512968"],[.002,.096,"b34a72"]]:
		var row:=PackedVector3Array()
		for j in 24:
			var a:=j*TAU/24.
			var scallop:float=.021*cos(a*8.) if layer[1]<.11 else 0.
			row.append(Vector3(cos(a)*layer[0],layer[1]+scallop,sin(a)*layer[0]))
		if not last.is_empty():
			for j in 24:
				paint=Color(layer[2]).srgb_to_linear()*(1.23 if j%3==0 else .94)
				quad(last[j],row[j],row[(j+1)%24],last[(j+1)%24])
		last=row
	for j in 9:
		var a:=j*TAU/9.
		var dir:=Vector3(cos(a),0,sin(a))
		var across:=Vector3(-dir.z,0,dir.x)
		var root:=dir*.14+Vector3.UP*.09
		for i in 7:
			var t:=(i+1)/7.
			var tip:=dir*(.14-.055*t+.025*sin(a+t*7.))+Vector3.UP*(.09-t*(.34+.08*cos(3.*a)))
			var width:=across*(.023-.014*t)
			paint=rim if i==6 else Color("ff8ea8").srgb_to_linear().lerp(rim,t*.75)
			quad(root-width,tip-width,tip+width,root+width)
			root=tip

func orbit():
	var pearl:=Color("92fffe").srgb_to_linear()*1.4
	var shell:=Color("8049b7").srgb_to_linear()
	var center:=Vector3(.061,.031,0)
	for side in [-1.,1.]:
		var last:=PackedVector3Array()
		for i in 7:
			var t:=i*PI/12.
			var row:=PackedVector3Array()
			for j in 32:
				var a:=TAU*j/32.+.43*sin(t)
				row.append(center+Vector3(cos(a)*cos(t)*.214,sin(a)*cos(t)*.211,sin(t)*.112*side))
			if i>0:
				for j in 32:
					paint=shell.lerp(pearl,.68 if j%4==0 else i*.045)
					quad(last[j],last[(j+1)%32],row[(j+1)%32],row[j])
			last=row
		var prev:=center
		for j in 52:
			var t:=j/51.
			var a:=t*TAU*1.76
			var p:=center+Vector3(.189*t*cos(a),.189*t*sin(a),side*(.119*sqrt(1.-.78*t*t)+.002))
			var d:=Vector3(cos(a),sin(a),0)*.012
			paint=pearl
			if j>0:quad(prev-d,prev+d,p+d,p-d)
			prev=p
		var eye:=Vector3(-.151,-.049,.074*side)
		disc(eye,.046,pearl)
		disc(eye+Vector3(-.006,0,.002*side),.029,Color("162344").srgb_to_linear())
		disc(eye+Vector3(-.016,.01,.004*side),.009,Color.WHITE)
	for j in 7:
		var t:=j/6.
		var root:=Vector3(-.093,-.07,.105*(t-.5))
		var mid:=Vector3(-.217,-.126+.115*t,.14*(t-.5))
		var tip:=Vector3(-.307+.103*(1.-t),-.206+.256*t,.19*(t-.5))
		paint=shell.lerp(pearl,t*.7)
		quad(root+Vector3.UP*.043,root-Vector3.UP*.055,mid-Vector3.UP*.019,mid+Vector3.UP*.022)
		paint=pearl
		tri(mid-Vector3.UP*.019,mid+Vector3.UP*.022,tip)
	for j in 40:
		var a:=TAU*j/40.
		var b:=TAU*(j+1)/40.
		var u:=Vector3(cos(a),.35*cos(a),sin(a)*.7)
		var v:=Vector3(cos(b),.35*cos(b),sin(b)*.7)
		paint=Color(1.6,.86,.21)
		quad(center+u*.267,center+u*.286,center+v*.286,center+v*.267)

func sail(fin:Color,base:Color,edge:Color):
	# Swept rays, pale leading edge and translucent-looking blue panels.
	var outline:=[Vector2(-.19,.05),Vector2(-.126,.17),Vector2(-.055,.252),
		Vector2(-.006,.24),Vector2(.036,.218),Vector2(.076,.183),
		Vector2(.11,.136),Vector2(.138,.083),Vector2(.159,.027)]
	for j in outline.size()-1:
		var root:=Vector3(-.19+.039*j,.021,0.)
		var next:=root+Vector3(.039,0,0)
		var a:=Vector3(outline[j].x,outline[j].y,0)
		var b:=Vector3(outline[j+1].x,outline[j+1].y,0)
		paint=fin.lerp(base,.26 if j%2 else .08)
		quad(root,next,next.lerp(b,.92),root.lerp(a,.92))
		paint=edge.lerp(base,.15 if j<2 else .68)
		quad(root.lerp(a,.92),next.lerp(b,.92),b,a)
		for side in [-.001,.001]:
			var dz:=Vector3(0,0,side)
			tri(root+dz,a+dz,a.lerp(b,.14)+dz)

func tail_edge(k:int,t:float)->Vector3:
	var x:float=[.38-.115*t*t,.277+.103*absf(t),.318+.062*absf(t),.245+.135*absf(t),.252+.125*absf(t),.33+.047*absf(t),.24+.14*t*t,.244+.136*pow(absf(t),1.55)][k]
	var h:float=[.107,.134,.107,.158,.142,.095,.12,.154][k]
	return Vector3(x,h*t,0)

func create(kind:int)->MeshInstance3D:
	if not shapes.has(kind):shapes[kind]=build(kind)
	var fish:=MeshInstance3D.new()
	fish.mesh=shapes[kind]
	fish.extra_cull_margin=.17
	return fish
