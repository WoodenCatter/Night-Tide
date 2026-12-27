extends Node

# Run this scene with F6, never through a campaign save.
const COUNTS:=[10,50,100,200,500]
var g
var level:=0

func _ready():
	g=preload("res://demo/night_tide.tscn").instantiate()
	g.set_meta("crowd_lab",true)
	add_child(g)
	g.issue_kit()
	g.s.taught=true
	g.s.salvaged=true
	g.s.caught=4
	g.receipts.clear()
	g.hands.equip(2)
	reset_wave(true)

func reset_wave(duel:bool):
	var a=g.life
	a.clear_shore()
	g.home.cancel()
	g.home.history.clear()
	g.s.homes=[]
	g.s.drops=[]
	g.s.hp=100.
	g.s.clock=2460.
	g.s.last_tide=g.day()
	g.body.velocity=Vector3.ZERO
	g.body.position=g.land.point(Vector2(-6.,6. if duel else 9.),.12)
	g.eyes.rotation_degrees=Vector3(-9.,0.,0.)
	a.sync()
	a.combat.hurt=0.
	a.combat.heat=0.
	a.combat.locked=false
	a.rng.seed=1947
	a.raid=12.
	a.tide_end=48.
	a.next_wave=999.
	a.debug_ai=true
	if duel:
		g.s.homes=g.home.pieces(11,Vector2(-9.8,1.),0,-1)
		g.s.next+=1
	g.home.render_all()
	if duel:
		g.eyes.look_at(g.land.point(Vector2(-7.35,1),.71))
		var target=a.creature(Vector2(-6.,-.6))
		target.age=1.
		g.home.objects[g.s.homes[0].id].set_meta("reload",.82)
		g.note("炮台侧击    T 重播    [ / ] 切换群体规模")
	else:
		var columns:=mini(25,ceili(sqrt(COUNTS[level]*2.)))
		for i in COUNTS[level]:
			var col:int=i%columns
			var row:=floori(float(i)/columns)
			var p:=Vector2(-6.+(col-(columns-1)*.5)*1.52+.36*(row%2),.5-row*1.4)
			p+=Vector2(a.rng.randf_range(-.27,.27),a.rng.randf_range(-.45,.45))
			var f=a.creature(p)
			f.age=1.
			f.origin=Vector2(p.x,-32.)
		g.note("群体测试   %d 只    [ / ] 切换规模    反斜杠重置"%COUNTS[level])

func _input(event):
	if not (event is InputEventKey and event.pressed and not event.echo):return
	if not g or g.menu.visible or g.in_map or g.life.scene_mode or g.school.state or g.sea.state.afloat or g.sea.far_island():return
	var k=event.keycode
	if k not in [KEY_P,KEY_T,KEY_BRACKETLEFT,KEY_BRACKETRIGHT,KEY_BACKSLASH]:return
	get_viewport().set_input_as_handled()
	if k==KEY_P:
		var grid=g.life.crowd
		if not grid.can_thread:
			g.note("当前平台使用串行避让")
			return
		grid.mode=(grid.mode+1)%3
		g.note("避让计算   ·   "+["自动切换","强制串行","强制并行"][grid.mode])
		return
	if k==KEY_BRACKETLEFT:level=maxi(0,level-1)
	if k==KEY_BRACKETRIGHT:level=mini(COUNTS.size()-1,level+1)
	reset_wave(k==KEY_T)
