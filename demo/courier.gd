extends "res://island/parts.gd"
# Local origin matches the old docking height. The service hatch faces west.
const LENS="154c66"
const SEAL="162737"

func build(carrier:Node3D,rotors:Array):
	box(Vector3(0,-.08,0),Vector3(2.76,1.72,4.64),DARK,.38)
	box(Vector3(0,.37,0),Vector3(2.98,1.14,4.23),SHELL,.31)
	box(Vector3(0,.27,0),Vector3(3.02,.22,4.26),AMBER,.045)
	box(Vector3(0,.95,0),Vector3(1.91,.28,2.74),STEEL,.12)
	box(Vector3(0,1.09,0),Vector3(1.49,.16,2.38),SHELL,.065)
	for i in 6:box(Vector3(0,1.18,.16*i-.38),Vector3(1.14,.023,.084),DARK)
	for s in [-1.,1.]:
		# Raised shoulder beams, maintenance vents and twin landing skids.
		box(Vector3(2.29*s,.55,0),Vector3(2.36,.36,.78),DARK,.095)
		box(Vector3(2.42*s,.76,0),Vector3(1.91,.11,.72),AMBER,.05)
		box(Vector3(3.34*s,.55,0),Vector3(.68,.34,1.53),STEEL,.07)
		for z in [-1.46,1.46]:
			box(Vector3(1.408*s,-.39,z),Vector3(.104,.56,.86),STEEL,.05)
			for i in 4:box(Vector3(1.47*s,-.39,z-.26+.175*i),Vector3(.032,.4,.081),RUBBER,.012,-.32)
			var foot:=Vector3(1.54*s,-1.38,z)
			tube(foot,Vector3(1.13*s,-.58,z),.102,STEEL,.163)
			tube(foot,foot+Vector3(-.17*s,.32,0),.157,AMBER)
			box(foot,Vector3(.33,.22,.48),DARK,.057)
			box(Vector3(1.54*s,-1.52,z),Vector3(.54,.115,.89),RUBBER,.049)
		box(Vector3(1.52*s,-1.396,0),Vector3(.17,.13,3.),STEEL,.04)
		for z in [-1.64,1.64]:
			var pos:=Vector3(3.34*s,.71,z)
			for band in [[-.34,-.214,1.07,DARK],[-.214,-.151,1.14,ICE],[-.151,.184,1.19,SHELL],[.184,.25,1.2,AMBER],[.25,.28,1.12,SEAL]]:
				tube(pos+Vector3.UP*band[0],pos+Vector3.UP*band[1],band[2],band[3],-1.,28,.954)
			tube(pos-Vector3.UP*.31,pos+Vector3.UP*.24,.256,STEEL,.212,16)
			tube(pos+Vector3.UP*.24,pos+Vector3.UP*.39,.235,SHELL,.104)
			for j in 3:
				var arm:=Vector3.RIGHT.rotated(Vector3.UP,TAU*j/3.)
				tube(pos-Vector3.UP*.19,pos-Vector3.UP*.19+arm,.054,DARK)
			var rotor:=Node3D.new()
			carrier.add_child(rotor)
			rotor.position=pos
			rotors.append(rotor)
			var fan:=preload("res://island/parts.gd").new()
			for j in 7:
				fan.transform=Transform3D(Basis(Vector3.UP,TAU*j/7.),Vector3.ZERO)
				fan.box(Vector3(.56,0,0),Vector3(.74,.043,.152),DARK,.014,.28)
				fan.box(Vector3(.86,0,0),Vector3(.062,.05,.165),AMBER,.014,.28)
			fan.finish(rotor,"Impeller")
	# Nose camera, navigation lights, rear cargo doors.
	box(Vector3(0,.017,2.29),Vector3(2.66,1.33,.468),SHELL,.32)
	box(Vector3(0,.128,2.52),Vector3(2.32,.68,.181),DARK,.21)
	for i in [-1.,1.]:
		box(Vector3(.76*i,.147,2.617),Vector3(.43,.104,.028),ICE,.028)
		box(Vector3(.623*i,-.056,-2.336),Vector3(1.203,1.267,.134),STEEL,.098)
		box(Vector3(.623*i,.35,-2.415),Vector3(1.177,.168,.045),AMBER)
		box(Vector3(.96*i,-.415,-2.415),Vector3(.226,.115,.045),"ff7455")
	for ring in [[2.61,2.695,.306,STEEL],[2.695,2.71,.248,ICE],[2.71,2.774,.212,SEAL],[2.774,2.8,.144,LENS]]:
		tube(Vector3(0,.121,ring[0]),Vector3(0,.121,ring[1]),ring[2],ring[3],-1.,20)
	box(Vector3(0,-.61,2.374),Vector3(1.38,.246,.26),AMBER,.04)
	transform=Transform3D(Basis(Vector3.UP,-PI*.5),Vector3(-1.48,-.238,0))
	box(Vector3.ZERO,Vector3(1.86,1.16,.273),DARK,.114)
	box(Vector3(0,.037,.146),Vector3(1.61,.853,.046),SEA,.072)
	box(Vector3(0,.037,.173),Vector3(1.47,.712,.028),SEAL,.062)
	for i in 3:box(Vector3(.25,.19-i*.144,.19),Vector3(.437-.081*i,.064,.023),ICE,.012)
	box(Vector3(-.37,.036,.19),Vector3(.424,.117,.026),ICE)
	box(Vector3(-.37,.036,.19),Vector3(.117,.424,.026),ICE)
	box(Vector3(0,-.492,.242),Vector3(1.664,.12,.398),AMBER,.028)
	finish(carrier,"CargoVTOL")
