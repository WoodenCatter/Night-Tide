extends SceneTree
var world
var fails:=0

func _initialize():
	call_deferred("run")

func press(code:Key,down:bool):
	var key:=InputEventKey.new()
	key.keycode=code
	key.physical_keycode=code
	key.pressed=down
	Input.parse_input_event(key)
	Input.flush_buffered_events()

func travel(path:Array,sprint:bool):
	world.body.position=world.land.point(path[0],.18)
	world.body.velocity=Vector3.ZERO
	for i in 26:await physics_frame
	press(KEY_SHIFT,sprint)
	press(KEY_W,true)
	var frames:=0
	for idx in range(1,path.size()):
		var target:Vector2=path[idx]
		var max_frames:=int(60*(target.distance_to(path[idx-1])/3.+2.))
		while max_frames>0:
			var here:Vector3=world.body.position
			var dir:=target-Vector2(here.x,here.z)
			if dir.length()<.14:break
			world.eyes.rotation.y=atan2(-dir.x,-dir.y)
			await physics_frame
			max_frames-=1
			frames+=1
		if max_frames<=0:
			print("BLOCKED at ",world.body.position," towards ",target)
			fails+=1
			break
	press(KEY_W,false)
	press(KEY_SHIFT,false)
	return snappedf(float(frames)/60.,.01)

func run():
	world=load("res://island/twinfin.tscn").instantiate()
	root.add_child(world)
	current_scene=world
	for i in 25:await physics_frame
	for i in range(8):
		press(KEY_1+i,true)
		press(KEY_1+i,false)
		for j in 24:await physics_frame
		assert(world.body.is_on_floor())
		assert(world.body.position.distance_to(world.land.point(world.LOCATIONS[i][0]))<.25)
	press(KEY_M,true)
	press(KEY_M,false)
	assert(world.in_map)
	press(KEY_B,true)
	press(KEY_B,false)
	assert(not world.decor.cabin.visible)
	press(KEY_B,true)
	press(KEY_B,false)
	press(KEY_M,true)
	press(KEY_M,false)
	assert(not world.in_map)
	for line in world.land.ROUTES:
		var path:Array=line.duplicate()
		var walk=await travel(path,false)
		var sprint=await travel(path,true)
		path.reverse()
		var back=await travel(path,false)
		print(line," walk=",walk," run=",sprint," back=",back)
	print("FAILED ",fails)
	quit(fails)

