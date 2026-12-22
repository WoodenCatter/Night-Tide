extends "res://workshop/feeding_preview.gd"

func run():
	await prepare()
	s.tracked=-1
	s.bait=1
	g.message_timer=0.
	g.ticks=.15
	s.clock=3897.5
	g.life.sync()
	print("BAY ",Engine.get_process_frames())
	await frames(185)
	await stand(Vector2(-44,-12.8),-135.,-29.)
	s.clock=3421.8
	s.bait=0
	g.message_timer=0.
	g.life.sync()
	print("REEF ",Engine.get_process_frames())
	var saw_hunt:=false
	var saw_rush:=false
	for j in 324:
		var u:=smoothstep(108.,222.,float(j))
		g.eyes.look_at(Vector3(-49.,0.,-6.55).lerp(Vector3(-46.58,0.,-8.),u))
		await process_frame
		saw_hunt=saw_hunt or rod.feeding.hunter.fish.visible
		saw_rush=saw_rush or "近岸" in rod.feeding_tip()
	check(saw_hunt and saw_rush,"observed pass and rush")
	print("TEST ERRORS ",errors)
	quit(errors)
