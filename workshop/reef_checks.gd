extends "res://workshop/ecology_checks.gd"

func frame(clock:float,t:float):
	s.clock=clock
	g.life.sync()
	rod.swim(t)
	rod.step(.016)
	g.update_ui()

func run():
	await prepare()
	g.set_process(false)
	var sea=rod.feeding
	var hunter=sea.hunter
	var pod=sea.patches[1]
	s.bait=0
	s.tracked=1
	s.clock=3425.5
	await aim(Vector2(-44,-12.8),Vector2(-49,-7))
	g.message_timer=0.
	frame(3425.5,5.5)
	check(hunter.fish.visible and hunter.wake.visible and hunter.scattering>.9,"predator crossing with wake")
	check("过境" in rod.feeding_tip() and not pod.active,"early visual signal")
	check(rod.FISH.size()>=10 and s.best.size()==rod.FISH.size() and rod.shoal.STORMSAIL>=rod.FISH.size(),"wild predator has no catch slot")
	await picture("reef-sail")
	var clear:=true
	var submerged:=true
	var skims:=0
	var clustered:=0
	var last:={}
	var largest:=0.
	for i in 420:
		s.clock=3420.+i/30.
		rod.swim(1.+i/30.)
		if hunter.fish.visible:
			var h:Vector3=hunter.fish.position
			if h.y-.28<g.land.height(Vector2(h.x,h.z)):clear=false
			if h.y>-.55:skims+=1
		for p in sea.patches:
			var num:=0
			for f in p.fish:
				if not f.visible:continue
				if f.position.y<g.land.height(Vector2(f.position.x,f.position.z)):submerged=false
				if f.position.y>-.16:num+=1
				if last.has(f):largest=maxf(largest,f.position.distance_to(last[f]))
				last[f]=f.position
			if num>1:clustered+=1
	check(clear and skims>0,"surfacing arc stays off reef bottom")
	check(submerged,"swimmers above seabed")
	print("largest step at 30 fps ",largest)
	check(largest<.28,"no teleports during predator pass")
	check(clustered==0,"no paired surface crowds during the pass")
	frame(3429.5,9.5)
	check(pod.active and pod.rush and not hunter.fish.visible,"nearshore window after pass")
	var close:Vector2=pod.center
	await aim(Vector2(-44,-12.8),close)
	check(rod.castable and rod.aim.distance_to(Vector3(close.x,0.,close.y))<.1 and rod.cast_distance<6.,"reachable on a short tap")
	check("近岸" in rod.feeding_tip(),"short cast hint")
	await picture("reef-rush")
	rod.press()
	rod.release_cast()
	check(rod.state==rod.WAITING and rod.chosen==1 and rod.wait-rod.flight>=4. and rod.wait-rod.flight<=5.51,"fast take during the rush")
	rod.reset()
	check(pod.fright==0.,"cancel does not spook")
	frame(3438.,18.)
	check(hunter.drive==0. or hunter.drive<.15,"school returns naturally")
	frame(3965.5,21.)
	check(not hunter.fish.visible and not hunter.wake.visible and not pod.rush,"no night hunt")
	s.taught=false
	frame(3425.5,5.5)
	check(not hunter.fish.visible and hunter.drive==0.,"no hunt before trading tutorial")
	s.taught=true
	s.tracked=4
	s.bait=1
	s.clock=3900.
	await aim(Vector2(-31,9),Vector2(-38,10))
	var wing=sea.patches[5]
	var previous:Vector3
	var motion_step:=0.
	var surfaced:=false
	for i in 600:
		s.clock=3896.+i/30.
		rod.swim(1.+i/30.)
		var pos:Vector3=wing.fish[0].position
		if i>0:motion_step=maxf(motion_step,pos.distance_to(previous))
		if pos.y>.2:surfaced=true
		previous=pos
	print("largest jump step at 30 fps ",motion_step)
	check(surfaced and motion_step<.3,"jump and re-entry continuous across feeding boundaries")
	frame(3900.,2.)
	check(wing.active and wing.gold and not wing.wake.visible,"no permanent marker or rings")
	await picture("reef-calm")
	rod.press()
	rod.release_cast()
	rod.step(rod.flight+.1)
	rod.press()
	check(rod.state==rod.IDLE and wing.fright>0. and not rod.feeding_match(wing.center,1),"early strike startles only this patch")
	check(sea.nearest(sea.patches[0].center)!=null,"other fish still feed")
	rod.swim(2.5,.5)
	rod.step(.016)
	check("受惊" in rod.feeding_tip() and wing.fish[0].position.y<0.,"scattered fish dive and UI follows")
	var left:int=s.supply[1]
	rod.press()
	rod.release_cast()
	check(rod.state==rod.IDLE and s.supply[1]==left,"alarmed recast costs nothing")
	var rest:float=wing.fright
	rod.swim(2.6,0.)
	check(wing.fright==rest,"menu pause")
	rod.swim(5.24,2.74)
	check(wing.fright==0. and wing.gold and rod.feeding_match(wing.center,1)==wing,"regroup without losing gold")
	rod.press()
	rod.release_cast()
	advance_to_bite(rod)
	rod.step(rod.wait+.01)
	check(wing.fright>0. and rod.state==rod.IDLE,"missed bite scatters")
	frame(3910.,9.)
	check(wing.fright==0.,"time skip clears fright")
	if "--save-test" in OS.get_cmdline_user_args():g.erase_save()
	print("TEST ERRORS ",errors)
	quit(errors)
