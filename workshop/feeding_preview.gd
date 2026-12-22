extends "res://workshop/feeding_checks.gd"

func frames(n:int):
	for i in n:await process_frame

func click(down:bool):
	var event:=InputEventMouseButton.new()
	event.button_index=MOUSE_BUTTON_LEFT
	event.pressed=down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func run():
	await prepare()
	g.ticks=1.71
	s.clock=3898.
	g.life.sync()
	seed(721)
	await frames(92)
	click(true)
	await frames(2)
	click(false)
	check(rod.gilded and rod.chosen==4,"hooked the visible gold variant")
	while rod.state==rod.WAITING:await process_frame
	await frames(12)
	click(true)
	for i in 400:
		if rod.state!=rod.REEL:break
		var pull:bool=rod.tension<.63 and (not rod.burst or rod.tension<.18)
		if pull!=Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):click(pull)
		await process_frame
	click(false)
	check(s.bag.size()==1 and s.bag[0].locked and s.bag[0].gold,"landed and locked")
	await frames(62)
	tap(KEY_J)
	await frames(58)
	m.act("coat")
	await frames(46)
	print("TEST ERRORS ",errors)
	quit(errors)
