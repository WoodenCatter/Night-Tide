extends "res://workshop/seat_checks.gd"

func run():
	await prepare()
	if errors>0:
		quit(1)
		return
	g.hands.equip(0,false)
	for i in 34:await process_frame
	tap(KEY_E)
	for i in 32:await process_frame
	for i in 45:
		var amount:=smoothstep(0.,45.,i+1)-smoothstep(0.,45.,i)
		g.seat.look(Vector2(149.,-40.)*amount)
		await process_frame
	key(KEY_SPACE)
	for i in 72:await process_frame
	tap(KEY_H)
	while g.seat.fast:await process_frame
	key(KEY_SPACE,false)
	for i in 34:await process_frame
	key(KEY_SPACE)
	tap(KEY_H)
	for i in 120:await process_frame
	key(KEY_SPACE,false)
	for i in 33:await process_frame
	quit()
