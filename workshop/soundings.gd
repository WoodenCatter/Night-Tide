extends "res://workshop/cabin_checks.gd"
func run():
	g=load("res://demo/night_tide.tscn").instantiate()
	root.add_child(g)
	current_scene=g
	await wait(6)
	for region in [[-41,4,10,12],[-15,-35,15,6],[-54,-12,12,10]]:
		print(region)
		for z in range(region[1],region[1]+region[3]):
			var row:="%3d  "%z
			for x in range(region[0],region[0]+region[2]):
				var y:float=g.land.height(Vector2(x,z))
				row+=("%4.1f "%(-y)) if y<0 else "   + "
			print(row)
	quit()