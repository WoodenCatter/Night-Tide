extends "res://workshop/playthrough.gd"
var sea
var s
var a
var atlas

func leg(goal:Vector2,tolerance:=1.1)->bool:
	var boat=sea.state
	for i in 6100:
		var d:Vector2=goal-boat.p
		if d.length()<tolerance:
			sea.speed=0.
			return true
		var turn:=angle_difference(boat.yaw,atan2(-d.x,-d.y))
		sea.drive(.033,1. if absf(turn)<.16 else 0.,clampf(turn*2.,-1.,1.),false)
		if sea.wreck>0. or sea.last_impact>0.:break
	print("ROUTE BLOCKED ",goal," from ",boat.p," at ",boat.yaw)
	return false

func travel(to:int)->bool:
	var origin:int=sea.state.port
	key(KEY_E)
	if not sea.state.afloat:return false
	var start:Vector2=sea.parked(origin)+Vector2.DOWN*(13. if origin==0 else -13.)
	var finish:Vector2=sea.parked(to)+Vector2.DOWN*(13. if to==0 else -13.)
	if not leg(start) or not leg(finish):return false
	if not leg(sea.parked(to),3.):return false
	key(KEY_E)
	await frames(24)
	return sea.state.port==to and not sea.state.afloat and g.body.is_on_floor()

func run():
	shots="--screens" in OS.get_cmdline_user_args()
	g=load("res://demo/night_tide.tscn").instantiate()
	root.add_child(g)
	current_scene=g
	if not g.test_mode:
		quit(1)
		return
	await frames(6)
	g.issue_kit()
	s=g.s
	a=g.life
	sea=g.sea
	atlas=g.atlas
	s.homes=g.home.pieces(0,Vector2(-6,0),0,-1)
	s.next+=1
	s.homes=g.home.pieces(1,Vector2(-7,0),0,-1)
	s.next+=1
	g.home.render_all()
	s.taught=true
	s.caught=5
	s.money=500
	s.clock=2090.
	s.last_tide=2
	sea.purchase(2)
	g.receipts.clear()
	a.sync()
	sea.ashore()
	await frames(18)
	key(KEY_M)
	key(KEY_TAB)
	check(atlas.wide and atlas.course.size()==sea.PORTS.size(),"world shows every berth")
	await show("reaches")
	key(KEY_RIGHT)
	key(KEY_RIGHT)
	key(KEY_E)
	check(atlas.island==2 and sea.destination()==2,"select Glass Bay from shore")
	key(KEY_M)
	check(not g.in_map,"chart closes")
	var hold=s.homes.duplicate(true)
	for id in [2,3]:
		var name_text:String=sea.Regions.PLACE[id]
		s.clock=2500.+1440.*id
		s.last_tide=g.day()
		s.hp=100.
		a.sync()
		if sea.destination()!=id:sea.waypoint(id)
		var landed:bool=await travel(id)
		check(landed and sea.far_island(),"ship to "+name_text)
		if not landed:
			quit(1)
			return
		check((sea.state.visited & (1<<id))!=0 and sea.state.waypoint==-1,"landing recorded "+name_text)
		check(not sea.exposed() and sea.near_pier(),"local mist shelter")
		check(sea.coast().on_deck(g.xy()),"local deck")
		g.message_timer=0.
		await show("reaches-dusk-"+str(id))
		s.clock-=390.
		a.sync()
		await frames(8)
		await show("reaches-port-"+str(id))
		key(KEY_M)
		check(not atlas.wide and atlas.island==id and not g.pins[4].text.is_empty(),"map uses current local coast")
		await show("reaches-local-"+str(id))
		key(KEY_M)
		walk_key(KEY_W,true)
		await frames(240)
		walk_key(KEY_W,false)
		check(g.xy().y>sea.PORTS[id].y+13. and g.body.is_on_floor(),"walk pier to island")
		await show("reaches-trail-"+str(id))
		if "--save-test" in OS.get_cmdline_user_args():
			g.save_game()
			sea.state.port=0
			check(g.restore(),"load landing data")
			s=g.s
			sea.restore_voyage()
			check(sea.state.port==id and sea.near_pier(),"restore island & berth")
		s.last_tide=g.day()-1
		sea.ashore()
		await frames(10)
		key(KEY_F)
		check(a.outer_raid and a.raid>=0.,"local dusk incursion")
		a.from_beach=id==2
		a.next_wave=0.
		a.tide_end=1.
		for i in 840:
			if s.hp<100.:break
			a.step(1./30.)
		print("RAID ",id," ",s.hp," ",g.xy()," ",a.closest().p if a.foes else Vector2.ZERO)
		check(s.hp<100. and a.foes.size()>0 and sea.coast().on_deck(a.closest().p),"landing reaches local pier")
		check(s.homes==hold,"distant home remains unharmed")
		a.finish(false)
		sea.ashore()
		check(await travel(0),"safe return from "+name_text)
		if sea.state.port!=0:
			quit(1)
			return
	check(sea.state.hp==sea.MAX_HP[2],"open route avoids impacts")
	if "--save-test" in OS.get_cmdline_user_args():g.erase_save()
	print("TEST ERRORS ",errors)
	quit(errors)
