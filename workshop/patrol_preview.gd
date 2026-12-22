extends "res://workshop/feeding_preview.gd"

func look_closer(held:bool):
	var key:=InputEventKey.new()
	key.keycode=KEY_C
	key.pressed=held
	g._unhandled_input(key)

func run():
	await prepare()
	await stand(Vector2(-7,-28),0.,-15.)
	g.ticks=1.2
	s.clock=3443.5
	s.tracked=2
	s.bait=2
	s.supply[2]=8
	g.life.sync()
	g.message_timer=0.
	seed(914)
	var pick=rod.feeding.patches[2].residents[1]
	var target:=Vector3(-10.17,0.,-31.84)
	print("START ",Engine.get_process_frames())
	for i in 103:
		var u:=smoothstep(16.,98.,float(i))
		g.eyes.look_at(Vector3(-11.3,0.,-32.2).lerp(target,u))
		if i==26:look_closer(true)
		await process_frame
	print("AIM ",rod.feeding_tip())
	var cm:float=pick.cm
	click(true)
	await frames(2)
	click(false)
	look_closer(false)
	check(rod.resident==pick,"selected passing grazer")
	while rod.state==rod.WAITING:await process_frame
	await frames(10)
	click(true)
	for i in 410:
		if rod.state!=rod.REEL:break
		var pull:bool=rod.tension<.63 and (not rod.burst or rod.tension<.18)
		if pull!=Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):click(pull)
		await process_frame
	click(false)
	check(s.bag.size()==1 and s.bag[0].cm==cm,"same individual landed")
	await frames(86)
	print("TEST ERRORS ",errors)
	quit(errors)
